# Frequency shifter SSB — projekt i wyniki pomiarów

Dokument towarzyszy wdrożeniu planu
[`docs/plan_frequency_shifter_ssb.md`](../docs/plan_frequency_shifter_ssb.md)
(ReMixturTrautonium v1.1). Model referencyjny i testy: [`fs_reference.py`](fs_reference.py);
test regresyjny DSP: [`test_regression.py`](test_regression.py).

**Notka o scaleniu (v1.2):** pomiary i tabele poniżej pochodzą z wdrożenia v1.1 i pozostają
niezmienione po scaleniu Etapów 1–3 w v1.2 (commit `55c68b5`). W v1.2 urządzenie ma
109 kontrolek (6 stron), a tor FS zyskał opcjonalną zewnętrzną modulację `FS Mod`/`Źr. FS Mod`
(Etap 3; domyślnie 0/Wyłączony = brak zmian toru i bypassu; test w `analysis/test_stage3.py`).
Sekcja 6 (weryfikacja Live, 84 parametry, 5 stron) dotyczy v1.1 — testy Live po scaleniu
v1.2 nie były wykonywane.

## 1. Architektura

- Wejście: suma głosów `Lmix`/`Rmix` (sekcja 5 `gen_core.genexpr`), przed `Poziom`.
- LPF wejściowy 2-pole: dwa kaskadowane filtry 1-pole (15 kHz, cutoff ograniczony do
  `0,45·sr`); wspólny dla ścieżki mokrej, ścieżka sucha pozostaje bez zmian.
- Para kwadraturowa I/Q na kanał: dwie kaskady po **6 sekcji all-pass** 1. rzędu w formie
  transposed direct form II:
  `y[n] = -a·x[n] + s[n]`, `s[n+1] = x[n] + a·y[n]` (czyli `H(z) = (z⁻¹ − a)/(1 − a·z⁻¹)`).
  Gałąź A = I, gałąź B = Q; różnica fazy `φ(A) − φ(B) ≈ +90°`. Brak opóźnienia
  wyrównującego (obie gałęzie mają `|H| = 1`).
- Oscylator zespolony: wspólny akumulator fazy `fsph` (zawijanie `fsph − floor(fsph)`,
  działa dla `f_eff < 0`), `c = cos(2π·fsph)`, `s = sin(2π·fsph)`.
- Modulator: `wet = I·c − Q·s` (dla `f_eff > 0` daje górną wstęgę; przy `f_eff < 0`
  składowe poniżej 0 Hz naturalnie odbijają się).
- `f_eff = clamp(fshift + ffine + fmod·sin(2π·fslfo), −5000, +3000 Hz)`,
  `f_eff` i `mix` wygładzane filtrem 1-pole (τ = 6 ms i 5 ms); LFO swobodnie biegnący
  (0,05–10 Hz), faza `fsph` ciągła.
- HP 15 Hz 1-pole na ścieżce mokrej (usunięcie DC/leaku nośnej).
- Miks liniowy: `Lf = dry·(1−mix) + wet·mix`; `Mix = 0%` daje dokładną identyfikację
  suchą (zero dodatkowej latencji), `50%` = O+U, `100%` = U.
- Stereo: wspólne `f_eff`, `fsph` i LFO; niezależne pary all-pass L/R.

## 2. Współczynniki all-pass (zamrożone)

Wyznaczone optymalizacją `least_squares` różnicy fazy do +90° w paśmie 20 Hz–16 kHz
(ważone: 2× w 20–80 Hz, 0,5× poniżej 30 Hz); zaokrąglone do 8 miejsc po przecinku.
W `genexpr` wybór tabeli po `samplerate` (najbliższa z 44 100 / 48 000 / 88 200 /
96 000 / 192 000 Hz; progi 46050 / 68100 / 92100 / 144000 Hz).

| fs [Hz] | Gałąź A (I) — 6 sekcji | Gałąź B (Q) — 6 sekcji |
|---|---|---|
| 44100 | −0.68002300, 0.21465450, 0.73764760, 0.92928020, 0.98222270, 0.99598510 | −0.19001820, 0.52796260, 0.86167340, 0.96441490, 0.99123080, 0.99884290 |
| 48000 | −0.62310370, 0.29880970, 0.77195120, 0.93825710, 0.98423060, 0.99638530 | −0.09664570, 0.58641420, 0.87978070, 0.99215420, 0.96870670, 0.99895510 |
| 88200 | −0.26635410, 0.63122130, 0.89232030, 0.97074390, 0.99221890, 0.99814390 | 0.33754440, 0.79822100, 0.94357270, 0.98490280, 0.99603980, 0.99945880 |
| 96000 | −0.21919960, 0.65983950, 0.90164110, 0.97330080, 0.99288650, 0.99829990 | 0.38082780, 0.81511900, 0.94850980, 0.98621240, 0.99637570, 0.99950410 |
| 192000 | 0.15205470, 0.82256820, 0.95155100, 0.98696230, 0.99650820, 0.99915970 | 0.65014540, 0.90724080, 0.97482230, 0.99325510, 0.99821410, 0.99975450 |

