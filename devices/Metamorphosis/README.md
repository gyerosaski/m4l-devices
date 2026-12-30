# Metamorphosis — Max for Live device

> Folder device'a: `devices/Metamorphosis/`. Konwencje całego repo (nowe device'y, build/testy): [`../../README.md`](../../README.md).

**Metamorphosis** to arpeggiator MIDI (Max for Live MIDI Effect) inspirowany procesami addytywnymi i fazowymi Philipa Glassa. Z trzymanego akordu buduje drabinę wysokości, stopniowo dodaje lub odejmuje aktywne nuty i prowadzi dwa niezależne głosy A/B, z których głos B może dryfować fazowo względem A. Każdy głos ma 12 kształtów konturu (`Shape`): sześć klasycznych oraz sześć dodanych na podstawie analizy nagrań *Metamorphosis* — w tym wielodźwiękowy `Block`.

**Interaktywna dokumentacja:** [docs/index.html](docs/index.html) — offline strona z symulatorem (klawiatura akordu, wszystkie 22 parametry, drabina, piano roll, dziennik MIDI, opcjonalny dźwięk demo Web Audio), kalkulatorem kroku, podglądem procesu, konturów (12 kształtów), dryfu fazy, rytmu/Gate, scenariuszami i przeszukiwalną tabelą parametrów. Otwórz `docs/index.html` w przeglądarce — nie wymaga serwera ani sieci.

**Analiza źródeł kształtów:** [docs/analiza_midi_glass.md](docs/analiza_midi_glass.md) — metodyka, statystyki pięciu transkrypcji i mapowanie obserwacji na nowe opcje `Shape`.

**Panel Pattern (w samym urządzeniu):** lewy well ma dwie zakładki — `Ladder` (drabina i znaczniki ostatnio zagranych nut A/B) oraz `Pattern` (przebieg generowanych nut w czasie: historia + podgląd, pasmo procesu, dryf fazy, playhead). Szczegóły w sekcji „Panel Pattern”.

## Pliki

```
Metamorphosis.amxd        # device Max for Live (MIDI Effect, typ mmmm), produkt buildu
Metamorphosis.maxpat      # ten sam patcher do otwarcia w Max (debug), produkt buildu
build_device.py           # generator .amxd/.maxpat z kodu + walidacja patchera (Python 3)
metamorphosis.js          # silnik Max js (ES5): parser MIDI, scheduler, proces addytywny/fazowy, stepInfo, historia/podglad Pattern, stan UI
metamorphosis_ui.js       # panel jsui/mgraphics: powierzchnie #0f0f0f / #343434, drabina Ladder, panel Pattern, znaczniki A/B, etykiety i wartosci
test_metamorphosis.js     # testy headless silnika (Node, bez zaleznosci): logika + scheduler + panic + stepInfo/trace/preview
test_metamorphosis_docs.js # test zgodnosci modelu dokumentacji z prawdziwym silnikiem (w tym state Pattern)
docs/
  index.html              # interaktywna dokumentacja (offline, bez zależności)
  styles.css              # wygląd strony w palecie urządzenia
  model.js                # czysty model: reguły + deterministyczny symulator (UMD)
  app.js                  # UI symulatora, wizualizacje, dźwięk demo Web Audio
  analiza_midi_glass.md   # analiza MIDI będąca podstawą nowych kształtów Shape
README.md                 # ten plik
```

`Metamorphosis.amxd`, `metamorphosis.js` i `metamorphosis_ui.js` **muszą leżeć w tym samym folderze** — Live ładuje pliki JS obok urządzenia.

Wymagania: Ableton Live 12 Suite (Max for Live). Do builda: Python 3; do testów: Node.js.

## Instalacja i użycie

1. W Live: **Places → Add Folder** i wskaż folder `D:\repozytoria\m4l-devices\devices\Metamorphosis` (albo skopiuj `.amxd` + oba pliki `.js` do własnego folderu w `User Library`).
2. Przeciągnij **`Metamorphosis.amxd`** na ścieżkę **MIDI** (to MIDI Effect — musi stać **przed** instrumentem, np. Drift).
3. Wgraj akord lub pad MIDI do slotu i odpal klip. Trzymany akord uruchamia proces; zmiana akordu nie resetuje fazy ani licznika taktów.
4. Ustaw parametry w urządzeniu (albo automatyzuj je w Live). Wartości zapisują się w Secie i presetach.

### Szybki start

