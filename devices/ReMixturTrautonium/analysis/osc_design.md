# Etap 1 — oscylatory i barwa (v1.2): projekt i testy

**Dokument:** `devices/ReMixturTrautonium/analysis/osc_design.md`
**Data:** 2026-12-29
**Dotyczy:** `gen_core.genexpr`, `build_device.py`, `remixturtrautonium_ui.js`, `analysis/osc_reference.py`
**Status:** wdrożone offline (build + audyt + testy referencyjne PASS); weryfikacja w Live — do zrobienia (patrz §8).
**Scalenie (v1.2):** Etap 1 scalono z Etapami 2–3 w v1.2 (commit `55c68b5`); pomiary i wyniki testów poniżej (64/64) pozostają niezmienione. Liczby kontrolek w §6 (102) dotyczą stanu po samym Etapie 1 — finalny v1.2 ma 109 kontrolek (70 diali + 37 menu + 1 toggle + 1 tab; 110 z `Device On`) i 6 stron. Opis filtrów w §1 (2× SVF HP → BP) pochodzi sprzed Etapu 2 — w v1.2 filtry są 2× oversamplingowane, z Q(r), limiterem i trybami HP→BP/LP/BR/Bypass (patrz `analysis/test_filters.py`).

---

## 1. Zakres i zasady

Etap 1 planu `remixturtrautonium-kolejne-prace.md` zrealizowano **addytywnie** względem v1.1:
zachowano 4 kanały + aux, wspólną szynę N0003, 2× SVF/kanał (HP → BP), RJ_Swarf, 2 głosy,
frequency shifter SSB, 16 presetów fabrycznych, S/R, MPE, banki i Nachbar. Kod DSP i UI
napisano od zera (clean-room); z wzorca VST wykorzystano wyłącznie udokumentowane dane
(odzyskane punkty krzywej WaveShapera) i inspirację architekturą.

Tor jednego oscylatora (kanał 1–4 lub aux), dla każdego z 2 głosów:

```
f0 (2^x) → mnożnik podziału i dryfu → akumulator fazy + akumulator modulatora PM
   → przebieg (Saw/Sine/Ramp/Triangle/Pulse; polyBLEP/polyBLAMP; slew przy zmianie)
   → RJ_Swarf → WaveShaper (Drive) → saturacja analogowa → DC blocker 5 Hz
   → wspólna szyna głosu → 2× SVF/kanał (HP → BP) → Pan
```

Dodatkowo raz na próbkę (wspólne dla obu głosów): wygładzanie parametrów, dryf LFO,
cache współczynników Q/k/1/sqrt(Q) i 2^(Aux/Nachbar). Szum tła dodawany jest po
frequency shifterze, przed regulacją poziomu i clipem.

## 2. Oscylator

### 2.1. Przebiegi

| Indeks | Menu | Wzór (faza φ ∈ [0,1)) | Anti-alias |
|---|---|---|---|
| 0 | **Saw** (domyślny) | `2φ − 1` | polyBLEP (jak v1.1) |
| 1 | **Sine** | `sin(2πφ)` | — |
| 2 | **Ramp** | `1 − 2φ` | polyBLEP (odbicie znaku Saw) |
| 3 | **Triangle** | `4φ` / `2 − 4φ` / `4φ − 4` (grzbiet 0,25, dolina 0,75) | polyBLAMP |
| 4 | **Pulse** | `+2(1−w)` w `[0,w)`, `−2w` w `[w,1)`, `w = clamp(PW/100, 0,02, 0,98)` | polyBLEP na obu zboczach |

- **Saw** jest identyczny z v1.1 (ta sama formuła polyBLEP; test: maks. różnica 0,0).
- **Pulse** jest zero-średniowy (brak DC dla każdej szerokości); przy PW = 50% daje ±1.
- **polyBLAMP** (Triangle): na grzbiecie (Δ nachylenia = −8) i w dolinie (+8) dodawana
  jest poprawka `∓ (8/6)·odt·(1−|u|)³`, gdzie `u = (φ − φ_k)/odt` dla `|φ − φ_k| < odt`.
  Poprawka skaluje się z `odt` (nachylenie na próbkę), nie z `odt²`.
- Wysokości próbek: Saw/Ramp/Triangle/Sine ≤ 1,0; Pulse ≤ 2·(1−w) (np. ok. 1,4 przy PW 30%).
- Faza: `φ = φ + f/sr; φ = φ − floor(φ)` (bezpieczne zawijanie także przy ekstremalnych f).

### 2.2. Phase Mod

