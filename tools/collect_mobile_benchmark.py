#!/usr/bin/env python3
"""Launch the installed Android benchmark and collect one timing or memory run."""

import argparse
import csv
import json
import math
import os
from pathlib import Path
import queue
import re
import shlex
import statistics
import subprocess
import tempfile
import threading
import time
import uuid
from collections import defaultdict
from datetime import datetime

ROOT = Path(__file__).resolve().parents[1]
TEMPLATES = ROOT / "specs/algorithm-mobile-benchmark/templates"
PACKAGE = "org.godotengine.testgameproject.benchmark"
EVENT = re.compile(r"MOBILE_BENCHMARK ([A-Z_]+) (\{.*\})")
CSV_NAMES = ("runs", "timings", "memory")


def header(name):
    with (TEMPLATES / f"{name}.csv").open(newline="") as stream:
        return next(csv.reader(stream))


def read_rows(path, name):
    if not path.exists():
        return []
    with path.open(newline="") as stream:
        reader = csv.DictReader(stream)
        if reader.fieldnames != header(name):
            raise ValueError(f"Unexpected CSV header in {path}")
        return list(reader)


def save_csv(session, name, rows):
    with tempfile.NamedTemporaryFile(mode="w", newline="", dir=session, delete=False) as stream:
        writer = csv.DictWriter(stream, header(name))
        writer.writeheader()
        writer.writerows(rows)
    Path(stream.name).replace(session / f"{name}.csv")


def parse_pss(output):
    match = re.search(r"^\s*TOTAL PSS:\s*([\d,]+)", output, re.MULTILINE)
    if match is None:
        match = re.search(r"^\s*TOTAL\s+([\d,]+)\s", output, re.MULTILINE)
    if match is None:
        raise ValueError("dumpsys meminfo returned no process PSS")
    return int(match[1].replace(",", ""))


def linux_ram_mib(meminfo):
    return int(re.search(r"^MemTotal:\s+(\d+)", meminfo, re.MULTILINE)[1]) // 1024


def device_metadata(adb, args):
    def prop(key):
        return adb("shell", "getprop", key).strip()

    row = dict(device_model=prop("ro.product.model"),
               android_version=prop("ro.build.version.release"),
               cpu_architecture=prop("ro.product.cpu.abi"))
    if prop("ro.kernel.qemu") == "1" or prop("ro.boot.qemu") == "1":
        row["device_type"] = "emulator"
        row["avd_profile"] = adb("emu", "avd", "name").splitlines()[0].strip()
        avd_home = Path(os.environ.get("ANDROID_AVD_HOME") or
                        Path(os.environ.get("ANDROID_USER_HOME") or Path.home() / ".android") / "avd")
        config = args.avd_config or avd_home / f"{row['avd_profile']}.avd" / "config.ini"
        if not config.exists() and not args.avd_config:
            pointer = avd_home / f"{row['avd_profile']}.ini"
            if pointer.exists():
                for line in pointer.read_text().splitlines():
                    if line.startswith("path="):
                        config = Path(line.partition("=")[2]) / "config.ini"
                        break
        # The emulator can clamp cores and increase RAM beyond the profile values.
        runtime_config = config.with_name("hardware-qemu.ini")
        if not args.avd_config and runtime_config.exists():
            config = runtime_config
        avd = dict(tuple(part.strip() for part in line.split("=", 1))
                   for line in config.read_text().splitlines() if "=" in line)
        cpu_info = Path("/proc/cpuinfo").read_text()
        cpu = re.search(r"^(?:model name|Hardware)\s*:\s*(.+)", cpu_info, re.MULTILINE)
        row.update(linux_host_cpu_model=cpu[1] if cpu else os.uname().machine,
                   linux_host_ram_mib=linux_ram_mib(Path("/proc/meminfo").read_text()),
                   avd_cpu_cores=avd["hw.cpu.ncore"], avd_ram_mib=avd["hw.ramSize"])
    else:
        row.update(device_type="phone", phone_chipset=args.phone_chipset or
                   prop("ro.soc.model") or prop("ro.board.platform"),
                   phone_ram_mib=args.phone_ram_mib or
                   linux_ram_mib(adb("shell", "cat", "/proc/meminfo")))
    return row


