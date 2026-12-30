"""Build Metamorphosis.amxd (Max for Live MIDI Effect, legacy ampf/ptch container).

UI w stylu natywnych urzadzen Live 12 (powierzchnie #0f0f0f/#343434, Ableton Sans):
- tlo, moduly, etykiety i wartosci rysuje jsui (metamorphosis_ui.js),
- kontrolki to live.dial (appearance 0, Free), live.menu i live.toggle z kolorami z palety Live 12,
- kazda kontrolka ma polski tytul i opis w Info View przez annotation_name + annotation,
- parameter_longname to krotka, stabilna nazwa automatyzacji (bez opisow).

Uruchomienie (z dowolnego katalogu):
    python build_device.py
Wynik (obok skryptu, devices/Metamorphosis/):
    Metamorphosis.amxd  oraz  Metamorphosis.maxpat
"""
import json
import struct
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT_AMXD = HERE / "Metamorphosis.amxd"
OUT_MAXPAT = HERE / "Metamorphosis.maxpat"

WIDTH = 1054
HEIGHT = 176

BASE_RATE_OPTIONS = ["1/32", "1/16", "1/8", "1/4", "1/2"]
RATE_MODE_OPTIONS = ["Straight", "Triplet", "Dotted"]
RATE_MODE_RECT = [108.0, 20.0]
SHAPE_OPTIONS = ["Up", "Down", "UpDown", "DownUp", "OutIn", "InOut",
                 "Trill", "Wave", "Rock", "Pedal", "Fifth", "Block"]

# Info View: annotation_name (polski tytul, <=48 znakow, bez dwukropka) + annotation
# (polski opis 1-3 zdania, konczy sie kropka, <=300 znakow). To NIE parameter_longname.
ANNOTATIONS = {
    "octaves": (
        "Liczba oktaw drabiny",
        "Ustawia liczbę oktaw akordu wchodzących do drabiny: od 1 do 3. Większa wartość rozszerza zakres dostępnych nut i pozwala uzyskać szersze arpeggio.",
    ),
    "startnotes": (
        "Początkowa liczba nut",
        "Ustawia liczbę aktywnych stopni drabiny na początku procesu: od 1 do 12. Jeśli wartość jest mniejsza od Target, nuty są stopniowo dodawane, a jeśli większa — odejmowane.",
    ),
    "targetnotes": (
        "Docelowa liczba nut",
        "Ustawia końcową liczbę aktywnych stopni drabiny: od 1 do 12. Proces zmierza do niej o jeden stopień co Evolve Bars taktów; wartość mniejsza od Start oznacza odejmowanie nut.",
    ),
    "evolvebars": (
        "Tempo zmian drabiny",
        "Określa, co ile taktów zmienia się liczba aktywnych nut: od 1 do 16. Wartość 1 oznacza zmianę co takt, a 2 — co dwa takty.",
    ),
    "driftbars": (
        "Interwał dryfu fazy",
        "Ustawia, co ile taktów głos B przesuwa fazę o wartość Drift Steps: od 0 do 16. Wartość 0 wyłącza dryf fazy, a 1 przesuwa głos B co takt.",
    ),
    "driftsteps": (
        "Krok dryfu fazy",
        "Określa, o ile kroków wzorca głos B przesuwa się przy każdym dryfie: od 1 do 8. Większa wartość mocniej rozsuwa głosy A i B.",
    ),
    "aon": (
        "Głos A",
        "Włącza lub wyłącza głos A. Wyłączenie natychmiast zwalnia jego brzmiące nuty, a ustawienia głosu pozostają zapamiętane.",
    ),
    "arate": (
        "Długość kroku głosu A",
        "Wybiera podstawową długość kroku głosu A: 1/32, 1/16, 1/8, 1/4 lub 1/2. Wariant rytmiczny — prosty, triolowy lub z kropką — ustawia sąsiedni przełącznik A Rate Mode.",
    ),
    "aratemode": (
        "Tryb długości kroku głosu A",
        "Wybiera wariant rytmiczny podstawowej długości kroku głosu A: Straight (prosty), Triplet (triola, 2/3 wartości) lub Dotted (z kropką, 1,5× wartości). Na przykład 1/8 z trybem Triplet daje 1/8T.",
    ),
    "ashape": (
        "Kształt konturu głosu A",
        "Wybiera kształt konturu głosu A: Up, Down, UpDown, DownUp, OutIn, InOut, Trill, Wave, Rock, Pedal, Fifth lub Block. Trill, Wave, Rock, Pedal i Fifth skupiają się na wybranych stopniach, a Block gra naprzemiennie dolną parę i górny blok (do 3 nut).",
    ),
    "aphase": (
        "Przesunięcie fazy głosu A",
        "Ustawia stałe przesunięcie głosu A w krokach wzorca: od 0 do 15. Wartość 0 zaczyna kontur od pierwszego kroku, a większe wartości przesuwają go w przód.",
    ),
    "agate": (
        "Długość nut głosu A",
        "Ustawia długość nut głosu A jako procent kroku: od 5 do 200%. Wartości powyżej 100% powodują nakładanie się kolejnych nut (legato).",
    ),
    "aoct": (
        "Transpozycja oktawowa głosu A",
        "Przesuwa głos A w górę lub w dół o wybraną liczbę oktaw: od -2 do +2. Wartość 0 pozostawia nuty na pierwotnej wysokości.",
    ),
    "bon": (
        "Głos B",
        "Włącza lub wyłącza głos B, czyli głos fazowy. Wyłączenie natychmiast zwalnia jego nuty, a ustawienia głosu pozostają zapamiętane.",
    ),
    "brate": (
        "Długość kroku głosu B",
        "Wybiera podstawową długość kroku głosu B: 1/32, 1/16, 1/8, 1/4 lub 1/2. Wariant rytmiczny ustawia sąsiedni przełącznik B Rate Mode, niezależnie od głosu A.",
    ),
    "bratemode": (
        "Tryb długości kroku głosu B",
        "Wybiera wariant rytmiczny podstawowej długości kroku głosu B: Straight (prosty), Triplet (triola, 2/3 wartości) lub Dotted (z kropką, 1,5× wartości). Różne tryby głosów A i B tworzą polirytmię.",
    ),
    "bshape": (
        "Kształt konturu głosu B",
        "Wybiera kształt konturu głosu B: Up, Down, UpDown, DownUp, OutIn, InOut, Trill, Wave, Rock, Pedal, Fifth lub Block. Kształt działa na tej samej drabinie co głos A, ale z własną fazą; Block może grać kilka nut w jednym kroku.",
    ),
    "bphase": (
        "Początkowa faza głosu B",
        "Ustawia początkową fazę głosu B w krokach wzorca: od 0 do 15. Do tej wartości co Drift Bars taktów dodawany jest dryf fazy.",
    ),
    "bgate": (
        "Długość nut głosu B",
        "Ustawia długość nut głosu B jako procent kroku: od 5 do 200%. Wartości powyżej 100% powodują nakładanie się kolejnych nut (legato).",
    ),
    "boct": (
        "Transpozycja oktawowa głosu B",
        "Przesuwa głos B w górę lub w dół o wybraną liczbę oktaw: od -2 do +2. Wartość 0 pozostawia nuty na pierwotnej wysokości.",
    ),
    "velocity": (
        "Bazowe velocity nut",
        "Ustawia podstawowe velocity generowanych nut: od 1 do 127. Do tej wartości dodawany jest Accent, gdy nuta wypada na pierwszym stopniu drabiny.",
    ),
    "accent": (
        "Akcent pierwszego stopnia",
        "Ustawia wartość dodawaną do velocity, gdy grany jest pierwszy stopień drabiny: od 0 do 40. Wartość 0 wyłącza akcentowanie.",
    ),
}