- **Additive + phase:** `Octaves 2`, `Start 2 → Target 6`, `Evolve 2`, `Drift Bars 2`, `Drift Steps 1`; głos A `1/8 Up`, głos B `1/8 UpDown` — drabina rośnie 2→6 co 2 takty, a B przesuwa się co 2 takty.
- **Kanon fazowy:** `Octaves 1`, `Start 4 = Target 4`, `Evolve 1`, `Drift Bars 1`, `Drift Steps 1`; A i B `1/16 Up` — co takt B przesuwa się o 1 krok (cykl 4 taktów).
- **Subtrakcja:** `Start 6 → Target 2`, `Evolve 1`; A `1/8 Down`, B `1/16 OutIn` — 6→5→4→3→2 nut co takt.
- **Puls Glassa (One/Five):** `Octaves 1`, `Start 4 = Target 4`, `Drift Bars 0`; A `1/8 Straight Trill`, `Gate 70%`; B `1/2 Straight Pedal`, `Gate 200%`, `Octave −1` — górny trill i trzymany bas. Dla akordu Em `[52,55,59,64,…]` para środkowa to G–B, a B gra E oktawę niżej.
- **Fala (Two):** `Octaves 1`, `Start 5 = Target 5`, `Drift Bars 0`; A `1/8 Straight Wave`, `Gate 70%`; B `1/2 Straight Pedal`, `Gate 200%`, `Octave −1` — trójstopniowa fala sąsiedztwa nad pedałem.
- **Blok (Three/Four):** `Octaves 1`, `Start 3 = Target 3`, `Drift Bars 0`; A `1/8 Straight Block`, `Gate 55%`; B wyłączony lub `1/2 Straight Pedal`, `Gate 200%`, `Octave −1` — dla trójdźwięku Dm–F–A (lub C–E♭–G) A gra naprzemiennie `[D+F]` i `A` (`[0+1]` i `[2]`), dokładnie jak w otwarciach Three/Four.

## Jak działa urządzenie

### Wejście i wyjście MIDI
- `midiin → js metamorphosis.js → midiout`.
- Obsługiwane: Note On/Off (z running status), CC 120 (All Sound Off) i CC 123 (All Notes Off) = natychmiastowy reset/panic.
- Pierwszy Note On startuje proces po **25 ms** — tyle czasu jest na zebranie wszystkich nut akordu z tego samego ticku.
- Zmiana akordu (note-off + nowe note-on): proces **nie resetuje się**, nowy akord działa od następnego kroku. Po **220 ms** bez trzymanych nut wszystkie aktywne nuty są zwalniane, a stan czyszczony.
- Kanał wyjściowy = kanał pierwszego Note On, który uruchomił proces (kolejne nuty i późniejsze zmiany akordu go nie zmieniają). Nuty wejściowe są konsumowane (urządzenie generuje własne).

### Drabina akordu
Z trzymanych nut budowana jest posortowana, unikalna drabina: dźwięki akordu × `Octaves` (1–3). Przykład: akord `[53, 57, 60, 65, 69, 72]` z `Octaves 2` daje 9 stopni `[53, 57, 60, 65, 69, 72, 77, 81, 84]`. Aktywna część drabiny to zawsze **pierwsze A stopni**.

### Proces addytywny / subtrakcyjny
`A(bar)` zależy tylko od numeru taktu (liczonego od startu procesu; `beatsPerBar` z metrum Live, dla 4/4 = 4 beaty):

- `Start < Target`: `A = min(Target, Start + floor(bar / Evolve Bars))` → dodawanie po 1 nucie,
- `Start > Target`: `A = max(Target, Start - floor(bar / Evolve Bars))` → odejmowanie po 1 nucie,
- `Start = Target`: brak procesu addytywnego (czysty arpeggiator / kanon).

Przykład (`Start 2 → Target 6`, `Evolve 2`): takty 0–1: 2 nuty, 2–3: 3, 4–5: 4, 6–7: 5, 8+: 6. `Accent` trafia w krok, gdy wybrany indeks drabiny = 0 (najniższy aktywny dźwięk).

### Rate i tryb rytmiczny (`Rate` + `Mode`)

Każdy głos ma niezależny dropdown `Rate` z pięcioma wartościami bazowymi (`1/32`, `1/16`, `1/8`, `1/4`, `1/2`) oraz 3-stanowy przełącznik `Mode` obok niego:

| Tryb (`Mode`) | Mnożnik | Przyrostek etykiety | Przykład dla bazy `1/8` | Długość w beatach |
|---|---:|---|---|---:|
| `Straight` | 1 | — | `1/8` | 0,5 |
| `Triplet` | 2/3 | `T` | `1/8T` | 1/3 |
| `Dotted` | 3/2 | `.` | `1/8.` | 3/4 |

Efektywna długość kroku: `stepBeats = wartość bazowa × mnożnik`. Wszystkie 15 kombinacji: `1/32`, `1/32T`, `1/32.`, `1/16`, `1/16T`, `1/16.`, `1/8`, `1/8T`, `1/8.`, `1/4`, `1/4T`, `1/4.`, `1/2`, `1/2T`, `1/2.`. Przy 120 BPM `1/8` trwa 250 ms, `1/8T` — 166,67 ms, a `1/8.` — 375 ms. `Gate` liczy się jako procent efektywnego kroku, więc dotyczy również triol i wartości z kropką; ta sama długość kroku wyznacza numer taktu i dryf fazy.

### Dryf fazy
Dla głosu B: `faza(B) = B Phase + floor(bar / Drift Bars) * Drift Steps` (dla `Drift Bars = 0` dryf wyłączony). Głos B używa tej samej drabiny co A, ale może mieć własny kontur, `Rate`, `Mode`, `Gate` i transpozycję oktawową.

