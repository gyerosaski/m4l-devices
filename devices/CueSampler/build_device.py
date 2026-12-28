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
DEVICE_HEIGHT = 168.0

# Live 12 native palette (tokens from max-for-live-design-principles)
C_BG = [0.059, 0.059, 0.059, 1.0]          # #0f0f0f well / near-black surface
C_SURFACE = [0.204, 0.204, 0.204, 1.0]     # #343434 charcoal device surface
C_PANEL = [0.059, 0.059, 0.059, 1.0]       # #0f0f0f display/status well
C_LINE = [0.141, 0.141, 0.141, 1.0]        # #242424 outer frame / graph border
C_DIVIDER = [0.298, 0.298, 0.298, 1.0]     # #4c4c4c section divider
C_FIELD_BG = [0.114, 0.114, 0.114, 1.0]    # #1d1d1d numeric field / inactive button
C_FIELD_BORDER = [0.251, 0.251, 0.251, 1.0]  # #404040 field / neutral button border
C_ORANGE = [1.0, 0.678431, 0.337255, 1.0]  # #ffad56
C_CYAN = [0.011765, 0.764706, 0.835294, 1.0]  # #03c3d5
C_PINK = [1.0, 0.411765, 0.498039, 1.0]    # #ff697f destructive action outline
C_SILVER = [0.847059, 0.847059, 0.847059, 1.0]  # #d8d8d8
C_ROW = [0.760, 0.760, 0.760, 1.0]         # #c2c2c2
C_MUTED = [0.667, 0.667, 0.667, 1.0]       # #aaaaaa
C_DIM = [0.439, 0.439, 0.439, 1.0]         # #707070
C_MENU_BG = [0.149, 0.149, 0.149, 1.0]     # #262626
C_MENU_BORDER = [0.247, 0.247, 0.247, 1.0]  # #3f3f3f
C_TOGGLE_OFF = [0.165, 0.165, 0.165, 1.0]  # #2a2a2a
C_DIAL_RING = [0.298, 0.298, 0.298, 1.0]   # #4c4c4c
C_NEEDLE = [0.847059, 0.847059, 0.847059, 1.0]  # #d8d8d8
CLEAR = [0.0, 0.0, 0.0, 0.0]

FONT_SMALL = "Ableton Sans Small"
FONT_SMALL_BOLD = "Ableton Sans Small Bold"

# Live parameters: Short Name stays stable for LOM/OSC/tests; Long Name is a short
# automation name; annotation_name + annotation carry the Polish Info View title/body.
# Unit styles (Max PARAM_UNITSTYLE): 0 Int, 1 Float, 2 ms, 7 semitones, 5 percent.
PARAM_SPECS = {
    "mode": {
        "longname": "Mode", "shortname": "Mode", "enum": ["Trigger", "Gate"],
        "annotation_name": "Tryb odtwarzania",
        "annotation": "Wybiera sposób odtwarzania regionu. Trigger gra cały region do końca i ignoruje puszczenie pada; Gate gra tylko dopóki pad jest trzymany, a po puszczeniu uruchamia wybrzmienie Fade Out.",
    },
    "reverse": {
        "longname": "Reverse", "shortname": "Reverse", "enum": ["Off", "On"],
        "annotation_name": "Odtwarzanie wstecz",
        "annotation": "Włącza odtwarzanie regionu od końca do początku. Po wyłączeniu region gra normalnie, od początku do końca.",
    },
    "pitch": {
        "longname": "Pitch", "shortname": "Pitch", "enum": None, "unitstyle": 7.0,
        "annotation_name": "Przesunięcie wysokości",
        "annotation": "Przesuwa wysokość wybranego wariantu regionu w półtonach (od –48 do +48). W trybie Varispeed zmienia też tempo odtwarzania, a w trybie Pitchshift~ zachowuje czas trwania regionu.",
    },
    "fadein": {
        "longname": "Fade In", "shortname": "Fade In", "enum": None, "unitstyle": 2.0,
        "annotation_name": "Czas narastania",
        "annotation": "Ustawia czas liniowego narastania głośności na początku regionu w milisekundach (0–5000 ms). Jeśli fade jest dłuższy niż region, zostaje proporcjonalnie skrócony.",
    },
    "fadeout": {
        "longname": "Fade Out", "shortname": "Fade Out", "enum": None, "unitstyle": 2.0,
        "annotation_name": "Czas wybrzmienia",
        "annotation": "Ustawia czas liniowego wybrzmienia na końcu regionu w milisekundach (0–5000 ms). W trybie Gate określa też czas wybrzmienia po puszczeniu pada.",
    },
    "gain": {
        "longname": "Gain", "shortname": "Gain", "enum": None,
        "annotation_name": "Wzmocnienie wyjścia",
        "annotation": "Ustawia globalny poziom wyjścia urządzenia w zakresie 0–200% (domyślnie 100%). Zmiana działa również na aktualnie odtwarzany głos.",
    },
    "pitchmode": {
        "longname": "Pitch Alg", "shortname": "Pitch Alg",
        "enum": ["Varispeed", "Pitchshift~"],
        "annotation_name": "Algorytm pitch shiftu",
        "annotation": "Wybiera globalny algorytm zmiany wysokości dla wszystkich regionów. Varispeed zmienia prędkość odtwarzania, a Pitchshift~ zmienia wysokość bez zmiany czasu trwania.",
    },
    "pitchquality": {
        "longname": "Pitch Quality", "shortname": "Pitch Quality",
        "enum": ["Basic", "Good", "Better", "Best"],
        "annotation_name": "Jakość pitch shiftu",
        "annotation": "Wybiera jakość algorytmu Pitchshift~: Basic, Good, Better lub Best. Ustawienie działa natychmiast i nie wpływa na tryb Varispeed.",
    },
}

# Backwards-compatible tuple view used by validation helpers.
PARAM_HINTS = {k: (v["longname"], v["shortname"], v["enum"]) for k, v in PARAM_SPECS.items()}

# Stable Max scripting names (varname) kept from earlier builds.
# Short Names stay exact for parameter identity.
PARAM_VARNAMES = {
    "mode": "Cue_Mode",
    "reverse": "Cue_Reverse",
    "pitch": "Cue_Pitch",
    "fadein": "Cue_Fade_In",
    "fadeout": "Cue_Fade_Out",
    "gain": "Gain",
    "pitchmode": "Pitch_Algorithm",
    "pitchquality": "Pitch_Quality",
}


def param_hint(key, initial):
    """Return (valueof, annotation_name, annotation) for a Live parameter control."""
    s = PARAM_SPECS[key]
    longname, shortname, enum = s["longname"], s["shortname"], s["enum"]
    assert len(longname) <= 64, f"parameter_longname too long ({len(longname)}): {longname}"
    assert 2 <= len(s["annotation_name"]) <= 48
    assert 20 <= len(s["annotation"]) <= 300 and s["annotation"].endswith(".")
    lo = 0.0
    hi = 1.0
    ptype = 2 if enum is not None else 0
    if key == "pitch":
        lo, hi = -48.0, 48.0
    elif key == "fadein" or key == "fadeout":
        lo, hi = 0.0, 5000.0
    elif key == "gain":
        lo, hi = 0.0, 2.0
    elif key == "pitchquality":
        lo, hi = 0.0, 3.0
    valueof = param_valueof(longname, shortname, lo, hi, initial,
                            unitstyle=s.get("unitstyle", 0.0), ptype=ptype, enum=enum)
    return valueof, s["annotation_name"], s["annotation"]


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
    varname = kw.pop("varname", None)
    if valueof is not None:
        d["parameter_enable"] = 1
        d["saved_attribute_attributes"] = {"valueof": valueof}
        d["varname"] = varname or valueof["parameter_shortname"].replace(" ", "_")
    else:
        d["parameter_enable"] = 0
    d.update(kw)
    return box(bid, maxclass, prect, **d)


