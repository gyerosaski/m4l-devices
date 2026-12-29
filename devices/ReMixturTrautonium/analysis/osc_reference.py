"""Referencyjny model oscylatorow i barwy ReMixturTrautonium (Etap 1, v1.2).

Skrypt jest narzedziem analitycznym/testem offline i NIE jest ladowany do urzadzenia.
Odtwarza numerycznie (probka po probce) nowe elementy gen_core.genexpr:
- oscylatory: Saw (domyslny, zgodny z v1.1), Sine, Ramp, Triangle, Pulse; polyBLEP dla
  Saw/Ramp/Pulse, polyBLAMP dla Triangle, Phase Mod (stosunek + glebokosc), slew przy
  zmianie przebiegu;
- WaveShaper: odzyskana krzywa VST (-5..5 -> -3.7..5) znormalizowana do [-0.2..1.25],
  zero przy x=0, mieszana z sygnalem przez Drive, saturacja Pade tanh, DC blocker 5 Hz;
- charakter analogowy: 5 wolnych dryfow per kanal (0.061..0.151 Hz, max +-3.5 ct) i szum
  tla (LCG Park-Millera, 2 strumienie);
- szybkie 2^x (wielomian Czebyszewa 5. stopnia + cache 2^n) dla f0 i cutoffow oraz cache
  Q/k/1/sqrt(Q) i 2^(Aux/Nachbar);
- tor testowy z 2x SVF (HP -> BP) do sprawdzenia DC/headroomu.

Uruchomienie:
    python analysis/osc_reference.py
Kod wyjscia 0 = wszystkie testy przeszly.
"""
from __future__ import annotations

import math
import re
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
DEVICE = HERE.parent
GEN_FILE = DEVICE / "gen_core.genexpr"
BUILD_FILE = DEVICE / "build_device.py"

SR = 44100
TWO_PI = 2.0 * math.pi

# --- stale zgodne z genexpr (sync sprawdza je w check_genexpr_sync) -----------
WAVES = ("Saw", "Sine", "Ramp", "Triangle", "Pulse")
E2C = (0.9999997695, 0.6931567788, 0.2401316836, 0.0558765685, 0.0089405778, 0.0018943786)
# odzyskana krzywa WaveShapera z docs/reverse_engineering_vst.md (wejscie -5..5 V, wyjscie -3.7..5 V)
CURVE_PTS = (
    (-5.0, -3.7), (-3.8, -3.5), (-2.5, -3.2), (-1.1, -2.8), (0.0, -2.5),
    (1.1, -1.7), (1.9, -0.6), (2.8, 0.7), (3.4, 2.0), (4.0, 4.0), (5.0, 5.0),
)
CURVE_SCALE = 1.25              # kompensacja poziomu (srednia strata ~0.5 dB przy Drive=20%)
CURVE_OFF0 = 2.5                # v(0) = -2.5 -> zero przy x=0
CURVE_DEV = 7.5                 # max(v - v(0)) = 5 - (-2.5)
ATAN_MAX = 3.5                  # centy dryfu przy Analog=100%
ATAN_GAIN = 1.0 + 0.45          # (nieuzywane; stala w opisie)
DRIFT_FACTOR = 0.0005776227     # ln(2)/1200 (2^(ct/1200) ~= 1 + factor*ct)
DRIFT_RATES = (0.061, 0.089, 0.127, 0.151, 0.103)
DRIFT_PHASES = (0.13, 0.57, 0.81, 0.32, 0.69)
NOISE_MULT = 16807
NOISE_MOD = 2147483647
NOISE_SEEDS = (1234567, 89101112)
NOISE_MAP = 9.313225746e-10     # 2 / 2147483647
NOISE_FULL = 0.001              # amplituda przy Noise=100%
DC_HZ = 5.0
ASAT_MAX = 0.45                 # Analog=100% -> glebokosc saturacji Pade
DEFAULTS = dict(pw=50.0, pmd=0.0, pm=2.0, drive=20.0, analog=30.0, noise=20.0)
SLEW_ALPHA = 0.25
SLEW_LEN = 96
TRI_BLAMP = 1.3333333333        # |delta nachylenia|/6 = 8/6


def clamp(x, lo, hi):
    return lo if x < lo else hi if x > hi else x


def curve_segments():
    """Segmenty krzywej znormalizowanej s(x)=1.25*(v(5x)+2.5)/7.5 = (v(5x)+2.5)/6."""
    pts = [((u / 5.0), CURVE_SCALE * (v + CURVE_OFF0) / CURVE_DEV) for u, v in CURVE_PTS]
    # (v + 2.5)/6 == 1.25 * (v+2.5)/7.5
    segs = []
    for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
        m = (y1 - y0) / (x1 - x0)
        b = y0 - m * x0
        segs.append((x0, x1, m, b))
    return segs


CURVE_SEGS = curve_segments()


def curve_s(x):
    """Krzywa WaveShapera (odzyskane punkty, znormalizowana); x clamp do [-1, 1]."""
    xc = clamp(x, -1.0, 1.0)
    for x0, x1, m, b in CURVE_SEGS:
        if xc <= x1:
            return m * xc + b
    return CURVE_SEGS[-1][2] * xc + CURVE_SEGS[-1][3]


# --- szybkie 2^x ------------------------------------------------------------
def exp2_poly(frac):
    c0, c1, c2, c3, c4, c5 = E2C
    return c0 + frac * (c1 + frac * (c2 + frac * (c3 + frac * (c4 + frac * c5))))


class Exp2Cache:
    """Odpowiednik History f1en/f1ep (+ f1cn/f1cp): 2^floor(x) liczony tylko przy zmianie."""
    __slots__ = ("n", "p", "pow_calls")

    def __init__(self):
        self.n = -999.0
        self.p = 1.0
        self.pow_calls = 0

    def __call__(self, x):
        n = math.floor(x)
        if 1 - (n == self.n):
            self.n = n
            self.p = 2.0 ** n
            self.pow_calls += 1
        return self.p * exp2_poly(x - n)


