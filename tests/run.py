"""Run all Bannerfall checks. Godot may report script errors with status zero."""
from pathlib import Path
import os
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
ENGINE = os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"


def run(label, command, marker=None):
    print(label, flush=True)
    result = subprocess.run(command, cwd=ROOT, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, timeout=180)
    output = re.sub(r"\x1b\[[0-9;]*m", "", result.stdout)
    if (result.returncode or "ERROR:" in output or "WARNING:" in output
            or (marker and marker not in output)):
        print(output)
        raise SystemExit(f"{label} failed or did not complete")
    if marker:
        print(next(line for line in output.splitlines() if marker in line), flush=True)


if __name__ == "__main__":
    run("Map and assets", [sys.executable, "tests/check.py"], "pairs")
    godot = [ENGINE, "--headless"]
    run("Godot import", godot + ["--editor", "--import"])
    suites = sorted((ROOT / "tests").glob("*_test.gd"))
    for suite in suites:
        script = str(suite.relative_to(ROOT))
        run(script, godot + ["--script", script], "passed")
    restart = godot + ["--script", "tests/restart.gd"]
    run("F5", restart + ["--", "--write-test"], "Quicksaved across process boundary")
    run("F9", restart, "Quickloaded across process boundary")
    run("Test roster startup", godot + ["--quit-after", "120"])
    run("Campaign startup", godot + ["--quit-after", "120", "--", "--campaign"])
    print(f"All {len(suites)} Godot suites and startup checks passed")
