"""Referencyjny model frequency shiftera SSB dla ReMixturTrautonium (Etap 1 planu).

Skrypt jest narzedziem analitycznym i NIE jest ladowany do urzadzenia.
Zawiera:
- optymalizacje wspolczynnikow pary all-pass I/Q dla 44.1/48/88.2/96/192 kHz,
- zamrozone tabele wspolczynnikow uzywane przez gen_core.genexpr,
- model numeryczny toru: LPF wejsciowy 2-pole, para I/Q, modulator SSB,
  LFO, wygladzanie f_eff i mix, HP 15 Hz na sciezce mokrej,
- testy referencyjne z sekcji 3.3/4.1/Etapu 1 planu.

Uruchomienie:
    python analysis/fs_reference.py            # testy na zamrozonych tabelach
    python analysis/fs_reference.py --design   # przeliczenie tabel (wymaga scipy)
"""
from __future__ import annotations

import argparse
import math
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np

# ---------------------------------------------------------------------------
# Zamrozone wspolczynniki all-pass (6 sekcji na galaz, transposed DF2):
#   H(z) = (z^-1 - a) / (1 - a z^-1)
# Galaz A daje I, galaz B daje Q; faza(A) - faza(B) ~ +90 deg w 20 Hz..16 kHz.
# Wyliczone przez optimize_network() i zaokraglone do 8 miejsc po przecinku.
# ---------------------------------------------------------------------------
SAMPLE_RATES = (44100, 48000, 88200, 96000, 192000)

COEFFS = {
    44100: {
        "A": [-0.68002300, 0.21465450, 0.73764760, 0.92928020, 0.98222270, 0.99598510],
        "B": [-0.19001820, 0.52796260, 0.86167340, 0.96441490, 0.99123080, 0.99884290],
    },
    48000: {
        "A": [-0.62310370, 0.29880970, 0.77195120, 0.93825710, 0.98423060, 0.99638530],
        "B": [-0.09664570, 0.58641420, 0.87978070, 0.99215420, 0.96870670, 0.99895510],
    },
    88200: {
        "A": [-0.26635410, 0.63122130, 0.89232030, 0.97074390, 0.99221890, 0.99814390],
        "B": [0.33754440, 0.79822100, 0.94357270, 0.98490280, 0.99603980, 0.99945880],
    },
    96000: {
        "A": [-0.21919960, 0.65983950, 0.90164110, 0.97330080, 0.99288650, 0.99829990],
        "B": [0.38082780, 0.81511900, 0.94850980, 0.98621240, 0.99637570, 0.99950410],
    },
    192000: {
        "A": [0.15205470, 0.82256820, 0.95155100, 0.98696230, 0.99650820, 0.99915970],
        "B": [0.65014540, 0.90724080, 0.97482230, 0.99325510, 0.99821410, 0.99975450],
    },
}

FSHIFT_MIN, FSHIFT_MAX = -5000.0, 3000.0
FINE_MIN, FINE_MAX = -100.0, 100.0
MIX_MIN, MIX_MAX = 0.0, 100.0
MOD_MIN, MOD_MAX = 0.0, 500.0
RATE_MIN, RATE_MAX = 0.05, 10.0


def nearest_table_rate(sr: float) -> int:
    """Najblizsza tabela wspolczynnikow (jak wybor w genexpr)."""
    thresholds = (46050, 68100, 92100, 144000)
    for rate, thr in zip(SAMPLE_RATES[:-1], thresholds):
        if sr < thr:
            return rate
    return SAMPLE_RATES[-1]


def optimize_network(fs: int, n_sections: int = 6, fmin: float = 20.0,
                     fmax: float | None = None, nfreq: int = 600):
    """Optymalizuje wspolczynniki A/B minimalizujac blad fazy 90 deg.

    Pasmo optymalizacji: 20 Hz..min(16 kHz, 0.45*fs); mniejsze wagi ponizej
    30 Hz, wieksze w 20..80 Hz (kryterium 3.3 planu).
    """
    from scipy.optimize import least_squares

    if fmax is None:
        fmax = min(16000.0, 0.45 * fs)
    freqs = np.geomspace(fmin, fmax, nfreq)
    w = 2.0 * np.pi * freqs / fs
    wt = np.ones_like(freqs)
    wt[freqs < 80.0] = 2.0
    wt[freqs < 30.0] = 0.5

    def ap_phase(wv, a):
        z = np.exp(-1j * wv)
        return np.unwrap(np.angle((z - a) / (1.0 - a * z)))

    def resid(x):
        A, B = x[:n_sections], x[n_sections:]
        pd = sum(ap_phase(w, a) for a in A) - sum(ap_phase(w, b) for b in B)
        return (np.degrees(pd) - 90.0) * wt

    x0 = np.concatenate([
        np.tanh(np.linspace(-(2.0 * np.pi * fmin / fs) * 300.0, 2.0, n_sections)),
        np.tanh(np.linspace(-0.7, 2.5, n_sections)),
    ])
    lb = np.full(2 * n_sections, -0.99999)
    ub = np.full(2 * n_sections, 0.99999)
    res = least_squares(resid, x0, bounds=(lb, ub), max_nfev=5000,
                        ftol=1e-14, xtol=1e-14, gtol=1e-14)
    return res.x[:n_sections], res.x[n_sections:]