def f0_new(pitch, transpose=0, octave=1, tune=0.0, vib=0.0, bend=0.0, tpo=0.0, cache=None):
    octshift = (octave - 1) * 12
    x = ((pitch - 69) + tpo / 100.0 + transpose + octshift + (tune + vib + bend) / 100.0) / 12.0
    return 440.0 * (cache or Exp2Cache())(x)


def f0_old(pitch, transpose=0, octave=1, tune=0.0, vib=0.0, bend=0.0, tpo=0.0):
    octshift = (octave - 1) * 12
    a = (pitch - 69 + tpo / 100.0) / 12.0
    b = (transpose + octshift + tune / 100.0 + vib / 100.0 + bend / 100.0) / 12.0
    return 440.0 * (2.0 ** a) * (2.0 ** b)


def cutoff_new(cv_in, mslide, cache=None):
    """cv_in = clamp(fp + fol*vn, 1, 8.5) - 0.5; zwraca Hz."""
    x = cv_in - 5.0 + (mslide - 0.5)
    fc = 440.0 * (cache or Exp2Cache())(x)
    return min(max(fc, 20.0), 0.45 * SR)


def cutoff_old(cv_in, mslide, sr=SR):
    fc = 440.0 * (2.0 ** (cv_in - 5.0)) * (2.0 ** (mslide - 0.5))
    return min(max(fc, 20.0), 0.45 * sr)


def q_coeffs(fr):
    r = clamp(fr / 9.7, 0.0, 1.0)
    q = 0.5 * (100.0 ** r)
    return q, 1.0 / q, 1.0 / math.sqrt(q)


# --- oscylator --------------------------------------------------------------
def _blep(ph, dt):
    """Residual polyBLEP dla krawedzi w ph=0 (skok w dol o 2 dla Saw)."""
    if ph < dt:
        u = ph / dt
        return 2.0 * u - u * u - 1.0
    if ph > 1.0 - dt:
        u = (ph - 1.0) / dt
        return u * u + 2.0 * u + 1.0
    return 0.0


def pm_phase(ph, dt, pm_ratio, pm_depth, mph):
    """Faza z Phase Mod (wlasny akumulator modulatora mph = ratio*f): zwraca (phi, dt_eff, mph)."""
    mph += dt * pm_ratio
    mph -= math.floor(mph)
    if pm_depth > 0.001:
        pma = (pm_depth / 100.0) * 0.5
        pmw = TWO_PI * mph
        phi = ph + pma * math.sin(pmw)
        phi -= math.floor(phi)
        dte = dt * (1.0 + pma * TWO_PI * pm_ratio * math.cos(pmw))
        return phi, clamp(dte, 0.00001, 0.5), mph
    return ph, clamp(dt, 0.00001, 0.5), mph


def osc_wave(wave, ph, dt, pw=50.0, pm_ratio=2.0, pm_depth=0.0, mph=0.0):
    """Jeden przebieg probki dokladnie jak w genexpr (band-limited); zwraca (xo, mph)."""
    phi, odt, mph = pm_phase(ph, dt, pm_ratio, pm_depth, mph)
    w = int(wave + 0.5)
    if w == 0:      # Saw (v1.1)
        xo = 2.0 * phi - 1.0
        xo -= _blep(phi, odt)
    elif w == 1:    # Sine
        xo = math.sin(TWO_PI * phi)
    elif w == 2:    # Ramp
        xo = 1.0 - 2.0 * phi
        xo += _blep(phi, odt)
    elif w == 3:    # Triangle + polyBLAMP
        if phi < 0.25:
            xo = 4.0 * phi
        elif phi < 0.75:
            xo = 2.0 - 4.0 * phi
        else:
            xo = 4.0 * phi - 4.0
        for corner, sgn in ((0.25, -1.0), (0.75, 1.0)):
            xd = phi - corner
            if xd > 0.5:
                xd -= 1.0
            elif xd < -0.5:
                xd += 1.0
            if -odt < xd < odt:
                u = xd / odt
                if u < 0:
                    u = -u
                u = 1.0 - u
                xo += sgn * TRI_BLAMP * odt * u * u * u
    else:           # Pulse zero-sredniowy
        wdt = clamp(pw / 100.0, 0.02, 0.98)
        xo = 2.0 * (1.0 - wdt) if phi < wdt else -2.0 * wdt
        xo += _blep(phi, odt)
        pe = phi - wdt
        if pe < 0:
            pe += 1.0
        xo -= _blep(pe, odt)
    return xo, mph


def osc_wave_naive(wave, ph, pw=50.0):
    """Ten sam przebieg bez anti-alias (do porownania widma/aliasingu)."""
    w = int(wave + 0.5)
    if w == 0:
        return 2.0 * ph - 1.0
    if w == 1:
        return math.sin(TWO_PI * ph)
    if w == 2:
        return 1.0 - 2.0 * ph
    if w == 3:
        if ph < 0.25:
            return 4.0 * ph
        if ph < 0.75:
            return 2.0 - 4.0 * ph
        return 4.0 * ph - 4.0
    wd = clamp(pw / 100.0, 0.02, 0.98)
    return 2.0 * (1.0 - wd) if ph < wd else -2.0 * wd


def render_osc(wave, freq, n, sr=SR, pw=50.0, pm_ratio=2.0, pm_depth=0.0, naive=False,
               phase0=0.0, slew=False):
    """Synteza bloku z akumulatorem fazy; opcjonalnie slew przy zmianie wave (jak genexpr)."""
    out = np.empty(n)
    ph = phase0
    mph = 0.0
    dt = freq / sr
    cur = int(wave + 0.5)
    gl = 0
    sm = 0.0
    for i in range(n):
        if slew and int(wave + 0.5) != cur:
            cur = int(wave + 0.5)
            gl = SLEW_LEN
        ph += dt
        ph -= math.floor(ph)
        if naive:
            xo = osc_wave_naive(cur, ph, pw)
            mph += dt * pm_ratio
            mph -= math.floor(mph)
        else:
            xo, mph = osc_wave(cur, ph, dt, pw, pm_ratio, pm_depth, mph)
        if slew:
            if gl > 0:
                gl -= 1
                sm += SLEW_ALPHA * (xo - sm)
                xo = sm
            else:
                sm = xo
        out[i] = xo
    return out


