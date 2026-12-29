# ReMixturTrautonium — changelog v1.2

**Wydanie:** v1.2 (2026-12-29)  
**Bazuje na:** v1.1 (83 kontrolki, 5 stron, 16 presetów fabrycznych, frequency shifter SSB)  
**Zakres:** Etap 1 (oscylatory i barwa), Etap 2 (filtry SVF), Etap 3 (MPE per głos, zegar ADSR
z Live, zewnętrzna modulacja FS) — scalone w commitcie `55c68b5`.  
**Status:** zmiany zweryfikowane offline (build + testy Python/Node); testy w Live po scaleniu
v1.2 pozostają do wykonania (zob. README, „Weryfikacja v1.2”).  
**Dokumentacja:** [`README.md`](../README.md), [`docs/analiza_mixturtrautonium.md`](analiza_mixturtrautonium.md),
[`docs/reverse_engineering_vst.md`](reverse_engineering_vst.md), [`analysis/osc_design.md`](../analysis/osc_design.md),
[`analysis/fs_design.md`](../analysis/fs_design.md).

## 1. Nowości

### Etap 1 — oscylatory i barwa (strona Oscyl)

- **Przebiegi per kanał (1–4) i aux:** Saw (domyślny, zgodny z v1.1) / Sine / Ramp / Triangle /
  Pulse; polyBLEP dla Saw/Ramp/Pulse (Pulse na obu zboczach, zero-średniowy), polyBLAMP dla
  Triangle; bezklikowy slew przy zmianie przebiegu (96 próbek).
- **Pulse Width** 0–100% (dom. 50%, clamp 2–98%) i **PM Depth** 0–100% (dom. 0%) dla każdego
  z 5 oscylatorów; wspólny **Phase Mod** 0–8× (dom. 2,00×) — autorska interpretacja PM w stylu
  Yamahy z własnym akumulatorem fazy modulatora. PW/PM/Drive wygładzane 8 ms.
- **Charakter analogowy:** **Analog** 0–100% (dom. 30%) — dryf 5 wolnych LFO (0,061–0,151 Hz,
  maks. ±3,5 ct przy 100%, ok. ±1,05 ct przy 30%) + delikatna nieparzysta saturacja Padé tanh;
  **Noise** 0–100% (dom. 20%) — niski biały szum tła LCG Park-Millera (100% ≈ −64,7 dBFS RMS,
  20% ≈ −92,7 dBFS RMS, 0% = zero), dodawany po frequency shifterze.
- **WaveShaper** po RJ_Swarf (5 instancji): odzyskana krzywa z VST znormalizowana do
  `[−0,2…1,25]` (zero przy 0, 11 punktów), mieszana z sygnałem przez **Drive** 0–100% (dom. 20%);
  potem saturacja Analog i DC blocker 5 Hz per oscylator.
- **Wydajność:** szybkie 2^x (wielomian Czebyszewa 5. st. + cache 2^n) w f0 i cutoffach,
  cache Q/k/1/sqrt(Q) i 2^(Aux/Nachbar); w stanie ustalonym 0 `pow()` i 0 `sqrt()` na próbkę
  (poza `pow()` w fazie Release).

### Etap 2 — filtry SVF (strona Filtry)

- **Kalibrowany rezonans:** `r = clamp(fr/9.7, 0, 1)`,
  `Q(r) = 0,7071 · 2^(5,567·r + 0,577·r⁶)` (Q 0,707…50; przy zerze Butterworth).
- **Miękki limiter stanów 4. rzędu** w pętli SVF: `v/(1+(v/L)^4)^(1/4)`, limity `L = 6·√Q`
  (BP) i `8·√Q` (LP); **bezpieczny ogon samooscylacji** tylko przy `fr > ~9,67 V`
  (`β = 0,05·smoothstep((r−0,994)/0,006)`); presety mają `fr ≤ 9,63 V`, więc β = 0.