class Collection:
    def __init__(self, adb, session):
        self.adb = adb
        self.session = session
        self.metadata = {}
        self.run_id = ""
        self.mode = ""
        self.pid = 0
        self.started = 0.0
        self.memory = []
        self.timings = []
        self.timings_path = ""
        self.apk_completed = False
        self.scenarios = {}
        self.finished_workloads = set()
        self.workload = None
        self.errors = []
        self.completed = False

    def sample(self, phase, scenario):
        sampled_at = time.monotonic()
        try:
            pss = parse_pss(self.adb("shell", "dumpsys", "meminfo", str(self.pid)))
        except (ValueError, subprocess.SubprocessError) as error:
            self.errors.append(f"{phase} sample for {scenario or 'startup'} failed: {error}")
            return
        self.memory.append(dict(run_id=self.run_id, scenario_id=scenario, sampling_phase=phase,
                                elapsed_ms=round((sampled_at - self.started) * 1000),
                                process_pss_kib=pss))

    def event(self, name, data, received):
        if name == "STARTUP":
            if self.run_id:
                return
            self.run_id = data["run_id"]
            self.pid = int(data["pid"])
            self.mode = data["mode"]
            self.started = received
            self.metadata.update(run_id=self.run_id, godot_version=data["godot_version"])
        elif not self.run_id or data["run_id"] != self.run_id:
            return
        elif name == "TIMINGS_READY":
            self.timings_path = data["timings_path"]
        elif name == "SCENARIO":
            self.scenarios[data["scenario_id"]] = data
        elif name == "BASELINE":
            phase, scenario = data["phase"], data["scenario_id"]
            self.sample(phase, scenario)
            token, path = map(shlex.quote, (data["token"], data["ack_path"]))
            self.adb("shell", f"printf %s {token} > {path}")
        elif name == "WORKLOAD_START":
            self.workload = (data["scenario_id"], received, received + data["duration_ms"] / 1000)
        elif name == "WORKLOAD_END":
            self.finished_workloads.add(data["scenario_id"])
            self.workload = None
        elif name == "COMPLETE":
            self.apk_completed = data["status"] == "complete"
            if not self.apk_completed:
                self.errors.append(data["error"])
            self.timings_path = data["timings_path"] or self.timings_path
            self.completed = True

    def pull_timings(self, remote):
        with tempfile.TemporaryDirectory() as temp:
            target = Path(temp) / "timings.csv"
            self.adb("pull", remote, str(target))
            seen = set()
            for row in read_rows(target, "timings"):
                scenario = self.scenarios.get(row["scenario_id"])
                try:
                    repetition = int(row["repetition_number"])
                    elapsed = int(row["elapsed_us"])
                except (TypeError, ValueError):
                    self.errors.append("Invalid elapsed time or repetition in timing CSV")
                    continue
                key = (row["scenario_id"], repetition)
                if (row["run_id"] != self.run_id or scenario is None or key in seen or elapsed < 0
                        or not 1 <= repetition <= scenario["timed_count"]):
                    self.errors.append("Invalid run/scenario join or duplicate timing repetition")
                    continue
                seen.add(key)
                self.timings.append(row)

    def collect(self, adb_command):
        events = queue.Queue()
        marker = f"collector-{uuid.uuid4().hex}"
        ready = threading.Event()
        self.adb("shell", "am", "force-stop", PACKAGE)
        with subprocess.Popen([*adb_command, "logcat", "-v", "brief", "-T", "1", "-s", "godot:I"],
                              stdout=subprocess.PIPE, text=True, errors="replace") as logcat:
            def read_log():
                for line in logcat.stdout:
                    if marker in line:
                        ready.set()
                    match = EVENT.search(line)
                    if ready.is_set() and match:
                        events.put((match[1], match[2], time.monotonic()))
                events.put(None)

            reader = threading.Thread(target=read_log, daemon=True)
            reader.start()
            try:
                marker_deadline = time.monotonic() + 10
                while not ready.is_set():
                    if logcat.poll() is not None or time.monotonic() >= marker_deadline:
                        raise TimeoutError("Logcat did not receive the collector marker")
                    self.adb("shell", "log", "-t", "godot", marker)
                    ready.wait(timeout=0.25)
                self.adb("shell", "am", "start", "-a", "android.intent.action.MAIN",
                         "-c", "android.intent.category.LAUNCHER", "-p", PACKAGE)
                idle_deadline = time.monotonic() + 180
                while not self.completed:
                    now = time.monotonic()
                    if now >= idle_deadline:
                        raise TimeoutError("Timed out waiting for benchmark progress in Logcat")
                    try:
                        event = events.get(timeout=0 if self.workload else 1)
                    except queue.Empty:
                        if self.workload:
                            scenario, next_sample, end = self.workload
                            if next_sample <= now < end:
                                self.sample("workload", scenario)
                                interval = math.floor(time.monotonic() - next_sample) + 1
                                self.workload = (scenario, next_sample + interval, end)
                            else:
                                time.sleep(0.05)
                        continue
                    if event is None:
                        raise RuntimeError("Logcat stopped before benchmark completion")
                    name, raw, received = event
                    self.event(name, json.loads(raw), received)
                    idle_deadline = time.monotonic() + 180
            finally:
                logcat.terminate()
                reader.join(timeout=5)

    def verify(self):
        if not self.completed:
            self.errors.append("No benchmark completion event received")
        if self.apk_completed and not self.scenarios:
            self.errors.append("No scenario results received")
        if self.mode == "TIMING":
            counts = defaultdict(int)
            for row in self.timings:
                counts[row["scenario_id"]] += 1
            for scenario, details in self.scenarios.items():
                expected = details["timed_count"]
                if counts[scenario] != expected:
                    self.errors.append(f"{scenario}: collected {counts[scenario]} of {expected} timing rows")
        if self.mode == "MEMORY":
            counts = defaultdict(int)
            for row in self.memory:
                counts[(row["sampling_phase"], row["scenario_id"])] += 1
            if not counts[("startup", "")]:
                self.errors.append("Missing startup baseline")
            for scenario in self.scenarios:
                if not counts[("fixture", scenario)] or scenario not in self.finished_workloads:
                    self.errors.append(f"{scenario}: missing fixture baseline or workload completion")
                if counts[("workload", scenario)] < 29:
                    self.errors.append(f"{scenario}: collected only {counts[('workload', scenario)]} workload samples")

    def save(self):
        self.verify()
        if self.run_id:
            save_csv(self.session, "runs", read_rows(self.session / "runs.csv", "runs") + [self.metadata])
        for name, rows in (("timings", self.timings), ("memory", self.memory)):
            save_csv(self.session, name, read_rows(self.session / f"{name}.csv", name) + rows)
        if not (self.session / "runs.csv").exists():
            save_csv(self.session, "runs", [])
        status = "Incomplete" if self.errors else "Complete"
        lines = [f"## {self.mode or 'Unknown mode'} run {self.run_id or '(no startup event)'}", "", status, ""]
        if self.metadata.get("device_type") == "emulator":
            lines.extend(["Exploratory emulator measurements.", ""])
        lines.extend(f"- {error}" for error in self.errors)
        if self.errors:
            lines.append("")
        startup = [row for row in self.memory if row["sampling_phase"] == "startup"]
        for row in startup:
            lines.append(f"Startup baseline PSS: {row['process_pss_kib']} KiB.")
        if self.memory:
            lines.append(f"Highest observed process PSS: {max(r['process_pss_kib'] for r in self.memory)} KiB.")
            lines.append("PSS includes Godot. Spikes between samples may be missed.")
        for scenario, details in self.scenarios.items():
            lines += ["", f"### {details['model']} {details['width']}×{details['height']}, "
                      f"{details['planted']} planted, {details['infected']} initially infectious", "",
                      f"Scenario ID: `{scenario}`", ""]
            times = sorted(int(row["elapsed_us"]) for row in self.timings if row["scenario_id"] == scenario)
            if times:
                p95 = times[math.ceil(len(times) * 0.95) - 1]
                lines.append(f"- {len(times)} turns, median {statistics.median(times):g} µs, p95 {p95} µs.")
            samples = [row for row in self.memory if row["scenario_id"] == scenario]
            for row in samples:
                if row["sampling_phase"] == "fixture":
                    lines.append(f"- Fixture baseline PSS {row['process_pss_kib']} KiB.")
            workload = [row for row in samples if row["sampling_phase"] == "workload"]
            if workload:
                peak = max(row["process_pss_kib"] for row in workload)
                lines.append(f"- {len(workload)} workload samples, peak observed PSS {peak} KiB.")
                gaps = [later["elapsed_ms"] - earlier["elapsed_ms"]
                        for earlier, later in zip(workload, workload[1:])]
                if gaps:
                    lines.append(f"- Sample intervals averaged {statistics.mean(gaps):.0f} ms "
                                 f"(range {min(gaps)}–{max(gaps)} ms).")
        summary = self.session / "summary.md"
        with summary.open("a") as stream:
            if stream.tell() == 0:
                stream.write("# Mobile algorithm benchmark\n\n")
            stream.write("\n".join(lines) + "\n\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--adb", default="adb", help="Path to the ADB executable")
    parser.add_argument("--serial", help="ADB device serial")
    parser.add_argument("--session", help="Existing DD-MM-YYYY-HH-MM-SS session to append to")
    parser.add_argument("--avd-config", type=Path, help="Override the Android Studio AVD config.ini path")
    parser.add_argument("--phone-chipset", help="Override the reported physical phone chipset")
    parser.add_argument("--phone-ram-mib", type=int, help="Physical RAM in MiB (defaults to Android MemTotal)")
    args = parser.parse_args()
    name = args.session or datetime.now().strftime("%d-%m-%Y-%H-%M-%S")
    try:
        if datetime.strptime(name, "%d-%m-%Y-%H-%M-%S").strftime("%d-%m-%Y-%H-%M-%S") != name:
            raise ValueError
    except ValueError:
        parser.error("session must use DD-MM-YYYY-HH-MM-SS")
    session = ROOT / "benchmarks" / name
    if args.session and not session.is_dir():
        parser.error("existing session directory required with --session")
    session.mkdir(parents=True, exist_ok=bool(args.session))
    command = [args.adb, *(["-s", args.serial] if args.serial else [])]

    def adb(*arguments):
        return subprocess.check_output([*command, *arguments], text=True,
                                       stderr=subprocess.STDOUT, timeout=15)

    run = Collection(adb, session)
    try:
        run.metadata = device_metadata(adb, args)
        run.collect(command)
    except (OSError, ValueError, KeyError, RuntimeError, subprocess.SubprocessError) as error:
        run.errors.append(str(error))
    except KeyboardInterrupt:
        run.errors.append("Collection interrupted")
    if run.timings_path:
        try:
            run.pull_timings(run.timings_path)
        except (OSError, ValueError, subprocess.SubprocessError) as error:
            run.errors.append(f"Could not retrieve timing CSV: {error}")
    run.save()
    print(f"{'Incomplete' if run.errors else 'Complete'} results in {session}")
    for error in run.errors:
        print(error)
    return int(bool(run.errors))


if __name__ == "__main__":
    raise SystemExit(main())