def phase_diff_deg(freqs, fs: float, coeffs=None):
    """Roznica fazy A - B (deg) dla tabeli (domyslnie najblizsza fs)."""
    coeffs = coeffs or COEFFS[nearest_table_rate(fs)]
    w = 2.0 * np.pi * np.asarray(freqs, dtype=float) / fs
    z = np.exp(-1j * w)
    pa = np.zeros_like(w)
    pb = np.zeros_like(w)
    for a in coeffs["A"]:
        pa += np.unwrap(np.angle((z - a) / (1.0 - a * z)))
    for b in coeffs["B"]:
        pb += np.unwrap(np.angle((z - b) / (1.0 - b * z)))
    return np.degrees(pa - pb)


def group_delay_samples(freqs, fs: float, coeffs=None):
    """Opoznienie grupowe kaskady A/B w probkach (wzor analityczny)."""
    coeffs = coeffs or COEFFS[nearest_table_rate(fs)]
    w = 2.0 * np.pi * np.asarray(freqs, dtype=float) / fs
    out = {}
    for name in ("A", "B"):
        gd = np.zeros_like(w)
        for a in coeffs[name]:
            gd += (1.0 - a * a) / (1.0 - 2.0 * a * np.cos(w) + a * a)
        out[name] = gd
    return out


def suppression_db_from_phase_error(err_deg: float) -> float:
    """Tlumienie niepozadanej wstegi (dodatnie dB) z bledu fazy 90 deg."""
    return -20.0 * math.log10(max(math.tan(math.radians(abs(err_deg)) / 2.0), 1e-12))


@dataclass
class ShifterState:
    fs: int
    aL: list = field(default_factory=list)
    bL: list = field(default_factory=list)
    aR: list = field(default_factory=list)
    bR: list = field(default_factory=list)
    lpL1: float = 0.0
    lpL2: float = 0.0
    lpR1: float = 0.0
    lpR2: float = 0.0
    hplL: float = 0.0
    hplR: float = 0.0
    fsph: float = 0.0
    fslfo: float = 0.0
    feffs: float = 0.0
    fmixs: float = 0.0

    @classmethod
    def create(cls, sr: int):
        coeffs = COEFFS[nearest_table_rate(sr)]
        return cls(fs=sr,
                   aL=[0.0] * len(coeffs["A"]), bL=[0.0] * len(coeffs["B"]),
                   aR=[0.0] * len(coeffs["A"]), bR=[0.0] * len(coeffs["B"]))