- **Cutoff bez zmian:** kalibrowane 1 V/okt `cv = clamp(Pitch + Tryb·ton, 1…8,5) − 0,5 V`,
  `fc = 440·2^(cv−5)·2^(mslide−0,5)`, prewarp `tan(π·fc/(2·sr))`, clamp 20 Hz…0,45·sr.
- **2× oversampling** sekcji SVF (oba głosy, oba filtry każdego kanału) z interpolacją
  i wspólną decymą **halfband 17-tap** (Kaiser β=7, opóźnienie 8 próbek = 0,181 ms @44,1 kHz).
  Redukcja aliasingu w rezonansie: −17,8 dB (fc=3 kHz, r=0,85) i −11,3 dB (fc=5 kHz, r=0,5).
- **Wygładzanie 10 ms** cutoffu, rezonansu i wag trybu; **tryby per kanał (`ft1…ft4`, panel
  „Typ filtra”):** `HP→BP` (dom.), `LP` (4-pole, 24 dB/okt), `BR`, `Bypass` (crossfade wag 10 ms).
- **DC blocker 5 Hz** na sumie głosów przed frequency shifterem (oprócz blockerów per oscylator).

### Etap 3 — MPE per głos, zegar ADSR, modulacja FS

- **MPE per głos:** `osmose_mpe.js` + `poly_voices.js` przekazują `v1bend/v1press/v1slide` oraz
  `v2bend/v2press/v2slide` z kanału nuty (kanały 2–16). Kanał 1 MIDI pozostaje master/legacy
  (globalne `mbend`/`mpress`/`mslide`). Bend → wysokość i filtry (Follow), slide → cutoffy,
  press → gain głosu.
- **Zegar ADSR z Live:** menu `Zegar ADSR` na stronie Gra (`Wył.`/`1/4`/`1/8`/`1/16`/`1/32`/`1/64`,
  dom. `Wył.`); `plugphasor~` → `gen~` `in 2`; puls 50%, gate głównego ADSR = gate nuty AND puls.
  Drugi ADSR, wibrato i `Gate/ADSR Mix` nadal na gate nuty. Przy zatrzymanym transporcie
  lub `Wył.` zachowanie jak w v1.1.
- **FS Mod:** na stronie S/R `FS Mod` (0…1000 Hz, dom. 0) + `Źr. FS Mod` 11 pozycji
  (`Wyłączony`, Osmose Press/Slide, Mod Wheel, Breath, Foot pedal, Expression, CC16–CC19).
  Wartość źródła × FS Mod dodawana do Δf/`Shift` (przed clampem −5000…+3000 Hz); przy 0/`Wyłączony`
  tor FS identyczny jak v1.1. Modulacja globalna (nie per głos), bez źródła Velocity.

## 2. Parametry i liczniki

| Stan | Kontrolki | Dial + menu + toggle + tab | Z `Device On` | Strony |
|---|---:|---|---:|---:|
| v1.1 | 83 | 55 + 26 + 1 + 1 | 84 | 5 (Miks/Filtry/Gra/Stroj/S-R) |
| Etap 1 (2f7971a, na v1.1) | 102 | 69 + 31 + 1 + 1 | 103 | 6 (+ Oscyl) |
| Etap 2 (0348bee, na v1.1) | 87 | 55 + 30 + 1 + 1 | 88 | 5 (Filtry + panel Typ filtra) |
| Etap 3 (ffa8f20, na v1.1) | 86 | 56 + 28 + 1 + 1 | 87 | 5 (Gra + Zegar ADSR, S/R + FS Mod) |
| Etap 1 + 3 (af94d75, scalenie) | 105 | 70 + 33 + 1 + 1 | 106 | 6 |
| **v1.2 (55c68b5, po scaleniu z Etapem 2)** | **109** | **70 + 37 + 1 + 1** | **110** | **6 (Miks/Filtry/Gra/Stroj/S-R/Oscyl)** |

**Nowe parametry v1.2 (26 sztuk):**

