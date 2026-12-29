# ReMixturTrautonium (v1.2 — oscylatory i barwa, filtry SVF, MPE/zegar ADSR/FS Mod)

**ReMixturTrautonium to nowy instrument Max for Live** (`.amxd`, chunk `iiii`) zbudowany na
ideach i rozwiązaniach zaczerpniętych z trzech grup źródeł:

- **historycznego Mixturtrautonium Oskara Sali** (1948–1952) — zasada master + cztery
  subharmoniczne, mixture/banki podziałów, rezonatory formantowe, oscylator pomocniczy;
- **wtyczki Neumixturtrautonium** (Rick Jelliffe, 2005; SynthEdit 1.x, VST 2, 32-bit) —
  architektura syntezy, zakresy parametrów, presety fabryczne, analiza grafu i DLL
  (etapy A i B; zob. [`docs/reverse_engineering_vst.md`](docs/reverse_engineering_vst.md)
  oraz raporty w `analysis/`);
- **innych źródeł** — m.in. frequency shifter SSB Sali (1965), opracowania muzealne
  i techniczne o Trautonium/Mixturtrautonium oraz autorskie rozwiązania dostosowane
  do Live 12 (Osmose MPE, Touché, CC, temperamenty, tryby gry, modulacje S/R).

**Nie jest kopią, portem ani wierną reimplementacją 1:1 żadnego z tych źródeł.**
Świadomie wybiera, upraszcza, rozwija i zmienia ich elementy, a część funkcji (m.in.
temperamenty, S/R, MPE, presety wibrata, frequency shifter SSB) jest autorska. Kod DSP
(`gen~`/genexpr) i UI (`jsui`/mgraphics) napisano od zera na podstawie analizy wzorca;
urządzenie nie zawiera kodu ani zasobów binarnych wtyczki.

> **Terminologia w dalszej części dokumentu:** „wzorzec VST” lub „wtyczka” oznacza
> Neumixturtrautonium (2005), a „oryginał historyczny” — Mixturtrautonium Sali.
> Określenia „oryginalny”/„oryginału” przy parametrach i presetach odnoszą się do
> wzorca VST 2005, chyba że wyraźnie wskazano inaczej; nie oznaczają celu
> odwzorowania 1:1.

## Co zawiera v1.2 (Etapy 1–3 scalone)

Wersja v1.2 łączy trzy addytywne etapy prac: **Etap 1** (oscylatory i barwa),
**Etap 2** (filtry SVF 2× oversampling, limiter, tryby) oraz **Etap 3** (MPE per głos,
zegar ADSR z Live, zewnętrzna modulacja frequency shiftera). Stan końcowy:
**109 kontrolek Live** (70 diali + 37 menu + 1 toggle + 1 tab; 110 z `Device On`),
**6 stron** (Miks / Filtry / Gra / Strój / S/R / Oscyl), 16 presetów fabrycznych bez zmian.
Szczegółowa lista zmian i zgodność: [`docs/changelog_v1.2.md`](docs/changelog_v1.2.md).

### Przebieg sygnału (skrót)

```
MIDI / MPE (osmose_mpe.js) → poly_voices.js (2 głosy, kanał nuty i ekspresja per głos)
→ gen~ (gen_core.genexpr), per głos:
   f0 = 440·2^((nuta + temperament + Transp. + Fine + Portamento + wibrato + bend)/12)
        × dryf Analog (5 wolnych LFO, ±3,5 ct przy 100%)
   → 5 oscylatorów: K1–K4 f0/(2·dzielnik) (+ Nachbar na K4), Aux f0·2^(Aux Frequenz/1200)
     [Saw/Sine/Ramp/Triangle/Pulse, Pulse Width, Phase Mod × PM Depth,
      polyBLEP (Saw/Ramp/Pulse) / polyBLAMP (Triangle), slew przy zmianie przebiegu]
   → RJ_Swarf (2-próbkowy averager wg Pitch) → WaveShaper (krzywa znormalizowana × Drive)
   → saturacja Analog (Padé tanh) → DC blocker 5 Hz (per oscylator)
   → Mix/Pan kanału (aux: Aux Mix) → wspólna szyna N0003
   → 4 × [2× SVF TPT przy 2·sr: Q(r), limiter stanów, halfband 17-tap
          tryby: HP→BP (dom.) / LP 4-pole / BR / Bypass, wygładzanie 10 ms]
   → Pan (przy 2·sr) → suma kanałów głosu → decymacja halfband 2×→1×
   → wzmocnienie głosu: ADSR × velocity (gate ADSR = nuta AND opcjonalny puls zegara Live)
   → suma głosów × pgain (MPE Press) → DC blocker 5 Hz
   → frequency shifter SSB: LPF 15 kHz → para I/Q all-pass 6+6 → I·cos − Q·sin
     (HP 15 Hz na mokrej ścieżce); Δf = Shift + Fine + LFO Mod. + FS Mod (zewn.)
   → miks liniowy O/U/O+U (Mix 0/50/100%) + szum tła (Noise, po FS)
   → Poziom ×1,2 → clip ±0,98 → wyjście stereo
```

### Etap 1 — oscylatory i barwa (strona **Oscyl**)

- **Bogatszy oscylator per kanał (1–4) i aux**: menu przebiegu **Saw** (piła rosnąca,
  domyślna — brzmienie i algorytm zgodne z v1.1) / **Sine** / **Ramp** (piła opadająca) /
  **Triangle** / **Pulse**. **Saw/Ramp/Pulse**: polyBLEP (Pulse: oba zbocza, przebieg
  zero-średniowy), **Triangle**: polyBLAMP na grzbiecie i dolinie. **Pulse Width** 0–100%
  (domyślnie 50%, clamp 2–98%) i **PM Depth** 0–100% (domyślnie 0%) działają osobno dla
  każdego z 5 oscylatorów; wspólna gałka **Phase Mod** ustawia stosunek modulatora 0–8×
  (domyślnie 2,00×, PM w stylu Yamahy; własny akumulator fazy modulatora daje prawdziwe
  wstęgi nieharmoniczne przy stosunkach niecałkowitych). Zmiana przebiegu przechodzi przez
  slew (96 próbek, τ = 4 próbki), a PW/PM/Drive są wygładzane (8 ms) — brak klików
  i zipper noise.
- **Charakter analogowy / tyratronowy**: **Analog** 0–100% (domyślnie 30%) steruje
  powolnym dryfem strojenia każdego oscylatora (5 nieskorelowanych LFO 0,061–0,151 Hz,
  maks. ±3,5 ct przy 100%, ok. ±1,05 ct przy domyślnych 30%) oraz delikatną nieparzystą
  saturacją szczytów (Padé tanh, maks. 45% przy 100%). **Noise** 0–100% (domyślnie 20%)
  dodaje bardzo niski, zero-średni szum tła L/R (LCG Park-Millera; 100% ≈ −64,8 dBFS RMS,
  20% ≈ −92,7 dBFS RMS, 0% = dokładne zero) po frequency shifterze, przed poziomem
  wyjściowym. Domyślne wartości nie zmieniają strojenia statycznego ani nie podnoszą DC.
- **WaveShaper** w torze audio po RJ_Swarf, przed wspólną szyną (dla każdego z 5
  oscylatorów): odzyskana krzywa z VST (punkty −5…5 → −3,7…5) znormalizowana do
  `[-0,2…1,25]` (zero przy x = 0, 11 punktów dokładnie, monotoniczna), mieszana z sygnałem
  przez **Drive** 0–100% (domyślnie 20%; 0% = pełne pominięcie, 100% = pełna krzywa),
  następnie saturacja analogowa i DC blocker 5 Hz (brak DC, headroom: peak ≤ 1,0 przy
  domyślnych ustawieniach; przy Drive 100% poziom nie rośnie).
- **Wydajność**: per-sample `pow()` w f0 i cutoffach zastąpione wielomianem Czebyszewa
  5. stopnia dla 2^f + cache 2^n na zmianę części całkowitej (błąd względny < 2,3e-7,
  ≤ 0,0004 ct); `pow(100, r)`/`sqrt(Q)` filtrów liczone tylko przy zmianie Rezonansu,
  `2^(Aux/1200)` i `2^(Nachbar/1200)` tylko przy zmianie parametru; czasy ADSR/wibrata
  bez `pow()`. W stanie ustalonym: 0 `pow()` i 0 `sqrt()` na próbkę (wcześniej 32 `pow()`
  + 8 `sqrt()`), poza `pow()` w fazie Release (2).
