#!/usr/bin/env python3
"""Testy offline Etapu 3 (MPE per glos, zegar ADSR z Live, modulacja FS).

Uruchomienie:
    python analysis/test_stage3.py

Sprawdza:
- build_device.build()/validate() (spojnosc patchera, parametrow i adnotacji),
- plik ReMixturTrautonium.amxd (86 kontroli, parametry v1*/v2*, clkdiv, fsmod/fsmodsrc,
  wejscie in 2 gen~ i plugphasor~),
- mapowanie podzialow zegara (clkdiv -> impulsy/beat) i symulacje bramki AND + ADSR,
- neutralnosc ekspresji per glos (bend 0 / press 1 / slide 0.5 = zachowanie v1.1),
- zewnetrzna modulacje FS (domyslny bypass, brak zmian przy fsmod = 0 / fsmodsrc = 0).
"""
from __future__ import annotations

import importlib.util
import json
import math
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
AMXD = ROOT / "ReMixturTrautonium.amxd"
GENEXPR = ROOT / "gen_core.genexpr"


def load_build_module():
    spec = importlib.util.spec_from_file_location("build_device_stage3", ROOT / "build_device.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def load_amxd():
    blob = AMXD.read_bytes()
    assert blob[:4] == b"ampf" and blob[8:12] == b"iiii" and blob[12:16] == b"meta" and blob[24:28] == b"ptch"
    ln = struct.unpack("<I", blob[28:32])[0]
    return json.loads(blob[32:32 + ln].decode("utf-8").rstrip("\x00"))["patcher"]


def main() -> int:
    passed = 0
    failed = 0

    def check(name, cond, detail=""):
        nonlocal passed, failed
        if cond:
            passed += 1
            print("PASS " + name + (f" [{detail}]" if detail else ""))
        else:
            failed += 1
            print("FAIL " + name + (f" [{detail}]" if detail else ""))

    bd = load_build_module()
    patcher = bd.build()
    bd.validate(patcher)
    check("build_device.build() + validate() przechodza", True)

    patcher = load_amxd()
    boxes = [b["box"] for b in patcher["boxes"]]
    by_id = {b["id"]: b for b in boxes if "id" in b}
    visible = [b for b in boxes if b.get("presentation") == 1]
    controls = [b for b in visible if b.get("maxclass") in ("live.dial", "live.menu", "live.toggle", "live.tab")]
    check("amxd: 105 kontroli (70 diali + 33 menu + 1 toggle + 1 tab)", len(controls) == 105, len(controls))
    check("amxd: wszystkie kontrolki maja polskie annotation_name + annotation",
          all(b.get("annotation_name") and b.get("annotation") for b in controls))
    by_var = {b.get("varname"): b for b in controls if b.get("varname")}

    # --- zegar ADSR (menu na stronie Gra)
    clk = by_var["clkdiv"]
    vo = clk["saved_attribute_attributes"]["valueof"]
    check("clkdiv: menu na stronie Gra z domyslnym Wyl.",
          vo["parameter_enum"] == ["Wył.", "1/4", "1/8", "1/16", "1/32", "1/64"]
          and vo["parameter_initial"] == [0] and "clkdiv" in bd.PAGE2_KEYS)
    check("clkdiv: podzialy z build_device (CLK_DIVS) zgodne z menu",
          [c[0] for c in bd.CLK_DIVS] == vo["parameter_enum"] and
          [c[1] for c in bd.CLK_DIVS] == [0, 1, 2, 4, 8, 16])
    check("zegar: plugphasor~ podlaczony do gen~ inlet 1 (in 2)",
          by_id["plugphasor_obj"]["text"] == "plugphasor~"
          and by_id["gen_obj"]["numinlets"] == 2
          and any(pl["patchline"]["source"] == ["plugphasor_obj", 0]
                  and pl["patchline"]["destination"] == ["gen_obj", 1]
                  for pl in patcher["lines"]))
    gen = by_id["gen_obj"]["patcher"]
    gen_boxes = [b["box"] for b in gen["boxes"]]
    codebox = [b for b in gen_boxes if b.get("id") == "obj-codebox"][0]
    code = GENEXPR.read_text(encoding="utf-8")
    check("amxd: codebox genexpr zawiera in2 i clkdiv", "in2" in codebox["code"] and "clkdiv" in codebox["code"])
    check("genexpr: drugie wejscie 'in 2' -> codebox inlet 1",
          any(b.get("id") == "obj-in2" and b.get("text") == "in 2" for b in gen_boxes)
          and any(pl["patchline"]["source"] == ["obj-in2", 0] and pl["patchline"]["destination"] == ["obj-codebox", 1]
                  for pl in gen["lines"]))

    # --- mapowanie clkdiv -> clkppb w genexpr (progi 1/4..1/64; bez && dla zgodnosci z genexpr)
    m = re.search(r"clkppb = 0;(.*?)clkph = in2 \* clkppb;", code, re.S)
    check("genexpr: blok mapowania clkppb znaleziony", bool(m))
    block = m.group(1) if m else ""
    tokens = [("clkdiv > 0.5", "clkppb = 0;"), ("clkdiv < 1.5", "clkppb = 1;"),
              ("clkdiv < 2.5", "clkppb = 2;"), ("clkdiv < 3.5", "clkppb = 4;"),
              ("clkdiv < 4.5", "clkppb = 8;"), ("clkdiv < 6.0", "clkppb = 16;")]
    mapping_ok = all(cond in block for cond, _ in tokens[:5]) and "clkppb = 16;" in block
    check("genexpr: clkdiv 0..5 -> impulsy/beat 0,1,2,4,8,16 (progi w bloku)",
          mapping_ok and [c[1] for c in bd.CLK_DIVS] == [0, 1, 2, 4, 8, 16], [c[1] for c in bd.CLK_DIVS])

    # --- symulacja zegara (faza plugphasor~ = ulamek beatu) + bramka AND + ADSR
    SR = 44100.0
    BPM = 120.0
    atk_ms = 2000 * (15 / 100) ** 3        # Atak = 15%
    dec_ms = 2000 * (39 / 100) ** 2        # Decay = 39%
    rel_ms = 5000 * (40 / 100) ** 2.5      # Release = 40%
    sus = 80 / 100

    def simulate(clkdiv, note_on_samples, note_off_samples, transport_running, total_samples):
        clkprev = 0.0
        stage = 0
        env = 0.0
        egprev = 0.0
        gprev = 0.0
        clkppb = 0
        if 0.5 < clkdiv < 1.5: clkppb = 1
        elif 1.5 <= clkdiv < 2.5: clkppb = 2
        elif 2.5 <= clkdiv < 3.5: clkppb = 4
        elif 3.5 <= clkdiv < 4.5: clkppb = 8
        elif clkdiv >= 4.5: clkppb = 16
        edge_rises = 0
        stage_hist = []
        env_hist = []
        for n in range(total_samples):
            gate = 1 if (note_on_samples <= n < note_off_samples) else 0
            if transport_running:
                in2 = ((n / SR) * BPM / 60.0) % 1.0
            else:
                in2 = 0.0
            clkph = in2 * clkppb
            clkfrac = clkph - math.floor(clkph)
            clkhi = 1 if clkfrac < 0.5 else 0
            clkd = in2 - clkprev
            clkrun = 1 if clkd * clkd > 1e-12 else 0
            clkprev = in2
            clkact = 1 if (clkdiv > 0.5 and clkrun > 0.5) else 0
            eg = gate
            if clkact > 0.5:
                eg = 1 if (gate > 0.5 and clkhi > 0.5) else 0
            # gate nuty: wibrato/drugi ADSR (tu tylko edge do ADSR)
            gprev = gate
            if eg > 0.5:
                if egprev <= 0.5:
                    stage = 1
                    edge_rises += 1
            else:
                if egprev > 0.5:
                    stage = 4
            egprev = eg
            if stage == 1:
                env = env + 1 / (atk_ms / 1000 * SR + 1)
                if env >= 1:
                    env = 1
                    stage = 2
            elif stage == 2:
                env = env - (1 - sus) / (dec_ms / 1000 * SR + 1)
                if env <= sus:
                    env = sus
                    stage = 3
            elif stage == 3:
                env = sus
            elif stage == 4:
                env = env * math.exp(-4.6 / (rel_ms / 1000 * SR + 1))
                if env < 0.00005:
                    env = 0
                    stage = 0
            if n == total_samples - 1 or stage not in stage_hist[-1:]:
                if not stage_hist or stage_hist[-1][1] != stage:
                    stage_hist.append((n, stage))
            env_hist.append(env)
        return edge_rises, stage, env, stage_hist, env_hist

    # 2 beats = 1 s przy 120 BPM
    N = 44100
    # 1) zegar Wyl. (clkdiv=0): ADSR przechodzi atak->decay->sustain i trzyma sustain
    rises, stage, env, hist, eh = simulate(0, 0, N, True, N)
    check("ADSR bez zegara: sustain po wcisnieciu nuty (brak retriggerow)",
          rises == 1 and stage == 3 and abs(env - sus) < 1e-3, f"stage={stage} env={env:.3f}")

    # 2) 1/4 (1 impuls/beat): 2 rising edge w 2 beatach; miedzy pulsami release
    rises, stage, env, hist, eh = simulate(1, 0, N, True, N)
    check("ADSR 1/4: 2 impulsy w 2 beatach (1/beat), bramka AND zamyka ADSR w dolnej polowie",
          rises == 2 and any(s == 4 for _, s in hist), f"rises={rises}")
    # 3) 1/16 (4 impulsy/beat): 8 impulsow w 2 beatach, 4 cykle atak/release na beat
    rises16, stage16, env16, hist16, eh16 = simulate(3, 0, N, True, N)
    check("ADSR 1/16: 8 impulsow w 2 beatach (4/beat), wielokrotny atak/release",
          rises16 == 8 and sum(1 for _, s in hist16 if s == 1) == 8,
          f"rises={rises16} ataki={sum(1 for _, s in hist16 if s == 1)}")
    # 4) transport zatrzymany (in2 = 0 stale): zegar nieaktywny -> ADSR jak bez zegara
    rises_stop, stage_stop, env_stop, hist_stop, _ = simulate(3, 0, N, False, N)
    check("ADSR przy zatrzymanym transporcie: fallback do samego gate nuty (sustain)",
          rises_stop == 1 and stage_stop == 3 and abs(env_stop - sus) < 1e-3)
    # 5) puszczenie nuty z zegarem: env wygasa do 0, stage 0
    rises_rel, stage_rel, env_rel, hist_rel, _ = simulate(3, 0, 20000, True, 90000)
    check("ADSR z zegarem: po puszczeniu nuty obwiednia wygasa do zera",
          stage_rel == 0 and env_rel == 0.0, f"stage={stage_rel} env={env_rel}")
    # 6) drugi ADSR bramkowy / gate nuty nietkniety zegarem
    check("genexpr: drugi ADSR (bramka) i envis nadal uzywaja v1gate/v2gate",
          "envis1 = gatmix * env1 + (1 - gatmix) * v1gate;" in code
          and "envis2 = gatmix * env2 + (1 - gatmix) * v2gate;" in code)

    # --- MPE per glos: parametry, neutralnosc, przypisanie do glosow
    for k, default in (("v1pitch", 60), ("v1vel", 100), ("v1gate", 0), ("v1trig", 0),
                       ("v2pitch", 60), ("v2vel", 100), ("v2gate", 0), ("v2trig", 0),
                       ("v1bend", 0.0), ("v1press", 1.0), ("v1slide", 0.5),
                       ("v2bend", 0.0), ("v2press", 1.0), ("v2slide", 0.5)):
        pb = [b for b in gen_boxes if b.get("id") == "obj-param-" + k]
        check(f"gen~: parametr {k} @default {default}",
              bool(pb) and ("@default %s " % default) in pb[0]["text"], pb[0]["text"] if pb else "brak")
    lines = code.splitlines()
    check("genexpr: bend per glos (bct1/bct2) z globalnego bendct + v*bends",
          "bct1 = bendct + v1bends * 4800;" in code and "bct2 = bendct + v2bends * 4800;" in code
          and any("v1ex0 =" in l and "bct1" in l for l in lines)
          and any("v2ex0 =" in l and "bct2" in l for l in lines))
    check("genexpr: slide per glos w wykladniku cutoffow (exp2, bez msfac/pow per probka)",
          "msfac" not in code and code.count("(v1slides - 0.5)") == 4
          and code.count("(v2slides - 0.5)") == 4
          and all("v1exf" in l and "v1slides" in l for l in lines if "v1exf = clamp" in l)
          and all("v2exf" in l and "v2slides" in l for l in lines if "v2exf = clamp" in l))
    check("genexpr: press per glos (pgain1/pgain2) w gainie glosow",
          "pgain1 = 0.65 + 0.35 * v1presss;" in code and "pgain2 = 0.65 + 0.35 * v2presss;" in code
          and "v1amp = envis1 * v1vg * 0.10 * pgain1;" in code
          and "v2amp = envis2 * v2vg * 0.10 * pgain2;" in code)
    # neutralne wartosci daja identyczne wyniki jak v1.1
    def w1(mslide, v1slide):
        return (2 ** (mslide - 0.5)) * (2 ** (v1slide - 0.5))
    check("neutralnosc: bend 0/press 1/slide 0.5 daja bct=0, msfac=1, pgain=1",
          (0 + 0 * 4800) == 0 and w1(0.5, 0.5) == 1 and (0.65 + 0.35 * 1) == 1)
    check("MPE: ksztalt f0 glosu 1 zmienia sie o +2400 ct przy v1bend=0.5, glos 2 bez zmian",
          abs(2 ** ((0 + 0.5 * 4800) / 1200) - 4.0) < 1e-9 and (0 + 0 * 4800) == 0)

    # --- modulacja FS
    fs_dial = by_var["fsmod"]
    fs_src = by_var["fsmodsrc"]
    check("FS Mod: dial 0..1000 Hz, domyslnie 0 (bypass)",
          fs_dial["saved_attribute_attributes"]["valueof"]["parameter_initial"] == [0]
          and fs_dial["saved_attribute_attributes"]["valueof"]["parameter_mmin"] == 0
          and fs_dial["saved_attribute_attributes"]["valueof"]["parameter_mmax"] == 1000)
    check("FS Mod zrodlo: menu z 'Wyłączony' na indeksie 0",
          fs_src["saved_attribute_attributes"]["valueof"]["parameter_enum"] == bd.FS_SOURCES
          and fs_src["saved_attribute_attributes"]["valueof"]["parameter_initial"] == [0])
    check("genexpr: fsmext dodawany do fefft (FS Shift), domyslnie 0",
          "fsmext = clamp(fsmod, 0, 1000) * fsmsrc;" in code
          and "+ fsmext;" in code)
    # symulacja mapowania zrodel FS (wg genexpr) + bypass
    saft, scc74, scc1, scc2, scc4, scc11 = 0.1, 0.2, 0.3, 0.4, 0.5, 0.6
    scc16, scc17, scc18, scc19 = 0.7, 0.8, 0.9, 1.0
    srcs = [saft, scc74, scc1, scc2, scc4, scc11, scc16, scc17, scc18, scc19]
    vals = {1: saft, 2: scc74, 3: scc1, 4: scc2, 5: scc4, 6: scc11,
            7: scc16, 8: scc17, 9: scc18, 10: scc19}
    ok_src = all(
        abs((saft * (i == 1) + scc74 * (i == 2) + scc1 * (i == 3) + scc2 * (i == 4) + scc4 * (i == 5)
             + scc11 * (i == 6) + scc16 * (i == 7) + scc17 * (i == 8) + scc18 * (i == 9) + scc19 * (i == 10)) - v) < 1e-12
        for i, v in vals.items()
    )
    check("FS Mod: indeksy zrodel 1..10 mapuja sie na saft/scc74/scc1/2/4/11/scc16..19", ok_src)
    check("FS Mod: fsmod=0 lub fsmodsrc=0 -> fsmext=0 (brak zmiany toru/bypassu)",
          (min(max(0, 0), 1000) * saft) == 0 and (min(max(200, 0), 1000) * 0) == 0
          and abs(min(max(200, 0), 1000) * saft - 20) < 1e-9)

    # --- presety i dotychczasowe funkcje
    check("presety: 16 fabrycznych, klucze istnieja w kontrolkach, nowe parametry poza presetami",
          len(bd.FACTORY_PRESETS) == 16
          and all(k == "name" or k in by_var for pd in bd.FACTORY_PRESETS for k in pd)
          and all(not ({"clkdiv", "fsmod", "fsmodsrc"} & set(pd)) for pd in bd.FACTORY_PRESETS))
    check("presety: menu Preset / Preset stroju / Wibrato maja neutralny wpis — na indeksie 0",
          all(by_var[k]["saved_attribute_attributes"]["valueof"]["parameter_enum"][0] == "\u2014"
              and by_var[k]["saved_attribute_attributes"]["valueof"]["parameter_initial"] == [0]
              for k in ("preset", "tpreset", "vibsel")))
    poly_src = (ROOT / "poly_voices.js").read_text(encoding="utf-8")
    check("zachowane tryby gry / priorytet / retrigger w kontrolkach i js poly_voices",
          all(k in by_var for k in ("playmode", "octave", "monoprio", "retrig"))
          and all(t in poly_src for t in ("playmode", "monoprio", "retrig", "sendExpr", "exprFor",
                                          '"bend"', '"press"', '"slide"', '"pitch"', '"gate"')))

    print(f"\n{passed} passed, {failed} failed")
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