- **Phase Mod** (globalny, 0–8×, domyślnie 2,0×) = stosunek częstotliwości modulatora
  do częstotliwości danego oscylatora (`f_mod = ratio·f`). 0 wyłącza modulację.
- **PM Depth** (per kanał/aux, 0–100%, domyślnie 0%) = głębokość: odchylenie fazy
  `±0,5·(PM Depth/100)` cyklu (maks. ±π rad, PM w stylu Yamahy).
- Każdy oscylator ma **własny akumulator fazy modulatora** `mph += dt·ratio`,
  dzięki czemu przy stosunkach niecałkowitych (np. 0,5×) powstają prawdziwe wstęgi
  nieharmoniczne (test: ratio 0,5 + 60% → prążki 500/1500 Hz przy nośnej 1 kHz).
- Faza efektywna: `φ_eff = φ + a·sin(2π·mph)`, `a = 0,5·PM Depth/100`; efektywny krok
  fazy dla polyBLEP/polyBLAMP: `odt = dt·(1 + a·2π·ratio·cos(2π·mph))`, clamp
  `[1e-5, 0,5]`. Przy PM Depth = 0 ścieżka PM jest pomijana (przebieg identyczny z v1.1).
- Zgodność z VST: oryginalny pin `Phase Mod` był wejściem napięciowym (dla oscylatorów
  głównych niepodłączonym), a `PM Depth` skalą 0–10 V. W device to autorska interpretacja:
  stosunek + głębokość, bez zewnętrznego wejścia CV.

### 2.3. Zmiana przebiegu i wygładzanie

- **Slew** przy zmianie przebiegu: 96 próbek (2,2 ms @ 44,1 kHz), jeden biegun
  `s += 0,25·(x − s)` (τ = 4 próbki). W stanie ustalonym wyjście = surowy przebieg
  (Saw domyślny bit-w-bit jak v1.1); przy Saw → Sine skok jest ograniczony do 0,25×
  (test: 0,39 vs 1,56), po 200 próbkach wyjście wraca do wiernego nowego przebiegu.
- **Wygładzanie parametrów** (8 ms, jeden biegun) dla: `pw1..4/pwx`, `pmd1..4/pmdx`,
  `pm`, `wdrive`, `analog`, `noise`. Wartości ustalone są w stanie stałym równe
  parametrom (History inicjowane wartościami domyślnymi: PW = 50, PM = 2, Drive = 20,
  Analog = 30, Noise = 20).

## 3. WaveShaper i charakter analogowy

### 3.1. Krzywa WaveShapera

Odzyskane punkty (`docs/reverse_engineering_vst.md` §2.6): wejście `u ∈ [−5, 5]`,
wyjście `v`: `(−5,−3,7) (−3,8,−3,5) (−2,5,−3,2) (−1,1,−2,8) (0,−2,5) (1,1,−1,7)
(1,9,−0,6) (2,8,0,7) (3,4,2,0) (4,0,4,0) (5,0,5,0)`.

Normalizacja bezpieczna dla audio (bez kopiowania kodu DLL):

1. mapowanie wejścia audio `x ∈ [−1, 1]` → `u = 5x`;
2. odjęcie wartości w zerze `v(0) = −2,5` (krzywa przechodzi przez 0 → brak DC przy x = 0);
3. podział przez maksymalne odchylenie `7,5` i skalowanie poziomu `× 1,25`
   (`s(x) = 1,25·(v(5x)+2,5)/7,5 = (v(5x)+2,5)/6`), co daje zakres `[−0,2; 1,25]`
   i kompensuje częściowo spadek poziomu (przy Drive 20% poziom sinusu jest ok. 0,7 dB niżej niż wejście);
4. odcinkowo liniowa interpolacja 11 punktów (10 segmentów, wszystkie nachylenia > 0 —
   funkcja monotoniczna); stałe segmentów w `gen_core.genexpr` są sprawdzane testem
   `check_genexpr_sync` względem punktów z dokumentacji.

Kształt jest asymetryczny (dodatnia połówka wzmocniona do 1,25, ujemna ściszona do −0,2)
— odpowiednik lampowej/tyratronowej asymetrii. Sygnał wejściowy jest clampowany do
[−1, 1] na wejściu krzywej (Pulse o wąskim wypełnieniu ma szczyty > 1).

### 3.2. Tor kształcenia (per oscylator, przed wspólną szyną)

```
y = (1 − Drive)·x + Drive·s(clamp(x))        # Drive 0% = pominięcie, 100% = pełna krzywa
y = y − asat·(y − y·(27 + y²)/(27 + 9y²))    # saturacja Pade tanh; asat = 0,45·Analog/100
dc += dca·(y − dc);  y = y − dc              # DC blocker 5 Hz (dca = 1 − exp(−2π·5/sr))
```

