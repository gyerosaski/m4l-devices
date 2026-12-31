#!/usr/bin/env python3
"""
Run the in-Live acceptance checks (Windows harness fork) for one or all devices.

Usage:
    python tools/test_live.py CueSampler [--keep]
    python tools/test_live.py

Requirements:
    - the sibling harness fork D:\\repozytoria\\ableton-live-test-harness (or set LIVE_HARNESS),
      its AbletonOSC Remote Script installed and selected as a Control Surface in Live,
    - Live open on a disposable set (the check creates and removes its own tracks),
    - a dev build: python devices/CueSampler/build_device.py --dev,
    - the device folder added to Live Places (node harness/add-place.js <device dir>, Live quit),
    - fixtures: node devices/CueSampler/tests/live/fixtures/make_fixtures.js (committed ones work too).
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_HARNESS = ROOT.parent / "ableton-live-test-harness" / "harness"


def main(argv: list[str]) -> int:
    node = shutil.which("node")
    if not node:
        print("ERROR: node not found in PATH")
        return 1
    harness = Path(os.environ.get("LIVE_HARNESS", str(DEFAULT_HARNESS)))
    if not (harness / "live.js").is_file():
        print(f"ERROR: harness not found at {harness} (set LIVE_HARNESS to the harness folder)")
        return 1

    wanted: list[str] = []
    keep = False
    for a in argv:
        if a == "--keep":
            keep = True
        elif a.startswith("--"):
            print(f"ERROR: unknown option {a}")
            return 1
        else:
            wanted.append(a)

    checks = sorted(ROOT.glob("devices/*/tests/live/*-check.js"))
    if wanted:
        checks = [c for c in checks if c.parents[2].name.lower() in {w.lower() for w in wanted}]
    if not checks:
        print("No in-Live checks found" + (f" for {wanted}" if wanted else ""))
        print("If this is a fresh clone, initialize submodules first: git submodule update --init --recursive")
        return 1

    env = dict(os.environ)
    env["LIVE_HARNESS"] = str(harness)
    failed: list[str] = []
    for check in checks:
        rel = check.relative_to(ROOT)
        print(f"==> {rel}", flush=True)
        cmd = [node, str(check)] + (["--keep"] if keep else [])
        result = subprocess.run(cmd, cwd=str(check.parent), env=env)
        if result.returncode != 0:
            failed.append(str(rel))

    print(f"\nPassed {len(checks) - len(failed)}/{len(checks)} in-Live check(s).")
    if failed:
        print("FAILED: " + ", ".join(failed))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
