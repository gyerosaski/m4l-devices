#!/usr/bin/env python3
"""
Build the CuePlayer Max for Live device (CuePlayer.amxd) and CuePlayer.maxpat
from an embedded patcher description.

Usage:  python build_device.py
Output: CuePlayer.amxd, CuePlayer.maxpat (next to this script)

The .amxd is a simple container: 'ampf' + version + 'iiii' (instrument) +
'meta' chunk + 'ptch' chunk (length + JSON patcher + NUL).
"""

from __future__ import annotations

import json
import struct
from pathlib import Path

HERE = Path(__file__).resolve().parent
DEVICE_WIDTH = 480.0


def box(bid, maxclass, rect, **kw):
    b = {"id": bid, "maxclass": maxclass, "patching_rect": [float(v) for v in rect]}
    b.update(kw)
    return {"box": b}


def newobj(bid, text, rect, numinlets=1, numoutlets=1, outlettype=None, **kw):
    d = dict(
        numinlets=numinlets,
        numoutlets=numoutlets,
        outlettype=outlettype or [""] * numoutlets,
        text=text,
        fontname="Arial Bold",
        fontsize=10.0,
    )
    d.update(kw)
    return box(bid, "newobj", rect, **d)


def line(src, outlet, dst, inlet):
    return {"patchline": {"source": [src, outlet], "destination": [dst, inlet]}}


def build_boxes():
    boxes = []

    # ---------------- UI (visible in the Live device panel) ----------------
    boxes.append(box(
        "obj-title", "live.comment", [16, 16, 448, 18],
        numinlets=1, numoutlets=0, text="CuePlayer  -  drop a WAV with cue markers, play pads C3..",
        textjustification=0, presentation=1, presentation_rect=[12, 8, 456, 18],
        fontsize=11.0,
    ))
    boxes.append(box(
        "obj-drop", "dropfile", [16, 44, 92, 64],
        numinlets=1, numoutlets=2, outlettype=["", ""], types=[],
        rounded=4.0, bordercolor=[0.45, 0.45, 0.45, 1.0],
        presentation=1, presentation_rect=[12, 34, 96, 64],
    ))
    boxes.append(box(
        "obj-hint", "live.comment", [16, 114, 92, 70],
        numinlets=1, numoutlets=0,
        text="Drop WAV here\n\nMIDI C3 = cue 1\nC#3 = cue 2\nD3 = cue 3 ...",
        textjustification=0, presentation=1, presentation_rect=[12, 104, 96, 70],
        fontsize=9.0,
    ))
    # custom jsui waveform view: waveform + ALL cue regions + active highlight + playhead
    # (no grid/ruler/ticks - see cueview.js)
    boxes.append(box(
        "obj-wave", "jsui", [116, 34, 352, 100],
        numinlets=1, numoutlets=1, outlettype=[""],
        filename="cueview.js", border=0, ignoreclick=0, parameter_enable=0,
        presentation=1, presentation_rect=[116, 34, 352, 100],
    ))
    # single-line playback position / active cue readout
    boxes.append(box(
        "obj-pos", "textedit", [116, 140, 352, 22],
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="ready",
        readonly=1, fontname="Consolas", fontsize=11.0, wordwrap=0, autoscroll=1,
        bgcolor=[0.07, 0.07, 0.07, 1.0], textcolor=[1.0, 0.85, 0.4, 1.0],
        rounded=4.0, presentation=1, presentation_rect=[116, 140, 352, 22],
    ))
    boxes.append(box(
        "obj-text", "textedit", [12, 168, 456, 160],
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="Drop a WAV file with cue markers (cue + LIST/adtl) here",
        readonly=1, fontname="Consolas", fontsize=11.0, wordwrap=0, autoscroll=1,
        bgcolor=[0.10, 0.10, 0.10, 1.0], textcolor=[0.92, 0.92, 0.92, 1.0],
        rounded=4.0, presentation=1, presentation_rect=[12, 168, 456, 160],
    ))

    # ---------------- patcher logic (hidden in Live, visible in Max editor) ----------------
    boxes.append(newobj("obj-parse", "prepend parse", [130, 246, 100, 22]))
    boxes.append(newobj("obj-notein", "notein", [20, 340, 60, 22], 1, 3, ["int", "int", "int"]))
    boxes.append(newobj("obj-pack", "pack i i", [100, 340, 70, 22], 2, 1, ["int"]))
    boxes.append(newobj("obj-note", "prepend note", [190, 340, 100, 22]))
    boxes.append(newobj(
        "obj-node", "node.script cueplayer.js @autostart 1", [310, 290, 230, 22], 1, 2, ["", ""],
        saved_object_attributes={"autostart": 1, "defer": 0, "watch": 0},
    ))
    boxes.append(newobj(
        "obj-route", "route to_ui to_play to_buf to_wave to_status",
        [310, 330, 330, 22], 1, 6, [""] * 6,
    ))
    boxes.append(newobj("obj-buffer", "buffer~ cueaudio 0 2", [310, 370, 150, 22], 1, 2, ["float", "bang"]))
    boxes.append(newobj("obj-play", "play~ cueaudio 2", [310, 410, 150, 22], 1, 3, ["signal", "signal", "bang"]))
    boxes.append(newobj("obj-plugout", "plugout~", [500, 410, 80, 22], 2, 2, ["signal", "signal"]))
    # host transport state (Live stop / pause) -> node.script: "transport 0"
    boxes.append(newobj(
        "obj-sync", "plugsync~", [310, 450, 90, 22], 1, 9,
        ["int", "int", "int", "float", "list", "float", "float", "int", "int"],
    ))
    boxes.append(newobj("obj-change", "change", [420, 450, 70, 22], 1, 1, ["int"]))
    boxes.append(newobj("obj-transport", "prepend transport", [510, 450, 130, 22], 1, 1, [""]))
    # Live also sends CC123 (All Notes Off) when Stop is pressed, even if the transport
    # is already stopped -> midiin -> midiparse (outlet 3 = CC) -> route 123 -> node.script
    boxes.append(newobj("obj-midiin", "midiin", [20, 490, 70, 22], 1, 1, ["int"]))
    boxes.append(newobj(
        "obj-midiparse", "midiparse", [110, 490, 90, 22], 1, 7,
        ["", "", "", "int", "int", "int", "int"],
    ))
    boxes.append(newobj("obj-ccroute", "route 123", [220, 490, 90, 22], 1, 2, ["", ""]))
    boxes.append(newobj("obj-cc123", "prepend cc123", [330, 490, 110, 22], 1, 1, [""]))

    lines = [
        line("obj-drop", 0, "obj-parse", 0),
        line("obj-parse", 0, "obj-node", 0),
        line("obj-notein", 0, "obj-pack", 0),
        line("obj-notein", 1, "obj-pack", 1),
        line("obj-pack", 0, "obj-note", 0),
        line("obj-note", 0, "obj-node", 0),
        line("obj-node", 0, "obj-route", 0),
        line("obj-route", 0, "obj-text", 0),
        line("obj-route", 1, "obj-play", 0),
        line("obj-route", 2, "obj-buffer", 0),
        line("obj-route", 3, "obj-wave", 0),   # jsui cueview messages (clear/addcue/active/playhead)
        line("obj-route", 4, "obj-pos", 0),    # status line
        line("obj-wave", 0, "obj-node", 0),    # click <index> from waveform -> play cue
        line("obj-sync", 0, "obj-change", 0),  # plugsync~ left outlet: 1 = transport running, 0 = stopped/paused
        line("obj-change", 0, "obj-transport", 0),
        line("obj-transport", 0, "obj-node", 0),  # transport 0 -> stop cue playback
        line("obj-midiin", 0, "obj-midiparse", 0),
        line("obj-midiparse", 2, "obj-ccroute", 0),  # CC number/value
        line("obj-ccroute", 0, "obj-cc123", 0),      # CC 123 (All Notes Off) -> node.script
        line("obj-cc123", 0, "obj-node", 0),
        line("obj-play", 0, "obj-plugout", 0),
        line("obj-play", 1, "obj-plugout", 1),
    ]
    return boxes, lines


