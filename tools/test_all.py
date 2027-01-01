#!/usr/bin/env python3
"""
Run every headless Node test in devices/*/test_*.js (or only the names passed on the CLI).

Usage:
    python tools/test_all.py
    python tools/test_all.py CueSampler
"""
from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEVICES_DIR = ROOT / "devices"


def main(argv: list[str]) -> int:
    wanted = [a.lower() for a in argv]
    node = shutil.which("node")
    if not node:
        print("ERROR: node not found in PATH")
        return 1

    shared_tests = sorted((ROOT / "shared").glob("**/test_*.js")) if (ROOT / "shared").is_dir() else []
    device_tests = sorted(DEVICES_DIR.glob("*/test_*.js"))
    if wanted:
        device_tests = [t for t in device_tests if t.parent.name.lower() in wanted]
    tests = shared_tests + device_tests
    if not tests:
        print(f"No tests found in {DEVICES_DIR} or shared/" + (f" matching {wanted}" if wanted else ""))
        print("If this is a fresh clone, initialize submodules first: git submodule update --init --recursive")
        return 1

    failed: list[str] = []
    sync_script = ROOT / "tools" / "sync_live_ui.py"
    if sync_script.is_file():
        print("==> tools/sync_live_ui.py --check", flush=True)
        result = subprocess.run([sys.executable, str(sync_script), "--check"], cwd=str(ROOT))
        if result.returncode != 0:
            failed.append("tools/sync_live_ui.py --check")
    for test in tests:
        try:
            label = str(test.relative_to(ROOT))
        except ValueError:
            label = test.name
        print(f"==> {label}", flush=True)
        result = subprocess.run([node, str(test)], cwd=str(test.parent))
        if result.returncode != 0:
            failed.append(label)

    print(f"\nPassed {len(tests) - len([f for f in failed if f != 'tools/sync_live_ui.py --check'])}/{len(tests)} test file(s)")
    if failed:
        print("FAILED: " + ", ".join(failed))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