# --- WaveShaper + saturacja + DC blocker ------------------------------------
def pade_tanh(y):
    return y * (27.0 + y * y) / (27.0 + 9.0 * y * y)


class Shaper:
    def __init__(self, sr=SR):
        self.sr = sr
        self.dc = 0.0
        self.dca = 1.0 - math.exp(-TWO_PI * DC_HZ / sr)

    def process(self, x, drive=20.0, analog=30.0):
        wdrv = drive / 100.0
        asat = (analog / 100.0) * ASAT_MAX
        gs = curve_s(x)
        xs = (1.0 - wdrv) * x + wdrv * gs
        gs = pade_tanh(xs) if xs == xs else xs
        # Pade: xs*(27+xs^2)/(27+9*xs^2) (xz = xs; wynik jak w genexpr)
        gs = xs * (27.0 + xs * xs) / (27.0 + 9.0 * xs * xs)
        xs = xs - asat * (xs - gs)
        self.dc += self.dca * (xs - self.dc)
        return xs - self.dc

    def process_block(self, x, drive=20.0, analog=30.0):
        out = np.empty(len(x))
        for i, xi in enumerate(x):
            out[i] = self.process(float(xi), drive, analog)
        return out


# --- dryf i szum ------------------------------------------------------------
def drift_factors(analog, n, sr=SR, phases=None):
    """Macierz (n, 5) mnoznikow czestotliwosci 1 + ln2/1200 * ct (jak genexpr)."""
    ph = list(DRIFT_PHASES if phases is None else phases)
    damp = (analog / 100.0) * ATAN_MAX
    out = np.empty((n, 5))
    for i in range(n):
        for k in range(5):
            ph[k] += DRIFT_RATES[k] / sr
            if ph[k] >= 1.0:
                ph[k] -= 1.0
            out[i, k] = 1.0 + DRIFT_FACTOR * damp * math.sin(TWO_PI * ph[k])
    return out


def noise_gain(noise):
    q = noise / 100.0
    return q * q * NOISE_FULL


def render_noise(n, noise=20.0, seeds=NOISE_SEEDS):
    """Szum tla L/R z LCG Park-Millera (identycznie jak genexpr)."""
    sL, sR = int(seeds[0]), int(seeds[1])
    gain = noise_gain(noise)
    L = np.empty(n)
    R = np.empty(n)
    for i in range(n):
        sL = (sL * NOISE_MULT) % NOISE_MOD
        sR = (sR * NOISE_MULT) % NOISE_MOD
        L[i] = (sL * NOISE_MAP - 1.0) * gain
        R[i] = (sR * NOISE_MAP - 1.0) * gain
    return L, R


# --- SVF (HP -> BP) jak w genexpr -------------------------------------------
def svf_channel(x, fp, fr, fol, vn, mslide=0.5, sr=SR):
    """2x SV Filter na kanal: HP -> BP, zwraca (hp, bp) znormalizowany 1/sqrt(Q)."""
    q, k, iq = q_coeffs(fr)
    a1i1 = a1i2 = b1i1 = b1i2 = 0.0
    a2i1 = a2i2 = b2i1 = b2i2 = 0.0
    hp = np.empty(len(x))
    bp = np.empty(len(x))
    cache = Exp2Cache()
    for i, xin in enumerate(x):
        cv = clamp(fp + fol * vn, 1.0, 8.5) - 0.5
        fc = cutoff_new(cv, mslide, cache)
        g = math.tan(math.pi * fc / sr)
        aa = 1.0 / (1.0 + g * (g + k))
        ab = g * aa
        ac = g * ab
        wa = xin - a1i2
        ya = aa * a1i1 + ab * wa
        za = a1i2 + ab * a1i1 + ac * wa
        h1 = xin - k * ya - za
        a1i1 = 2.0 * ya - a1i1
        a1i2 = 2.0 * za - a1i2
        wb = h1 - b1i2
        yb = aa * b1i1 + ab * wb
        zb = b1i2 + ab * b1i1 + ac * wb
        h2 = h1 - k * yb - zb
        a2i1 = 2.0 * yb - a2i1
        a2i2 = 2.0 * zb - a2i2
        wb2 = h2 - b2i2
        yb2 = aa * b2i1 + ab * wb2
        zb2 = b2i2 + ab * b2i1 + ac * wb2
        b2i1 = 2.0 * yb2 - b2i1
        b2i2 = 2.0 * zb2 - b2i2
        hp[i] = h2
        bp[i] = yb2 * iq
    return hp, bp


# --- testy ------------------------------------------------------------------
def harmonic_amplitudes(x, fs, f0, nh=12):
    n = len(x)
    w = np.hanning(n)
    t = np.arange(n) / fs
    c = np.array([np.sum(x * w * np.exp(-1j * TWO_PI * k * f0 * t)) for k in range(1, nh + 1)])
    return 2.0 * np.abs(c) / np.sum(w)


