"""Exercise the launcher-to-helper boundary with a private, inert executable."""
from collections import Counter
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time


def check(editor, helper, events, script, marker, expected):
    events.mkdir()
    result = subprocess.run(
        [editor, "--headless", "-debug", "--script", script, "--quit-after", "240"],
        env=dict(os.environ, NOVR_TEST_HELPER=str(helper), NOVR_TEST_EVENTS=str(events)),
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=60,
    )
    log = result.stdout.decode("utf-8", "replace")
    print(log, flush=True)
    if result.returncode or "ERROR:" in log or "SCRIPT ERROR" in log or marker not in log:
        raise SystemExit(f"{script} failed (exit {result.returncode})")
    # focuslauncher runs asynchronously. Wait for its child processes to record.
    deadline = time.monotonic() + 5
    while True:
        actual = Counter(p.name.split("-")[0] for p in events.iterdir())
        if actual == expected:
            print(f"{script} helper calls verified {dict(actual)}")
            return
        if time.monotonic() >= deadline:
            raise SystemExit(f"{script} expected {expected}, got {dict(actual)}")
        time.sleep(0.05)


with tempfile.TemporaryDirectory(prefix="helper probe ") as temp:
    root = Path(temp)
    helper = root / ("probe.exe" if os.name == "nt" else "probe")
    subprocess.run(["g++", "-std=c++17", "-static", "tests/helper_probe.cpp",
                    "-o", helper], check=True)
    check(sys.argv[1], helper, root / "input", "check_remap.gd", "Input checks passed",
          {"focusgame": 19, "focuslauncher": 7})
    check(sys.argv[1], helper, root / "slots", "check_slot_load.gd", "Slot checks passed",
          {"exec": 3})