Przykład (4 aktywne nuty, A i B: `1/8 Up`, `Drift Bars 1`, `Drift Steps 1`): bar 0 unison, bar 1 B przesunięte o 1 (`57,60,65,53`), bar 2 o 2, bar 3 o 3, bar 4 znów unison (cykl 4 taktów).

### Kontury (`Shape`)
Dla `A` aktywnych stopni i kroku `k` (0-based, plus faza):

| Shape | Kolejność indeksów | A=4 | A=5 |
|---|---|---|---|
| `Up` | `0,1,…,A-1` | 0,1,2,3 | 0,1,2,3,4 |
| `Down` | `A-1,…,0` | 3,2,1,0 | 4,3,2,1,0 |
| `UpDown` | 0→A-1→1 (okres 2A-2) | 0,1,2,3,2,1 | 0,1,2,3,4,3,2,1 |
| `DownUp` | A-1→0→A-2 | 3,2,1,0,1,2 | 4,3,2,1,0,1,2,3 |
| `OutIn` | niski, wysoki, niski+1, wysoki−1… | 0,3,1,2 | 0,4,1,3,2 |
| `InOut` | od środka w górę/dół | 1,2,0,3 | 2,3,1,4,0 |

Indeks konturu liczy się od globalnego kroku `k`, więc po zmianie liczby aktywnych nut kontur płynnie wpada w nowy cykl (nie resetuje się).

### Nowe kształty z analizy nagrań (7–12)

Analiza pięciu transkrypcji `Metamorphosis` (szczegóły i tabela statystyk: [docs/analiza_midi_glass.md](docs/analiza_midi_glass.md)) pokazała dwie dominujące cechy: pulsowanie na sąsiednich stopniach (44–76% ataków w czystych trillach; 48–82% zmian górnej linii o ±3/4/5 półtonu) oraz w Three/Four naprzemienność pary basowej i górnego pojedynczego dźwięku lub akordu (57–65% ataków wielonutowych). Stąd sześć nowych kształtów dostępnych dla obu głosów A i B:

| ID | Shape | Reguła dla `A` aktywnych stopni | `A=4` | `A=6` | Okres |
|---:|---|---|---|---|---:|
| 6 | `Trill` | `c = floor((A−1)/2)`; naprzemiennie `c, c+1` | 1,2,1,2 | 2,3,2,3 | 2 |
| 7 | `Wave` | `c = clamp(floor(A/2), 1, A−2)`; `c−1, c, c+1, c` | 1,2,3,2 | 2,3,4,3 | 4 |
| 8 | `Rock` | `c = floor((A−1)/2)`; kotwica `0` + trill: `0, c, c+1, c` | 0,1,2,1 | 0,2,3,2 | 4 |
| 9 | `Pedal` | zawsze najniższy aktywny stopień `0` | 0,0,0,0 | 0,0,0,0 | 1 |
| 10 | `Fifth` | naprzemiennie `0, min(2, A−1)` (root ↔ kwinta w układzie trójdźwięku) | 0,2,0,2 | 0,2,0,2 | 2 |
| 11 | `Block` | wielodźwięki: parzyste kroki `[0,1]`, nieparzyste górny blok `[u…A−1]`, `u = max(2, A−3)` | `[0+1]`, `[2+3]` | `[0+1]`, `[3+4+5]` | 2 |

Przypadki brzegowe i zasady:

- `A=1`: każdy kształt zwraca `[0]`.
- `A=2`: `Trill`, `Wave`, `Rock` i `Fifth` redukują się do naprzemiennego `0, 1`; `Block` emituje pojedynczo `[0]`, `[1]`.
- `Block` dla `A=3` daje `[0+1] ↔ [2]` — dosłownie `[D+F] ↔ A` w Three i `[C+E♭] ↔ G` w Four. Dla `A=4` to `[0+1] ↔ [2+3]`, dla `A=5` `[0+1] ↔ [2+3+4]`, dla `A=6` `[0+1] ↔ [3+4+5]`, a dla `A=12` `[0+1] ↔ [9+10+11]` (górny blok ma zawsze od 1 do 3 nut).
- Nowe kształty 7–12 dopisane są na końcu menu, więc indeksy `0–5` i zapisane Sety są w pełni zgodne wstecznie. `A Shape` i `B Shape` mają tę samą listę 12 opcji i niezależne ustawienia.
- `Trill`, `Wave`, `Rock`, `Pedal` i `Fifth` celowo koncentrują się na wybranych stopniach drabiny (np. `Trill` używa tylko pary środkowej, `Pedal` tylko stopnia 0); pozostałe aktywne stopnie pozostają widoczne w drabinie, ale nie są wtedy grane. `Block` przy `A>5` celowo przeskakuje ze stopni `0,1` do górnego bloku (pomija stopnie pośrednie).
- **Wielodźwięki `Block`:** wszystkie nuty kroku dostają Note On w tym samym ticku i mają tę samą długość z `Gate`; każda nuta dostaje własny Note Off. Akcent (`Velocity + Accent`) trafia tylko do nut o indeksie `0` — w dolnym bloku akcentowany jest stopień 0, a stopień 1 i cały górny blok grają z bazowym `Velocity`. Nuta po transpozycji `Octave` poza MIDI 0–127 jest pomijana pojedynczo; jeśli żadna nuta kroku nie mieści się w zakresie, krok nie wysyła nic.
- `contourIndices(shape, k, A)` zwraca pełną listę indeksów kroku (dla kształtów 0–10 zawsze jednoelementową); `contourIndex(...)` pozostaje zgodnym wrapperem zwracającym pierwszy indeks.