def process_block(xL, xR, sr: int, fshift=0.0, ffine=0.0, fmix=0.0,
                  fmod=0.0, frate=0.5, state: ShifterState | None = None):
    """Model probka po probce identyczny z torem w gen_core.genexpr."""
    xL = np.asarray(xL, dtype=float)
    xR = np.asarray(xR, dtype=float)
    if state is None:
        state = ShifterState.create(sr)
    coeffs = COEFFS[nearest_table_rate(sr)]
    fa, fb = coeffs["A"], coeffs["B"]
    sr = float(sr)

    # wspolczynniki LPF 2-pole (dwa 1-pole) 15 kHz ograniczone do 0.45*sr
    fc = 15000.0
    if fc > 0.45 * sr:
        fc = 0.45 * sr
    lpa = 1.0 - math.exp(-2.0 * math.pi * fc / sr)
    hpa = 1.0 - math.exp(-2.0 * math.pi * 15.0 / sr)
    feffa = 1.0 - math.exp(-1.0 / (0.006 * sr))
    fmixa = 1.0 - math.exp(-1.0 / (0.005 * sr))

    fshift = min(max(float(fshift), FSHIFT_MIN), FSHIFT_MAX)
    ffine = min(max(float(ffine), FINE_MIN), FINE_MAX)
    fmod = min(max(float(fmod), MOD_MIN), MOD_MAX)
    frate = min(max(float(frate), RATE_MIN), RATE_MAX)
    mix_target = min(max(float(fmix) / 100.0, 0.0), 1.0)

    outL = np.empty_like(xL)
    outR = np.empty_like(xR)
    for i in range(len(xL)):
        # LFO swobodnie biegnacy
        state.fslfo += frate / sr
        if state.fslfo >= 1.0:
            state.fslfo -= 1.0
        lfo = math.sin(2.0 * math.pi * state.fslfo)
        fefft = fshift + ffine + fmod * lfo
        if fefft > FSHIFT_MAX:
            fefft = FSHIFT_MAX
        elif fefft < FSHIFT_MIN:
            fefft = FSHIFT_MIN
        state.feffs += feffa * (fefft - state.feffs)

        state.fmixs += fmixa * (mix_target - state.fmixs)

        state.fsph += state.feffs / sr
        state.fsph -= math.floor(state.fsph)
        co = math.cos(2.0 * math.pi * state.fsph)
        so = math.sin(2.0 * math.pi * state.fsph)

        inL = float(xL[i])
        inR = float(xR[i])

        # LPF wejsciowy 2-pole
        state.lpL1 += lpa * (inL - state.lpL1)
        state.lpL2 += lpa * (state.lpL1 - state.lpL2)
        state.lpR1 += lpa * (inR - state.lpR1)
        state.lpR2 += lpa * (state.lpR1 - state.lpR2)

        # galaz A (I) i B (Q), transposed DF2
        def ap_chain(x, coeffs_list, states):
            y = x
            for k, a in enumerate(coeffs_list):
                s = states[k]
                out = -a * y + s
                states[k] = y + a * out
                y = out
            return y

        iL = ap_chain(state.lpL2, fa, state.aL)
        qL = ap_chain(state.lpL2, fb, state.bL)
        iR = ap_chain(state.lpR2, fa, state.aR)
        qR = ap_chain(state.lpR2, fb, state.bR)

        wetL = iL * co - qL * so
        wetR = iR * co - qR * so
        dampL = wetL - state.hplL
        state.hplL += hpa * dampL
        wetLh = dampL
        dampR = wetR - state.hplR
        state.hplR += hpa * dampR
        wetRh = dampR

        outL[i] = inL * (1.0 - state.fmixs) + wetLh * state.fmixs
        outR[i] = inR * (1.0 - state.fmixs) + wetRh * state.fmixs
    return outL, outR


def tone_amplitude(x, fs: float, freq: float):
    """Amplituda pojedynczego preznka (okno Hanna, projekcja na e^{j2pi f t})."""
    n = len(x)
    w = np.hanning(n)
    t = np.arange(n) / fs
    c = np.sum(x * w * np.exp(-1j * 2.0 * np.pi * freq * t))
    return 2.0 * abs(c) / np.sum(w)


def measure_suppression_db(fs: int, f_in: float, shift: float,
                           settle_s: float = 0.25, meas_s: float = 0.8) -> float:
    """Tlumienie niepozadanej wstegi dla sinusu i przesuniecia shift (Mix=100)."""
    n_set = int(settle_s * fs)
    n_meas = int(meas_s * fs)
    n = n_set + n_meas
    t = np.arange(n) / fs
    x = np.sin(2.0 * np.pi * f_in * t)
    y, _ = process_block(x, x, fs, fshift=shift, fmix=100.0)
    seg = y[n_set:]
    f_des = abs(f_in + shift)
    f_unw = abs(f_in - shift)
    if f_des < 5.0:
        return -999.0
    a_des = tone_amplitude(seg, fs, f_des)
    a_unw = tone_amplitude(seg, fs, f_unw) if f_unw >= 5.0 else 0.0
    return 20.0 * math.log10(max(a_unw / max(a_des, 1e-12), 1e-12))