- **Drive** domyślnie 20%: delikatna asymetria (dla sinusu 1 kHz: H2 ≈ −25,4 dB, poziom
  −0,7 dB, peak 0,958). **Drive 0% + Analog 0%**: tor przezroczysty w granicach błędu
  DC blockera (< 1% przy 1 kHz).
- **Drive 100%**: H2 ≈ −8,7 dB (sinus 1 kHz), RMS nie rośnie (0,525 vs 0,707 wejścia),
  peak ≤ 1,0; dla wejścia losowego [−1,5; 1,5] peak ≤ 1,1 (≤ 1,3).
- **Saturacja** (Padé tanh): nieparzysta, zachowuje małosygnałowe wzmocnienie, ściska
  tylko szczyty (Analog 30% → H3 ≈ −43 dB dla sinusu). Brak ekspansji/niestabilności.
- **Brak DC**: dla stałego wejścia 0,5 DC na wyjściu < 1e-3; dla sinusu < 1e-4;
  cały tor Saw → Swarf → shaper → SVF: DC ≈ 1e-16, peak 0,98 (bez NaN).

### 3.3. Charakter analogowy (Analog, Noise)

- **Dryf** (Analog 0–100%, domyślnie 30%): 5 wolnych LFO (f = 0,061 / 0,089 / 0,127 /
  0,151 / 0,103 Hz, fazy startowe 0,13 / 0,57 / 0,81 / 0,32 / 0,69 — kanały 1–4 + aux),
  wspólne dla obu głosów. `ct_k = 3,5·(Analog/100)·sin(2π·(f_k t + φ_k))`,
  mnożnik `1 + (ln2/1200)·ct_k` (błąd linearyzacji 2^(ct/1200) ≈ 2e-6).
  Maks. ±3,5 ct przy 100% (przez liniowe przybliżenie: `[−3,504; +3,496]` ct),
  ok. ±1,05 ct przy domyślnych 30%. Średnia z pełnych okresów = 0, kanały nieskorelowane
  (corr 120 s ≈ −0,06). Przy Analog = 0 mnożnik = dokładnie 1,0.
- **Szum tła** (Noise 0–100%, domyślnie 20%): dwa niezależne strumienie L/R z LCG
  Park-Millera (`seed = (seed·16807) mod 2147483647`, mapowanie na (−1, 1)),
  wzmocnienie `(Noise/100)²·0,001`. Noise 0% = dokładne zero; 20% → RMS −92,7 dBFS,
  |DC| < 1e-6, rozrzut 4 okien 1 s = 0,04 dB; 100% → RMS −64,7 dBFS. Szum jest dodawany
  po frequency shifterze (nie jest filtrowany przez rezonatory ani bramkowany obwiednią).

## 4. Wydajność

| Element (na próbkę, stan ustalony) | v1.1 | v1.2 |
|---|---|---|
| `pow()` w ADSR/wibrato/portamento | 5 (atk, dec, rel, vbatk, vbrel) | 0 (mnożenia + `sqrt` dla release^2,5) |
| `pow(2, mslide−0,5)` | 1 | 0 (składnik wykładnika cutoffu) |
| `pow(2, …)` w f0 (2 głosy × 2) | 4 | 0 (Horner 5. st. + cache 2^⌊x⌋) |
| `pow(2, cv−5)` w cutoffach (2 głosy × 4) | 8 | 0 (Horner + cache 2^⌊x⌋ na filtr/głos) |
| `pow(100, r)` + `sqrt(Q)` filtrów (2 głosy × 4) | 8 `pow` + 8 `sqrt` | 0 w stanie ustalonym (cache Q/k/1/sqrt(Q) przy zmianie `fr1..fr4`) |
| `pow(2, Aux/1200)` i `pow(2, Nachbar/1200)` | 4 | 0 w stanie ustalonym (cache przy zmianie `auxdet`/`nb`) |
| `pow(2, …)` w Release (R Mod) | 2 (zawsze) | 2 tylko w fazie Release |
| **Razem `pow()` / `sqrt()`** | **32 / 8** | **0 / 0** (poza 2 `pow()` w Release) |