### Panel Pattern (przebieg w czasie, wewnątrz urządzenia)
Lewy well (258×146) ma dwie zakładki: `Ladder` (domyślny, drabina i znaczniki A/B) oraz `Pattern` (przebieg generowanych nut). Zakładki to nieparametryczne przyciski `live.text` w nagłówku wella (56×18 i 60×18, polskie Info View); wysyłają `viewladder` / `viewpattern` prosto do jsui — nie dotykają MIDI, fazy ani 22 parametrów. Aktywne podkreślenie (2 px `#d8d8d8`) rysuje jsui.

`Pattern` pokazuje okno **2 taktów** wg `beatsPerBar` z Live:
- **idle:** deterministyczny podgląd od taktu 0 z bieżących parametrów i trzymanego akordu (bez akordu — `Hold a chord`, oba głosy wyłączone — `Voices off`);
- **running:** okno `[beat − beatsPerBar, beat + beatsPerBar]` — lewa połowa to historia faktycznie wysłanych nut, prawa to reszta bieżącego taktu i następny takt jako półprzezroczysty ghost; playhead w środku.

Warstwy: bloki nut na osi MIDI pitch (auto-zakres z minimum 12 półtonów jak w docs), szerokość = Gate (`durationBeats`, min. 2 px), pomarańcz A / cyjan B, alpha od velocity, akcent (`idx = 0`) jako jaśniejszy początek; kolejność nut (kontur) wynika z położenia bloków (bez łączenia ich liniami); pasmo efektywnie aktywnych stopni per takt (`effA/K`); dryf B widoczny na wspólnej osi; legenda `A ● B ● drift +n / bars` i `active effA/K`. W `Block` wszystkie nuty kroku (dolna para lub górny blok) są osobnymi zdarzeniami o tym samym `k` i `beat`, więc panel rysuje je jako stos bloków w tej samej kolumnie; znacznik Ladder podąża za pierwszą grywalną nutą kroku.

Dane w `state <json>` (dotychczasowe pola bez zmian):
- `lad` — aktualne wysokości drabiny (do pasma aktywnych stopni),
- `cyc` — `{ pre, len }`: liczba taktów dojścia do `Target` i długość cyklu w taktach (`null` gdy brak akordu lub oba głosy wyłączone); liczone wzorem O(1), bez symulowania taktów,
- `tr` — historia `{a, b}`: tylko faktycznie wysłane nuty z okna ~2 taktów, przycinana w `sendDisplay`, czyszczona przy starcie/stopie/panic,
- `pv` — podgląd `{a, b}`: w running od `nextA/nextB` do końca taktu po bieżącym, w idle od `k = 0` na 2 takty; przeliczany tylko po zmianie parametrów/akordu/taktu/`fireStep`.

Format zdarzenia: `[k, beat, pitch, durBeats, velocity, accentFlag, effA, ladderLen]` — po jednym zdarzeniu na każdą faktycznie wyemitowaną nutę (`Block` daje kilka zdarzeń z tym samym `k`/`beat`). Ewaluacja pojedynczego kroku siedzi w czystej funkcji `stepInfo(voice, k)` (te same pola co `docs/model.js: evaluateStep`): `notes` zawiera listę nut kroku (`idx`, `pitch`, `playable`, `velocity`, `accentApplied`), a pola `idx`, `pitch`, `velocity`, `accentApplied` na najwyższym poziomie opisują pierwszą nutę (dla zgodności); `playable` kroku jest prawdziwe, gdy grywalna jest choć jedna nuta. Z `stepInfo` korzysta zarówno `fireStep`, jak i podgląd. W running `state` jest wysyłany co ~40 ms (płynniejszy playhead), poza grą co 120 ms.

### Cykl sekwencji (okres powtarzania)

W widoku `Pattern` licznik taktów nie rośnie w nieskończoność: w fazie dojścia pokazuje `intro k/pre`, a od taktu `pre` pozycję w cyklu `bar c/L` (reset co `L` taktów). Wartości `pre` i `L` wyznacza `sequenceCycle()` w silniku (i `docs/model.js: sequenceCycle`):

