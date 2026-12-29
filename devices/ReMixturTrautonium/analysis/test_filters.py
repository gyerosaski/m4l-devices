"""Testy offline filtrow SVF ReMixturTrautonium (Etap 2).

Model referencyjny odwzorowuje formulami 1:1 sekcje filtrow z gen_core.genexpr:
- mapowanie rezonansu Q(r) = 0.7071 * 2^(5.567 r + 0.577 r^6), r = clamp(fr/9.7, 0, 1),
- miekki ogranicznik stanow 4. rzedu (pole) z limitami B1 = 6.0 (BP) i B2 = 8.0 (LP) * sqrt(Q),
- bezpieczny ogon samooscylacji beta(r) = 0.05 * smoothstep((r - 0.994) / 0.006),
- mapowanie cutoffu 1 V/okt (5 V = 440 Hz), clamp 1..8.5 V - 0.5 V, fc 20 Hz..0.45*sr,
- 2x oversampling: halfband 17-tap (Kaiser beta=7) gora/dol + 2x SVF TPT na kanal,
- tryby per kanal: 0 HP->BP (oryginal), 1 LP (4-pole), 2 BR, 3 Bypass, wagi wygladzane 10 ms,
- wygladzanie cutoffu i rezonansu (tau = 10 ms).

Uruchomienie:
    python analysis/test_filters.py
"""
from __future__ import annotations

import cmath
import json
import math
import re
import time
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
GEN_FILE = ROOT / "gen_core.genexpr"
PRESETS_FILE = ROOT / "factory_presets.json"

# --- polprokowy FIR 17-tap (center index 8), Kaiser beta=7; wspolczynniki jak w genexpr ---
H_HALF = (0.0, -0.0018122366, 0.0, 0.0156041760, 0.0,
          -0.0662028147, 0.0, 0.3024108753, 0.5,
          0.3024108753, 0.0, -0.0662028147, 0.0,
          0.0156041760, 0.0, -0.0018122366, 0.0)
C1 = 0.3024108753
C3 = -0.0662028147
C5 = 0.0156041760
C7 = -0.0018122366
H1D, H3D, H5D, H7D = 2 * C1, 2 * C3, 2 * C5, 2 * C7

FR_MAX = 9.7
Q0 = 0.70710678
QA = 5.567
QB = 0.577
B1 = 6.0
B2 = 8.0
BETA_MAX = 0.05
OSC_START = 0.994
OSC_WIDTH = 0.006
TAU_SMOOTH = 0.010
FC_REF = 440.0
CV_MIN = 1.0
CV_MAX = 8.5
CV_OFFSET = 0.5
FC_MIN = 20.0
FC_MAX_FRAC = 0.45
KB = 1.41421356


def clamp(x, lo, hi):
    return lo if x < lo else hi if x > hi else x


def smooth_coef(sr, tau=TAU_SMOOTH):
    return 1.0 - math.exp(-1.0 / (tau * sr))


def q_from_r(r):
    r = clamp(r, 0.0, 1.0)
    r2 = r * r
    r6 = r2 * r2 * r2
    return Q0 * (2.0 ** (QA * r + QB * r6))


def beta_from_r(r):
    r = clamp(r, 0.0, 1.0)
    u = clamp((r - OSC_START) / OSC_WIDTH, 0.0, 1.0)
    return BETA_MAX * u * u * (3.0 - 2.0 * u)


def cutoff_from_cv(fp, fol, note_v, mslide=0.5, sr=44100.0):
    """Mapowanie cutoffu (1 V/okt, 5 V = 440 Hz) z clampem 1..8,5 V i -0,5 V."""
    cv = clamp(fp + fol * note_v, CV_MIN, CV_MAX) - CV_OFFSET
    fc = FC_REF * (2.0 ** (cv - 5.0)) * (2.0 ** (mslide - 0.5))
    fc = min(fc, FC_MAX_FRAC * sr)
    fc = max(fc, FC_MIN)
    return cv, fc


def soft_pole(v, invL):
    """Miekki ogranicznik 4. rzedu: v / (1 + (v/L)^4)^(1/4); nachylenie 1 w 0, |wy| < L."""
    if invL <= 0.0:
        return v
    p = v * invL
    p2 = p * p
    return v / math.sqrt(math.sqrt(1.0 + p2 * p2))