def build_patcher():
    boxes, lines = build_boxes()
    return {
        "patcher": {
            "fileversion": 1,
            "appversion": {"major": 8, "minor": 1, "revision": 2, "architecture": "x64", "modernui": 1},
            "classnamespace": "box",
            "rect": [120.0, 120.0, 640.0, 480.0],
            "openrect": [0.0, 0.0, 0.0, 240.0],
            "bglocked": 0,
            "openinpresentation": 1,
            "default_fontsize": 10.0,
            "default_fontface": 0,
            "default_fontname": "Arial Bold",
            "gridonopen": 1,
            "gridsize": [8.0, 8.0],
            "gridsnaponopen": 1,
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
            "description": "Play semantic cue points stored in WAV cue chunks via MIDI notes.",
            "digest": "",
            "tags": "",
            "style": "",
            "subpatcher_template": "",
            "title": "CuePlayer",
            "boxes": boxes,
            "lines": lines,
            "dependency_cache": [],
            "latency": 0,
            "project": {
                "version": 1,
                "creationdate": 3590052838,
                "modificationdate": 3590052838,
                "viewrect": [0.0, 0.0, 300.0, 500.0],
                "autoorganize": 1,
                "hideprojectwindow": 1,
                "showdependencies": 1,
                "autolocalize": 0,
                "contents": {"patchers": {}},
                "layout": {},
                "searchpath": {},
                "detailsvisible": 0,
                "amxdtype": 0x69696969,
                "readonly": 0,
                "devpathtype": 0,
                "devpath": ".",
                "sortmode": 0,
                "viewmode": 0,
            },
            "autosave": 0,
        }
    }


def wrap_amxd(patcher: dict) -> bytes:
    ptch = json.dumps(patcher, ensure_ascii=False, indent="\t").encode("utf-8") + b"\x00"
    out = bytearray()
    out += b"ampf" + struct.pack("<I", 4) + b"iiii"
    out += b"meta" + struct.pack("<I", 4) + b"\x00\x00\x00\x00"
    out += b"ptch" + struct.pack("<I", len(ptch)) + ptch
    return bytes(out)


def main():
    patcher = build_patcher()
    maxpat = json.dumps(patcher, ensure_ascii=False, indent="\t")
    (HERE / "CuePlayer.maxpat").write_text(maxpat, encoding="utf-8")
    amxd = wrap_amxd(patcher)
    (HERE / "CuePlayer.amxd").write_bytes(amxd)
    print(f"wrote {HERE / 'CuePlayer.amxd'} ({len(amxd)} bytes)")
    print(f"wrote {HERE / 'CuePlayer.maxpat'} ({len(maxpat)} bytes)")
    # sanity: parse back
    b = (HERE / "CuePlayer.amxd").read_bytes()
    assert b[:4] == b"ampf"
    i = b.find(b"ptch")
    n = struct.unpack("<I", b[i + 4:i + 8])[0]
    d = json.loads(b[i + 8:i + 8 + n].decode("utf-8").rstrip("\x00"))
    print("boxes:", len(d["patcher"]["boxes"]), "lines:", len(d["patcher"]["lines"]), "title:", d["patcher"]["title"])


if __name__ == "__main__":
    main()