def band_metrics(fs: int):
    """Metryki fazy, tlumienia wstegi i opoznienia grupowego."""
    fmin = 20.0
    fmax = min(16000.0, 0.45 * fs)
    f = np.geomspace(fmin, fmax, 2000)
    pd = phase_diff_deg(f, fs)
    err = np.abs(pd - 90.0)
    res = {}
    for name, lo, hi in (("80-16k", 80.0, min(16000.0, 0.45 * fs)),
                         ("30-80", 30.0, 80.0), ("20-30", 20.0, 30.0)):
        m = (f >= lo) & (f <= hi)
        if m.any():
            res[name] = (float(err[m].max()), suppression_db_from_phase_error(float(err[m].max())))
    gd = group_delay_samples([30.0, 80.0, 1000.0, 4000.0, 16000.0], fs)
    return res, gd, pd, f


def check_genexpr_sync():
    """Sprawdza, ze tabele i nazwy parametrow w genexpr zgadzaja sie z modelem."""
    code = (Path(__file__).resolve().parent.parent / "gen_core.genexpr").read_text(encoding="utf-8")
    missing = []
    for fs in SAMPLE_RATES:
        for branch in ("A", "B"):
            for c in COEFFS[fs][branch]:
                if ("%.8f" % c) not in code:
                    missing.append((fs, branch, c))
    old = [k for k in ("psamt", "psmix", "psmod", "pspm", "psfreq", "psph", "psmph", "psdL", "psdR")
           if k in code]
    new = [k for k in ("fshift", "ffine", "fmix", "fmod", "frate") if k not in code]
    return (not missing) and (not old) and (not new), (missing, old, new)