class Chain:
    """Lancuch 2x SVF (filtr 1 -> filtr 2) z trybami i ogranicznikiem stanow."""
    def __init__(self):
        self.ic11 = self.ic21 = self.ic12 = self.ic22 = 0.0
        self.amp1 = self.amp2 = 0.0
        self.w0, self.w1, self.w2 = 1.0, 0.0, 0.0

    def step(self, x_e, x_o, g, Q, beta, sat=True, wtarget=None, sa=0.0):
        sqQ = math.sqrt(Q)
        invsqrtQ = 1.0 / sqQ
        invL1 = 1.0 / (B1 * sqQ) if sat else 0.0
        invL2 = 1.0 / (B2 * sqQ) if sat else 0.0
        k_lin = 1.0 / Q
        if wtarget is not None and sa > 0.0:
            self.w0 += sa * (wtarget[0] - self.w0)
            self.w1 += sa * (wtarget[1] - self.w1)
            self.w2 += sa * (wtarget[2] - self.w2)
        w0, w1, w2 = self.w0, self.w1, self.w2
        w3 = 1.0 - w0 - w1 - w2
        if sat:
            k1 = k_lin - beta * max(0.0, 1.0 - self.amp1 * self.amp1)
            k2u = k_lin - beta * max(0.0, 1.0 - self.amp2 * self.amp2)
        else:
            k1 = k2u = k_lin
        k2 = k2u + (KB - k2u) * w1
        a11 = 1.0 / (1.0 + g * (g + k1)); a12 = g * a11; a13 = g * a12
        a21 = 1.0 / (1.0 + g * (g + k2)); a22 = g * a21; a23 = g * a22
        res = []
        subs = (x_e,) if x_o is None else (x_e, x_o)
        for xi in subs:
            v3 = xi - self.ic21
            v1 = a11 * self.ic11 + a12 * v3
            v2 = self.ic21 + a12 * self.ic11 + a13 * v3
            v1n = soft_pole(v1, invL1); v2n = soft_pole(v2, invL2)
            hp1 = xi - k1 * v1n - v2n
            lp1 = v2n
            self.ic11 = 2.0 * v1n - self.ic11
            self.ic21 = 2.0 * v2n - self.ic21
            self.amp1 = clamp(v1n * invL1, -1.0, 1.0) if sat else 0.0
            x2 = w0 * hp1 + w1 * lp1 + (w2 + w3) * xi
            v3 = x2 - self.ic22
            v1 = a21 * self.ic12 + a22 * v3
            v2 = self.ic22 + a22 * self.ic12 + a23 * v3
            v1n2 = soft_pole(v1, invL1); v2n2 = soft_pole(v2, invL2)
            br2 = x2 - k2 * v1n2
            self.ic12 = 2.0 * v1n2 - self.ic12
            self.ic22 = 2.0 * v2n2 - self.ic22
            self.amp2 = clamp(v1n2 * invL1, -1.0, 1.0) if sat else 0.0
            bp = v1n2 * invsqrtQ
            lp = v2n2 * invsqrtQ
            res.append(w0 * bp + w1 * lp + w2 * br2 + w3 * xi)
        return res


class Halfband2x:
    def __init__(self):
        self.xh = [0.0] * 8
        self.de = [0.0] * 4
        self.do = [0.0] * 8

    def up(self, x):
        xh = [x] + self.xh[:-1]
        self.xh = xh
        e = xh[4]
        o = (H7D * (xh[0] + xh[7]) + H5D * (xh[1] + xh[6]) +
             H3D * (xh[2] + xh[5]) + H1D * (xh[3] + xh[4]))
        return e, o

    def down(self, ye, yo):
        do = self.do
        z = (0.5 * self.de[3] + C7 * (do[0] + do[7]) + C5 * (do[1] + do[6]) +
             C3 * (do[2] + do[5]) + C1 * (do[3] + do[4]))
        self.de = [ye] + self.de[:-1]
        self.do = [yo] + do[:-1]
        return z


def process_chain(x, sr, fc, r, mode=0, sat=True, os=2, beta=True, Q=None):
    """Pojedynczy lancuch kanalu o stalych parametrach (os=2: halfband + 2x SVF; os=1: 1x SVF)."""
    x = np.asarray(x, dtype=float)
    n = len(x)
    y = np.empty(n)
    if Q is None:
        Q = q_from_r(r)
    bt = beta_from_r(r) if beta else 0.0
    wt = [1.0 if mode == m else 0.0 for m in range(3)]
    ch = Chain()
    ch.w0, ch.w1, ch.w2 = wt
    if os == 2:
        hb = Halfband2x()
        g = math.tan(math.pi * fc / (2.0 * sr))
        for i in range(n):
            xe, xo = hb.up(x[i])
            ye, yo = ch.step(xe, xo, g, Q, bt, sat)
            y[i] = hb.down(ye, yo)
    else:
        g = math.tan(math.pi * fc / sr)
        for i in range(n):
            y[i] = ch.step(x[i], None, g, Q, bt, sat)[0]
    return y


def dc_block(x, sr, fc=5.0):
    """Jednobiegunowy filtr gornoprzepustowy DC blockera z genexpr (5 Hz)."""
    a = 1.0 - math.exp(-2.0 * math.pi * fc / sr)
    lp = 0.0
    y = np.empty(len(x))
    for i, xi in enumerate(x):
        hp = float(xi) - lp
        lp += a * hp
        y[i] = hp
    return y


def tone_amplitude(y, sr, f):
    n = len(y)
    t = np.arange(n) / sr
    w = np.hanning(n)
    c = np.sum(y * w * np.exp(-2j * np.pi * f * t))
    return 2.0 * abs(c) / np.sum(w)


def tone_gain(fc, r, freq, sr=44100, mode=0, amp=0.005, dur=0.35, sat=True):
    n = int(dur * sr)
    t = np.arange(n) / sr
    x = amp * np.sin(2 * np.pi * freq * t)
    y = process_chain(x, sr, fc, r, mode=mode, sat=sat, os=2)
    seg = y[int(0.55 * dur * sr):]
    return tone_amplitude(seg, sr, freq) / amp


def svf_resp(fc, k, sr, f):
    """Analityczna transmitancja TPT SVF (v1=BP, v2=LP, hp, br) dla danego k=1/Q."""
    g = math.tan(math.pi * fc / sr)
    a1 = 1.0 / (1.0 + g * (g + k)); a2 = g * a1; a3 = g * a2
    zinv = cmath.exp(-2j * math.pi * f / sr)
    c = 2.0 / (1.0 + zinv)
    A11 = 1.0 - a1 * c; A12 = a2 * c; A21 = -a2 * c; A22 = 1.0 - (1.0 - a3) * c
    det = A11 * A22 - A12 * A21
    v1 = (a2 * A22 - A12 * a3) / det
    v2 = (A11 * a3 - a2 * A21) / det
    return v1, v2, 1.0 - k * v1 - v2, 1.0 - k * v1


def linear_chain_resp(mode, fc, Q, sr, f):
    k = 1.0 / Q
    iq = 1.0 / math.sqrt(Q)
    v1a, v2a, hpa, bra = svf_resp(fc, k, sr, f)
    v1b, v2b, hpb, brb = svf_resp(fc, k, sr, f)
    v1c, v2c, hpc, brc = svf_resp(fc, KB, sr, f)
    if mode == 0:
        return hpa * (v1b * iq)
    if mode == 1:
        return v2a * (v2c * iq)
    if mode == 2:
        return brb
    return 1.0 + 0j