- **Strona „Oscyl”** (6. tab): 5 paneli (Kanały 1–4 + Pomocniczy) z menu przebiegu,
  PW i PM Depth, panel Phase Mod (stosunek) oraz panel Barwa (Drive, Analog, Noise).
  Wszystkie nowe kontrolki mają polskie Info View, natywne kolory i brak `hint`.

### Etap 2 — filtry SVF (strona **Filtry**)

- **Rezonans — kalibrowane mapowanie i limit:** `r = clamp(fr/9.7, 0, 1)`,
  `Q(r) = 0,7071 · 2^(5,567·r + 0,577·r⁶)` (Q 0,707…50; w typowym zakresie 0,8–1,25×
  dawnego `Q = 0,5·100^r`, przy zerze Butterworth zamiast Q=0,5). Tłumienie `k = 1/Q`
  jest modyfikowane przez **miękki ogranicznik stanów 4. rzędu** (`v / (1+(v/L)^4)^(1/4)`)
  w pętli obu SVF: limity `L = 6·√Q` dla stanu BP i `8·√Q` dla stanu LP. Ogranicznik
  pełni rolę dynamicznego „resonance limitu”: przy dużym sygnale i wysokim Q szczyt
  rezonansu jest kompresowany, a nie eksploduje jak dawna kaskada liniowa. Przy maksimum
  Rezonansu (`fr > ~9,67 V`, ostatnie ~0,03 V skali) włącza się **bezpieczny ogon
  samooscylacji** `β(r) = 0,05·smoothstep((r−0,994)/0,006)`: oscylacja ma częstotliwość
  ≈ cutoff, amplitudę ograniczoną do `B1=6` i nie rośnie w nieskończoność. Wszystkie
  16 presetów fabrycznych mają `fr ≤ 9,63 V`, więc pozostaje tłumione (β=0).
- **Cutoff:** świadomie **pozostawiono** kalibrowane mapowanie 1 V/okt w postaci
  domkniętej `cv = clamp(Pitch + Tryb·ton, 1…8,5) − 0,5 V`,
  `fc = 440·2^(cv−5)·2^(mslide−0,5)` (dokładny odpowiednik tabeli 512 wpisów 1 V/okt
  z 5 V = 440 Hz, zakres 19,4 Hz…3520 Hz × 0,707…1,414, clamp 20 Hz…0,45·sr). Prewarp
  `tan(π·fc/(2·sr))` w domenie 2×, wygładzanie 10 ms oraz limit 0,45·sr.
- **2× oversampling sekcji SVF:** oba filtry każdego kanału i oba głosy pracują przy
  `2·sr`; wejście wspólnej szyny jest interpolowane, a wynik głosów sumowany i decymowany
  wspólnym półpróbkowym filtrem **halfband 17-tap** (Kaiser β=7, środek 0,5; stałe
  w `gen_core.genexpr`). Charakterystyka małosygnałowa i poziom są zgodne z analitycznym
  TPT 1× (błąd ≤ ~3% w 250 Hz–2 kHz; szczyt przy fc również dla 3520 Hz), opóźnienie
  8 próbek (0,181 ms @44,1 kHz). Aliasing w rezonansie maleje o **17,8 dB**
  (fc=3 kHz, r=0,85) i **11,3 dB** (fc=5 kHz, r=0,5) względem równoważnego modelu 1×.
- **Wygładzanie:** jednobiegunowe filtry 10 ms (τ w zakresie 5–15 ms) dla cutoffu
  (osobno per głos/kanał), rezonansu (per kanał, wspólny dla obu głosów) i wag typu
  filtra; skok cutoffu daje ~6,4× mniejsze maksymalne przyrosty próbek, a przełączenie
  trybu ~3× mniejsze (brak zipper noise/trzasków).
- **Typ filtra per kanał (`ft1…ft4`):** menu `Typ` (K1–K4) w nowym panelu **Typ filtra**
  na stronie Filtry (2×2 pod panelem Strona, w wolnym miejscu 168×68 px): `HP→BP`
  (oryginalne HP → BP), `LP` (4-pole: SVF1 LP rezonansowy → SVF2 LP Butterworth,
  24 dB/okt), `BR` (wycięcie pasma) i `Bypass`. Przełączanie jest crossfadowane wagami
  10 ms; presety fabryczne nie nadpisują typu filtra (zostaje bieżący).
- **DC blocker 5 Hz** na sumie głosów przed frequency shifterem (2 stany): usuwa offset
  powstający przy prostowaniu asymetrycznej szyny w nieliniowym LP/Bypass, nie zmienia
  toru FS ani opóźnienia dry/wet. (Niezależnie każdy oscylator ma własny DC blocker 5 Hz
  po saturacji — patrz Etap 1.)

### Etap 3 — ekspresja MPE per głos, zegar ADSR i modulacja FS

- **MPE per głos:** `osmose_mpe.js` parsuje kanał nuty oraz ekspresję per kanał;
  `poly_voices.js` przypisuje każdemu z 2 głosów kanał MIDI nuty i wysyła do `gen~`
  osobne `v1bend`/`v1press`/`v1slide` oraz `v2bend`/`v2press`/`v2slide` (neutralne:
  bend 0, press 1, slide 0,5). W `gen~` bend trafia do wysokości i filtrów (Follow),
  slide do cutoffów, a press do gainu danego głosu. **Kanał 1 MIDI** pozostaje kanałem
  master/legacy (`mbend`/`mpress`/`mslide` — globalne, jak w v1.1); **kanały 2–16**
  to kanały per-nutowe MPE (Osmose „mpe”). W Mono/Legato głos podąża za wybraną nutą
  i jej kanałem (priorytet i Retrigger bez zmian). Źródła S/R `Osmose Press`/`Slide`
  nadal dotyczą aktywnej (ostatnio naciskanej) nuty.
- **Zegar ADSR z Live:** menu `Zegar ADSR` na stronie **Gra** (`Wył.`, `1/4`, `1/8`,
  `1/16`, `1/32`, `1/64`; domyślnie `Wył.`). `plugphasor~` podaje sample-accurate
  fazę beatu z transportu Live do `gen~` (`in 2`, w genexpr `in2`); w `genexpr`
  powstaje puls 50% i efektywny gate ADSR = gate nuty AND puls (analogia
  `BPM Clock V2 → AND Gate → ADSR`). Drugi ADSR bramkowy, wibrato i `Gate/ADSR Mix`
  dalej używają gate nuty. Przy zatrzymanym transporcie lub `Wył.` ADSR działa
  jak w v1.1; podziały liczone są względem beatu (1/4 = 1 puls/beat, 1/64 = 16 pulsów/beat).
- **Modulacja zewnętrzna frequency shiftera (opcjonalna):** na stronie **S/R**
  dial `FS Mod` (0…1000 Hz, domyślnie 0) + menu `Źr. FS Mod` (`Wyłączony`,
  Osmose Press/Slide, Mod Wheel, Breath, Foot pedal, Expression, CC16–CC19).
  Wartość źródła × FS Mod jest dodawana do ścieżki Δf frequency shiftera (razem z
  `Shift`, `Fine` i LFO `Mod.`); przy `FS Mod = 0` lub `Wyłączony` tor i bypass
  (`Mix 0%`) są identyczne jak w v1.1.

### Kompatybilność i presety (v1.1 → v1.2)

- **16 presetów fabrycznych bez zmian** — nie zawierają żadnych nowych pól. Po wczytaniu
  presetu parametry `wave1..4`/`wavex`, `pw1..4`/`pwx`, `pmd1..4`/`pmdx`, `pm`, `wdrive`,
  `analog`, `noise`, `ft1..ft4`, `clkdiv`, `fsmod`, `fsmodsrc` pozostają w bieżącym stanie
  (domyślnie: Saw, PW 50%, PM Depth 0%, Phase Mod 2,00×, Drive 20%, Analog 30%, Noise 20%,
  typ filtra HP→BP, zegar Wył., FS Mod 0/Wyłączony).
- **Kolejność parametrów:** kontrolki v1.1 (indeksy 0–81) zachowują nazwy i indeksy;
  Etap 3 dodał `fsmod` (82), `fsmodsrc` (83), `clkdiv` (84), Etap 1 dodał 19 kontrolek
  85–103, `Strona` (UI-only tab) jest teraz na indeksie **104** (w v1.1 była 82),
  a `ft1…ft4` (Etap 2) na końcu listy: **105–108**.
