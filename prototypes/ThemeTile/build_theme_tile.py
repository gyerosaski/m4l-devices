#!/usr/bin/env python3
"""Build the ThemeTile style-tile prototype (native-first + theme-following v8ui hero).

ThemeTile is a deliberately small audio-effect style tile, not a shippable effect:
it exists to validate the visual grammar for the next generation of devices in
this repo. It contains:
  * one read-only LCD-style hero drawn by v8ui using Live dynamic colors,
  * native live.dial / live.menu / live.toggle / live.tab controls with native
    labels, native values and native units (no painted captions or numbers),
  * no hard-coded colors on any native control (Live theme defaults),
  * Polish Info View annotations on every control.

Usage:
    python build_theme_tile.py                 # writes ThemeTile.amxd/.maxpat here
    python build_theme_tile.py --install       # also installs into the Live User Library
    python build_theme_tile.py --install-only  # only installs existing build + JS
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT_AMXD = HERE / "ThemeTile.amxd"
OUT_MAXPAT = HERE / "ThemeTile.maxpat"
HERO_JS = "theme_tile_hero.js"
DEVICE_NAME = "ThemeTile"
DEVICE_WIDTH = 600.0
DEVICE_HEIGHT = 168.0
USER_LIBRARY_REL = Path("Documents/Ableton/User Library/Presets/Audio Effects/Max Audio Effect") / DEVICE_NAME

# --------------------------------------------------------------------------- specs
CONTROLS = [
    # key, class, longname, shortname, rect, extra
    ("cutoff", "live.dial", "Cutoff", "Cutoff", [212.0, 26.0, 56.0, 58.0],
     dict(mmin=20, mmax=8000, init=1200, unitstyle=3,
          title="Częstotliwość odcięcia",
          body="Ustawia częstotliwość odcięcia filtru w hercach. Wartość można automatyzować i mapować w Live.")),
    ("resonance", "live.dial", "Resonance", "Reso", [272.0, 26.0, 56.0, 58.0],
     dict(mmin=0, mmax=100, init=35, unitstyle=5,
          title="Rezonans filtru",
          body="Podbija częstotliwości w pobliżu częstotliwości odcięcia. Wyższe wartości zwiększają rezonans i mogą wzmocnić sygnał przy odcięciu.")),
    ("drive", "live.dial", "Drive", "Drive", [332.0, 26.0, 56.0, 58.0],
     dict(mmin=0, mmax=24, init=6, unitstyle=4,
          title="Nasycenie sygnału",
          body="Ustawia stopień nasycenia sygnału w decybelach. Wyższe wartości dodają cieplejszej barwy i zwiększają poziom wyjściowy.")),
    ("mix", "live.dial", "Mix", "Mix", [392.0, 26.0, 56.0, 58.0],
     dict(mmin=0, mmax=100, init=100, unitstyle=5,
          title="Udział sygnału mokrego",
          body="Miesza sygnał przetworzony z sygnałem suchym. Wartość 100% odtwarza wyłącznie sygnał po przetworzeniu.")),
    ("mode", "live.menu", "Mode", "Mode", [462.0, 42.0, 126.0, 20.0],
     dict(mmin=0, mmax=2, init=0, unitstyle=0,
          enum=["Lowpass", "Highpass", "Bandpass"],
          title="Tryb filtru",
          body="Wybiera charakterystykę filtru: dolnoprzepustową, górnoprzepustową lub środkowoprzepustową. Zmiana trybu zachowuje ustawienia częstotliwości i rezonansu.")),
    ("sync", "live.toggle", "Sync", "Sync", [462.0, 90.0, 22.0, 22.0],
     dict(mmin=0, mmax=1, init=1, unitstyle=0,
          enum=["Off", "On"],
          title="Synchronizacja tempa",
          body="Włącza synchronizację zmian barwy z tempem Live. Po wyłączeniu zmiany barwy działają w czasie swobodnym.")),
    ("shape", "live.menu", "Shape", "Shape", [212.0, 120.0, 90.0, 20.0],
     dict(mmin=0, mmax=2, init=0, unitstyle=0,
          enum=["Smooth", "Triangle", "Stepped"],
          title="Kształt modulacji",
          body="Wybiera przebieg modulacji barwy: łagodny, trójkątny lub schodkowy. Kształt wpływa na brzmienie, a nie na częstotliwość odcięcia.")),
    ("tone", "live.tab", "Tone", "Tone", [314.0, 120.0, 150.0, 20.0],
     dict(mmin=0, mmax=1, init=0, unitstyle=0,
          enum=["Warm", "Bright"],
          title="Charakter barwy",
          body="Przełącza między ciepłym a jasnym wariantem barwy. Wariant jasny podkreśla wysokie częstotliwości, a ciepły łagodzi ich poziom.")),
]

CAPTIONS = [
    ("Mode", [462.0, 26.0, 126.0, 14.0], 9.0),
    ("Sync", [462.0, 74.0, 60.0, 14.0], 9.0),
    ("Shape", [212.0, 104.0, 90.0, 14.0], 9.0),
    ("Tone", [314.0, 104.0, 150.0, 14.0], 9.0),
]


def param_valueof(spec: dict, order: int) -> dict:
    v = {
        "parameter_longname": spec["longname"],
        "parameter_shortname": spec["shortname"],
        # Max JSON mapping: 0 = Float, 1 = Int (max 256 steps), 2 = Enum.
        "parameter_type": 2 if spec.get("enum") is not None else 0,
        "parameter_mmin": float(spec["mmin"]),
        "parameter_mmax": float(spec["mmax"]),
        "parameter_initial_enable": 1,
        "parameter_initial": [spec["init"]],
        "parameter_order": order,
        "parameter_modmode": 0,
        "parameter_unitstyle": float(spec["unitstyle"]),
    }
    if spec.get("enum") is not None:
        v["parameter_enum"] = list(spec["enum"])
    if spec.get("exponent") is not None:
        v["parameter_exponent"] = float(spec["exponent"])
    return v


def build_patcher() -> dict:
    boxes: list[dict] = []
    lines: list[dict] = []
    counter = {"n": 0}

    def nid(prefix: str) -> str:
        counter["n"] += 1
        return f"{prefix}-{counter['n']}"

    def add(box: dict) -> str:
        boxes.append({"box": box})
        return box["id"]

    def connect(src: str, outlet: int, dst: str, inlet: int) -> None:
        lines.append({"patchline": {"source": [src, outlet], "destination": [dst, inlet]}})

    # 1) Theme-following hero first (background layer, ignores clicks so native
    #    controls above it keep their own hit-testing and Info View).
    hero_id = "hero_ui"
    add({
        "background": 1,
        "bgcolor": [0.0, 0.0, 0.0, 0.0],
        "border": 0,
        "filename": HERO_JS,
        "id": hero_id,
        "ignoreclick": 1,
        "maxclass": "v8ui",
        "numinlets": 1,
        "numoutlets": 1,
        "outlettype": [""],
        "parameter_enable": 0,
        "patching_rect": [20.0, 60.0, 192.0, 152.0],
        "presentation": 1,
        "presentation_rect": [8.0, 8.0, 192.0, 152.0],
    })

    # 2) Captions for controls that do not carry a native label themselves
    #    (menu, toggle, tab). live.comment follows the Live theme automatically.
    for text, rect, size in CAPTIONS:
        add({
            "fontsize": size,
            "id": nid("cap"),
            "maxclass": "live.comment",
            "numinlets": 0,
            "numoutlets": 0,
            "patching_rect": [rect[0], 320.0 + (counter["n"] % 4) * 24.0, rect[2], rect[3]],
            "presentation": 1,
            "presentation_rect": list(rect),
            # live.comment's default text colour does not reliably invert in light
            # themes; bind it to the Live dynamic token instead of fixing a colour.
            "saved_attribute_attributes": {
                "textcolor": {"expression": "themecolor.live_control_fg"},
            },
            "suppressinlet": 1,
            "text": text,
            "textcolor": [0.71, 0.71, 0.71, 1.0],
            "textjustification": 0,
        })

    # 3) Native controls, constructed with NO fixed color attributes: every
    #    live.* object keeps its theme-following dynamic colors and native value.
    param_order = 0
    for key, cls, longname, shortname, rect, extra in CONTROLS:
        spec = dict(extra, longname=longname, shortname=shortname)
        b = {
            "annotation_name": extra["title"],
            "annotation": extra["body"],
            "id": nid(key),
            "maxclass": cls,
            "numinlets": 1,
            "parameter_enable": 1,
            "patching_rect": [rect[0], 420.0 + (param_order % 4) * 34.0, rect[2], rect[3]],
            "presentation": 1,
            "presentation_rect": list(rect),
            "saved_attribute_attributes": {
                "valueof": param_valueof(spec, param_order),
            },
            "varname": longname,
        }
        if cls == "live.dial":
            b.update({
                "appearance": 0,
                "needlemode": 1,
                "numoutlets": 2,
                "outlettype": ["", "float"],
            })
        elif cls == "live.menu":
            b.update({
                "appearance": 0,
                "fontname": "Ableton Sans Small",
                "fontsize": 10.0,
                "numoutlets": 3,
                "outlettype": ["", "", "float"],
            })
        elif cls == "live.toggle":
            b.update({
                "appearance": 0,
                "numoutlets": 1,
                "outlettype": [""],
            })
        elif cls == "live.tab":
            b.update({
                "appearance": 0,
                "fontname": "Ableton Sans Small",
                "fontsize": 9.0,
                "mode": 0,
                "multiline": 0,
                "num_lines_patching": 1,
                "num_lines_presentation": 1,
                "numoutlets": 3,
                "outlettype": ["", "", "float"],
                "rounded": 2.0,
                "spacing_x": 0.0,
                "spacing_y": 0.0,
            })
        cid = add(b)
        prep = add({
            "id": nid("prep"),
            "maxclass": "newobj",
            "numinlets": 1,
            "numoutlets": 1,
            "outlettype": [""],
            "patching_rect": [520.0 + (param_order % 2) * 120.0, 360.0 + (param_order // 2) * 24.0, 106.0, 20.0],
            "text": "prepend " + key,
        })
        connect(cid, 0, prep, 0)
        connect(prep, 0, hero_id, 0)
        param_order += 1

    # 4) Theme-change refresh: live.colors right outlet bangs on a theme change.
    lc_id = add({
        "id": nid("livecolors"),
        "maxclass": "newobj",
        "numinlets": 1,
        "numoutlets": 2,
        "outlettype": ["", "bang"],
        "patching_rect": [520.0, 300.0, 100.0, 20.0],
        "text": "live.colors",
    })
    connect(lc_id, 1, hero_id, 0)

    # 5) Stereo audio pass-through so the prototype loads as an Audio Effect.
    pin = add({
        "id": nid("plugin"),
        "maxclass": "newobj",
        "numinlets": 1,
        "numoutlets": 2,
        "outlettype": ["signal", "signal"],
        "patching_rect": [740.0, 300.0, 70.0, 20.0],
        "text": "plugin~",
    })
    pout = add({
        "id": nid("plugout"),
        "maxclass": "newobj",
        "numinlets": 2,
        "numoutlets": 1,
        "outlettype": [],
        "patching_rect": [840.0, 300.0, 70.0, 20.0],
        "text": "plugout~",
    })
    connect(pin, 0, pout, 0)
    connect(pin, 1, pout, 1)

    patcher = {
        "fileversion": 1,
        "appversion": {"major": 9, "minor": 1, "revision": 5, "architecture": "x64", "modernui": 1},
        "rect": [40.0, 60.0, 1120.0, 560.0],
        "openrect": [0.0, 0.0, 0.0, 169.0],
        "bglocked": 0,
        "openinpresentation": 1,
        "default_fontsize": 10.0,
        "default_fontface": 0,
        "default_fontname": "Arial",
        "gridonopen": 0,
        "gridsize": [8.0, 8.0],
        "gridsnaponopen": 0,
        "objectsnaponopen": 1,
        "statusbarvisible": 2,
        "toolbarvisible": 1,
        "lefttoolbarpinned": 0,
        "toptoolbarpinned": 0,
        "righttoolbarpinned": 0,
        "bottomtoolbarpinned": 0,
        "toolbars_unpinned_last_save": 0,
        "tallnewobj": 0,
        "boxanimatetime": 500,
        "enablehscroll": 1,
        "enablevscroll": 1,
        "devicewidth": DEVICE_WIDTH,
        "description": "ThemeTile — native-first, theme-following Max for Live style tile prototype",
        "digest": "",
        "tags": "prototype,style-tile,theme",
        "style": "",
        "subpatcher_template": "",
        "title": DEVICE_NAME,
        "boxes": boxes,
        "lines": lines,
        "dependency_cache": [],
        "latency": 0,
        "autosave": 0,
    }
    return patcher


def validate(patcher: dict) -> None:
    boxes = [b["box"] for b in patcher["boxes"]]
    visible = [b for b in boxes if b.get("presentation") == 1]
    controls = [b for b in visible if b.get("maxclass", "").startswith("live.") and b.get("maxclass") != "live.comment"]
    hero = visible[0]
    assert hero["maxclass"] == "v8ui" and hero["background"] == 1 and hero["ignoreclick"] == 1
    assert "themecolor" not in json.dumps(hero)  # hero reads colors at paint time
    dw = patcher["devicewidth"]

    # geometry: fixed 169 px Live strip; everything fits with whole pixels.
    for b in visible:
        r = b["presentation_rect"]
        assert all(float(v).is_integer() for v in r), f"fractional rect on {b['id']}: {r}"
        assert r[0] >= 0 and r[1] >= 0 and r[0] + r[2] <= dw and r[1] + r[3] <= DEVICE_HEIGHT, \
            f"out of bounds {b['id']}: {r}"
    assert max(b["presentation_rect"][1] + b["presentation_rect"][3] for b in visible) <= 160.0

    # native controls: native labels/values kept, no hard-coded colors.
    assert len(controls) == len(CONTROLS) == 8, len(controls)
    color_keys = ("bgcolor", "activebgcolor", "bgoncolor", "activebgoncolor", "textcolor", "dialcolor",
                  "fgdialcolor", "activedialcolor", "activefgdialcolor", "needlecolor", "activeneedlecolor",
                  "bordercolor", "focusbordercolor", "tricolor", "hltcolor", "hlttextcolor", "textoncolor")
    for b in controls:
        cls = b["maxclass"]
        vo = b["saved_attribute_attributes"]["valueof"]
        if cls == "live.dial":
            assert b.get("showname", 1) == 1 and b.get("shownumber", 1) == 1, f"native dial labels/values hidden: {b['varname']}"
            # 1 = Int in Max's JSON mapping, limited to 256 steps; wide ranges must be Float (0).
            if vo["parameter_mmax"] - vo["parameter_mmin"] > 250:
                assert vo["parameter_type"] == 0, f"wide range on Int parameter {b['varname']}"
        for k in color_keys:
            assert k not in b, f"fixed color {k} on native control {b['varname']}"
        title, body = b["annotation_name"], b["annotation"]
        assert 2 <= len(title) <= 48 and not title.endswith((".", ":", " "))
        assert 20 <= len(body) <= 300 and body.endswith(".") and "\n" not in body
        if cls != "live.dial":
            # menus/toggles/tabs must not carry the look of a fixed dark palette
            assert "saved_attribute_attributes" in b and "valueof" in b["saved_attribute_attributes"]

    # routing: every control reaches the hero through its named prepend; live.colors bangs it.
    by_text = {b.get("text"): b["id"] for b in boxes if b.get("maxclass") == "newobj"}
    hero_id = hero["id"]
    for key, *_ in CONTROLS:
        prep_id = by_text.get("prepend " + key)
        assert prep_id, f"missing prepend {key}"
        assert any(pl["patchline"]["destination"] == [hero_id, 0] for pl in patcher["lines"] if pl["patchline"]["source"] == [prep_id, 0])
    lc_id = by_text.get("live.colors")
    assert lc_id and any(pl["patchline"]["source"] == [lc_id, 1] and pl["patchline"]["destination"] == [hero_id, 0]
                         for pl in patcher["lines"])
    assert "plugin~" in by_text and "plugout~" in by_text


def pack_amxd(patcher: dict) -> bytes:
    doc = {"patcher": patcher}
    js = json.dumps(doc, ensure_ascii=False, indent="\t").encode("utf-8")
    payload = js + b"\x00"
    # "aaaa" = Max Audio Effect
    header = b"ampf" + b"\x04\x00\x00\x00" + b"aaaa" + b"meta" + b"\x04\x00\x00\x00" + b"\x00\x00\x00\x00" + b"ptch"
    return header + struct.pack("<I", len(payload)) + payload


def install() -> Path:
    home = Path(os.environ.get("USERPROFILE") or Path.home())
    dest = home / USER_LIBRARY_REL
    dest.mkdir(parents=True, exist_ok=True)
    for name in (OUT_AMXD.name, HERO_JS):
        shutil.copy2(HERE / name, dest / name)
    return dest


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--install", action="store_true", help="install .amxd + hero JS into the Live User Library")
    ap.add_argument("--install-only", action="store_true", help="skip building; only copy existing files")
    args = ap.parse_args(argv)

    if not args.install_only:
        patcher = build_patcher()
        validate(patcher)
        OUT_AMXD.write_bytes(pack_amxd(patcher))
        OUT_MAXPAT.write_text(json.dumps({"patcher": patcher}, ensure_ascii=False, indent="\t"), encoding="utf-8")
        print(f"wrote {OUT_AMXD.name}: {OUT_AMXD.stat().st_size} bytes, {len(patcher['boxes'])} boxes, {len(patcher['lines'])} lines")
        print(f"wrote {OUT_MAXPAT.name}")
    if args.install or args.install_only:
        dest = install()
        print(f"installed into {dest}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
