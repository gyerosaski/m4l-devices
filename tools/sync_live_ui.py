#!/usr/bin/env python3
"""
Synchronizuj wspólny pakiet Live UI (shared/js/live-ui) do dokumentacji device'ów.

Każdy device jest osobnym repo (submoduł), a jego dokumentacja musi działać samodzielnie
(offline / GitHub Pages), więc dostaje vendored kopię pakietu w docs/vendor/live-ui.

Użycie:
    python tools/sync_live_ui.py                 # synchronizuj wszystkie wpisy CONSUMERS
    python tools/sync_live_ui.py Metamorphosis   # tylko wybrany device
    python tools/sync_live_ui.py --check         # sprawdź zgodność kopii z shared/ (bez zapisu)
"""
from __future__ import annotations

import hashlib
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "shared" / "js" / "live-ui"

# device -> katalog vendored w repo device'a (względem ROOT huba)
CONSUMERS = {
    "Metamorphosis": "devices/Metamorphosis/docs/vendor/live-ui",
}

# Pliki runtime pakietu kopiowane do device'ów (testy i example zostają w hubie).
RUNTIME_FILES = [
    "live-ui-theme.js",
    "live-ui-draw.js",
    "live-ui-display.js",
    "live-ui-device.js",
    "live-ui.css",
    "fonts.css",
    "fonts/Roboto-latin-var.woff2",
    "fonts/Roboto-LICENSE.txt",
    "README.md",
]


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def manifest_text(hashes: dict[str, str]) -> str:
    lines = [
        "# VENDORED — Live UI",
        "",
        "Kopia wspólnego pakietu z huba `m4l-devices/shared/js/live-ui/`.",
        "Nie edytuj plików w tym katalogu — zmieniaj `shared/js/live-ui/` i uruchom",
        "`python tools/sync_live_ui.py` w hubie.",
        "",
        "| Plik | SHA-256 |",
        "|---|---|",
    ]
    for name in RUNTIME_FILES:
        lines.append(f"| `{name}` | `{hashes[name]}` |")
    lines.append("")
    return "\n".join(lines)


def sync_one(device: str, check: bool) -> tuple[bool, list[str]]:
    dest = ROOT / CONSUMERS[device]
    errors: list[str] = []
    hashes: dict[str, str] = {}
    for rel in RUNTIME_FILES:
        src = SRC / rel
        if not src.is_file():
            errors.append(f"brak pliku źródłowego: shared/js/live-ui/{rel}")
            continue
        hashes[rel] = sha256_file(src)
        dst = dest / rel
        if not dst.is_file():
            errors.append(f"brak pliku w vendored kopii: {dst.relative_to(ROOT)}")
            continue
        if sha256_file(dst) != hashes[rel]:
            errors.append(f"rozjazd pliku: {dst.relative_to(ROOT)} (uruchom sync_live_ui.py)")
    manifest = dest / "VENDORED.md"
    expected_manifest = manifest_text(hashes) if len(hashes) == len(RUNTIME_FILES) else None
    if expected_manifest is not None:
        if not manifest.is_file():
            errors.append(f"brak manifestu: {manifest.relative_to(ROOT)}")
        elif manifest.read_text(encoding="utf-8") != expected_manifest:
            errors.append(f"rozjazd manifestu: {manifest.relative_to(ROOT)}")
    if check:
        return (len(errors) == 0), errors
    if errors and any("brak pliku źródłowego" in e for e in errors):
        return False, errors
    # zapis kopii
    for rel in RUNTIME_FILES:
        src = SRC / rel
        if not src.is_file():
            continue
        dst = dest / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, dst)
    dest.mkdir(parents=True, exist_ok=True)
    manifest.write_text(manifest_text(hashes), encoding="utf-8")
    return True, []


def main(argv: list[str]) -> int:
    check = "--check" in argv
    names = [a for a in argv if not a.startswith("-")]
    if names:
        unknown = [n for n in names if n not in CONSUMERS]
        if unknown:
            print("Nieznany konsument: " + ", ".join(unknown) + " (dostępni: " + ", ".join(CONSUMERS) + ")")
            return 2
        targets = names
    else:
        targets = list(CONSUMERS)

    ok = True
    for device in targets:
        good, errors = sync_one(device, check)
        if check:
            if good:
                print(f"OK   {device}: {CONSUMERS[device]} zgodne z shared/js/live-ui")
            else:
                ok = False
                print(f"DRIFT {device}: {CONSUMERS[device]}")
                for e in errors:
                    print("  - " + e)
        else:
            if not good:
                ok = False
                for e in errors:
                    print("ERROR " + e)
            else:
                print(f"SYNC {device}: shared/js/live-ui -> {CONSUMERS[device]}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