- **Brzmienie domyślne:** Saw pozostaje identyczny z v1.1, ale domyślne Drive 20% /
  Analog 30% / Noise 20% dają lekko ocieplony ton (H2 ≈ −25 dB przy sinusie, spadek
  poziomu ok. 0,7 dB) i delikatny dryf; filtry mają nową kalibrację Q, limiter i 2× OS.
  Dla toru oscylatora jak w v1.1 należy ustawić Drive 0%, Analog 0%, Noise 0% (nowa
  charakterystyka filtrów i DC blockery 5 Hz pozostają).
- Frequency shifter SSB, S/R, MPE, 2 głosy, banki, Nachbar, temperamenty działają bez zmian.

## Co zawiera v1.1 (etap C + frequency shifter SSB)

- **Bez pogłosu** — pogłos usunięty z DSP, UI i listy parametrów (decyzja projektowa);
  `UD-REVERB.SEM` pominięty w analizie.
- **Filtry za wzorcem VST (2× SV Filter na kanał)** — filtr 2: Hi Pass → wejście
  filtra 1; filtr 1: Band Pass → `Pan`; wspólna szyna wejściowa (suma 4 oscylatorów
  subharmonicznych + aux). Sterowanie za wzorcem VST: **Pitch** −1…9 V (1 V/okt), **Rezonans**
  0…9,7 V, **Tryb** Formant/Follow. Wzór cutoffu (autorski, nie kopia tabel DLL):
  `clamp(Pitch + Follow·ton, 1…8,5) − 0,5 V`, `f = 440·2^(cv−5)·2^(mslide−0,5)`;
  Formant = stały cutoff, Follow = cutoff podąża za tonem. *(W v1.2 filtry rozszerzone
  o 2× oversampling, kalibrowane Q, limiter, tryby LP/BR/Bypass i wygładzanie 10 ms —
  patrz Etap 2 wyżej; cutoff pozostał 1 V/okt.)*
- **RJ_Swarf** — po każdym oscylatorze (4 kanały + aux) półpróbkowy averager
  `(in[n]+in[n−1])/2` dla Pitch>0,6 V (0,5–0,6 V blend, <0,5 V przelot), zgodnie z analizą wzorca.
- **Wysokość kanałów za wzorcem VST**: `f_kanał = f0 / (2·dzielnik)` (stała −1 V z grafu),
  oscylator pomocniczy `f_aux = f0·2^(Frequenz/1200)` i **Aux Mix** 0…8 V (domyślnie 7,26 V).
- **Nachbar** — kanał 4, 3 banki, zakres **0…−240 ct** (suwaki wzorca VST 0…−0,2 V), sumowany
  z `log2(dzielnika)` przed odjęciem.
- **Wibrato** — 2–8 Hz (6,0 Hz), głębokość 0–100 ct, Atak/Release 0–12 s, preset I/II/III.
- **Obwiednia** — ADSR z 5 suwakami oraz **drugi ADSR bramkowy** (A0, D5, S10, R0) i suwak
  **Gate/ADSR Mix** (`GateOrADSRMix` −2…+5 V, X-Mix liniowy); **Aftertouch** i **Modulation**
  (0…10 V) dodają do Sustain (razem z S/R); Velocity skaluje głośność.
- **Strojenie i gra** — `Transp.` ±24 st, **Fine ±100 ct**, **Portamento 0…10 V** (→ 0–2 s),
  **Oktawa** −1/0/+1 (Tuner), **Tryb gry** (Polifonia 2 / Legato / Mono), **Priorytet mono**
  Off/Low/High/Last, **Retrigger** w Legato. Zostajemy przy 2 głosach.
- **Frequency shifter SSB** (zamiast dawnego pitch shiftera Delay+rampy+X-Mix) — para
  kwadraturowa I/Q z 6+6 sekcjami all-pass na kanał, modulator `I·cos − Q·sin`, LPF
  wejściowy 15 kHz (2-pole), HP 15 Hz na mokrej ścieżce, LFO swobodnie biegnący i miks
  liniowy. Parametry: **Shift** −5000…+3000 Hz, **Fine** −100…+100 Hz, **Mix** 0…100%
  (0% = O/sucho, 50% = O+U, 100% = U/przesunięty), **Mod.** 0…500 Hz, **Rate**
  0,05…10 Hz. Tabele all-pass dla 44,1/48/88,2/96/192 kHz (dla innych temp wybierana
  najbliższa); tłumienie niepożądanej wstęgi ≥ 43 dB w 80 Hz–16 kHz i ≥ 56 dB w 30–80 Hz
  (44,1 kHz), latencja toru mokrego ~0,35 ms przy 1 kHz; `Mix=0%` nie dodaje latencji.
  W v1.2 doszła zewnętrzna modulacja `FS Mod`/`Źr. FS Mod` (Etap 3).
  **Breaking change (v1.0 → v1.1):** stare parametry `psamt`/`psmix`/`psmod`/`pspm`/`psfreq`
  usunięte bez mapowania; stare sesje `.als` tracą ustawienia pitch shiftera, a shifter
  startuje w bypassie (Mix 0%).
- **16 fabrycznych presetów wtyczki Neumixturtrautonium** (Morton, Josef, Ryuichi, Zippy, N-S_strings_I,
  N-S_strings2_II, N-S_strange_I, N-S_sadStrings_I, N-S_organ_I, N-S_far theremin_II,
  N-S_metallo, N-S_cello_III, Telstar, deMille, Velvet Bassoon, Plucked) — dane z
  `analysis/se1_control_presets.json` i `se1_patchmanager.json`; menu `Preset` wczytuje
  dzielniki 3 banków, Pitch/Rezonans/Pan/Mix kanałów, Nachbar, Aux, wibrato, ADSR,
  ekspresję, master i poziom. Presety 16–127 zignorowane (decyzja). Frequency shifter nie
  ma pól w presetach — po wczytaniu presetu pozostaje w bieżącym stanie (domyślnie bypass).
- **Zachowane z v0.9**: 2 głosy i tryby gry, temperament (Root + 11 stopni ±50 ct + 7 presetów),
  modulacje S/R (S Mod/R Mod, źródła Osmose/Touché/CC/velocity), Osmose bend/press/slide,
  banki I/II/III (menu + CC1), 2 głosy, polskie Info View na każdej kontrolce.

### Taby (6 stron)

`Strona` (`live.tab`): **Miks** (kanały, Nachbar, Pomocniczy, Strojenie, Wibrato,
Obwiednia, Frequency shifter, Wyjście, Stan, Bank), **Filtry** (4 panele: Pitch, Rezonans,
Tryb Follow/Formant + panel **Typ filtra**: K1–K4 `HP→BP`/`LP`/`BR`/`Bypass`),
**Gra** (Tryb gry, Oktawa, Priorytet mono, Retrigger, Zegar ADSR + opis),
**Strój** (11 gałek temperamentu, Root, Preset stroju, Preset fabryczny 16),
**S/R** (S Mod/R Mod + źródła, Aftertouch, Modulacja, Gate/ADSR Mix, FS Mod + Źr. FS Mod
+ opis), **Oscyl** (5 paneli oscylatorów: Przebieg, PW, PM Depth; panel Phase Mod;
panel Barwa: Drive, Analog, Noise). Pasek tabów: 6 pozycji w 156 px, font 9 pt.

### Parametry Live (109 kontrolek: 70 diali + 37 menu + 1 toggle + 1 tab; 110 z `Device On`)