- **2^x**: `2^x = 2^⌊x⌋ · P(x − ⌊x⌋)`, `P` = wielomian Czebyszewa 5. stopnia dopasowany
  do `2^f` na `[0,1]` (stałe `e2c0..e2c5`), błąd względny **2,3e-7** = **0,0004 ct**.
  `2^⌊x⌋` liczone jest tylko przy zmianie części całkowitej (w praktyce przy przekroczeniu
  oktawy; statyczne strojenie bez zmian). Test: f0 i cutoffy vs stary wzór `pow()` w pełnym
  zakresie (nuty 0–127, transpozycja ±24, oktawy, fine, bend ±4800 ct, wibrato, temperament,
  fp/vn/mslide): maks. **0,0004 ct**.
- Koszt nowego toru: 10 wielomianów Hornera (≈ 50 mult + 50 add), 10 `floor`, 5 `sin`
  dryfu, 2 `mod` szumu, kształcenie 10× (10 gałęzi + 1 dzielenie Padé + DC blocker).
  Dzielenia Padé (10/s) są tanie względem usuniętych 32 `pow()` i 8 `sqrt()`.
- **Pomiaru CPU w gen~/Live nie wykonano** (brak Live w środowisku offline); liczby
  powyżej to uzasadnienie operacyjne + testy dokładności.

## 5. UI (stała przestrzeń 1260×162, styl Live 12)

- **Nowy 6. tab „Oscyl”** w `live.tab` (`PAGE_TAB_RECT = [1090, 38, 156, 24]`, font 9 pt,
  `page_select` ma 6 wyjść; dotychczasowe 5 stron bez zmian). Panel `Strona` bez zmian
  wymiarów; oś `drawTabs` rysuje podpowiedź „Oscyl: przebieg, PW, PM, barwa”.
- **Strona Oscyl** (19 nowych kontrolek, wszystkie w 1260×162, bez nakładek):
  - 5 paneli po 190 px (`x = 8, 202, 396, 590, 784`): Kanał 1–4 (akcenty jak w Miks/Filtry:
    pomarańcz, cyjan, srebro, srebro) + Pomocniczy (róż). W każdym: menu **Przebieg**
    (174×20 px, `Saw/Sine/Ramp/Triangle/Pulse`, dom. Saw), gałka **PW** (`cx = px+52`),
    gałka **PM Depth** (`cx = px+138`), `cy = 104`; podpis + wartość + dwie linie opisu.
  - wąski panel **Phase Mod** `[978, 4, 94, 156]`: tytuł, gałka **Phase Mod**
    (stosunek, `cx = 1025`, `cy = 66`, format „2,00×”), opis 4 linijki.
  - panel **Barwa** `[1076, 90, 176, 70]` (pod panelem Strona): 3 gałki w rzędzie
    (`cx = 1109, 1164, 1219`, `cy = 132`): **Drive**, **Analog**, **Noise** (format `%`).
- **Kompromis per-kanał vs UI**: pełne per-kanał PW i PM Depth (po 1 gałce na oscylator)
  zmieściły się w 5 panelach; wspólna pozostała tylko częstotliwość modulatora
  (**Phase Mod** — stosunek) oraz 3 kontrolki barwy (**Drive**, **Analog**, **Noise**).
  Wszystkie 19 nowych kontrolek ma polskie `annotation_name` + `annotation` (bez `hint`),
  natywne kolory i jawne `needlemode` (1 — wszystkie zakresy 0…N); menu mają wspólną
  paletę `C_MENU_BG/C_MENU_EDGE` z akcentem kanału.
- **JS (`remixturtrautonium_ui.js`)**: nowe stałe geometrii, domyślne `P`, `ACC`, `CAP`,
  `fmt` (`PW`/`PM Depth`/`Drive`/`Analog`/`Noise` → `%`, `Phase Mod` → `×`), `paintOscyl()`,
  routing w `paint()` (`P.page > 4.5`), podpowiedź w `drawTabs()`, 19 setterów
  (`wave1..4/wavex`, `pw1..4/pwx`, `pmd1..4/pmdx`, `pm`, `wdrive`, `analog`, `noise`).

## 6. Parametry (dodane, 19 nowych → razem 102 kontrolki)

| Klucz | Nazwa długa | Krótka | Zakres | Dom. | Uwaga |
|---|---|---|---|---|---|
| `wave1..4`, `wavex` | Kanał N Przebieg / Oscylator pomocniczy Przebieg | K1..K4 Wave / Aux Wave | menu 0–4 | 0 (Saw) | 5 menu |
| `pw1..4`, `pwx` | Kanał N Szerokość impulsu / … | K1..K4 PW / Aux PW | 0–100% | 50 | clamp 2–98% w DSP |
| `pmd1..4`, `pmdx` | Kanał N Głębokość PM / … | K1..K4 PM Depth / Aux PM Depth | 0–100% | 0 | ±0,5 cyklu przy 100% |
| `pm` | Phase Mod stosunek modulatora | Phase Mod | 0–8× | 2,0 | 0 = wyłączone |
| `wdrive` | WaveShaper Drive | Drive | 0–100% | 20 | 0% = pominięcie krzywej |
| `analog` | Charakter analogowy | Analog | 0–100% | 30 | dryf + saturacja |
| `noise` | Szum tła analogowy | Noise | 0–100% | 20 | 0% = zero |