- `K` — długość drabiny, `A* = min(K, Target)` — docelowa efektywna liczba aktywnych stopni;
- `pre` — pierwszy takt, w którym `min(K, activeCountAtBar(bar)) = A*` (0, gdy już na starcie);
- `pA`, `pB` — okresy konturów: `p = A*` dla Up/Down/OutIn/InOut, `p = 2·A* − 2` dla UpDown/DownUp, `p = 2` dla Trill/Fifth/Block, `p = 4` dla Wave/Rock przy `A* > 2` (`p = 2` dla `A* = 2`), `p = 1` dla Pedal (`p = 1` dla `A* = 1`, a okresy wielodźwiękowego Block liczone są po liście indeksów);
- `D = bpb`, `rA`, `rB` — efektywne długości kroków w beatach (baza × mnożnik trybu; w obliczeniach całkowitych: `× 48 · 1024 = 49152`, dzięki czemu także triole `2/3` i wartości z kropką `3/2` są dokładne):
  - głos A: `LA = (rA·pA) / gcd(rA·pA, D)`,
  - głos B bez efektywnego dryfu (`Drift Bars = 0` lub `Drift Steps % pB = 0`): `LB = (rB·pB) / gcd(rB·pB, D)`,
  - głos B z dryfem: `LB = DriftBars · lcm(rB / gcd(rB, DriftBars·D), pB·rB / gcd(pB·rB, DriftBars·D + DriftSteps·rB))` — dryf kompensuje przesunięcie kroku (`nB + Δ ≡ 0 mod pB`);
  - `L = lcm(LA, LB)` dla włączonych głosów.

| Konfiguracja (4/4) | `pre` | `L` |
|---|---:|---:|
| Start 2→6, Evolve 2, Drift Bars 2 / Steps 1, A 1/8 Up, B 1/8 UpDown, K = 9 | 8 | 60 |
| Start 4 = Target 4, Drift Bars 1 / Steps 1, 1/16 Up, K = 4 | 0 | 4 |
| Start 6→2, Evolve 1, Drift Bars 4 / Steps 1, K = 9 | 4 | 8 |
| Start 5 = Target 5, A `1/8T` Up, K = 5 | 0 | 5 |
| Start 5 = Target 5, A `1/8.` Up, K = 5 | 0 | 15 |