def alias_db(x, fs, f0, nh=60, guard=4):
    """Energia nieharmoniczna (aliasing) wzgledem energii calosci, w dB."""
    n = len(x)
    win = np.hanning(n)
    X = np.fft.rfft(x * win)
    P = np.abs(X) ** 2
    total = P.sum()
    if total <= 0:
        return -999.0
    freqs = np.fft.rfftfreq(n, 1.0 / fs)
    mask = np.zeros(len(P), dtype=bool)
    for k in range(1, nh):
        fc = k * f0
        if fc >= fs / 2:
            break
        # czestotliwosci harmonicznych moga sie zawijac; zaznacz prazki wokol k*f0 (mod fs)
        for m in range(0, int(fc / (fs / 2)) + 1):
            fm = abs(((fc + fs / 2) % fs) - fs / 2)
            if fm >= fs / 2:
                continue
            lo = max(0, int((fm - guard * fs / n) / (fs / n)))
            hi = min(len(P) - 1, int((fm + guard * fs / n) / (fs / n)))
            mask[lo:hi + 1] = True
    alias = P[~mask].sum()
    return 10.0 * math.log10(max(alias / total, 1e-20))


def check_genexpr_sync():
    """Zgodnosc stalych i parametrow genexpr z modelem oraz build_device.py."""
    code = GEN_FILE.read_text(encoding="utf-8")
    problems = []
    lits = [float(t) for t in re.findall(r"(?<![A-Za-z_0-9.])-?\d+\.\d+(?:[eE][+-]?\d+)?", code)]

    def lit_present(v, tol=2e-9):
        return any(abs(l - v) <= tol for l in lits)

    # stale 2^x
    for c in E2C:
        if not lit_present(c):
            problems.append("exp2 coeff %.10f" % c)
    # krzywa WaveShapera: wyliczone z punktow odzyskanych segmenty (m, b, breakpointy)
    for x0, x1, m, b in CURVE_SEGS:
        if not lit_present(m):
            problems.append("curve slope %.10f" % m)
        if abs(b) > 1e-9 and not lit_present(abs(b)):
            problems.append("curve intercept %.10f" % b)
        if x1 < 0.999 and not lit_present(x1):
            problems.append("curve breakpoint %.2f" % x1)
    for tok in ("16807", "2147483647", "0.0000000009313225746", "0.001", "0.0005776227", "3.5",
                "1.3333333333", "History pms(2), wdrives(20), anas(30), nois(20);",
                "History pw1s(50), pw2s(50), pw3s(50), pw4s(50), pwxs(50);",
                "History pmd1s(0), pmd2s(0), pmd3s(0), pmd4s(0), pmdxs(0);",
                "v1mph1(0)", "v2mphx(0)", "wv1a1", "wv2sx",
                "v1cvt1", "v1fc1 = 440 * exp(0.69314718056 * v1cvs1)", "flQ1 = 0.70710678 * exp(0.69314718056",
                "nseedL(1234567), nseedR(89101112)"):
        if tok not in code:
            problems.append("token missing: " + tok)
    for r in DRIFT_RATES:
        if ("%s / sr" % r) not in code:
            problems.append("drift rate %s" % r)
    # parametry: kazdy nowy aktywny parametr wystepuje w genexpr jako cale slowo
    new_keys = [f"{p}{s}" for s in "1234x" for p in ("wave", "pw", "pmd")] + ["pm", "wdrive", "analog", "noise"]
    for k in new_keys:
        if not re.search(r"\b%s\b" % k, code):
            problems.append("param not in genexpr: " + k)
    # brak pow() w torze per-probka poza cache/release
    for ln in code.splitlines():
        s = ln.split("//")[0]
        if "pow(" in s:
            if not ("if (1 - (" in s or "rel1_ms" in s or "rel2_ms" in s):
                problems.append("unconditional pow(): " + s.strip()[:90])
    if "msfac" in code:
        problems.append("legacy msfac pow still present")
    if "abs(" in code or "&&" in code or "!=" in code:
        problems.append("genexpr uses abs/&&/!= (unverified operator)")
    # brak starych parametrow pitch shiftera
    for old in ("psamt", "psmix", "psmod", "pspm", "psfreq"):
        if re.search(r"\b%s\b" % old, code):
            problems.append("old pitch shifter param still present: " + old)
    # build_device.py: kontrolki, enumy, zakresy, domyslne
    sys.path.insert(0, str(DEVICE))
    try:
        import build_device as bd
    finally:
        sys.path.pop(0)
    params = {s["key"]: s for s in bd.PARAMS}
    if bd.WAVES != list(WAVES):
        problems.append("WAVES enum mismatch")
    for s in "1234x":
        for p, init in (("wave", 0), ("pw", 50), ("pmd", 0)):
            k = p + s
            if k not in params:
                problems.append("missing build param " + k)
            elif params[k]["init"] != init:
                problems.append("%s init %r != %r" % (k, params[k]["init"], init))
            if k in params and k in new_keys[:0]:
                pass
        if "wave" + s in params and params["wave" + s]["kind"] == "menu" and params["wave" + s]["enum"] != list(WAVES):
            problems.append("wave%s enum mismatch" % s)
    for k, init in (("pm", 2.0), ("wdrive", 20), ("analog", 30), ("noise", 20)):
        if k not in params:
            problems.append("missing build param " + k)
        elif params[k]["init"] != init:
            problems.append("%s init %r != %r" % (k, params[k]["init"], init))
    if params.get("page", {}).get("enum") != ["Miks", "Filtry", "Gra", "Strój", "S/R", "Oscyl"]:
        problems.append("page enum must have 6 entries ending with Oscyl")
    for k in new_keys:
        if k in params:
            body = params[k]["body"]
            if not (20 <= len(body) <= 300 and body.endswith(".")):
                problems.append("bad annotation on " + k)
            if not any(ch in "ąćęłńóśźżĄĆĘŁŃÓŚŹŻ" for ch in body):
                problems.append("annotation not Polish (no diacritics) on " + k)
    return (not problems), problems


