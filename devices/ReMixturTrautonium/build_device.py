"""Build ReMixturTrautonium.amxd (Max for Live Instrument, legacy ampf/ptch container).

ReMixturTrautonium v1.2 (Etap 1: oscylatory i barwa, Etap 2: filtry, Etap 3: MPE/clock/FS)
to clean-room reimplementacja Max for Live instrumentu Neumixturtrautonium (SynthEdit 1.x, 2005, Rick Jelliffe),
oparta na wynikach reverse engineeringu oryginalnego DLL (etapy A i B):
- synteza subharmoniczna: 4 kanaly (podzial 1..20) + oscylator pomocniczy,
- TRZY BANKI (I/II/III) podzialow; aktywny bank wybiera menu "Bank" albo CC1,
- Nachbar kanalu 4: 0..-240 ct na bank (oryginalne suwaki Output 0..-0,2 V),
- tor glosu: Oscillator -> RJ_Swarf (polprobkowy averager) -> WaveShaper -> wspolna szyna ->
  2x SV Filter na kanal (HP -> BP, opcjonalnie LP/BR/Bypass) -> Pan,
- Etap 1: oscylator per kanal/aux (Saw domyslny / Sine / Ramp / Triangle / Pulse, polyBLEP,
  polyBLAMP, Pulse Width, Phase Mod + PM Depth), charakter analogowy (dryf, saturacja,
  szum tla), WaveShaper z odzyskanej krzywej znormalizowanej + Drive, szybkie 2^x zamiast pow(),
- filtry wg oryginalu: Pitch (-1..9 V, 1 V/okt), Resonance (0..9,7 V), Follow/Formant,
  Etap 2: kalibrowane Q(r), miekki limiter 4. rzedu i bezpieczna samooscylacja,
  2x oversampling sekcji SVF (halfband 17-tap), wygladzanie 10 ms, DC blocker 5 Hz,
- ADSR z drugim ADSR bramkowym i Gate/ADSR Mix (X-Mix), Aftertouch/Modulation -> Sustain,
- wibrato automatyczne z obwiednia, Octave -1/0/+1, Fine +/-100 ct, Portamento 0..10 V,
- 2 glosy (Polifonia 2 / Legato / Mono), priorytet mono, Retrigger w Legato,
- modulacje S/R (S Mod / R Mod; Osmose, Touche, CC, velocity),
- frequency shifter SSB (para kwadraturowa I/Q all-pass, modulator, LFO, miks O/U/O+U; bez poglosu),
- 16 fabrycznych presetow oryginalu (Morton..Plucked) z odzyskanych danych SE1.

UI w stylu natywnych urzadzen Live 12:
- tlo, panele, naglowki, podpisy i wartosci rysuje jsui (remixturtrautonium_ui.js),
- kontrolki to live.dial / live.menu / live.toggle / live.tab z polskimi adnotacjami
  Info View (annotation_name + annotation), bez hint; kazdy live.dial ma jawny
  needlemode i kolory dialcolor=akcent, fgdialcolor=tlo.

Uruchomienie (z dowolnego katalogu):
    python build_device.py
Wynik (obok skryptu, devices/ReMixturTrautonium/):
    ReMixturTrautonium.amxd  oraz  ReMixturTrautonium.maxpat
"""
import json
import re
import struct
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT_AMXD = HERE / "ReMixturTrautonium.amxd"
OUT_MAXPAT = HERE / "ReMixturTrautonium.maxpat"
GEN_FILE = HERE / "gen_core.genexpr"
OSMOSE_JS = HERE / "osmose_mpe.js"
POLY_JS = HERE / "poly_voices.js"

WIDTH = 1260
HEIGHT = 162

# --- paleta Live 12
C_ORANGE = [1.0, 0.678431, 0.337255, 1.0]
C_CYAN = [0.011765, 0.764706, 0.835294, 1.0]
C_PINK = [1.0, 0.411765, 0.498039, 1.0]
C_SILVER = [0.847059, 0.847059, 0.847059, 1.0]
C_NEUTRAL = [0.666667, 0.666667, 0.666667, 1.0]
C_RING = [0.298039, 0.298039, 0.298039, 1.0]
C_NEEDLE = [0.847059, 0.847059, 0.847059, 1.0]
C_TEXT = [0.847059, 0.847059, 0.847059, 1.0]
C_MENU_BG = [0.149, 0.149, 0.149, 1.0]
C_MENU_EDGE = [0.247, 0.247, 0.247, 1.0]
C_DARK = [0.059, 0.059, 0.059, 1.0]

# --- geometria (identyczna z remixturtrautonium_ui.js)
R1_CY = 54.0
R2_CY = 132.0
DIAL = 44.0
ROMANS = ["I", "II", "III"]
BANK_LETTERS = ["a", "b", "c"]
PANEL_CH = [8, 190, 372, 554]
PANEL_CH_W = 178
DIAL_CH = [106, 152]                 # Mix, Pan (wzgledem lewej krawedzi panelu kanalu)
MENU_X_OFF = 24                     # lewa krawedz menu podzialu wzgledem panelu kanalu
MENU_W = 58
MENU_Y = [22, 42, 62]
PANEL_NB = 736
DIAL_NB = [842, 888, 934]             # Nachbar: banki I, II, III (wiersz 1, obok kanalu 4)
PANEL_AUX = 988
DIAL_AUX = [1011, 1057]               # oscylator pomocniczy (wiersz 1, panel Pomocniczy)
PAGE_PANEL = [1084, 4, 168, 84]
PAGE_TAB_RECT = [1090, 38, 156, 24]
FILTER_X = [8, 276, 544, 812]         # strona "Filtry": 4 panele kanalow
FILTER_W = 264
FILTER_CY = 92.0
FILTER_DX_CF = 78
FILTER_DX_Q = 142
FILTER_DX_TOG = 212
# strona "Filtry": panel "Typ filtra" (K1..K4) w wolnym miejscu pod panelem Strona (1084..1252, 92..160)
FILTER_TYPE_PANEL = [1084, 92, 168, 68]
FILTER_TYPE_LABEL_X = [1088, 1169]
FILTER_TYPE_MENU_X = [1103, 1184]
FILTER_TYPE_ROW_Y = [112, 136]
FILTER_TYPE_W = 62.0
FILTER_TYPE_H = 20.0
FILTER_TYPE_ENUM = ["HP→BP", "LP", "BR", "Bypass"]
TOGGLE = 22.0
BANK_PANEL = [1076, 90, 176, 70]
BANK_MENU_RECT = [1084, 112, 160, 20]
VIB_PRESET_RECT = [380, 122, 58, 20]
VIB_MENU_CX = 409.0
PLAY_MODE_RECT = [24, 52, 220, 20]     # strona "Gra": menu Tryb gry
GRA_OCT_RECT = [24, 92, 150, 20]       # strona "Gra": menu Oktawa
GRA_PRIO_RECT = [24, 132, 150, 20]     # strona "Gra": menu Priorytet mono
GRA_RETRIG_RECT = [220, 132, 22, 22]   # strona "Gra": toggle Retrigger (Legato)
GRA_CLOCK_RECT = [220, 92, 170, 20]    # strona "Gra": menu Zegar ADSR (Live)
TP_ROOT_RECT = [512, 14, 180, 22]      # strona "Strój": menu Root
TP_PRESET_RECT = [722, 78, 320, 22]    # strona "Strój": menu Preset stroju
FACTORY_PRESET_RECT = [722, 44, 320, 22]  # strona "Strój": preset fabryczny
SR_EXP_CX = [670, 760, 850]            # strona "S/R": Aftertouch, Modulacja, Gate/ADSR
SR_EXP_CY = 92.0
SR_FSMOD_CX = 966.0                    # strona "S/R": FS Mod (zewnętrzna modulacja frequency shiftera)
SR_FSMODSRC_RECT = [1016, 82, 214, 20]
TP_DIAL_CX = [128 + i * 46 for i in range(11)]
# strona "Oscyl" (Etap 1): 4 kanaly + aux (menu przebiegu, PW, PM Depth) + panel Phase Mod + panel Barwa
OSC_PANEL_X = [8, 202, 396, 590, 784]
OSC_PANEL_W = 190
OSC_SUF = ["1", "2", "3", "4", "x"]
OSC_DIAL_DX = [52, 138]                 # PW, PM Depth wzgledem lewej krawedzi panelu
OSC_DIAL_CY = 104.0
OSC_MENU_Y = 43.0
OSC_MENU_W = 174.0
WAVES = ["Saw", "Sine", "Ramp", "Triangle", "Pulse"]
PM_PANEL = [978, 4, 94, 156]
PM_DIAL_CX = 1025.0
PM_DIAL_CY = 66.0
BARWA_PANEL = [1076, 90, 176, 70]
BARWA_DIAL_CX = [1109, 1164, 1219]      # Drive, Analog, Noise
TP_ROMANS = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
TP_PRESETS = []
TP_PRESETS.append(("Równomierny (12-TET)", 0, [0] * 11))
TP_PRESETS.append(("Pitagorejski", 0, [13.685, 3.91, -5.865, 7.82, -1.955, 11.73, 1.955, 15.64, 5.865, -3.91, 9.775]))
TP_PRESETS.append(("Średniotonowy 1/4", 0, [-23.951, -6.843, 10.265, -13.686, 3.422, -20.53, -3.422, -27.373, -10.265, 6.843, -17.108]))
TP_PRESETS.append(("Just intonation (C)", 0, [11.731, 3.91, 15.641, -13.686, -1.955, -9.776, 1.955, 13.686, -15.641, 17.596, -11.731]))
TP_PRESETS.append(("Werckmeister III", 0, [-9.775, -7.82, -5.865, -9.775, -1.955, -11.73, -3.91, -7.82, -11.73, -3.91, -7.82]))
TP_PRESETS.append(("Kirnberger III", 0, [-9.775, -6.843, -5.865, -13.686, -1.955, -9.776, -3.422, -7.82, -10.265, -3.91, -11.731]))
TP_PRESETS.append(("Maqam Rast (ćwierćtony)", 0, [0, 0, 0, -50, 0, 0, 0, 0, 0, 0, -50]))
FACTORY_FILE = HERE / "factory_presets.json"
FACTORY_DATA = json.loads(FACTORY_FILE.read_text(encoding="utf-8"))
FACTORY_NAMES = FACTORY_DATA["names"]
FACTORY_PRESETS = FACTORY_DATA["presets"]
# strona "S/R": modulacje Sustain / Release (source -> gen~, wygladzanie ~15 ms)
SR_DIAL_CX = [72, 180]                 # S Mod, R Mod
SR_DIAL_CY = 84.0
SR_SRC_X = 248
SR_SRC_W = 320
SR_SMODSRC_RECT = [SR_SRC_X, 50, SR_SRC_W, 22]
SR_RMODSRC_RECT = [SR_SRC_X, 96, SR_SRC_W, 22]
# indeksy menu = identyfikatory zrodel w genexpr (0 = wylaczony)
SR_SOURCES = [
    "Wyłączony",
    "Osmose Press (MPE)",
    "Osmose Slide (CC74)",
    "Velocity",
    "Mod Wheel (CC1)",
    "Breath (CC2)",
    "Foot pedal (CC4)",
    "Expression (CC11)",
    "Touché dół (CC16)",
    "Touché góra (CC17)",
    "Touché lewo (CC18)",
    "Touché prawo (CC19)",
]
# Etap 3 (opcjonalne): zrodla zewnetrznej modulacji frequency shiftera (bez Velocity - modulacja globalna)
FS_SOURCES = [
    "Wyłączony",
    "Osmose Press (MPE)",
    "Osmose Slide (CC74)",
    "Mod Wheel (CC1)",
    "Breath (CC2)",
    "Foot pedal (CC4)",
    "Expression (CC11)",
    "Touché dół (CC16)",
    "Touché góra (CC17)",
    "Touché lewo (CC18)",
    "Touché prawo (CC19)",
]
DIAL_R2 = {
    "transpose": 38, "tune": 94, "portamento": 150,
    "vibrato": 220, "vbrate": 264, "vbatk": 308, "vbrel": 352,
    "attack": 470, "decay": 514, "sustain": 558, "release": 602, "velsens": 646,
    "fshift": 708, "ffine": 752, "fmix": 796, "fmod": 840, "frate": 884,
    "level": 944,
}
# oryginalne wartosci startowe (preset 0 "Morton" / wartosci z DLL)
FP_DEFAULTS = [4.47, 6.64, 6.61, 7.30]
FR_DEFAULTS = [4.07, 4.53, 3.33, 4.25]
FILTER_KEYS = set()
for _i in range(1, 5):
    FILTER_KEYS.update(("fp%d" % _i, "fr%d" % _i, "fol%d" % _i, "ft%d" % _i))
PAGE2_KEYS = {"playmode", "octave", "monoprio", "retrig", "clkdiv"}   # strona "Gra"
PAGE3_KEYS = {"tproot", "tpreset", "preset"} | set("tp%d" % i for i in range(1, 12))   # strona "Strój"
PAGE4_KEYS = {"smod", "rmod", "smodsrc", "rmodsrc", "aftertouch", "modsens", "gateadsr",
              "fsmod", "fsmodsrc"}  # strona "S/R"
PAGE5_KEYS = (
    {"wave%s" % s for s in OSC_SUF} | {"pw%s" % s for s in OSC_SUF} | {"pmd%s" % s for s in OSC_SUF}
    | {"pm", "wdrive", "analog", "noise"}
)  # strona "Oscyl"


def page_visible(pidx, key):
    """Czy kontrolka `key` jest widoczna na stronie `pidx` (0 Miks, 1 Filtry, 2 Gra, 3 Strój, 4 S/R, 5 Oscyl)."""
    if pidx == 5:
        return key in PAGE5_KEYS
    if pidx == 4:
        return key in PAGE4_KEYS
    if pidx == 3:
        return key in PAGE3_KEYS
    if pidx == 2:
        return key in PAGE2_KEYS
    if pidx == 1:
        return key in FILTER_KEYS
    return (key not in FILTER_KEYS and key not in PAGE2_KEYS and key not in PAGE3_KEYS
            and key not in PAGE4_KEYS and key not in PAGE5_KEYS)

# domyslne podzialy w trzech bankach (kanaly 1..4): bank I, II, III
BANK_DIVS = {
    "a": [1, 2, 3, 4],
    "b": [1, 3, 4, 6],
    "c": [2, 3, 5, 8],
}

# --- definicje parametrow (kolejnosc = kolejnosc parametrow Live)
# spec: key, kind (dial|menu), long, short, min, max, init, accent, title, body,
#       cx, cy (dial) albo rect (menu), enum (menu), offset (menu -> gen +offset), fmt
PARAMS = []


