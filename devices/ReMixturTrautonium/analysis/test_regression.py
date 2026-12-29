"""Test regresyjny DSP frequency shiftera SSB (ReMixturTrautonium).

Krotki, powtarzalny (stalowe dane wejsciowe, bez losowosci) test, ktory chroni
brzmienie i stabilnosc FS przy kolejnych zmianach w gen_core.genexpr:
1. zgodnosc tabel/parametrow genexpr z modelem referencyjnym (check_genexpr_sync),
2. brak trzaskow i ciaglosc przy skokowych zmianach Mix 0<->100% i Shift 0<->+/-500 Hz
   w modelu z wygladzaniem (max |delta probki| nie wiekszy niz w stanie ustalonym
   z tolerancja, brak NaN/inf, brak DC),
3. stabilnosc/headroom Mix 50% (pelna skala, bez clippingu), brak DC i skrajne Shift.

Model DSP pochodzi z fs_reference.py (probka po probce, 1:1 z gen_core.genexpr).

Uruchomienie:
    python analysis/test_regression.py
    python devices/ReMixturTrautonium/analysis/test_regression.py
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fs_reference as fsr  # noqa: E402

FS = 44100
SEG_S = 0.25          # czas plateau miedzy skokami parametrow (>> tau 5-6 ms)
STEP_TOL = 1.10       # dopuszczalny zapas max |delta| wzgledem stanu ustalonego
DC_MAX = 1e-3         # maks. |srednia| na wyjsciu (AC)


def _two_tone(n: int, sr: int = FS):
    """Deterministyczny sygnal testowy: 1 kHz + 250 Hz (amp. 0,5 kazdy)."""
    t = np.arange(n) / sr
    x = 0.5 * np.sin(2.0 * np.pi * 1000.0 * t) + 0.5 * np.sin(2.0 * np.pi * 250.0 * t)
    return x.copy(), x.copy()


def _max_step(x) -> float:
    return float(np.max(np.abs(np.diff(np.asarray(x, dtype=float)))))


def _steady_max_step(fshift: float, fmix: float, sr: int = FS) -> float:
    """Max |delta probki| w stanie ustalonym dla stalych parametrow."""
    n = int(0.8 * sr)
    xL, xR = _two_tone(n, sr)
    yL, yR = fsr.process_block(xL, xR, sr, fshift=fshift, fmix=fmix)
    start = int(0.3 * sr)
    return max(_max_step(yL[start:]), _max_step(yR[start:]))


def test_genexpr_sync():
    ok, (missing, old, new) = fsr.check_genexpr_sync()
    return ok, f"missing={len(missing)}, old={old}, new={new}"


def test_param_steps():
    """Skoki Mix 0<->100% i Shift 0<->+/-500 Hz na ciaglym sygnale."""
    sr = FS
    n_seg = int(SEG_S * sr)
    # (fshift, fmix) kolejnych segmentow; kazda granica to skok parametrow
    seq = [
        (0.0, 0.0),      # sucho
        (0.0, 100.0),    # Mix 0 -> 100
        (500.0, 100.0),  # Shift 0 -> +500 (mokro)
        (-500.0, 100.0), # Shift +500 -> -500 (mokro)
        (0.0, 100.0),    # Shift -500 -> 0 (mokro)
        (0.0, 0.0),      # Mix 100 -> 0
        (-500.0, 0.0),   # Shift 0 -> -500 (sucho)
        (-500.0, 100.0), # Mix 0 -> 100 (ze Shift -500)
        (500.0, 100.0),  # Shift -500 -> +500 (mokro)
        (500.0, 0.0),    # Mix 100 -> 0
    ]
    n_total = n_seg * len(seq)
    x = _two_tone(n_total, sr)[0]
    st = fsr.ShifterState.create(sr)
    yL = np.empty(n_total)
    yR = np.empty(n_total)
    for k, (fshift, fmix) in enumerate(seq):
        i0 = k * n_seg
        outL, outR = fsr.process_block(x[i0:i0 + n_seg], x[i0:i0 + n_seg], sr,
                                       fshift=fshift, fmix=fmix, state=st)
        yL[i0:i0 + n_seg] = outL
        yR[i0:i0 + n_seg] = outR

    finite = bool(np.all(np.isfinite(yL)) and np.all(np.isfinite(yR)))
    dc = max(abs(float(np.mean(yL))), abs(float(np.mean(yR))))
    max_step = max(_max_step(yL), _max_step(yR))

    # stan ustalony dla wszystkich stanow wystepujacych w sekwencji
    # (Mix=0 to identycznosc sucha niezaleznie od Shift)
    steady_states = [(0.0, 0.0), (0.0, 100.0), (500.0, 100.0), (-500.0, 100.0)]
    ref_step = max(_steady_max_step(f, m, sr) for f, m in steady_states)
    limit = ref_step * STEP_TOL
    ok = finite and dc < DC_MAX and max_step <= limit
    detail = (f"max|dy|={max_step:.5f} (ustalony {ref_step:.5f}, limit {limit:.5f}), "
              f"DC={dc:.2e}, finite={finite}")
    return ok, detail


def test_mix50_headroom_dc():
    """Mix 50% (O+U): headroom pelnej skali, brak DC, stabilnosc i skrajny Shift."""
    sr = FS
    n = int(1.0 * sr)
    t = np.arange(n) / sr
    x = np.sin(2.0 * np.pi * 1000.0 * t)  # pelna skala, 1 kHz
    start = int(0.3 * sr)
    peak_max = 0.0
    dc_max = 0.0
    rms_min = 1e9
    finite = True
    for shift in (200.0, -200.0, 500.0, -500.0):
        yL, yR = fsr.process_block(x, x, sr, fshift=shift, fmix=50.0)
        for y in (yL, yR):
            finite = finite and bool(np.all(np.isfinite(y)))
            seg = y[start:]
            peak_max = max(peak_max, float(np.max(np.abs(seg))))
            dc_max = max(dc_max, abs(float(np.mean(seg))))
            rms_min = min(rms_min, float(np.sqrt(np.mean(seg * seg))))
    headroom_ok = finite and peak_max <= 1.01 and rms_min > 0.1 and dc_max < DC_MAX

    # stabilnosc przy skrajnych Shift (clamp -5000/+3000 Hz), Mix 100% i 50%
    ext_peak = 0.0
    ext_finite = True
    for shift in (-5000.0, 3000.0):
        for mix in (100.0, 50.0):
            yL, yR = fsr.process_block(x, x, sr, fshift=shift, fmix=mix)
            for y in (yL, yR):
                ext_finite = ext_finite and bool(np.all(np.isfinite(y)))
                ext_peak = max(ext_peak, float(np.max(np.abs(y[start:]))))
    extreme_ok = ext_finite and ext_peak <= 1.05

    ok = headroom_ok and extreme_ok
    detail = (f"Mix50 peak={peak_max:.4f} (<=1.01), min RMS={rms_min:.3f}, DC={dc_max:.2e}; "
              f"skrajny Shift peak={ext_peak:.4f} (<=1.05), finite={ext_finite}")
    return ok, detail


def run_tests(verbose: bool = True) -> bool:
    ok = True
    tests = [
        ("genexpr tabele/parametry zgodne z modelem", test_genexpr_sync),
        ("brak trzaskow przy skokach Mix/Shift (ciaglosc, DC, NaN/inf)", test_param_steps),
        ("Mix 50%: headroom, brak DC, stabilnosc i skrajny Shift", test_mix50_headroom_dc),
    ]
    for name, fn in tests:
        passed, detail = fn()
        ok = ok and passed
        if verbose:
            print("PASS" if passed else "FAIL", name, "-", detail)
    if verbose:
        print("\nRESULT:", "ALL PASS" if ok else "SOME FAILED")
    return ok


if __name__ == "__main__":
    raise SystemExit(0 if run_tests() else 1)
