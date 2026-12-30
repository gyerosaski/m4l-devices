#!/usr/bin/env python3
"""Generate and install native Ableton Live .adv presets for Metamorphosis.

Usage (from the repository root or this folder):
    python build_presets.py                 # rebuild devices/Metamorphosis/presets/*.adv
    python build_presets.py --check         # verify generated files match presets.json
    python build_presets.py --install       # rebuild and copy to Live User Library
    python build_presets.py --user-library "D:/Ableton/User Library"

The .adv files are native Live 12 MxDeviceMidiEffect presets (gzip-compressed XML).
They are built from presets/_template.adv.tmpl (a preset saved by Live 12.4.17 for this
device) so the Live schema and the 22-parameter M4L wrapper stay authentic.
"""
from __future__ import annotations

import argparse
import gzip
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).resolve().parent
PRESETS_DIR = HERE / "presets"
DEFS_FILE = HERE / "presets.json"
TEMPLATE_FILE = PRESETS_DIR / "_template.adv.tmpl"
AMXD_NAME = "Metamorphosis.amxd"

REL_PATCH = "Presets/MIDI Effects/Max MIDI Effect/Metamorphosis/Metamorphosis.amxd"
REL_PRESET_DIR = "Presets/MIDI Effects/Max MIDI Effect/Metamorphosis"
USER_LIBRARY_REL = Path("Presets/MIDI Effects/Max MIDI Effect/Metamorphosis")

RATE_OPTIONS = ["1/32", "1/16", "1/8", "1/4", "1/2"]
RATE_MODE_OPTIONS = ["Straight", "Triplet", "Dotted"]
SHAPE_OPTIONS = [
    "Up", "Down", "UpDown", "DownUp", "OutIn", "InOut",
    "Trill", "Wave", "Rock", "Pedal", "Fifth", "Block",
]

# (key in presets.json, XML parameter Name, min, max, default, enum options or None)
PARAM_SCHEMA = [
    ("octaves", "Octaves", 1, 3, 2, None),
    ("startnotes", "Start Notes", 1, 12, 2, None),
    ("targetnotes", "Target Notes", 1, 12, 6, None),
    ("evolvebars", "Evolve Bars", 1, 16, 2, None),
    ("driftbars", "Drift Bars", 0, 16, 4, None),
    ("driftsteps", "Drift Steps", 1, 8, 1, None),
    ("aon", "A On", 0, 1, 1, ["Off", "On"]),
    ("arate", "A Rate", 0, 4, 2, RATE_OPTIONS),
    ("aratemode", "A Rate Mode", 0, 2, 0, RATE_MODE_OPTIONS),
    ("ashape", "A Shape", 0, 11, 0, SHAPE_OPTIONS),
    ("aphase", "A Phase", 0, 15, 0, None),
    ("agate", "A Gate", 5, 200, 70, None),
    ("aoct", "A Octave", -2, 2, 0, None),
    ("bon", "B On", 0, 1, 1, ["Off", "On"]),
    ("brate", "B Rate", 0, 4, 1, RATE_OPTIONS),
    ("bratemode", "B Rate Mode", 0, 2, 0, RATE_MODE_OPTIONS),
    ("bshape", "B Shape", 0, 11, 2, SHAPE_OPTIONS),
    ("bphase", "B Phase", 0, 15, 0, None),
    ("bgate", "B Gate", 5, 200, 55, None),
    ("boct", "B Octave", -2, 2, 0, None),
    ("velocity", "Velocity", 1, 127, 96, None),
    ("accent", "Accent", 0, 40, 12, None),
]
PARAM_KEYS = [row[0] for row in PARAM_SCHEMA]
PARAM_COUNT = len(PARAM_SCHEMA)
NAME_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9 .()-]*$")


def default_user_library() -> Path:
    return Path.home() / "Documents" / "Ableton" / "User Library"


def fail(message: str) -> None:
    raise SystemExit("ERROR: " + message)