def _add_channel(i):
    px = PANEL_CH[i]
    fx = FILTER_X[i]
    acc = [C_ORANGE, C_CYAN, C_NEUTRAL, C_NEUTRAL][i]
    n = str(i + 1)

    # 3 banki podzialu (live.menu, enum "1:1".."1:20"; indeks 0..19 -> dzielnik 1..20)
    enum = ["1:%d" % k for k in range(1, 21)]
    for b, letter in enumerate(BANK_LETTERS):
        roman = ROMANS[b]
        div = BANK_DIVS[letter][i]
        PARAMS.append({
            "key": "d%s%s" % (n, letter), "kind": "menu", "enum": enum, "offset": 1,
            "long": "Kanał %s Podział Bank %s" % (n, roman), "short": "K%s Podz %s" % (n, roman),
            "min": 0, "max": 19, "init": div - 1, "accent": acc,
            "rect": [float(px + MENU_X_OFF), float(MENU_Y[b]), float(MENU_W), 20.0],
            "title": "Podział kanału %s, bank %s" % (n, roman),
            "body": "Ustawia dzielnik częstotliwości generatora subharmonicznego kanału %s w banku %s. "
                    "Wartość n oznacza falę o częstotliwości podstawowej podzielonej przez n; "
                    "aktywny bank wybiera kółko modulacji MIDI (CC1) lub menu Bank." % (n, roman),
            "fmt": "ratio",
        })

    defs = [
        ("mix" + n, "Kanał " + n + " Poziom", "K" + n + " Mix", 0, 100, [70, 65, 55, 50][i], "pct",
         "Poziom kanału " + n,
         "Ustawia poziom kanału " + n +
         " w miksie. Wartość zero wycisza kanał, a sto procent podaje go z pełnym poziomem."),
        ("pan" + n, "Kanał " + n + " Panorama", "K" + n + " Pan", -100, 100, [-40, 40, -20, 20][i], "pan",
         "Panorama kanału " + n,
         "Ustawia położenie kanału " + n +
         " w polu stereo. Wartości ujemne przesuwają dźwięk w lewo, a dodatnie w prawo."),
    ]
    for j, (key, lng, sht, mn, mx, init, fmt, ttl, body) in enumerate(defs):
        PARAMS.append({"key": key, "kind": "dial", "long": lng, "short": sht, "min": mn, "max": mx,
                       "init": init, "accent": acc, "title": ttl, "body": body,
                       "cx": px + DIAL_CH[j], "cy": R1_CY, "fmt": fmt})

    # --- strona "Filtry": oryginalne Pitch (1 V/okt), Resonance (0..9,7 V) i Follow/Formant
    PARAMS.append({"key": "fp" + n, "kind": "dial", "long": "Kanał " + n + " Pitch filtra",
                   "short": "K" + n + " Pitch", "min": -1.0, "max": 9.0, "init": FP_DEFAULTS[i],
                   "accent": acc, "cx": fx + FILTER_DX_CF, "cy": FILTER_CY, "fmt": "vf",
                   "title": "Pitch filtra kanału " + n,
                   "body": "Oryginalny suwak Pitch kanału " + n + " w woltach (−1…9 V). W trybie Formant wyznacza "
                           "stałą częstotliwość filtra, a w trybie Follow jest dodawany do napięcia tonu (1 V/okt)."})
    PARAMS.append({"key": "fr" + n, "kind": "dial", "long": "Kanał " + n + " Rezonans",
                   "short": "K" + n + " Rezon.", "min": 0.0, "max": 9.7, "init": FR_DEFAULTS[i],
                   "accent": acc, "cx": fx + FILTER_DX_Q, "cy": FILTER_CY, "fmt": "vf1",
                   "title": "Rezonans filtra kanału " + n,
                   "body": "Oryginalny suwak Resonance kanału " + n + " w woltach (0…9,7 V). Steruje tłumieniem "
                           "dwóch filtrów SV (HP → BP); większa wartość daje ostrzejszy rezonans."})
    PARAMS.append({"key": "fol" + n, "kind": "menu", "enum": ["Formant", "Follow"], "offset": 0,
                   "long": "Kanał " + n + " Tryb filtra", "short": "K" + n + " Tryb",
                   "min": 0, "max": 1, "init": 1, "accent": acc,
                   "rect": [float(fx + FILTER_DX_TOG - 32), float(FILTER_CY - 10), 64.0, 20.0],
                   "title": "Tryb filtra kanału " + n,
                   "body": "Przełącza filtr kanału " + n + " między oryginalnym trybem Follow (cutoff podąża za "
                           "wysokością dźwięku) a Formant (stały cutoff z suwaka Pitch).", "fmt": "enum"})


for i in range(4):
    _add_channel(i)

# Nachbar: 3 dodatkowe strojenia kanalu 4 (po jednym na bank I/II/III), w centach
for b, letter in enumerate(BANK_LETTERS):
    roman = ROMANS[b]
    PARAMS.append({
        "key": "nb" + letter, "kind": "dial",
        "long": "Nachbar Bank %s (kanał 4)" % roman, "short": "Nachbar %s" % roman,
        "min": -240, "max": 0, "init": 0, "accent": C_NEUTRAL,
        "cx": DIAL_NB[b], "cy": R1_CY, "fmt": "ct",
        "title": "Nachbar kanału 4, bank %s" % roman,
        "body": "Oryginalne strojenie Nachbar kanału 4 w banku %s: 0…−240 ct (0…−0,2 V). Wartość ujemna obniża "
                "oscylator kanału 4 względem podziału subharmonicznego (0 = dokładny podział)." % roman,
    })

PARAMS.append({"key": "auxdet", "kind": "dial", "long": "Oscylator pomocniczy Frequenz", "short": "Aux Frequenz",
               "min": 0, "max": 12, "init": 4.8, "accent": C_PINK, "cx": DIAL_AUX[0], "cy": R1_CY, "fmt": "ct1",
               "title": "Oscylator pomocniczy — Frequenz",
               "body": "Dostraja oscylator pomocniczy względem tonu podstawowego w centach (zakres oryginału 0–12 ct, "
                       "domyślnie 4,8 ct). Oscylator podąża za tonem i przy zmieszaniu z rezonatorami daje wolne "
                       "dudnienie oraz efekt celesty."})
PARAMS.append({"key": "auxmix", "kind": "dial", "long": "Oscylator pomocniczy Poziom", "short": "Aux Mix",
               "min": 0.0, "max": 8.0, "init": 7.26, "accent": C_PINK, "cx": DIAL_AUX[1], "cy": R1_CY, "fmt": "voltv",
               "title": "Poziom oscylatora pomocniczego",
               "body": "Oryginalny suwak Input 2 (Aux Mix) 0…8 V; domyślnie 7,26 V jak w pierwszym presecie. "
                       "Ustawia poziom oscylatora pomocniczego podawanego na wspólną szynę rezonatorów."})

ROW2_DEFS = [
    ("transpose", "Transpozycja", "Transp.", -24, 24, 0, C_NEUTRAL, "st",
     "Transpozycja",
     "Przesuwa wysokość dźwięku w semitonach. Wartość zero pozostawia nuty MIDI na ich pierwotnej wysokości."),
    ("tune", "Strojenie precyzyjne (Fine)", "Tune", -100, 100, 0, C_NEUTRAL, "ct",
     "Strojenie precyzyjne (Fine)",
     "Oryginalny suwak Fine ±100 centów (±0,0833 V). Dostraja wysokość dźwięku; sto centów to jeden semiton."),
    ("portamento", "Portamento", "Portam.", 0, 10, 0, C_NEUTRAL, "portam10",
     "Portamento",
     "Oryginalny suwak Portamento Time 0…10 V. Ustawia czas płynnego przejścia między nutami (do ok. 2 s); "
     "przy zerze wysokość zmienia się natychmiast."),
    ("vibrato", "Głębokość wibrata", "Wibrato", 0, 100, 12, C_CYAN, "ctplain",
     "Głębokość wibrata",
     "Ustawia głębokość automatycznego wibrata w centach. Wibrato ma opóźnione wejście: "
     "po naciśnięciu nuty jego głębokość narasta przez czas Atak i wygasa przez Release."),
    ("vbrate", "Wibrato Tempo", "Wibr. tempo", 2.0, 8.0, 6.0, C_CYAN, "hz",
     "Tempo wibrata",
     "Ustawia częstotliwość LFO wibrata automatycznego w hercach, od 2 do 8 Hz. "
     "Oryginalny lfOscillator miał zakres 2–8 Hz; domyślnie 6,0 Hz (wartość startowa 0,006)."),
    ("vbatk", "Wibrato Atak", "Wibr. atak", 0, 100, 25, C_CYAN, "ms12",
     "Atak wibrata (opóźnienie)",
     "Ustawia czas narastania głębokości wibrata po naciśnięciu nuty w procentach skali do dwunastu sekund. "
     "Wibrato wchodzi stopniowo i dopiero po tym czasie osiąga pełną głębokość."),
    ("vbrel", "Wibrato Release", "Wibr. rel.", 0, 100, 20, C_CYAN, "ms12",
     "Wygaszanie wibrata",
     "Ustawia czas wygaszania wibrata po puszczeniu nuty w procentach skali do dwunastu sekund. "
     "Dłuższa wartość pozwala wibratu płynnie zaniknąć wraz z wybrzmiewaniem dźwięku."),
    ("attack", "Obwiednia Atak", "Atak", 0, 100, 15, C_ORANGE, "ms",
     "Atak obwiedni",
     "Ustawia czas narastania obwiedni perkusyjnej w procentach skali do dwóch sekund. "
     "Skala jest nieliniowa, więc małe wartości dają bardzo krótki, szarpnięty atak trautonium."),
    ("decay", "Obwiednia Decay", "Decay", 0, 100, 39, C_ORANGE, "ms",
     "Decay obwiedni",
     "Ustawia czas opadania obwiedni od wartości szczytowej do poziomu podtrzymania w procentach skali do dwóch sekund."),
    ("sustain", "Obwiednia Podtrzymanie", "Sustain", 0, 100, 80, C_ORANGE, "pct",
     "Poziom podtrzymania",
     "Ustawia poziom obwiedni utrzymywany przez czas trzymania nuty w procentach wartości szczytowej."),
    ("release", "Obwiednia Wygaszenie", "Release", 0, 100, 40, C_ORANGE, "ms",
     "Wygaszanie obwiedni",
     "Ustawia czas wygaszania obwiedni po puszczeniu nuty w procentach skali do pięciu sekund. "
     "Dłuższe wartości dają płynny, długi ogon."),
    ("velsens", "Czułość na velocity", "Velocity", 0, 100, 60, C_ORANGE, "pct",
     "Czułość na velocity",
     "Ustawia wpływ siły nacisku klawisza na głośność. Przy zerze velocity nie ma wpływu na głośność dźwięku."),
    ("fshift", "Frequency Shifter Shift", "Shift", -5000, 3000, 0, C_SILVER, "hz_signed",
     "Frequency shifter — Shift",
     "Przesuwa całe widmo o stałą wartość w hercach, od −5000 do +3000 Hz. Wartości dodatnie przesuwają je "
     "w górę, ujemne w dół; poniżej 0 Hz składowe odbijają się."),
    ("ffine", "Frequency Shifter Fine", "Fine", -100, 100, 0, C_SILVER, "hz_signed1",
     "Frequency shifter — Fine",
     "Precyzyjnie dostraja frequency shifter w hercach (−100…+100 Hz); suma z Shift jest ograniczana do "
     "−5000…+3000 Hz. Małe wartości dają wolne dudnienia."),
    ("fmix", "Frequency Shifter Mix", "Mix", 0, 100, 0, C_SILVER, "pct",
     "Frequency shifter — Mix",
     "Miesza sygnał suchy z przesuniętym liniowo: 0% to czysty oryginał (O), 50% to suma O+U, "
     "a 100% to tylko sygnał przesunięty (U)."),
    ("fmod", "Frequency Shifter LFO Depth", "Mod.", 0, 500, 0, C_SILVER, "hz_int",
     "Frequency shifter — Mod. LFO",
     "Ustawia głębokość LFO modulującego Δf frequency shiftera (0…500 Hz). Przy zerze przesunięcie jest "
     "stałe i statyczne; większe wartości dają ruchome widmo."),
    ("frate", "Frequency Shifter LFO Rate", "Rate", 0.05, 10.0, 0.5, C_SILVER, "hz2",
     "Frequency shifter — Rate",
     "Ustawia częstotliwość swobodnie biegnącego LFO frequency shiftera (0,05…10 Hz), który zmienia Shift "
     "i Fine w czasie dla ruchomego widma; przy Mod. 0 Hz przesunięcie jest statyczne."),
    ("level", "Poziom wyjściowy", "Poziom", 0, 100, 80, C_SILVER, "pct",
     "Poziom wyjściowy",
     "Ustawia ogólny poziom głośności urządzenia. Wartość sto procent odpowiada poziomowi nominalnemu."),
]
for key, lng, sht, mn, mx, init, acc, fmt, ttl, body in ROW2_DEFS:
    PARAMS.append({"key": key, "kind": "dial", "long": lng, "short": sht, "min": mn, "max": mx, "init": init,
                   "accent": acc, "title": ttl, "body": body, "cx": DIAL_R2[key], "cy": R2_CY, "fmt": fmt})

PARAMS.append({"key": "bank", "kind": "menu", "enum": ["Bank I", "Bank II", "Bank III"], "offset": 0,
               "long": "Bank", "short": "Bank", "min": 0, "max": 2, "init": 0, "accent": C_ORANGE,
               "rect": [float(v) for v in BANK_MENU_RECT],
               "title": "Bank podziałów",
               "body": "Wybiera aktywny bank podziałów oscylatorów subharmonicznych: I, II lub III. "
                       "Bank można też przełączać kółkiem modulacji MIDI (CC1), które zakresem obrotu "
                       "wybiera jeden z trzech banków.",
               "fmt": "enum"})

# preset wibrata I/II/III: (vibrato [ct], vbrate [Hz], vbatk [%], vbrel [%])
VIB_PRESETS = [
    (15, 6.0, 25, 20),
    (35, 5.8, 32, 25),
    (60, 6.5, 40, 32),
]

PARAMS.append({"key": "vibsel", "kind": "menu", "enum": ["—", "I", "II", "III"], "offset": 0,
               "ui_only": True,
               "long": "Wibrato Preset", "short": "Wibr. preset", "min": 0, "max": 3, "init": 0, "accent": C_CYAN,
               "rect": [float(v) for v in VIB_PRESET_RECT],
               "title": "Preset wibrata I/II/III",
               "body": "Wczytuje jeden z trzech presetów wibrata: I (delikatne), II (śpiewne), III (dramatyczne). "
                       "Wybór ustawia głębokość, tempo, atak i release wibrata; wartości można dalej dostrajać "
                       "gałkami. Menu pokazuje wybrany preset; przy wczytaniu projektu preset nie jest ponownie "
                       "nakładany.",
               "fmt": "enum"})