| Grupa | Parametry |
|---|---|
| Kanał 1–4 (banki) | `K1..K4 Podz I`, `K1..K4 Podz II`, `K1..K4 Podz III` (menu `1:1`…`1:20`) |
| Kanał 1–4 (miks) | `K1..K4 Mix` (0–100%), `K1..K4 Pan` (−100…100) |
| Filtry 1–4 | `K1..K4 Pitch` (−1…9 V), `K1..K4 Rezon.` (0…9,7 V), `K1..K4 Tryb` (`Formant`/`Follow`), `K1..K4 Typ` (`HP→BP`/`LP`/`BR`/`Bypass`, dom. `HP→BP`) |
| Nachbar | `Nachbar I`, `Nachbar II`, `Nachbar III` (−240…0 ct) |
| Oscylator pomocniczy | `Aux Frequenz` (0–12 ct, 4,8), `Aux Mix` (0–8 V, 7,26) |
| Strojenie | `Transp.` (±24 st), `Fine` (±100 ct), `Portam.` (0–10 V) |
| Oscylatory (4 kanały + aux) | `K1..K4 Wave`, `Aux Wave` (menu Saw/Sine/Ramp/Triangle/Pulse, dom. Saw), `K1..K4 PW`, `Aux PW` (0–100%, dom. 50%), `K1..K4 PM Depth`, `Aux PM Depth` (0–100%, dom. 0%) |
| Phase Mod / Barwa | `Phase Mod` (0–8×, dom. 2,0), `Drive` (0–100%, dom. 20%), `Analog` (0–100%, dom. 30%), `Noise` (0–100%, dom. 20%) |
| Wibrato | `Wibrato` (0–100 ct), `Wibr. tempo` (2–8 Hz), `Wibr. atak`, `Wibr. rel.` (0–100%), `Wibr. preset` (I/II/III) |
| Obwiednia | `Atak`, `Decay`, `Sustain`, `Release`, `Velocity` (0–100%) |
| Frequency shifter | `Frequency Shifter Shift` (`Shift`, −5000…+3000 Hz), `Frequency Shifter Fine` (`Fine`, −100…+100 Hz), `Frequency Shifter Mix` (`Mix`, 0–100%), `Frequency Shifter LFO Depth` (`Mod.`, 0–500 Hz), `Frequency Shifter LFO Rate` (`Rate`, 0,05–10 Hz) |
| Wyjście / Bank | `Poziom` (0–100%), `Bank` (I/II/III) |
| Gra | `Tryb gry` (Polifonia 2/Legato/Mono), `Oktawa` (−1/0/+1), `Priorytet` (Off/Low/High/Last), `Retrigger` (toggle), `Zegar ADSR` (Wył./1/4/1/8/1/16/1/32/1/64) |
| Temperament / Presety | `T I`…`T XI` (±50 ct), `Root` (C…B), `Preset stroju` (7), `Preset` (16 fabrycznych) |
| S/R i ekspresja | `S Mod`, `R Mod` (0–100%), `Źr. S Mod`, `Źr. R Mod` (12 źródeł), `Aftertouch` (0–10 V), `Modulacja` (0–10 V), `Gate/ADSR` (−2…+5 V), `FS Mod` (0–1000 Hz), `Źr. FS Mod` (11 źródeł) |
| Strona | `Strona` (tab: Miks/Filtry/Gra/Stroj/S/R/Oscyl; indeks 104) |

Kolejność w liście parametrów: kontrolki v1.1 (0–81), `fsmod` (82), `fsmodsrc` (83),
`clkdiv` (84), kontrolki Etapu 1 (85–103), `Strona` (104, UI-only), `ft1…ft4` (105–108).

Wszystkie kontrolki mają polskie `annotation_name` + `annotation` (Info View), brak `hint`;
`live.dial` mają jawne `needlemode` 1/2 i `dialcolor=akcent`, `fgdialcolor=#4c4c4c`.

## Pliki

| Plik | Opis |
|---|---|
| `build_device.py` | generator `.amxd`/`.maxpat` (Python 3, bez zależności); walidacja 109 kontrolek, 6 stron, kolejności parametrów, presetów, geometrii i adnotacji |
| `gen_core.genexpr` | kod DSP: 2 głosy, 4 kanały + aux, oscylatory Saw/Sine/Ramp/Triangle/Pulse (polyBLEP/polyBLAMP, PW, Phase Mod/PM Depth, slew), dryf i szum, WaveShaper + saturacja + DC blockery, RJ_Swarf, 2× SVF/kanał 2× oversampling z limiterem, samooscylacją, wygładzaniem i trybami HP→BP/LP/BR/Bypass, ADSR + gate mix, frequency shifter SSB (I/Q all-pass), ekspresja MPE per głos, bramkowanie ADSR zegarem z Live (`in2`), zewnętrzna modulacja FS |
| `remixturtrautonium_ui.js` | panel `jsui` (mgraphics): tło, panele, podpisy, wartości, 6 stron (w tym Oscyl, panel Typ filtra, Zegar ADSR, FS Mod) |
| `osmose_mpe.js` | parser MIDI: nuty z kanałem, ekspresja per kanał MPE (bend/pressure/CC74), `mbend`/`mpress`/`mslide` dla kanału 1, CC1/2/4/11/16–19 |
| `poly_voices.js` | alokacja 2 głosów, Legato/Mono, priorytet mono, Retrigger, routing ekspresji MPE per głos (`v1*/v2* bend/press/slide`) |
| `test_mpe_clock.js` | test Node: symulacja MPE dwóch nut na różnych kanałach, voice stealing, Legato/Mono, legacy, Retrigger (46 testów) |
| `factory_presets.json` | 16 fabrycznych presetów (mapowanie na parametry device; bez nowych pól v1.2) |
| `ReMixturTrautonium.amxd` / `ReMixturTrautonium.maxpat` | produkty buildu |
| `docs/changelog_v1.2.md` | changelog wydania v1.2: Etapy 1–3, zmiany parametrów, zgodność v1.1 → v1.2 |
| `docs/reverse_engineering_vst.md` | scalone kluczowe ustalenia reverse engineeringu wzorca VST (etapy A i B): graf SE1, architektura, algorytmy `RJ_Swarf`/`RJ_Temper`/`CLOCK2`, MIDI learn, moduły DLL, dane presetowe, mapa różnic (z notką o stanie v1.2) |
| `docs/przeplyw_sygnalu.html` | **interaktywne diagramy przepływu sygnału** (samodzielna strona HTML/SVG/JS, offline): ReMixturTrautonium v1.1 (diagram nie był aktualizowany do v1.2), wtyczka Neumixturtrautonium (VST 2005) i fizyczne Mixturtrautonium Sali — klikalne bloki i połączenia, wyjaśnienia „W skrócie” przy każdym bloku, słowniczek pojęć, śledzenie tras, warstwy, opisy źródeł oraz symulator częstotliwości/cutoffów |
| `docs/analiza_mixturtrautonium.md` | analiza porównawcza: historyczne Mixturtrautonium Sali a ReMixturTrautonium (opis v0.9 jako tło + zmiany v1.1 i krótkie dopiski o v1.2; pełny stan parametrów — README) |
| `docs/plan_frequency_shifter_ssb.md` | plan wdrożenia i kryteria frequency shiftera SSB (v1.1; notka o v1.2) |
| `screenshots/01_live_device.png` … `05_sr.png` | zrzuty 5 stron z v1.1 (Live 12.4.17, 100%, 1285×222; 2026-12-29); brak zrzutów strony Oscyl, panelu Typ filtra, Zegara ADSR i FS Mod z v1.2 |
| `analysis/` | zbiorczo: etap A (netlista SE1, piny modułów, dane presetowe), etap B (raport deasemblacji SEM, `sem_findings.json`); `fs_reference.py` + `test_regression.py` + `fs_design.md` (model referencyjny, test regresyjny i wyniki frequency shiftera SSB); `osc_reference.py` + `osc_design.md` (model referencyjny i testy oscylatorów/barwy — Etap 1); `test_filters.py` (model i testy filtrów — Etap 2); `test_stage3.py` (MPE/zegar ADSR/FS Mod/amxd — Etap 3) |

Przebudowa:

```powershell
python devices\ReMixturTrautonium\build_device.py
```