def jsui_bg(bid, prect, mode, patching_rect=None):
    """Full-device jsui background layer: FIRST box in boxes, background=1, ignoreclick=1.
    Foreground live.* controls stay clickable and keep their Info View long names."""
    return box(
        bid, "jsui", patching_rect or prect,
        numinlets=1, numoutlets=1, outlettype=[""],
        filename="cuesampler_ui.js", jsarguments=[mode],
        background=1, border=0, ignoreclick=1, parameter_enable=0,
        presentation=1, presentation_rect=[float(v) for v in prect],
    )


def live_comment(bid, prect, text, fontsize=9.6, fontname=None, textcolor=None, **kw):
    kw.setdefault("textcolor", list(textcolor or C_SILVER))
    kw.setdefault("textjustification", 0)
    d = dict(text=text, fontsize=fontsize, fontname=fontname or FONT_SMALL)
    d.update(kw)
    return live_ui(bid, "live.comment", prect, 0, [], None, **d)


BUTTON_VARIANTS = {
    # Native Live button variants (max-for-live-design-principles):
    # neutral field = #1d1d1d / #404040; destructive = #0f0f0f / #ff697f outline;
    # icons = #262626 / #3f3f3f; press/on fill = accent + #0f0f0f text.
    "neutral": dict(bg=C_FIELD_BG, border=C_FIELD_BORDER, fg=C_SILVER,
                    press_bg=C_ORANGE, press_fg=C_BG),
    "neutral_cyan": dict(bg=C_FIELD_BG, border=C_FIELD_BORDER, fg=C_CYAN,
                         press_bg=C_CYAN, press_fg=C_BG),
    "destructive": dict(bg=C_BG, border=C_PINK, fg=C_PINK,
                        press_bg=C_PINK, press_fg=C_BG),
    "icon": dict(bg=C_MENU_BG, border=C_MENU_BORDER, fg=C_SILVER,
                 press_bg=C_ORANGE, press_fg=C_BG),
    "icon_cyan": dict(bg=C_MENU_BG, border=C_MENU_BORDER, fg=C_CYAN,
                      press_bg=C_CYAN, press_fg=C_BG),
}


def textbutton_box(bid, prect, text, fontsize=9.0, variant="neutral",
                   fontname=FONT_SMALL, **kw):
    """Native live.text button (non-parameter UI: parameter_enable=0).

    Gives Live's native button rendering, pressed/focus states and Info View from
    annotation_name + annotation without adding extra automation parameters.
    Outlet 0 is a bang; outlet 1 carries the text symbol.
    """
    s = BUTTON_VARIANTS[variant]
    rounded = kw.pop("rounded", 0.0)  # square buttons (no rounding)
    d = dict(
        numinlets=1, numoutlets=2, outlettype=["", ""],
        parameter_enable=0, presentation=1, presentation_rect=[float(v) for v in prect],
        mode=0, appearance=0, text=text, texton=text,
        fontname=fontname, fontsize=fontsize, rounded=rounded,
        bgcolor=list(s["bg"]), activebgcolor=list(s["bg"]),
        bgoncolor=list(s["press_bg"]), activebgoncolor=list(s["press_bg"]),
        textcolor=list(s["fg"]), activetextcolor=list(s["fg"]),
        textoffcolor=list(s["fg"]), activetextoncolor=list(s["press_fg"]),
        bordercolor=list(s["border"]), focusbordercolor=list(s["press_bg"]),
        **kw
    )
    return box(bid, "live.text", prect, **d)


def text_field_box(bid, prect, fontsize=9.8, **kw):
    # editable non-parameter text field (name entry): Enter outputs the buffer (keymode 1)
    d = dict(
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="", keymode=1, outputmode=1, fontname=FONT_SMALL, fontsize=fontsize,
        wordwrap=0, autoscroll=1, nosymquotes=1,
        bgcolor=list(C_MENU_BG), textcolor=list(C_SILVER),
        rounded=3.0, presentation=1, presentation_rect=[float(v) for v in prect],
        parameter_enable=0,
    )
    d.update(kw)
    return box(bid, "textedit", prect, **d)


POP_W, POP_H = 1000, 660  # detached window interface size (pop-bg presentation bounds)
POP_X, POP_Y = 120, 120   # initial screen position of the detached window
POP_WINDOW_MSG = (
    f"window flags float grow zoom, window size {POP_X} {POP_Y} {POP_X + POP_W} {POP_Y + POP_H}, "
    "window exec, presentation 1, front"
)

POP_INSP = [
    ("title", "pop-insplabel"), ("name", "pop-name"), ("info", "pop-inspinfo"),
    ("slotinfo", "pop-ps-info"), ("variantinfo", "pop-ps-vinfo"),
]

# Hover hints: top-level annotation_name + annotation feed Live's Info View (never a
# Max `hint` popup). Every visible control in both views carries a Polish entry.
DOCKED_HINTS = {
    "obj-pos": ("Pasek statusu",
                "Pokazuje stan urządzenia, wybrany region i aktualnie trzymany klawisz wariantu."),
    "obj-name": ("Nazwa regionu",
                 "Pole nazwy wybranego regionu. Naciśnij Set lub Enter, aby zmienić nazwę i zapisać ją w pliku WAV."),
    "obj-btn-setname": ("Set",
                        "Zmienia nazwę wybranego regionu na tekst z pola obok. Nowa etykieta trafia do pliku WAV i stanu projektu."),
    "obj-btn-del": ("Delete",
                    "Usuwa wybrany region i wszystkie jego warianty wysokości z pliku WAV."),
    "obj-btn-pop": ("Pop out",
                    "Otwiera odłączone okno z dużym waveformem, listą regionów i panelem Pitch pads."),
    "obj-drop": ("Waveform",
                 "Upuść tutaj plik WAV z markerami cue. Kliknięcie regionu odtwarza go lub zaznacza, dwuklik dodaje lub dzieli region, przeciągnięcie krawędzi zmienia granice, a Ctrl+kółko zoomuje."),
    "obj-wave": ("Waveform",
                 "Upuść tutaj plik WAV z markerami cue. Kliknięcie regionu odtwarza go lub zaznacza, dwuklik dodaje lub dzieli region, przeciągnięcie krawędzi zmienia granice, a Ctrl+kółko zoomuje."),
}