## 3. Zmierzone parametry jakości

Błąd fazy i wynikające z niego tłumienie niepożądanej wstęgi (`−20·log10(tan(ε/2))`):

| fs [Hz] | 80 Hz–16 kHz: max błąd / tłumienie | 30–80 Hz: max błąd / tłumienie | 20–30 Hz: max błąd / tłumienie |
|---|---|---|---|
| 44100 | 0,816° / **43,0 dB** | 0,175° / **56,3 dB** | 1,029° / 40,9 dB |
| 48000 | 0,691° / **44,4 dB** | 0,165° / **56,8 dB** | 0,927° / 41,8 dB |
| 88200 | 0,418° / **48,8 dB** | 0,132° / **58,8 dB** | 0,682° / 44,5 dB |
| 96000 | 0,406° / **49,0 dB** | 0,132° / **58,8 dB** | 0,668° / 44,7 dB |
| 192000 | 0,364° / **50,0 dB** | 0,124° / **59,3 dB** | 0,628° / 45,2 dB |

Wszystkie wartości sample rate spełniają kryteria z planu (≥ 30 dB w 80 Hz–16 kHz,
≥ 20 dB w 30–80 Hz; błąd fazy ≤ 3° / ≤ 8°). Cel ≥ 35 dB również jest spełniony.

**Opóźnienie grupowe toru all-pass** (LPF 2×1-pole wnosi < 0,02 ms w paśmie audio):

| fs [Hz] | @ 1 kHz | @ 4 kHz | @ 16 kHz | @ 80 Hz | @ 30 Hz |
|---|---|---|---|---|---|
| 44100 | 0,341 ms | 0,084 ms | 0,043 ms | 3,84 ms | 8,49 ms |
| 48000 | 0,345 ms | 0,084 ms | 0,035 ms | 3,90 ms | 8,62 ms |
| 88200 | 0,355 ms | 0,082 ms | 0,019 ms | 4,06 ms | 8,97 ms |
| 96000 | 0,355 ms | 0,082 ms | 0,018 ms | 4,07 ms | 8,99 ms |
| 192000 | 0,357 ms | 0,081 ms | 0,016 ms | 4,10 ms | 9,06 ms |

Uwaga: opóźnienie grupowe pary hilbertowskiej 90° rośnie na niskich częstotliwościach
≈ 1/(4f) (samo przesunięcie fazy 90° przy 30 Hz to 8,33 ms, przy 80 Hz 3,13 ms) — jest to
własność Hilberta, nie artefakt implementacji. W paśmie ≥ 1 kHz latencja wynosi ~0,35 ms
(cel ≤ 2 ms). Ścieżka sucha (`Mix = 0%`) ma 0 dodatkowej latencji.

## 4. Testy referencyjne (`python analysis/fs_reference.py`)

Wynik: **ALL PASS** (wszystkie testy):

- sieć all-pass i tłumienie wstęgi dla 44,1/48/88,2/96/192 kHz;
- 1 kHz +200 Hz → 1,2 kHz (niepożądana wstęga −70,2 dB), −200 Hz → 800 Hz (−70,2 dB);
- odbicie: 1 kHz −1200 Hz → 200 Hz, 400 Hz −1200 Hz → 800 Hz;
- 200 Hz + 400 Hz, +400 Hz → 600 Hz + 800 Hz (stosunek częstotliwości 3:4);
- Fine +10 Hz przy Shift 0 → 1,01 kHz; clamp `Shift+Fine` do +3000 Hz;
- `Mix=0%` identyczność sucha (0 dodatkowej latencji), `Mix=100%` tylko SSB,
  `Mix=50%` obecne obie wstęgi; headroom `Mix=50%` peak 0,996;
- brak DC na wyjściu mokrym (DC < 1e-10, także przy `Shift = −f_in`);
- LFO (Mod 100 Hz, Rate 1 Hz) oscyluje chwilowe Δf wokół Shift;
- testy tonu 1 kHz +200 Hz na wszystkich pięciu sample rate (tłumienie ≤ −59 dB).

### 4.1. Test regresyjny DSP (`python analysis/test_regression.py`)

Krótki, powtarzalny (deterministyczny sygnał 1 kHz + 250 Hz, 44,1 kHz) test ochronny
przed regresją brzmienia przy kolejnych zmianach `gen_core.genexpr`. Wynik: **ALL PASS**
(3 testy):

- `check_genexpr_sync` — tabele all-pass i nazwy parametrów FS w `genexpr` zgodne z modelem;
- **brak trzasków przy skokach parametrów** — sekwencja skoków `Mix` 0↔100% i `Shift`
  0↔±500 Hz (także +500→−500 Hz na mokro), ciągły sygnał i stan: max |Δpróbki| = 0,1599
  (tyle samo co w stanie ustalonym; limit 1,10×), DC = 1,3e−6, brak NaN/inf;
- **Mix 50% i stabilność** — pełna skala 1 kHz, Shift ±200/±500 Hz: peak 0,996 ≤ 1,01,
  DC 1,2e−12, brak NaN/inf; skrajny Shift −5000/+3000 Hz (Mix 100% i 50%): peak 0,998 ≤ 1,05.