def load_defs() -> list[dict]:
    if not DEFS_FILE.exists():
        fail(f"missing {DEFS_FILE}")
    data = json.loads(DEFS_FILE.read_text(encoding="utf-8"))
    if data.get("device") != "Metamorphosis":
        fail("presets.json: device must be 'Metamorphosis'")
    presets = data.get("presets")
    if not isinstance(presets, list) or len(presets) != 12:
        fail("presets.json: exactly 12 presets are required")

    seen_ids: set[str] = set()
    seen_names: set[str] = set()
    for pos, preset in enumerate(presets, 1):
        if not isinstance(preset, dict):
            fail(f"preset #{pos}: must be an object")
        pid = preset.get("id")
        name = preset.get("name")
        desc = preset.get("description", "")
        if not isinstance(pid, str) or not re.match(r"^\d{2}$", pid):
            fail(f"preset #{pos}: id must be two digits")
        if pid != f"{pos:02d}":
            fail(f"preset #{pos}: id must be {pos:02d}, got {pid!r}")
        if not isinstance(name, str) or not NAME_RE.match(name):
            fail(f"preset #{pid}: invalid name {name!r} (ASCII filename-safe)")
        if not isinstance(desc, str):
            fail(f"preset #{pid}: description must be a string")
        if pid in seen_ids or name.lower() in seen_names:
            fail(f"preset #{pid}: duplicate id or name")
        seen_ids.add(pid)
        seen_names.add(name.lower())
        params = preset.get("params")
        if not isinstance(params, dict) or set(params) != set(PARAM_KEYS):
            fail(f"preset #{pid}: params must contain exactly the 22 parameter keys")
        for key, _xml_name, lo, hi, _default, options in PARAM_SCHEMA:
            value = params[key]
            if isinstance(value, bool) or not isinstance(value, int):
                fail(f"preset #{pid}: {key} must be an integer")
            if not (lo <= value <= hi):
                fail(f"preset #{pid}: {key}={value} outside {lo}..{hi}")
            if options is not None and not (0 <= value < len(options)):
                fail(f"preset #{pid}: {key}={value} outside options 0..{len(options) - 1}")
    return presets


def preset_filename(preset: dict) -> str:
    return f"{preset['id']} {preset['name']}.adv"


def read_template() -> str:
    if not TEMPLATE_FILE.exists():
        fail(f"missing template {TEMPLATE_FILE}")
    try:
        raw = gzip.decompress(TEMPLATE_FILE.read_bytes())
    except OSError as exc:
        fail(f"template is not valid gzip: {exc}")
    text = raw.decode("utf-8")
    if not text.lstrip().startswith("<?xml"):
        fail("template is not XML")
    validate_template(text)
    return text


def _xml_manual(block: ET.Element) -> int | None:
    node = block.find("Timeable/Manual")
    if node is None:
        return None
    try:
        return int(node.get("Value", ""))
    except ValueError:
        return None


def validate_template(text: str) -> None:
    try:
        root = ET.fromstring(text)
    except ET.ParseError as exc:
        fail(f"template XML parse error: {exc}")
    if root.tag != "Ableton":
        fail("template root is not <Ableton>")
    device = root.find("MxDeviceMidiEffect")
    if device is None:
        fail("template is not a MxDeviceMidiEffect preset")
    params = device.findall("ParameterList/ParameterList/*")
    if len(params) != PARAM_COUNT:
        fail(f"template has {len(params)} parameters, expected {PARAM_COUNT}")
    for idx, (row, el) in enumerate(zip(PARAM_SCHEMA, params)):
        key, xml_name, lo, hi, default, options = row
        name_el = el.find("Index")
        if name_el is None or name_el.get("Value") != str(idx):
            fail(f"template parameter #{idx}: unexpected Index")
        got_name = el.find("Name")
        if got_name is None or got_name.get("Value") != xml_name:
            fail(f"template parameter #{idx}: Name is not {xml_name!r}")
        if el.find("MinValue").get("Value") != str(lo) or el.find("MaxValue").get("Value") != str(hi):
            fail(f"template parameter #{idx} ({key}): range mismatch")
        if el.find("Default").get("Value") != str(default):
            fail(f"template parameter #{idx} ({key}): default mismatch")
        if _xml_manual(el) is None:
            fail(f"template parameter #{idx} ({key}): missing Timeable/Manual")
        names = [n.find("Name").get("Value") for n in el.findall("Names/Name")]
        if options is not None and names != options:
            fail(f"template parameter #{idx} ({key}): enum mismatch {names!r} != {options!r}")
        if options is None and names:
            fail(f"template parameter #{idx} ({key}): unexpected enum names")
    patch_ref = device.find("PatchSlot/Value/MxPatchRef/FileRef")
    if patch_ref is None or patch_ref.find("RelativePath").get("Value") != REL_PATCH:
        fail("template PatchSlot relative path does not point to Metamorphosis.amxd")
    if device.find("LastPresetRef/Value/FilePresetRef/FileRef") is None:
        fail("template has no LastPresetRef/FilePresetRef")