POPUP_HINTS = {
    "pop-pos": ("Pasek statusu",
                "Pokazuje stan odtwarzania, wybrany region i aktualnie trzymany klawisz wariantu."),
    "pop-del": ("Usuń region",
                "Usuwa wybrany region i wszystkie jego warianty wysokości."),
    "pop-name": ("Nazwa regionu",
                 "Pole nazwy wybranego regionu. Naciśnij Set name lub Enter, aby zmienić nazwę."),
    "pop-setname": ("Set name",
                    "Zmienia nazwę wybranego regionu na tekst z pola obok."),
    "pop-insplabel": ("Wybrany region",
                      "Pokazuje nazwę aktualnie wybranego regionu lub informację, że żaden region nie jest wybrany."),
    "pop-inspinfo": ("Informacje o regionie",
                     "Pokazuje tempo odtwarzania, czas trwania i stan odtwarzania wstecz wybranego wariantu."),
    "pop-drop": ("Waveform",
                 "Upuść tutaj plik WAV z markerami cue. Kliknięcie regionu odtwarza go lub zaznacza, dwuklik dodaje lub dzieli region, przeciągnięcie krawędzi zmienia granice, Alt+dwuklik usuwa region, a Ctrl+kółko zoomuje."),
    "pop-wave": ("Waveform",
                 "Upuść tutaj plik WAV z markerami cue. Kliknięcie regionu odtwarza go lub zaznacza, dwuklik dodaje lub dzieli region, przeciągnięcie krawędzi zmienia granice, Alt+dwuklik usuwa region, a Ctrl+kółko zoomuje."),
    "pop-ps-prev": ("Poprzedni wariant",
                    "Wybiera poprzedni wariant wysokości wybranego regionu."),
    "pop-ps-next": ("Następny wariant",
                    "Wybiera następny wariant wysokości wybranego regionu."),
    "pop-ps-info": ("Wybrany wariant",
                    "Pokazuje indeks wariantu, nutę pada, przesunięcie w półtonach i klawisz wariantu."),
    "pop-ps-add": ("+ Pitch",
                   "Dodaje nowy wariant wysokości do wybranego regionu (maksymalnie 12 wariantów)."),
    "pop-ps-del": ("Remove",
                   "Usuwa wybrany wariant wysokości; ostatni pozostały wariant nie może zostać usunięty."),
    "pop-ps-m12": ("-12",
                   "Obniża wybrany wariant wysokości o 12 półtonów."),
    "pop-ps-m1": ("-1",
                  "Obniża wybrany wariant wysokości o 1 półton."),
    "pop-ps-p1": ("+1",
                  "Podnosi wybrany wariant wysokości o 1 półton."),
    "pop-ps-p12": ("+12",
                   "Podnosi wybrany wariant wysokości o 12 półtonów."),
    "pop-ps-vinfo": ("Klawisze wariantów",
                     "Pokazuje klawisze MIDI wariantów oraz nuty padów regionów dostępne dla tego pliku."),
}


def apply_hints(boxes, hints):
    # Info View hints for non-parameter controls only: Live shows annotation_name + annotation.
    # Never set Max's `hint` attribute (it creates a yellow Max popup, not an Info View hint).
    by_id = {bx["box"]["id"]: bx["box"] for bx in boxes}
    for bid, (name, text) in hints.items():
        if bid not in by_id:
            raise AssertionError(f"hint references unknown box {bid}")
        by_id[bid]["annotation_name"] = name
        by_id[bid]["annotation"] = text