# tryb gry (strona "Gra"): 0 = Polifonia 2, 1 = Legato, 2 = Mono
PARAMS.append({"key": "playmode", "kind": "menu", "enum": ["Polifonia 2", "Legato", "Mono"], "offset": 0,
               "ui_only": True,
               "long": "Tryb gry", "short": "Tryb gry", "min": 0, "max": 2, "init": 0, "accent": C_CYAN,
               "rect": [float(v) for v in PLAY_MODE_RECT],
               "title": "Tryb gry (polifonia / legato)",
               "body": "Wybiera sposób alokacji nut: Polifonia 2 (dwa głosy, trzecia nuta przejmuje najstarszy), "
                       "Legato (jeden głos, nakładane nuty zmieniają wysokość bez ponownego ataku) lub Mono "
                       "(jeden głos z ponownym atakiem).",
               "fmt": "enum"})

# oryginalne menu Octave (z Tuner) i Mono Note Priority (z Midi to CV)
PARAMS.append({"key": "octave", "kind": "menu", "enum": ["−1 okt.", "0", "+1 okt."], "offset": 0,
               "long": "Oktawa", "short": "Oktawa", "min": 0, "max": 2, "init": 1, "accent": C_NEUTRAL,
               "rect": [float(v) for v in GRA_OCT_RECT],
               "title": "Oktawa (Tuner)",
               "body": "Oryginalny suwak Octave z sekcji Tuner: −1, 0 lub +1 oktawa dodawana do wysokości "
                       "wszystkich oscylatorów (także oscylatora pomocniczego).",
               "fmt": "enum"})
PARAMS.append({"key": "monoprio", "kind": "menu", "enum": ["Off", "Low", "High", "Last"], "offset": 0,
               "ui_only": True,
               "long": "Priorytet mono", "short": "Priorytet", "min": 0, "max": 3, "init": 3, "accent": C_CYAN,
               "rect": [float(v) for v in GRA_PRIO_RECT],
               "title": "Priorytet nut w trybie mono / legato",
               "body": "Oryginalne Mono Note Priority: Last wybiera ostatnio naciśnięty klawisz, Low najniższy, "
                       "High najwyższy, Off działa jak Last. Ma znaczenie przy nakładaniu i puszczaniu nut w Legato/Mono.",
               "fmt": "enum"})
PARAMS.append({"key": "retrig", "kind": "toggle", "ui_only": True,
               "long": "Retrigger (Legato)", "short": "Retrigger", "min": 0, "max": 1, "init": 0, "accent": C_CYAN,
               "rect": [float(v) for v in GRA_RETRIG_RECT],
               "title": "Retrigger obwiedni w Legato",
               "body": "Oryginalna opcja Retrigger: gdy jest włączona, nakładana nuta w trybie Legato ponownie "
                       "uruchamia atak obwiedni (w trybie Mono atak jest zawsze ponawiany)."})

# strona "Strój": 11 odchyłek stopni I–XI (centy) + root
for _k in range(11):
    _r = TP_ROMANS[_k]
    PARAMS.append({"key": "tp%d" % (_k + 1), "kind": "dial",
                   "long": "Temperament Stopień %s" % _r, "short": "T %s" % _r,
                   "min": -50, "max": 50, "init": 0, "accent": C_CYAN,
                   "cx": TP_DIAL_CX[_k], "cy": 92.0, "fmt": "tct",
                   "title": "Temperament, stopień %s" % _r,
                   "body": "Dostraja stopień %s skali powyżej rootu w centach względem stroju równomiernego. "
                           "Wartości powtarzają się co oktawę; zero oznacza strój równomierny." % _r})

PARAMS.append({"key": "tproot", "kind": "menu",
               "enum": ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"], "offset": 0,
               "long": "Temperament Root", "short": "Root", "min": 0, "max": 11, "init": 0, "accent": C_CYAN,
               "rect": [float(v) for v in TP_ROOT_RECT], "title": "Temperament — root",
               "body": "Wybiera nutę odniesienia (root) skali. Stopnie I–XI liczone są od rootu; zmiana rootu "
                       "transponuje cały temperament do innej tonacji.", "fmt": "enum"})
PARAMS.append({"key": "tpreset", "kind": "menu", "enum": ["—"] + [p[0] for p in TP_PRESETS], "offset": 0,
               "ui_only": True, "long": "Temperament Preset", "short": "Preset stroju",
               "min": 0, "max": len(TP_PRESETS), "init": 0, "accent": C_CYAN,
               "rect": [float(v) for v in TP_PRESET_RECT], "title": "Preset stroju",
               "body": "Wczytuje gotowy strój: równomierny, pitagorejski, średniotonowy 1/4, just intonation, "
                       "Werckmeister III, Kirnberger III lub Maqam Rast. Preset ustawia root = C i 11 odchyłek.",
               "fmt": "enum"})
PARAMS.append({"key": "preset", "kind": "menu", "enum": ["—"] + list(FACTORY_NAMES), "offset": 0,
               "ui_only": True, "long": "Preset fabryczny", "short": "Preset",
               "min": 0, "max": len(FACTORY_NAMES), "init": 0, "accent": C_ORANGE,
               "rect": [float(v) for v in FACTORY_PRESET_RECT], "title": "Preset fabryczny (16)",
               "body": "Wczytuje jeden z 16 fabrycznych presetów oryginału (Morton…Plucked): dzielniki trzech "
                       "banków, Pitch/Rezonans/Pan/Mix kanałów, Nachbar, Aux, wibrato, obwiednię i ekspresję. "
                       "Frequency shifter pozostaje bez zmian.",
               "fmt": "enum"})

# strona "S/R": modulacje Sustain (smod) i Release (rmod) + wybor zrodla (Osmose/Touché/CC/velocity)
PARAMS.append({"key": "smod", "kind": "dial", "long": "Sustain Mod", "short": "S Mod",
               "min": 0, "max": 100, "init": 0, "accent": C_CYAN,
               "cx": SR_DIAL_CX[0], "cy": SR_DIAL_CY, "fmt": "pct",
               "title": "Modulacja Sustain (S Mod)",
               "body": "Ustawia, jak mocno wybrane źródło podnosi poziom Sustain obwiedni. Przy zerze modulacja "
                       "jest wyłączona, a przy stu procentach pełne wychylenie źródła podnosi Sustain do 100%."})
PARAMS.append({"key": "rmod", "kind": "dial", "long": "Release Mod", "short": "R Mod",
               "min": 0, "max": 100, "init": 0, "accent": C_CYAN,
               "cx": SR_DIAL_CX[1], "cy": SR_DIAL_CY, "fmt": "pct",
               "title": "Modulacja Release (R Mod)",
               "body": "Ustawia, jak mocno wybrane źródło wydłuża czas Release obwiedni. Przy zerze modulacja "
                       "jest wyłączona, a przy stu procentach pełne wychylenie źródła wydłuża Release do ośmiu razy."})
PARAMS.append({"key": "smodsrc", "kind": "menu", "enum": list(SR_SOURCES), "offset": 0,
               "long": "Sustain Mod Źródło", "short": "Źr. S Mod",
               "min": 0, "max": len(SR_SOURCES) - 1, "init": 0, "accent": C_CYAN,
               "rect": [float(v) for v in SR_SMODSRC_RECT], "title": "Źródło modulacji Sustain",
               "body": "Wybiera kontroler MIDI dla modulacji Sustain: Osmose Press (MPE) lub Slide (CC74), Velocity, "
                       "Mod Wheel (CC1), Breath (CC2), Foot pedal (CC4), Expression (CC11) albo oś Touché "
                       "(CC16–CC19). Mod Wheel (CC1) jednocześnie przełącza Bank, jak w oryginale.",
               "fmt": "enum"})
PARAMS.append({"key": "rmodsrc", "kind": "menu", "enum": list(SR_SOURCES), "offset": 0,
               "long": "Release Mod Źródło", "short": "Źr. R Mod",
               "min": 0, "max": len(SR_SOURCES) - 1, "init": 0, "accent": C_CYAN,
               "rect": [float(v) for v in SR_RMODSRC_RECT], "title": "Źródło modulacji Release",
               "body": "Wybiera kontroler MIDI dla modulacji Release: Osmose Press (MPE) lub Slide (CC74), Velocity, "
                       "Mod Wheel (CC1), Breath (CC2), Foot pedal (CC4), Expression (CC11) albo oś Touché "
                       "(CC16–CC19). Mod Wheel (CC1) jednocześnie przełącza Bank, jak w oryginale.",
               "fmt": "enum"})

# strona "S/R": oryginalne suwaki ekspresji i bramki (Aftertouch, Modulation -> Sustain; Gate/ADSR Mix)
PARAMS.append({"key": "aftertouch", "kind": "dial", "long": "Aftertouch → Sustain", "short": "Aftertouch",
               "min": 0.0, "max": 10.0, "init": 0.0, "accent": C_CYAN,
               "cx": SR_EXP_CX[0], "cy": SR_EXP_CY, "fmt": "vf1s",
               "title": "Aftertouch (Sustain)",
               "body": "Oryginalny suwak Aftertouch 0…10 V: nacisk (channel pressure / Osmose Press) podnosi poziom "
                       "Sustain obwiedni o Amount × ciśnienie. Zero wyłącza tę ścieżkę."})
PARAMS.append({"key": "modsens", "kind": "dial", "long": "Modulation → Sustain", "short": "Modulacja",
               "min": 0.0, "max": 10.0, "init": 0.0, "accent": C_CYAN,
               "cx": SR_EXP_CX[1], "cy": SR_EXP_CY, "fmt": "vf1s",
               "title": "Modulation (Sustain)",
               "body": "Oryginalny suwak Modulation 0…10 V: kółko modulacji (CC1, także wybór Banku) podnosi poziom "
                       "Sustain o Amount × wartość CC1. Zero wyłącza tę ścieżkę."})
PARAMS.append({"key": "gateadsr", "kind": "dial", "long": "Gate / ADSR Mix", "short": "Gate/ADSR",
               "min": -2.0, "max": 5.0, "init": 3.0, "accent": C_ORANGE,
               "cx": SR_EXP_CX[2], "cy": SR_EXP_CY, "fmt": "vf1s",
               "title": "Gate / ADSR Mix (X-Mix)",
               "body": "Oryginalny suwak GateOrADSRMix −2…+5 V: +5 V to czysta obwiednia ADSR, −2 V przesuwa "
                       "miks w stronę drugiej, bramkowej obwiedni (ADSR#1814: atak 0, podtrzymanie 10, release 0)."})

# Etap 3 (opcjonalne): zewnetrzna modulacja frequency shiftera (strona "S/R"):
# FS Mod (glebokosc 0..1000 Hz dodawana do Shift) + zrodlo (MPE/S/R/CC). Domyslnie 0 = bypass.
PARAMS.append({"key": "fsmod", "kind": "dial", "long": "FS Modulacja zewnętrzna",
               "short": "FS Mod", "min": 0, "max": 1000, "init": 0, "accent": C_SILVER,
               "cx": SR_FSMOD_CX, "cy": SR_EXP_CY, "fmt": "hz_int",
               "title": "Frequency shifter — modulacja zewnętrzna",
               "body": "Ustawia głębokość modulacji zewnętrznej frequency shiftera w hercach (0–1000 Hz). "
                       "Wybrane źródło (MPE, S/R, CC) dodaje się do Shift i LFO; przy zerze modulacja jest "
                       "wyłączona, a domyślny bypass (Mix 0%) pozostaje bez zmian."})
PARAMS.append({"key": "fsmodsrc", "kind": "menu", "enum": list(FS_SOURCES), "offset": 0,
               "long": "FS Mod Źródło", "short": "Źr. FS Mod",
               "min": 0, "max": len(FS_SOURCES) - 1, "init": 0, "accent": C_SILVER,
               "rect": [float(v) for v in SR_FSMODSRC_RECT],
               "title": "Źródło modulacji zewnętrznej FS",
               "body": "Wybiera źródło modulacji zewnętrznej frequency shiftera (dodawanej do Shift): Osmose "
                       "Press lub Slide, Mod Wheel, Breath, Foot pedal, Expression albo osie Touché (CC16–CC19). "
                       "Wyłączony lub FS Mod = 0 zostawia shifter bez zmian.",
               "fmt": "enum"})

# Etap 3: zegar ADSR zsynchronizowany z Live (strona "Gra"), domyslnie Wyl. = zgodnosc v1.1.
# Pozycje menu = indeksy clkdiv w genexpr; drugi element pary to liczba impulsow na beat.
CLK_DIVS = [
    ("Wył.", 0), ("1/4", 1), ("1/8", 2), ("1/16", 4), ("1/32", 8), ("1/64", 16),
]
PARAMS.append({"key": "clkdiv", "kind": "menu", "enum": [c[0] for c in CLK_DIVS], "offset": 0,
               "long": "Zegar ADSR (Live)", "short": "Zegar ADSR",
               "min": 0, "max": len(CLK_DIVS) - 1, "init": 0, "accent": C_CYAN,
               "rect": [float(v) for v in GRA_CLOCK_RECT],
               "title": "Zegar ADSR (retrigger z Live)",
               "body": "Włącza zegar zsynchronizowany z transportem Live, który bramkuje ADSR przez AND z nutą "
                       "(jak BPM Clock V2 → AND Gate → ADSR w oryginale). Pozycje 1/4…1/64 wybierają podział pulsów "
                       "względem beatu (1/4 = jeden puls na ćwierćnutę); Wył. zostawia ADSR tylko pod kontrolą nuty.",
               "fmt": "enum"})