def set_manual_value(text: str, index: int, value: int) -> str:
    tag = r"MxD(?:Int|Enum|Float)Parameter"
    pattern = re.compile(
        rf'(<{tag} Id="{index}">)(.*?)(</{tag}>)',
        re.S,
    )
    matches = list(pattern.finditer(text))
    if len(matches) != 1:
        fail(f"template parameter Id={index}: expected one block, found {len(matches)}")
    block = matches[0].group(2)
    manual_re = re.compile(r'(<Timeable>[\s\S]*?<Manual Value=")(-?\d+)(")')
    new_block, count = manual_re.subn(rf"\g<1>{value}\g<3>", block, count=1)
    if count != 1:
        fail(f"template parameter Id={index}: cannot locate Timeable/Manual")
    return text[:matches[0].start(2)] + new_block + text[matches[0].end(2):]


def replace_block_inner(text: str, tag: str, fn) -> str:
    pattern = re.compile(rf"(<{tag}>)([\s\S]*?)(</{tag}>)")
    match = pattern.search(text)
    if not match:
        fail(f"template: <{tag}> block not found")
    inner = fn(match.group(2))
    return text[:match.start(2)] + inner + text[match.end(2):]


def replace_attr(inner: str, tag: str, value: str, *, count: int = 1) -> tuple[str, int]:
    pattern = re.compile(rf'(<{tag} Value=")[^"]*(")')
    return pattern.subn(lambda m: m.group(1) + value + m.group(2), inner, count=count)


def patch_metadata(text: str, preset: dict, user_library: Path, amxd_size: int, amxd_mtime: int) -> str:
    filename = preset_filename(preset)
    rel_preset = f"{REL_PRESET_DIR}/{filename}"
    abs_amxd = (user_library / REL_PATCH).as_posix()
    abs_preset = (user_library / rel_preset).as_posix()

    def patch_slot(inner: str) -> str:
        inner, n1 = replace_attr(inner, "RelativePath", REL_PATCH)
        inner, n2 = replace_attr(inner, "Path", abs_amxd)
        inner, n3 = replace_attr(inner, "OriginalFileSize", str(amxd_size))
        inner = re.sub(r'(<LastModDate Value=")[^"]*(")', rf"\g<1>{amxd_mtime}\g<2>", inner, count=1)
        if not (n1 and n2 and n3):
            fail("template PatchSlot: missing file reference fields")
        return inner

    def last_preset_ref(inner: str) -> str:
        inner, n1 = replace_attr(inner, "RelativePath", rel_preset)
        inner, n2 = replace_attr(inner, "Path", abs_preset)
        inner, _ = replace_attr(inner, "OriginalFileSize", "0")
        inner, _ = replace_attr(inner, "OriginalCrc", "0")
        if not (n1 and n2):
            fail("template LastPresetRef: missing file reference fields")
        return inner

    text = replace_block_inner(text, "PatchSlot", patch_slot)
    text = replace_block_inner(text, "LastPresetRef", last_preset_ref)
    text, count = re.subn(
        r'(<UserName Value=")[^"]*(")',
        lambda m: m.group(1) + preset["name"] + m.group(2),
        text,
        count=1,
    )
    if count != 1:
        fail("template: missing UserName")
    return text


