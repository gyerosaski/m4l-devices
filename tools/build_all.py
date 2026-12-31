#!/usr/bin/env python3
"""
Build every device in devices/*/build_device.py (or only the names passed on the CLI).

Usage:
    python tools/build_all.py
    python tools/build_all.py CueSampler
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEVICES_DIR = ROOT / "devices"


def main(argv: list[str]) -> int:
    wanted = [a.lower() for a in argv]
    scripts = sorted(DEVICES_DIR.glob("*/build_device.py"))
    if wanted:
        scripts = [s for s in scripts if s.parent.name.lower() in wanted]
    if not scripts:
        print(f"No devices found in {DEVICES_DIR}" + (f" matching {wanted}" if wanted else ""))
        print("If this is a fresh clone, initialize submodules first: git submodule update --init --recursive")
        return 1

    failed: list[str] = []
    for script in scripts:
        print(f"==> {script.parent.name}", flush=True)
        result = subprocess.run([sys.executable, str(script)], cwd=str(script.parent))
        if result.returncode != 0:
            failed.append(script.parent.name)

    print(f"\nBuilt {len(scripts) - len(failed)}/{len(scripts)} device(s).")
    if failed:
        print("FAILED: " + ", ".join(failed))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