Pierwsze `pre` taktów to dojście Start→Target (nie należy do cyklu); od taktu `pre` pełny strumień A/B (wysokości, akcenty, gate'y, dryf) powtarza się co `L` taktów. Gdy efektywne `A*` jest ograniczone długością drabiny (`K < Target`), `pre` liczy się do momentu osiągnięcia `A*`, nie nominalnego `Target`. Etykiety są kompaktowane dla dużych wartości (`12.3k`, `1.2M`).

### Czas
- Scheduler to `Task` w Max js tykający co **4 ms**; tempo i metrum czytane przez `LiveAPI("live_set")`.
- Jitter Note On w teście 1/16: około **±6 ms** (prototyp, nie sample-accurate).
- Zmiana parametrów w trakcie gry działa od następnego kroku; zmiana `Rate` lub `Mode` w trakcie może przeskoczyć fazę (siatka liczona od startu procesu).

## Parametry (22 + Device On)

| Grupa | Parametr Live (`parameter_shortname`) | `parameter_longname` (automatyzacja) | Zakres | Domyślnie |
|---|---|---|---|---:|
| Process | `Octaves` | `Octaves` | 1–3 | 2 |
| | `Start` | `Start Notes` | 1–12 | 2 |
| | `Target` | `Target Notes` | 1–12 | 6 |
| | `Evolve` | `Evolve Bars` | 1–16 | 2 |
| | `Drift Bars` | `Drift Bars` | 0–16 | 4 |
| | `Drift Steps` | `Drift Steps` | 1–8 | 1 |
| Voice A | `A On` | `A On` | Off/On | On |
| | `A Rate` | `A Rate` | 1/32, 1/16, 1/8, 1/4, 1/2 | 1/8 |
| | `A Rate Mode` | `A Rate Mode` | Straight, Triplet, Dotted | Straight |
| | `A Shape` | `A Shape` | Up, Down, UpDown, DownUp, OutIn, InOut, Trill, Wave, Rock, Pedal, Fifth, Block | Up |
| | `A Phase` | `A Phase` | 0–15 | 0 |
| | `A Gate` | `A Gate` | 5–200% | 70 |
| | `A Octave` | `A Octave` | −2…+2 | 0 |
| Voice B | `B On` | `B On` | Off/On | On |
| | `B Rate` | `B Rate` | 1/32, 1/16, 1/8, 1/4, 1/2 | 1/16 |
| | `B Rate Mode` | `B Rate Mode` | Straight, Triplet, Dotted | Straight |
| | `B Shape` | `B Shape` | jak A | UpDown |
| | `B Phase` | `B Phase` | 0–15 | 0 |
| | `B Gate` | `B Gate` | 5–200% | 55 |
| | `B Octave` | `B Octave` | −2…+2 | 0 |
| Output | `Velocity` | `Velocity` | 1–127 | 96 |
| | `Accent` | `Accent` | 0–40 | 12 |

`parameter_longname` to krótka, unikalna nazwa automatyzacji (maks. 12 znaków), a nie opis. `parameter_shortname` pozostaje stabilny dla LOM/API.

### Info View po polsku (`annotation_name` + `annotation`)

Każda kontrolka ma polski tytuł (`annotation_name`, pogrubiona pierwsza linia) i polski opis (`annotation`, 1–3 zdania, maks. 300 znaków), ustawione jako atrybuty najwyższego poziomu boxa. Live 12 pokazuje je w lewym dolnym panelu **Info View** po najechaniu — bez popupów Maxa (`hint` nie jest używany).

| Kontrolka | `annotation_name` | `annotation` |
|---|---|---|
| `Octaves` | Liczba oktaw drabiny | Ustawia liczbę oktaw akordu wchodzących do drabiny: od 1 do 3. Większa wartość rozszerza zakres dostępnych nut i pozwala uzyskać szersze arpeggio. |
| `Start` | Początkowa liczba nut | Ustawia liczbę aktywnych stopni drabiny na początku procesu: od 1 do 12. Jeśli wartość jest mniejsza od Target, nuty są stopniowo dodawane, a jeśli większa — odejmowane. |
| `Target` | Docelowa liczba nut | Ustawia końcową liczbę aktywnych stopni drabiny: od 1 do 12. Proces zmierza do niej o jeden stopień co Evolve Bars taktów; wartość mniejsza od Start oznacza odejmowanie nut. |
| `Evolve` | Tempo zmian drabiny | Określa, co ile taktów zmienia się liczba aktywnych nut: od 1 do 16. Wartość 1 oznacza zmianę co takt, a 2 — co dwa takty. |
| `Drift Bars` | Interwał dryfu fazy | Ustawia, co ile taktów głos B przesuwa fazę o wartość Drift Steps: od 0 do 16. Wartość 0 wyłącza dryf fazy, a 1 przesuwa głos B co takt. |
| `Drift Steps` | Krok dryfu fazy | Określa, o ile kroków wzorca głos B przesuwa się przy każdym dryfie: od 1 do 8. Większa wartość mocniej rozsuwa głosy A i B. |
| `A On` | Głos A | Włącza lub wyłącza głos A. Wyłączenie natychmiast zwalnia jego brzmiące nuty, a ustawienia głosu pozostają zapamiętane. |
| `A Rate` | Długość kroku głosu A | Wybiera podstawową długość kroku głosu A: 1/32, 1/16, 1/8, 1/4 lub 1/2. Wariant rytmiczny — prosty, triolowy lub z kropką — ustawia sąsiedni przełącznik A Rate Mode. |
| `A Rate Mode` | Tryb długości kroku głosu A | Wybiera wariant rytmiczny podstawowej długości kroku głosu A: Straight (prosty), Triplet (triola, 2/3 wartości) lub Dotted (z kropką, 1,5× wartości). Na przykład 1/8 z trybem Triplet daje 1/8T. |
| `A Shape` | Kształt konturu głosu A | Wybiera kształt konturu głosu A: Up, Down, UpDown, DownUp, OutIn, InOut, Trill, Wave, Rock, Pedal, Fifth lub Block. Trill, Wave, Rock, Pedal i Fifth skupiają się na wybranych stopniach, a Block gra naprzemiennie dolną parę i górny blok (do 3 nut). |
| `A Phase` | Przesunięcie fazy głosu A | Ustawia stałe przesunięcie głosu A w krokach wzorca: od 0 do 15. Wartość 0 zaczyna kontur od pierwszego kroku, a większe wartości przesuwają go w przód. |
| `A Gate` | Długość nut głosu A | Ustawia długość nut głosu A jako procent kroku: od 5 do 200%. Wartości powyżej 100% powodują nakładanie się kolejnych nut (legato). |
| `A Octave` | Transpozycja oktawowa głosu A | Przesuwa głos A w górę lub w dół o wybraną liczbę oktaw: od -2 do +2. Wartość 0 pozostawia nuty na pierwotnej wysokości. |
| `B On` | Głos B | Włącza lub wyłącza głos B, czyli głos fazowy. Wyłączenie natychmiast zwalnia jego nuty, a ustawienia głosu pozostają zapamiętane. |
| `B Rate` | Długość kroku głosu B | Wybiera podstawową długość kroku głosu B: 1/32, 1/16, 1/8, 1/4 lub 1/2. Wariant rytmiczny ustawia sąsiedni przełącznik B Rate Mode, niezależnie od głosu A. |
| `B Rate Mode` | Tryb długości kroku głosu B | Wybiera wariant rytmiczny podstawowej długości kroku głosu B: Straight (prosty), Triplet (triola, 2/3 wartości) lub Dotted (z kropką, 1,5× wartości). Różne tryby głosów A i B tworzą polirytmię. |
| `B Shape` | Kształt konturu głosu B | Wybiera kształt konturu głosu B: Up, Down, UpDown, DownUp, OutIn, InOut, Trill, Wave, Rock, Pedal, Fifth lub Block. Kształt działa na tej samej drabinie co głos A, ale z własną fazą; Block może grać kilka nut w jednym kroku. |
| `B Phase` | Początkowa faza głosu B | Ustawia początkową fazę głosu B w krokach wzorca: od 0 do 15. Do tej wartości co Drift Bars taktów dodawany jest dryf fazy. |
| `B Gate` | Długość nut głosu B | Ustawia długość nut głosu B jako procent kroku: od 5 do 200%. Wartości powyżej 100% powodują nakładanie się kolejnych nut (legato). |
| `B Octave` | Transpozycja oktawowa głosu B | Przesuwa głos B w górę lub w dół o wybraną liczbę oktaw: od -2 do +2. Wartość 0 pozostawia nuty na pierwotnej wysokości. |
| `Velocity` | Bazowe velocity nut | Ustawia podstawowe velocity generowanych nut: od 1 do 127. Do tej wartości dodawany jest Accent, gdy nuta wypada na pierwszym stopniu drabiny. |
| `Accent` | Akcent pierwszego stopnia | Ustawia wartość dodawaną do velocity, gdy grany jest pierwszy stopień drabiny: od 0 do 40. Wartość 0 wyłącza akcentowanie. |

## Wygląd i routing (Live 12)

- **Powierzchnie:** baza `#0f0f0f`, pięć modułów charcoal `#343434` (`Process`, `Voice A`, `Voice B`, `Output`, `Flow`) z ramką `#404040`; panel `Ladder` to well `#0f0f0f` z ramką `#242424`. Akcenty: `#ffad56` (Process, Voice A), `#03c3d5` (Voice B), `#d8d8d8` (Output, aktywne stopnie, igła diala), etykiety `#aaaaaa`.
- **Typografia:** `Ableton Sans Small` (etykiety 9,6 px, menu 10 px) i `Ableton Sans Small Bold` (nagłówki 10,8 px, wartości 10,2 px).
- **Kontrolki:** 14 `live.dial` w trybie Free (`appearance 0`, `showname 0`, `shownumber 0`, własne kolory łuku/igły), 4 ciemne `live.menu` `#262626` z akcentową strzałką (w tym oba menu `Shape` z 12 opcjami; najdłuższe etykiety mają 6 znaków, więc mieszczą się w dotychczasowych 68 px), 2 `live.toggle` 22×22 (A pomarańczowy, B cyjanowy) oraz 2 poziome `live.tab` 108×20 (`A Rate Mode`, `B Rate Mode`) z trzema segmentami `Straight | Triplet | Dotted` (aktywny segment w kolorze głosu, ciemny tekst). Etykiety i wartości (`Gate` w `%`, `Octave` w `st`, `Mode` nad przełącznikiem) rysuje `metamorphosis_ui.js`; panel Ladder/Pattern pokazuje złożoną etykietę, np. `1/8T`.
- **Gęstość 1054×176:** moduły górnego rzędu `y=6..90`, dolnego `y=95..170`, odstęp między rzędami 5 px i marginesy zewnętrzne po 6 px; lewy well `y=8..170` jest wyrównany do dołu modułów. Środki diali `cy=53` i `cy=140` (pitch 87 px), wartości na baseline 81/165. Przełączniki trybu leżą bezpośrednio na prawo od dropdownów `Rate`: Voice A `[702, 43, 108, 20]`, Voice B `[366, 130, 108, 20]`; `Shape`, diale głosu, `Output` i `Flow` są przesunięte o 110 px względem układu 944 px. Wysokość 176 px wypełnia dolny pas lanego urządzeń Live bez pustego marginesu pod panelem.
- **Drabina:** jasne bloki = aktywne stopnie, ciemne = nieaktywne; pomarańczowy pasek **pod** blokiem = ostatnio zagrany indeks A, cyjanowy **nad** blokiem = ostatnio zagrany indeks B.
- **Zakładki `Ladder` / `Pattern`:** dwa nieparametryczne `live.text` (`parameter_enable: 0`) w nagłówku wella — `[18, 10, 56, 18]` i `[78, 10, 60, 18]`; styl neutralny `#1d1d1d` / ramka `#3f3f3f` / tekst `#d8d8d8`, wciśnięcie `#d8d8d8` z ciemnym tekstem; polskie `annotation_name` + `annotation` w Info View. Routing: przycisk → `prepend viewladder` / `prepend viewpattern` → jsui.
- **Routing zdarzeń:** panel jsui jest **pierwszym boxem** patchera z `background: 1` i `ignoreclick: 1`, więc leży pod kontrolkami; kontrolki nad nim odbierają kliknięcia i pokazują Info View. Jeśli jsui trafi na koniec listy boxów bez `background 1`, kontrolki przestają reagować na mysz mimo poprawnego rysowania.

## Build, testy i audyt

```powershell
# z katalogu repo m4l-devices
python tools/build_all.py Metamorphosis    # przebudowuje Metamorphosis.amxd/.maxpat + walidacja
python tools/test_all.py Metamorphosis     # testy headless (node test_metamorphosis.js)
# bezpośrednio w folderze device'a:
python build_device.py
node test_metamorphosis.js
```

`build_device.py` działa z dowolnego katalogu, pisze wyłącznie obok siebie (`Path(__file__).resolve().parent`) i przed zapisem waliduje: unikalne id, poprawność patchline'ów (istnienie boxów i indeksów inlet/outlet), jsui jako pierwszy box z `background 1`/`ignoreclick 1`, 22 parametry w stałej kolejności, 2 nieparametryczne zakładki widoku z polskim Info View i routingiem do jsui, polskie `annotation_name` + `annotation` na każdej kontrolce, brak `hint`, styl diali/menu/toggle/tab, zgodność obu `Rate` (5 wartości bazowych) i `Rate Mode` (3 stany, domyślnie Straight, aktywny kolor akcentu głosu, przełącznik 4 px na prawo od dropdownu) oraz oba menu `Shape` (12 opcji `SHAPE_OPTIONS`, domyślnie A=Up, B=UpDown, etykiety ≤ 6 znaków). Chunk `.amxd` to `mmmm` (MIDI Effect); `aaaa` spowodowałoby załadowanie jako Audio Effect za instrumentem.

Testy `test_metamorphosis.js` uruchamiają prawdziwy `metamorphosis.js` w `vm` Node z podstawionymi `Task`/`LiveAPI`/`outlet`: sprawdzają `activeCountAtBar` (2→6, 6→2, static), `driftAtBar`, wszystkie 12 konturów (sekwencje, przypadki brzegowe `A=1,2`, listy `contourIndices`, minimalne okresy), `buildLadder`, pełną tabelę 15 kombinacji `Rate` × `Mode` (etykiety, długości, clamping), scheduler 6 taktów głosu A (48 nut, 2→3→4 nuty, akcent), niezależny scheduler `1/16T` + `1/8.` z Gate, `panic()`, a także `stepInfo` z listą `notes`, `Block` (dyady/górne tria, akcent tylko na indeksie 0, równoczesne Note On/Off, pomijanie nut spoza zakresu), historię `tr`, podgląd `pv` (running/idle, triplet/dotted, voice off, zmiana parametrów, panic, wielonutowe zdarzenia), `sequenceCycle` z dokładnymi triolami/kropkami i kształtami do `Block` włącznie.

`test_metamorphosis_docs.js` (uruchamiany również przez `python tools/test_all.py Metamorphosis`) ładuje `docs/model.js` i porównuje go z prawdziwym silnikiem: wszystkie kombinacje Start/Target/Evolve, Drift Bars/Steps, 12 konturów (w tym listy `contourIndices` i okresy), drabinę, tabelę etykiet i `stepMs` dla 15 kombinacji `Rate` × `Mode`, strumienie zdarzeń MIDI symulatora (zmiany akordu, 220 ms tolerancji, wyłączanie głosów, zmiana `Rate` i `Rate Mode`, panic, różne tempa i metrum), `stepInfo` z `evaluateStep` (również lista `notes`), stan Pattern (`lad`, `tr`, `pv`), `cyc` i `sequenceCycle` (w tym dokładny okres dla triol i wartości z kropką) oraz zgodność modelu i silnika dla wielodźwiękowego `Block` (strumień Note On, historia i podgląd). Model dokumentacji nie zależy od DOM, więc działa też w Node. Strona w `docs/` nie zmienia urządzenia — jej dźwięk jest wyłącznie ilustracją Web Audio (domyślnie wyłączony); sekcja konturów pokazuje wszystkie 12 kształtów, komórki `0+1` dla `Block` i wielonutowy kalkulator kroku.

Audyt stylu (opcjonalnie, jeśli skill jest zainstalowany):

```powershell
python "$env:USERPROFILE\.config\opencode\skills\max-for-live-design-principles\scripts\audit_amxd.py" devices\Metamorphosis\Metamorphosis.amxd
```

## Ograniczenia

- Siatka liczona od startu procesu i tempa odczytywanego przy starcie; zmiana tempa w trakcie utworu nie jest płynnie śledzona.
- Jitter ±6 ms (Task 4 ms) — prototyp, nie sample-accurate; przy szybkich triolach (np. `1/32T`) 4 ms tick jest proporcjonalnie większym krokiem względem długości nuty.
- `Evolve` i `Drift Bars` liczą takty wg metrum Live (dla 6/8 `beatsPerBar = 3`).
- Kształty `Trill`, `Wave`, `Rock`, `Pedal` i `Fifth` używają tylko wybranych stopni aktywnej drabiny (świadome skupienie na fakturze Glassa), a `Block` przy `A>5` pomija stopnie między dolną parą a górnym blokiem; nie należy tego traktować jako błędu procesu addytywnego.
- `Block` zwiększa gęstość nut (2–3 nuty na krok) i zdarzeń w panelu Pattern (limit historii 192 zdarzenia dotyczy pojedynczych nut, nie kroków).
- Brak osobnych presetów `.adv`; konfiguracje są parametrami Live zapisywanymi w Secie.
- Format `.amxd`: legacy `ampf/ptch` (Max 7+), sprawdzony w Live 12.4.17 Suite.