Po buildzie skopiuj `ReMixturTrautonium.amxd`, `remixturtrautonium_ui.js`, `osmose_mpe.js`,
`poly_voices.js` (oraz opcjonalnie `factory_presets.json`) do
`Documents\Ableton\User Library\Presets\Instruments\Max Instrument\ReMixturTrautonium\`.

## Interaktywne diagramy przepływu sygnału

Otwórz [`docs/przeplyw_sygnalu.html`](docs/przeplyw_sygnalu.html) w przeglądarce — plik jest samodzielny, działa offline i nie wymaga instalowania niczego dodatkowego. To trzy diagramy z możliwością klikania, przygotowane z myślą o osobach, które chcą najpierw zrozumieć, „co tu się dzieje”, a dopiero potem wejść w szczegóły techniczne.

- **01 · ReMixturTrautonium v1.1** — jak z nuty i ruchów kontrolerów powstaje dźwięk w urządzeniu: dwa głosy, cztery tony subharmoniczne plus oscylator pomocniczy, wspólna suma, filtry, obwiednia, przesuwnik widma (frequency shifter SSB) i wyjście stereo. *(Diagram przedstawia stan v1.1 — nie obejmuje jeszcze nowych oscylatorów, filtrów 2× OS ani MPE/zegara/FS Mod z v1.2.)*
- **02 · Neumixturtrautonium (VST 2005)** — co było w środku wtyczki, z której zaczerpnięto część pomysłów: wspólne linie wysokości i bramki, tory akordu, filtry, obwiednie, pogłos i delayowy „Pitch Shifter”. Szare i czerwone bloki pokazują rzeczy pominięte, usunięte lub podejrzane w nowym urządzeniu.
- **03 · Mixturtrautonium Sali (1948–1952)** — jak działał lampowy instrument Oskara Sali: struna i pedał, master, cztery generatory subharmoniczne, filtry formantowe, wzmacniacze, dodatki (Schlagwerk, szum, metronom) oraz zewnętrzny frequency shifter `Tonumsetzer TU1`.

**Jak z tego korzystać:**

- kliknij dowolny blok — panel obok pokaże najpierw krótkie wyjaśnienie **„W skrócie”**; techniczne wzory i oznaczenia z grafu (np. `N0001`, `P0`, `#1251`) są domyślnie schowane pod przyciskiem **„Pokaż szczegóły techniczne”**, a niżej znajdziesz linki do plików źródłowych;
- kliknij linię, żeby zobaczyć, co płynie między blokami; wybrany blok podświetla całą swoją trasę, a `Esc` lub „Wyczyść trasę” wraca do widoku ogólnego;
- przełączniki warstw ukrywają sterowanie, dodatki lub tory opcjonalne, a przyciski `−`, `+` i „Dopasuj” zmieniają skalę rysunku;
- pod zakładkami jest rozwijany **słowniczek** (master, subharmoniczna, filtry, ADSR, LFO, MPE, SSB i inne pojęcia);
- na dole każdej zakładki znajduje się **symulator**: zmieniasz nutę, bank, Aux Frequenz, Aux Mix lub Nachbar i widzisz, jakie częstotliwości oraz cutoffy z tego wychodzą. Dla urządzenia liczby pochodzą z formuł `gen_core.genexpr`; dla VST i instrumentu fizycznego są to wartości poglądowe. Symulator **nie odtwarza dźwięku**.

## Instalacja i użycie

1. W Live: Browser → User Library → Presets → Instruments → Max Instrument → ReMixturTrautonium;
   przeciągnij na ścieżkę **MIDI**.
2. Graj nutami MIDI. Menu `I`, `II`, `III` w panelach kanałów ustawiają dzielniki w trzech
   bankach; `Bank` (lub CC1) wybiera bank. `Nachbar` obniża kanał 4 o 0…−240 ct w banku.
3. Strona **Filtry**: `Pitch` w woltach (1 V/okt), `Rezonans` w woltach, `Tryb` Follow/Formant
   oraz `Typ` (panel **Typ filtra**: HP→BP / LP / BR / Bypass per kanał).
4. Strona **Gra**: tryb gry, Oktawa, Priorytet mono, Retrigger, `Zegar ADSR`
   (Wył. / 1/4 / 1/8 / 1/16 / 1/32 / 1/64 — synchronizuje bramkowanie ADSR z transportem Live).
5. Strona **Strój**: `Preset` (16 fabrycznych) lub `Preset stroju` (temperamenty) + Root/gałki.
6. Strona **S/R**: S Mod / R Mod + źródła (Osmose, Touché, CC), Aftertouch/Modulacja/GateADSR
   oraz `FS Mod` + `Źr. FS Mod` (zewnętrzna modulacja frequency shiftera).
7. Strona **Oscyl**: przebieg (Saw/Sine/Ramp/Triangle/Pulse), PW i PM Depth dla każdego
   z 5 oscylatorów, wspólny `Phase Mod` oraz barwa (`Drive`, `Analog`, `Noise`).
8. Osmose: podłącz portem 1 (play), w Live MIDI From = Osmose Port 1; w Osmose preset „mpe”
   (lub legacy single-channel). Patch ma `is_mpe = 1`. Kanał 1 MIDI to kanał master/legacy
   (bend/press/slide globalne), kanały 2–16 niosą ekspresję per głos (2 głosy).
9. Touché: standalone wysyła CC16–CC19 (dostępne jako źródła S/R i FS Mod).
10. Menu presetów (`Preset`, `Preset stroju`, `Wibr. preset`) mają wpis `—` (indeks 0) jako stan
    początkowy i pokazują nazwę wybranego presetu. Wyjście menu jest bramkowane przez 100 ms
    po starcie urządzenia (`thisdevice → delay 100 → message 1 → gate`), więc wczytanie projektu
    nie nadpisuje wykręconych parametrów presetem (np. „Morton”). Ponowny wybór tego samego
    presetu wymaga zmiany pozycji menu (jak w każdym `live.menu`).

## Weryfikacja v1.2 (offline, 2026-12-29)

Stan po scaleniu Etapów 1–3 (gałąź `main`, commit `55c68b5`); testy wykonane bez Live.

- `python build_device.py`: **sanity OK — 70 diali + 37 menu + 1 toggle + 1 tab = 109
  kontrolek** (109 parametrów Live + `Device On` = 110), 6 stron
  Miks/Filtry/Gra/Stroj/S-R/Oscyl; walidacja sprawdza m.in. domyślne wartości i obecność
  wszystkich nowych parametrów w `genexpr`, stałe krzywej i 2^x, brak bezwarunkowego
  `pow()`/`msfac`, brak `abs/&&/!=` w genexpr, polskie adnotacje, brak `hint`, geometrię
  w 1260×162, widoczność kontrolek per strona, kolejność (`Strona` = 104, `ft1..ft4` =
  105–108), 16 presetów fabrycznych i brak w nich nowych kluczy.
- `python analysis/test_stage3.py`: **43/43 PASS** — m.in. `build()`/`validate()`, odczyt
  `.amxd` (109 kontrolek: 70+37+1+1), adnotacje, obecność `in 2` i `plugphasor~`,
  mapowanie i symulacja zegara ADSR, neutralność MPE, modulacja FS (indeksy źródeł,
  `fsmod=0`/`fsmodsrc=0` = brak zmian), presety bez nowych pól.
- `python analysis/fs_reference.py`: **ALL PASS — 52 testy** (frequency shifter SSB bez
  regresji; tabele all-pass i nazwy parametrów nadal zgodne z genexpr).
- `python analysis/osc_reference.py`: **ALL PASS — 64 testy** (model referencyjny,
  niezależny od kodu w Live; m.in.):
  - strojenie: fast exp2 vs `pow()` — maks. błąd **0,0004 ct** (f0 i cutoffy w pełnym
    zakresie), A4 = 439,99990 Hz, Q/k/1/sqrt(Q) identyczne;
  - widmo 1 kHz: Saw H1 = 0,636 (H2 −6,1 dB, H3 −9,7 dB), Sine harmoniczne < −80 dB,
    Ramp = lustrzana polaryzacja Saw, Triangle parzyste < −80 dB (H3 −19,1 dB, H5 −28 dB),
    Pulse 50% H2 < −100 dB, Pulse 10–90% zero-średniowy (|DC| < 1e-3), brak NaN;
  - aliasing (FFT, biny harmonicznych): poprawa vs naive — Saw/Ramp/Pulse **13,7–17,2 dB**
    przy 1 kHz i 5 kHz (BL −23…−34 dB), Triangle (polyBLAMP) **11,6–12,3 dB** (BL −38…−60,5 dB);
  - Phase Mod: PM Depth 0 = brak zmian; ratio 0,5 + 60% daje wstęgi 500/1500 Hz
    (nieharmoniczne, zero-średnie); skrajne ustawienia (ratio 2–3, 80–100%) bez NaN;
  - WaveShaper/barwa: 11 punktów odzyskanej krzywej odwzorowane dokładnie (s(0)=0, zakres
    [−0,2…1,25], monotoniczna), Drive 0%/Analog 0% przezroczysty (< 1% błędu od DC blockera
    5 Hz), domyślne 20%/30% → H2 ≈ −25 dB, poziom −0,7 dB, peak 0,958; Drive 100% → H2 −8,7 dB,
    RMS nie rośnie, peak ≤ 1,0; wejście losowe [−1,5;1,5] i stałe DC → wyjście ograniczone,
    DC < 1e-3; tor Saw→Swarf→shaper→SVF bez NaN, DC ≈ 0;
  - dryf: Analog 0% = 1,0; 100% → ±3,5 ct (5 LFO 0,061–0,151 Hz, nieskorelowane), domyślne
    30% → ±1,05 ct; błąd linearyzacji 2^(ct/1200) ≈ 2e-6;
  - szum: Noise 0% = dokładne zero; 20% → −92,7 dBFS RMS, 100% → −64,7 dBFS RMS,
    zero-średni, L/R nieskorelowane, rozrzut 4 okien 1 s = 0,04 dB;
  - przełączanie przebiegu Saw→Sine: slew ogranicza skok do 0,25× (0,39 vs 1,56),
    po 200 próbkach wierny nowy przebieg; domyślny Saw identyczny z v1.1 (0,0 różnicy).