class SmoothedChannel:
    """Model kanalu z wygladzaniem cutoffu/rezonansu/trybu (jak genexpr; stan jawny)."""
    def __init__(self, sr, fp, fr, fol, ft):
        self.sr = sr
        self.sa = smooth_coef(sr)
        self.fp, self.fr, self.fol, self.ft = fp, fr, fol, ft
        self.r = 0.0
        self.cv = 0.0
        self.chain = Chain()
        self.hb = Halfband2x()

    def step(self, x, vn=5.0, msfac=1.0, sat=True, smooth=True):
        sa = self.sa if smooth else 1.0
        r_t = clamp(self.fr / 9.7, 0.0, 1.0)
        self.r += sa * (r_t - self.r)
        Q = q_from_r(self.r)
        beta = beta_from_r(self.r)
        cv_t = clamp(self.fp + self.fol * vn, 1.0, 8.5) - 0.5
        self.cv += sa * (cv_t - self.cv)
        fc = FC_REF * (2.0 ** (self.cv - 5.0)) * msfac
        fc = min(max(fc, FC_MIN), FC_MAX_FRAC * self.sr)
        g = math.tan(math.pi * fc / (2.0 * self.sr))
        wt = [1.0 if self.ft == m else 0.0 for m in range(3)]
        xe, xo = self.hb.up(x)
        if smooth:
            ye, yo = self.chain.step(xe, xo, g, Q, beta, sat=sat, wtarget=wt, sa=sa)
        else:
            self.chain.w0, self.chain.w1, self.chain.w2 = wt
            ye, yo = self.chain.step(xe, xo, g, Q, beta, sat=sat)
        return self.hb.down(ye, yo)


# ---------------------------------------------------------------------------
# Testy
# ---------------------------------------------------------------------------

def check_genexpr_sync():
    """Sprawdza stale, wzory i brak starych formul w gen_core.genexpr."""
    code = GEN_FILE.read_text(encoding="utf-8")
    missing = []
    required = [
        "flsa = 1 - exp(-1 / (0.010 * sr))",
        "fl2sr = 2 * sr",
        "flhc1 = 0.3024108753", "flhc3 = -0.0662028147",
        "flhc5 = 0.0156041760", "flhc7 = -0.0018122366",
        "flh1d = 0.6048217506", "flh3d = -0.1324056294",
        "flh5d = 0.0312083520", "flh7d = -0.0036244732",
        "flQ1 = 0.70710678 * exp(0.69314718056 * (5.567 * fltr1 + 0.577 * flr1x))",
        "flU1 = clamp((fltr1 - 0.994) / 0.006, 0, 1)",
        "flB1 = 0.05 * flU1 * flU1 * (3 - 2 * flU1)",
        "flS11 = flIq1 / 6.0", "flS21 = flIq1 / 8.0",
        "flP11 = flS11 * flS11", "flP21 = flS21 * flS21",
        "v1fc1 = 440 * exp(0.69314718056 * v1cvs1)",
        "v1g1 = tan(pi * v1fc1 / fl2sr)",
        "sqrt(sqrt(1 + zx1p * zx1p * flP11))",
        "sqrt(sqrt(1 + zx2p * zx2p * flP21))",
        "fltzL = 0.5 * fldeL4 + flhc7 * (fldoL1 + fldoL8)",
        "fltzR = 0.5 * fldeR4 + flhc7 * (fldoR1 + fldoR8)",
        "fltLe = v1amp * v1Le + v2amp * v2Le",
        "Lmix = fltzL * pgain",
        "fdca = 1 - exp(-twopi * 5 / sr)",
        "fltdcL = Lmix - dclL",
        "dclL = dclL + fdca * fltdcL",
        "Rmix = fltdcR",
    ]
    for token in required:
        if token not in code:
            missing.append(token)
    # wygladzanie: cutoff (8x), rezonans (4x), wagi trybu (12x)
    smooth_counts = {
        "cvs": len(re.findall(r"v[12]cvs[1-4] = v[12]cvs[1-4] \+ flsa \*", code)),
        "tr": len(re.findall(r"fltr[1-4] = fltr[1-4] \+ flsa \*", code)),
        "ftw": len(re.findall(r"ft[1-4]w[012] = ft[1-4]w[012] \+ flsa \*", code)),
    }
    if smooth_counts != {"cvs": 8, "tr": 4, "ftw": 12}:
        missing.append("smoothing counts %r" % (smooth_counts,))
    old = []
    for bad in ("pow(100,", "v1a1i1", "v1a2i1", "v2b4i2", "v1Q1", "v2Q4", "v1aa1", "v1k1", "v1g1 = tan(pi * v1fc1 / sr)"):
        if bad in code:
            old.append(bad)
    for ch in range(1, 5):
        if not re.search(r"\bft%d\b" % ch, code):
            missing.append("ft%d" % ch)
        if ("flQ%d" % ch) not in code or ("flS1%d" % ch) not in code or ("flS2%d" % ch) not in code:
            missing.append("channel constants ch%d" % ch)
    return not missing and not old, (missing, old)