def build_presets(user_library: Path) -> dict[str, bytes]:
    presets = load_defs()
    template = read_template()

    amxd_candidates = [user_library / REL_PATCH, HERE / AMXD_NAME]
    amxd = next((p for p in amxd_candidates if p.exists()), None)
    if amxd is None:
        fail("Metamorphosis.amxd not found in User Library or next to build_presets.py")
    stat = amxd.stat()
    amxd_size = stat.st_size
    amxd_mtime = int(stat.st_mtime)

    out: dict[str, bytes] = {}
    for preset in presets:
        text = template
        for idx, (key, *_rest) in enumerate(PARAM_SCHEMA):
            text = set_manual_value(text, idx, preset["params"][key])
        text = patch_metadata(text, preset, user_library, amxd_size, amxd_mtime)
        # Validate the resulting XML before compressing.
        try:
            root = ET.fromstring(text)
        except ET.ParseError as exc:
            fail(f"preset {preset_filename(preset)}: XML parse error: {exc}")
        params = root.find("MxDeviceMidiEffect/ParameterList/ParameterList")
        if params is None or len(params) != PARAM_COUNT:
            fail(f"preset {preset_filename(preset)}: parameter list corrupted")
        for el, (key, *_rest) in zip(params, PARAM_SCHEMA):
            if _xml_manual(el) != preset["params"][key]:
                fail(f"preset {preset_filename(preset)}: Manual mismatch for {key}")
        xml_bytes = text.encode("utf-8")
        out[preset_filename(preset)] = gzip.compress(xml_bytes, compresslevel=9, mtime=0)
    return out


def cmd_build(files: dict[str, bytes]) -> None:
    PRESETS_DIR.mkdir(parents=True, exist_ok=True)
    for name, data in files.items():
        (PRESETS_DIR / name).write_bytes(data)
    print(f"Wrote {len(files)} presets to {PRESETS_DIR}")


def cmd_check(files: dict[str, bytes]) -> int:
    ok = True
    expected = set(files)
    actual = {p.name for p in PRESETS_DIR.glob("*.adv")}
    for name in sorted(expected):
        path = PRESETS_DIR / name
        if not path.exists():
            print(f"MISSING {path}")
            ok = False
        elif path.read_bytes() != files[name]:
            print(f"DIFF    {path}")
            ok = False
    for name in sorted(actual - expected):
        print(f"EXTRA   {PRESETS_DIR / name}")
        ok = False
    if ok:
        print(f"OK: {len(files)} generated presets match presets.json")
        return 0
    print("Preset check failed. Run: python build_presets.py")
    return 1


def cmd_install(files: dict[str, bytes], user_library: Path) -> None:
    target_dir = user_library / USER_LIBRARY_REL
    if not target_dir.exists():
        fail(f"Live preset folder does not exist: {target_dir} (install the device first)")
    if not (target_dir / AMXD_NAME).exists():
        fail(f"{AMXD_NAME} not found in {target_dir}")
    for name, data in files.items():
        (target_dir / name).write_bytes(data)
    print(f"Installed {len(files)} presets to {target_dir}")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Build native Ableton .adv presets for Metamorphosis")
    parser.add_argument("--check", action="store_true", help="verify generated .adv files match presets.json")
    parser.add_argument("--install", action="store_true", help="copy generated presets into Live User Library")
    parser.add_argument(
        "--user-library",
        type=Path,
        default=default_user_library(),
        help="Ableton User Library root (default: %(default)s)",
    )
    args = parser.parse_args(argv)
    user_library = args.user_library.expanduser()
    files = build_presets(user_library)
    if args.check:
        return cmd_check(files)
    cmd_build(files)
    if args.install:
        cmd_install(files, user_library)
    return 0


if __name__ == "__main__":
    sys.exit(main())