Kolejność parametrów: 19 nowych wstawiono przed `Strona` (stara kolejność 0–81 bez zmian,
`Strona` na końcu — indeks 101). 16 presetów fabrycznych nie zawiera nowych kluczy.

## 7. Testy (`analysis/osc_reference.py`)

64 testy (wszystkie PASS) + 52 testy `fs_reference.py` (PASS, bez regresji):

1. **Sync**: stałe `exp2`, segmenty krzywej, stałe dryfu/szumu, domyślne History,
   obecność 19 parametrów w genexpr, brak bezwarunkowego `pow()`/`msfac`,
   brak `abs/&&/!=` (używamy tylko operatorów sprawdzonych w v1.1), zgodność
   `build_device.PARAMS` (enumy, domyślne, polskie adnotacje, 6 stron).
2. **Strojenie**: fast exp2 (0,0004 ct), f0 vs stary wzór, A4, cutoffy, Q/k/iqf.
3. **Widmo 1 kHz**: harmoniczne Saw/Sine/Ramp/Triangle/Pulse, zero-mean Pulse dla
   PW 10/25/50/75/90%, brak NaN.
4. **Aliasing** (FFT, biny harmonicznych, f0 ≈ 1000 i 5000 Hz): Saw/Ramp/Pulse 30%
   poprawa 13,7–17,2 dB vs naive; Triangle (polyBLAMP) 11,6–12,3 dB; poziomy BL
   −23…−34 dB (Saw/Ramp/Pulse) i −38…−60,5 dB (Triangle).
5. **Phase Mod**: PM Depth 0 = brak zmian, ratio 0,5 + 60% → 500/1500 Hz, skrajne
   ustawienia (ratio 2–3, 80–100%) dla wszystkich 5 przebiegów bez NaN, peak ≤ 2,3.
6. **WaveShaper/barwa**: krzywa (s(0)=0, zakres, monotoniczność, 11 punktów dokładnie),
   przezroczystość Drive 0/Analog 0 (< 1%), H2/poziom/peak dla 20% i 100%, brak podbicia
   RMS, DC blocker, wejście losowe [−1,5;1,5], tor Saw→Swarf→shaper→SVF.
7. **Dryf**: Analog 0 = 1,0; 100% w ±3,51 ct, średnia 0, korelacja < 0,2; 30% w ±1,052 ct;
   błąd linearyzacji < 2,5e-6; widmo dryfu < 0,5 Hz.
8. **Szum**: Noise 0 = zero; 20% RMS −92,7 dBFS, |DC| < 1e-6, stabilność 0,04 dB,
   L/R nieskorelowane; 100% RMS −64,7 dBFS.
9. **Przełączanie i stabilność**: Saw→Sine slew 0,25× i powrót do wiernego przebiegu;
   Saw domyślny identyczny z v1.1; 2 s Triangle+PM+shaper bez NaN, DC < 1e-4, peak ≤ 1,3.

## 8. Do sprawdzenia w Live (poza środowiskiem offline)

1. Kompilacja `gen~` nowego `gen_core.genexpr` (224 zmienne History, nowe konstrukcje
   `if/else if`, `floor`, brak `abs/&&/!=`); brak błędów w `MaxPlug.log`.
2. Wygląd strony **Oscyl** i 6 tabów przy 100% i 125% (szerokość 156 px, font 9 pt;
   ewentualne przycięcie „Filtry”/„Oscyl” → skrócić etykietę lub zmniejszyć font);
   zrzuty ekranu do `screenshots/`.
3. Odsłuch: Saw vs v1.1 (domyślne Drive 20%/Analog 30% — delikatna asymetria i dryf),
   przełączanie przebiegów (brak klików), Pulse PW, Phase Mod (FM), Drive 0–100%.
4. Presety 0–15: wczytanie bez błędów, nowe parametry pozostają w bieżącym stanie.
5. CPU w Live (porównanie z v1.1) — oczekiwany spadek liczby `pow()`/`sqrt()`, ale
   gen~ nie był mierzony offline.
6. Frequency shifter po zmianach (testy referencyjne PASS; kontrolny odsłuch Mix 50/100%).