def build_pop_patcher():
    """Subpatcher `p cuepop`: bigger UI shown in a detached floating window via pcontrol.

    All communication with the root patcher / node.script goes through s/r objects
    named #0... (shared per device instance), so both views stay in sync (state lives
    in node.script). Controls here are non-parameter UI (no duplicate Live parameters);
    this view is limited to waveform / region / pitch-pad operations.
    """
    boxes = []
    lines = []

    # ---- full-window jsui background: FIRST box, background=1, ignoreclick=1 ----
    # Draws the native Live 12 palette (#343434 surface, #0f0f0f wells, #242424 borders),
    # status bar, header, panels, Pitch pads captions and compact legend behind every
    # control/waveform. No patcher `panel` boxes are needed.
    boxes.append(jsui_bg("pop-bg", [0, 0, POP_W, POP_H], "popup", patching_rect=[40, 40, POP_W, POP_H]))

    # ---- header / status bar (very top; 8 px outer margins, 16/20 px controls) ----
    boxes.append(textbutton_box("pop-del", [880, 32, 112, 20], "Delete cue",
                                fontsize=9.0, variant="destructive"))
    boxes.append(box(
        "pop-pos", "textedit", [28, 10, 950, 16],
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="ready", readonly=1, fontname=FONT_SMALL, fontsize=9.4,
        wordwrap=0, autoscroll=1, nosymquotes=1, bgcolor=list(C_PANEL),
        textcolor=list(C_ROW), rounded=0.0,
        presentation=1, presentation_rect=[28, 10, 950, 16],
    ))
    # Drop WAV directly on the waveform: the dropfile overlay matches the jsui rect.
    # ignoreclick=1 keeps file drops working while mouse clicks/drags pass through to
    # the jsui below (region click/play, double-click edits, edge drags, zoom).
    boxes.append(box(
        "pop-drop", "dropfile", [8, 58, 984, 340],
        numinlets=1, numoutlets=2, outlettype=["", ""], types=[],
        rounded=4.0, bordercolor=list(C_LINE), ignoreclick=1,
        presentation=1, presentation_rect=[8, 58, 984, 340],
    ))
    boxes.append(box(
        "pop-wave", "jsui", [8, 58, 984, 340],
        numinlets=1, numoutlets=1, outlettype=[""],
        filename="cueview.js", border=0, ignoreclick=0, parameter_enable=0,
        presentation=1, presentation_rect=[8, 58, 984, 340],
    ))

    # ---- region header: selected cue, rename field, info (waveform operations only) ----
    boxes.append(live_comment("pop-insplabel", [8, 408, 118, 20], "No cue selected",
                              fontsize=10.8, fontname=FONT_SMALL_BOLD, textcolor=C_SILVER))
    boxes.append(text_field_box("pop-name", [132, 408, 300, 20], fontsize=9.4,
                                bgcolor=list(C_FIELD_BG), rounded=2.0))
    boxes.append(textbutton_box("pop-setname", [438, 408, 84, 20], "Set name",
                                fontsize=9.0, variant="neutral"))
    boxes.append(live_comment("pop-inspinfo", [532, 408, 460, 20], "", fontsize=9.6,
                              textjustification=2, textcolor=C_MUTED))

    # ---- cue list is drawn by pop-bg from to_ui clear / append <line> messages ----

    # ---- pitch pads panel (right of the cue list; panel + captions drawn by pop-bg) ----
    boxes.append(textbutton_box("pop-ps-prev", [644, 470, 34, 22], "<", fontsize=12.0,
                                variant="icon_cyan"))
    boxes.append(box(
        "pop-ps-info", "textedit", [684, 470, 256, 22],
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="Variant -", readonly=1, fontname=FONT_SMALL, fontsize=9.4,
        wordwrap=0, autoscroll=1, nosymquotes=1, bgcolor=list(C_FIELD_BG),
        textcolor=list(C_CYAN), rounded=2.0,
        presentation=1, presentation_rect=[684, 470, 256, 22],
        parameter_enable=0,
    ))
    boxes.append(textbutton_box("pop-ps-next", [946, 470, 38, 22], ">", fontsize=12.0,
                                variant="icon_cyan"))
    boxes.append(textbutton_box("pop-ps-add", [644, 500, 106, 20], "+ Pitch", fontsize=9.0,
                                variant="neutral_cyan"))
    boxes.append(textbutton_box("pop-ps-del", [758, 500, 106, 20], "Remove", fontsize=9.0,
                                variant="destructive"))
    boxes.append(textbutton_box("pop-ps-m12", [644, 528, 78, 20], "-12", fontsize=9.0,
                                variant="neutral_cyan"))
    boxes.append(textbutton_box("pop-ps-m1", [730, 528, 78, 20], "-1", fontsize=9.0,
                                variant="neutral_cyan"))
    boxes.append(textbutton_box("pop-ps-p1", [816, 528, 78, 20], "+1", fontsize=9.0,
                                variant="neutral_cyan"))
    boxes.append(textbutton_box("pop-ps-p12", [902, 528, 78, 20], "+12", fontsize=9.0,
                                variant="neutral_cyan"))
    boxes.append(box(
        "pop-ps-vinfo", "textedit", [644, 562, 344, 22],
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="Variant keys: -",
        readonly=1, fontname=FONT_SMALL, fontsize=9.0,
        wordwrap=0, autoscroll=1, nosymquotes=1, bgcolor=list(C_FIELD_BG),
        textcolor=list(C_MUTED), rounded=2.0,
        presentation=1, presentation_rect=[644, 562, 344, 22],
        parameter_enable=0,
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
    boxes.append(newobj(
        "pop-insproute", "route title name info slotinfo variantinfo nameclear",
        [430, 860, 660, 22], 1, 7, [""] * 7,
    ))
    for k, (name, target) in enumerate(POP_INSP):
        boxes.append(newobj("pop-set-" + name, "prepend set", [430 + k * 62, 900, 64, 22]))
    boxes.append(message("pop-msg-nameclear", "clear", [430, 1110, 70, 22]))
    boxes.append(newobj("pop-route-text", "route text", [100, 1140, 90, 22], 1, 2, ["", ""]))
    boxes.append(newobj("pop-prep-rename", "prepend rename", [210, 1140, 130, 22]))
    boxes.append(newobj("pop-snd-waveev", "send #0waveevents", [160, 1020, 150, 22], 1, 1, [""]))
    boxes.append(message("pop-msg-del", "delselected", [320, 1060, 110, 22]))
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
        # node broadcasts -> popup UI (cue list is drawn by the pop-bg jsui directly)
        line("pop-rcv-ui", 0, "pop-bg", 0),
        line("pop-rcv-status", 0, "pop-pos", 0),
        line("pop-rcv-wave", 0, "pop-wave", 0),
        line("pop-rcv-insp", 0, "pop-insproute", 0),
    ]
    for k, (name, target) in enumerate(POP_INSP):
        lines.append(line("pop-insproute", k, "pop-set-" + name, 0))
        lines.append(line("pop-set-" + name, 0, target, 0))
    lines += [
        line("pop-insproute", len(POP_INSP), "pop-msg-nameclear", 0),
        line("pop-msg-nameclear", 0, "pop-name", 0),
        # editable name field: SET button bangs the field; Enter also outputs (keymode 1).
        # route text strips the textedit "text" prefix; both outlets cover prefix/no-prefix.
        line("pop-setname", 0, "pop-name", 0),
        line("pop-name", 0, "pop-route-text", 0),
        line("pop-route-text", 0, "pop-prep-rename", 0),
        line("pop-route-text", 1, "pop-prep-rename", 0),
        line("pop-prep-rename", 0, "pop-snd-waveev", 0),
        line("pop-wave", 0, "pop-snd-waveev", 0),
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

    # pop-bg is the FIRST box (background=1, ignoreclick=1) and draws all panels/captions
    # behind the controls: no patcher `panel` boxes and no Max popup `hint` attributes.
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
    # Live's device strip is FIXED at 169 px height: everything below y = 168 is
    # clipped. The full-size waveform/inspector/cue list is in POP-OUT.
    #
    # Full-device jsui background layer FIRST (background=1, ignoreclick=1, border=0):
    # draws the #0f0f0f canvas, status strip, title, captions and Reverse/Gain values
    # behind native live.* controls. Foreground live.* controls remain real, clickable,
    # automatable Live parameters.
    boxes.append(jsui_bg("obj-bg", [0, 0, DEVICE_WIDTH, DEVICE_HEIGHT], "docked",
                         patching_rect=[40, 120, DEVICE_WIDTH, DEVICE_HEIGHT]))

    # status bar at the very top (obj-bg draws well + orange dot; textedit sits inside)
    boxes.append(box(
        "obj-pos", "textedit", [24, 5, 442, 16],
        numinlets=1, numoutlets=4, outlettype=["", "int", "", ""],
        text="ready",
        readonly=1, fontname=FONT_SMALL, fontsize=9.4, wordwrap=0, autoscroll=1, nosymquotes=1,
        bgcolor=list(C_PANEL), textcolor=list(C_ROW), rounded=0.0,
        presentation=1, presentation_rect=[24, 5, 442, 16],
    ))
    # title row: "CueSampler" is drawn by obj-bg; editable name field + buttons here
    boxes.append(text_field_box("obj-name", [92, 23, 252, 20], fontsize=9.6,
                                bgcolor=list(C_FIELD_BG)))
    boxes.append(textbutton_box("obj-btn-setname", [348, 23, 38, 20], "Set",
                                fontsize=9.0, variant="neutral"))
    boxes.append(textbutton_box("obj-btn-del", [390, 23, 46, 20], "Delete",
                                fontsize=9.0, variant="destructive"))
    # POP-OUT icon (two joined squares). Arial lacks U+29C9; Segoe UI Symbol ships it on Windows.
    boxes.append(textbutton_box("obj-btn-pop", [440, 23, 32, 20], "⧉", fontsize=10.0,
                                variant="icon", fontname="Segoe UI Symbol"))

    # Drop WAV directly on the waveform: dropfile overlay matching the jsui rect.
    # ignoreclick=1 keeps file drops working while mouse clicks/drags pass through to
    # the jsui below (region click/play, double-click edits, edge drags, zoom).
    boxes.append(box(
        "obj-drop", "dropfile", [8, 45, 464, 55],
        numinlets=1, numoutlets=2, outlettype=["", ""], types=[],
        rounded=4.0, bordercolor=list(C_LINE), ignoreclick=1,
        presentation=1, presentation_rect=[8, 45, 464, 55],
    ))
    # custom jsui waveform view: waveform + ALL cue regions + active highlight + playhead
    # (no grid/ruler/ticks - see cueview.js)
    boxes.append(box(
        "obj-wave", "jsui", [8, 45, 464, 55],
        numinlets=1, numoutlets=1, outlettype=[""],
        filename="cueview.js", border=0, ignoreclick=0, parameter_enable=0,
        presentation=1, presentation_rect=[8, 45, 464, 55],
    ))

    # ---- cue inspector row inside the 169 px strip: real native live.* controls ----
    # Captions are drawn by obj-bg (Ableton Sans Small 9.6 #aaaaaa) above each control.
    # Outer padding 8 px, control pitch 8-10 px. Order unchanged:
    # Mode, Reverse, Fade In, Fade Out, Pitch, Pitch Alg, Quality, Gain.
    # Accents: playback controls orange (#ffad56), pitch group cyan (#03c3d5), output silver.

    # Simpler-style vertical switches: two options stacked and glued (2 rows, spacing 0).
    # Live parameters stay single automatable enum params; live.tab outlet 0 = index 0/1.
    vo, an, at = param_hint("mode", 0)
    boxes.append(live_ui(
        "obj-mode", "live.tab", [8, 118, 52, 40], 3, ["", "", "float"],
        vo, annotation_name=an, annotation=at, varname=PARAM_VARNAMES["mode"],
        fontname=FONT_SMALL, fontsize=8.5, appearance=0, rounded=2.0,
        num_lines_patching=2, num_lines_presentation=2, multiline=1,
        spacing_x=0.0, spacing_y=0.0,
        bgcolor=list(C_TOGGLE_OFF), bgoncolor=list(C_ORANGE),
        activebgcolor=list(C_TOGGLE_OFF), activebgoncolor=list(C_ORANGE),
        textcolor=list(C_MUTED), textoncolor=list(C_BG),
        bordercolor=list(C_MENU_BORDER), focusbordercolor=list(C_ORANGE),
    ))
    # Native 22x22 toggle; caption above and On/Off value below are drawn by obj-bg.
    vo, an, at = param_hint("reverse", 0)
    boxes.append(live_ui(
        "obj-reverse", "live.toggle", [70, 127, 22, 22], 1, [""],
        vo, annotation_name=an, annotation=at, varname=PARAM_VARNAMES["reverse"],
        appearance=0, rounded=2.0,
        bgcolor=list(C_TOGGLE_OFF), activebgcolor=list(C_TOGGLE_OFF),
        bgoncolor=list(C_ORANGE), activebgoncolor=list(C_ORANGE),
        bordercolor=list(C_MENU_BORDER), focusbordercolor=list(C_ORANGE),
    ))
    # live.numbox: dark field, accent value; values in ms / semitones.
    for bid, key, rect, accent, initial in [
        ("obj-fadein", "fadein", [102, 126, 52, 24], C_ORANGE, 0),
        ("obj-fadeout", "fadeout", [164, 126, 52, 24], C_ORANGE, 0),
        ("obj-pitch", "pitch", [226, 126, 48, 24], C_CYAN, 0),
    ]:
        vo, an, at = param_hint(key, initial)
        boxes.append(live_ui(
            bid, "live.numbox", rect, 2, ["", "float"],
            vo, annotation_name=an, annotation=at, varname=PARAM_VARNAMES[key],
            appearance=0, fontname=FONT_SMALL, fontsize=9.2,
            activebgcolor=list(C_FIELD_BG), textcolor=list(accent),
            tricolor=list(C_MUTED), tricolor2=list(accent),
            activetricolor=list(C_MUTED), activetricolor2=list(accent),
        ))
    vo, an, at = param_hint("pitchmode", 0)
    boxes.append(live_ui(
        "obj-pitchmode", "live.tab", [284, 118, 66, 40], 3, ["", "", "float"],
        vo, annotation_name=an, annotation=at, varname=PARAM_VARNAMES["pitchmode"],
        fontname=FONT_SMALL, fontsize=8.0, appearance=0, rounded=2.0,
        num_lines_patching=2, num_lines_presentation=2, multiline=1,
        spacing_x=0.0, spacing_y=0.0,
        bgcolor=list(C_TOGGLE_OFF), bgoncolor=list(C_CYAN),
        activebgcolor=list(C_TOGGLE_OFF), activebgoncolor=list(C_CYAN),
        textcolor=list(C_MUTED), textoncolor=list(C_BG),
        bordercolor=list(C_MENU_BORDER), focusbordercolor=list(C_CYAN),
    ))
    vo, an, at = param_hint("pitchquality", 0)
    boxes.append(live_ui(
        "obj-pitchquality", "live.menu", [360, 126, 60, 24], 3, ["", "", "float"],
        vo, annotation_name=an, annotation=at, varname=PARAM_VARNAMES["pitchquality"],
        appearance=0, fontname=FONT_SMALL, fontsize=9.2,
        bgcolor=list(C_MENU_BG), activebgcolor=list(C_MENU_BG),
        bordercolor=list(C_MENU_BORDER), focusbordercolor=list(C_CYAN),
        textcolor=list(C_SILVER), tricolor=list(C_CYAN),
        hltcolor=list(C_CYAN), hlttextcolor=list(C_BG),
    ))
    # GAIN is the last control on the right: Free-style live.dial (44x44 hit rect, no
    # built-in label/number). Caption "Gain" and percent value are drawn by obj-bg.
    vo, an, at = param_hint("gain", 1.0)
    boxes.append(live_ui(
        "obj-gain", "live.dial", [428, 116, 44, 44], 2, ["", "float"],
        vo, annotation_name=an, annotation=at, varname=PARAM_VARNAMES["gain"],
        appearance=0, showname=0, shownumber=0,
        # Live 12.4 / Max 9.1: dialcolor = luk wartosci (akcent), fgdialcolor = tor
        # pierscienia; jawne needlemode 1 (Unipolar, zakres 0..2) zamiast Automatic.
        activedialcolor=list(C_SILVER), activefgdialcolor=list(C_DIAL_RING),
        activeneedlecolor=list(C_NEEDLE),
        dialcolor=list(C_SILVER), fgdialcolor=list(C_DIAL_RING),
        needlecolor=list(C_NEEDLE), needlemode=1,
        textcolor=list(C_SILVER), bordercolor=list(C_DIAL_RING),
        triangle=1, tricolor=list(CLEAR),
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
        "obj-insproute", "route mode reverse pitch fadein fadeout name pitchmode pitchquality slotinfo variantinfo nameclear",
        [700, 300, 650, 22], 1, 12, [""] * 12,
    ))
    insp_targets = [
        ("mode", "obj-mode"), ("reverse", "obj-reverse"), ("pitch", "obj-pitch"),
        ("fadein", "obj-fadein"), ("fadeout", "obj-fadeout"), ("name", "obj-name"),
        ("pitchmode", "obj-pitchmode"), ("pitchquality", "obj-pitchquality"),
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
    # Reverse state also drives the On/Off caption drawn by the background jsui.
    boxes.append(newobj("obj-ui-reverse", "prepend ui_reverse", [700, 480, 120, 22]))
    boxes.append(newobj("obj-ui-gain", "prepend ui_gain", [840, 480, 110, 22]))
    boxes.append(newobj("obj-gainout", "prepend outputvalue", [980, 480, 130, 22]))
    lines += [
        line("obj-insproute", 1, "obj-ui-reverse", 0),
        line("obj-reverse", 0, "obj-ui-reverse", 0),
        line("obj-ui-reverse", 0, "obj-bg", 0),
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
        ("obj-fadein", "fadein"), ("obj-fadeout", "fadeout"),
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
        # Gain value also drives the percent readout drawn by obj-bg.
        line("obj-gain", 0, "obj-ui-gain", 0),
        line("obj-ui-gain", 0, "obj-bg", 0),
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

    # --- host transport (plugsync~) ---
    boxes.append(newobj(
        "obj-sync", "plugsync~", [180, 560, 90, 22], 1, 9,
        ["int", "int", "int", "float", "list", "float", "float", "int", "int"],
    ))
    boxes.append(newobj("obj-change", "change", [290, 560, 70, 22], 1, 1, ["int"]))
    boxes.append(newobj("obj-transport", "prepend transport", [380, 560, 130, 22], 1, 1, [""]))
    lines += [
        line("obj-sync", 0, "obj-change", 0),      # left outlet: 1 = transport running, 0 = stopped/paused
        line("obj-change", 0, "obj-transport", 0),
        line("obj-transport", 0, "obj-node", 0),   # transport 0 -> stop cue playback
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
        # Emit the restored Gain value after load so obj-bg shows the real percent.
        line("obj-ltdev", 0, "obj-gainout", 0),
        line("obj-gainout", 0, "obj-gain", 0),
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
    ]

    # --- dev/test build only: enables harness test hook and fixture / selection params ---
    # Never present in the release build. The test parameters are Live parameters (visible
    # to OSC/LOM) but not in presentation. Invoking --dev also requires cuesampler.js to be
    # in the same folder as the dev .amxd (it is: builds are written next to it).
    if dev:
        boxes.append(live_ui(
            "obj-dev-fixture", "live.dial", [900, 1140, 50, 40], 2, ["", "float"],
            param_valueof("Test Fixture", "TestFixture", 0, 10, 0, unitstyle=1),
            presentation=0, prect_hidden=True, varname="Test_Fixture", needlemode=1,
        ))
        boxes.append(newobj("obj-dev-fixture-pre", "prepend testfixture", [970, 1140, 130, 22]))
        lines += [
            line("obj-dev-fixture", 0, "obj-dev-fixture-pre", 0),
            line("obj-dev-fixture-pre", 0, "obj-node", 0),
        ]

        boxes.append(live_ui(
            "obj-dev-select", "live.dial", [900, 1190, 50, 40], 2, ["", "float"],
            param_valueof("Test Select", "TestSelect", 0, 32, 0, unitstyle=1),
            presentation=0, prect_hidden=True, varname="Test_Select", needlemode=1,
        ))
        boxes.append(newobj("obj-dev-select-pre", "prepend testselect", [970, 1190, 130, 22]))
        lines += [
            line("obj-dev-select", 0, "obj-dev-select-pre", 0),
            line("obj-dev-select-pre", 0, "obj-node", 0),
        ]

        boxes.append(live_ui(
            "obj-dev-edit", "live.dial", [900, 1240, 50, 40], 2, ["", "float"],
            param_valueof("Test Edit", "TestEdit", 0, 10, 0, unitstyle=1),
            presentation=0, prect_hidden=True, varname="Test_Edit", needlemode=1,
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
            "description": "Play semantic cue points stored in WAV cue chunks via MIDI notes; per-cue Gate/Fade/Reverse/Pitch inspector; global varispeed/pitchshift~ pitch algorithm.",
            "digest": "",
            "tags": "",
            "style": "",
            "subpatcher_template": "",
            "title": "CueSampler",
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
        ("obj-insproute", 10, "obj-msg-nameclear", 0),
        ("obj-route", 9, "obj-dsproute", 0),
        ("obj-dsproute", 3, "obj-qualpre", 0),
        ("obj-qualpre", 0, "obj-pitchL", 0), ("obj-qualpre", 0, "obj-pitchR", 0),
        ("obj-groove", 0, "obj-pitchL", 0), ("obj-groove", 1, "obj-pitchR", 0),
        ("obj-addL", 0, "obj-mulL", 0), ("obj-addR", 0, "obj-mulR", 0),
        ("obj-mode", 0, "obj-setcue-mode", 0),
        ("obj-insproute", 0, "obj-set-mode", 0), ("obj-set-mode", 0, "obj-mode", 0),
        ("obj-pitchmode", 0, "obj-prep-pitchmode", 0),
        ("obj-insproute", 6, "obj-set-pitchmode", 0), ("obj-set-pitchmode", 0, "obj-pitchmode", 0),
        ("obj-insproute", 1, "obj-ui-reverse", 0), ("obj-reverse", 0, "obj-ui-reverse", 0),
        ("obj-ui-reverse", 0, "obj-bg", 0),
        ("obj-gain", 0, "obj-ui-gain", 0), ("obj-ui-gain", 0, "obj-bg", 0),
        ("obj-ltdev", 0, "obj-gainout", 0), ("obj-gainout", 0, "obj-gain", 0),
    ]:
        assert required in root_lines, f"missing required line {required}"
    # old direct groove~->mul lines would sum with the dry/wet mix and double the signal
    for forbidden in [("obj-groove", 0, "obj-mulL", 0), ("obj-groove", 1, "obj-mulR", 0)]:
        assert forbidden not in root_lines, f"obsolete direct audio line {forbidden}"
    # ---- Live 12 native-style UI invariants (max-for-live-design-principles) ----
    by_id = {bx["box"]["id"]: bx["box"] for bx in p["boxes"]}
    root_ids = [bx["box"]["id"] for bx in p["boxes"]]
    assert root_ids[0] == "obj-bg", "full-device jsui background layer must be the FIRST box"
    # legacy top-level patcher `parameters` overrides parameter names
    assert "parameters" not in p, "remove top-level patcher `parameters` so Info View shows annotations"
    bg = by_id["obj-bg"]
    assert bg["maxclass"] == "jsui" and bg["filename"] == "cuesampler_ui.js"
    assert bg.get("background") == 1, "obj-bg must set background=1"
    assert bg.get("ignoreclick") == 1, "obj-bg must set ignoreclick=1 so controls stay clickable"
    assert bg.get("border") == 0 and bg.get("jsarguments") == ["docked"]
    assert bg["presentation_rect"] == [0.0, 0.0, DEVICE_WIDTH, DEVICE_HEIGHT]
    assert p["devicewidth"] == DEVICE_WIDTH == 480.0, "docked device width must stay 480 px"
    # no Max `hint` popups anywhere (Info View uses annotation_name + annotation)
    for bx in p["boxes"]:
        assert "hint" not in bx["box"], f"Max hint popup must not be set on {bx['box']['id']}"
    assert not any(k.startswith("lbl-") for k in by_id), "captions are drawn by obj-bg, not live.comment"
    assert "obj-title" not in by_id, "title is drawn by obj-bg"
    assert by_id["obj-mode"]["maxclass"] == "live.tab", "docked Mode must be a live.tab switch"
    assert by_id["obj-pitchmode"]["maxclass"] == "live.tab", \
        "docked Pitch alg must be a live.tab switch"
    ctrl_ids = ("obj-mode", "obj-reverse", "obj-fadein", "obj-fadeout",
                "obj-pitch", "obj-pitchmode", "obj-pitchquality", "obj-gain")
    ctrl_keys = ("mode", "reverse", "fadein", "fadeout", "pitch", "pitchmode", "pitchquality", "gain")
    expected_rects = {
        "obj-mode": [8, 118, 52, 40], "obj-reverse": [70, 127, 22, 22],
        "obj-fadein": [102, 126, 52, 24], "obj-fadeout": [164, 126, 52, 24],
        "obj-pitch": [226, 126, 48, 24], "obj-pitchmode": [284, 118, 66, 40],
        "obj-pitchquality": [360, 126, 60, 24], "obj-gain": [428, 116, 44, 44],
    }
    for cid in ctrl_ids:
        assert by_id[cid]["presentation_rect"] == [float(v) for v in expected_rects[cid]], \
            f"{cid} moved: {by_id[cid]['presentation_rect']}"
    # every parameter control carries its Polish Info View annotation_name + annotation,
    # has no Max hint, keeps its stable scripting name (varname) and short parameter names
    for cid, key in zip(ctrl_ids, ctrl_keys):
        b = by_id[cid]
        vo = b["saved_attribute_attributes"]["valueof"]
        spec = PARAM_SPECS[key]
        assert b.get("parameter_enable") == 1, f"{cid} must stay an automatable Live parameter"
        assert vo["parameter_longname"] == spec["longname"] and len(spec["longname"]) <= 64
        assert vo["parameter_shortname"] == spec["shortname"]
        assert b.get("annotation_name") == spec["annotation_name"], f"{cid} annotation_name"
        assert b.get("annotation") == spec["annotation"], f"{cid} annotation"
        assert 2 <= len(b["annotation_name"]) <= 48
        assert 20 <= len(b["annotation"]) <= 300 and b["annotation"].endswith(".")
        assert b.get("varname") == PARAM_VARNAMES[key], f"{cid} varname changed"
        assert b.get("hint") is None
    # Free-style dial 44x44, no built-in label/number, accent ring/needle colors
    gain = by_id["obj-gain"]
    assert gain["maxclass"] == "live.dial" and gain["presentation_rect"] == [428.0, 116.0, 44.0, 44.0]
    assert gain.get("appearance") == 0 and gain.get("showname") == 0 and gain.get("shownumber") == 0
    assert gain.get("activedialcolor") == C_SILVER and gain.get("dialcolor") == C_SILVER
    assert gain.get("activefgdialcolor") == C_DIAL_RING and gain.get("fgdialcolor") == C_DIAL_RING
    assert gain.get("activeneedlecolor") == C_NEEDLE and gain.get("needlecolor") == C_NEEDLE
    assert gain.get("needlemode") == 1, "Gain dial must set needlemode=1 (Unipolar)"
    assert gain["presentation_rect"][0] == max(by_id[c]["presentation_rect"][0] for c in ctrl_ids), \
        "Gain must be the rightmost control"
    assert gain["presentation_rect"][0] + gain["presentation_rect"][2] == DEVICE_WIDTH - 8.0, \
        "control row must keep the native 8 px right margin"
    # native toggle (22x22, dark off + orange on colors)
    rev = by_id["obj-reverse"]
    assert rev["maxclass"] == "live.toggle" and rev["presentation_rect"] == [70.0, 127.0, 22.0, 22.0]
    assert rev.get("appearance") == 0 and rev.get("rounded") == 2.0
    assert rev.get("bgcolor") == C_TOGGLE_OFF and rev.get("activebgcolor") == C_TOGGLE_OFF
    assert rev.get("bgoncolor") == C_ORANGE and rev.get("activebgoncolor") == C_ORANGE
    assert rev.get("bordercolor") == C_MENU_BORDER and rev.get("focusbordercolor") == C_ORANGE
    # styled menu (dark #262626 bg, cyan accent arrow/highlight)
    qual = by_id["obj-pitchquality"]
    assert qual["maxclass"] == "live.menu" and qual["presentation_rect"] == [360.0, 126.0, 60.0, 24.0]
    assert qual.get("appearance") == 0 and qual.get("fontname") == FONT_SMALL
    assert qual.get("bgcolor") == C_MENU_BG and qual.get("activebgcolor") == C_MENU_BG
    assert qual.get("bordercolor") == C_MENU_BORDER and qual.get("focusbordercolor") == C_CYAN
    assert qual.get("textcolor") == C_SILVER and qual.get("tricolor") == C_CYAN
    assert qual.get("hltcolor") == C_CYAN and qual.get("hlttextcolor") == C_BG
    # vertical 2-row glued switches (Mode orange, Pitch alg cyan); sentence-case enum labels
    for cid, accent, enum in [
        ("obj-mode", C_ORANGE, ["Trigger", "Gate"]),
        ("obj-pitchmode", C_CYAN, ["Varispeed", "Pitchshift~"]),
    ]:
        tab = by_id[cid]
        assert tab["maxclass"] == "live.tab"
        assert tab.get("appearance") == 0 and tab.get("multiline") == 1
        assert tab.get("num_lines_presentation") == 2 and tab.get("num_lines_patching") == 2
        assert tab.get("spacing_x") == 0.0 and tab.get("spacing_y") == 0.0
        assert tab.get("bgcolor") == C_TOGGLE_OFF and tab.get("activebgcolor") == C_TOGGLE_OFF
        assert tab.get("bgoncolor") == accent and tab.get("activebgoncolor") == accent
        assert tab.get("textcolor") == C_MUTED and tab.get("textoncolor") == C_BG
        assert tab.get("bordercolor") == C_MENU_BORDER and tab.get("focusbordercolor") == accent
        assert tab["saved_attribute_attributes"]["valueof"]["parameter_enum"] == enum
    # styled numboxes (playback orange, pitch cyan) with native units
    for cid, accent, unitstyle in [
        ("obj-fadein", C_ORANGE, 2.0), ("obj-fadeout", C_ORANGE, 2.0), ("obj-pitch", C_CYAN, 7.0),
    ]:
        nb = by_id[cid]
        assert nb["maxclass"] == "live.numbox" and nb.get("appearance") == 0
        assert nb.get("fontname") == FONT_SMALL and nb.get("activebgcolor") == C_FIELD_BG
        assert nb.get("textcolor") == accent and nb.get("activetricolor2") == accent
        assert nb["presentation_rect"][3] == 24.0
        assert nb["saved_attribute_attributes"]["valueof"]["parameter_unitstyle"] == unitstyle
    for gone in ("obj-warp", "obj-warpbeats", "lbl-warp", "lbl-beats"):
        assert gone not in by_id, f"{gone} (Warp) must be removed from the device UI"
    assert not any("warp" in k for k in by_id), "no Warp boxes may remain in the device"
    assert by_id["obj-drop"]["ignoreclick"] == 1, "docked waveform dropfile must ignore clicks"
    assert by_id["obj-drop"]["presentation_rect"] == by_id["obj-wave"]["presentation_rect"], \
        "docked dropfile must cover exactly the waveform"
    assert by_id["obj-wave"].get("ignoreclick") == 0, "waveform jsui must receive clicks"
    assert ("obj-drop", 0, "obj-parse", 0) in root_lines, "docked waveform drop not wired"
    # status bar at the very top; waveform and control row below
    pos_r = by_id["obj-pos"]["presentation_rect"]
    assert pos_r[1] <= 6.0, "docked status bar must sit at the very top"
    assert pos_r[1] + pos_r[3] <= by_id["obj-name"]["presentation_rect"][1]
    assert by_id["obj-wave"]["presentation_rect"][1] >= by_id["obj-name"]["presentation_rect"][1] + 16
    # native 8 px outer horizontal margins for waveform and controls
    assert by_id["obj-wave"]["presentation_rect"] == [8.0, 45.0, 464.0, 55.0]
    assert by_id["obj-wave"]["presentation_rect"][0] + by_id["obj-wave"]["presentation_rect"][2] == DEVICE_WIDTH - 8.0
    assert by_id["obj-drop"]["presentation_rect"] == by_id["obj-wave"]["presentation_rect"]
    assert by_id["obj-btn-pop"]["presentation_rect"][0] + by_id["obj-btn-pop"]["presentation_rect"][2] == DEVICE_WIDTH - 8.0
    assert by_id["obj-mode"]["presentation_rect"][0] == 8.0
    # every visible UI control in the docked view carries Polish Info View annotations
    ui_classes = ("live.dial", "live.menu", "live.toggle", "live.tab", "live.numbox",
                  "live.button", "live.text", "live.slider", "textbutton", "textedit",
                  "dropfile", "live.comment")
    for bx in p["boxes"]:
        b = bx["box"]
        if b.get("presentation") != 1:
            continue
        if b.get("maxclass") not in ui_classes and not (b.get("maxclass") == "jsui" and b.get("filename") == "cueview.js"):
            continue
        assert str(b.get("annotation_name", "")).strip(), f"docked UI {b['id']} missing annotation_name"
        assert str(b.get("annotation", "")).strip(), f"docked UI {b['id']} missing annotation"
        assert len(b["annotation_name"]) <= 48 and not b["annotation_name"].rstrip().endswith((":", "."))
        assert 20 <= len(b["annotation"]) <= 300 and b["annotation"].endswith(".")
        assert "hint" not in b, f"docked UI {b['id']} must not use Max hint popup"
    # docked device view is fixed at 169 px: every visible root box must stay inside 480x168
    for bx in p["boxes"]:
        b = bx["box"]
        if b.get("presentation") == 1 and "presentation_rect" in b:
            r = b["presentation_rect"]
            assert r[0] >= 0 and r[1] >= 0 and r[0] + r[2] <= DEVICE_WIDTH + 0.001, \
                f"docked UI {b['id']} outside device width: {r}"
            assert r[1] + r[3] <= DEVICE_HEIGHT + 0.001, f"docked UI {b['id']} below 168 px: {r}"
    print("boxes:", len(p["boxes"]), "lines:", len(p["lines"]), "title:", p["title"])
    pop = [bx["box"] for bx in p["boxes"] if bx["box"]["id"] == "obj-popsub"][0]["patcher"]
    pop_lines = {(pl["patchline"]["source"][0], pl["patchline"]["source"][1],
                  pl["patchline"]["destination"][0], pl["patchline"]["destination"][1])
                 for pl in pop["lines"]}
    for required in [
        ("pop-set-title", 0, "pop-insplabel", 0),
        ("pop-set-name", 0, "pop-name", 0),
        ("pop-set-info", 0, "pop-inspinfo", 0),
        ("pop-set-slotinfo", 0, "pop-ps-info", 0),
        ("pop-set-variantinfo", 0, "pop-ps-vinfo", 0),
        ("pop-insproute", len(POP_INSP), "pop-msg-nameclear", 0),
        ("pop-msg-nameclear", 0, "pop-name", 0),
        ("pop-setname", 0, "pop-name", 0),
        ("pop-prep-rename", 0, "pop-snd-waveev", 0),
        ("pop-del", 0, "pop-msg-del", 0),
        ("pop-msg-del", 0, "pop-snd-waveev", 0),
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
    ]:
        assert required in pop_lines, f"missing required popup line {required}"
    pop_by_id = {bx["box"]["id"]: bx["box"] for bx in pop["boxes"]}
    pop_ids = [bx["box"]["id"] for bx in pop["boxes"]]
    assert pop_ids[0] == "pop-bg", "popup background jsui must be FIRST box"
    pbg = pop_by_id["pop-bg"]
    assert pbg["maxclass"] == "jsui" and pbg["filename"] == "cuesampler_ui.js"
    assert pbg.get("background") == 1 and pbg.get("ignoreclick") == 1
    assert pbg.get("border") == 0 and pbg.get("jsarguments") == ["popup"]
    assert pbg["presentation_rect"] == [0.0, 0.0, float(POP_W), float(POP_H)]
    for bx in pop["boxes"]:
        assert "hint" not in bx["box"], f"Max hint popup must not be set on popup {bx['box']['id']}"
    # the detached window is for waveform/region operations only: no attribute inspector row
    for gone in (
        "pop-title", "pop-text", "pop-panel", "pop-ps-panel", "pop-ps-title", "pop-ps-hint",
        "pop-lbl-mode", "pop-lbl-rev", "pop-lbl-fadein", "pop-lbl-fadeout", "pop-lbl-gain",
        "pop-lbl-pitch", "pop-lbl-pitchalg", "pop-lbl-pitchqual",
        "pop-mode-trig", "pop-mode-gate", "pop-reverse", "pop-fadein", "pop-fadeout",
        "pop-gain", "pop-pitch", "pop-pitchmode-var", "pop-pitchmode-shift", "pop-pitchquality",
        "pop-snd-setcue", "pop-snd-popgain", "pop-rcv-gainui", "pop-prep-gain",
    ):
        assert gone not in pop_by_id, f"{gone} must be removed from the POP-OUT UI"
    assert not any("warp" in k for k in pop_by_id), "no Warp boxes may remain in POP-OUT"
    assert pop_by_id["pop-wave"]["presentation_rect"] == [8.0, 58.0, 984.0, 340.0], \
        "POP-OUT waveform should fill the space above the region header (8 px margins)"
    assert pop_by_id["pop-wave"].get("ignoreclick") == 0, "popup waveform jsui must receive clicks"
    assert ("pop-rcv-ui", 0, "pop-bg", 0) in pop_lines, "cue list broadcast must reach pop-bg"
    pop_pos_r = pop_by_id["pop-pos"]["presentation_rect"]
    assert pop_pos_r[1] <= 11.0, "POP-OUT status bar must be at the very top"
    assert pop_pos_r[1] + pop_pos_r[3] <= pop_by_id["pop-del"]["presentation_rect"][1]
    assert pop_by_id["pop-del"]["presentation_rect"][1] + pop_by_id["pop-del"]["presentation_rect"][3] <= 66.0
    assert pop_by_id["pop-drop"]["ignoreclick"] == 1, "popup waveform dropfile must ignore clicks"
    assert pop_by_id["pop-drop"]["presentation_rect"] == pop_by_id["pop-wave"]["presentation_rect"], \
        "popup dropfile must cover exactly the waveform"
    assert ("pop-drop", 0, "pop-snd-drop", 0) in pop_lines, "popup waveform drop not wired"
    # every visible UI control in the detached window carries Polish Info View annotations
    for bx in pop["boxes"]:
        b = bx["box"]
        if b.get("presentation") != 1:
            continue
        if b.get("maxclass") not in ui_classes and not (b.get("maxclass") == "jsui" and b.get("filename") == "cueview.js"):
            continue
        assert str(b.get("annotation_name", "")).strip(), f"popup UI {b['id']} missing annotation_name"
        assert str(b.get("annotation", "")).strip(), f"popup UI {b['id']} missing annotation"
        assert len(b["annotation_name"]) <= 48 and not b["annotation_name"].rstrip().endswith((":", "."))
        assert 20 <= len(b["annotation"]) <= 300 and b["annotation"].endswith(".")
        assert "hint" not in b, f"popup UI {b['id']} must not use Max hint popup"
    # native button variants (live.text, non-parameter UI; no textbutton leftovers)
    assert not any(bx["box"].get("maxclass") == "textbutton" for bx in p["boxes"]), \
        "docked buttons must use native live.text variants"
    assert not any(bx["box"].get("maxclass") == "textbutton" for bx in pop["boxes"]), \
        "POP-OUT buttons must use native live.text variants"
    for view_name, pat in (("docked", p), ("popup", pop)):
        for bx in pat["boxes"]:
            b = bx["box"]
            if b.get("maxclass") == "live.text" and b.get("presentation") == 1:
                assert b.get("parameter_enable") == 0, f"{view_name} button {b['id']} must not add a Live parameter"
                assert b.get("mode") == 0 and b.get("appearance") == 0
                assert b.get("text") == b.get("texton"), f"{view_name} button {b['id']} texton mismatch"
                for key in ("bgcolor", "activebgcolor", "bgoncolor", "activebgoncolor",
                            "textcolor", "activetextcolor", "activetextoncolor",
                            "bordercolor", "focusbordercolor", "rounded",
                            "fontname", "fontsize"):
                    assert key in b, f"{view_name} button {b['id']} missing {key}"
                assert b.get("rounded") == 0.0, f"{view_name} button {b['id']} must be square (rounded 0)"

    def check_button(pat, bid, variant):
        b = [bx["box"] for bx in pat["boxes"] if bx["box"]["id"] == bid][0]
        s = BUTTON_VARIANTS[variant]
        assert b.get("maxclass") == "live.text" and b.get("parameter_enable") == 0
        assert b.get("bgcolor") == s["bg"] and b.get("activebgcolor") == s["bg"]
        assert b.get("bgoncolor") == s["press_bg"] and b.get("activebgoncolor") == s["press_bg"]
        assert b.get("textcolor") == s["fg"] and b.get("activetextcolor") == s["fg"]
        assert b.get("activetextoncolor") == s["press_fg"]
        assert b.get("bordercolor") == s["border"]
        return b

    # docked button variants (recommendation): Set neutral, Delete outline destructive, Pop out icon
    check_button(p, "obj-btn-setname", "neutral")
    check_button(p, "obj-btn-del", "destructive")
    check_button(p, "obj-btn-pop", "icon")
    # detached window variants + 20/22 px native control heights
    check_button(pop, "pop-del", "destructive")
    check_button(pop, "pop-setname", "neutral")
    check_button(pop, "pop-ps-prev", "icon_cyan")
    check_button(pop, "pop-ps-next", "icon_cyan")
    check_button(pop, "pop-ps-add", "neutral_cyan")
    check_button(pop, "pop-ps-del", "destructive")
    for bid in ("pop-ps-m12", "pop-ps-m1", "pop-ps-p1", "pop-ps-p12"):
        check_button(pop, bid, "neutral_cyan")
    assert pop_by_id["pop-del"]["presentation_rect"] == [880.0, 32.0, 112.0, 20.0]
    assert pop_by_id["pop-setname"]["presentation_rect"] == [438.0, 408.0, 84.0, 20.0]
    assert pop_by_id["pop-name"]["presentation_rect"] == [132.0, 408.0, 300.0, 20.0]
    assert pop_by_id["pop-ps-prev"]["presentation_rect"][3] == 22.0
    assert pop_by_id["pop-ps-add"]["presentation_rect"][3] == 20.0
    assert pop_by_id["pop-ps-m12"]["presentation_rect"][3] == 20.0
    # 8 px outer margins in the detached window
    assert pop_by_id["pop-wave"]["presentation_rect"][0] == 8.0
    assert pop_by_id["pop-wave"]["presentation_rect"][0] + pop_by_id["pop-wave"]["presentation_rect"][2] == POP_W - 8.0
    assert pop_by_id["pop-del"]["presentation_rect"][0] + pop_by_id["pop-del"]["presentation_rect"][2] == POP_W - 8.0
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
