import argparse
from pathlib import Path
import subprocess


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Run the project's GUT tests in headless Godot.",
        epilog="Combine flags to select multiple suites. With no flags, run all suites.",
    )
    parser.add_argument("--unit", action="store_true", help="Run tests/unit.")
    parser.add_argument(
        "--integration", action="store_true", help="Run tests/integration."
    )
    parser.add_argument("--e2e", action="store_true", help="Run tests/end-to-end.")
    args = parser.parse_args()

    project_root = Path(__file__).resolve().parents[1]
    suites = {
        "res://tests/unit": args.unit,
        "res://tests/integration": args.integration,
        "res://tests/end-to-end": args.e2e,
    }
    directories = [directory for directory, selected in suites.items() if selected]
    if not directories:
        directories = list(suites)

    result = subprocess.run(
        [
            "godot",
            "--headless",
            "--path",
            str(project_root),
            "--script",
            "res://addons/gut/gut_cmdln.gd",
            f"-gdir={','.join(directories)}",
            "-gexit",
        ]
    )
    return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())