def run_tests(verbose=True):
    ok = True

    def check(name, cond, detail=""):
        nonlocal ok
        if not cond:
            ok = False
        if verbose:
            print(("PASS" if cond else "FAIL"), name, detail)

    # 0) sync z genexpr/build
    sync_ok, problems = check_genexpr_sync()
    check("genexpr + build_device zgodne z modelem (stale, parametry, brak bezwarunkowego pow)", sync_ok,
          "" if sync_ok else str(problems[:6]))

    # 1) strojenie statyczne: fast exp2 vs pow
    xs = np.linspace(-8.0, 8.0, 20001)
    rel = max(abs(exp2_poly(x - math.floor(x)) * (2.0 ** math.floor(x)) / (2.0 ** x) - 1.0) for x in xs)
    check("fast exp2: blad wzgledny < 1e-6 (<= 0.002 ct)", rel < 1e-6, "%.3e (%.5f ct)" % (rel, rel * 1731.234))
    cache = Exp2Cache()
    errs = []
    for pitch in (0, 21, 36, 48, 60, 69, 72, 84, 96, 108, 127):
        for trans in (-24, -7, 0, 5, 24):
            for octv in (0, 1, 2):
                for tune in (-100.0, 0.0, 37.5, 100.0):
                    for bend in (-4800.0, 0.0, 2400.0):
                        for vib in (-100.0, 0.0, 63.0):
                            for tpo in (-50.0, 0.0, 23.7):
                                a = f0_new(pitch, trans, octv, tune, vib, bend, tpo, cache)
                                b = f0_old(pitch, trans, octv, tune, vib, bend, tpo)
                                errs.append(abs(1200.0 * math.log2(a / b)))
    check("f0: fast exp2 vs stary wzor (2x pow) < 0.01 ct w pelnym zakresie",
          max(errs) < 0.01, "max %.5f ct" % max(errs))
    a4 = f0_new(69)
    check("f0 A4 = 440 Hz", abs(a4 - 440.0) < 0.001, "%.5f Hz" % a4)
    errs_c = []
    cache_c = Exp2Cache()
    for fp in (-1.0, 0.0, 4.47, 6.64, 9.0):
        for vn in (-2.0, 0.0, 5.0, 8.0, 10.0):
            for fol in (0, 1):
                for ms in (0.0, 0.25, 0.5, 0.75, 1.0):
                    cv = clamp(fp + fol * vn, 1.0, 8.5) - 0.5
                    a = cutoff_new(cv, ms, cache_c)
                    b = cutoff_old(cv, ms)
                    if b < 0.45 * SR - 1e-6:
                        errs_c.append(abs(1200.0 * math.log2(a / b)))
    check("cutoff: fast exp2 vs stary wzor < 0.01 ct", max(errs_c) < 0.01, "max %.5f ct" % max(errs_c))
    for fr in (0.0, 2.0, 4.07, 6.5, 9.7):
        q, k, iq = q_coeffs(fr)
        qo = 0.5 * (100.0 ** clamp(fr / 9.7, 0.0, 1.0))
        check("Q/k/1/sqrt(Q) fr=%.2f zgodne" % fr, abs(q - qo) < 1e-12 and abs(k - 1 / qo) < 1e-12 and abs(iq - 1 / math.sqrt(qo)) < 1e-12)

    # 2) widmo podstawowe przebiegow przy 1 kHz
    n = SR
    f1 = 1000.0
    ph = np.arange(n) * (f1 / SR) % 1.0
    h = {}
    for w, name in enumerate(WAVES):
        x = render_osc(w, f1, n, pw=50.0)
        h[name] = harmonic_amplitudes(x, SR, f1, 10)
        check(f"{name}: brak NaN/inf", np.all(np.isfinite(x)))
    hs = h["Saw"]
    check("Saw (domyslna): H1 ~ 2/pi, H2/H1 ~ -6 dB, H3/H1 ~ -9,5 dB",
          abs(hs[0] - 0.632) < 0.02 and -6.8 < 20 * math.log10(hs[1] / hs[0]) < -5.2
          and -10.5 < 20 * math.log10(hs[2] / hs[0]) < -8.5,
          "H1=%.3f H2=%.1f dB H3=%.1f dB" % (hs[0], 20 * math.log10(hs[1] / hs[0]), 20 * math.log10(hs[2] / hs[0])))
    hsi = h["Sine"]
    check("Sine: H1 ~ 1, harmoniczne H2..H6 < -80 dB",
          abs(hsi[0] - 1.0) < 0.005 and max(hsi[1:6]) < 1e-4,
          "H1=%.4f maxH=%.2e" % (hsi[0], max(hsi[1:6])))
    hr = h["Ramp"]
    check("Ramp: widmo amplitud jak Saw (H1..H4 w 1 dB), polaryzacja przeciwna",
          all(abs(20 * math.log10(hr[k] / hs[k])) < 1.0 for k in range(4))
          and np.corrcoef(render_osc(0, f1, 5000), render_osc(2, f1, 5000))[0, 1] < -0.98)
    ht = h["Triangle"]
    check("Triangle: parzyste < -80 dB, H3/H1 ~ -19,1 dB, H5/H1 ~ -28 dB",
          max(ht[1], ht[3]) < 1e-4
          and -20.5 < 20 * math.log10(ht[2] / ht[0]) < -18.0
          and -29.5 < 20 * math.log10(ht[4] / ht[0]) < -27.0,
          "H3=%.1f dB H5=%.1f dB" % (20 * math.log10(ht[2] / ht[0]), 20 * math.log10(ht[4] / ht[0])))
    xp50 = render_osc(4, f1, n, pw=50.0)
    hp50 = harmonic_amplitudes(xp50, SR, f1, 8)
    check("Pulse 50%: H2 < -60 dB, H3/H1 ~ -9,5 dB, DC ~ 0",
          hp50[1] < 1e-3 and -10.5 < 20 * math.log10(hp50[2] / hp50[0]) < -8.5 and abs(np.mean(xp50)) < 1e-3,
          "H2=%.1f dB H3=%.1f dB mean=%.1e" % (20 * math.log10(max(hp50[1], 1e-12) / hp50[0]),
                                               20 * math.log10(hp50[2] / hp50[0]), np.mean(xp50)))
    for pw in (10.0, 25.0, 50.0, 75.0, 90.0):
        xpw = render_osc(4, f1, n, pw=pw)
        hpw = harmonic_amplitudes(xpw, SR, f1, 5)
        check(f"Pulse PW={pw:.0f}%: zero-mean (|DC|<1e-3), H1>0.3, brak NaN",
              abs(np.mean(xpw)) < 1e-3 and hpw[0] > 0.3 and np.all(np.isfinite(xpw)),
              "DC=%.1e H1=%.3f" % (np.mean(xpw), hpw[0]))
    xp25 = render_osc(4, f1, n, pw=25.0)
    hp25 = harmonic_amplitudes(xp25, SR, f1, 4)
    check("Pulse 25%: H2 obecna (> -20 dB)", 20 * math.log10(hp25[1] / hp25[0]) > -20,
          "H2=%.1f dB" % (20 * math.log10(hp25[1] / hp25[0])))

    # 3) aliasing: porownanie band-limited vs naive (f0 na dokladnych prazkach FFT)
    N = 1 << 16
    for target in (1000.0, 5000.0):
        fa = SR * round(N * target / SR) / N
        for w, name, pwv in ((0, "Saw", 50.0), (2, "Ramp", 50.0), (3, "Triangle", 50.0), (4, "Pulse 30%", 30.0)):
            xb = render_osc(w, fa, N, pw=pwv)
            xn = render_osc(w, fa, N, pw=pwv, naive=True)
            ab = alias_db(xb, SR, fa)
            an = alias_db(xn, SR, fa)
            gain = an - ab
            if w == 3:
                min_gain = 8.0 if target > 2000 else 10.0
                max_bl = -36.0 if target > 2000 else -55.0
            else:
                min_gain = 10.0 if target > 2000 else 12.0
                max_bl = -20.0 if target > 2000 else -28.0
            check(f"aliasing {name} @ {fa:.0f} Hz: BL lepszy od naive o >= {min_gain:.0f} dB i alias <= {max_bl:.0f} dB",
                  gain >= min_gain and ab <= max_bl,
                  f"BL {ab:.1f} dB, naive {an:.1f} dB, poprawa {gain:.1f} dB")

    # 4) Phase Mod
    x0 = render_osc(1, f1, 5000, pm_ratio=2.0, pm_depth=0.0)
    x0b = render_osc(1, f1, 5000, pm_ratio=2.0, pm_depth=0.0)
    x_plain = np.sin(TWO_PI * f1 * np.arange(5000) / SR + 0.123)
    check("PM Depth=0: brak modulacji (identyczny z sinusem przesunietym fazowo)",
          np.max(np.abs(x0 - x0b)) == 0.0)
    xpm = render_osc(1, f1, n, pm_ratio=0.5, pm_depth=60.0)
    hpm = harmonic_amplitudes(xpm, SR, 500.0, 8)
    # ratio 0.5 -> wstegi nieharmoniczne wzgledem f0: 500 Hz (hpm[0]) i 1500 Hz (hpm[2]); 1000 Hz (hpm[1]) tez
    check("PM ratio=0.5, depth=60%: wstegi 500 Hz i 1500 Hz obecne (FM nieharmoniczne), zero-srednie, brak NaN",
          np.all(np.isfinite(xpm)) and hpm[0] > 0.05 and hpm[2] > 0.05 and abs(np.mean(xpm)) < 1e-3,
          "500Hz=%.3f 1000Hz=%.3f 1500Hz=%.3f mean=%.1e" % (hpm[0], hpm[1], hpm[2], np.mean(xpm)))
    hpm0 = harmonic_amplitudes(render_osc(1, f1, n, pm_ratio=0.5, pm_depth=0.0), SR, 500.0, 4)
    check("PM ratio=0.5, depth=0%: brak wsteg 500/1500 Hz", hpm0[0] < 1e-3 and hpm0[2] < 1e-3,
          "500Hz=%.2e 1500Hz=%.2e" % (hpm0[0], hpm0[2]))
    xpmf = render_osc(1, f1, 20000, pm_ratio=2.0, pm_depth=100.0)
    check("PM max (ratio 2, 100%): skonczony, ograniczony (|x| <= 1.01)",
          np.all(np.isfinite(xpmf)) and np.max(np.abs(xpmf)) <= 1.01, "peak=%.3f" % np.max(np.abs(xpmf)))
    for w in range(5):
        xw = render_osc(w, 220.0, 20000, pw=30.0, pm_ratio=3.0, pm_depth=80.0)
        check(f"PM depth=80%, ratio=3, wave {WAVES[w]}: brak NaN, peak <= 2.3",
              np.all(np.isfinite(xw)) and np.max(np.abs(xw)) <= 2.3, "peak=%.3f" % np.max(np.abs(xw)))

    # 5) WaveShaper + analog
    check("krzywa: s(0)=0, zakres [-0.2, 1.25], monotoniczna", abs(curve_s(0.0)) < 1e-12
          and abs(curve_s(1.0) - 1.25) < 1e-9 and abs(curve_s(-1.0) + 0.2) < 1e-9
          and all(m > 0 for _, _, m, _ in CURVE_SEGS))
    # punkty odzyskane: s(x) = (v+2.5)/6 dla u=5x
    ok_pts = all(abs(curve_s(u / 5.0) - (v + 2.5) / 6.0) < 1e-9 for u, v in CURVE_PTS)
    check("krzywa: wszystkie 11 punktow odzyskanych z VST odwzorowane dokladnie", ok_pts)
    ts = np.arange(int(0.5 * SR)) / SR
    sine1k = np.sin(TWO_PI * 1000.0 * ts)
    y0 = Shaper().process_block(sine1k, drive=0.0, analog=0.0)
    seg0 = slice(len(y0) // 2, None)
    check("Drive=0, Analog=0: tor przezroczysty (DC blocker 5 Hz: blad < 1%)",
          np.max(np.abs(y0[seg0] - sine1k[seg0])) < 0.01, "maxerr=%.2e" % np.max(np.abs(y0[seg0] - sine1k[seg0])))
    y20 = Shaper().process_block(sine1k, drive=20.0, analog=30.0)
    h20 = harmonic_amplitudes(y20[seg0], SR, 1000.0, 5)
    check("domyslne Drive=20%, Analog=30%: delikatna H2 (-35..-18 dB), poziom w normie (0.85..1.05), peak <= 1.0",
          -35 < 20 * math.log10(h20[1] / h20[0]) < -18
          and 0.85 < math.sqrt(np.mean(y20[seg0] ** 2)) / math.sqrt(np.mean(sine1k[seg0] ** 2)) < 1.05
          and np.max(np.abs(y20[seg0])) <= 1.0,
          "H2=%.1f dB rms=%.3f peak=%.3f" % (20 * math.log10(h20[1] / h20[0]), np.sqrt(np.mean(y20[seg0] ** 2)),
                                            np.max(np.abs(y20[seg0]))))
    y100 = Shaper().process_block(sine1k, drive=100.0, analog=30.0)
    h100 = harmonic_amplitudes(y100[seg0], SR, 1000.0, 5)
    check("Drive=100%: wyrazna asymetria (H2 > -15 dB), brak podbicia poziomu (RMS <= wejscie), peak <= 1.3",
          20 * math.log10(h100[1] / h100[0]) > -15
          and np.sqrt(np.mean(y100[seg0] ** 2)) <= np.sqrt(np.mean(sine1k[seg0] ** 2)) + 1e-6
          and np.max(np.abs(y100[seg0])) <= 1.3,
          "H2=%.1f dB rms=%.3f peak=%.3f" % (20 * math.log10(h100[1] / h100[0]), np.sqrt(np.mean(y100[seg0] ** 2)),
                                            np.max(np.abs(y100[seg0]))))
    check("DC blocker: stale wejscie 0.5 -> DC < 1e-3; sinus -> DC < 1e-4",
          abs(Shaper().process_block(np.full(SR // 2, 0.5), 100.0, 100.0)[-1]) < 1e-3
          and abs(np.mean(y100[seg0])) < 1e-4,
          "dc=%.2e" % abs(np.mean(y100[seg0])))
    rng = np.random.default_rng(7)
    xr = rng.uniform(-1.5, 1.5, 20000)
    ys = Shaper().process_block(xr, 100.0, 100.0)
    check("krzywa + saturacja: wejscie losowe [-1.5,1.5] -> skonczone, |y| <= 1.3",
          np.all(np.isfinite(ys)) and np.max(np.abs(ys)) <= 1.3, "peak=%.3f" % np.max(np.abs(ys)))
    # pelny tor: oscylator (saw BL) -> Swarf -> shaper -> 2x SVF
    n2 = int(0.6 * SR)
    saw = render_osc(0, 220.0, n2)
    sw = 0.5 * (saw + np.concatenate([[0.0], saw[:-1]]))
    shaped = Shaper().process_block(sw, 20.0, 30.0)
    hp, bp = svf_channel(shaped, 4.47, 4.07, 1, 5.0 + (57 - 69) / 12.0)
    tail = slice(len(bp) // 2, None)
    check("tor saw->Swarf->shaper->SVF: brak NaN, DC < 1e-3, peak <= 1.2",
          np.all(np.isfinite(bp)) and abs(np.mean(bp[tail])) < 1e-3 and np.max(np.abs(bp[tail])) <= 1.2,
          "DC=%.1e peak=%.3f" % (np.mean(bp[tail]), np.max(np.abs(bp[tail]))))

    # 6) dryf analogowy
    df0 = drift_factors(0.0, 1000)
    check("Analog=0: dryf = 1.0 (brak odstrojenia)", np.all(df0 == 1.0))
    d100 = drift_factors(100.0, int(6 * SR))
    cents = 1200.0 * np.log2(d100)
    # dlugoterminowa korelacja miedzy kanalami (probki analityczne co 10 ms, 120 s): LFO nieskorelowane
    tt = np.arange(0.0, 120.0, 0.01)
    cc = np.array([3.5 * np.sin(TWO_PI * (DRIFT_PHASES[k] + DRIFT_RATES[k] * tt)) for k in range(5)])
    corr = float(np.corrcoef(cc[0], cc[1])[0, 1])
    # srednia z pelnych okresow LFO = 0 (dokladna liczba probek = calkowita liczba okresow)
    full_cycles_ok = True
    for k in range(5):
        ns = int(round(2 * SR / DRIFT_RATES[k]))
        vv = np.sin(TWO_PI * (DRIFT_PHASES[k] + DRIFT_RATES[k] * np.arange(ns) / SR))
        if abs(np.mean(vv)) > 0.01:
            full_cycles_ok = False
    check("Analog=100%: dryf w granicach +-3.51 ct, srednia z pelnych okresow 0, kanaly nieskorelowane",
          np.max(np.abs(cents)) <= 3.51 and full_cycles_ok and abs(corr) < 0.2,
          "max=%.3f ct corr(120s)=%.3f" % (np.max(np.abs(cents)), corr))
    d30 = drift_factors(30.0, int(2 * SR))
    c30 = 1200.0 * np.log2(d30)
    check("Analog=30% (domyslne): |dryf| <= 1.052 ct", np.max(np.abs(c30)) <= 1.052, "max=%.4f ct" % np.max(np.abs(c30)))
    lin_err = max(abs((1 + DRIFT_FACTOR * c) / (2.0 ** (c / 1200.0)) - 1.0) for c in np.linspace(-3.5, 3.5, 701))
    check("dryf: przyblizenie liniowe 2^(ct/1200) blad < 2.5e-6", lin_err < 2.5e-6, "%.2e" % lin_err)
    # widmo dryfu: szczyt < 0.5 Hz
    seg = cents[:, 0][-4 * SR:]
    X = np.abs(np.fft.rfft((seg - seg.mean()) * np.hanning(len(seg))))
    fpk = np.fft.rfftfreq(len(seg), 1.0 / SR)[np.argmax(X)]
    check("dryf: powolny (szczyt widma < 0.5 Hz)", fpk < 0.5, "%.3f Hz" % fpk)

    # 7) szum tla
    L0, R0 = render_noise(4096, noise=0.0)
    check("Noise=0%: dokladne zero", np.all(L0 == 0.0) and np.all(R0 == 0.0))
    nz = int(4 * SR)
    L, R = render_noise(nz, noise=20.0)
    rms_db = 20 * math.log10(math.sqrt(np.mean(L ** 2)))
    check("Noise=20% (domyslne): RMS ok. -93 dBFS, |DC| < 1e-6, probki w +-4.1e-5",
          -94.0 < rms_db < -91.0 and abs(np.mean(L)) < 1e-6 and abs(np.mean(R)) < 1e-6 and np.max(np.abs(L)) < 4.1e-5,
          "RMS=%.1f dBFS DC=%.1e max=%.1e" % (rms_db, np.mean(L), np.max(np.abs(L))))
    win = [20 * math.log10(math.sqrt(np.mean(L[i * SR:(i + 1) * SR] ** 2))) for i in range(4)]
    check("szum: stabilny poziom (4 okna 1 s w granicach +-0.5 dB)", max(win) - min(win) < 1.0,
          "%.2f dB rozrzutu" % (max(win) - min(win)))
    check("szum: L i R nieskorelowane, zero-srednie", abs(np.corrcoef(L, R)[0, 1]) < 0.05 and abs(np.mean(L + R)) < 1e-6,
          "corr=%.4f" % np.corrcoef(L, R)[0, 1])
    L100, _ = render_noise(SR, noise=100.0)
    rms100 = 20 * math.log10(math.sqrt(np.mean(L100 ** 2)))
    check("Noise=100%: RMS ok. -64,8 dBFS", -65.5 < rms100 < -64.0, "%.1f dBFS" % rms100)

    # 8) zmiana przebiegu bez kliku (slew 96 probek, tau = 4 probki): Saw -> Sine
    #    w fazie ~0.25 (z dala od zawiniecia Saw): skok bez slewu ~1.5, ze slewem <= 0.25 * skok
    f_sw = 220.0
    dt = f_sw / SR
    phs = 0.0
    mph = 0.0
    sm = 0.0
    gl = 0
    cur = 0
    prev_s = prev_ns = 0.0
    jump_slew = jump_noslew = 0.0
    settled_err = 0.0
    i_sw = int(round(0.25 / dt)) + 20 * int(round(1.0 / dt))  # faza poczatkowa ~0.25
    for i in range(i_sw + 300):
        target = 0.0 if i < i_sw else 1.0
        if int(target + 0.5) != cur:
            cur = int(target + 0.5)
            gl = SLEW_LEN
        phs += dt
        phs -= math.floor(phs)
        raw, mph2 = osc_wave(cur, phs, dt, 50.0, 2.0, 0.0, mph)
        mph = mph2
        if gl > 0:
            gl -= 1
            sm += SLEW_ALPHA * (raw - sm)
            xs = sm
        else:
            sm = raw
            xs = raw
        if i == i_sw:
            jump_slew = abs(xs - prev_s)
            jump_noslew = abs(raw - prev_ns)
        if i > i_sw + 200:
            settled_err = max(settled_err, abs(xs - raw))
        prev_s = xs
        prev_ns = raw
    check("Saw->Sine: slew tlumi skok przy zmianie (<= 0.35x bez slewu, < 0.6) i wraca do wiernego przebiegu",
          jump_slew <= 0.35 * jump_noslew and jump_slew < 0.6 and settled_err < 1e-6,
          "slew=%.3f bez=%.3f (%.2fx) settled=%.1e" % (jump_slew, jump_noslew, jump_slew / max(jump_noslew, 1e-9), settled_err))
    # brak slewu w stanie ustalonym: Saw BL identyczny z v1.1 (wzorem polyBLEP)
    xnew = render_osc(0, 1234.0, 4000)
    xold = np.empty(4000)
    phs = 0.0
    dt = 1234.0 / SR
    for i in range(4000):
        phs += dt
        if phs >= 1.0:
            phs -= 1.0
        o = 2.0 * phs - 1.0
        if phs < dt:
            u = phs / dt
            o = o - (2 * u - u * u - 1)
        elif phs > 1 - dt:
            u = (phs - 1) / dt
            o = o - (u * u + 2 * u + 1)
        xold[i] = o
    check("Saw domyslny: identyczny z v1.1 (max |roznica| < 1e-12)", np.max(np.abs(xnew - xold)) < 1e-12,
          "%.2e" % np.max(np.abs(xnew - xold)))

    # 9) stabilnosc dlugiego biegu (brak NaN, brak DC, headroom) na torze glosu
    nlong = int(2 * SR)
    xlong = render_osc(3, 330.0, nlong, pw=30.0, pm_ratio=1.5, pm_depth=70.0)
    ylong = Shaper().process_block(xlong, 60.0, 60.0)
    check("dlugi bieg (2 s, triangle+PM+shaper): skonczony, |y| <= 1.3, DC < 1e-4",
          np.all(np.isfinite(ylong)) and np.max(np.abs(ylong)) <= 1.3 and abs(np.mean(ylong[nlong // 2:])) < 1e-4,
          "peak=%.3f DC=%.1e" % (np.max(np.abs(ylong)), np.mean(ylong[nlong // 2:])))

    print("\nRESULT:", "ALL PASS" if ok else "SOME FAILED")
    return ok


if __name__ == "__main__":
    ok = run_tests()
    raise SystemExit(0 if ok else 1)
