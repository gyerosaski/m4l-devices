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

    tests = sorted(DEVICES_DIR.glob("*/test_*.js"))
    if wanted:
        tests = [t for t in tests if t.parent.name.lower() in wanted]
    if not tests:
        print(f"No tests found in {DEVICES_DIR}" + (f" matching {wanted}" if wanted else ""))
        print("If this is a fresh clone, initialize submodules first: git submodule update --init --recursive")
        return 1

    failed: list[str] = []
    for test in tests:
        print(f"==> {test.relative_to(ROOT)}", flush=True)
        result = subprocess.run([node, str(test)], cwd=str(test.parent))
        if result.returncode != 0:
            failed.append(str(test.relative_to(ROOT)))

    print(f"\nPassed {len(tests) - len(failed)}/{len(tests)} test file(s).")
    if failed:
        print("FAILED: " + ", ".join(failed))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