- Etap 1 (19): `wave1..4`, `wavex` (menu Saw/Sine/Ramp/Triangle/Pulse, dom. Saw),
  `pw1..4`, `pwx` (0–100%, dom. 50), `pmd1..4`, `pmdx` (0–100%, dom. 0),
  `pm` (0–8×, dom. 2,0), `wdrive` (0–100%, dom. 20), `analog` (0–100%, dom. 30),
  `noise` (0–100%, dom. 20).
- Etap 2 (4): `ft1..ft4` (menu HP→BP/LP/BR/Bypass, dom. HP→BP).
- Etap 3 (3): `fsmod` (0–1000 Hz, dom. 0), `fsmodsrc` (11 źródeł, dom. Wyłączony),
  `clkdiv` (Wył./1/4/1/8/1/16/1/32/1/64, dom. Wył.).

**Kolejność w liście parametrów (indeksy Live):**

- `0–81` — kontrolki v1.1 bez zmian nazw, zakresów i indeksów;
- `82` `fsmod`, `83` `fsmodsrc`, `84` `clkdiv` (Etap 3);
- `85–103` — kontrolki Etapu 1: `wave1`, `pw1`, `pmd1`, `wave2`, `pw2`, `pmd2`, `wave3`, `pw3`,
  `pmd3`, `wave4`, `pw4`, `pmd4`, `wavex`, `pwx`, `pmdx`, `pm`, `wdrive`, `analog`, `noise`;
- `104` — `Strona` (`live.tab`, UI-only; w v1.1 był to indeks 82);
- `105–108` — `ft1…ft4` (Etap 2, dopisane na końcu).

## 3. Zgodność v1.1 → v1.2

- **Bez breaking change dla istniejących parametrów i presetów.** Parametry v1.1 (0–81) zachowują
  nazwy, zakresy i indeksy; 16 presetów fabrycznych (`factory_presets.json`) jest bez zmian
  i wczytuje się jak w v1.1. Usunięcie `ps*` na rzecz `fshift/ffine/fmix/fmod/frate` to nadal
  breaking change z v1.0 → v1.1 (bez migracji).
- **Nowe pola poza presetami:** `wave*`, `pw*`, `pmd*`, `pm`, `wdrive`, `analog`, `noise`,
  `ft1..ft4`, `clkdiv`, `fsmod`, `fsmodsrc` nie występują w żadnym z 16 presetów; po wczytaniu
  presetu zostają w bieżącym stanie (domyślnie: Saw, PW 50%, PM Depth 0%, Phase Mod 2,00×,
  Drive 20%, Analog 30%, Noise 20%, typ filtra HP→BP, zegar Wył., FS Mod 0/Wyłączony).
- **`Strona` (tab) zmieniła indeks 82 → 104** — to parametr UI-only; nowe kontrolki (Etap 3
  i Etap 1) wstawiono przed nim, a `ft1..ft4` dopisano po nim. Nie zmienia to brzmienia ani
  wartości zapisanych presetów.
- **Zmiany brzmienia domyślnego (celowe, nie błąd):**
  - oscylator Saw jest identyczny z v1.1, ale domyślne `Drive 20%` / `Analog 30%` / `Noise 20%`
    dają delikatną asymetrię (H2 ≈ −25 dB dla sinusu, poziom ok. −0,7 dB), dryf ok. ±1,05 ct
    i szum ≈ −92,7 dBFS RMS; dla toru oscylatora 1:1 z v1.1 ustaw `Drive 0%`, `Analog 0%`,
    `Noise 0%`;
  - filtry: nowe `Q(r)`, limiter stanów, 2× oversampling, wygładzanie 10 ms i DC blocker 5 Hz;
    domyślny tryb `HP→BP` i cutoff 1 V/okt bez zmian; presety (`fr ≤ 9,63 V`) nie wchodzą
    w obszar samooscylacji;
  - doszedł DC blocker 5 Hz per oscylator (Etap 1) i na sumie głosów przed FS (Etap 2).