## 5. Ograniczenia i uwagi

- Sample rate spoza tabel: wybierana jest najbliższa tabela (progi jak wyżej) — brak
  jawnego błędu; w README opisano wspierane wartości.
- `gen_core.genexpr` nie używa `samplerate~` ani nowszych API; wszystkie stany to
  `History`, bez `Delay` i bez tablic.
- Współczynniki i wzory w `gen_core.genexpr` są 1:1 z modelem referencyjnym
  (te same znaki modulatora `I·cos − Q·sin`, te same zakresy i wygładzanie).

## 6. Weryfikacja w Live 12.4.17 (2026-12-29)

- Finalny `ReMixturTrautonium.amxd` z User Library wczytuje się jako `MxDeviceInstrument`
  z 84 parametrami; 5 parametrów frequency shiftera (`Shift`, `Fine`, `Mix`, `Mod.`, `Rate`)
  jest widocznych, ma właściwe zakresy i wartości domyślne (0 / 0 / 0 / 0 / 0,5 Hz) oraz
  zapisuje się przez Live API.
- 16 presetów fabrycznych (menu `Preset`, wartości 1–16) wczytuje się kolejno bez błędów
  i nie zmienia parametrów frequency shiftera; `MaxPlug.log` po wczytaniu finalnego
  `gen_core.genexpr` i testach nie zawiera błędów `gen~`/JS (tylko standardowe ostrzeżenie
  Live/Max o projekcie bez nazwy oraz komunikaty `jpatcher_attrsetosc…`).
- Zrzuty wszystkich 5 stron UI (100%) są w `../screenshots/`.

### 6.1. Testy audio na żywo (44,1 kHz, ścieżka tymczasowa `NEU_TEST`)

Konfiguracja: `.amxd` z User Library, nuta MIDI 95, `Tune` +21,31 ct, kanał 1 dzielnik 1:1,
filtr Formant (Pitch 5,5 V, Rezonans 0), kanały 2–4 Mix 0%, `Aux Mix` 0 V, ADSR A0/D0/S100/R0,
`Gate/ADSR` +5 V, `Poziom` 100%. Oscylatory kanałów 2–4 nadal zasilają wspólną szynę (zgodnie
z architekturą N0003), więc widmo suche ma prążki 1000, 500, 333,3 i 250 Hz (1000 Hz dominujący).

Pomiar FFT (segment 0,5–3,5 s, okno Hanna):

| Ustawienie | Prążek 1000 Hz | Prążek przesunięty | Uwagi |
|---|---:|---:|---|
| Mix 0%, Shift 0 | 0,02662 | — | sucho; 500 Hz = 0,02406; RMS 0,0296; peak 0,0958 |
| Mix 100%, Shift +200 Hz | 3,0e-7 (−98,9 dB wzgl. dry) | 1200 Hz = 0,02656 | lustro 800 Hz = 8,0e-6 (−70,4 dB wzgl. 1200 Hz); DC 1,0e-8; peak 0,0761 |
| Mix 100%, Shift −200 Hz | 1,0e-7 (−108,3 dB wzgl. dry) | 800 Hz = 0,02656 | lustro 1200 Hz = 7,9e-6 (−70,5 dB wzgl. 800 Hz); DC 1,4e-7; peak 0,0748 |
| Mix 50%, Shift +200 Hz | 0,01331 | 1200 Hz = 0,01328 | obecne obie wstęgi; peak 0,0691 |
| Mix 0%, Shift +200 Hz | 0,02662 | 1200 Hz = 0 | identyczne widmo jak dry (sucha ścieżka nietknięta) |

- **Automatyzacja:** 5 cykli zmian `Mix` 0↔100% i `Shift` 0→±500 Hz przez Live API
  (skoki co ~0,3–0,6 s); DC 4,6e-6, peak 0,0958, max |Δpróbki| 0,02042 (sucho: 0,02045),
  brak próbek odstających > 2,5× p99,9 — brak trzasków, clippingu i nieciągłości.
- **Latencja toru mokrego:** pomiar fazy względem ścieżki suchej w jednym nagraniu
  (`Mix` 0→100% przy `Shift` 0), prążki 250–2000 Hz; nachylenie fazy daje opóźnienie grupowe
  **0,406 ms** — zgodne z modelem referencyjnym w tym samym pasmie (0,406 ms; 0,341 ms
  przy 1 kHz). Ścieżka sucha (`Mix=0%`) nie ma dodatkowego opóźnienia.
- **CPU:** proces Live 24,6% jednego rdzenia podczas odtwarzania (4 s) vs 26,5% w spoczynku
  (2 s), 20 rdzeni logicznych — brak mierzalnego wzrostu (pomiar przez `TotalProcessorTime`).
- Przebieg testu i nagrania WAV: pliki tymczasowe poza repozytorium; ścieżka `NEU_TEST`
  i `LivePilot_Analyzer` na masterze usunięte, transport zatrzymany, sesja przywrócona.
