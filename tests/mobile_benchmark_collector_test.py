import csv
from pathlib import Path
import tempfile
import time
import unittest

from tools import collect_mobile_benchmark as collector


class CollectorTest(unittest.TestCase):
    def test_timing_and_memory_share_session_and_preserve_incomplete_results(self):
        with tempfile.TemporaryDirectory() as directory:
            session = Path(directory)
            now = time.monotonic()
            scenarios = dict(scenario_id="same", model="SPATIAL_SIR", width=9, height=9,
                             planted=81, infected=1, timed_count=2)

            def adb(*args):
                if args[0] == "pull":
                    with Path(args[-1]).open("w", newline="") as stream:
                        writer = csv.writer(stream)
                        writer.writerow(collector.header("timings"))
                        writer.writerow(("timing", "same", "SPATIAL_SIR", 9, 9, 81, 1, "", 1, 42))
                        writer.writerow(("other", "same", "SPATIAL_SIR", 9, 9, 81, 1, "", 2, 88))
                if "dumpsys" in args:
                    return " TOTAL PSS: 1,234 TOTAL RSS: 2345"

            timing = collector.Collection(adb, session)
            timing.event("STARTUP", dict(run_id="timing", pid=5, mode="TIMING", godot_version="4.7"), now)
            timing.event("SCENARIO", dict(run_id="timing", **scenarios), now)
            timing.event("COMPLETE", dict(run_id="timing", status="complete", timings_path="/timings.csv"), now)
            timing.pull_timings(timing.timings_path)
            timing.save()
            self.assertTrue(timing.errors)
            self.assertEqual(len(collector.read_rows(session / "timings.csv", "timings")), 1)

            memory = collector.Collection(adb, session)
            memory.event("STARTUP", dict(run_id="memory", pid=6, mode="MEMORY", godot_version="4.7"), now)
            memory.event("SCENARIO", dict(run_id="memory", **scenarios), now)
            for phase, scenario in (("startup", ""), ("fixture", "same")):
                memory.event("BASELINE", dict(run_id="memory", phase=phase, scenario_id=scenario,
                                              token="token", ack_path="/path with spaces/ack"), now)
            memory.sample("workload", "same")
            memory.event("WORKLOAD_END", dict(run_id="memory", scenario_id="same"), now)
            memory.event("COMPLETE", dict(run_id="memory", status="complete", timings_path=""), now)
            memory.save()
            self.assertTrue(memory.errors)
            runs = collector.read_rows(session / "runs.csv", "runs")
            self.assertEqual([row["run_id"] for row in runs], ["timing", "memory"])
            samples = collector.read_rows(session / "memory.csv", "memory")
            self.assertEqual([row["scenario_id"] for row in samples], ["", "same", "same"])
            self.assertTrue(all(row["process_pss_kib"] == "1234" for row in samples))
            self.assertIn("Incomplete", (session / "summary.md").read_text())

    def test_pss_formats(self):
        self.assertEqual(collector.parse_pss(" TOTAL     5145   42   85"), 5145)
        with self.assertRaises(ValueError):
            collector.parse_pss("No process found")


if __name__ == "__main__":
    unittest.main()