- **Wydajność:** w torze per-próbka usunięto `pow()`/`sqrt()` (z wyjątkiem 2 `pow()` w fazie
  Release); sekcja SVF wykonuje ~2× więcej ewaluacji + FIR halfband 2×. Brak pomiaru CPU w Live
  po scaleniu — do sprawdzenia przez integratora.

## 4. Testy i weryfikacja (offline, 2026-12-29, stan po scaleniu)

| Test | Wynik |
|---|---|
| `python build_device.py` | sanity OK — 70 diali + 37 menu + 1 toggle + 1 tab = **109 kontrolek**, 6 stron, walidacja pełna |
| `python analysis/fs_reference.py` | **ALL PASS — 52** |
| `python analysis/osc_reference.py` | **ALL PASS — 64** |
| `python analysis/test_regression.py` | **ALL PASS — 3** |
| `python analysis/test_filters.py` | **ALL PASS — 38** (ok. 8 s) |
| `python analysis/test_stage3.py` | **43/43 PASS** |
| `node test_mpe_clock.js` | **46/46 PASS** |

`audit_amxd.py` nie jest śledzony w repozytorium (brak w worktree Stage 4); równoważne
sprawdzenia (liczby parametrów/kontrolek, 109/109 polskich adnotacji, brak `hint`, obiekty
w `devicewidth`) są częścią walidacji `build_device.py` i `analysis/test_stage3.py`.
Po scaleniu nie uruchamiano Live/LivePilot — do wykonania w Live pozostają: kompilacja `gen~`
z całym scalonym `gen_core.genexpr`, wygląd 6 stron i nowych paneli przy 100%/125% (Oscyl,
Typ filtra, Zegar ADSR, FS Mod), odsłuch nowych funkcji, wczytanie 16 presetów, pomiar CPU,
odświeżenie zrzutów ekranu.

## 5. Pliki dodane / zaktualizowane w v1.2

- kod/UI: `gen_core.genexpr`, `build_device.py`, `remixturtrautonium_ui.js`, `osmose_mpe.js`,
  `poly_voices.js`, `ReMixturTrautonium.amxd`, `ReMixturTrautonium.maxpat`;
- testy: `test_mpe_clock.js`, `analysis/test_stage3.py`, `analysis/test_filters.py`,
  `analysis/osc_reference.py`, `analysis/osc_design.md`, `analysis/test_regression.py`
  (+ notka o scaleniu w `analysis/fs_design.md`);
- dokumentacja: `README.md` (v1.2), ten changelog, `docs/analiza_mixturtrautonium.md`
  (dopiski v1.2), `docs/reverse_engineering_vst.md` (stan wdrożenia v1.2),
  `docs/plan_frequency_shifter_ssb.md` (notka o FS Mod).

## 6. Znane ograniczenia / co pozostało

- Oscylatory: brak Sync, Freq Scale 1 V/kHz, Smooth Peaks/Gibbs, przebiegów White/Pink Noise,
  tabel lookup; anti-alias 1. rzędu (polyBLEP/polyBLAMP bez oversamplingu oscylatorów).
- Filtry: nadal bez tabel DLL (cutoff 1 V/okt, limit rezonansu, 4 kernele) i bez kontrolowanego
  przesterowania; brak pomiaru CPU/odsłuchu w Live po Etapie 2.
- Zegar ADSR: tylko podziały 1/4…1/64, puls 50%, tylko główny ADSR, brak `Bar Start`/`Tempo Out`/
  `Transport Run`/`Pulse Divide 64…1` z oryginalnego CLOCK2.
- FS Mod: tylko globalne Δf/`Shift`, 11 źródeł (bez Velocity), bez modulacji `Rate`/`Mix`.
- MPE: kanał 1 legacy/globalny, 2 głosy, wspólne parametry brzmieniowe.
- MIDI learn, pełny bank presetów (tylko 16), pogłos — zgodnie z v1.1.
- Screenshots w `screenshots/` są z v1.1 (5 stron, 100%); brak zrzutów nowych paneli v1.2
  i bezpośredniego testu 125%; diagramy `docs/przeplyw_sygnalu.html` opisują v1.1.