# Info View dla nieparametrycznego przelacznika widoku lewego wella (live.text).
VIEW_ANNOTATIONS = {
    "viewladder": (
        "Widok drabiny",
        "Pokazuje drabinę akordu z aktywnymi stopniami i znacznikami ostatnio zagranych nut głosów A i B.",
    ),
    "viewpattern": (
        "Widok przebiegu",
        "Pokazuje przebieg generowanych nut w czasie: historię i podgląd nadchodzących kroków głosów A i B, wysokości i długości nut, aktywne stopnie procesu oraz fazę głosu B.",
    ),
}

# --------------------------------------------------------------------------- paleta Drift
C_ORANGE = [1.0, 0.678431, 0.337255, 1.0]       # #ffad56
C_CYAN = [0.011765, 0.764706, 0.835294, 1.0]     # #03c3d5
C_SILVER = [0.847059, 0.847059, 0.847059, 1.0]   # #d8d8d8
C_RING = [0.298039, 0.298039, 0.298039, 1.0]     # #4c4c4c
C_NEEDLE = [0.847059, 0.847059, 0.847059, 1.0]   # #d8d8d8 (natywna igla)
C_TEXT = [0.847059, 0.847059, 0.847059, 1.0]
C_LABEL = [0.667, 0.667, 0.667, 1.0]            # #aaaaaa nieaktywne segmenty live.tab
C_MENU_BG = [0.149, 0.149, 0.149, 1.0]           # #262626
C_MENU_EDGE = [0.247, 0.247, 0.247, 1.0]         # #3f3f3f
C_TOG_OFF = [0.165, 0.165, 0.165, 1.0]           # #2a2a2a
C_DARK = [0.059, 0.059, 0.059, 1.0]              # #0f0f0f

# --------------------------------------------------------------------------- geometria
# Wiersz 1: Process (6 diali) + Voice A (toggle, 2 menu, 3 diale)
# Wiersz 2: Voice B (toggle, 2 menu, 3 diale) + Output (2 diale) + Flow
DIAL_R1 = [298, 351, 404, 457, 510, 563]
DIAL_R2 = [578, 626, 674]
OUT_R2 = [746, 800]
CY_R1 = 53      # wiersz 1 (środek diala; kontrolki 22/20 px wyśrodkowane na tej samej linii)
CY_R2 = 140     # wiersz 2; odstęp 87 px, wartość baseline 165 = 5 px nad dołem modułu (y=170)
DIAL_W = 44
DIAL_H = 44