# --- strona "Oscyl" (Etap 1): oscylator per kanal + aux (przebieg, PW, PM Depth) + Phase Mod + Barwa
OSC_NAMES = [
    ("1", "Kanał 1", "K1", 0),
    ("2", "Kanał 2", "K2", 1),
    ("3", "Kanał 3", "K3", 2),
    ("4", "Kanał 4", "K4", 3),
    ("x", "Oscylator pomocniczy", "Aux", 4),
]
for _s, _lng, _sht, _pi in OSC_NAMES:
    _px = OSC_PANEL_X[_pi]
    _acc = [C_ORANGE, C_CYAN, C_NEUTRAL, C_NEUTRAL, C_PINK][_pi]
    _what = "kanału %s" % _s if _s != "x" else "oscylatora pomocniczego"
    PARAMS.append({
        "key": "wave" + _s, "kind": "menu", "enum": list(WAVES), "offset": 0,
        "long": "%s Przebieg" % _lng, "short": "%s Wave" % _sht,
        "min": 0, "max": len(WAVES) - 1, "init": 0, "accent": _acc,
        "rect": [float(_px + 8), OSC_MENU_Y, OSC_MENU_W, 20.0],
        "title": "Przebieg oscylatora: %s" % ("Pomocniczy" if _s == "x" else "Kanał " + _s),
        "body": "Wybiera przebieg %s: Saw (piła rosnąca, domyślna, zgodna z v1.1), Sine (sinus), "
                "Ramp (piła opadająca), Triangle (trójkąt) lub Pulse (impuls o szerokości PW). "
                "Saw, Ramp i Pulse używają polyBLEP, Triangle polyBLAMP." % _what,
        "fmt": "enum",
    })
    PARAMS.append({
        "key": "pw" + _s, "kind": "dial",
        "long": "%s Szerokość impulsu" % _lng, "short": "%s PW" % _sht,
        "min": 0, "max": 100, "init": 50, "accent": _acc,
        "cx": _px + OSC_DIAL_DX[0], "cy": OSC_DIAL_CY, "fmt": "pct",
        "title": "Pulse Width: %s" % ("Pomocniczy" if _s == "x" else "Kanał " + _s),
        "body": "Ustawia wypełnienie (Pulse Width) przebiegu Pulse dla %s: 50%% daje falę kwadratową, "
                "mniejsze wartości zwężają impuls. Działa tylko przy przebiegu Pulse; zmiana jest "
                "wygładzana (8 ms), więc nie powoduje klików." % _what,
    })
    PARAMS.append({
        "key": "pmd" + _s, "kind": "dial",
        "long": "%s Głębokość PM" % _lng, "short": "%s PM Depth" % _sht,
        "min": 0, "max": 100, "init": 0, "accent": _acc,
        "cx": _px + OSC_DIAL_DX[1], "cy": OSC_DIAL_CY, "fmt": "pct",
        "title": "PM Depth: %s" % ("Pomocniczy" if _s == "x" else "Kanał " + _s),
        "body": "Ustawia głębokość modulacji fazy dla %s w procentach: 0%% wyłącza modulację, 100%% daje "
                "maksymalne odchylenie ±0,5 cyklu. Stosunek modulatora do fali wybiera wspólna gałka "
                "Phase Mod; modulacja działa też przy zmianie przebiegu." % _what,
    })

PARAMS.append({"key": "pm", "kind": "dial", "long": "Phase Mod stosunek modulatora", "short": "Phase Mod",
               "min": 0.0, "max": 8.0, "init": 2.0, "accent": C_CYAN,
               "cx": PM_DIAL_CX, "cy": PM_DIAL_CY, "fmt": "ratio",
               "title": "Phase Mod — stosunek modulatora",
               "body": "Ustawia stosunek częstotliwości modulatora fazy do częstotliwości każdego oscylatora "
                       "(0…8×, domyślnie 2,00×; PM w stylu Yamahy). Zero wyłącza modulację, wartości "
                       "niecałkowite dają dźwięki nieharmoniczne, a PM Depth dobiera głębokość w kanale."})
PARAMS.append({"key": "wdrive", "kind": "dial", "long": "WaveShaper Drive", "short": "Drive",
               "min": 0, "max": 100, "init": 20, "accent": C_ORANGE,
               "cx": BARWA_DIAL_CX[0], "cy": R2_CY, "fmt": "pct",
               "title": "WaveShaper — Drive",
               "body": "Miesza sygnał po RJ_Swarf z odzyskaną krzywą WaveShaper (znormalizowaną, zero przy "
                       "zerze, bez DC): 0% to pełne pominięcie, 100% to pełne kształcenie krzywą. Domyślne "
                       "20% dodaje delikatną lampową asymetrię bez podbijania poziomu."})
PARAMS.append({"key": "analog", "kind": "dial", "long": "Charakter analogowy", "short": "Analog",
               "min": 0, "max": 100, "init": 30, "accent": C_ORANGE,
               "cx": BARWA_DIAL_CX[1], "cy": R2_CY, "fmt": "pct",
               "title": "Charakter analogowy (dryf, saturacja)",
               "body": "Ustawia powolny dryf strojenia każdego oscylatora (do ±3,5 centa przy 100%, "
                       "nieskorelowane LFO 0,06–0,15 Hz) oraz delikatną nieparzystą saturację szczytów. "
                       "Domyślne 30% daje żywszy ton przy zachowaniu strojenia i poziomu."})
PARAMS.append({"key": "noise", "kind": "dial", "long": "Szum tła analogowy", "short": "Noise",
               "min": 0, "max": 100, "init": 20, "accent": C_ORANGE,
               "cx": BARWA_DIAL_CX[2], "cy": R2_CY, "fmt": "pct",
               "title": "Szum tła (analogowy)",
               "body": "Dodaje bardzo niski, bezstronny szum tła (biały, zero-średni, niezależny L/P): 100% "
                       "to amplituda 0,001 (ok. −65 dBFS RMS), domyślne 20% to ok. −93 dBFS. Zero całkowicie "
                       "wyłącza szum, nie podnosząc poziomu ani DC."})

# strona (taby) urzadzenia: 0 = Miks, 1 = Filtry, 2 = Gra, 3 = Stroj, 4 = S/R, 5 = Oscyl;
# steruje widocznoscia kontrolek i rysowaniem jsui
PARAMS.append({"key": "page", "kind": "tab", "enum": ["Miks", "Filtry", "Gra", "Strój", "S/R", "Oscyl"], "offset": 0,
               "ui_only": True,
               "long": "Strona", "short": "Strona", "min": 0, "max": 5, "init": 0, "accent": C_CYAN,
               "rect": [float(v) for v in PAGE_TAB_RECT],
               "title": "Strona urządzenia",
               "body": "Przełącza widok urządzenia między stroną Miks (kanały, miks, wibrato, efekty), "
                       "Filtry (częstotliwość, dobroć, Follow/Formant), Gra (tryb gry), Strój (temperament), "
                       "S/R (modulacje Sustain i Release) i Oscyl (przebiegi, PW, PM, barwa).",
               "fmt": "enum"})

# Etap 2 (addytywnie na koncu listy parametrow, po tabie Strona): typ filtra per kanal
# (menu HP->BP / LP / BR / Bypass) w panelu "Typ filtra" na stronie Filtry. Dzieki dopisaniu
# na koncu wszystkie dotychczasowe parametry v1.1 zachowuja kolejnosc/indeksy Live (0..82).
for i in range(4):
    n = str(i + 1)
    acc = [C_ORANGE, C_CYAN, C_NEUTRAL, C_NEUTRAL][i]
    ft_col, ft_row = i % 2, i // 2
    ft_rect = [float(FILTER_TYPE_MENU_X[ft_col]), float(FILTER_TYPE_ROW_Y[ft_row]),
               float(FILTER_TYPE_W), float(FILTER_TYPE_H)]
    PARAMS.append({"key": "ft" + n, "kind": "menu", "enum": list(FILTER_TYPE_ENUM), "offset": 0,
                   "long": "Kanał " + n + " Typ filtra", "short": "K" + n + " Typ",
                   "min": 0, "max": len(FILTER_TYPE_ENUM) - 1, "init": 0, "accent": acc,
                   "rect": ft_rect,
                   "title": "Typ filtra kanału " + n,
                   "body": "Wybiera charakterystykę filtra kanału " + n + ": oryginalne HP → BP "
                           "(górnoprzepustowy, potem pasmowoprzepustowy), LP (dolnoprzepustowy 24 dB/okt), "
                           "BR (wycięcie pasma) albo Bypass (bez filtracji). Zmiana jest wygładzana, a presety "
                           "fabryczne pozostawiają wybrany typ bez zmian.", "fmt": "enum"})

# parametry MIDI / glosow (nie sa kontrolkami Live; trafiaja do gen~ jako param objects)
MIDI_PARAMS = [
    ("v1pitch", 60, 0, 127),
    ("v1vel", 100, 0, 127),
    ("v1gate", 0, 0, 1),
    ("v1trig", 0, 0, 1),
    ("v2pitch", 60, 0, 127),
    ("v2vel", 100, 0, 127),
    ("v2gate", 0, 0, 1),
    ("v2trig", 0, 0, 1),
    ("mbend", 0.0, -1.0, 1.0),   # pitch bend aktywnej nuty (Osmose): -1..1
    ("mpress", 1.0, 0.0, 1.0),   # channel pressure (MPE Press): 0..1 (1 = brak wiadomosci)
    ("mslide", 0.5, 0.0, 1.0),   # CC74 (MPE Slide/Timbre): 0..1 (0.5 = brak wiadomosci)
    # zrodla modulacji S/R (0..1; domyslnie 0 = brak wiadomosci)
    ("mafter", 0.0, 0.0, 1.0),   # channel pressure aktywnej nuty (Aftertouch / Osmose Press)
    ("mcc74", 0.0, 0.0, 1.0),    # CC74 aktywnej nuty (MPE Slide / Timbre)
    ("mcc1", 0.0, 0.0, 1.0),     # CC1 Mod Wheel (jednoczesnie wybor banku)
    ("mcc2", 0.0, 0.0, 1.0),     # CC2 Breath
    ("mcc4", 0.0, 0.0, 1.0),     # CC4 Foot pedal
    ("mcc11", 0.0, 0.0, 1.0),    # CC11 Expression
    ("mcc16", 0.0, 0.0, 1.0),    # Touché dół (oś 1)
    ("mcc17", 0.0, 0.0, 1.0),    # Touché góra (oś 2)
    ("mcc18", 0.0, 0.0, 1.0),    # Touché lewo (oś 3)
    ("mcc19", 0.0, 0.0, 1.0),    # Touché prawo (oś 4)
    # Etap 3: MPE per glos (z poly_voices.js) - neutralne wartosci jak v1.1:
    # bend 0, press 1 (pelny poziom), slide 0.5 (srodek).
    ("v1bend", 0.0, -1.0, 1.0),
    ("v1press", 1.0, 0.0, 1.0),
    ("v1slide", 0.5, 0.0, 1.0),
    ("v2bend", 0.0, -1.0, 1.0),
    ("v2press", 1.0, 0.0, 1.0),
    ("v2slide", 0.5, 0.0, 1.0),
]

# wyjscia js osmose_mpe.js:
#   0..2 = mbend/mpress/mslide (kanal 1 / master / legacy)
#   3..10 = CC1/2/4/11/16..19 (dowolny kanal)
#   11 = "note <pitch> <vel> <kanal>" -> poly_voices.js
#   12 = "mpe <kanal> <bend> <press> <slide>" -> poly_voices.js
#   13/14 = mafter/mcc74 (channel pressure / CC74 aktywnej nuty, dowolny kanal)
OSMOSE_NOTE_OUTLET = 11
OSMOSE_MPE_OUTLET = 12
OSMOSE_OUTLETS = 15
# dodatkowe wyjscia js osmose_mpe.js -> prepend -> gen~ (param, outlet js)
OSMOSE_EXTRA_WIRES = [
    ("mafter", 13), ("mcc74", 14), ("mcc1", 3), ("mcc2", 4), ("mcc4", 5), ("mcc11", 6),
    ("mcc16", 7), ("mcc17", 8), ("mcc18", 9), ("mcc19", 10),
]

BANK_SPEC = [s for s in PARAMS if s["key"] == "bank"][0]