- `python analysis/test_filters.py`: **ALL PASS — 38/38** (ok. 8 s) — synchronizacja
  stałych/wzorów z `gen_core.genexpr`, mapowania Q/cutoff/beta, odpowiedź częstotliwościowa
  4 trybów vs analiza TPT (błąd ≤ 3%, także 96 kHz), stabilność przy skrajnych fc (20 Hz–19 kHz)
  × r (0–1) × 4 tryby z głośnym sygnałem (brak NaN/inf, szczyt ≤ 8), brak DC (sinus w pełnych
  okresach, staloprąd, prostowanie LP + DC blocker), headroom (BP ≤ 6, LP ≤ 8 przy r=1),
  samooscylacja ograniczona (f≈fc) i wyłączona przy fr=9,63 V, poziom domyślnego głosu
  (peak 0,475 / RMS 0,099), wygładzanie i brak trzasków, aliasing 1× vs 2× (−17,8 dB przy
  fc=3 kHz r=0,85; −11,3 dB przy fc=5 kHz r=0,5).
- `python analysis/test_regression.py`: **ALL PASS — 3 testy** (synchronizacja tabel FS
  z modelem, brak trzasków przy skokach Mix/Shift, headroom i stabilność Mix 50% / skrajny Shift).
- `node test_mpe_clock.js`: **46/46 PASS** (MPE dwóch nut na różnych kanałach, voice
  stealing, Legato/Mono, legacy, Retrigger, running status CC74).
- **Audyt:** skrypt `audit_amxd.py` nie jest śledzony w repozytorium (brak go w tym
  worktree); równoważne sprawdzenia (109 parametrów/kontrolek, 109/109 polskich adnotacji,
  brak `hint`, obiekty w `devicewidth`) są częścią walidacji `build_device.py`
  i `analysis/test_stage3.py`.
- **Live:** zgodnie z zakresem Etapów 1–3 nie uruchamiano Live/LivePilot — **weryfikacja
  w Live po scaleniu pozostaje do wykonania** przez integratora: kompilacja `gen~`
  z całym scalonym kodem (składnia genexpr, zmienne History), wygląd 6 stron i nowych
  paneli (Oscyl, 6 tabów w 156 px, Typ filtra, Zegar ADSR, FS Mod) przy 100%/125%, odsłuch
  (przebiegi, PW, PM, WaveShaper/Drive, dryf/szum, tryby filtrów, samooscylacja, zegar
  ADSR, FS Mod), wczytywanie 16 presetów, realny CPU oraz odświeżenie zrzutów ekranu.

## Weryfikacja v1.1 (2026-12-29) — historyczna, przed Etapami 1–3

> Testy Live z tej sekcji dotyczą wersji v1.1 (84 parametry, 5 stron) i nie były
> powtarzane po Etapach 1–3.

- `python build_device.py`: walidacja OK — **55 diali + 26 menu + 1 toggle + 1 tab = 83
  kontrolki** (83 parametry Live + `Device On` = 84), polskie adnotacje, `needlemode`/kolory,
  spójność patchlines, 16× komunikaty presetów, brak `psamt`/`psmix`/`psmod`/`pspm`/`psfreq`
  w parametrach, `genexpr` i presetach, obecność nowych 5 parametrów.
- `audit_amxd.py`: **25/25 PASS** — 83 parametry, 83 kontrolki, 83/83 polskie adnotacje,
  wszystkie widoczne obiekty mieszczą się w `devicewidth`.
- `python analysis/fs_reference.py`: **ALL PASS — 52 testy, 0 błędów** — `check_genexpr_sync`
  (tabele all-pass i nazwy parametrów zgodne z modelem), tłumienie niepożądanej wstęgi
  43–49 dB w 80 Hz–16 kHz i 56–59 dB w 30–80 Hz (44,1–192 kHz), opóźnienie grupowe
  0,341–0,357 ms @ 1 kHz, testy 1 kHz ±200 Hz, odbicia −1200 Hz, 200+400 Hz → 600+800 Hz,
  Fine/clamp, Mix 0/50/100%, brak DC, LFO, headroom. Szczegóły: `analysis/fs_design.md`.
- **Live 12.4.17 (Windows), finalny build z User Library:**
  - device ładuje się jako `MxDeviceInstrument` `ReMixturTrautonium` z **84 parametrami**;
    `Shift` (−5000…+3000 Hz), `Fine` (−100…+100 Hz), `Mix` (0…100%), `Mod.` (0…500 Hz),
    `Rate` (0,05…10 Hz) są widoczne, mają domyślne 0 / 0 / 0 / 0 / 0,5 Hz i zapisują się
    przez Live API (`set_device_parameter` + odczyt);
  - **16 presetów fabrycznych** (menu `Preset`, wartości 1–16 = Morton…Plucked) wczytuje się
    kolejno bez błędów; wszystkie aplikują swoje wartości (np. Morton: K1 1:8, Mix 83,7%,
    Pitch 4,47 V; Zippy: K1 1:19, Nachbar I −122,4 ct), a frequency shifter pozostaje
    w bieżącym stanie (test z wartościami 200 Hz / 12,5 Hz / 35% / 50 Hz / 2 Hz pozostał
    niezmieniony po wszystkich presetach);
  - **`MaxPlug.log` bez błędów `gen~`/JS** po wczytaniu finalnego `gen_core.genexpr` z kodem
    frequency shiftera i po testach parametrów/presetów — jedyne nowe linie to standardowe
    ostrzeżenie Live/Max o nienazwanym projekcie (`a project without a name…`) oraz dwa
    komunikaty `jpatcher_attrsetosc…`; brak błędów kompilacji lub wykonania;
  - **UI:** wszystkie 5 stron sprawdzone wizualnie przy 100% — zrzuty `screenshots/01`–`05`
    (1285×222) odświeżone; panel `Frequency shifter` (5 diali w 230 px) mieści tytuł, podpisy
    i wartości. Układ jest w całości w logicznych 1260×162 px i skaluje się jednolicie; bezpośredni
    zrzut przy 125% nie był robiony (wymaga zmiany skalowania Windows i restartu Live);
  - **sesja:** testy na tymczasowej ścieżce `NEU_TEST`, następnie usuniętej; transport
    zatrzymany, przywrócone 3 oryginalne ścieżki (`Audio From Osmose`, `MIDI To Osmose`,
    `MIDI From Osmose`).