def dial_rect(cx, cy):
    return [float(cx - DIAL_W // 2), float(cy - DIAL_H // 2), float(DIAL_W), float(DIAL_H)]


class Patcher:
    def __init__(self):
        self.boxes = []
        self.lines = []
        self.n = 0

    def _id(self):
        self.n += 1
        return f"obj-{self.n}"

    def add_box(self, box):
        self.boxes.append({"box": box})
        return box["id"]

    def _valof(self, longname, shortname, mn, mx, init, ptype, enum=None, order=0):
        v = {
            "parameter_initial": [init],
            "parameter_initial_enable": 1,
            "parameter_longname": longname,
            "parameter_modmode": 0,
            "parameter_mmin": float(mn) if not isinstance(mn, int) else int(mn),
            "parameter_mmax": float(mx) if not isinstance(mx, int) else int(mx),
            "parameter_order": order,
            "parameter_shortname": shortname,
            "parameter_type": ptype,
            "parameter_unitstyle": 0,
        }
        if enum is not None:
            v["parameter_enum"] = enum
        return v

    def live_dial(self, jsname, longname, shortname, mn, mx, init, pt, prect, order, accent):
        title, body = ANNOTATIONS[jsname]
        did = self._id()
        patch_rect = [30.0 + (order % 10) * 76.0, 330.0 + (order // 10) * 70.0, 44.0, 44.0]
        b = {
            # appearance 0 + showname/shownumber 0 = sam natywny dial (bez plakietki);
            # etykiete i wartosc rysuje jsui pod spodem, wiec wyglada jak kontrolka Drift.
            "appearance": 0,
            "showname": 0,
            "shownumber": 0,
            "annotation_name": title,
            "annotation": body,
            "id": did,
            "maxclass": "live.dial",
            "numinlets": 1,
            "numoutlets": 2,
            "outlettype": ["", "float"],
            "parameter_enable": 1,
            "patching_rect": patch_rect,
            "presentation": 1,
            "presentation_rect": [float(v) for v in prect],
            "saved_attribute_attributes": {
                "tricolor": {"expression": ""},
                "valueof": self._valof(longname, shortname, mn, mx, init, pt, None, order),
            },
            # Live 12.4 / Max 9.1: dialcolor to kolor luku wartosci (od min dla Unipolar,
            # od 12:00 dla Bipolar do igly), a fgdialcolor to reszta pierscienia.
            "activedialcolor": list(accent),
            "activefgdialcolor": list(C_RING),
            "activeneedlecolor": list(C_NEEDLE),
            "dialcolor": list(accent),
            "fgdialcolor": list(C_RING),
            "needlecolor": list(C_NEEDLE),
            # jawne needlemode: 2 = Bipolar (zakres przechodzi przez zero), 1 = Unipolar.
            # Bez tego (Automatic) Live 12.4 / Max 9.1.5 rysuje wypelnienie blednie.
            "needlemode": 2 if mn < 0 < mx else 1,
            "textcolor": list(C_TEXT),
            "bordercolor": list(C_RING),
            "triangle": 1,
            "tricolor": [0.0, 0.0, 0.0, 0.0],
            "varname": longname,
        }
        self.add_box(b)
        pre_id = self._prepend(jsname)
        self.connect(did, 0, pre_id, 0)
        self.connect(pre_id, 0, "engine_js", 0)
        return did

    def live_menu(self, jsname, longname, shortname, enum, init, prect, order, accent):
        title, body = ANNOTATIONS[jsname]
        mid = self._id()
        patch_rect = [30.0 + (order % 10) * 76.0, 330.0 + (order // 10) * 70.0, 60.0, 20.0]
        b = {
            "appearance": 0,
            "fontname": "Ableton Sans Small",
            "fontsize": 10.0,
            "annotation_name": title,
            "annotation": body,
            "id": mid,
            "maxclass": "live.menu",
            "numinlets": 1,
            "numoutlets": 3,
            "outlettype": ["", "", "float"],
            "parameter_enable": 1,
            "patching_rect": patch_rect,
            "presentation": 1,
            "presentation_rect": [float(v) for v in prect],
            "bgcolor": list(C_MENU_BG),
            "activebgcolor": list(C_MENU_BG),
            "bordercolor": list(C_MENU_EDGE),
            "focusbordercolor": list(accent),
            "textcolor": list(C_TEXT),
            "tricolor": list(accent),
            "hltcolor": list(accent),
            "hlttextcolor": list(C_DARK),
            "saved_attribute_attributes": {
                "tricolor": {"expression": ""},
                "valueof": self._valof(longname, shortname, 0, len(enum) - 1, init, 2, enum, order),
            },
            "varname": longname,
        }
        self.add_box(b)
        pre_id = self._prepend(jsname)
        self.connect(mid, 0, pre_id, 0)
        self.connect(pre_id, 0, "engine_js", 0)
        return mid

    def live_tab(self, jsname, longname, shortname, enum, init, prect, order, accent):
        """Poziomy przelacznik segmentowy (3 stany) w stylu natywnego live.tab."""
        title, body = ANNOTATIONS[jsname]
        tid = self._id()
        patch_rect = [30.0 + (order % 7) * 130.0, 330.0 + (order // 7) * 70.0,
                      RATE_MODE_RECT[0], RATE_MODE_RECT[1]]
        b = {
            "annotation_name": title,
            "annotation": body,
            "appearance": 0,
            "id": tid,
            "maxclass": "live.tab",
            "numinlets": 1,
            "numoutlets": 3,
            "outlettype": ["", "", "float"],
            "parameter_enable": 1,
            "patching_rect": patch_rect,
            "presentation": 1,
            "presentation_rect": [float(v) for v in prect],
            "fontname": "Ableton Sans Small",
            "fontsize": 8.5,
            "mode": 0,
            "multiline": 0,
            "num_lines_patching": 1,
            "num_lines_presentation": 1,
            "spacing_x": 0.0,
            "spacing_y": 0.0,
            "rounded": 2.0,
            "bgcolor": list(C_TOG_OFF),
            "activebgcolor": list(C_TOG_OFF),
            "bgoncolor": list(accent),
            "activebgoncolor": list(accent),
            "textcolor": list(C_LABEL),
            "textoncolor": list(C_DARK),
            "bordercolor": list(C_MENU_EDGE),
            "focusbordercolor": list(accent),
            "saved_attribute_attributes": {
                "valueof": self._valof(longname, shortname, 0, len(enum) - 1, init, 2, enum, order),
            },
            "varname": longname,
        }
        self.add_box(b)
        pre_id = self._prepend(jsname)
        self.connect(tid, 0, pre_id, 0)
        self.connect(pre_id, 0, "engine_js", 0)
        return tid

    def live_toggle(self, jsname, longname, shortname, init, prect, order, accent):
        title, body = ANNOTATIONS[jsname]
        tid = self._id()
        patch_rect = [30.0 + (order % 10) * 76.0, 330.0 + (order // 10) * 70.0, 22.0, 22.0]
        b = {
            "appearance": 0,
            "rounded": 2.0,
            "annotation_name": title,
            "annotation": body,
            "id": tid,
            "maxclass": "live.toggle",
            "numinlets": 1,
            "numoutlets": 1,
            "outlettype": [""],
            "parameter_enable": 1,
            "patching_rect": patch_rect,
            "presentation": 1,
            "presentation_rect": [float(v) for v in prect],
            "bgcolor": list(C_TOG_OFF),
            "activebgcolor": list(C_TOG_OFF),
            "bgoncolor": list(accent),
            "activebgoncolor": list(accent),
            "bordercolor": list(C_MENU_EDGE),
            "focusbordercolor": list(accent),
            "saved_attribute_attributes": {
                "bgcolor": {"expression": ""},
                "bgoncolor": {"expression": ""},
                "valueof": self._valof(longname, shortname, 0, 1, init, 2, ["Off", "On"], order),
            },
            "varname": longname,
        }
        self.add_box(b)
        pre_id = self._prepend(jsname)
        self.connect(tid, 0, pre_id, 0)
        self.connect(pre_id, 0, "engine_js", 0)
        return tid

    def view_button(self, bid, text, prect, annotation_key):
        """Nieparametryczny przycisk widoku (live.text): natywny wyglad + polskie Info View."""
        title, body = VIEW_ANNOTATIONS[annotation_key]
        b = {
            "annotation": body,
            "annotation_name": title,
            "appearance": 0,
            "activebgcolor": [0.114, 0.114, 0.114, 1.0],   # #1d1d1d
            "activebgoncolor": list(C_SILVER),
            "activetextcolor": list(C_TEXT),
            "activetextoncolor": list(C_DARK),
            "bgcolor": [0.114, 0.114, 0.114, 1.0],         # #1d1d1d
            "bgoncolor": list(C_SILVER),
            "bordercolor": list(C_MENU_EDGE),              # #3f3f3f
            "focusbordercolor": list(C_SILVER),
            "fontname": "Ableton Sans Small",
            "fontsize": 9.0,
            "id": bid,
            "maxclass": "live.text",
            "mode": 0,
            "numinlets": 1,
            "numoutlets": 2,
            "outlettype": ["", ""],
            "parameter_enable": 0,
            "patching_rect": [300.0 + (self.n % 6) * 70.0, 470.0, 60.0, 20.0],
            "presentation": 1,
            "presentation_rect": [float(v) for v in prect],
            "rounded": 0.0,
            "text": text,
            "textcolor": list(C_TEXT),
            "textoffcolor": list(C_TEXT),
            "texton": text,
        }
        self.add_box(b)
        return bid

    def _prepend(self, name):
        pid = self._id()
        self.add_box({
            "id": pid,
            "maxclass": "newobj",
            "numinlets": 1,
            "numoutlets": 1,
            "outlettype": [""],
            "patching_rect": [0.0, 430.0, 110.0, 20.0],
            "text": "prepend " + name,
        })
        return pid

    def newobj(self, text, rect, numinlets=1, numoutlets=1, outlettype=None, fid=None):
        oid = fid or self._id()
        b = {
            "id": oid,
            "maxclass": "newobj",
            "numinlets": numinlets,
            "numoutlets": numoutlets,
            "outlettype": outlettype if outlettype is not None else [""] * numoutlets,
            "patching_rect": [float(v) for v in rect],
            "text": text,
        }
        self.add_box(b)
        return oid

    def jsui(self, filename, patching_rect, presentation_rect):
        oid = self._id()
        b = {
            "background": 1,
            "border": 0,
            "filename": filename,
            "id": oid,
            "ignoreclick": 1,
            "jsarguments": [],
            "maxclass": "jsui",
            "numinlets": 1,
            "numoutlets": 1,
            "outlettype": [""],
            "parameter_enable": 0,
            "patching_rect": [float(v) for v in patching_rect],
            "presentation": 1,
            "presentation_rect": [float(v) for v in presentation_rect],
        }
        self.add_box(b)
        return oid

    def connect(self, src, outlet, dst, inlet):
        self.lines.append({"patchline": {"destination": [dst, inlet], "source": [src, outlet]}})


def build() -> dict:
    p = Patcher()
    # Panel jsui tworzony jako PIERWSZY box + background:1 = warstwa tla pod kontrolkami.
    # Dzieki temu kontrolki nad nim odbieraja klikniecia i pokazuja Info View.
    disp = p.jsui("metamorphosis_ui.js", [40.0, 160.0, float(WIDTH), float(HEIGHT)],
                  [0.0, 0.0, float(WIDTH), float(HEIGHT)])

    # ukryte obiekty pomocnicze (widoczne tylko w edytorze patchera)
    midiin = p.newobj("midiin", [20.0, 220.0, 70.0, 20.0], 0, 1, [""], "midiin_obj")
    engine = p.newobj("js metamorphosis.js", [120.0, 220.0, 200.0, 20.0], 1, 2, ["", ""], "engine_js")
    midiout = p.newobj("midiout", [360.0, 220.0, 70.0, 20.0], 1, 0, [], "midiout_obj")
    thisdev = p.newobj("live.thisdevice", [20.0, 260.0, 110.0, 20.0], 0, 3, ["bang", "int", "int"], "thisdev_obj")
    p.connect(midiin, 0, engine, 0)
    p.connect(thisdev, 0, engine, 0)
    p.connect(engine, 0, midiout, 0)

    # --- kontrolki: kolejnosc = kolejnosc parametrow Live (22)
    order = 0

    # PROCESS — 6 diali (akcent pomaranczowy)
    for i, (js, ln, sn, mn, mx, init) in enumerate([
        ("octaves", "Octaves", "Octaves", 1, 3, 2),
        ("startnotes", "Start Notes", "Start", 1, 12, 2),
        ("targetnotes", "Target Notes", "Target", 1, 12, 6),
        ("evolvebars", "Evolve Bars", "Evolve", 1, 16, 2),
        ("driftbars", "Drift Bars", "Drift Bars", 0, 16, 4),
        ("driftsteps", "Drift Steps", "Drift Steps", 1, 8, 1),
    ]):
        p.live_dial(js, ln, sn, mn, mx, init, 1, dial_rect(DIAL_R1[i], CY_R1), order, C_ORANGE)
        order += 1

    # VOICE A — On, Rate, Shape, Phase, Gate, Octave (akcent pomaranczowy)
    p.live_toggle("aon", "A On", "A On", 1, [610.0, 42.0, 22.0, 22.0], order, C_ORANGE); order += 1
    p.live_menu("arate", "A Rate", "A Rate", BASE_RATE_OPTIONS, 2,
                [642.0, 43.0, 56.0, 20.0], order, C_ORANGE); order += 1
    p.live_tab("aratemode", "A Rate Mode", "A Rate Mode", RATE_MODE_OPTIONS, 0,
               [702.0, 43.0, RATE_MODE_RECT[0], RATE_MODE_RECT[1]], order, C_ORANGE); order += 1
    p.live_menu("ashape", "A Shape", "A Shape", SHAPE_OPTIONS, 0,
                [816.0, 43.0, 68.0, 20.0], order, C_ORANGE); order += 1
    for cx, (js, ln, sn, mn, mx, init) in zip([914, 962, 1010], [
        ("aphase", "A Phase", "A Phase", 0, 15, 0),
        ("agate", "A Gate", "A Gate", 5, 200, 70),
        ("aoct", "A Octave", "A Octave", -2, 2, 0),
    ]):
        p.live_dial(js, ln, sn, mn, mx, init, 1, dial_rect(cx, CY_R1), order, C_ORANGE)
        order += 1

    # VOICE B — On, Rate, Shape, Phase, Gate, Octave (akcent cyjanowy)
    p.live_toggle("bon", "B On", "B On", 1, [274.0, 129.0, 22.0, 22.0], order, C_CYAN); order += 1
    p.live_menu("brate", "B Rate", "B Rate", BASE_RATE_OPTIONS, 1,
                [306.0, 130.0, 56.0, 20.0], order, C_CYAN); order += 1
    p.live_tab("bratemode", "B Rate Mode", "B Rate Mode", RATE_MODE_OPTIONS, 0,
               [366.0, 130.0, RATE_MODE_RECT[0], RATE_MODE_RECT[1]], order, C_CYAN); order += 1
    p.live_menu("bshape", "B Shape", "B Shape", SHAPE_OPTIONS, 2,
                [480.0, 130.0, 68.0, 20.0], order, C_CYAN); order += 1
    for cx, (js, ln, sn, mn, mx, init) in zip(DIAL_R2, [
        ("bphase", "B Phase", "B Phase", 0, 15, 0),
        ("bgate", "B Gate", "B Gate", 5, 200, 55),
        ("boct", "B Octave", "B Octave", -2, 2, 0),
    ]):
        p.live_dial(js, ln, sn, mn, mx, init, 1, dial_rect(cx, CY_R2), order, C_CYAN)
        order += 1

    # OUTPUT — Velocity, Accent (akcent srebrny)
    for cx, (js, ln, sn, mn, mx, init) in zip(OUT_R2, [
        ("velocity", "Velocity", "Velocity", 1, 127, 96),
        ("accent", "Accent", "Accent", 0, 40, 12),
    ]):
        p.live_dial(js, ln, sn, mn, mx, init, 1, dial_rect(cx, CY_R2), order, C_SILVER)
        order += 1

    # --- przelacznik widoku lewego wella: Ladder / Pattern (nieparametryczne live.text)
    p.view_button("view_ladder", "Ladder", [18.0, 10.0, 56.0, 18.0], "viewladder")
    p.view_button("view_pattern", "Pattern", [78.0, 10.0, 60.0, 18.0], "viewpattern")
    prep_ladder = p._prepend("viewladder")
    prep_pattern = p._prepend("viewpattern")
    p.connect("view_ladder", 0, prep_ladder, 0)
    p.connect("view_pattern", 0, prep_pattern, 0)
    p.connect(prep_ladder, 0, disp, 0)
    p.connect(prep_pattern, 0, disp, 0)

    # --- podpiecie panelu jsui (utworzony jako pierwszy box = warstwa tla)
    p.connect(engine, 1, disp, 0)

    patcher = {
        "fileversion": 1,
        "appversion": {"major": 7, "minor": 3, "revision": 4, "architecture": "x64", "modernui": 1},
        "rect": [40.0, 60.0, 1320.0, 600.0],
        "openrect": [0.0, 0.0, 0.0, 169.0],
        "bglocked": 0,
        "openinpresentation": 1,
        "default_fontsize": 10.0,
        "default_fontface": 0,
        "default_fontname": "Arial",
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
        "devicewidth": float(WIDTH),
        "description": "Metamorphosis — additive and phase-shifting arpeggiator (Philip Glass-inspired)",
        "digest": "",
        "tags": "",
        "style": "",
        "subpatcher_template": "",
        "title": "Metamorphosis",
        "boxes": p.boxes,
        "lines": p.lines,
        "dependency_cache": [],
        "latency": 0,
        "autosave": 0,
    }
    return patcher


def pack_amxd(patcher: dict) -> bytes:
    doc = {"patcher": patcher}
    js = json.dumps(doc, ensure_ascii=False, indent="\t").encode("utf-8")
    payload = js + b"\x00"
    # "mmmm" = Max MIDI Effect (Live rozpoznaje device jako MIDI Effect na podstawie chunku typu)
    header = b"ampf" + b"\x04\x00\x00\x00" + b"mmmm" + b"meta" + b"\x04\x00\x00\x00" + b"\x00\x00\x00\x00" + b"ptch"
    return header + struct.pack("<I", len(payload)) + payload


CONTROL_CLASSES = ("live.dial", "live.menu", "live.toggle", "live.tab")
EXPECTED_SHORTNAMES = [
    "Octaves", "Start", "Target", "Evolve", "Drift Bars", "Drift Steps",
    "A On", "A Rate", "A Rate Mode", "A Shape", "A Phase", "A Gate", "A Octave",
    "B On", "B Rate", "B Rate Mode", "B Shape", "B Phase", "B Gate", "B Octave",
    "Velocity", "Accent",
]
PL_CHARS = set("ąćęłńóśźżĄĆĘŁŃÓŚŹŻ")


def validate(patcher: dict) -> None:
    """Sanity checks before writing Metamorphosis.amxd (repo convention)."""
    boxes = [bx["box"] for bx in patcher["boxes"]]
    ids = [b.get("id") for b in boxes]
    assert len(ids) == len(set(ids)), "duplicate box ids"
    by_id = {b["id"]: b for b in boxes}

    # patchlines: existing endpoints, valid inlet/outlet indices
    for line in patcher["lines"]:
        pl = line["patchline"]
        src_id, src_out = pl["source"]
        dst_id, dst_in = pl["destination"]
        assert src_id in by_id and dst_id in by_id, f"patchline to missing box: {pl}"
        src, dst = by_id[src_id], by_id[dst_id]
        assert 0 <= int(src_out) < int(src.get("numoutlets", 0)), f"bad outlet: {pl}"
        assert 0 <= int(dst_in) < int(dst.get("numinlets", 0)), f"bad inlet: {pl}"

    # presentation layer: background jsui first, full device, controls after it
    visible = [b for b in boxes if b.get("presentation") == 1]
    first = visible[0]
    assert first.get("maxclass") == "jsui", "first visible box must be background jsui"
    assert first.get("filename") == "metamorphosis_ui.js"
    assert first.get("background") == 1 and first.get("ignoreclick") == 1
    assert first.get("presentation_rect") == [0.0, 0.0, float(WIDTH), float(HEIGHT)]
    for b in visible:
        r = b.get("presentation_rect", [0, 0, 0, 0])
        assert r[0] >= 0 and r[1] >= 0 and r[0] + r[2] <= WIDTH + 0.001 and r[1] + r[3] <= HEIGHT + 0.001, \
            f"visible box outside {WIDTH}x{HEIGHT}: {b.get('id')} {r}"

    # engine + data connections
    engine = by_id.get("engine_js")
    assert engine and engine.get("text") == "js metamorphosis.js", "missing js metamorphosis.js object"
    assert any(pl["patchline"]["source"] == ["engine_js", 1] and pl["patchline"]["destination"] == [first["id"], 0]
               for pl in patcher["lines"]), "engine outlet 1 must feed jsui inlet 0"
    assert any(b.get("maxclass") == "newobj" and b.get("text") == "midiin" for b in boxes)
    assert any(b.get("maxclass") == "newobj" and b.get("text") == "midiout" for b in boxes)
    assert any(b.get("maxclass") == "newobj" and b.get("text") == "live.thisdevice" for b in boxes)

    # 22 Live parameters in stable order + Polish Info View annotations + native styling
    controls = [b for b in boxes if b.get("maxclass") in CONTROL_CLASSES]
    assert len(controls) == 22, f"expected 22 controls, got {len(controls)}"
    shortnames = []
    longnames = []
    controls_by_short = {}
    for b in controls:
        label = b.get("varname") or b.get("id")
        assert b.get("hint") is None, f"popup hint not allowed on {label}"
        title = b.get("annotation_name") or ""
        body = b.get("annotation") or ""
        assert 2 <= len(title) <= 48 and not title.rstrip().endswith((":", ".")), f"bad annotation_name on {label}: {title!r}"
        assert 40 <= len(body) <= 300 and body.rstrip().endswith(".") and "\n" not in body, f"bad annotation on {label}"
        assert any(ch in body for ch in PL_CHARS), f"annotation on {label} must be Polish"
        vo = b["saved_attribute_attributes"]["valueof"]
        shortnames.append(vo["parameter_shortname"])
        longnames.append(vo["parameter_longname"])
        controls_by_short[vo["parameter_shortname"]] = b
        assert 0 < len(vo["parameter_longname"]) <= 64 and ": " not in vo["parameter_longname"], f"longname on {label}"
        assert vo["parameter_longname"] != body, f"longname duplicates Info View body on {label}"
        if b["maxclass"] == "live.dial":
            assert b.get("appearance") == 0 and b.get("showname") == 0 and b.get("shownumber") == 0, f"dial not Free: {label}"
            for k in ("activedialcolor", "activefgdialcolor", "activeneedlecolor",
                      "dialcolor", "fgdialcolor", "needlecolor"):
                assert b.get(k), f"dial {label} missing {k}"
            want_mode = 2 if vo["parameter_mmin"] < 0 < vo["parameter_mmax"] else 1
            assert b.get("needlemode") == want_mode, f"dial {label} must set needlemode={want_mode}"
            assert b.get("dialcolor") == b.get("activedialcolor") and b.get("dialcolor") != list(C_RING), \
                f"dial {label}: dialcolor must be the value-arc accent"
            assert b.get("fgdialcolor") == b.get("activefgdialcolor") == list(C_RING), \
                f"dial {label}: fgdialcolor must be the ring track"
        elif b["maxclass"] == "live.menu":
            for k in ("bgcolor", "activebgcolor", "bordercolor", "textcolor", "tricolor",
                      "hltcolor", "hlttextcolor", "focusbordercolor"):
                assert b.get(k), f"menu {label} missing {k}"
            assert b.get("fontname") == "Ableton Sans Small"
        elif b["maxclass"] == "live.tab":
            for k in ("bgcolor", "activebgcolor", "bgoncolor", "activebgoncolor",
                      "textcolor", "textoncolor", "bordercolor", "focusbordercolor"):
                assert b.get(k), f"tab {label} missing {k}"
            assert b.get("appearance") == 0 and b.get("rounded") == 2.0
            assert b.get("multiline") == 0 and b.get("num_lines_presentation") == 1
            assert b.get("spacing_x") == 0.0 and b.get("spacing_y") == 0.0
            assert b.get("fontname") == "Ableton Sans Small"
        elif b["maxclass"] == "live.toggle":
            for k in ("bgcolor", "activebgcolor", "bgoncolor", "activebgoncolor", "bordercolor"):
                assert b.get(k), f"toggle {label} missing {k}"
    assert shortnames == EXPECTED_SHORTNAMES, f"parameter order changed: {shortnames}"
    assert len(set(longnames)) == 22, "parameter_longname values must be unique"
    assert [b["maxclass"] for b in controls].count("live.dial") == 14
    assert [b["maxclass"] for b in controls].count("live.menu") == 4
    assert [b["maxclass"] for b in controls].count("live.toggle") == 2
    assert [b["maxclass"] for b in controls].count("live.tab") == 2

    # Rate: 5 wartosci bazowych + 3-stanowy tryb (Straight / Triplet / Dotted), oba glosy
    for prefix, accent, rate_init in (("A", C_ORANGE, [2]), ("B", C_CYAN, [1])):
        rate_box = controls_by_short[prefix + " Rate"]
        mode_box = controls_by_short[prefix + " Rate Mode"]
        rate_vo = rate_box["saved_attribute_attributes"]["valueof"]
        mode_vo = mode_box["saved_attribute_attributes"]["valueof"]
        assert rate_box["maxclass"] == "live.menu" and rate_vo["parameter_enum"] == BASE_RATE_OPTIONS
        assert rate_vo["parameter_initial"] == rate_init
        assert mode_box["maxclass"] == "live.tab" and mode_vo["parameter_enum"] == RATE_MODE_OPTIONS
        assert mode_vo["parameter_initial"] == [0]
        assert mode_box["presentation_rect"][2:] == RATE_MODE_RECT
        assert mode_box["bgoncolor"] == accent and mode_box["focusbordercolor"] == accent
        assert mode_box["presentation_rect"][0] == rate_box["presentation_rect"][0] + rate_box["presentation_rect"][2] + 4.0

    # Shape: 12 opcji (0–5 zgodne wstecznie + 6 nowych), domyślnie A=Up, B=UpDown
    for prefix, init in (("A", 0), ("B", 2)):
        shape_box = controls_by_short[prefix + " Shape"]
        shape_vo = shape_box["saved_attribute_attributes"]["valueof"]
        assert shape_box["maxclass"] == "live.menu", f"{prefix} Shape must be live.menu"
        assert shape_vo["parameter_enum"] == SHAPE_OPTIONS, f"{prefix} Shape enum mismatch"
        assert shape_vo["parameter_initial"] == [init], f"{prefix} Shape default changed"
        assert shape_vo["parameter_mmin"] == 0 and shape_vo["parameter_mmax"] == len(SHAPE_OPTIONS) - 1
        assert all(len(name) <= 6 for name in SHAPE_OPTIONS), "Shape labels must fit 68 px menu"
    assert len(SHAPE_OPTIONS) == 12

    # Spójność pionowa: każda kontrolka wyśrodkowana w swoim rzędzie i z 6 px zapasu na dole.
    for b in controls:
        r = b["presentation_rect"]
        cy = r[1] + r[3] / 2.0
        assert abs(cy - CY_R1) < 0.001 or abs(cy - CY_R2) < 0.001, \
            f"control {b.get('varname')} not centered on row: {r}"
        assert r[1] + r[3] <= HEIGHT - 6 + 0.001, f"control {b.get('varname')} too close to bottom: {r}"
    assert HEIGHT == 176, f"expected 176 px height to fill Live device lane, got {HEIGHT}"

    # przelacznik widoku: 2 nieparametryczne live.text nad jsui + polskie Info View + routing
    view_buttons = [b for b in boxes if b.get("maxclass") == "live.text"]
    assert len(view_buttons) == 2, f"expected 2 view buttons, got {len(view_buttons)}"
    for b, want_text, cmd in zip(view_buttons, ("Ladder", "Pattern"), ("prepend viewladder", "prepend viewpattern")):
        assert b.get("parameter_enable") == 0, f"view button must be non-parameter: {b.get('id')}"
        assert b.get("text") == want_text and b.get("texton") == want_text, f"view button text: {b.get('id')}"
        assert b.get("presentation") == 1 and b.get("hint") is None, f"view button style: {b.get('id')}"
        title = b.get("annotation_name") or ""
        body = b.get("annotation") or ""
        assert 2 <= len(title) <= 48 and not title.rstrip().endswith((":", ".")), f"bad annotation_name on {b.get('id')}"
        assert 40 <= len(body) <= 300 and body.rstrip().endswith(".") and "\n" not in body, \
            f"bad annotation on {b.get('id')}"
        assert any(ch in body for ch in PL_CHARS), f"annotation on {b.get('id')} must be Polish"
        prep_ids = [x["id"] for x in boxes if x.get("maxclass") == "newobj" and x.get("text") == cmd]
        assert prep_ids, f"missing helper {cmd}"
        assert any(pl["patchline"]["source"] == [b["id"], 0] and pl["patchline"]["destination"] == [pid, 0]
                   for pid in prep_ids for pl in patcher["lines"]), f"view button {b['id']} not wired to {cmd}"
        assert any(pl["patchline"]["source"] == [pid, 0] and pl["patchline"]["destination"] == [first["id"], 0]
                   for pid in prep_ids for pl in patcher["lines"]), f"{cmd} not wired to jsui"
    print("sanity: patchlines + jsui background + 22 controls + 2 view tabs + Polish Info View annotations + native styling")


if __name__ == "__main__":
    patcher = build()
    validate(patcher)
    blob = pack_amxd(patcher)
    assert blob[:4] == b"ampf" and blob[8:12] == b"mmmm" and blob[24:28] == b"ptch"
    OUT_AMXD.write_bytes(blob)
    OUT_MAXPAT.write_text(json.dumps({"patcher": patcher}, ensure_ascii=False, indent="\t"), encoding="utf-8")
    print("wrote", OUT_AMXD.name, len(blob), "bytes;", len(patcher["boxes"]), "boxes;", len(patcher["lines"]), "lines")
    print("wrote", OUT_MAXPAT.name)