def dial_rect(cx, cy):
    return [float(cx - DIAL // 2), float(cy - DIAL // 2), DIAL, DIAL]


def dial_needlemode(spec):
    """Jawne ustawienie trybu rysowania live.dial (Max 8.6+ / Live 12):
    1 = Unipolar (luk wartosci od minimum do wartosci), 2 = Bipolar (od 12:00 do wartosci).
    Bez tego atrybutu (Automatic) Live 12.4 / Max 9.1.5 rysuje luk wartosci blednie
    (akcent wszędzie poza odcinkiem 12:00-igla). UWAGA: w tym runtime kolor luku
    wartosci to dialcolor, a kolor pozostalej czesci pierscienia to fgdialcolor."""
    return 2 if spec["min"] < 0 < spec["max"] else 1


def gen_param_spec(spec):
    """(key, default, min, max) dla parametru w gen~."""
    if spec.get("offset"):
        return (spec["key"], spec["init"] + spec["offset"], spec["min"] + spec["offset"], spec["max"] + spec["offset"])
    return (spec["key"], spec["init"], spec["min"], spec["max"])


class Patcher:
    def __init__(self):
        self.boxes = []
        self.lines = []
        self.n = 0
        self.named = {}

    def _id(self):
        self.n += 1
        return "obj-%d" % self.n

    def add_box(self, box):
        box.setdefault("id", self._id())
        self.boxes.append({"box": box})
        if box.get("id"):
            self.named[box["id"]] = box
        return box["id"]

    def connect(self, src, outlet, dst, inlet):
        self.lines.append({"patchline": {"destination": [dst, inlet], "source": [src, outlet]}})

    def newobj(self, text, rect, numinlets=1, numoutlets=1, outlettype=None, fid=None):
        b = {
            "id": fid or self._id(),
            "maxclass": "newobj",
            "numinlets": numinlets,
            "numoutlets": numoutlets,
            "outlettype": outlettype if outlettype is not None else [""] * numoutlets,
            "patching_rect": [float(v) for v in rect],
            "text": text,
        }
        self.add_box(b)
        return b["id"]

    def message(self, text, rect, fid=None):
        b = {"id": fid or self._id(), "maxclass": "message", "text": text, "numinlets": 1, "numoutlets": 1,
             "outlettype": [""], "patching_rect": [float(v) for v in rect]}
        return self.add_box(b)

    def jsui(self, filename, patching_rect, presentation_rect):
        b = {
            "background": 1,
            "border": 0,
            "filename": filename,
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
        return self.add_box(b)

    def _valof(self, spec, order, ptype, enum=None):
        v = {
            "parameter_initial": [spec["init"]],
            "parameter_initial_enable": 1,
            "parameter_longname": spec["long"],
            "parameter_modmode": 0,
            "parameter_mmin": spec["min"],
            "parameter_mmax": spec["max"],
            "parameter_order": order,
            "parameter_shortname": spec["short"],
            "parameter_type": ptype,
            "parameter_unitstyle": 0,
        }
        if enum is not None:
            v["parameter_enum"] = list(enum)
        return v

    def live_dial(self, spec, order):
        did = self._id()
        col = 30.0 + (order % 15) * 58.0
        row = 300.0 + (order // 15) * 62.0
        b = {
            "appearance": 0,
            "showname": 0,
            "shownumber": 0,
            "annotation_name": spec["title"],
            "annotation": spec["body"],
            "id": did,
            "maxclass": "live.dial",
            "numinlets": 1,
            "numoutlets": 2,
            "outlettype": ["", "float"],
            "parameter_enable": 1,
            "patching_rect": [col, row, 44.0, 44.0],
            "presentation": 1,
            "presentation_rect": dial_rect(spec["cx"], spec["cy"]),
            "saved_attribute_attributes": {
                "tricolor": {"expression": ""},
                "valueof": self._valof(spec, order, 0),
            },
            # Live 12.4 / Max 9.1: dialcolor to kolor luku wartosci (od min dla Unipolar,
            # od 12:00 dla Bipolar do igly), a fgdialcolor to reszta pierscienia.
            "activedialcolor": list(spec["accent"]),
            "activefgdialcolor": list(C_RING),
            "activeneedlecolor": list(C_NEEDLE),
            "dialcolor": list(spec["accent"]),
            "fgdialcolor": list(C_RING),
            "needlecolor": list(C_NEEDLE),
            "needlemode": dial_needlemode(spec),
            "textcolor": list(C_TEXT),
            "bordercolor": list(C_RING),
            "triangle": 1,
            "tricolor": [0.0, 0.0, 0.0, 0.0],
            "varname": spec["key"],
        }
        self.add_box(b)
        return did

    def live_menu(self, spec, order):
        mid = self._id()
        col = 30.0 + (order % 10) * 80.0
        row = 560.0 + (order // 10) * 40.0
        b = {
            "appearance": 0,
            "fontname": "Ableton Sans Small",
            "fontsize": 10.0,
            "annotation_name": spec["title"],
            "annotation": spec["body"],
            "id": mid,
            "maxclass": "live.menu",
            "numinlets": 1,
            "numoutlets": 3,
            "outlettype": ["", "", "float"],
            "parameter_enable": 1,
            "patching_rect": [col, row, 60.0, 20.0],
            "presentation": 1,
            "presentation_rect": [float(v) for v in spec["rect"]],
            "bgcolor": list(C_MENU_BG),
            "activebgcolor": list(C_MENU_BG),
            "bordercolor": list(C_MENU_EDGE),
            "focusbordercolor": list(spec["accent"]),
            "textcolor": list(C_TEXT),
            "tricolor": list(spec["accent"]),
            "hltcolor": list(spec["accent"]),
            "hlttextcolor": list(C_DARK),
            "saved_attribute_attributes": {
                "tricolor": {"expression": ""},
                "valueof": self._valof(spec, order, 2, spec["enum"]),
            },
            "varname": spec["key"],
        }
        self.add_box(b)
        return mid

    def live_toggle(self, spec, order):
        tid = self._id()
        col = 30.0 + (order % 15) * 58.0
        row = 830.0 + (order // 15) * 32.0
        b = {
            "annotation_name": spec["title"],
            "annotation": spec["body"],
            "id": tid,
            "maxclass": "live.toggle",
            "numinlets": 1,
            "numoutlets": 1,
            "outlettype": ["int"],
            "parameter_enable": 1,
            "patching_rect": [col, row, 22.0, 22.0],
            "presentation": 1,
            "presentation_rect": [float(v) for v in spec["rect"]],
            "bgcolor": [0.165, 0.165, 0.165, 1.0],
            "activebgcolor": [0.165, 0.165, 0.165, 1.0],
            "bgoncolor": list(spec["accent"]),
            "activebgoncolor": list(spec["accent"]),
            "bordercolor": list(C_MENU_EDGE),
            "focusbordercolor": list(spec["accent"]),
            "textcolor": list(C_TEXT),
            "rounded": 2.0,
            "saved_attribute_attributes": {
                "valueof": self._valof(spec, order, 2, ["off", "on"]),
            },
            "varname": spec["key"],
        }
        self.add_box(b)
        return tid

    def live_tab(self, spec, order):
        tid = self._id()
        col = 1180.0
        row = 560.0
        b = {
            "annotation_name": spec["title"],
            "annotation": spec["body"],
            "id": tid,
            "maxclass": "live.tab",
            "numinlets": 1,
            "numoutlets": 3,
            "outlettype": ["", "", "float"],
            "parameter_enable": 1,
            "patching_rect": [col, row, 160.0, 24.0],
            "presentation": 1,
            "presentation_rect": [float(v) for v in spec["rect"]],
            "fontname": "Ableton Sans Small",
            "fontsize": 9.0,
            "bgcolor": list(C_MENU_BG),
            "activebgcolor": list(C_MENU_BG),
            "bgoncolor": [0.267, 0.267, 0.267, 1.0],
            "activebgoncolor": [0.267, 0.267, 0.267, 1.0],
            "bordercolor": list(C_MENU_EDGE),
            "focusbordercolor": list(spec["accent"]),
            "textcolor": list(C_TEXT),
            "textoncolor": list(C_TEXT),
            "rounded": 2.0,
            "mode": 0,
            "multiline": 0,
            "num_lines_patching": 1,
            "num_lines_presentation": 1,
            "spacing_x": 2.0,
            "spacing_y": 2.0,
            "saved_attribute_attributes": {
                "valueof": self._valof(spec, order, 2, spec["enum"]),
            },
            "varname": spec["key"],
        }
        self.add_box(b)
        return tid


def build_gen_patcher():
    code = GEN_FILE.read_text(encoding="utf-8")
    boxes = []

    boxes.append({"box": {
        "id": "obj-codebox", "maxclass": "codebox", "numinlets": 2, "numoutlets": 2,
        "outlettype": ["", ""], "patching_rect": [60.0, 80.0, 700.0, 720.0],
        "fontface": 0, "fontname": "<Monospaced>", "fontsize": 12.0, "code": code,
    }})
    boxes.append({"box": {"id": "obj-in1", "maxclass": "newobj", "text": "in 1", "numinlets": 0,
                          "numoutlets": 1, "outlettype": [""], "patching_rect": [20.0, 40.0, 40.0, 22.0]}})
    boxes.append({"box": {"id": "obj-in2", "maxclass": "newobj", "text": "in 2", "numinlets": 0,
                          "numoutlets": 1, "outlettype": [""], "patching_rect": [20.0, 64.0, 40.0, 22.0]}})
    boxes.append({"box": {"id": "obj-out1", "maxclass": "newobj", "text": "out 1", "numinlets": 1,
                          "numoutlets": 0, "outlettype": [], "patching_rect": [100.0, 840.0, 44.0, 22.0]}})
    boxes.append({"box": {"id": "obj-out2", "maxclass": "newobj", "text": "out 2", "numinlets": 1,
                          "numoutlets": 0, "outlettype": [], "patching_rect": [160.0, 840.0, 44.0, 22.0]}})

    lines = [
        {"patchline": {"source": ["obj-in1", 0], "destination": ["obj-codebox", 0]}},
        {"patchline": {"source": ["obj-in2", 0], "destination": ["obj-codebox", 1]}},
        {"patchline": {"source": ["obj-codebox", 0], "destination": ["obj-out1", 0]}},
        {"patchline": {"source": ["obj-codebox", 1], "destination": ["obj-out2", 0]}},
    ]

    allp = [gen_param_spec(s) for s in PARAMS if not s.get("ui_only")] + MIDI_PARAMS
    for i, (key, default, mn, mx) in enumerate(allp):
        pid = "obj-param-" + key
        boxes.append({"box": {
            "id": pid, "maxclass": "newobj",
            "text": "param %s @default %s @min %s @max %s" % (key, default, mn, mx),
            "numinlets": 0, "numoutlets": 1, "outlettype": [""],
            "patching_rect": [60.0 + (i % 6) * 150.0, 10.0 + (i // 6) * 24.0, 140.0, 22.0],
        }})

    return {
        "fileversion": 1,
        "appversion": {"major": 9, "minor": 1, "revision": 4, "architecture": "x64", "modernui": 1},
        "classnamespace": "dsp.gen",
        "rect": [100.0, 100.0, 860.0, 920.0],
        "boxes": boxes,
        "lines": lines,
    }


def build() -> dict:
    p = Patcher()
    # 1) tlo: jsui jako PIERWSZY box z background=1 i ignoreclick=1
    disp = p.jsui("remixturtrautonium_ui.js", [40.0, 180.0, WIDTH, HEIGHT], [0.0, 0.0, WIDTH, HEIGHT])

    # 2) gen~ z wbudowanym patcherem gen (codebox + param objects)
    gen_id = p.add_box({
        "id": "gen_obj", "maxclass": "newobj", "text": "gen~",
        "numinlets": 2, "numoutlets": 2, "outlettype": ["signal", "signal"],
        "patching_rect": [380.0, 60.0, 120.0, 22.0],
        "patcher": build_gen_patcher(),
    })
    # 2b) synchronizacja z transportem Live: plugphasor~ (faza beatu 0..1) -> gen~ in 2
    phasor_id = p.newobj("plugphasor~", [520.0, 60.0, 90.0, 22.0], 0, 1, ["signal"], "plugphasor_obj")
    p.connect(phasor_id, 0, gen_id, 1)
    # 3) wyjscie audio do Live
    plugout = p.newobj("plugout~", [600.0, 200.0, 70.0, 22.0], 2, 2, ["signal", "signal"], "plugout_obj")
    p.connect(gen_id, 0, plugout, 0)
    p.connect(gen_id, 1, plugout, 1)

    # 4) MIDI: midiin -> midiparse @hires 1 (nuty + CC1); midiin -> js osmose_mpe.js (MPE)
    midiin = p.newobj("midiin", [40.0, 40.0, 70.0, 22.0], 0, 1, [""], "midiin_obj")
    midiparse = p.newobj("midiparse @hires 1", [40.0, 80.0, 120.0, 22.0], 1, 8, [""] * 8, "midiparse_obj")
    p.connect(midiin, 0, midiparse, 0)
    # midiparse (Max 9): outlet 0 = note-on/off (pitch, velocity), outlet 2 = control (controller, value)

    # Osmose / MPE + kontrolery: surowe bajty z midiin -> js osmose_mpe.js z filtrem aktywnego kanalu.
    # Wyjscia js: 0 = bend aktywnej nuty, 1 = channel pressure (mpress i mafter), 2 = CC74 (mslide i mcc74),
    # 3..10 = CC1/CC2/CC4/CC11/CC16..CC19 (Mod Wheel, Breath, Foot, Expression, osie Touché).
    assert OSMOSE_JS.exists(), "missing osmose_mpe.js next to the device"
    osmose_js = p.newobj("js osmose_mpe.js", [190.0, 40.0, 120.0, 22.0], 1, OSMOSE_OUTLETS,
                         [""] * OSMOSE_OUTLETS, "osmose_js")
    p.connect(midiin, 0, osmose_js, 0)
    bend_pre = p.newobj("prepend mbend", [190.0, 70.0, 110.0, 22.0], 1, 1, [""], "prepend_mbend")
    p.connect(osmose_js, 0, bend_pre, 0)
    p.connect(bend_pre, 0, gen_id, 0)
    press_pre = p.newobj("prepend mpress", [190.0, 100.0, 110.0, 22.0], 1, 1, [""], "prepend_mpress")
    p.connect(osmose_js, 1, press_pre, 0)
    p.connect(press_pre, 0, gen_id, 0)
    slide_pre = p.newobj("prepend mslide", [190.0, 130.0, 110.0, 22.0], 1, 1, [""], "prepend_mslide")
    p.connect(osmose_js, 2, slide_pre, 0)
    p.connect(slide_pre, 0, gen_id, 0)
    for wi, (wkey, wout) in enumerate(OSMOSE_EXTRA_WIRES):
        wpre = p.newobj("prepend " + wkey, [330.0, 40.0 + wi * 26.0, 110.0, 22.0], 1, 1, [""], "prepend_" + wkey)
        p.connect(osmose_js, wout, wpre, 0)
        p.connect(wpre, 0, gen_id, 0)

    # 2 glosy + legato/mono + MPE per glos:
    # osmose_mpe.js outlet 11 ("note p v ch") i outlet 12 ("mpe ch bend press slide") -> js poly_voices.js
    # -> gen~ ("v1pitch N", "v1gate 1", "v1bend X", "v1press X", "v1slide X", ...)
    assert POLY_JS.exists(), "missing poly_voices.js next to the device"
    poly_js = p.newobj("js poly_voices.js", [40.0, 120.0, 120.0, 22.0], 1, 2, ["", ""], "poly_js")
    p.connect(osmose_js, OSMOSE_NOTE_OUTLET, poly_js, 0)
    p.connect(osmose_js, OSMOSE_MPE_OUTLET, poly_js, 0)
    p.connect(poly_js, 0, gen_id, 0)
    p.connect(poly_js, 1, disp, 0)

    # 5) live.thisdevice -> bang wszystkich kontroli (wysyla aktualne wartosci po wczytaniu)
    thisdev = p.newobj("live.thisdevice", [640.0, 20.0, 110.0, 22.0], 0, 3, ["bang", "int", "int"], "thisdev_obj")

    # 6) kontrolki: 70 live.dial + 37 live.menu + 1 live.toggle + 1 live.tab (kolejnosc = kolejnosc parametrow Live)
    bank_id = None
    preset_id = None
    dial_ids = {}
    ctrl_ids = {}
    thispatcher = p.newobj("thispatcher", [1180.0, 700.0, 90.0, 22.0], 1, 1, [""], "thispatcher_obj")

    # menu presetow (Preset fabryczny / Preset stroju / Wibrato preset):
    # - wybor uzytkownika zapisuje sie w parametrze (menu pokazuje nazwe wybranego presetu);
    # - wyjscie menu przechodzi przez gate 1 0 (zamknieta), otwierana przez thisdevice -> delay 100,
    #   wiec wartosc odtworzona przez Live przy wczytaniu projektu nie odpala presetu i nie nadpisuje
    #   zapisanych wartosci parametrow.
    preset_gates = []

    def action_menu_wire(ctrl_id, sel_id, key):
        # w Max gate: LEWY inlet = numer otwartego wyjscia (sterowanie), PRAWY inlet = przepuszczane dane
        gate = p.newobj("gate 1 0", [1090.0, 600.0, 50.0, 22.0], 2, 1, [""], "preset_gate_" + key)
        p.connect(ctrl_id, 0, gate, 1)
        p.connect(gate, 0, sel_id, 0)
        preset_gates.append(gate)

    pending_tab = None
    for order, spec in enumerate(PARAMS):
        if spec["kind"] == "dial":
            cid = p.live_dial(spec, order)
            dial_ids[spec["key"]] = cid
            ctrl_ids[spec["key"]] = cid
            pre = p.newobj("prepend " + spec["key"], [30.0 + (order % 15) * 58.0, 700.0 + (order // 15) * 30.0, 100.0, 22.0],
                           1, 1, [""])
            # live.dial: lewy outlet (0) = wartosc w jednostkach parametru
            p.connect(cid, 0, pre, 0)
            p.connect(pre, 0, gen_id, 0)
            p.connect(pre, 0, disp, 0)
        elif spec["kind"] == "toggle":
            cid = p.live_toggle(spec, order)
            ctrl_ids[spec["key"]] = cid
            pre = p.newobj("prepend " + spec["key"], [30.0 + (order % 15) * 58.0, 700.0 + (order // 15) * 30.0, 100.0, 22.0],
                           1, 1, [""])
            p.connect(cid, 0, pre, 0)
            if spec["key"] == "retrig":
                # Retrigger -> js poly_voices.js (tylko Legato; Mono zawsze ponawia atak)
                p.connect(pre, 0, poly_js, 0)
            else:
                p.connect(pre, 0, gen_id, 0)
                p.connect(pre, 0, disp, 0)
            # live.toggle: bang PRZELACZA stan, wiec zamiast banga wysylamy "outputvalue"
            ov = p.message("outputvalue", [30.0 + (order % 15) * 58.0, 790.0 + (order // 15) * 30.0, 70.0, 22.0],
                           fid="toggle_ov_" + spec["key"])
            p.connect(thisdev, 0, ov, 0)
            p.connect(ov, 0, cid, 0)
            continue
        elif spec["kind"] == "tab":
            # Tab "Strona" jest tworzony po wszystkich kontrolkach (pending_tab), zeby script
            # show/hide obejmowal takze menu ft1..ft4 i wszystkie kontrolki dodane w Etapach 1/3.
            pending_tab = (order, spec)
            continue
        else:
            cid = p.live_menu(spec, order)
            ctrl_ids[spec["key"]] = cid
            if spec["key"] == "playmode":
                # Tryb gry -> js poly_voices.js (playmode 0/1/2)
                pre_mode = p.newobj("prepend playmode", [700.0, 520.0, 110.0, 22.0], 1, 1, [""], "prepend_playmode")
                p.connect(cid, 0, pre_mode, 0)
                p.connect(pre_mode, 0, poly_js, 0)
                p.connect(thisdev, 0, cid, 0)
                continue
            if spec["key"] == "monoprio":
                # Priorytet mono -> js poly_voices.js (0 Off, 1 Low, 2 High, 3 Last)
                pre_prio = p.newobj("prepend monoprio", [700.0, 548.0, 110.0, 22.0], 1, 1, [""], "prepend_monoprio")
                p.connect(cid, 0, pre_prio, 0)
                p.connect(pre_prio, 0, poly_js, 0)
                p.connect(thisdev, 0, cid, 0)
                continue
            if spec["key"] == "preset":
                # Preset fabryczny: podlaczenie komunikatow po zbudowaniu wszystkich kontrolek (na koncu build())
                preset_id = cid
                continue
            if spec["key"] == "tpreset":
                # Preset stroju -> select (1..7) -> komunikaty do menu Root i 11 gale k temperamenu
                sel = p.newobj("select 1 2 3 4 5 6 7", [560.0, 500.0, 130.0, 22.0], 1, 7, [""] * 7, "tpreset_select")
                for idx, (pname, proot, pvals) in enumerate(TP_PRESETS):
                    mroot = "tpreset_msg_root_%d" % idx
                    p.message(str(proot), [560.0, 530.0 + idx * 24.0, 50.0, 22.0], fid=mroot)
                    p.connect(sel, idx, mroot, 0)
                    p.connect(mroot, 0, ctrl_ids["tproot"], 0)
                    for j, val in enumerate(pvals):
                        tkey = "tp%d" % (j + 1)
                        mid = "tpreset_msg_%s_%d" % (tkey, idx)
                        p.message(str(val), [620.0 + j * 46.0, 530.0 + idx * 24.0, 44.0, 22.0], fid=mid)
                        p.connect(sel, idx, mid, 0)
                        p.connect(mid, 0, dial_ids[tkey], 0)
                action_menu_wire(cid, sel, "tpreset")
                continue
            if spec.get("ui_only"):
                # Preset wibrata I/II/III: menu ustawia 4 galki wibrata (float na inlet live.dial).
                # Nie podpinamy do gen~; wyjscie menu idzie przez bramke otwierana po wczytaniu projektu,
                # zeby odtworzenie zapisanego parametru nie nadpisalo zapisanych gale k wibrata.
                sel = p.newobj("select 1 2 3", [700.0, 560.0, 90.0, 22.0], 1, 3, ["", "", ""], "vibsel_select")
                vkeys = ("vibrato", "vbrate", "vbatk", "vbrel")
                for idx, vals in enumerate(VIB_PRESETS):
                    for j, (vkey, val) in enumerate(zip(vkeys, vals)):
                        mid = "vibsel_msg_%s_%d" % (vkey, idx)
                        p.message(str(val), [700.0 + j * 60.0, 600.0 + idx * 28.0, 50.0, 22.0], fid=mid)
                        p.connect(sel, idx, mid, 0)
                        p.connect(mid, 0, dial_ids[vkey], 0)
                action_menu_wire(cid, sel, "vibsel")
                continue
            if spec["key"] == "bank":
                bank_id = cid
            pre = p.newobj("prepend " + spec["key"], [30.0 + (order % 15) * 58.0, 760.0 + (order // 15) * 30.0, 100.0, 22.0],
                           1, 1, [""])
            if spec.get("offset"):
                # live.menu zwraca indeks 0..19; dzielnik = indeks + 1
                off = p.newobj("+ %d" % spec["offset"], [30.0 + (order % 15) * 58.0, 790.0, 40.0, 22.0], 1, 1, [""])
                p.connect(cid, 0, off, 0)
                p.connect(off, 0, pre, 0)
                p.connect(pre, 0, gen_id, 0)
            else:
                p.connect(cid, 0, pre, 0)
                p.connect(pre, 0, gen_id, 0)
                p.connect(pre, 0, disp, 0)
        p.connect(thisdev, 0, cid, 0)

    # 6a) Tab "Strona" (live.tab): tworzony po wszystkich kontrolkach, zeby script show/hide
    # obejmowal takze menu ft1..ft4 dopisane na koncu PARAMS.
    assert pending_tab is not None
    tab_order, tab_spec = pending_tab
    cid = p.live_tab(tab_spec, tab_order)
    ctrl_ids[tab_spec["key"]] = cid
    # taby -> jsui ("page N") i -> thispatcher (script show/hide kontrolek strony)
    pre_page = p.newobj("prepend page", [1180.0, 620.0, 80.0, 22.0], 1, 1, [""], "prepend_page")
    p.connect(cid, 0, pre_page, 0)
    p.connect(pre_page, 0, disp, 0)
    sel = p.newobj("select 0 1 2 3 4 5", [1180.0, 650.0, 80.0, 22.0], 1, 6, [""] * 6, "page_select")
    p.connect(cid, 0, sel, 0)
    for pidx in range(6):
        for k in ctrl_ids:
            if k == "page":
                continue
            want = page_visible(pidx, k)
            fid = "page_msg_%d_%s" % (pidx, k)
            p.message(("script show " if want else "script hide ") + k,
                      [820.0 + pidx * 140.0, 560.0 + (list(ctrl_ids).index(k) % 30) * 22.0, 130.0, 22.0], fid=fid)
            p.connect(sel, pidx, fid, 0)
            p.connect(fid, 0, "thispatcher_obj", 0)
    # bang przy wczytaniu ustawia widocznosc aktywnej strony
    p.connect(thisdev, 0, cid, 0)

    # 6b) Preset fabryczny (16 pierwszych presetow oryginalu): select 1..16 -> komunikaty -> kontrolki
    assert preset_id is not None
    npre = len(FACTORY_PRESETS)
    psel = p.newobj("select " + " ".join(str(i) for i in range(1, npre + 1)),
                    [560.0, 300.0, 160.0, 22.0], 1, npre, [""] * npre, "preset_select")
    for idx, pd in enumerate(FACTORY_PRESETS):
        for ki, (key, val) in enumerate(pd.items()):
            if key == "name":
                continue
            assert key in ctrl_ids, "preset key %s has no control" % key
            mid = "preset_msg_%d_%s" % (idx, key)
            p.message(str(val), [560.0 + (idx % 4) * 150.0, 340.0 + ki * 20.0 + (idx // 4) * 90.0, 46.0, 22.0], fid=mid)
            p.connect(psel, idx, mid, 0)
            p.connect(mid, 0, ctrl_ids[key], 0)
            if key in ("playmode", "monoprio"):
                # dodatkowo bezposrednio do js poly_voices.js (niezaleznie od bagna live.menu)
                p.connect(mid, 0, "prepend_" + key, 0)
    action_menu_wire(preset_id, psel, "preset")

    # 6c) menu presetow jako AKCJA: wraca do neutralnego 0 ("—"), a jego wyjscie do selektora
    # przechodzi przez bramke otwierana dopiero po wczytaniu projektu (thisdevice -> delay -> gate).
    # Bez tego Live przy wczytaniu setu odtwarza wartosc live.menu, select odpala komunikaty
    # presetu i nadpisuje kontrolki wartosciami presetu (np. Morton), mimo ze w projekcie
    # zapisane sa inne wartosci parametrow.
    assert len(preset_gates) == 3, "expected 3 preset action menus"
    gate_delay = p.newobj("delay 100", [1180.0, 740.0, 70.0, 22.0], 1, 1, [""], "preset_gate_delay")
    gate_open = p.message("1", [1180.0, 765.0, 30.0, 22.0], fid="preset_gate_open")
    p.connect(thisdev, 0, gate_delay, 0)
    p.connect(gate_delay, 0, gate_open, 0)
    for gid in preset_gates:
        # otwarcie bramki: numer wyjscia 1 na LEWY inlet (gate: lewy = sterowanie, prawy = dane)
        p.connect(gate_open, 0, gid, 0)

    # 7) kolko modulacji (CC1) wybiera bank: midiparse outlet 2 = [controller, value]
    #    route 1 -> wartosc -> expr int(value / 42.6667) -> live.menu Bank (int 0..2)
    ctl_route = p.newobj("route 1", [470.0, 80.0, 60.0, 22.0], 1, 2, ["", ""], "ctl_route")
    p.connect(midiparse, 2, ctl_route, 0)
    cc_expr = p.newobj("expr int($f1 / 42.6667)", [470.0, 120.0, 140.0, 22.0], 1, 1, ["int"], "cc_expr")
    p.connect(ctl_route, 0, cc_expr, 0)
    assert bank_id is not None
    p.connect(cc_expr, 0, bank_id, 0)

    patcher = {
        "fileversion": 1,
        "appversion": {"major": 9, "minor": 1, "revision": 4, "architecture": "x64", "modernui": 1},
        "rect": [40.0, 60.0, 1320.0, 920.0],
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
        "description": "ReMixturTrautonium - reimplementacja Neumixturtrautonium (subharmonic synthesis, 3 banks of dividers via CC1, Nachbar tuning of channel 4, per-channel oscillators: Saw/Sine/Ramp/Triangle/Pulse with polyBLEP/polyBLAMP, Pulse Width, Phase Mod + PM Depth, analog drift/saturation/noise, normalized WaveShaper with Drive, 2x oversampled nonlinear SVF resonators HP->BP/LP/BR/Bypass, ADSR, S/R modulations, MPE per voice, Live clock ADSR, external FS modulation, SSB frequency shifter) w Max for Live",
        "digest": "",
        "tags": "",
        "style": "",
        "subpatcher_template": "",
        "title": "ReMixturTrautonium",
        # "Patch supports MPE" w Inspectorze Max for Live: bez tego Live nie
        # przekazuje do midiin/MPE per-nutowego pitch bendu (ani CC74).
        "is_mpe": 1,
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
    header = b"ampf" + b"\x04\x00\x00\x00" + b"iiii" + b"meta" + b"\x04\x00\x00\x00" + b"\x00\x00\x00\x00" + b"ptch"
    return header + struct.pack("<I", len(payload)) + payload


def validate(patcher: dict) -> None:
    boxes = [bx["box"] for bx in patcher["boxes"]]
    ids = [b.get("id") for b in boxes]
    assert len(ids) == len(set(ids)), "duplicate box ids"
    by_id = {b["id"]: b for b in boxes}

    for line in patcher["lines"]:
        pl = line["patchline"]
        src_id, src_out = pl["source"]
        dst_id, dst_in = pl["destination"]
        assert src_id in by_id and dst_id in by_id, "patchline to missing box: %r" % (pl,)
        src, dst = by_id[src_id], by_id[dst_id]
        assert 0 <= int(src_out) < int(src.get("numoutlets", 0)), "bad outlet: %r" % (pl,)
        assert 0 <= int(dst_in) < int(dst.get("numinlets", 0)), "bad inlet: %r" % (pl,)

    visible = [b for b in boxes if b.get("presentation") == 1]
    first = visible[0]
    assert first.get("maxclass") == "jsui" and first.get("background") == 1 and first.get("ignoreclick") == 1
    assert first.get("filename") == "remixturtrautonium_ui.js"
    assert first.get("presentation_rect") == [0.0, 0.0, float(WIDTH), float(HEIGHT)]
    for b in visible:
        r = b.get("presentation_rect", [0, 0, 0, 0])
        assert r[0] >= 0 and r[1] >= 0 and r[0] + r[2] <= WIDTH + 0.001 and r[1] + r[3] <= HEIGHT + 0.001, \
            "visible box outside %dx%d: %s %r" % (WIDTH, HEIGHT, b.get("id"), r)

    CONTROL_CLASSES = ("live.dial", "live.menu", "live.toggle", "live.tab")
    controls = [b for b in visible if b.get("maxclass") in CONTROL_CLASSES]
    dials = [b for b in controls if b.get("maxclass") == "live.dial"]
    menus = [b for b in controls if b.get("maxclass") == "live.menu"]
    toggles = [b for b in controls if b.get("maxclass") == "live.toggle"]
    tabs = [b for b in controls if b.get("maxclass") == "live.tab"]
    assert len(dials) == 70 and len(menus) == 37 and len(toggles) == 1 and len(tabs) == 1, \
        "expected 70 dials + 37 menus + 1 toggle + 1 tab, got %d + %d + %d + %d" % (len(dials), len(menus), len(toggles), len(tabs))
    assert len(controls) == len(PARAMS) == 109

    longs, shorts = set(), set()
    for b in controls:
        label = b.get("varname") or b.get("id")
        assert b.get("hint") is None, "popup hint not allowed on %s" % label
        t = b.get("annotation_name") or ""
        body = b.get("annotation") or ""
        assert 2 <= len(t) <= 48 and not t.rstrip().endswith((":", ".")), "bad annotation_name %r" % t
        assert 20 <= len(body) <= 300 and body.rstrip().endswith(".") and "\n" not in body, "bad annotation on %s" % label
        vo = b["saved_attribute_attributes"]["valueof"]
        assert vo["parameter_longname"] and len(vo["parameter_longname"]) <= 64
        assert vo["parameter_shortname"]
        longs.add(vo["parameter_longname"]); shorts.add(vo["parameter_shortname"])
        mc = b["maxclass"]
        if mc == "live.dial":
            assert b.get("appearance") == 0 and b.get("showname") == 0 and b.get("shownumber") == 0
            assert b.get("activedialcolor") and b.get("activefgdialcolor") and b.get("activeneedlecolor")
            assert vo.get("parameter_type") == 0, "float dials must use parameter_type 0"
            want_mode = 2 if vo["parameter_mmin"] < 0 < vo["parameter_mmax"] else 1
            assert b.get("needlemode") == want_mode, \
                "dial %s must set needlemode=%d (got %r)" % (label, want_mode, b.get("needlemode"))
            dial_spec = [s for s in PARAMS if s.get("key") == label][0]
            assert b.get("dialcolor") == list(dial_spec["accent"]) and b.get("activefgdialcolor") == list(C_RING), \
                "dial %s: dialcolor must be the value-arc accent, fgdialcolor the ring track" % label
        elif mc == "live.toggle":
            for k in ("bgcolor", "activebgcolor", "bgoncolor", "activebgoncolor", "bordercolor", "focusbordercolor"):
                assert b.get(k), "toggle %s missing %s" % (label, k)
            assert vo.get("parameter_type") == 2 and vo.get("parameter_enum") == ["off", "on"]
            assert vo["parameter_mmin"] == 0 and vo["parameter_mmax"] == 1
        elif mc == "live.tab":
            for k in ("bgcolor", "activebgcolor", "bgoncolor", "activebgoncolor", "bordercolor",
                      "focusbordercolor", "textcolor", "textoncolor"):
                assert b.get(k), "tab %s missing %s" % (label, k)
            assert b.get("fontname") == "Ableton Sans Small"
            assert vo.get("parameter_type") == 2 and vo.get("parameter_enum") == ["Miks", "Filtry", "Gra", "Strój", "S/R", "Oscyl"]
            assert vo["parameter_mmin"] == 0 and vo["parameter_mmax"] == 5
        else:
            for k in ("bgcolor", "activebgcolor", "bordercolor", "focusbordercolor", "textcolor",
                      "tricolor", "hltcolor", "hlttextcolor"):
                assert b.get(k), "menu %s missing %s" % (label, k)
            assert b.get("fontname") == "Ableton Sans Small"
            assert vo.get("parameter_type") == 2 and vo.get("parameter_enum")
            assert vo["parameter_mmin"] == 0 and vo["parameter_mmax"] == len(vo["parameter_enum"]) - 1
            assert 0 <= vo["parameter_initial"][0] <= vo["parameter_mmax"]
    assert len(longs) == len(PARAMS) and len(shorts) == len(PARAMS), "long/short names must be unique"
    orders = sorted(b["saved_attribute_attributes"]["valueof"]["parameter_order"] for b in controls)
    assert orders == list(range(len(PARAMS))), "parameter order broken"

    # gen~ subpatcher sanity
    gen = by_id["gen_obj"]
    sp = gen["patcher"]
    codebox = [b["box"] for b in sp["boxes"] if b["box"].get("maxclass") == "codebox"][0]
    assert "Param " not in codebox["code"]
    active_params = [s for s in PARAMS if not s.get("ui_only")]
    for spec in active_params + [{"key": k} for k, _, _, _ in MIDI_PARAMS]:
        assert re.search(r"\b%s\b" % re.escape(spec["key"]), codebox["code"]), \
            "param %s not used in genexpr" % spec["key"]
    pobj = {b["box"]["id"] for b in sp["boxes"] if str(b["box"].get("text", "")).startswith("param ")}
    for spec in active_params:
        assert ("obj-param-" + spec["key"]) in pobj, "missing gen param for %s" % spec["key"]
    assert "obj-param-bank" in pobj and "obj-param-v1gate" in pobj and "obj-param-v2gate" in pobj
    for ui_only_key in [s["key"] for s in PARAMS if s.get("ui_only")]:
        assert ("obj-param-" + ui_only_key) not in pobj, "ui_only param %s must not be a gen param" % ui_only_key
    # dividers of all 3 banks in gen defaults
    for i, letter in enumerate(BANK_LETTERS):
        for ch in range(1, 5):
            b = [x["box"] for x in sp["boxes"] if x["box"]["id"] == "obj-param-d%d%s" % (ch, letter)][0]
            assert ("@default %d " % BANK_DIVS[letter][ch - 1]) in b["text"], b["text"]

    # wiring: every dial/menu -> prepend -> gen~; dials & bank also feed jsui
    src_dst = {(pl["patchline"]["source"][0], pl["patchline"]["destination"][0]) for pl in patcher["lines"]}
    assert patcher.get("is_mpe") == 1, "patcher must set is_mpe=1 (Patch supports MPE) so Live routes MPE pitch bend/CC74 to the device"
    assert by_id["midiparse_obj"].get("text") == "midiparse @hires 1", "midiparse must use @hires 1"
    assert by_id["osmose_js"].get("text") == "js osmose_mpe.js", "missing Osmose/MPE parser js object"
    assert any(pl["patchline"]["source"] == ["midiin_obj", 0] and pl["patchline"]["destination"] == ["osmose_js", 0]
               for pl in patcher["lines"]), "midiin must feed js osmose_mpe.js"
    assert by_id["osmose_js"].get("numoutlets") == OSMOSE_OUTLETS, "osmose_mpe.js must expose %d outlets" % OSMOSE_OUTLETS
    for outlet, pre_key, param_key in ((0, "prepend_mbend", "mbend"), (1, "prepend_mpress", "mpress"), (2, "prepend_mslide", "mslide")):
        assert any(pl["patchline"]["source"] == ["osmose_js", outlet] and pl["patchline"]["destination"] == [pre_key, 0]
                   for pl in patcher["lines"]), "osmose_js outlet %d must feed %s" % (outlet, pre_key)
        assert any(pl["patchline"]["source"] == [pre_key, 0] and pl["patchline"]["destination"] == ["gen_obj", 0]
                   for pl in patcher["lines"]), "%s must feed gen~ inlet 0" % pre_key
        assert ("obj-param-" + param_key) in pobj, "missing gen param for %s" % param_key
    # dodatkowe zrodla modulacji S/R (Aftertouch, CC74, Mod Wheel, Breath, Foot, Expression, osie Touché)
    for wkey, wout in OSMOSE_EXTRA_WIRES:
        wpre = "prepend_" + wkey
        assert any(pl["patchline"]["source"] == ["osmose_js", wout] and pl["patchline"]["destination"] == [wpre, 0]
                   for pl in patcher["lines"]), "osmose_js outlet %d must feed %s" % (wout, wpre)
        assert any(pl["patchline"]["source"] == [wpre, 0] and pl["patchline"]["destination"] == ["gen_obj", 0]
                   for pl in patcher["lines"]), "%s must feed gen~ inlet 0" % wpre
        assert ("obj-param-" + wkey) in pobj, "missing gen param for %s" % wkey
    for srk in ("smod", "rmod", "smodsrc", "rmodsrc"):
        assert ("obj-param-" + srk) in pobj, "missing gen param for %s" % srk
    assert [s["enum"] for s in PARAMS if s["key"] == "smodsrc"][0] == SR_SOURCES
    assert [s["enum"] for s in PARAMS if s["key"] == "rmodsrc"][0] == SR_SOURCES
    # 2 glosy + legato + MPE per glos:
    # osmose_mpe.js outlet 11 ("note p v ch") i outlet 12 ("mpe ch bend press slide") -> poly_voices.js
    # -> gen~ (outlet 0) i jsui (outlet 1)
    assert by_id["poly_js"].get("text") == "js poly_voices.js", "missing 2-voice/legato js object"
    assert any(pl["patchline"]["source"] == ["osmose_js", OSMOSE_NOTE_OUTLET] and pl["patchline"]["destination"] == ["poly_js", 0]
               for pl in patcher["lines"]), "osmose_mpe.js outlet %d (note+channel) must feed poly_voices.js" % OSMOSE_NOTE_OUTLET
    assert any(pl["patchline"]["source"] == ["osmose_js", OSMOSE_MPE_OUTLET] and pl["patchline"]["destination"] == ["poly_js", 0]
               for pl in patcher["lines"]), "osmose_mpe.js outlet %d (MPE channel expression) must feed poly_voices.js" % OSMOSE_MPE_OUTLET
    assert any(pl["patchline"]["source"] == ["poly_js", 0] and pl["patchline"]["destination"] == ["gen_obj", 0]
               for pl in patcher["lines"]), "poly_voices.js outlet 0 must feed gen~ inlet 0"
    assert any(pl["patchline"]["source"] == ["poly_js", 1] and pl["patchline"]["destination"] == [first["id"], 0]
               for pl in patcher["lines"]), "poly_voices.js outlet 1 must feed jsui"
    playmode_id = [b["id"] for b in menus if b.get("varname") == "playmode"][0]
    assert any(pl["patchline"]["source"] == [playmode_id, 0] and pl["patchline"]["destination"] == ["prepend_playmode", 0]
               for pl in patcher["lines"]), "playmode menu must feed prepend playmode"
    assert any(pl["patchline"]["source"] == ["prepend_playmode", 0] and pl["patchline"]["destination"] == ["poly_js", 0]
               for pl in patcher["lines"]), "prepend playmode must feed poly_voices.js"
    assert "obj-param-playmode" not in pobj
    for vk in ("v1pitch", "v1vel", "v1gate", "v1trig", "v2pitch", "v2vel", "v2gate", "v2trig",
               "v1bend", "v1press", "v1slide", "v2bend", "v2press", "v2slide"):
        assert ("obj-param-" + vk) in pobj, "missing gen param %s" % vk
    # Etap 3: MPE per glos - parametry per glos domyslnie neutralne (bend 0, press 1, slide 0.5)
    for vk, vdef in (("v1bend", 0.0), ("v1press", 1.0), ("v1slide", 0.5),
                     ("v2bend", 0.0), ("v2press", 1.0), ("v2slide", 0.5)):
        pb = [x["box"] for x in sp["boxes"] if x["box"]["id"] == "obj-param-" + vk][0]
        assert ("@default %s " % vdef) in pb["text"], pb["text"]
    # Etap 3: zegar ADSR z Live: clkdiv (domyslnie 0 = Wyl.), plugphasor~ -> gen~ in 2 -> in2 w genexpr
    assert "obj-param-clkdiv" in pobj, "missing gen param clkdiv"
    clk_spec = [s for s in PARAMS if s["key"] == "clkdiv"][0]
    assert clk_spec["init"] == 0 and clk_spec["enum"][0] == "Wył.", "clock must default to off"
    assert [c[0] for c in CLK_DIVS] == clk_spec["enum"]
    assert "clkdiv" in PAGE2_KEYS and page_visible(2, "clkdiv") and not page_visible(0, "clkdiv")
    assert by_id["plugphasor_obj"].get("text") == "plugphasor~", "missing Live transport clock source"
    assert any(pl["patchline"]["source"] == ["plugphasor_obj", 0] and pl["patchline"]["destination"] == ["gen_obj", 1]
               for pl in patcher["lines"]), "plugphasor~ must feed gen~ inlet 1 (in 2)"
    assert by_id["gen_obj"].get("numinlets") == 2, "gen~ must expose 2 audio inlets (in 2 = beat phase)"
    codebox_box = [x["box"] for x in sp["boxes"] if x["box"].get("id") == "obj-codebox"][0]
    assert codebox_box["numinlets"] == 2
    in2_box = [x["box"] for x in sp["boxes"] if x["box"].get("id") == "obj-in2"][0]
    assert in2_box.get("text") == "in 2"
    assert any(pl["patchline"]["source"] == ["obj-in2", 0] and pl["patchline"]["destination"] == ["obj-codebox", 1]
               for pl in sp["lines"]), "in 2 must feed genexpr codebox inlet 1"
    assert re.search(r"\bin2\b", codebox["code"]) and re.search(r"\bclkdiv\b", codebox["code"])
    # Etap 3 (opcjonalne): zewnetrzna modulacja FS (fsmod/fsmodsrc, domyslnie 0 = bypass)
    for fk in ("fsmod", "fsmodsrc"):
        assert ("obj-param-" + fk) in pobj, "missing gen param " + fk
    fsrc_spec = [s for s in PARAMS if s["key"] == "fsmodsrc"][0]
    assert fsrc_spec["enum"] == FS_SOURCES and fsrc_spec["init"] == 0
    fmod_spec = [s for s in PARAMS if s["key"] == "fsmod"][0]
    assert fmod_spec["init"] == 0 and fmod_spec["min"] == 0
    assert "fsmod" in PAGE4_KEYS and "fsmodsrc" in PAGE4_KEYS
    assert page_visible(4, "fsmod") and page_visible(4, "fsmodsrc") and not page_visible(0, "fsmod")
    prepend_to_gen = [pl for pl in patcher["lines"] if pl["patchline"]["destination"] == ["gen_obj", 0]]
    # aktywne kontrolki + poly_voices.js + mbend + mpress + mslide + dodatkowe zrodla S/R
    assert len(prepend_to_gen) == len(active_params) + 4 + len(OSMOSE_EXTRA_WIRES), \
        "unexpected number of sources feeding gen~ inlet 0 (%d)" % len(prepend_to_gen)
    # preset wibrata I/II/III -> select -> 12 message boxes -> 4 galki wibrata
    assert "obj-param-vibsel" not in pobj and "vibsel_select" in by_id
    for idx in range(3):
        assert any(pl["patchline"]["source"] == ["vibsel_select", idx] and pl["patchline"]["destination"][0].startswith("vibsel_msg_")
                   for pl in patcher["lines"]), "vibsel select outlet %d not wired" % idx
    for vkey in ("vibrato", "vbrate", "vbatk", "vbrel"):
        dial_id = [b["id"] for b in dials if b.get("varname") == vkey][0]
        for idx in range(3):
            mid = "vibsel_msg_%s_%d" % (vkey, idx)
            assert any(pl["patchline"]["source"] == [mid, 0] and pl["patchline"]["destination"] == [dial_id, 0]
                       for pl in patcher["lines"]), "preset message %s -> %s not wired" % (mid, vkey)
    vibsel_id = [b["id"] for b in menus if b.get("varname") == "vibsel"][0]
    assert not any(pl["patchline"]["source"] == ["thisdev_obj", 0] and pl["patchline"]["destination"] == [vibsel_id, 0]
                   for pl in patcher["lines"]), "thisdevice must not bang vibsel (would overwrite saved vibrato dials)"
    # menu presetow (vibsel / tpreset / preset): akcyjne, przez bramke otwierana po wczytaniu projektu
    for key_m, sel_id, enum_n in (("vibsel", "vibsel_select", len(VIB_PRESETS)),
                                  ("tpreset", "tpreset_select", len(TP_PRESETS)),
                                  ("preset", "preset_select", len(FACTORY_PRESETS))):
        mid_menu = [b["id"] for b in menus if b.get("varname") == key_m][0]
        me = by_id[mid_menu]["saved_attribute_attributes"]["valueof"]["parameter_enum"]
        assert len(me) == enum_n + 1 and me[0] == "\u2014", "%s: missing neutral entry at index 0" % key_m
        assert by_id[sel_id]["text"] == "select " + " ".join(str(i) for i in range(1, enum_n + 1)), by_id[sel_id]["text"]
        assert not any(pl["patchline"]["source"] == [mid_menu, 0] and pl["patchline"]["destination"] == [sel_id, 0]
                       for pl in patcher["lines"]), "%s menu must not drive select directly" % key_m
        gate_id = "preset_gate_" + key_m
        assert by_id[gate_id]["text"] == "gate 1 0", "%s gate must start closed" % key_m
        assert any(pl["patchline"]["source"] == [mid_menu, 0] and pl["patchline"]["destination"] == [gate_id, 1]
                   for pl in patcher["lines"]), "%s menu must feed gate data inlet (right)" % key_m
        assert any(pl["patchline"]["source"] == [gate_id, 0] and pl["patchline"]["destination"] == [sel_id, 0]
                   for pl in patcher["lines"]), "%s gate must feed select" % key_m
        assert by_id["preset_gate_open"].get("text") == "1", "gate must be opened with int 1"
        assert any(pl["patchline"]["source"] == ["preset_gate_delay", 0] and pl["patchline"]["destination"] == ["preset_gate_open", 0]
                   for pl in patcher["lines"]), "load delay must feed gate open message"
        assert any(pl["patchline"]["source"] == ["preset_gate_open", 0] and pl["patchline"]["destination"] == [gate_id, 0]
                   for pl in patcher["lines"]), "%s gate must be opened after load (int 1 to control inlet)" % key_m
        assert not any(pl["patchline"]["source"] == ["thisdev_obj", 0] and pl["patchline"]["destination"][0] == mid_menu
                       for pl in patcher["lines"]), "thisdevice must not bang %s" % key_m
    assert any(pl["patchline"]["source"] == ["thisdev_obj", 0] and pl["patchline"]["destination"] == ["preset_gate_delay", 0]
               for pl in patcher["lines"]), "thisdevice must open preset gates after load"
    # preset stroju -> select 1..7 -> menu Root + 11 gale k temperamenu
    assert "obj-param-tpreset" not in pobj and "tpreset_select" in by_id
    tproot_id = [b["id"] for b in menus if b.get("varname") == "tproot"][0]
    for idx in range(len(TP_PRESETS)):
        mroot = "tpreset_msg_root_%d" % idx
        assert any(pl["patchline"]["source"] == [mroot, 0] and pl["patchline"]["destination"] == [tproot_id, 0]
                   for pl in patcher["lines"]), "preset root %d not wired" % idx
        for j in range(11):
            tkey = "tp%d" % (j + 1)
            tid = [b["id"] for b in dials if b.get("varname") == tkey][0]
            mid = "tpreset_msg_%s_%d" % (tkey, idx)
            assert any(pl["patchline"]["source"] == [mid, 0] and pl["patchline"]["destination"] == [tid, 0]
                       for pl in patcher["lines"]), "preset message %s -> %s not wired" % (mid, tkey)
    # taby: live.tab -> jsui ("page N") oraz -> thispatcher (script show/hide per strona)
    assert "obj-param-page" not in pobj
    tab_box = tabs[0]
    assert tab_box.get("varname") == "page"
    assert any(pl["patchline"]["source"] == [tab_box["id"], 0] and pl["patchline"]["destination"] == ["prepend_page", 0]
               for pl in patcher["lines"])
    assert "thispatcher_obj" in by_id and by_id["thispatcher_obj"].get("text") == "thispatcher"
    page_keys = [s["key"] for s in PARAMS if s["kind"] in ("dial", "menu", "toggle")]
    assert len(page_keys) == len(controls) - 1
    assert by_id["page_select"].get("numoutlets") == 6
    for pidx in range(6):
        for k in page_keys:
            want = page_visible(pidx, k)
            fid = "page_msg_%d_%s" % (pidx, k)
            assert fid in by_id, "missing page message %s" % fid
            assert by_id[fid].get("text") == ("script show " if want else "script hide ") + k, by_id[fid].get("text")
            assert any(pl["patchline"]["source"] == [fid, 0] and pl["patchline"]["destination"] == ["thispatcher_obj", 0]
                       for pl in patcher["lines"]), "page message %s not wired to thispatcher" % fid
            assert any(pl["patchline"]["source"] == ["page_select", pidx] and pl["patchline"]["destination"] == [fid, 0]
                       for pl in patcher["lines"]), "page select outlet %d not wired to %s" % (pidx, fid)
    # filtr per kanal wg oryginalu: Pitch (fp), Resonance (fr), Follow/Formant (fol, menu)
    # + Etap 2: typ filtra per kanal (ft: menu HP->BP / LP / BR / Bypass)
    assert "resf" not in [s["key"] for s in PARAMS]
    for ch in range(1, 5):
        assert ("obj-param-fp%d" % ch) in pobj and ("obj-param-fol%d" % ch) in pobj and ("obj-param-fr%d" % ch) in pobj
        assert ("obj-param-ft%d" % ch) in pobj, "missing filter type param ft%d in gen~" % ch
        ft_menu = [b for b in menus if b.get("varname") == "ft%d" % ch]
        assert len(ft_menu) == 1, "missing filter type menu ft%d" % ch
        assert ft_menu[0]["saved_attribute_attributes"]["valueof"]["parameter_enum"] == FILTER_TYPE_ENUM
        assert page_visible(1, "ft%d" % ch) and not page_visible(0, "ft%d" % ch), \
            "filter type ft%d must be visible only on Filtry page" % ch
        for pd in FACTORY_PRESETS:
            assert ("ft%d" % ch) not in pd, "factory presets must not overwrite filter type ft%d" % ch
    # kazde menu ft* podpiete do gen~ i jsui (prepend przez zwykla sciezke menu)
    for ch in range(1, 5):
        ft_id = [b["id"] for b in menus if b.get("varname") == "ft%d" % ch][0]
        pre_ft = [b["id"] for b in boxes if b.get("maxclass") == "newobj" and b.get("text") == "prepend ft%d" % ch]
        assert len(pre_ft) == 1, "missing prepend ft%d" % ch
        assert any(pl["patchline"]["source"] == [ft_id, 0] and pl["patchline"]["destination"] == [pre_ft[0], 0]
                   for pl in patcher["lines"]), "ft%d menu must feed prepend ft%d" % (ch, ch)
        assert any(pl["patchline"]["source"] == [pre_ft[0], 0] and pl["patchline"]["destination"] == ["gen_obj", 0]
                   for pl in patcher["lines"]), "prepend ft%d must feed gen~" % ch
        assert any(pl["patchline"]["source"] == [pre_ft[0], 0] and pl["patchline"]["destination"] == [first["id"], 0]
                   for pl in patcher["lines"]), "prepend ft%d must feed jsui" % ch
    # kolejnosc parametrow: Strona pozostaje po kontrolkach Etapow 1/3, ft1..ft4 na koncu
    keys_order = [s["key"] for s in PARAMS]
    page_idx = keys_order.index("page")
    assert keys_order[page_idx + 1:page_idx + 5] == ["ft1", "ft2", "ft3", "ft4"], \
        "ft1..ft4 must be appended after Strona"
    assert page_idx == len(keys_order) - 5
    # UI js: settery, domyslne wartosci i rysowanie panelu Typ filtra
    ui_js = (HERE / "remixturtrautonium_ui.js").read_text(encoding="utf-8")
    for ch in range(1, 5):
        assert ("function ft%d(v)" % ch) in ui_js, "missing jsui setter ft%d" % ch
        assert ("ft%d: 0" % ch) in ui_js, "missing jsui default ft%d" % ch
    assert "Typ filtra" in ui_js and "FILTER_TYPE_PANEL" in ui_js, "missing filter type panel drawing in jsui"
    # nowe elementy etapu C
    assert "obj-param-octave" in pobj and "obj-param-gateadsr" in pobj and "obj-param-aftertouch" in pobj and "obj-param-modsens" in pobj
    for k in ("fshift", "ffine", "fmix", "fmod", "frate"):
        assert ("obj-param-" + k) in pobj, "missing gen param " + k
    for gone in ("revmix", "revsize", "pshift", "cf1", "q1"):
        assert gone not in [s["key"] for s in PARAMS], "old param still present: " + gone
    for gone in ("psamt", "psmix", "psmod", "pspm", "psfreq"):
        assert gone not in [s["key"] for s in PARAMS], "old pitch shifter param still present: " + gone
        assert not re.search(r"\b%s\b" % re.escape(gone), codebox["code"]), \
            "old pitch shifter param still in genexpr: " + gone
        assert all(gone not in pd for pd in FACTORY_PRESETS), \
            "old pitch shifter param still in factory presets: " + gone
    assert "monoprio" not in [s["key"] for s in PARAMS if not s.get("ui_only")]
    assert "prepend_monoprio" in by_id and "preset_select" in by_id and "tpreset_select" in by_id
    for idx, pd in enumerate(FACTORY_PRESETS):
        for key in pd:
            if key == "name":
                continue
            mid = "preset_msg_%d_%s" % (idx, key)
            assert mid in by_id, "missing preset message %s" % mid
            cid_key = [b["id"] for b in controls if b.get("varname") == key][0]
            assert any(pl["patchline"]["source"] == [mid, 0] and pl["patchline"]["destination"] == [cid_key, 0]
                       for pl in patcher["lines"]), "preset message %s -> %s not wired" % (mid, key)
    assert any(pl["patchline"]["source"] == ["gen_obj", 0] and pl["patchline"]["destination"] == ["plugout_obj", 0]
               for pl in patcher["lines"])
    assert any(pl["patchline"]["source"] == ["gen_obj", 1] and pl["patchline"]["destination"] == ["plugout_obj", 1]
               for pl in patcher["lines"])
    # CC1 -> bank menu (midiparse outlet 2 = control list)
    assert not any(pl["patchline"]["source"] == ["midiparse_obj", 1] for pl in patcher["lines"]), \
        "control messages are on midiparse outlet 2, not outlet 1"
    assert any(pl["patchline"]["source"] == ["midiparse_obj", 2] and pl["patchline"]["destination"] == ["ctl_route", 0]
               for pl in patcher["lines"]), "midiparse outlet 2 (control) must feed route 1"
    assert any(pl["patchline"]["source"] == ["ctl_route", 0] and pl["patchline"]["destination"] == ["cc_expr", 0]
               for pl in patcher["lines"])
    bank_id = [b["id"] for b in menus if b.get("varname") == "bank"][0]
    assert any(pl["patchline"]["source"] == ["cc_expr", 0] and pl["patchline"]["destination"] == [bank_id, 0]
               for pl in patcher["lines"]), "CC1 must drive Bank menu"
    # divider menus go through [+ 1] before prepend
    offs = [b for b in boxes if b.get("maxclass") == "newobj" and b.get("text") == "+ 1"]
    assert len(offs) == 12, "expected 12 divider offsets, got %d" % len(offs)
    # Etap 1: oscylatory (przebiegi, PW, PM), barwa analogowa, WaveShaper, szybkie 2^x
    for s in OSC_SUF:
        for k in ("wave" + s, "pw" + s, "pmd" + s):
            assert ("obj-param-" + k) in pobj, "missing gen param " + k
        ws = [s2 for s2 in PARAMS if s2["key"] == "wave" + s][0]
        assert ws["enum"] == WAVES and ws["init"] == 0, "wave%s must default to Saw (v1.1)" % s
        assert [s2 for s2 in PARAMS if s2["key"] == "pw" + s][0]["init"] == 50
        assert [s2 for s2 in PARAMS if s2["key"] == "pmd" + s][0]["init"] == 0
    for k in ("pm", "wdrive", "analog", "noise"):
        assert ("obj-param-" + k) in pobj, "missing gen param " + k
        assert k in PAGE5_KEYS
    for token in ("polyBLEP", "polyBLAMP", "1.8055555556", "16807", "2147483647", "e2c5 = 0.0018943786",
                  "wv1a1", "dca = 1 - exp(-twopi * 5 / sr)",
                  # Etap 2: filtry 2x OS + limiter + tryby + DC blocker
                  "flQ1 = 0.70710678 * exp(0.69314718056 * (5.567 * fltr1 + 0.577 * flr1x));",
                  "v1fc1 = 440 * exp(0.69314718056 * v1cvs1);", "v1xh7", "fltLe = v1amp * v1Le + v2amp * v2Le;",
                  "fltdcL = Lmix - dclL;", "ft1w2",
                  # Etap 3: MPE per glos, zegar ADSR, FS Mod
                  "bct1 = bendct + v1bends * 4800;", "pgain1 = 0.65 + 0.35 * v1presss;",
                  "clkppb = 0;", "fsmext = clamp(fsmod, 0, 1000) * fsmsrc;", "+ fsmext;"):
        assert token in codebox["code"], "genexpr missing token: " + token
    assert "msfac" not in codebox["code"], "legacy per-sample mslide pow should be folded into cutoff exp2"
    assert "abs(" not in codebox["code"] and "&&" not in codebox["code"] and "!=" not in codebox["code"], \
        "genexpr should stick to proven genexpr operators (no abs/&&/!=)"
    print("sanity OK: 70 dials + 37 menus + 1 toggle + 1 tab (109 kontrolki), 6 tabow Miks/Filtry/Gra/Stroj/S-R/Oscyl, "
          "oscylatory Saw/Sine/Ramp/Triangle/Pulse + PW + Phase Mod/PM Depth, barwa Analog/Noise/Drive + WaveShaper, "
          "filtry 2x OS HP->BP/LP/BR/Bypass z limiterem i samooscylacja, frequency shifter SSB + MPE per glos + "
          "zegar ADSR Live (clkdiv, plugphasor~) + FS Mod, 16 presetow fabrycznych, Polish Info View")


if __name__ == "__main__":
    patcher = build()
    validate(patcher)
    blob = pack_amxd(patcher)
    assert blob[:4] == b"ampf" and blob[8:12] == b"iiii" and blob[24:28] == b"ptch"
    OUT_AMXD.write_bytes(blob)
    OUT_MAXPAT.write_text(json.dumps({"patcher": patcher}, ensure_ascii=False, indent="\t"), encoding="utf-8")
    print("wrote", OUT_AMXD.name, len(blob), "bytes;", len(patcher["boxes"]), "boxes;", len(patcher["lines"]), "lines")
    print("wrote", OUT_MAXPAT.name)