def run_tests(verbose=True):
    ok = True
    t_start = time.time()

    def check(name, cond, detail=""):
        nonlocal ok
        if not cond:
            ok = False
        if verbose:
            print(("PASS" if cond else "FAIL"), name, detail)

    # ------------------------------------------------------------------ A. sync + mapowania
    sync_ok, sync_detail = check_genexpr_sync()
    check("genexpr stale/wzory zgodne z modelem (2x OS, limiter, smooth, tryby)", sync_ok, str(sync_detail))

    # Q(r): monotoniczne, skalibrowane wzgledem dawnego Q=0.5*100^(fr/9.7)
    rs = np.linspace(0.0, 1.0, 201)
    qs = [q_from_r(r) for r in rs]
    mono = all(qs[i + 1] >= qs[i] - 1e-12 for i in range(len(qs) - 1))
    check("Q(r) monotoniczne w 0..1", mono, "Q(0)=%.4f Q(1)=%.3f" % (qs[0], qs[-1]))
    check("Q(0)=0.707 (Butterworth) i Q(1)=50 (kalibracja)", abs(qs[0] - 0.7071) < 1e-3 and abs(qs[-1] - 50.0) < 0.2,
          "Q0=%.4f Q1=%.3f" % (qs[0], qs[-1]))
    frs = [4.07, 4.53, 3.33, 4.25, 9.58]
    ratios = []
    for fr in frs:
        r = fr / 9.7
        q_old = 0.5 * 100.0 ** r
        ratios.append(q_from_r(r) / q_old)
    check("kalibracja rezonansu bliska dawnej w typowym zakresie (0.8..1.25x)",
          all(0.8 <= x <= 1.25 for x in ratios), "ratio=" + ",".join("%.2f" % x for x in ratios))
    # beta: zero dla presetow (max fr 9.63 V), dodatnie tylko przy maksimum
    presets = json.loads(PRESETS_FILE.read_text(encoding="utf-8"))["presets"]
    max_fr = max(v for pd in presets for k, v in pd.items() if k in ("fr1", "fr2", "fr3", "fr4"))
    check("beta=0 dla wszystkich 16 presetow fabrycznych (max fr=%.2f V)" % max_fr,
          beta_from_r(max_fr / 9.7) == 0.0 and beta_from_r(0.994) == 0.0,
          "beta(max_fr)=%.4f" % beta_from_r(max_fr / 9.7))
    bs = [beta_from_r(r) for r in np.linspace(0.994, 1.0, 50)]
    check("beta(r) monotoniczne, beta(1)=0.05",
          all(bs[i + 1] >= bs[i] - 1e-12 for i in range(len(bs) - 1)) and abs(bs[-1] - 0.05) < 1e-9,
          "beta(1)=%.4f" % bs[-1])
    k1_end = 1.0 / q_from_r(1.0) - beta_from_r(1.0)
    k1_pre = 1.0 / q_from_r(9.63 / 9.7) - beta_from_r(9.63 / 9.7)
    check("tlumienie dodatnie przy fr=9.63 V (brak samooscylacji w presetach), ujemne przy fr=9.7 V",
          k1_pre > 0.0 and k1_end < 0.0, "k(9.63)=%.4f k(9.7)=%.4f" % (k1_pre, k1_end))

    # cutoff: 1 V/okt, 5.5 V po odjeciu offsetu 0,5 V = 440 Hz; clamp 1..8.5-0.5; mslide; limity
    cv0, fc0 = cutoff_from_cv(5.5, 0.0, 0.0)
    _, fc1 = cutoff_from_cv(6.5, 0.0, 0.0)
    check("cutoff: 5,5 V (po -0,5 V = 5 V) mapuje na 440 Hz i 1 V/okt = x2",
          abs(cv0 - 5.0) < 1e-12 and abs(fc0 - 440.0) < 1e-9 and abs(fc1 / fc0 - 2.0) < 1e-9,
          "cv=%.2f fc=%.3f Hz fc+1V=%.3f Hz" % (cv0, fc0, fc1))
    _, fc_off = cutoff_from_cv(5.0, 0.0, 0.0)
    check("cutoff: offset -0,5 V (Pitch 5 V -> 311,1 Hz = 440*2^-0,5)", abs(fc_off - 440 * 2 ** -0.5) < 1e-6,
          "fc=%.2f Hz" % fc_off)
    _, f_lo_raw = cutoff_from_cv(-5.0, 0.0, 0.0)
    _, f_hi = cutoff_from_cv(9.0, 0.0, 0.0)
    check("cutoff: clamp 1..8,5-0,5 V -> 20 Hz..3520 Hz", abs(f_lo_raw - 20.0) < 1e-9 and abs(f_hi - 3520.0) < 1e-6,
          "lo=%.2f hi=%.2f" % (f_lo_raw, f_hi))
    _, fc_form = cutoff_from_cv(4.47, 0.0, 5.0)
    _, fc_fol = cutoff_from_cv(4.47, 1.0, 5.0)
    check("cutoff: Formant stale (215.5 Hz), Follow dodaje ton i clampuje do 3520 Hz",
          abs(fc_form - 440 * 2 ** (4.47 - 0.5 - 5.0)) < 1e-6 and abs(fc_fol - 3520.0) < 1e-6,
          "Formant=%.2f Hz Follow=%.2f Hz" % (fc_form, fc_fol))
    _, f_slide_hi = cutoff_from_cv(5.5, 0.0, 0.0, mslide=1.0)
    _, f_slide_lo = cutoff_from_cv(5.5, 0.0, 0.0, mslide=0.0)
    check("cutoff: mslide 0/0.5/1 skaluje x0.707/1/x1.414",
          abs(f_slide_hi / 440 - math.sqrt(2)) < 1e-9 and abs(f_slide_lo / 440 - 1 / math.sqrt(2)) < 1e-9,
          "lo=%.1f hi=%.1f" % (f_slide_lo, f_slide_hi))
    _, f_sr = cutoff_from_cv(9.0, 0.0, 0.0, mslide=1.0, sr=8000.0)
    check("cutoff: limit 0.45*sr (sr=8k -> 3600 Hz)", abs(f_sr - 3600.0) < 1e-9, "fc=%.1f" % f_sr)

    # ------------------------------------------------------------------ B. charakterystyka / poziomy
    sr = 44100
    fc_t = 1000.0
    r_t = 0.42
    Qt = q_from_r(r_t)
    # mala amplituda -> obszar liniowy: model 2x vs analiza TPT 1x
    max_rel = 0.0
    for mode in range(4):
        for f in (250.0, 500.0, 1000.0, 2000.0):
            an = abs(linear_chain_resp(mode, fc_t, Qt, sr, f))
            sim = tone_gain(fc_t, r_t, f, sr=sr, mode=mode, amp=0.004, dur=0.3)
            if an > 0.02:
                max_rel = max(max_rel, abs(sim / an - 1.0))
    check("2x OS zachowuje liniowa charakterystyke i poziom (4 tryby, 250 Hz..2 kHz, blad <= 3%)",
          max_rel <= 0.03, "max blad = %.2f%%" % (max_rel * 100))
    peak_gain = tone_gain(fc_t, r_t, fc_t, sr=sr, mode=0, amp=0.004, dur=0.3)
    check("HP->BP: wzmocnienie szczytu @fc = Q^1.5 (zgodne z dawnym Q=0.5*100^r)",
          abs(peak_gain / (Qt ** 1.5) - 1.0) < 0.02, "sym=%.3f anal=%.3f" % (peak_gain, Qt ** 1.5))
    peak_96k = tone_gain(fc_t, r_t, fc_t, sr=96000, mode=0, amp=0.004, dur=0.25)
    check("2x OS: niezaleznosc od samplerate (96 kHz, szczyt @1 kHz = Q^1.5)",
          abs(peak_96k / (Qt ** 1.5) - 1.0) < 0.02, "sym96k=%.3f anal=%.3f" % (peak_96k, Qt ** 1.5))
    g_half = tone_gain(fc_t, r_t, fc_t / 2, sr=sr, mode=0, amp=0.004, dur=0.25)
    g_dbl = tone_gain(fc_t, r_t, fc_t * 2, sr=sr, mode=0, amp=0.004, dur=0.25)
    check("HP->BP: tlumienie poza rezonansem (fc/2 i 2fc < -10 dB wzgledem szczytu)",
          g_half < 0.1 * peak_gain and g_dbl < 0.1 * peak_gain,
          "fc/2=%.3f (%.1f dB) 2fc=%.3f (%.1f dB)" % (g_half, 20 * math.log10(g_half / peak_gain),
                                                       g_dbl, 20 * math.log10(g_dbl / peak_gain)))
    # LP: 4-pole, cisza wysokotonowa, passband ~1/sqrt(Q)
    g_lp_dc = tone_gain(fc_t, r_t, 100.0, sr=sr, mode=1, amp=0.004, dur=0.3)
    g_lp_fc = tone_gain(fc_t, r_t, fc_t, sr=sr, mode=1, amp=0.004, dur=0.3)
    g_lp_4 = tone_gain(fc_t, r_t, 4 * fc_t, sr=sr, mode=1, amp=0.004, dur=0.25)
    lp_att_db = 20 * math.log10(max(g_lp_4, 1e-12) / g_lp_dc)
    check("LP: 4-pole dolnoprzepustowy (passband 1/sqrt(Q), spadek >= 30 dB @4fc)",
          abs(g_lp_dc / (1 / math.sqrt(Qt)) - 1.0) < 0.03 and lp_att_db <= -30.0,
          "dc=%.3f (anal %.3f) @fc=%.3f @4fc=%.4f (%.1f dB)" % (g_lp_dc, 1 / math.sqrt(Qt), g_lp_fc, g_lp_4, lp_att_db))
    g_br_dc = tone_gain(fc_t, r_t, 250.0, sr=sr, mode=2, amp=0.004, dur=0.25)
    g_br_fc = tone_gain(fc_t, r_t, fc_t, sr=sr, mode=2, amp=0.004, dur=0.25)
    g_br_hi = tone_gain(fc_t, r_t, 4000.0, sr=sr, mode=2, amp=0.004, dur=0.25)
    check("BR: wyciecie @fc, pasmo przepustowe ~1",
          g_br_fc < 0.05 and g_br_dc > 0.9 and g_br_hi > 0.9,
          "250=%.3f fc=%.4f 4k=%.3f" % (g_br_dc, g_br_fc, g_br_hi))
    g_bp = [tone_gain(fc_t, r_t, f, sr=sr, mode=3, amp=0.004, dur=0.2) for f in (250, 1000, 4000)]
    check("Bypass: plaska charakterystyka (250 Hz..4 kHz, blad <= 0.5%)",
          all(abs(g - 1.0) < 0.005 for g in g_bp), "gains=" + ",".join("%.4f" % g for g in g_bp))

    # efektywny cutoff nie zalezy od 2x OS: maksimum wzmocnienia w fc (100/440/3520 Hz)
    margins = []
    for fc in (100.0, 440.0, 3520.0):
        g_at = tone_gain(fc, r_t, fc, sr=sr, mode=0, amp=0.003, dur=0.3)
        g_lo = tone_gain(fc, r_t, fc * 0.9, sr=sr, mode=0, amp=0.003, dur=0.3)
        g_hi = tone_gain(fc, r_t, fc * 1.1, sr=sr, mode=0, amp=0.003, dur=0.3)
        margins.append(min(g_at / g_lo, g_at / g_hi))
    check("2x OS: maksimum rezonansu pozostaje przy fc (100/440/3520 Hz; fc > 0.9fc i 1.1fc)",
          all(m > 1.02 for m in margins), "min margines = %.3f" % min(margins))

    # latencja toru 2x (halfband up+down): impuls w Bypass; DC gain = suma odpowiedzi impulsowej
    imp = np.zeros(64)
    imp[0] = 1.0
    y_imp = process_chain(imp, sr, 1000.0, 0.42, mode=3, sat=False, os=2)
    peak_idx = int(np.argmax(np.abs(y_imp)))
    imp_sum = float(np.sum(y_imp))
    check("latencja 2x OS (Bypass): szczyt na probce <= 12, wzmocnienie DC=1 (suma IR)",
          peak_idx <= 12 and abs(imp_sum - 1.0) < 1e-4 and float(np.max(np.abs(y_imp))) > 0.7,
          "szczyt na probce %d (%.3f ms @44.1k), suma IR=%.5f" % (peak_idx, peak_idx / sr * 1000, imp_sum))

    # ------------------------------------------------------------------ C. stabilnosc / NaN / DC / headroom
    # skrajne parametry: sygnal zlozony z 4 pił o czestotliwosciach 100/200/300/400 Hz
    # (okres 441 probek = 100 Hz, pelne cykle w oknie 0.05 s = 5 okresow -> srednia wejscia = 0)
    n_st = int(0.10 * sr)
    t_st = np.arange(n_st) / sr
    x_loud = sum((2.0 * ((f * t_st) % 1.0) - 1.0) for f in (100.0, 200.0, 300.0, 400.0))
    worst = 0.0
    nonfinite = []
    for mode in range(4):
        for fc in (20.0, 1000.0, 4977.0, 19000.0):
            for r in (0.0, 0.42, 0.9928, 1.0):
                y = process_chain(x_loud, sr, fc, r, mode=mode, sat=True, os=2)
                if not np.all(np.isfinite(y)):
                    nonfinite.append((mode, fc, r))
                    continue
                seg = y[int(0.05 * sr):]
                pk = float(np.max(np.abs(seg)))
                worst = max(worst, pk)
    check("stabilnosc: skrajne fc (20..19 kHz) x r (0..1) x 4 tryby, glosny sygnal - brak NaN/inf",
          not nonfinite, "nonfinite=%r" % (nonfinite[:3],))
    check("stabilnosc: szczyt ograniczony (<= 8) i brak eksplozji takze przy r=1",
          worst <= 8.0, "najwiekszy szczyt = %.3f" % worst)

    # brak DC: pusty wlot z zerowa srednia (syntetyczny okresowy sygnal) + stalopradowe wejscie
    N_dc = 22050  # 0.5 s @44.1k
    k_cyc = 500    # 500 cykli -> 1000 Hz, zero-mean po pelnych okresach
    t_dc = np.arange(N_dc) / sr
    x_dc0 = 0.5 * np.sin(2 * np.pi * (k_cyc / 0.5) * t_dc)
    dc_modes = []
    for mode in (0, 1, 2, 3):
        y = process_chain(x_dc0, sr, 1000.0, 0.42, mode=mode, sat=True, os=2)
        dc_modes.append(abs(float(np.mean(y[int(0.1 * sr):]))))
    check("brak DC: sinus 1000 Hz (pelne okresy) w 4 trybach - |mean| < 1e-3",
          max(dc_modes) < 1e-3, "max |mean| = %.2e" % max(dc_modes))
    # HP->BP i LP: filtr LP sam przepuszcza staloprad ~1/sqrt(Q), a DC blocker (5 Hz) usuwa offset
    n_dc2 = int(0.5 * sr)
    x_const = np.ones(n_dc2)
    y_hp = process_chain(x_const, sr, 1000.0, 0.42, mode=0, sat=True, os=2)
    y_lp = process_chain(x_const, sr, 1000.0, 0.42, mode=1, sat=True, os=2)
    dc_hp = abs(float(np.mean(y_hp[int(0.25 * sr):])))
    dc_lp_raw = float(np.mean(y_lp[int(0.3 * sr):]))
    dc_lp_out = abs(float(np.mean(dc_block(y_lp, sr)[int(0.35 * sr):])))
    exp_lp = 1.0 / math.sqrt(Qt)
    check("DC: HP->BP blokuje staloprad; LP sam ~1/sqrt(Q), po DC blockerze (5 Hz) |mean|<1e-3",
          dc_hp < 1e-3 and abs(dc_lp_raw - exp_lp) < 0.02 * exp_lp and dc_lp_out < 1e-3,
          "HP mean=%.2e LP raw=%.4f (anal %.4f) LP po DC=%.2e" % (dc_hp, dc_lp_raw, exp_lp, dc_lp_out))

    # asymetryczna szyna (4 piły, zero-mean) + nasycenie w LP generuje offset DC - DC blocker go usuwa
    n_asy = int(0.5 * sr)
    t_asy = np.arange(n_asy) / sr
    x_asy = sum((2.0 * ((f * t_asy) % 1.0) - 1.0) for f in (100.0, 200.0, 300.0, 400.0))
    x_asy -= np.mean(x_asy)
    raw_dc = []
    blk_dc = []
    for mode in range(4):
        y = process_chain(x_asy, sr, 1000.0, 0.42, mode=mode, sat=True, os=2)
        raw_dc.append(abs(float(np.mean(y[int(0.4 * sr):]))))
        yb = dc_block(y, sr)
        blk_dc.append(abs(float(np.mean(yb[int(0.4 * sr):]))))
    check("DC: asymetryczny sygnal (LP: prostowanie w limiterze daje offset) - DC blocker usuwa < 1e-3",
          raw_dc[1] > 0.01 and max(blk_dc) < 1e-3,
          "LP raw |mean|=%.4f, po DC max=%.2e" % (raw_dc[1], max(blk_dc)))

    # headroom: duzy sygnal przy r=1 ograniczony przez limiter (B1=6, B2=8)
    n_hr = int(0.3 * sr)
    t_hr = np.arange(n_hr) / sr
    x_hr = 3.0 * np.sin(2 * np.pi * 1000.0 * t_hr)
    pk_mode0 = float(np.max(np.abs(process_chain(x_hr, sr, 1000.0, 1.0, mode=0, sat=True, os=2)[int(0.1 * sr):])))
    pk_mode1 = float(np.max(np.abs(process_chain(x_hr, sr, 1000.0, 1.0, mode=1, sat=True, os=2)[int(0.1 * sr):])))
    check("headroom: rezonans max (r=1) z wejsciem 3.0 - BP <= B1=6, LP <= B2=8 (stara linia: setki)",
          pk_mode0 <= B1 + 0.05 and pk_mode1 <= B2 + 0.05,
          "BP peak=%.3f LP peak=%.3f" % (pk_mode0, pk_mode1))

    # samooscylacja: r=1 podtrzymuje ograniczona oscylacje o f~fc; r<=0.9928 (presety) wygasa
    n_so = int(2.4 * sr)
    x_so = np.zeros(n_so); x_so[0] = 0.1
    y_so = process_chain(x_so, sr, 1000.0, 1.0, mode=0, sat=True, os=2)
    tail = y_so[-int(0.25 * sr):]
    tail_rms = float(np.sqrt(np.mean(tail ** 2)))
    tail_pk = float(np.max(np.abs(tail)))
    zc = int(np.sum((tail[:-1] < 0) & (tail[1:] >= 0)))
    f_est = zc / (len(tail) / sr)
    check("samooscylacja r=1: ograniczona (peak<=B1), podtrzymana, f ~ fc (1 kHz)",
          np.all(np.isfinite(y_so)) and 0.5 < tail_rms < B1 and tail_pk <= B1 + 0.05
          and abs(f_est - 1000.0) < 30.0,
          "tail_rms=%.3f peak=%.3f f=%.1f Hz meandc=%.4f" % (tail_rms, tail_pk, f_est, float(np.mean(tail))))
    y_dec = process_chain(x_so, sr, 1000.0, 9.63 / 9.7, mode=0, sat=True, os=2)
    tail_dec = y_dec[-int(0.25 * sr):]
    check("samooscylacja wylaczona przy fr=9.63 V (max presetow) - wygaszenie < 1e-4",
          float(np.sqrt(np.mean(tail_dec ** 2))) < 1e-4,
          "tail_rms=%.2e" % float(np.sqrt(np.mean(tail_dec ** 2))))

    # poziom przy skrajnym rezonansie: pelny glos (4 kanaly, domyslne mix/pan, bus ~4 piły) nie wybucha
    n_lv = int(0.16 * sr)
    t_lv = np.arange(n_lv) / sr
    bus = np.zeros(n_lv)
    for div in (1, 2, 3, 4):
        s = 2.0 * ((440.0 / (2 * div) * t_lv) % 1.0) - 1.0
        s_avg = 0.5 * (s + np.roll(s, 1)); s_avg[0] = 0.5 * s[0]
        bus += s_avg
    aux = 2.0 * ((440.0 * 2 ** (4.8 / 1200) * t_lv) % 1.0) - 1.0
    bus += (7.26 / 8.0) * 0.5 * (aux + np.roll(aux, 1))
    mix = [70, 65, 55, 50]; pan = [-40, 40, -20, 20]
    fps = [4.47, 6.64, 6.61, 7.30]; frs = [4.07, 4.53, 3.33, 4.25]; fols = [1, 0, 1, 1]
    L_out = np.zeros(n_lv); R_out = np.zeros(n_lv)
    for i in range(4):
        _, fc = cutoff_from_cv(fps[i], fols[i], 5.0, sr=sr)
        y = process_chain(bus, sr, fc, frs[i] / 9.7, mode=0, sat=True, os=2)
        ang = (pan[i] / 100 + 1) * math.pi / 4
        L_out += y * (mix[i] / 100) * math.cos(ang)
        R_out += y * (mix[i] / 100) * math.sin(ang)
    amp = 0.10
    seg_l = L_out[int(0.05 * sr):] * amp; seg_r = R_out[int(0.05 * sr):] * amp
    pk_def = float(max(np.max(np.abs(seg_l)), np.max(np.abs(seg_r))))
    rms_def = float(np.sqrt(np.mean(np.concatenate([seg_l, seg_r]) ** 2)))
    check("poziom: domyslny glos (Morton, 4 kanaly) po limiterze: peak 0.3..0.65, RMS 0.06..0.14",
          0.30 <= pk_def <= 0.65 and 0.06 <= rms_def <= 0.14,
          "peak=%.3f RMS=%.3f (przed limiterem byloby ~0.73/0.13)" % (pk_def, rms_def))
    pk_hi_sc = 0.0
    for i in range(4):
        _, fc = cutoff_from_cv(fps[i], fols[i], 5.0, sr=sr)
        y = process_chain(bus, sr, fc, 9.5 / 9.7, mode=0, sat=True, os=2) * amp
        pk_hi_sc = max(pk_hi_sc, float(np.max(np.abs(y[int(0.05 * sr):]))))
    check("headroom: przy r~0.98 (9.5 V) pojedynczy kanal <= 1.2 (brak eksplozji Q^1.5)",
          pk_hi_sc <= 1.2, "peak kanalu=%.3f" % pk_hi_sc)

    # ------------------------------------------------------------------ D. wygladzanie / zipper
    sa = smooth_coef(sr)
    tau_est = -1.0 / (sr * math.log(1.0 - sa))
    steps_10ms = int(round(0.010 * sr))
    x10 = 0.0
    for _ in range(steps_10ms):
        x10 += sa * (1.0 - x10)
    for _ in range(int(round(0.040 * sr))):
        x10 += sa * (1.0 - x10)
    check("smoothing: tau=10 ms (w zakresie 5..15 ms)",
          0.005 <= tau_est <= 0.015,
          "tau=%.2f ms" % (tau_est * 1000))
    x1 = 0.0
    for _ in range(steps_10ms):
        x1 += sa * (1.0 - x1)
    x50 = x1
    for _ in range(int(round(0.040 * sr))):
        x50 += sa * (1.0 - x50)
    check("smoothing: odpowiedz skoku 63.2% po 10 ms i >99% po 50 ms",
          abs(x1 - 0.6321) < 0.003 and x50 > 0.99, "10ms=%.4f 50ms=%.5f" % (x1, x50))

    # skok Pitch 2.0 -> 7.0 V w trybie Follow (vn=5 V: fc 1244 -> 3520 Hz) w trakcie sinusoidy 800 Hz
    def run_smooth(smooth, f_in=800.0, amp=0.5, dur=0.3, step_fp=True, step_mode=False):
        n = int(dur * sr)
        t = np.arange(n) / sr
        x = amp * np.sin(2 * np.pi * f_in * t)
        ch = None
        y = np.empty(n)
        for i in range(n):
            if step_fp:
                fp_i = 2.0 if i < int(0.15 * sr) else 7.0
            else:
                fp_i = 4.47
            if i == 0:
                ch = SmoothedChannel(sr, fp_i, 4.2, 1.0, 0)
            else:
                ch.fp = fp_i
            if step_mode:
                ch.ft = 0 if i < int(0.15 * sr) else 3
            y[i] = ch.step(x[i], vn=5.0, smooth=smooth)
        return y, ch

    y_sm, ch_sm = run_smooth(True)
    y_un, ch_un = run_smooth(False)
    i0 = int(0.08 * sr)
    d_sm = float(np.max(np.abs(np.diff(y_sm[i0:]))))
    d_un = float(np.max(np.abs(np.diff(y_un[i0:]))))
    pk_sm = float(np.max(np.abs(y_sm[i0:])))
    pk_un = float(np.max(np.abs(y_un[i0:])))
    check("brak trzaskow: skok Pitch (cutoff) 2->7 V wygladzony 10 ms (dmax >=4x mniejsze, peak mniejszy)",
          d_sm < 0.25 * d_un and pk_sm < 0.75 * pk_un,
          "dmax %.5f vs %.5f, peak %.4f vs %.4f" % (d_sm, d_un, pk_sm, pk_un))

    # rezonans: skok 0 -> 1 (r) bez wygladzania zmienilby Q 0.707 -> 50 w jednej probce
    r_sm = 0.0
    q_first = None
    for i in range(steps_10ms):
        r_sm += sa * (1.0 - r_sm)
        if i == 0:
            q_first = q_from_r(r_sm)
    check("smoothing rezonansu: Q zmienia sie o <1% w pierwszej probce (r 0->1), po 10 ms ~63%",
          abs(q_first / q_from_r(0.0) - 1.0) < 0.01 and abs(r_sm - 0.6321) < 0.003,
          "Q1/Q0=%.4f r(10ms)=%.4f" % (q_first / q_from_r(0.0), r_sm))

    # przelaczenie trybu 0 (HP->BP) -> 3 (Bypass) w trakcie sinusoidy 800 Hz
    y_ms, _ = run_smooth(True, f_in=800.0, amp=0.5, step_fp=False, step_mode=True)
    y_mu, _ = run_smooth(False, f_in=800.0, amp=0.5, step_fp=False, step_mode=True)
    # (tryb 0 -> 3: crossfade wag ft1w0..ft1w2 w 10 ms)
    dm_s = float(np.max(np.abs(np.diff(y_ms[i0:]))))
    dm_u = float(np.max(np.abs(np.diff(y_mu[i0:]))))
    check("brak trzaskow: zmiana trybu filtra (HP->BP -> Bypass) wygladzona w 10 ms",
          dm_s < 0.7 * dm_u, "dmax %.4f vs %.4f" % (dm_s, dm_u))

    # ------------------------------------------------------------------ E. aliasing 2x
    def alias_db(fc, r, f0, amp, mode, os):
        n = 16384
        k0 = round(f0 * n / sr); f0 = k0 * sr / n
        npre = int(0.15 * sr); tot = npre + n
        tt = np.arange(tot) / sr
        x = amp * np.sin(2 * np.pi * f0 * tt)
        y = process_chain(x, sr, fc, r, mode=mode, sat=True, os=os)
        seg = y[npre:npre + n]
        sp = np.abs(np.fft.rfft(seg * np.blackman(n))) ** 2
        hm = np.zeros(len(sp), dtype=bool)
        for m in range(1, 60):
            b = m * k0
            if b >= len(sp):
                break
            hm[max(0, b - 2):min(len(sp), b + 3)] = True
        hm[:5] = True
        return 10 * np.log10(max(sp[~hm].sum(), 1e-30) / max(sp[hm].sum(), 1e-30))

    a1 = alias_db(3000.0, 0.85, 3000.0, 2.0, 0, 1)
    a2 = alias_db(3000.0, 0.85, 3000.0, 2.0, 0, 2)
    b1 = alias_db(5000.0, 0.5, 5000.0, 2.0, 0, 1)
    b2 = alias_db(5000.0, 0.5, 5000.0, 2.0, 0, 2)
    check("2x OS redukuje aliasing w rezonansie (fc=3k r=.85: >=8 dB; fc=5k r=.5: >=5 dB)",
          (a1 - a2) >= 8.0 and (b1 - b2) >= 5.0 and a2 < -70.0 and b2 < -45.0,
          "3k: 1x %.1f dB -> 2x %.1f dB (poprawa %.1f dB); 5k: %.1f -> %.1f dB (%.1f dB)"
          % (a1, a2, a1 - a2, b1, b2, b1 - b2))

    if verbose:
        print("\nCzas: %.1f s" % (time.time() - t_start))
    print("\nRESULT:", "ALL PASS" if ok else "SOME FAILED")
    return ok


if __name__ == "__main__":
    success = run_tests()
    raise SystemExit(0 if success else 1)
