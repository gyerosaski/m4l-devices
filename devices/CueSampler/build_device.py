#!/usr/bin/env python3
"""
Build the CueSampler Max for Live device (CueSampler.amxd) and CueSampler.maxpat
from an embedded patcher description.

Usage:  python build_device.py         (or: python tools/build_all.py CueSampler from repo root)
Output: CueSampler.amxd, CueSampler.maxpat (next to this script, devices/CueSampler/)

The .amxd is a simple container: 'ampf' + version + 'iiii' (instrument) +
'meta' chunk + 'ptch' chunk (length + JSON patcher + NUL).

Signal path (single voice):
    groove~ cueaudio 2 -> *~ (L) ┐
                       -> *~ (R) ├─ envelope(line~) * master gain(line~) -> plugout~
    node.script -> to_rate -> sig~ -> groove~ rate
    node.script -> to_env  -> line~ -> envelope
    live.dial Gain -> line~ -> master gain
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


def message(bid, text, rect, **kw):
    return box(
        bid, "message", rect, numinlets=2, numoutlets=1, outlettype=[""],
        text=text, fontname="Arial", fontsize=10.0, **kw
    )


def line(src, outlet, dst, inlet):
    return {"patchline": {"source": [src, outlet], "destination": [dst, inlet]}}


def param_valueof(longname, shortname, mmin, mmax, initial, unitstyle=0.0, ptype=0, enum=None):
    """saved_attribute_attributes.valueOf payload for automatable live.* controls."""
    v = {
        "parameter_longname": longname,
        "parameter_shortname": shortname,
        "parameter_type": ptype,
        "parameter_mmin": float(mmin),
        "parameter_mmax": float(mmax),
        "parameter_initial_enable": 1,
        "parameter_initial": [initial],
        "parameter_unitstyle": float(unitstyle),
    }
    if enum is not None:
        v["parameter_enum"] = list(enum)
    return v


def live_ui(bid, maxclass, prect, numoutlets, outlettype, valueof=None, prect_hidden=False, **kw):
    """Presentation UI object (visible in Live). With valueof -> automatable parameter."""
    d = dict(
        numinlets=1,
        numoutlets=numoutlets,
        outlettype=outlettype,
        presentation=1,
        presentation_rect=[float(v) for v in prect],
    )
    if prect_hidden:
        d.pop("presentation")
        d.pop("presentation_rect")
    if valueof is not None:
        d["parameter_enable"] = 1
        d["saved_attribute_attributes"] = {"valueof": valueof}
        d["varname"] = valueof["parameter_longname"].replace(" ", "_")
    else:
        d["parameter_enable"] = 0
    d.update(kw)
    return box(bid, maxclass, prect, **d)


def live_comment(bid, prect, text, fontsize=10.0, **kw):
    kw.setdefault("textcolor", [0.72, 0.75, 0.80, 1.0])
    kw.setdefault("textjustification", 0)
    return live_ui(
        bid, "live.comment", prect, 0, [], None,
        text=text, fontsize=fontsize, fontname="Arial", **kw
    )


def live_label(bid, prect, text):
    # centered labels above their controls (same x/width as the control)
    return live_comment(bid, prect, text, fontsize=8.0,
                        textcolor=[0.58, 0.60, 0.64, 1.0], textjustification=1)


def textbutton_box(bid, prect, text, fontsize=10.0, bgcolor=None, textcolor=None,
                   fontname="Arial Bold", **kw):
    rounded = kw.pop("rounded", 4.0)
    return box(
        bid, "textbutton", prect,
        numinlets=1, numoutlets=3, outlettype=["", "", "int"],
        parameter_enable=0, presentation=1, presentation_rect=[float(v) for v in prect],
        text=text, fontname=fontname, fontsize=fontsize, rounded=rounded,
        bgcolor=bgcolor or [0.22, 0.24, 0.28, 1.0],
        textcolor=textcolor or [0.95, 0.95, 0.95, 1.0], **kw
    )


def panel_box(bid, prect, bgcolor):
    return box(
        bid, "panel", prect, numinlets=1, numoutlets=0, mode=0,
        bgcolor=[float(v) for v in bgcolor],
        presentation=1, presentation_rect=[float(v) for v in prect],
    )


def text_field_box(bid, prect, **kw):
    # editable non-parameter text field (name entry): Enter outputs the buffer (keymode 1)
    d = dict(
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="", keymode=1, outputmode=1, fontname="Arial", fontsize=10.0,
        wordwrap=0, autoscroll=1,
        bgcolor=[0.16, 0.16, 0.19, 1.0], textcolor=[0.96, 0.96, 0.96, 1.0],
        rounded=3.0, presentation=1, presentation_rect=[float(v) for v in prect],
        parameter_enable=0,
    )
    d.update(kw)
    return box(bid, "textedit", prect, **d)


def number_box(bid, prect, fontsize=8.0, **kw):
    # standard Max number box (non-parameter): works in the detached window without
    # creating duplicate Live parameters; range is clamped by node.script
    return box(
        bid, "number", prect, numinlets=1, numoutlets=2, outlettype=["", "bang"],
        parameter_enable=0, presentation=1, presentation_rect=[float(v) for v in prect],
        fontname="Arial", fontsize=fontsize,
        bgcolor=[0.16, 0.16, 0.19, 1.0], textcolor=[0.95, 0.95, 0.95, 1.0],
        tricolor=[0.55, 0.55, 0.55, 1.0], **kw
    )


POP_W, POP_H = 1000, 660  # detached window interface size (pop-panel / presentation bounds)
POP_X, POP_Y = 120, 120   # initial screen position of the detached window
POP_WINDOW_MSG = (
    f"window flags float grow zoom, window size {POP_X} {POP_Y} {POP_X + POP_W} {POP_Y + POP_H}, "
    "window exec, presentation 1, front"
)

POP_INSP = [
    ("mode", None), ("reverse", "pop-reverse"), ("pitch", "pop-pitch"),
    ("fadein", "pop-fadein"), ("fadeout", "pop-fadeout"), ("warp", "pop-warp"),
    ("warpbeats", "pop-warpbeats"), ("title", "pop-insplabel"), ("name", "pop-name"),
    ("info", "pop-inspinfo"), ("pitchmode", None),
    ("pitchquality", "pop-pitchquality"), ("slotinfo", "pop-ps-info"),
    ("variantinfo", "pop-ps-vinfo"),
]
POP_CTRL = [
    ("pop-reverse", "reverse"), ("pop-pitch", "pitch"),
    ("pop-fadein", "fadein"), ("pop-fadeout", "fadeout"), ("pop-warp", "warp"),
    ("pop-warpbeats", "warpbeats"),
]

# Hover hints: annotation/annotation_name feed Live's Info View; hint is the Max
# locked-patcher pop-up tooltip (used in the detached POP-OUT window).
DOCKED_HINTS = {
    "obj-name": ("Region Name", "Name of the selected region. Press SET or Enter to rename."),
    "obj-btn-setname": ("SET", "Rename selected region to the name in the field."),
    "obj-btn-del": ("DEL", "Delete the selected region and its pitch variants."),
    "obj-btn-pop": ("POP-OUT", "Open the detached POP-OUT window."),
    "obj-drop": ("Waveform", "Drop a WAV with cue markers here. Click a region to play/select; "
                            "double-click to add/split; drag an edge to move; Ctrl+wheel to zoom."),
    "obj-wave": ("Waveform", "Drop a WAV with cue markers here. Click a region to play/select; "
                            "double-click to add/split; drag an edge to move; Ctrl+wheel to zoom."),
    "obj-mode": ("MODE", "Trigger plays the whole region. Gate plays while the pad is held; "
                         "note-off uses FADE OUT as release."),
    "obj-reverse": ("REV", "Reverse playback of the selected region."),
    "obj-fadein": ("FADE IN", "Fade-in time in ms (0-5000)."),
    "obj-fadeout": ("FADE OUT", "Fade-out time in ms (0-5000); also Gate release time."),
    "obj-warp": ("WARP", "Warp selected region to fit BEATS at host tempo."),
    "obj-warpbeats": ("BEATS", "Warp length in beats (0 = Warp off)."),
    "obj-pitch": ("PITCH", "Pitch offset in semitones for the selected pitch variant (-48 to +48)."),
    "obj-pitchmode": ("PITCH ALG", "VARISPEED changes pitch with playback speed. "
                                   "PITCHSHIFT~ shifts pitch and keeps the duration."),
    "obj-pitchquality": ("QUALITY", "pitchshift~ quality: BASIC, GOOD, BETTER or BEST."),
    "obj-gain": ("GAIN", "Device output gain (0-2)."),
}

POPUP_HINTS = {
    "pop-del": ("DELETE CUE", "Delete the selected region and its pitch variants."),
    "pop-name": ("Region Name", "Name of the selected region. Press SET NAME or Enter to rename."),
    "pop-setname": ("SET NAME", "Rename selected region to the name in the field."),
    "pop-drop": ("Waveform", "Drop a WAV with cue markers here. Click a region to play/select; "
                             "double-click to add/split; drag an edge to move; "
                             "Alt+double-click to delete; Ctrl+wheel to zoom."),
    "pop-wave": ("Waveform", "Drop a WAV with cue markers here. Click a region to play/select; "
                             "double-click to add/split; drag an edge to move; "
                             "Alt+double-click to delete; Ctrl+wheel to zoom."),
    "pop-mode-trig": ("TRIG", "Trigger mode: play the whole region and ignore note-off."),
    "pop-mode-gate": ("GATE", "Gate mode: play while the pad is held; note-off fades out."),
    "pop-reverse": ("REV", "Reverse playback of the selected region."),
    "pop-fadein": ("FADE IN", "Fade-in time in ms (0-5000)."),
    "pop-fadeout": ("FADE OUT", "Fade-out time in ms (0-5000); also Gate release time."),
    "pop-warp": ("WARP", "Warp selected region to fit BEATS at host tempo."),
    "pop-warpbeats": ("BEATS", "Warp length in beats (0 = Warp off)."),
    "pop-pitch": ("PITCH", "Pitch offset in semitones for the selected pitch variant (-48 to +48)."),
    "pop-pitchmode-var": ("VARISPEED", "Pitch algorithm: playback speed changes pitch and duration."),
    "pop-pitchmode-shift": ("PITCHSHIFT~", "Pitch algorithm: pitchshift~ shifts pitch and keeps duration."),
    "pop-pitchquality": ("QUALITY", "pitchshift~ quality: BASIC, GOOD, BETTER or BEST."),
    "pop-gain": ("GAIN", "Device output gain (0-2)."),
    "pop-ps-prev": ("Previous Variant", "Select the previous pitch variant of the region."),
    "pop-ps-next": ("Next Variant", "Select the next pitch variant of the region."),
    "pop-ps-info": ("Variant", "Selected pitch variant: variant index, pad note and pitch offset."),
    "pop-ps-add": ("+ PITCH", "Add a pitch variant to the selected region (max 12)."),
    "pop-ps-del": ("REMOVE", "Remove the selected pitch variant from the region."),
    "pop-ps-m12": ("-12", "Lower the selected pitch variant by 12 semitones."),
    "pop-ps-m1": ("-1", "Lower the selected pitch variant by 1 semitone."),
    "pop-ps-p1": ("+1", "Raise the selected pitch variant by 1 semitone."),
    "pop-ps-p12": ("+12", "Raise the selected pitch variant by 12 semitones."),
    "pop-ps-vinfo": ("Variant Keys", "MIDI variant keys and region pad notes available for this file."),
}


def apply_hints(boxes, hints):
    by_id = {bx["box"]["id"]: bx["box"] for bx in boxes}
    for bid, (name, text) in hints.items():
        if bid not in by_id:
            raise AssertionError(f"hint references unknown box {bid}")
        by_id[bid]["annotation_name"] = name
        by_id[bid]["annotation"] = text
        by_id[bid]["hint"] = text


def build_pop_patcher():
    """Subpatcher `p cuepop`: bigger UI shown in a detached floating window via pcontrol.

    All communication with the root patcher / node.script goes through s/r objects
    named #0... (shared per device instance), so both views stay in sync (state lives
    in node.script). Controls here are non-parameter UI (no duplicate Live parameters);
    Gain dial is a plain Max dial synced with the docked live.dial Gain.
    """
    boxes = []
    lines = []

    # ---- header (background panel is appended LAST: higher box index = further back) ----
    boxes.append(live_comment("pop-title", [16, 10, 760, 18], "CueSampler - detached window",
                              fontsize=12.0, textcolor=[0.95, 0.9, 0.75, 1.0]))
    boxes.append(textbutton_box("pop-del", [780, 8, 110, 22], "DELETE CUE", fontsize=9.0,
                                bgcolor=[0.38, 0.18, 0.18, 1.0]))

    # ---- file / waveform / status ----
    # Drop WAV directly on the waveform: the dropfile overlay matches the jsui rect.
    # ignoreclick=1 keeps file drops working while mouse clicks/drags pass through to
    # the jsui below (region click/play, double-click edits, edge drags, zoom).
    boxes.append(box(
        "pop-drop", "dropfile", [16, 38, 968, 288],
        numinlets=1, numoutlets=2, outlettype=["", ""], types=[],
        rounded=4.0, bordercolor=[0.45, 0.45, 0.45, 1.0], ignoreclick=1,
        presentation=1, presentation_rect=[16, 38, 968, 288],
    ))
    boxes.append(box(
        "pop-wave", "jsui", [16, 38, 968, 288],
        numinlets=1, numoutlets=1, outlettype=[""],
        filename="cueview.js", border=0, ignoreclick=0, parameter_enable=0,
        presentation=1, presentation_rect=[16, 38, 968, 288],
    ))
    boxes.append(box(
        "pop-pos", "textedit", [16, 332, 968, 24],
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="ready", readonly=1, fontname="Consolas", fontsize=12.0,
        wordwrap=0, autoscroll=1, bgcolor=[0.07, 0.07, 0.07, 1.0],
        textcolor=[1.0, 0.85, 0.4, 1.0], rounded=4.0,
        presentation=1, presentation_rect=[16, 332, 968, 24],
    ))

    # ---- inspector row ----
    boxes.append(live_comment("pop-insplabel", [16, 364, 86, 18], "No cue selected",
                              fontsize=11.0, textcolor=[1.0, 0.9, 0.6, 1.0]))
    boxes.append(text_field_box("pop-name", [106, 363, 330, 22]))
    boxes.append(textbutton_box("pop-setname", [442, 363, 92, 22], "SET NAME", fontsize=9.0))
    boxes.append(live_comment("pop-inspinfo", [544, 366, 440, 18], "", fontsize=10.0,
                              textjustification=2, textcolor=[0.72, 0.78, 0.85, 1.0]))
    for bid, rect, text in [
        ("pop-lbl-mode", [16, 388, 72, 12], "MODE"),
        ("pop-lbl-rev", [98, 388, 36, 12], "REV"),
        ("pop-lbl-fadein", [144, 388, 96, 12], "FADE IN"),
        ("pop-lbl-fadeout", [250, 388, 96, 12], "FADE OUT"),
        ("pop-lbl-warp", [356, 388, 44, 12], "WARP"),
        ("pop-lbl-beats", [410, 388, 84, 12], "BEATS"),
        ("pop-lbl-gain", [504, 388, 48, 12], "GAIN"),
        ("pop-lbl-pitch", [600, 388, 96, 12], "PITCH"),
        ("pop-lbl-pitchalg", [706, 388, 124, 12], "PITCH ALG"),
        ("pop-lbl-pitchqual", [840, 388, 144, 12], "QUALITY"),
    ]:
        boxes.append(live_label(bid, rect, text))

    # MODE and PITCH ALG are Simpler-style vertical switches: options stacked and glued
    # together (2 x 21 px rows = 42 px, matching the uniform control height).
    # Standard Max textbuttons (mode=1 toggle) render reliably in the detached Max window.
    # Node syncs MODE via pop-insproute "mode" -> pop-sel-mode and PITCH ALG via
    # pop-insproute "pitchmode" -> pop-sel-pitchmode.
    mode_on_bg = [1.0, 0.64, 0.12, 1.0]
    mode_off_bg = [0.16, 0.16, 0.19, 1.0]
    mode_on_fg = [0.08, 0.08, 0.08, 1.0]
    mode_off_fg = [0.80, 0.82, 0.86, 1.0]
    for bid, rect, label in [
        ("pop-mode-trig", [16, 404, 72, 21], "TRIG"),
        ("pop-mode-gate", [16, 425, 72, 21], "GATE"),
        ("pop-pitchmode-var", [706, 404, 124, 21], "VARISPEED"),
        ("pop-pitchmode-shift", [706, 425, 124, 21], "PITCHSHIFT~"),
    ]:
        boxes.append(textbutton_box(
            bid, rect, label, fontsize=8.0,
            bgcolor=mode_off_bg, textcolor=mode_off_fg,
            texton=label, textoncolor=mode_on_fg, bgoncolor=mode_on_bg,
            usebgoncolor=1, mode=1, rounded=2.0,
        ))
    boxes.append(live_ui("pop-reverse", "live.toggle", [98, 404, 36, 42], 1, [""], None))
    boxes.append(number_box("pop-fadein", [144, 404, 96, 42]))
    boxes.append(number_box("pop-fadeout", [250, 404, 96, 42]))
    boxes.append(live_ui("pop-warp", "live.toggle", [356, 404, 44, 42], 1, [""], None))
    boxes.append(number_box("pop-warpbeats", [410, 404, 84, 42]))
    boxes.append(box(
        "pop-gain", "dial", [507, 404, 42, 42],
        numinlets=1, numoutlets=1, outlettype=["float"], parameter_enable=0,
        min=0.0, max=2.0, size=256.0,
        bgcolor=[0.2, 0.2, 0.22, 1.0], needlecolor=[1.0, 0.85, 0.4, 1.0],
        outlinecolor=[0.6, 0.6, 0.6, 1.0],
        presentation=1, presentation_rect=[507, 404, 42, 42],
    ))
    # pitch-related group: PITCH, PITCH ALG, QUALITY next to each other
    boxes.append(number_box("pop-pitch", [600, 404, 96, 42]))
    boxes.append(box(
        "pop-pitchquality", "umenu", [840, 404, 144, 42],
        numinlets=1, numoutlets=3, outlettype=["int", "", ""],
        items=["BASIC", ",", "GOOD", ",", "BETTER", ",", "BEST"],
        parameter_enable=0, fontsize=8.0,
        bgcolor=[0.16, 0.16, 0.19, 1.0], textcolor=[0.96, 0.96, 0.96, 1.0],
        presentation=1, presentation_rect=[840, 404, 144, 42],
    ))

    # ---- cue list ----
    boxes.append(box(
        "pop-text", "textedit", [16, 470, 610, 174],
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="No cues loaded",
        readonly=1, fontname="Consolas", fontsize=11.0, wordwrap=0, autoscroll=1,
        bgcolor=[0.10, 0.10, 0.10, 1.0], textcolor=[0.92, 0.92, 0.92, 1.0],
        rounded=4.0, presentation=1, presentation_rect=[16, 470, 610, 174],
    ))

    # ---- pitch pads panel (right of the cue list) ----
    boxes.append(live_comment("pop-ps-title", [640, 450, 344, 16], "PITCH PADS (selected cue)",
                              fontsize=9.0, textcolor=[0.72, 0.78, 0.85, 1.0]))
    boxes.append(textbutton_box("pop-ps-prev", [640, 470, 28, 24], "<", fontsize=10.0))
    boxes.append(box(
        "pop-ps-info", "textedit", [672, 470, 136, 24],
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="P1/1", readonly=1, fontname="Consolas", fontsize=10.0,
        wordwrap=0, autoscroll=1, bgcolor=[0.07, 0.07, 0.07, 1.0],
        textcolor=[1.0, 0.85, 0.4, 1.0], rounded=4.0,
        presentation=1, presentation_rect=[672, 470, 136, 24],
        parameter_enable=0,
    ))
    boxes.append(textbutton_box("pop-ps-next", [812, 470, 28, 24], ">", fontsize=10.0))
    boxes.append(textbutton_box("pop-ps-add", [846, 470, 66, 24], "+ PITCH", fontsize=8.5))
    boxes.append(textbutton_box("pop-ps-del", [916, 470, 60, 24], "REMOVE", fontsize=8.0,
                                bgcolor=[0.38, 0.18, 0.18, 1.0]))
    boxes.append(textbutton_box("pop-ps-m12", [640, 502, 54, 24], "-12", fontsize=9.0))
    boxes.append(textbutton_box("pop-ps-m1", [698, 502, 54, 24], "-1", fontsize=9.0))
    boxes.append(textbutton_box("pop-ps-p1", [756, 502, 54, 24], "+1", fontsize=9.0))
    boxes.append(textbutton_box("pop-ps-p12", [814, 502, 54, 24], "+12", fontsize=9.0))
    boxes.append(box(
        "pop-ps-vinfo", "textedit", [640, 530, 336, 18],
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="var keys: -",
        readonly=1, fontname="Consolas", fontsize=9.0,
        wordwrap=0, autoscroll=1, bgcolor=[0.10, 0.10, 0.12, 1.0],
        textcolor=[0.72, 0.80, 0.90, 1.0], rounded=3.0,
        presentation=1, presentation_rect=[640, 530, 336, 18],
        parameter_enable=0,
    ))
    boxes.append(live_comment(
        "pop-ps-hint", [640, 552, 336, 86],
        "Hold variant key + press region pad. No modifier = variant 1.\n"
        "MIDI variant keys = octave above region pads (see line above).\n"
        "Numpad: 1..9, 0=10, .=11, +=12 (NumLock on; device/POP-OUT focus).\n"
        "Variant keys alone never play; releasing them never stops a note.\n"
        "PITCH st edits the selected variant. ADD/REMOVE/+/- edit the list.\n"
        "Pads stay at C3 + region index; adding variants never shifts pads.",
        fontsize=8.0, textcolor=[0.72, 0.75, 0.80, 1.0],
    ))

    # ---- hidden plumbing (patching coordinates) ----
    boxes.append(box("pop-inlet", "inlet", [20, 700, 15, 15], numinlets=0, numoutlets=1, outlettype=[""]))
    boxes.append(newobj("pop-thispatcher", "thispatcher", [760, 700, 100, 22]))
    boxes.append(message("pop-winsetup", POP_WINDOW_MSG, [420, 700, 520, 22]))
    boxes.append(newobj("pop-rcv-setup", "receive #0popsetup", [380, 740, 130, 22], 1, 1, [""]))
    boxes.append(newobj("pop-setupdelay", "delay 60", [530, 740, 70, 22], 1, 1, ["bang"]))

    boxes.append(newobj("pop-rcv-ui", "receive #0ui", [40, 820, 110, 22], 1, 1, [""]))
    boxes.append(newobj("pop-rcv-status", "receive #0status", [160, 820, 130, 22], 1, 1, [""]))
    boxes.append(newobj("pop-rcv-wave", "receive #0wave", [300, 820, 120, 22], 1, 1, [""]))
    boxes.append(newobj("pop-rcv-insp", "receive #0insp", [430, 820, 120, 22], 1, 1, [""]))
    boxes.append(newobj("pop-rcv-gainui", "receive #0gainui", [560, 820, 130, 22], 1, 1, [""]))
    boxes.append(newobj(
        "pop-insproute", "route mode reverse pitch fadein fadeout warp warpbeats title name info pitchmode pitchquality slotinfo variantinfo nameclear",
        [430, 860, 660, 22], 1, 16, [""] * 16,
    ))
    for k, (name, target) in enumerate(POP_INSP):
        if name in ("mode", "pitchmode"):
            continue  # two-button switches: wired separately via pop-sel-mode / pop-sel-pitchmode
        boxes.append(newobj("pop-set-" + name, "prepend set", [430 + k * 62, 900, 64, 22]))
    boxes.append(message("pop-msg-nameclear", "clear", [430, 1110, 70, 22]))
    boxes.append(newobj("pop-route-text", "route text", [100, 1140, 90, 22], 1, 2, ["", ""]))
    boxes.append(newobj("pop-prep-rename", "prepend rename", [210, 1140, 130, 22]))
    boxes.append(newobj("pop-prep-gain", "prepend set", [560, 940, 80, 22]))
    boxes.append(newobj("pop-prep-pitchquality", "prepend setpitchquality", [760, 1140, 150, 22]))
    for k, (src, pname) in enumerate(POP_CTRL):
        boxes.append(newobj("pop-setcue-" + pname, "prepend setcue " + pname, [16 + k * 130, 980, 126, 22]))
    boxes.append(newobj("pop-snd-setcue", "send #0setcue", [16, 1020, 130, 22], 1, 1, [""]))
    boxes.append(newobj("pop-snd-waveev", "send #0waveevents", [160, 1020, 150, 22], 1, 1, [""]))
    boxes.append(message("pop-msg-del", "delselected", [320, 1060, 110, 22]))
    boxes.append(newobj("pop-snd-popgain", "send #0popgain", [320, 1020, 130, 22], 1, 1, [""]))
    boxes.append(newobj("pop-snd-drop", "send #0drop", [460, 1020, 120, 22], 1, 1, [""]))
    # pitch-pads panel controls -> messages -> pop-snd-waveev (-> root #0waveevents -> node)
    boxes.append(message("pop-msg-slotprev", "slotstep -1", [40, 1180, 100, 22]))
    boxes.append(message("pop-msg-slotnext", "slotstep 1", [150, 1180, 100, 22]))
    boxes.append(message("pop-msg-addpitch", "addpitch", [260, 1180, 90, 22]))
    boxes.append(message("pop-msg-removepitch", "removepitch", [360, 1180, 100, 22]))
    boxes.append(message("pop-msg-adjm12", "adjustpitch -12", [470, 1180, 120, 22]))
    boxes.append(message("pop-msg-adjm1", "adjustpitch -1", [600, 1180, 120, 22]))
    boxes.append(message("pop-msg-adjp1", "adjustpitch 1", [730, 1180, 120, 22]))
    boxes.append(message("pop-msg-adjp12", "adjustpitch 12", [860, 1180, 120, 22]))
    # MODE selector: node "mode <0|1>" -> sel 0 1 -> sets the two buttons; clicking either
    # button sends "setcue mode 0/1" to node (TRIG button always requests trigger, GATE gate).
    boxes.append(newobj("pop-sel-mode", "sel 0 1", [430, 1240, 70, 22], 1, 3, ["bang", "bang", "bang"]))
    boxes.append(message("pop-msg-mode-trig-on", "set 1", [510, 1240, 64, 22]))
    boxes.append(message("pop-msg-mode-trig-off", "set 0", [510, 1270, 64, 22]))
    boxes.append(message("pop-msg-mode-gate-on", "set 1", [580, 1240, 64, 22]))
    boxes.append(message("pop-msg-mode-gate-off", "set 0", [580, 1270, 64, 22]))
    boxes.append(newobj("pop-tb-mode-trig", "t b", [650, 1240, 44, 22], 1, 1, ["bang"]))
    boxes.append(newobj("pop-tb-mode-gate", "t b", [650, 1270, 44, 22], 1, 1, ["bang"]))
    boxes.append(message("pop-msg-mode0", "setcue mode 0", [710, 1240, 120, 22]))
    boxes.append(message("pop-msg-mode1", "setcue mode 1", [710, 1270, 120, 22]))
    # PITCH ALG selector: node "pitchmode <0|1>" -> sel 0 1 -> sets the two buttons;
    # clicking VARISPEED/PITCHSHIFT~ button sends "setpitchmode 0/1" to node.
    boxes.append(newobj("pop-sel-pitchmode", "sel 0 1", [430, 1300, 70, 22], 1, 3, ["bang", "bang", "bang"]))
    boxes.append(message("pop-msg-pitch-var-on", "set 1", [510, 1300, 64, 22]))
    boxes.append(message("pop-msg-pitch-var-off", "set 0", [510, 1330, 64, 22]))
    boxes.append(message("pop-msg-pitch-shift-on", "set 1", [580, 1300, 64, 22]))
    boxes.append(message("pop-msg-pitch-shift-off", "set 0", [580, 1330, 64, 22]))
    boxes.append(newobj("pop-tb-pitch-var", "t b", [650, 1300, 44, 22], 1, 1, ["bang"]))
    boxes.append(newobj("pop-tb-pitch-shift", "t b", [650, 1330, 44, 22], 1, 1, ["bang"]))
    boxes.append(message("pop-msg-pitchmode0", "setpitchmode 0", [710, 1300, 140, 22]))
    boxes.append(message("pop-msg-pitchmode1", "setpitchmode 1", [710, 1330, 140, 22]))
    # numpad modifier keys while the POP-OUT window itself has keyboard focus
    boxes.append(newobj("pop-key", "key", [40, 1240, 50, 22], 0, 4, ["int", "int", "int", "int"]))
    boxes.append(newobj("pop-keyup", "keyup", [100, 1240, 50, 22], 0, 4, ["int", "int", "int", "int"]))
    boxes.append(newobj("pop-prep-keydown", "prepend keydown", [160, 1240, 130, 22]))
    boxes.append(newobj("pop-prep-keyup", "prepend keyup", [300, 1240, 130, 22]))

    lines += [
        # window setup / open (ONLY on POP-OUT click; delayed 60 ms so it lands on the open window;
        # nothing here runs at device startup)
        line("pop-rcv-setup", 0, "pop-setupdelay", 0),
        line("pop-setupdelay", 0, "pop-winsetup", 0),
        line("pop-winsetup", 0, "pop-thispatcher", 0),
        # node broadcasts -> popup UI
        line("pop-rcv-ui", 0, "pop-text", 0),
        line("pop-rcv-status", 0, "pop-pos", 0),
        line("pop-rcv-wave", 0, "pop-wave", 0),
        line("pop-rcv-insp", 0, "pop-insproute", 0),
        line("pop-rcv-gainui", 0, "pop-prep-gain", 0),
        line("pop-prep-gain", 0, "pop-gain", 0),
    ]
    for k, (name, target) in enumerate(POP_INSP):
        if name in ("mode", "pitchmode"):
            continue  # wired separately to pop-sel-mode / pop-sel-pitchmode (two-button switches)
        lines.append(line("pop-insproute", k, "pop-set-" + name, 0))
        lines.append(line("pop-set-" + name, 0, target, 0))
    lines += [
        line("pop-insproute", 0, "pop-sel-mode", 0),
        line("pop-sel-mode", 0, "pop-msg-mode-trig-on", 0),
        line("pop-sel-mode", 0, "pop-msg-mode-gate-off", 0),
        line("pop-sel-mode", 1, "pop-msg-mode-trig-off", 0),
        line("pop-sel-mode", 1, "pop-msg-mode-gate-on", 0),
        line("pop-msg-mode-trig-on", 0, "pop-mode-trig", 0),
        line("pop-msg-mode-trig-off", 0, "pop-mode-trig", 0),
        line("pop-msg-mode-gate-on", 0, "pop-mode-gate", 0),
        line("pop-msg-mode-gate-off", 0, "pop-mode-gate", 0),
        line("pop-mode-trig", 0, "pop-tb-mode-trig", 0),
        line("pop-mode-gate", 0, "pop-tb-mode-gate", 0),
        line("pop-tb-mode-trig", 0, "pop-msg-mode0", 0),
        line("pop-tb-mode-gate", 0, "pop-msg-mode1", 0),
        line("pop-msg-mode0", 0, "pop-snd-setcue", 0),
        line("pop-msg-mode1", 0, "pop-snd-setcue", 0),
        line("pop-insproute", 10, "pop-sel-pitchmode", 0),
        line("pop-sel-pitchmode", 0, "pop-msg-pitch-var-on", 0),
        line("pop-sel-pitchmode", 0, "pop-msg-pitch-shift-off", 0),
        line("pop-sel-pitchmode", 1, "pop-msg-pitch-var-off", 0),
        line("pop-sel-pitchmode", 1, "pop-msg-pitch-shift-on", 0),
        line("pop-msg-pitch-var-on", 0, "pop-pitchmode-var", 0),
        line("pop-msg-pitch-var-off", 0, "pop-pitchmode-var", 0),
        line("pop-msg-pitch-shift-on", 0, "pop-pitchmode-shift", 0),
        line("pop-msg-pitch-shift-off", 0, "pop-pitchmode-shift", 0),
        line("pop-pitchmode-var", 0, "pop-tb-pitch-var", 0),
        line("pop-pitchmode-shift", 0, "pop-tb-pitch-shift", 0),
        line("pop-tb-pitch-var", 0, "pop-msg-pitchmode0", 0),
        line("pop-tb-pitch-shift", 0, "pop-msg-pitchmode1", 0),
        line("pop-msg-pitchmode0", 0, "pop-snd-setcue", 0),
        line("pop-msg-pitchmode1", 0, "pop-snd-setcue", 0),
        line("pop-insproute", len(POP_INSP), "pop-msg-nameclear", 0),
        line("pop-msg-nameclear", 0, "pop-name", 0),
        # editable name field: SET button bangs the field; Enter also outputs (keymode 1).
        # route text strips the textedit "text" prefix; both outlets cover prefix/no-prefix.
        line("pop-setname", 0, "pop-name", 0),
        line("pop-name", 0, "pop-route-text", 0),
        line("pop-route-text", 0, "pop-prep-rename", 0),
        line("pop-route-text", 1, "pop-prep-rename", 0),
        line("pop-prep-rename", 0, "pop-snd-waveev", 0),
        # global pitch algorithm / quality controls -> node (via root #0setcue receiver)
        line("pop-pitchquality", 0, "pop-prep-pitchquality", 0),
        line("pop-prep-pitchquality", 0, "pop-snd-setcue", 0),
    ]
    # popup inspector -> node (via root setcue)
    for src, pname in POP_CTRL:
        lines.append(line(src, 0, "pop-setcue-" + pname, 0))
        lines.append(line("pop-setcue-" + pname, 0, "pop-snd-setcue", 0))
    lines += [
        line("pop-wave", 0, "pop-snd-waveev", 0),
        line("pop-gain", 0, "pop-snd-popgain", 0),
        line("pop-drop", 0, "pop-snd-drop", 0),
        line("pop-del", 0, "pop-msg-del", 0),
        line("pop-msg-del", 0, "pop-snd-waveev", 0),
        # pitch pads panel -> node (#0waveevents -> root obj-rcv-waveev -> obj-node)
        line("pop-ps-prev", 0, "pop-msg-slotprev", 0),
        line("pop-ps-next", 0, "pop-msg-slotnext", 0),
        line("pop-ps-add", 0, "pop-msg-addpitch", 0),
        line("pop-ps-del", 0, "pop-msg-removepitch", 0),
        line("pop-ps-m12", 0, "pop-msg-adjm12", 0),
        line("pop-ps-m1", 0, "pop-msg-adjm1", 0),
        line("pop-ps-p1", 0, "pop-msg-adjp1", 0),
        line("pop-ps-p12", 0, "pop-msg-adjp12", 0),
        line("pop-msg-slotprev", 0, "pop-snd-waveev", 0),
        line("pop-msg-slotnext", 0, "pop-snd-waveev", 0),
        line("pop-msg-addpitch", 0, "pop-snd-waveev", 0),
        line("pop-msg-removepitch", 0, "pop-snd-waveev", 0),
        line("pop-msg-adjm12", 0, "pop-snd-waveev", 0),
        line("pop-msg-adjm1", 0, "pop-snd-waveev", 0),
        line("pop-msg-adjp1", 0, "pop-snd-waveev", 0),
        line("pop-msg-adjp12", 0, "pop-snd-waveev", 0),
        # numpad modifiers while POP-OUT window has focus -> node via #0waveevents
        line("pop-key", 0, "pop-prep-keydown", 0),
        line("pop-prep-keydown", 0, "pop-snd-waveev", 0),
        line("pop-keyup", 0, "pop-prep-keyup", 0),
        line("pop-prep-keyup", 0, "pop-snd-waveev", 0),
    ]

    # Panel behind the pitch-pads controls: added after the controls but BEFORE the
    # global background panel so it sits behind its controls and in front of pop-panel.
    # Background panel MUST be last in the box list: Max draws higher-index boxes behind
    # lower-index ones, so putting it first would cover the whole window (blank screen).
    boxes.append(panel_box("pop-ps-panel", [632, 448, 352, 202], [0.18, 0.18, 0.21, 1.0]))
    boxes.append(panel_box("pop-panel", [0, 0, POP_W, POP_H], [0.13, 0.13, 0.14, 1.0]))
    apply_hints(boxes, POPUP_HINTS)

    return {
        "fileversion": 1,
        "appversion": {"major": 8, "minor": 1, "revision": 2, "architecture": "x64", "modernui": 1},
        "classnamespace": "box",
        "rect": [40.0, 40.0, 1080.0, 740.0],
        "openrect": [0.0, 0.0, 0.0, 240.0],
        "bglocked": 0,
        "openinpresentation": 1,
        "default_fontsize": 10.0,
        "default_fontface": 0,
        "default_fontname": "Arial Bold",
        "gridonopen": 0,
        "gridsize": [8.0, 8.0],
        "gridsnaponopen": 0,
        "objectsnaponopen": 0,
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
        "devicewidth": 0.0,
        "description": "CueSampler detached window",
        "digest": "",
        "tags": "",
        "style": "",
        "subpatcher_template": "",
        "boxes": boxes,
        "lines": lines,
    }


def build_boxes(dev=False):
    boxes = []

    # ---------------- UI (visible in the Live device panel) ----------------
    # The Live device strip is FIXED at 169 px height - everything below y = 168 is
    # clipped (and does not scroll in Live). Keep the docked UI inside y <= 168;
    # the full-size view (bigger waveform, inspector header, cue list) is in POP-OUT.
    boxes.append(box(
        "obj-title", "live.comment", [12, 4, 62, 18],
        numinlets=1, numoutlets=0, text="CueSampler",
        textjustification=0, presentation=1, presentation_rect=[12, 4, 62, 18],
        fontsize=10.0, parameter_enable=0,
    ))
    boxes.append(text_field_box("obj-name", [78, 3, 252, 20], fontsize=10.0))
    boxes.append(textbutton_box("obj-btn-setname", [334, 3, 38, 20], "SET", fontsize=8.5))
    boxes.append(textbutton_box("obj-btn-del", [376, 3, 46, 20], "DEL", fontsize=8.5,
                                bgcolor=[0.38, 0.18, 0.18, 1.0]))
    # POP-OUT icon (two joined squares). Arial lacks U+29C9; Segoe UI Symbol ships it on Windows.
    boxes.append(textbutton_box("obj-btn-pop", [426, 3, 28, 20], "⧉", fontsize=10.0,
                                fontname="Segoe UI Symbol",
                                annotation="POP-OUT (detached window)"))
    # Drop WAV directly on the waveform: dropfile overlay matching the jsui rect.
    # ignoreclick=1 keeps file drops working while mouse clicks/drags pass through to
    # the jsui below (region click/play, double-click edits, edge drags, zoom).
    boxes.append(box(
        "obj-drop", "dropfile", [12, 26, 456, 66],
        numinlets=1, numoutlets=2, outlettype=["", ""], types=[],
        rounded=4.0, bordercolor=[0.45, 0.45, 0.45, 1.0], ignoreclick=1,
        presentation=1, presentation_rect=[12, 26, 456, 66],
    ))
    # custom jsui waveform view: waveform + ALL cue regions + active highlight + playhead
    # (no grid/ruler/ticks - see cueview.js)
    boxes.append(box(
        "obj-wave", "jsui", [12, 26, 456, 66],
        numinlets=1, numoutlets=1, outlettype=[""],
        filename="cueview.js", border=0, ignoreclick=0, parameter_enable=0,
        presentation=1, presentation_rect=[12, 26, 456, 66],
    ))
    # single-line playback position / selected cue readout
    boxes.append(box(
        "obj-pos", "textedit", [12, 96, 456, 18],
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="ready",
        readonly=1, fontname="Consolas", fontsize=10.0, wordwrap=0, autoscroll=1,
        bgcolor=[0.07, 0.07, 0.07, 1.0], textcolor=[1.0, 0.85, 0.4, 1.0],
        rounded=4.0, presentation=1, presentation_rect=[12, 96, 456, 18],
    ))

    # ---- cue inspector (compact row inside the 169 px strip; live.* = Live parameters) ----
    # Uniform 36 px control height; centered labels above each control with a 4 px gap.
    # Order: ... pitch group (PITCH, PITCH ALG, QUALITY), then GAIN as the last control.
    boxes.append(live_label("lbl-mode", [12, 118, 44, 10], "MODE"))
    boxes.append(live_label("lbl-rev", [60, 118, 24, 10], "REV"))
    boxes.append(live_label("lbl-fadein", [88, 118, 44, 10], "FADE IN"))
    boxes.append(live_label("lbl-fadeout", [136, 118, 44, 10], "FADE OUT"))
    boxes.append(live_label("lbl-warp", [184, 118, 26, 10], "WARP"))
    boxes.append(live_label("lbl-beats", [214, 118, 36, 10], "BEATS"))
    boxes.append(live_label("lbl-pitch", [258, 118, 44, 10], "PITCH"))
    boxes.append(live_label("lbl-pitchalg", [306, 118, 64, 10], "PITCH ALG"))
    boxes.append(live_label("lbl-pitchqual", [374, 118, 50, 10], "QUALITY"))
    boxes.append(live_label("lbl-gain", [432, 118, 36, 10], "GAIN"))

    # Simpler-style vertical switches: options stacked and glued together (2 rows).
    # Live parameters "Cue Mode" and "Pitch Algorithm" stay single automatable params;
    # live.tab outlet 0 = index 0/1. num_lines=2 stacks the rows.
    boxes.append(live_ui(
        "obj-mode", "live.tab", [12, 132, 44, 36], 3, ["", "", "float"],
        param_valueof("Cue Mode", "Mode", 0, 1, 0, ptype=2, enum=["TRIG", "GATE"]),
        fontname="Arial Bold", fontsize=8.0,
        num_lines_patching=2, num_lines_presentation=2, multiline=1,
        spacing_x=0.0, spacing_y=0.0,
    ))
    boxes.append(live_ui(
        "obj-reverse", "live.toggle", [60, 132, 24, 36], 1, [""],
        param_valueof("Cue Reverse", "Reverse", 0, 1, 0, ptype=2, enum=["off", "on"]),
    ))
    boxes.append(live_ui(
        "obj-fadein", "live.numbox", [88, 132, 44, 36], 2, ["", "float"],
        param_valueof("Cue Fade In", "Fade In", 0, 5000, 0),
        fontsize=8.0,
    ))
    boxes.append(live_ui(
        "obj-fadeout", "live.numbox", [136, 132, 44, 36], 2, ["", "float"],
        param_valueof("Cue Fade Out", "Fade Out", 0, 5000, 0),
        fontsize=8.0,
    ))
    boxes.append(live_ui(
        "obj-warp", "live.toggle", [184, 132, 26, 36], 1, [""],
        param_valueof("Cue Warp", "Warp", 0, 1, 0, ptype=2, enum=["off", "on"]),
    ))
    boxes.append(live_ui(
        "obj-warpbeats", "live.numbox", [214, 132, 36, 36], 2, ["", "float"],
        param_valueof("Cue Warp Beats", "Warp Beats", 0, 64, 0),
        fontsize=8.0,
    ))
    boxes.append(live_ui(
        "obj-pitch", "live.numbox", [258, 132, 44, 36], 2, ["", "float"],
        param_valueof("Cue Pitch", "Pitch", -48, 48, 0),
        fontsize=8.0,
    ))
    boxes.append(live_ui(
        "obj-pitchmode", "live.tab", [306, 132, 64, 36], 3, ["", "", "float"],
        param_valueof("Pitch Algorithm", "Pitch Alg", 0, 1, 0, ptype=2,
                      enum=["VARISPEED", "PITCHSHIFT~"]),
        fontname="Arial Bold", fontsize=8.0,
        num_lines_patching=2, num_lines_presentation=2, multiline=1,
        spacing_x=0.0, spacing_y=0.0,
    ))
    boxes.append(live_ui(
        "obj-pitchquality", "live.menu", [374, 132, 50, 36], 3, ["", "", "float"],
        param_valueof("Pitch Quality", "Pitch Quality", 0, 3, 0, ptype=2,
                      enum=["BASIC", "GOOD", "BETTER", "BEST"]),
        fontsize=8.0,
    ))
    # GAIN is the last control on the right; its built-in parameter name is hidden
    # (showname=0) so only the centered custom label "GAIN" is visible.
    boxes.append(live_ui(
        "obj-gain", "live.dial", [432, 132, 36, 36], 2, ["", "float"],
        param_valueof("Gain", "Gain", 0, 2, 1.0),
        fontsize=8.0, showname=0,
    ))

    # ---------------- patcher logic (hidden in Live, visible in Max editor) ----------------
    # --- node.script + routers ---
    boxes.append(newobj("obj-parse", "prepend parse", [40, 300, 100, 22]))
    boxes.append(newobj(
        "obj-node", "node.script cuesampler.js @autostart 1", [180, 300, 230, 22], 1, 2, ["", ""],
        saved_object_attributes={"autostart": 1, "defer": 0, "watch": 0},
    ))
    boxes.append(newobj(
        "obj-route", "route to_ui to_play to_rate to_env to_buf to_wave to_status to_insp to_state to_dsp",
        [180, 340, 520, 22], 1, 11, [""] * 11,
    ))

    # --- inspector: node -> controls (set without feedback) ---
    # title/info go only to the POP-OUT window (see send #0insp further down);
    # name goes to both the docked field and the POP-OUT field.
    boxes.append(newobj(
        "obj-insproute", "route mode reverse pitch fadein fadeout warp warpbeats name pitchmode pitchquality slotinfo variantinfo nameclear",
        [700, 300, 650, 22], 1, 14, [""] * 14,
    ))
    insp_targets = [
        ("mode", "obj-mode"), ("reverse", "obj-reverse"), ("pitch", "obj-pitch"),
        ("fadein", "obj-fadein"), ("fadeout", "obj-fadeout"), ("warp", "obj-warp"),
        ("warpbeats", "obj-warpbeats"), ("name", "obj-name"), ("pitchmode", "obj-pitchmode"),
        ("pitchquality", "obj-pitchquality"),
    ]
    # outlets len(insp_targets) and +1 are slotinfo / variantinfo (shown only in POP-OUT);
    # nameclear follows them.
    nameclear_out = len(insp_targets) + 2
    for k, (name, target) in enumerate(insp_targets):
        x = 700 + (k % 7) * 62
        y = 340 + (k // 7) * 34
        boxes.append(newobj("obj-set-" + name, "prepend set", [x, y, 64, 22]))
    boxes.append(message("obj-msg-nameclear", "clear", [700 + nameclear_out * 62, 340, 70, 22]))
    boxes.append(newobj("obj-route-text", "route text", [700, 420, 90, 22], 1, 2, ["", ""]))
    boxes.append(newobj("obj-prep-rename", "prepend rename", [810, 420, 130, 22]))
    lines = []
    for k, (name, target) in enumerate(insp_targets):
        lines.append(line("obj-insproute", k, "obj-set-" + name, 0))
        lines.append(line("obj-set-" + name, 0, target, 0))
    lines += [
        line("obj-insproute", nameclear_out, "obj-msg-nameclear", 0),
        line("obj-msg-nameclear", 0, "obj-name", 0),
        # editable name field: SET bangs the textedit (outputs buffer); Enter outputs too
        line("obj-btn-setname", 0, "obj-name", 0),
        line("obj-name", 0, "obj-route-text", 0),
        line("obj-route-text", 0, "obj-prep-rename", 0),
        line("obj-route-text", 1, "obj-prep-rename", 0),
        line("obj-prep-rename", 0, "obj-node", 0),
    ]

    # --- numpad variant modifiers ([key]/[keyup] receive keys only while the device
    # patcher window has keyboard focus; POP-OUT has its own copies for its window) ---
    boxes.append(newobj("obj-key", "key", [40, 1040, 50, 22], 0, 4, ["int", "int", "int", "int"]))
    boxes.append(newobj("obj-keyup", "keyup", [100, 1040, 50, 22], 0, 4, ["int", "int", "int", "int"]))
    boxes.append(newobj("obj-prep-keydown", "prepend keydown", [160, 1040, 130, 22]))
    boxes.append(newobj("obj-prep-keyup", "prepend keyup", [300, 1040, 130, 22]))
    lines += [
        line("obj-key", 0, "obj-prep-keydown", 0),
        line("obj-prep-keydown", 0, "obj-node", 0),
        line("obj-keyup", 0, "obj-prep-keyup", 0),
        line("obj-prep-keyup", 0, "obj-node", 0),
    ]

    # --- inspector controls -> node.script ---
    ctrl_params = [
        ("obj-mode", "mode"), ("obj-reverse", "reverse"), ("obj-pitch", "pitch"),
        ("obj-fadein", "fadein"), ("obj-fadeout", "fadeout"), ("obj-warp", "warp"),
        ("obj-warpbeats", "warpbeats"),
    ]
    for k, (src, pname) in enumerate(ctrl_params):
        boxes.append(newobj("obj-setcue-" + pname, "prepend setcue " + pname, [40 + k * 128, 680, 124, 22]))
        lines.append(line(src, 0, "obj-setcue-" + pname, 0))
        lines.append(line("obj-setcue-" + pname, 0, "obj-node", 0))

    boxes.append(newobj("obj-prep-pitchmode", "prepend setpitchmode", [40, 720, 140, 22]))
    lines.append(line("obj-pitchmode", 0, "obj-prep-pitchmode", 0))
    lines.append(line("obj-prep-pitchmode", 0, "obj-node", 0))
    boxes.append(newobj("obj-prep-pitchquality", "prepend setpitchquality", [200, 720, 150, 22]))
    lines.append(line("obj-pitchquality", 0, "obj-prep-pitchquality", 0))
    lines.append(line("obj-prep-pitchquality", 0, "obj-node", 0))

    boxes.append(message("obj-msg-delsel", "delselected", [40, 1140, 120, 22]))
    lines.append(line("obj-btn-del", 0, "obj-msg-delsel", 0))
    lines.append(line("obj-msg-delsel", 0, "obj-node", 0))

    # --- audio voice: groove~ + envelope + master gain ---
    boxes.append(newobj("obj-buffer", "buffer~ cueaudio 0 2", [40, 420, 150, 22], 1, 2, ["float", "bang"]))
    boxes.append(newobj("obj-groove", "groove~ cueaudio 2", [240, 420, 150, 22], 3, 3, ["signal", "signal", "signal"]))
    boxes.append(newobj("obj-sigrate", "sig~ 1", [240, 380, 60, 22], 1, 1, ["signal"]))
    boxes.append(newobj("obj-envline", "line~", [430, 420, 50, 22], 1, 1, ["signal"]))
    boxes.append(newobj("obj-gainline", "line~", [490, 420, 50, 22], 1, 1, ["signal"]))
    boxes.append(newobj("obj-envgain", "*~", [560, 420, 40, 22], 2, 1, ["signal"]))
    boxes.append(newobj("obj-mulL", "*~", [620, 420, 40, 22], 2, 1, ["signal"]))
    boxes.append(newobj("obj-mulR", "*~", [670, 420, 40, 22], 2, 1, ["signal"]))
    boxes.append(newobj("obj-plugout", "plugout~", [730, 420, 60, 22], 2, 2, ["signal", "signal"]))
    boxes.append(newobj("obj-loadbang", "loadbang", [430, 340, 70, 22], 1, 1, ["bang"]))
    boxes.append(message("obj-env0", "0", [520, 340, 30, 22]))
    boxes.append(message("obj-gain1", "1", [560, 340, 30, 22]))
    # --- global pitch algorithm: dry = varispeed (groove~ rate), wet = pitchshift~ ---
    # to_dsp 'pitch <factor>' -> sig~ -> both pitchshift~ factor inlets
    # to_dsp 'dry <gain> <ms>' / 'wet <gain> <ms>' -> line~ crossfade gains at trigger
    boxes.append(newobj("obj-dsproute", "route pitch dry wet quality", [40, 1180, 180, 22], 1, 5, [""] * 5))
    boxes.append(newobj("obj-qualpre", "prepend quality", [240, 1300, 120, 22]))
    boxes.append(newobj("obj-pitchsig", "sig~ 1", [220, 1180, 80, 22], 1, 1, ["signal"]))
    boxes.append(newobj("obj-dryline", "line~", [320, 1180, 80, 22], 1, 1, ["signal"]))
    boxes.append(newobj("obj-wetline", "line~", [420, 1180, 80, 22], 1, 1, ["signal"]))
    boxes.append(newobj("obj-pitchL", "pitchshift~", [520, 1180, 100, 22], 2, 2, ["signal", ""]))
    boxes.append(newobj("obj-pitchR", "pitchshift~", [640, 1180, 100, 22], 2, 2, ["signal", ""]))
    boxes.append(newobj("obj-muldryL", "*~", [520, 1220, 60, 22], 2, 1, ["signal"]))
    boxes.append(newobj("obj-mulwetL", "*~", [520, 1250, 60, 22], 2, 1, ["signal"]))
    boxes.append(newobj("obj-addL", "+~", [600, 1230, 60, 22], 2, 1, ["signal"]))
    boxes.append(newobj("obj-muldryR", "*~", [680, 1220, 60, 22], 2, 1, ["signal"]))
    boxes.append(newobj("obj-mulwetR", "*~", [680, 1250, 60, 22], 2, 1, ["signal"]))
    boxes.append(newobj("obj-addR", "+~", [760, 1230, 60, 22], 2, 1, ["signal"]))
    boxes.append(message("obj-dryinit", "1", [220, 1220, 40, 22]))
    boxes.append(message("obj-wetinit", "0", [220, 1250, 40, 22]))

    lines += [
        # dropfile -> parse -> node
        line("obj-drop", 0, "obj-parse", 0),
        line("obj-parse", 0, "obj-node", 0),
        # node -> route -> targets
        line("obj-node", 0, "obj-route", 0),
        line("obj-route", 1, "obj-groove", 0),      # to_play: float position / stop
        line("obj-route", 2, "obj-sigrate", 0),     # to_rate: playback rate signal
        line("obj-route", 3, "obj-envline", 0),     # to_env: line~ breakpoints
        line("obj-route", 4, "obj-buffer", 0),      # to_buf: read
        line("obj-route", 5, "obj-wave", 0),        # to_wave: jsui messages
        line("obj-route", 6, "obj-pos", 0),         # to_status
        line("obj-route", 7, "obj-insproute", 0),   # to_insp
        line("obj-route", 9, "obj-dsproute", 0),    # to_dsp: pitch / dry / wet
        # waveform events (jsui): select <i>, click <i> (play cue), moved <i> <start> <end>
        line("obj-wave", 0, "obj-node", 0),
        # rate signal + envelope/gain chain
        line("obj-sigrate", 0, "obj-groove", 0),
        line("obj-loadbang", 0, "obj-env0", 0),
        line("obj-loadbang", 0, "obj-gain1", 0),
        line("obj-env0", 0, "obj-envline", 0),
        line("obj-gain1", 0, "obj-gainline", 0),
        line("obj-envline", 0, "obj-envgain", 0),
        line("obj-gainline", 0, "obj-envgain", 1),
        line("obj-gain", 0, "obj-gainline", 0),
        line("obj-envgain", 0, "obj-mulL", 1),
        line("obj-envgain", 0, "obj-mulR", 1),
        line("obj-mulL", 0, "obj-plugout", 0),
        line("obj-mulR", 0, "obj-plugout", 1),
        # global pitch algorithm: groove -> dry/varispeed + wet/pitchshift~ -> sum -> env*gain
        line("obj-dsproute", 0, "obj-pitchsig", 0),
        line("obj-dsproute", 1, "obj-dryline", 0),
        line("obj-dsproute", 2, "obj-wetline", 0),
        line("obj-dsproute", 3, "obj-qualpre", 0),
        line("obj-qualpre", 0, "obj-pitchL", 0),
        line("obj-qualpre", 0, "obj-pitchR", 0),
        line("obj-loadbang", 0, "obj-dryinit", 0),
        line("obj-loadbang", 0, "obj-wetinit", 0),
        line("obj-dryinit", 0, "obj-dryline", 0),
        line("obj-wetinit", 0, "obj-wetline", 0),
        line("obj-pitchsig", 0, "obj-pitchL", 1),
        line("obj-pitchsig", 0, "obj-pitchR", 1),
        line("obj-groove", 0, "obj-muldryL", 0),
        line("obj-groove", 1, "obj-muldryR", 0),
        line("obj-groove", 0, "obj-pitchL", 0),
        line("obj-groove", 1, "obj-pitchR", 0),
        line("obj-pitchL", 0, "obj-mulwetL", 0),
        line("obj-pitchR", 0, "obj-mulwetR", 0),
        line("obj-dryline", 0, "obj-muldryL", 1),
        line("obj-dryline", 0, "obj-muldryR", 1),
        line("obj-wetline", 0, "obj-mulwetL", 1),
        line("obj-wetline", 0, "obj-mulwetR", 1),
        line("obj-muldryL", 0, "obj-addL", 0),
        line("obj-mulwetL", 0, "obj-addL", 1),
        line("obj-muldryR", 0, "obj-addR", 0),
        line("obj-mulwetR", 0, "obj-addR", 1),
        line("obj-addL", 0, "obj-mulL", 0),
        line("obj-addR", 0, "obj-mulR", 0),
    ]

    # --- MIDI notes ---
    boxes.append(newobj("obj-notein", "notein", [20, 520, 60, 22], 1, 3, ["int", "int", "int"]))
    boxes.append(newobj("obj-pack", "pack i i", [100, 520, 70, 22], 2, 1, ["int"]))
    boxes.append(newobj("obj-note", "prepend note", [190, 520, 100, 22]))
    lines += [
        line("obj-notein", 0, "obj-pack", 0),
        line("obj-notein", 1, "obj-pack", 1),
        line("obj-pack", 0, "obj-note", 0),
        line("obj-note", 0, "obj-node", 0),
    ]

    # --- host transport + tempo (plugsync~) ---
    boxes.append(newobj(
        "obj-sync", "plugsync~", [180, 560, 90, 22], 1, 9,
        ["int", "int", "int", "float", "list", "float", "float", "int", "int"],
    ))
    boxes.append(newobj("obj-change", "change", [290, 560, 70, 22], 1, 1, ["int"]))
    boxes.append(newobj("obj-transport", "prepend transport", [380, 560, 130, 22], 1, 1, [""]))
    # speedlim (not change): node.script starts asynchronously, so the single "changed"
    # value could be emitted before its handlers exist and be lost forever. With speedlim
    # and a continuous source the value is re-sent roughly once per second.
    boxes.append(newobj("obj-spbchange", "speedlim 1000", [290, 595, 80, 22], 1, 1, ["float"]))
    boxes.append(newobj("obj-spbpre", "prepend samplesperbeat", [390, 595, 140, 22], 1, 1, [""]))
    # Live sample rate without "samplerate~" (not available in Live's Max runtime):
    # mstosamps~ converts 1000 ms into samples -> equals the current sample rate in Hz.
    boxes.append(newobj("obj-srateconst", "sig~ 1000", [160, 630, 70, 22], 1, 1, ["signal"]))
    boxes.append(newobj("obj-mstosamps", "mstosamps~", [240, 630, 80, 22], 1, 1, ["signal"]))
    boxes.append(newobj("obj-srsnap", "snapshot~ 500", [330, 630, 90, 22], 1, 1, ["float"]))
    boxes.append(newobj("obj-srpre", "prepend samplerate", [430, 630, 130, 22], 1, 1, [""]))
    lines += [
        line("obj-sync", 0, "obj-change", 0),      # left outlet: 1 = transport running, 0 = stopped/paused
        line("obj-change", 0, "obj-transport", 0),
        line("obj-transport", 0, "obj-node", 0),   # transport 0 -> stop cue playback
        line("obj-sync", 5, "obj-spbchange", 0),   # 6th outlet: tempo in samples per beat
        line("obj-spbchange", 0, "obj-spbpre", 0),
        line("obj-spbpre", 0, "obj-node", 0),
        line("obj-srateconst", 0, "obj-mstosamps", 0),
        line("obj-mstosamps", 0, "obj-srsnap", 0),
        line("obj-srsnap", 0, "obj-srpre", 0),     # polls every 500 ms, so it survives async node startup
        line("obj-srpre", 0, "obj-node", 0),
    ]

    # --- CC123 (All Notes Off) from Live Stop ---
    boxes.append(newobj("obj-midiin", "midiin", [20, 760, 70, 22], 1, 1, ["int"]))
    boxes.append(newobj(
        "obj-midiparse", "midiparse", [110, 760, 90, 22], 1, 7,
        ["", "", "", "int", "int", "int", "int"],
    ))
    boxes.append(newobj("obj-ccroute", "route 123", [220, 760, 90, 22], 1, 2, ["", ""]))
    boxes.append(newobj("obj-cc123", "prepend cc123", [330, 760, 110, 22], 1, 1, [""]))
    lines += [
        line("obj-midiin", 0, "obj-midiparse", 0),
        line("obj-midiparse", 2, "obj-ccroute", 0),  # CC number/value
        line("obj-ccroute", 0, "obj-cc123", 0),      # CC 123 (All Notes Off) -> node.script
        line("obj-cc123", 0, "obj-node", 0),
    ]

    # --- project state: cue attributes stored in the Live set / device presets ---
    # node.script -> to_state (URL-encoded JSON) -> pattr attrs_json (thru 0: no echo)
    #   -> delay 0 -> pattrstorage "store 1"
    # pattrstorage is in Parameter Mode with Initial Enable + Auto-update Initial Value,
    # so Live keeps its whole storage state inside the .als / preset (no files on disk).
    # On device init: "recall 1" pushes the stored value into pattr, then "bang" makes
    # pattr output it -> "state <symbol>" -> node.script.
    boxes.append(newobj(
        "obj-statepattr", "pattr attrs_json @type symbol @thru 0 @autorestore 0",
        [900, 560, 320, 22], 1, 1, [""],
    ))
    boxes.append(newobj("obj-storedelay", "delay 0", [900, 600, 60, 22], 1, 1, ["bang"]))
    boxes.append(message("obj-storemsg", "store 1", [980, 600, 60, 22]))
    boxes.append(newobj(
        "obj-pattrstorage",
        "pattrstorage cuesampler_attrs @parameter_enable 1 @paraminitmode 1 @_parameter_initial_enable 1 @savemode 0 @autorestore 0",
        [900, 640, 520, 22], 1, 1, [""],
        parameter_enable=1,
        saved_attribute_attributes={"valueof": {
            "parameter_longname": "CueSampler State",
            "parameter_shortname": "State",
            "parameter_type": 3,
            "parameter_linknames": 1,
        }},
        saved_object_attributes={
            "client_rect": [100, 100, 500, 600],
            "storage_rect": [200, 200, 800, 500],
            "parameter_enable": 1,
        },
        varname="cuesampler_attrs",
    ))
    boxes.append(newobj("obj-ltdev", "live.thisdevice", [900, 690, 110, 22], 1, 3, ["bang", "bang", ""]))
    boxes.append(newobj("obj-loadbang-state", "loadbang", [1020, 690, 70, 22], 1, 1, ["bang"]))
    boxes.append(newobj("obj-recalldelay", "delay 100", [900, 720, 70, 22], 1, 1, ["bang"]))
    boxes.append(message("obj-recallmsg", "recall 1", [980, 720, 60, 22]))
    boxes.append(newobj("obj-bangdelay", "delay 200", [1050, 720, 70, 22], 1, 1, ["bang"]))
    boxes.append(message("obj-bangmsg", "bang", [1130, 720, 40, 22]))
    boxes.append(newobj("obj-statepre", "prepend state", [900, 770, 100, 22], 1, 1, [""]))
    lines += [
        line("obj-route", 8, "obj-statepattr", 0),      # to_state -> pattr (thru 0)
        line("obj-route", 8, "obj-storedelay", 0),
        line("obj-storedelay", 0, "obj-storemsg", 0),
        line("obj-storemsg", 0, "obj-pattrstorage", 0),
        line("obj-ltdev", 0, "obj-recalldelay", 0),
        line("obj-loadbang-state", 0, "obj-recalldelay", 0),
        line("obj-recalldelay", 0, "obj-recallmsg", 0),
        line("obj-recallmsg", 0, "obj-pattrstorage", 0),
        line("obj-ltdev", 0, "obj-bangdelay", 0),
        line("obj-loadbang-state", 0, "obj-bangdelay", 0),
        line("obj-bangdelay", 0, "obj-bangmsg", 0),
        line("obj-bangmsg", 0, "obj-statepattr", 0),
        line("obj-statepattr", 0, "obj-statepre", 0),
        line("obj-statepre", 0, "obj-node", 0),
    ]

    # --- detached window: pcontrol + subpatcher p cuepop (inline patcher) ---
    # Docked POP-OUT opens the floating window; close it with the window's titlebar X.
    # All state stays in node.script, popup UI talks to the root via s/r objects #0...
    pop_patcher = build_pop_patcher()
    boxes.append(newobj("obj-pcontrol", "pcontrol", [900, 900, 70, 22], 1, 1, [""]))
    boxes.append(newobj("obj-popsub", "p cuepop", [1000, 900, 150, 22], 1, 0, [], patcher=pop_patcher))
    boxes.append(message("obj-msg-open", "open", [900, 940, 50, 22]))
    boxes.append(newobj("obj-snd-popsetup", "send #0popsetup", [900, 1000, 130, 22], 1, 1, [""]))
    boxes.append(newobj("obj-snd-ui", "send #0ui", [500, 880, 100, 22], 1, 1, [""]))
    boxes.append(newobj("obj-snd-wave", "send #0wave", [510, 910, 110, 22], 1, 1, [""]))
    boxes.append(newobj("obj-snd-status", "send #0status", [530, 940, 120, 22], 1, 1, [""]))
    boxes.append(newobj("obj-snd-insp", "send #0insp", [560, 970, 110, 22], 1, 1, [""]))
    boxes.append(newobj("obj-rcv-waveev", "receive #0waveevents", [680, 880, 150, 22], 1, 1, [""]))
    boxes.append(newobj("obj-rcv-drop", "receive #0drop", [680, 910, 120, 22], 1, 1, [""]))
    boxes.append(newobj("obj-rcv-setcue", "receive #0setcue", [680, 940, 130, 22], 1, 1, [""]))
    boxes.append(newobj("obj-rcv-popgain", "receive #0popgain", [680, 970, 130, 22], 1, 1, [""]))
    boxes.append(newobj("obj-prep-gain", "prepend set", [830, 970, 80, 22], 1, 1, [""]))
    boxes.append(newobj("obj-snd-gainui", "send #0gainui", [510, 1000, 110, 22], 1, 1, [""]))
    lines += [
        line("obj-btn-pop", 0, "obj-msg-open", 0),
        line("obj-btn-pop", 0, "obj-snd-popsetup", 0),
        line("obj-msg-open", 0, "obj-pcontrol", 0),
        line("obj-pcontrol", 0, "obj-popsub", 0),
        # node broadcasts mirrored to the popup
        line("obj-route", 0, "obj-snd-ui", 0),
        line("obj-route", 5, "obj-snd-wave", 0),
        line("obj-route", 6, "obj-snd-status", 0),
        line("obj-route", 7, "obj-snd-insp", 0),
        # popup events -> root -> node.script
        line("obj-rcv-waveev", 0, "obj-node", 0),
        line("obj-rcv-drop", 0, "obj-parse", 0),
        line("obj-rcv-setcue", 0, "obj-node", 0),
        # Gain sync: popup dial -> gain line + docked live.dial; docked live.dial -> popup dial
        line("obj-rcv-popgain", 0, "obj-gainline", 0),
        line("obj-rcv-popgain", 0, "obj-prep-gain", 0),
        line("obj-prep-gain", 0, "obj-gain", 0),
        line("obj-gain", 0, "obj-snd-gainui", 0),
        line("obj-gain1", 0, "obj-snd-gainui", 0),
    ]

    # --- dev/test build only: enables harness test hook and fixture / selection params ---
    # Never present in the release build. The test parameters are Live parameters (visible
    # to OSC/LOM) but not in presentation. Invoking --dev also requires cuesampler.js to be
    # in the same folder as the dev .amxd (it is: builds are written next to it).
    if dev:
        boxes.append(live_ui(
            "obj-dev-fixture", "live.dial", [900, 1140, 50, 40], 2, ["", "float"],
            param_valueof("Test Fixture", "TestFixture", 0, 10, 0, unitstyle=1),
            presentation=0, prect_hidden=True,
        ))
        boxes.append(newobj("obj-dev-fixture-pre", "prepend testfixture", [970, 1140, 130, 22]))
        lines += [
            line("obj-dev-fixture", 0, "obj-dev-fixture-pre", 0),
            line("obj-dev-fixture-pre", 0, "obj-node", 0),
        ]

        boxes.append(live_ui(
            "obj-dev-select", "live.dial", [900, 1190, 50, 40], 2, ["", "float"],
            param_valueof("Test Select", "TestSelect", 0, 32, 0, unitstyle=1),
            presentation=0, prect_hidden=True,
        ))
        boxes.append(newobj("obj-dev-select-pre", "prepend testselect", [970, 1190, 130, 22]))
        lines += [
            line("obj-dev-select", 0, "obj-dev-select-pre", 0),
            line("obj-dev-select-pre", 0, "obj-node", 0),
        ]

        boxes.append(live_ui(
            "obj-dev-edit", "live.dial", [900, 1240, 50, 40], 2, ["", "float"],
            param_valueof("Test Edit", "TestEdit", 0, 10, 0, unitstyle=1),
            presentation=0, prect_hidden=True,
        ))
        boxes.append(newobj("obj-dev-edit-pre", "prepend testedit", [970, 1240, 130, 22]))
        lines += [
            line("obj-dev-edit", 0, "obj-dev-edit-pre", 0),
            line("obj-dev-edit-pre", 0, "obj-node", 0),
        ]

    apply_hints(boxes, DOCKED_HINTS)
    return boxes, lines


def build_patcher(dev=False):
    boxes, lines = build_boxes(dev=dev)
    parameters = {
        "obj-mode": ["Mode", "Cue Mode", 0],
        "obj-reverse": ["Reverse", "Cue Reverse", 0],
        "obj-pitch": ["Pitch", "Cue Pitch", 0],
        "obj-fadein": ["Fade In", "Cue Fade In", 0],
        "obj-fadeout": ["Fade Out", "Cue Fade Out", 0],
        "obj-warp": ["Warp", "Cue Warp", 0],
        "obj-warpbeats": ["Warp Beats", "Cue Warp Beats", 0],
        "obj-gain": ["Gain", "Gain", 0],
        "obj-pitchmode": ["Pitch Algorithm", "Pitch Algorithm", 0],
        "obj-pitchquality": ["Pitch Quality", "Pitch Quality", 0],
    }
    if dev:
        parameters.update({
            "obj-dev-fixture": ["TestFixture", "Test Fixture", 0],
            "obj-dev-select": ["TestSelect", "Test Select", 0],
            "obj-dev-edit": ["TestEdit", "Test Edit", 0],
        })
    return {
        "patcher": {
            "fileversion": 1,
            "appversion": {"major": 8, "minor": 1, "revision": 2, "architecture": "x64", "modernui": 1},
            "classnamespace": "box",
            "rect": [120.0, 120.0, 1180.0, 860.0],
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
            "description": "Play semantic cue points stored in WAV cue chunks via MIDI notes; per-cue Gate/Fade/Reverse/Pitch/Warp inspector; global varispeed/pitchshift~ pitch algorithm.",
            "digest": "",
            "tags": "",
            "style": "",
            "subpatcher_template": "",
            "title": "CueSampler",
            "boxes": boxes,
            "lines": lines,
            "parameters": parameters,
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


def main(argv=None):
    import sys
    from datetime import date

    args = list(sys.argv[1:] if argv is None else argv)
    unknown = [a for a in args if a != "--dev"]
    if unknown:
        raise SystemExit(f"usage: build_device.py [--dev] (unknown arguments: {' '.join(unknown)})")
    dev = "--dev" in args
    patcher = build_patcher(dev=dev)
    maxpat = json.dumps(patcher, ensure_ascii=False, indent="\t")
    amxd = wrap_amxd(patcher)
    if dev:
        # Dev builds are named "CueSampler YYYY.MM.DD.N.amxd" (harness latestBuild convention)
        # and written NEXT TO cuesampler.js / cueview.js so Max resolves the external files.
        base = f"CueSampler {date.today():%Y.%m.%d}"
        n = 1
        while (HERE / f"{base}.{n}.amxd").exists():
            n += 1
        amxd_path = HERE / f"{base}.{n}.amxd"
        maxpat_path = HERE / f"{base}.{n}.maxpat"
        print("DEV BUILD (includes Test Fixture / Test Select params and UDP hook)")
    else:
        amxd_path = HERE / "CueSampler.amxd"
        maxpat_path = HERE / "CueSampler.maxpat"
    maxpat_path.write_text(maxpat, encoding="utf-8")
    amxd_path.write_bytes(amxd)
    print(f"wrote {amxd_path} ({len(amxd)} bytes)")
    print(f"wrote {maxpat_path} ({len(maxpat)} bytes)")
    # sanity: parse back + validate every patchline references an existing box/outlet
    b = amxd_path.read_bytes()
    assert b[:4] == b"ampf"
    i = b.find(b"ptch")
    n = struct.unpack("<I", b[i + 4:i + 8])[0]
    d = json.loads(b[i + 8:i + 8 + n].decode("utf-8").rstrip("\x00"))
    p = d["patcher"]

    def validate_patcher(pat, label="root"):
        by_id = {bx["box"]["id"]: bx["box"] for bx in pat["boxes"]}
        ids = [bx["box"]["id"] for bx in pat["boxes"]]
        assert len(ids) == len(set(ids)), f"{label}: duplicate box ids"
        for pl in pat["lines"]:
            src, so = pl["patchline"]["source"]
            dst, di = pl["patchline"]["destination"]
            assert src in by_id, f"{label}: missing source box {src}"
            assert dst in by_id, f"{label}: missing destination box {dst}"
            assert so < by_id[src]["numoutlets"], f"{label}: {src} outlet {so} out of range ({by_id[src]['numoutlets']})"
            assert di < by_id[dst]["numinlets"], f"{label}: {dst} inlet {di} out of range ({by_id[dst]['numinlets']})"
        for bx in pat["boxes"]:
            b = bx["box"]
            if "patcher" in b:
                validate_patcher(b["patcher"], label + "/" + b["id"])

    validate_patcher(p)
    # Regression guard: both waveform views must reach node.script (click/select/moved).
    root_lines = {(pl["patchline"]["source"][0], pl["patchline"]["source"][1],
                   pl["patchline"]["destination"][0], pl["patchline"]["destination"][1])
                  for pl in p["lines"]}
    for required in [
        ("obj-wave", 0, "obj-node", 0), ("obj-rcv-waveev", 0, "obj-node", 0),
        ("obj-key", 0, "obj-prep-keydown", 0), ("obj-prep-keydown", 0, "obj-node", 0),
        ("obj-keyup", 0, "obj-prep-keyup", 0), ("obj-prep-keyup", 0, "obj-node", 0),
        ("obj-insproute", 12, "obj-msg-nameclear", 0),
        ("obj-route", 9, "obj-dsproute", 0),
        ("obj-dsproute", 3, "obj-qualpre", 0),
        ("obj-qualpre", 0, "obj-pitchL", 0), ("obj-qualpre", 0, "obj-pitchR", 0),
        ("obj-groove", 0, "obj-pitchL", 0), ("obj-groove", 1, "obj-pitchR", 0),
        ("obj-addL", 0, "obj-mulL", 0), ("obj-addR", 0, "obj-mulR", 0),
        ("obj-mode", 0, "obj-setcue-mode", 0),
        ("obj-insproute", 0, "obj-set-mode", 0), ("obj-set-mode", 0, "obj-mode", 0),
        ("obj-pitchmode", 0, "obj-prep-pitchmode", 0),
        ("obj-insproute", 8, "obj-set-pitchmode", 0), ("obj-set-pitchmode", 0, "obj-pitchmode", 0),
    ]:
        assert required in root_lines, f"missing required line {required}"
    # old direct groove~->mul lines would sum with the dry/wet mix and double the signal
    for forbidden in [("obj-groove", 0, "obj-mulL", 0), ("obj-groove", 1, "obj-mulR", 0)]:
        assert forbidden not in root_lines, f"obsolete direct audio line {forbidden}"
    # waveform drop target: one dropfile overlay per waveform, click-through so the jsui
    # still receives region clicks/drags, wired to the same parse path
    by_id = {bx["box"]["id"]: bx["box"] for bx in p["boxes"]}
    assert by_id["obj-mode"]["maxclass"] == "live.tab", "docked MODE must be a two-segment live.tab switch"
    assert by_id["obj-pitchmode"]["maxclass"] == "live.tab", \
        "docked PITCH ALG must be a two-segment live.tab switch"
    ctrl_ids = ("obj-mode", "obj-reverse", "obj-fadein", "obj-fadeout", "obj-warp",
                "obj-warpbeats", "obj-pitch", "obj-pitchmode", "obj-pitchquality", "obj-gain")
    for cid in ctrl_ids:
        assert by_id[cid]["presentation_rect"][3] == 36.0, f"{cid} must have uniform 36 px height"
    assert by_id["obj-gain"].get("showname") == 0, "Gain dial must not draw its own duplicate label"
    assert by_id["obj-gain"]["presentation_rect"][0] == max(
        by_id[c]["presentation_rect"][0] for c in ctrl_ids), "GAIN must be the rightmost control"
    assert by_id["obj-drop"]["ignoreclick"] == 1, "docked waveform dropfile must ignore clicks"
    assert by_id["obj-drop"]["presentation_rect"] == by_id["obj-wave"]["presentation_rect"], \
        "docked dropfile must cover exactly the waveform"
    assert ("obj-drop", 0, "obj-parse", 0) in root_lines, "docked waveform drop not wired"
    # docked device view is fixed at 169 px: every visible root box must end at y <= 168
    for bx in p["boxes"]:
        b = bx["box"]
        if b.get("presentation") == 1 and "presentation_rect" in b:
            r = b["presentation_rect"]
            assert r[1] + r[3] <= 168.001, f"docked UI {b['id']} below 168 px: {r}"
    print("boxes:", len(p["boxes"]), "lines:", len(p["lines"]), "title:", p["title"])
    pop = [bx["box"] for bx in p["boxes"] if bx["box"]["id"] == "obj-popsub"][0]["patcher"]
    pop_lines = {(pl["patchline"]["source"][0], pl["patchline"]["source"][1],
                  pl["patchline"]["destination"][0], pl["patchline"]["destination"][1])
                 for pl in pop["lines"]}
    for required in [
        ("pop-set-slotinfo", 0, "pop-ps-info", 0),
        ("pop-set-variantinfo", 0, "pop-ps-vinfo", 0),
        ("pop-key", 0, "pop-prep-keydown", 0), ("pop-prep-keydown", 0, "pop-snd-waveev", 0),
        ("pop-keyup", 0, "pop-prep-keyup", 0), ("pop-prep-keyup", 0, "pop-snd-waveev", 0),
        ("pop-ps-prev", 0, "pop-msg-slotprev", 0),
        ("pop-ps-next", 0, "pop-msg-slotnext", 0),
        ("pop-ps-add", 0, "pop-msg-addpitch", 0),
        ("pop-ps-del", 0, "pop-msg-removepitch", 0),
        ("pop-ps-m12", 0, "pop-msg-adjm12", 0),
        ("pop-ps-m1", 0, "pop-msg-adjm1", 0),
        ("pop-ps-p1", 0, "pop-msg-adjp1", 0),
        ("pop-ps-p12", 0, "pop-msg-adjp12", 0),
        ("pop-msg-slotprev", 0, "pop-snd-waveev", 0),
        ("pop-msg-slotnext", 0, "pop-snd-waveev", 0),
        ("pop-msg-addpitch", 0, "pop-snd-waveev", 0),
        ("pop-msg-removepitch", 0, "pop-snd-waveev", 0),
        ("pop-msg-adjm12", 0, "pop-snd-waveev", 0),
        ("pop-msg-adjm1", 0, "pop-snd-waveev", 0),
        ("pop-msg-adjp1", 0, "pop-snd-waveev", 0),
        ("pop-msg-adjp12", 0, "pop-snd-waveev", 0),
        ("pop-mode-trig", 0, "pop-tb-mode-trig", 0),
        ("pop-mode-gate", 0, "pop-tb-mode-gate", 0),
        ("pop-tb-mode-trig", 0, "pop-msg-mode0", 0),
        ("pop-tb-mode-gate", 0, "pop-msg-mode1", 0),
        ("pop-msg-mode0", 0, "pop-snd-setcue", 0),
        ("pop-msg-mode1", 0, "pop-snd-setcue", 0),
        ("pop-insproute", 0, "pop-sel-mode", 0),
        ("pop-sel-mode", 0, "pop-msg-mode-trig-on", 0),
        ("pop-sel-mode", 0, "pop-msg-mode-gate-off", 0),
        ("pop-sel-mode", 1, "pop-msg-mode-trig-off", 0),
        ("pop-sel-mode", 1, "pop-msg-mode-gate-on", 0),
        ("pop-pitchmode-var", 0, "pop-tb-pitch-var", 0),
        ("pop-pitchmode-shift", 0, "pop-tb-pitch-shift", 0),
        ("pop-tb-pitch-var", 0, "pop-msg-pitchmode0", 0),
        ("pop-tb-pitch-shift", 0, "pop-msg-pitchmode1", 0),
        ("pop-msg-pitchmode0", 0, "pop-snd-setcue", 0),
        ("pop-msg-pitchmode1", 0, "pop-snd-setcue", 0),
        ("pop-insproute", 10, "pop-sel-pitchmode", 0),
        ("pop-sel-pitchmode", 0, "pop-msg-pitch-var-on", 0),
        ("pop-sel-pitchmode", 0, "pop-msg-pitch-shift-off", 0),
        ("pop-sel-pitchmode", 1, "pop-msg-pitch-var-off", 0),
        ("pop-sel-pitchmode", 1, "pop-msg-pitch-shift-on", 0),
    ]:
        assert required in pop_lines, f"missing required popup line {required}"
    pop_by_id = {bx["box"]["id"]: bx["box"] for bx in pop["boxes"]}
    for bid in ("pop-mode-trig", "pop-mode-gate", "pop-pitchmode-var", "pop-pitchmode-shift"):
        assert pop_by_id[bid]["maxclass"] == "textbutton" and pop_by_id[bid].get("mode") == 1, \
            f"{bid} must be a toggle textbutton"
    for top, bottom, label in (
        ("pop-mode-trig", "pop-mode-gate", "MODE"),
        ("pop-pitchmode-var", "pop-pitchmode-shift", "PITCH ALG"),
    ):
        mr1 = pop_by_id[top]["presentation_rect"]
        mr2 = pop_by_id[bottom]["presentation_rect"]
        assert mr1[0] == mr2[0] and mr1[2] == mr2[2] and abs(mr1[1] + mr1[3] - mr2[1]) < 0.001, \
            f"popup {label} options must be stacked directly on top of each other (no gap)"
    for cid in ("pop-mode-trig", "pop-mode-gate", "pop-reverse", "pop-fadein", "pop-fadeout",
                "pop-warp", "pop-warpbeats", "pop-gain", "pop-pitch", "pop-pitchmode-var",
                "pop-pitchmode-shift", "pop-pitchquality"):
        assert pop_by_id[cid]["presentation_rect"][3] in (21.0, 42.0), \
            f"{cid} must belong to the uniform 42 px control row"
    assert pop_by_id["pop-drop"]["ignoreclick"] == 1, "popup waveform dropfile must ignore clicks"
    assert pop_by_id["pop-drop"]["presentation_rect"] == pop_by_id["pop-wave"]["presentation_rect"], \
        "popup dropfile must cover exactly the waveform"
    assert ("pop-drop", 0, "pop-snd-drop", 0) in pop_lines, "popup waveform drop not wired"
    pop_ids = [bx["box"]["id"] for bx in pop["boxes"]]
    assert pop_ids[-1] == "pop-panel", "pop-panel must stay last (drawn behind everything)"
    assert pop_ids.index("pop-ps-panel") < pop_ids.index("pop-panel"), "pitch panel must sit in front of pop-panel"
    # detached window size must exactly equal the interface bounds (no extra blank margins)
    for bx in pop["boxes"]:
        b = bx["box"]
        if b.get("presentation") == 1 and "presentation_rect" in b:
            r = b["presentation_rect"]
            assert r[0] >= 0 and r[1] >= 0 and r[0] + r[2] <= POP_W + 0.001 and r[1] + r[3] <= POP_H + 0.001, \
                f"popup UI {b['id']} outside {POP_W}x{POP_H}: {r}"
    assert POP_WINDOW_MSG.startswith(
        f"window flags float grow zoom, window size {POP_X} {POP_Y} {POP_X + POP_W} {POP_Y + POP_H},"), \
        "detached window size must match the popup interface bounds"
    print("popup boxes:", len(pop["boxes"]), "lines:", len(pop["lines"]))
    print("sanity: all patchlines (root + pop-up subpatcher) reference valid boxes/outlets")


if __name__ == "__main__":
    main()