def run_tests(verbose=True):
    ok = True
    def check(name, cond, detail=""):
        nonlocal ok
        if not cond:
            ok = False
        if verbose:
            print(("PASS" if cond else "FAIL"), name, detail)

    sync_ok, sync_detail = check_genexpr_sync()
    check("genexpr tabele/parametry zgodne z modelem referencyjnym", sync_ok, str(sync_detail))

    # 1) parametry sieci all-pass dla wszystkich sample rate
    for fs in SAMPLE_RATES:
        res, gd, pd, f = band_metrics(fs)
        e80, s80 = res["80-16k"]
        e30, s30 = res["30-80"]
        check(f"allpass fs={fs} phase 80Hz-16kHz", e80 <= 3.0, f"max err {e80:.3f} deg, {s80:.1f} dB")
        check(f"allpass fs={fs} suppression 80Hz-16kHz >= 30 dB", s80 >= 30.0, f"{s80:.1f} dB")
        check(f"allpass fs={fs} phase 30-80Hz", e30 <= 8.0, f"max err {e30:.3f} deg, {s30:.1f} dB")
        check(f"allpass fs={fs} suppression 30-80Hz >= 20 dB", s30 >= 20.0, f"{s30:.1f} dB")
        # latencja midband (opoznienie grupowe)
        gdmA = gd["A"]
        check(f"allpass fs={fs} latency @1kHz <= 2 ms",
              gdmA[2] / fs * 1000.0 <= 2.0, f"{gdmA[2] / fs * 1000.0:.3f} ms")
        check(f"allpass fs={fs} latency @4kHz <= 2 ms",
              gdmA[3] / fs * 1000.0 <= 2.0, f"{gdmA[3] / fs * 1000.0:.3f} ms")

    # 2) podstawowe przesuniecia +200 / -200 Hz przy 1 kHz
    fs = 44100
    for shift, target in ((200.0, 1200.0), (-200.0, 800.0)):
        supp = measure_suppression_db(fs, 1000.0, shift)
        check(f"1 kHz shift {shift:+.0f} -> {target:.0f} Hz, unwanted <= -30 dB",
              supp <= -30.0, f"{supp:.1f} dB")
        # dodatkowo sprawdz czestotliwosc i amplituda
        t = np.arange(int(1.5 * fs)) / fs
        x = np.sin(2.0 * np.pi * 1000.0 * t)
        y, _ = process_block(x, x, fs, fshift=shift, fmix=100.0)
        seg = y[int(0.3 * fs):]
        a_t = tone_amplitude(seg, fs, target)
        a_w = tone_amplitude(seg, fs, abs(1000.0 - shift))
        check(f"1 kHz shift {shift:+.0f} amplitude at {target:.0f} Hz",
              a_t > 0.5 and a_w / a_t < 0.032, f"target {a_t:.3f}, unwanted {a_w:.3f}")

    # 3) odbicie przy delta f < 0: 1 kHz -1200 -> 200, 400 -1200 -> 800
    for fin, fout in ((1000.0, 200.0), (400.0, 800.0)):
        supp = measure_suppression_db(fs, fin, -1200.0)
        t = np.arange(int(1.5 * fs)) / fs
        x = np.sin(2.0 * np.pi * fin * t)
        y, _ = process_block(x, x, fs, fshift=-1200.0, fmix=100.0)
        seg = y[int(0.3 * fs):]
        a_out = tone_amplitude(seg, fs, fout)
        check(f"reflection {fin:.0f} Hz -1200 Hz -> {fout:.0f} Hz",
              supp <= -30.0 and a_out > 0.5, f"unwanted {supp:.1f} dB, amp {a_out:.3f}")

    # 4) przyklad historyczny: 200+400 Hz, +400 Hz -> 600+800 Hz (3:4)
    t = np.arange(int(1.5 * fs)) / fs
    x = np.sin(2.0 * np.pi * 200.0 * t) + np.sin(2.0 * np.pi * 400.0 * t)
    y, _ = process_block(x, x, fs, fshift=400.0, fmix=100.0)
    seg = y[int(0.3 * fs):]
    a600 = tone_amplitude(seg, fs, 600.0)
    a800 = tone_amplitude(seg, fs, 800.0)
    a200 = tone_amplitude(seg, fs, 200.0)
    a400 = tone_amplitude(seg, fs, 400.0)
    freq_ratio = 800.0 / 600.0
    check("200+400 Hz +400 Hz -> 600+800 Hz (3:4)",
          a600 > 0.5 and a800 > 0.5 and abs(freq_ratio - 4.0 / 3.0) < 1e-9
          and a200 < 0.05 * a600 and a400 < 0.05 * a600,
          f"600={a600:.3f}, 800={a800:.3f}, 800/600={freq_ratio:.3f}")

    # 5) Fine +10 Hz przy Shift=0 -> 1010 Hz
    t = np.arange(int(1.5 * fs)) / fs
    x = np.sin(2.0 * np.pi * 1000.0 * t)
    y, _ = process_block(x, x, fs, fshift=0.0, ffine=10.0, fmix=100.0)
    seg = y[int(0.3 * fs):]
    a1010 = tone_amplitude(seg, fs, 1010.0)
    a990 = tone_amplitude(seg, fs, 990.0)
    check("Fine +10 Hz -> 1010 Hz", a1010 > 0.9 and a990 < 0.05, f"1010={a1010:.3f}, 990={a990:.3f}")

    # 6) clamp sumy Shift+Fine do +3000 Hz
    y, _ = process_block(np.zeros(1000), np.zeros(1000), fs, fshift=3000.0, ffine=100.0)
    # test samej logiki clamp w modelu: stan feffs po dluzszym biegu
    t = np.arange(int(0.2 * fs)) / fs
    x = np.sin(2.0 * np.pi * 1000.0 * t)
    st = ShifterState.create(fs)
    y, _ = process_block(x, x, fs, fshift=3000.0, ffine=100.0, fmix=100.0, state=st)
    check("Shift+Fine clamp do +3000 Hz", abs(st.feffs - 3000.0) < 0.1, f"feff={st.feffs:.2f}")

    # 7) Mix=0 identycznosc z sygnalem suchym (0 dodatkowej latencji)
    rng = np.random.default_rng(1234)
    n = 4096
    xL = rng.standard_normal(n) * 0.3
    xR = rng.standard_normal(n) * 0.3
    yL, yR = process_block(xL, xR, fs, fshift=1200.0, fmix=0.0)
    check("Mix=0 dry identity", np.max(np.abs(yL - xL)) == 0.0 and np.max(np.abs(yR - xR)) == 0.0)

    # 8) Mix=100 tylko SSB, Mix=50 obecne obie wstegi
    t = np.arange(int(1.2 * fs)) / fs
    x = np.sin(2.0 * np.pi * 1000.0 * t)
    y100, _ = process_block(x, x, fs, fshift=200.0, fmix=100.0)
    y50, _ = process_block(x, x, fs, fshift=200.0, fmix=50.0)
    s100 = y100[int(0.3 * fs):]
    s50 = y50[int(0.3 * fs):]
    a100_1k = tone_amplitude(s100, fs, 1000.0)
    a50_1k = tone_amplitude(s50, fs, 1000.0)
    a50_1200 = tone_amplitude(s50, fs, 1200.0)
    check("Mix=100 brak 1 kHz", a100_1k < 0.03, f"1k={a100_1k:.3f}")
    check("Mix=50 ma 1 kHz i 1,2 kHz", a50_1k > 0.4 and a50_1200 > 0.4,
          f"1k={a50_1k:.3f}, 1.2k={a50_1200:.3f}")

    # 9) brak DC (HP 15 Hz na sciezce mokrej); wejscie stale i sinus
    t = np.arange(int(1.0 * fs)) / fs
    xdc = np.ones_like(t)
    ydc, _ = process_block(xdc, xdc, fs, fshift=0.0, fmix=100.0)
    dc = abs(float(np.mean(ydc[int(0.3 * fs):])))
    check("brak DC na wyjsciu mokrym", dc < 1e-3, f"DC={dc:.2e}")

    # wejscie 200 Hz, shift -200 Hz -> skladowa 0 Hz usunieta przez HP
    xdc2 = np.sin(2.0 * np.pi * 200.0 * t)
    ydc2, _ = process_block(xdc2, xdc2, fs, fshift=-200.0, fmix=100.0)
    dc2 = abs(float(np.mean(ydc2[int(0.3 * fs):])))
    check("brak skladowej DC przy shift=-f_in", dc2 < 1e-3, f"DC={dc2:.2e}")

    # 10) headroom przy Mix=50 (O+U) pelna skala sinus
    x = np.sin(2.0 * np.pi * 1000.0 * t)
    y50, _ = process_block(x, x, fs, fshift=200.0, fmix=50.0)
    peak = float(np.max(np.abs(y50[int(0.3 * fs):])))
    check("headroom Mix=50 (peak <= 1.01)", peak <= 1.01, f"peak={peak:.3f}")

    # 11) LFO: Mod=100, Rate=1 Hz -> chwilowe delta f oscyluje wokol Shift
    x = np.zeros(int(1.1 * fs))
    t = np.arange(len(x)) / fs
    st = ShifterState.create(fs)
    y, _ = process_block(x, np.zeros_like(x), fs, fshift=0.0, fmod=100.0, frate=1.0,
                         fmix=100.0, state=st)
    # odczyt w stanie koncowym: fslfo ~ 0.1; dodatkowo zbadaj model feff przez symulacje
    # bezposrednio: po pelnym okresie LFO amplituda chwilowego feff wraca do Shift.
    # (stan zapisuje tylko ostatnia wartosc; sprawdzimy zakres przez maly helper)
    st2 = ShifterState.create(fs)
    vals = []
    for i in range(len(x)):
        # ta sama logika co w process_block, odczyt f_effs po kazdej probce
        y1, _ = process_block(x[i:i + 1], np.zeros(1), fs, fshift=0.0, fmod=100.0,
                              frate=1.0, fmix=100.0, state=st2)
        if i % max(1, int(fs / 100)) == 0:
            vals.append(st2.feffs)
    check("LFO: chwilowe delta f oscyluje wokol Shift",
          max(vals) > 90.0 and min(vals) < -90.0, f"min={min(vals):.1f}, max={max(vals):.1f}")

    # 12) param sample rate: test tonu 1k +200 na kazdym fs
    for fsr in SAMPLE_RATES:
        supp = measure_suppression_db(fsr, 1000.0, 200.0, settle_s=0.2, meas_s=0.5)
        check(f"tone suppression fs={fsr} 1k +200 Hz", supp <= -30.0, f"{supp:.1f} dB")

    print("\nRESULT:", "ALL PASS" if ok else "SOME FAILED")
    return ok


def print_design():
    for fs in SAMPLE_RATES:
        res, gd, pd, f = band_metrics(fs)
        print(f"\nfs={fs} Hz")
        for name, (err, supp) in res.items():
            print(f"  {name:>6}: max phase err {err:.3f} deg, suppression {supp:.1f} dB")
        f0s = [30.0, 80.0, 1000.0, 4000.0, 16000.0]
        gda = group_delay_samples(f0s, fs)["A"]
        gdb = group_delay_samples(f0s, fs)["B"]
        for f0, ga, gb in zip(f0s, gda, gdb):
            print(f"  group delay @ {f0:>5.0f} Hz: A={ga:.2f} spl ({ga / fs * 1000:.3f} ms), "
                  f"B={gb:.2f} spl ({gb / fs * 1000:.3f} ms)")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--design", action="store_true", help="przelicz tabele wspolczynnikow")
    args = ap.parse_args()
    if args.design:
        for fsr in SAMPLE_RATES:
            A, B = optimize_network(fsr)
            print(fs, "A =", [round(float(x), 8) for x in A])
            print(fs, "B =", [round(float(x), 8) for x in B])
    else:
        ok = run_tests()
        raise SystemExit(0 if ok else 1)