- **Instalacja:** `Documents\Ableton\User Library\Presets\Instruments\Max Instrument\ReMixturTrautonium\`
  zawiera `ReMixturTrautonium.amxd`, `remixturtrautonium_ui.js`, `osmose_mpe.js`,
  `poly_voices.js`, `factory_presets.json`; stary folder `NeuTrautonium` (v1.0) został
  przeniesiony poza User Library.
- **Testy audio na żywo w Live (44,1 kHz, 2026-12-29, ścieżka tymczasowa `NEU_TEST`):**
  - sucho (Mix 0%, Shift 0): dominujący prążek **1000 Hz** (amp. 0,02662), RMS 0,0296, peak 0,0958;
  - **Mix 100%, Shift +200 Hz:** prążek 1000 Hz → **1200 Hz** (amp. 0,02656), pozostałość
    1000 Hz **−98,9 dB** wzgl. dry, lustro 800 Hz −70,4 dB wzgl. 1200 Hz, DC 1,0e-8;
  - **Mix 100%, Shift −200 Hz:** prążek 1000 Hz → **800 Hz** (amp. 0,02656), pozostałość
    1000 Hz **−108,3 dB** wzgl. dry, lustro 1200 Hz −70,5 dB wzgl. 800 Hz, DC 1,4e-7;
  - **Mix 50%, Shift +200 Hz:** obecne obie wstęgi (1000 Hz amp. 0,01331, 1200 Hz amp. 0,01328);
  - **Mix 0%, Shift +200 Hz:** widmo identyczne jak sucho, prążek 1200 Hz nieobecny;
  - **automatyzacja:** 5 cykli `Mix` 0↔100% i `Shift` 0→±500 Hz przez Live API; max |Δpróbki|
    0,02042 (sucho 0,02045), brak odstających skoków > 2,5× p99,9, peak 0,0958, DC 4,6e-6 —
    brak trzasków, clippingu i nieciągłości;
  - **latencja toru mokrego:** 0,406 ms (nachylenie fazy 250–2000 Hz względem dry w jednym
    nagraniu, `Shift` 0) — zgodna z modelem referencyjnym 0,406 ms w tym pasmie
    (0,341 ms @ 1 kHz); `Mix=0%` bez dodatkowego opóźnienia;
  - **CPU:** proces Live 24,6% jednego rdzenia podczas odtwarzania (4 s) vs 26,5% w spoczynku
    (2 s), 20 rdzeni logicznych — brak mierzalnego wzrostu.
  Szczegółowe wyniki: `analysis/fs_design.md`, sekcja 6.1.

### Lista kontrolna Live (v1.1)

1. [x] Wczytanie `ReMixturTrautonium.amxd` w Live 12 i 84 parametry (w tym 5 frequency shiftera).
2. [x] Presety 0–15 (menu 1–16) bez błędów; frequency shifter pozostaje w bieżącym stanie.
3. [x] Strona **Miks**: panel `Frequency shifter` mieści tytuł, podpisy i wartości przy 100%
   (125%: układ skalowany jednolicie, bez bezpośredniego zrzutu).
4. [x] Audio w Live: 1000 Hz + Shift +200 Hz → 1200 Hz (Mix 100%); Shift −200 Hz → 800 Hz;
   Mix 50% obie wstęgi; Mix 0% sucho; automatyzacja Shift/Mix bez trzasków; brak DC.
5. [x] Latencja toru mokrego w Live: 0,406 ms (250–2000 Hz); Mix 0% bez dodatkowej latencji.

## Znane ograniczenia v1.2 / co pozostało

- **Oscillator**: wdrożone Saw (domyślny, zgodny z v1.1) / Sine / Ramp / Triangle /
  Pulse, Pulse Width, Phase Mod (stosunek 0–8×) + PM Depth per kanał/aux, polyBLEP
  (Saw/Ramp/Pulse) i polyBLAMP (Triangle), slew przy zmianie przebiegu. Nadal brak: Sync,
  Freq Scale 1 V/kHz, Smooth Peaks/Gibbs, przebiegów White/Pink Noise i tabel lookup
  z oryginału; Phase Mod jest autorską interpretacją (własny akumulator modulatora
  o częstotliwości ratio × f, głębokość ±0,5 cyklu przy 100%), a nie kopią kerneli DLL.
  Anti-alias jest 1. rzędu (bez oversamplingu oscylatorów); przy wysokich f0 (5 kHz) alias
  Saw pozostaje na poziomie ok. −24 dB (o ~15 dB lepiej niż naive).
- **WaveShaper**: wdrożony po RJ_Swarf (5 instancji: 4 kanały + aux) jako krzywa
  odzyskana z VST znormalizowana do [−0,2…1,25] z Drive 0–100% (dom. 20%), saturacją
  analogową (Padé tanh) i DC blockerem 5 Hz. Krzywa jest odcinkowo liniowa (11 punktów),
  nie jest to kopia kernela VST ani wybór jednego z 5 banków krzywych presetowych; przy
  Drive 100% poziom szczytowy nie rośnie, ale barwa jest wyraźnie asymetryczna
  (H2 ≈ −9 dB dla sinusu).
- **Charakter analogowy**: dryf to 5 deterministycznych LFO (0,061–0,151 Hz, ±3,5 ct
  przy 100%), wspólnych dla obu głosów, bez losowego dryfu per głos; szum tła to biały
  LCG Park-Millera dodawany po frequency shifterze przed poziomem wyjściowym (nie jest
  filtrowany przez rezonatory ani bramkowany obwiednią, nie ma routingu „przez/poza
  filtry” jak w oryginale); saturacja analogowa jest nieparzysta i delikatna (Padé tanh).
- **SV Filter**: 2× SVF TPT/kanał na wspólnej szynie, 2× oversampling (halfband 17-tap),
  kalibrowane `Q(r) = 0,7071·2^(5,567r+0,577r⁶)`, miękki limiter stanów 4. rzędu,
  bezpieczny ogon samooscylacji (tylko przy `fr > ~9,67 V`; presety mają `fr ≤ 9,63 V`),
  wygładzanie 10 ms, tryby `HP→BP`/`LP` (4-pole)/`BR`/`Bypass` (`ft1..ft4`), DC blocker
  5 Hz na sumie głosów. Cutoff pozostał kalibrowanym 1 V/okt (`440·2^(cv−5)`), bez
  kopiowania tabeli 512 wpisów, tabeli limitu rezonansu i kerneli DLL wzorca; brak
  poszerzenia zakresu cutoffu i nadal brak pomiaru CPU/odsłuchu w Live po Etapie 2.
- **MPE per głos**: kanał 1 MIDI pozostaje kanałem master/legacy (bend/press/slide wspólne
  dla obu głosów); kanały 2–16 są per-nutowe (MPE). Nadal tylko 2 głosy; wszystkie parametry
  brzmieniowe (banki, filtry, oscylatory, FS) są wspólne dla obu głosów, a źródła S/R
  `Osmose Press`/`Slide` dotyczą aktywnej (ostatnio naciskanej) nuty.
- **Zegar ADSR**: tylko podziały `1/4`…`1/64` (1, 2, 4, 8, 16 pulsów na beat, puls 50%),
  zależne od transportu Live (`plugphasor~`; przy zatrzymanym transporcie działa jak
  `Wył.`). Bramkuje wyłącznie główny ADSR (gate nuty AND puls); drugi ADSR bramkowy,
  wibrato i `Gate/ADSR Mix` używają nadal gate nuty. Brak `Bar Start`, `Tempo Out`,
  `Transport Run` i dowolnego `Pulse Divide 64…1` z oryginalnego `CLOCK2` (odpowiednik
  `BPM Clock V2 → AND Gate → ADSR` zrealizowano w ograniczonym zakresie).
- **FS Mod**: zewnętrzna modulacja frequency shiftera (0…1000 Hz, 11 źródeł: wyłączony +
  Osmose Press/Slide, Mod Wheel, Breath, Foot pedal, Expression, CC16–CC19) dodaje się
  tylko do ścieżki Δf/`Shift` (obok `Shift`, `Fine` i LFO `Mod.`), globalnie — nie per
  głos, bez źródła Velocity, bez modulacji `Rate`/`Mix` ani cutoffów filtrów.
- **Frequency shifter SSB**: para all-pass 6+6 sekcji zamiast podwójnej heterodynacji z
  filtrem kwarcowym; dokładność fazy 90° i tłumienie wstęgi spełniają kryteria w
  30 Hz–16 kHz, a poniżej 30 Hz błąd rośnie. Opóźnienie grupowe rośnie na niskich
  częstotliwościach (Hilbert: ~8,5 ms przy 30 Hz, ~3,8 ms przy 80 Hz, ~0,34 ms przy 1 kHz).
  Wspierane sample rate: 44,1/48/88,2/96/192 kHz (dla innych wybierana najbliższa tabela).
  Poza wewnętrznym LFO i `FS Mod` (v1.2) brak innych źródeł modulacji.
  **Breaking change (v1.0 → v1.1):** parametry `psamt`, `psmix`, `psmod`, `pspm`, `psfreq`
  usunięte bez migracji na `fshift`/`ffine`/`fmix`/`fmod`/`frate`; stare sesje `.als`
  wymagają ponownego ustawienia efektu.
- **Nowe parametry a presety**: 16 presetów fabrycznych nie zawiera pól `wave*`, `pw*`,
  `pmd*`, `pm`, `wdrive`, `analog`, `noise`, `ft1..ft4`, `clkdiv`, `fsmod`, `fsmodsrc` —
  po wczytaniu presetu pozostają w bieżącym stanie. Presety 16–127 zignorowane; temperament,
  typy kontrolerów, frequency shifter, typ filtra, zegar ADSR i FS Mod nie są częścią
  danych presetowych. Pola starego pitch shiftera usunięto z presetów w v1.1.
- **MIDI learn / matryca kontrolerów** (`MIDI ControlMeister A/B`, wybór typu kontrolera):
  brak wewnętrznego learn — używaj Live MIDI Map; źródła S/R, Aftertouch/Modulacja i FS Mod
  są wybierane menu.
- **Aux Frequenz** detunuje tylko oscylator pomocniczy (w grafie wzorca VST suwak wpięty
  był w całą szynę pitch — świadoma różnica).
- **Kanał 1 – kwirk wzorca VST**: graf wtyczki ma P2 filtra #2564 podłączone do sieci
  Volume/Clipper; w device wszystkie kanały mają spójny rezonans (nie kopiuję błędu).
- **Postać czasów**: ADSR i wibrato używają skal procentowych→ms (jak w v1.0/v1.1),
  a nie dosłownych napięć 0…10 V z firmware wzorca VST; Portamento ma skalę 0…10 V → 0–2 s.
- **Screenshots** w `screenshots/` są z v1.1 (2026-12-29, Live 12.4.17, 100%) — 5 stron;
  brak zrzutów strony **Oscyl** (6. tab), panelu **Typ filtra**, `Zegar ADSR` i `FS Mod`;
  bezpośredni zrzut przy 125% nie był wykonywany. Układ v1.2 jest sprawdzony statycznie
  (walidacja geometrii), ale wymaga wizualnej weryfikacji w Live (szczególnie 6 tabów
  w 156 px i nowych paneli).
- **Wydajność**: zastąpienie `pow()`/`sqrt()` w torze per-próbka jest uzasadnione liczbą
  operacji i testami dokładności (błąd ≤ 0,0004 ct); sekcja SVF wykonuje ~2× więcej
  ewaluacji + FIR halfband. Brak pomiaru CPU w samym gen~ / Live po scaleniu (wymaga
  uruchomienia Live).
- **Diagramy** `docs/przeplyw_sygnalu.html` opisują v1.1 (nie były aktualizowane do v1.2).
- **Pogłos**: usunięty z urządzenia (decyzja); nie ma `UD-Reverb` ani Delay2 w torze pogłosu.

## Reverse engineering wzorca VST (etapy A/B)

Scalone kluczowe ustalenia z analizy wtyczki Neumixturtrautonium znajdują się w
[`docs/reverse_engineering_vst.md`](docs/reverse_engineering_vst.md). Pełne raporty i dane
źródłowe: `analysis/stageA_report.md`, `analysis/stageB_report.md`, `analysis/sem_findings.json`
oraz pliki `analysis/se1_*.json` / `analysis/se1_*.py`.

Najważniejsze ustalenia:

- **Graf SE1 (etap A):** 3779 uchwytów, 2605 gniazd, 751 linii (735 sygnałowych + 16 GUI),
  135 modułów `CUG`, 446 sieci, 0 nierozwiązanych referencji. Największe sieci: N0001 (115,
  szyna wysokości), N0002 (48, gate/obwiednia), N0003 (25, wspólne wejście 8 filtrów SV),
  N0004 (22, wybór banku). Wyjścia wielu modułów na jednej sieci sumują się.
- **Tor główny wzorca:** 4 kanały subharmoniczne + aux → `Oscillator → RJ_Swarf →
  Ctl_WaveShape → wspólna szyna N0003` → 2× SV Filter na kanał (filtr 1 Hi Pass → filtr 2
  Band Pass → `Pan`). Cutoff: `clamp(Pitch + Follow/Formant, 1…8,5) − 0,5 V`. Wysokość kanału:
  `Pitch_bus − log2(n) − 1 V` (przy 1 V/okt `f0/(2n)`), Nachbar 0…−240 ct per bank, Aux Mix
  0…8 V (domyślnie 7,26 V). `Aux Frequenz` 0…12 ct jest w oryginale wpięty w całą szynę pitch
  (w urządzeniu świadomie tylko w oscylator pomocniczy).
- **Głos i ekspresja:** `MidiToCV` (Bend Range 12, Mono Mode, Retrigger, Portamento, priorytet
  Off/Low/High/Last), ADSR #1251 + drugi ADSR bramkowy #1814 + X-Mix `GateOrADSRMix`
  −2…+5 V; Aftertouch i Modulacja dodają do Sustain; Velocity i Volume skalują Overall Level;
  wibrato 2…8 Hz z obwiednią ADSR; `Expression` i `Release Mod` mają w grafie martwe,
  niepodłączone wejścia. `BPM Clock V2` + `AND Gate` bramkują ADSR zegarem (w v1.2
  zrealizowano ograniczony odpowiednik: `Zegar ADSR` z Live — podziały 1/4…1/64).
- **RJ_Swarf (etap B):** dla Pitch > 0,6 V dwupunktowy averager
  `(in+prev)/2`; < 0,5 V przelot; 0,5–0,6 V crossfade; pin `Wake` nieużywany w DSP, brak resetu
  na bramce. Wdrożony w urządzeniu po każdym z 5 oscylatorów.
- **RJ_Temper (etap B):** kwantyzowany indeks z `frac(Input·10)·24 + 2·Root`, korekta
  `deg·0.08341667/1024` V (≈ 0,098 ct/jednostkę, maks. ≈ ±2 ct), błąd parzystości pól; sentinel
  −20 V. Nie portowany 1:1 — urządzenie ma autorski, ciągły temperament centowy.
- **CLOCK2 / MIDI learn (etap B):** `Synthedit BPM Clock V2` (`Pulse Out`, `Bar Start`,
  `Tempo Out`, `Transport Run`, `Pulse Divide` 64…1) → AND Gate → ADSR; `MIDI ControlMeister
  A/B` + `SE MIDI Automator` to learn CC z zapisem do `%s\%s\MIDIControllers.txt`. Zegar
  w wersji v1.2 to uproszczony odpowiednik (puls 50% z fazy beatu Live, podziały 1/4…1/64,
  tylko główny ADSR); MIDI learn nie jest wdrożony (Live MIDI Map i źródła S/R zastępują learn).
- **Moduły wbudowane DLL (etap B):** `Oscillator` — 10 pinów, 7 przebiegów + szumy, PW, Sync,
  Phase Mod/PM Depth, Freq Scale, Gibbs, Anti-Alias, ~16 kerneli; `SV Filter` — 8 pinów,
  4 wyjścia LP/HP/BP/BR, 2 integratory, tabela cutoffu 512 wpisów, tabela limitu rezonansu,
  4 kernele; `ADSR` — 7 pinów, 4 kernele, scheduler, bufor int16; `X-Mix` — 5 pinów, 3 prawa
  fade; `Delay2` — 6 pinów, opóźnienie do 10 s, użyty w pitch shifterze i torze po pogłosie.
  W v1.2 wdrożono: Saw/Sine/Ramp/Triangle/Pulse + PW + Phase Mod/PM Depth (bez Sync, Freq
  Scale, Gibbs, szumów i tabel lookup), SVF 2× OS z limiterem/trybami (bez tabel DLL),
  WaveShaper z odzyskanej krzywej (bez banków presetowych).
- **Pitch shifter i pogłos (etap A):** „Pitch Shifter” w VST to 4× `Delay2` + 2× `Ideal Ramp`
  + X-Mix (delayowy, nie frequency shifter Sali; w grafie widoczne podejrzane połączenia);
  w v1.1 zastąpiony frequency shifterem SSB. `UD-Reverb` (Size/Width/Damp/Reverb Mix) wraz
  z siecią Delay2/1-Pole-HP/X-Mix pominięty; pogłos usunięty z urządzenia.
- **Presety:** 128 nazw, 87 kontrolek (pierwsze 16 wpisów tablic zróżnicowane, dalsze bloki
  stałe), 5 banków WaveShapera (pierwsze 8 wpisów każdego z tą samą krzywą), `Patch Mem - List B`
  (pierwsze 16 niezerowe). Urządzenie używa presetów 0–15 (`factory_presets.json`).
