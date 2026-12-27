# Metamorphosis — Max for Live device

> Folder device'a: `devices/Metamorphosis/`. Konwencje całego repo (nowe device'y, build/testy): [`../../README.md`](../../README.md).

**Metamorphosis** to arpeggiator MIDI (Max for Live MIDI Effect) inspirowany procesami addytywnymi i fazowymi Philipa Glassa. Z trzymanego akordu buduje drabinę wysokości, stopniowo dodaje lub odejmuje aktywne nuty i prowadzi dwa niezależne głosy A/B, z których głos B może dryfować fazowo względem A.

## Pliki

```
Metamorphosis.amxd        # device Max for Live (MIDI Effect, typ mmmm), produkt buildu
Metamorphosis.maxpat      # ten sam patcher do otwarcia w Max (debug), produkt buildu
build_device.py           # generator .amxd/.maxpat z kodu + walidacja patchera (Python 3)
metamorphosis.js          # silnik Max js (ES5): parser MIDI, scheduler, proces addytywny/fazowy, stan UI
metamorphosis_ui.js       # panel jsui/mgraphics: powierzchnie #0f0f0f/#343434, drabina, znaczniki A/B, etykiety i wartości
test_metamorphosis.js     # testy headless silnika (Node, bez zależności): logika + scheduler + panic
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

## Jak działa urządzenie

### Wejście i wyjście MIDI
- `midiin → js metamorphosis.js → midiout`.
- Obsługiwane: Note On/Off (z running status), CC 120 (All Sound Off) i CC 123 (All Notes Off) = natychmiastowy reset/panic.
- Pierwszy Note On startuje proces po **25 ms** — tyle czasu jest na zebranie wszystkich nut akordu z tego samego ticku.
- Zmiana akordu (note-off + nowe note-on): proces **nie resetuje się**, nowy akord działa od następnego kroku. Po **220 ms** bez trzymanych nut wszystkie aktywne nuty są zwalniane, a stan czyszczony.
- Kanał wyjściowy = kanał ostatniego Note On. Nuty wejściowe są konsumowane (urządzenie generuje własne).

### Drabina akordu
Z trzymanych nut budowana jest posortowana, unikalna drabina: dźwięki akordu × `Octaves` (1–3). Przykład: akord `[53, 57, 60, 65, 69, 72]` z `Octaves 2` daje 9 stopni `[53, 57, 60, 65, 69, 72, 77, 81, 84]`. Aktywna część drabiny to zawsze **pierwsze A stopni**.

### Proces addytywny / subtrakcyjny
`A(bar)` zależy tylko od numeru taktu (liczonego od startu procesu; `beatsPerBar` z metrum Live, dla 4/4 = 4 beaty):

- `Start < Target`: `A = min(Target, Start + floor(bar / Evolve Bars))` → dodawanie po 1 nucie,
- `Start > Target`: `A = max(Target, Start - floor(bar / Evolve Bars))` → odejmowanie po 1 nucie,
- `Start = Target`: brak procesu addytywnego (czysty arpeggiator / kanon).

Przykład (`Start 2 → Target 6`, `Evolve 2`): takty 0–1: 2 nuty, 2–3: 3, 4–5: 4, 6–7: 5, 8+: 6. `Accent` trafia w krok, gdy wybrany indeks drabiny = 0 (najniższy aktywny dźwięk).

### Dryf fazy
Dla głosu B: `faza(B) = B Phase + floor(bar / Drift Bars) * Drift Steps` (dla `Drift Bars = 0` dryf wyłączony). Głos B używa tej samej drabiny co A, ale może mieć własny kontur, Rate, Gate i transpozycję oktawową.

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

### Czas
- Scheduler to `Task` w Max js tykający co **4 ms**; tempo i metrum czytane przez `LiveAPI("live_set")`.
- Jitter Note On w teście 1/16: około **±6 ms** (prototyp, nie sample-accurate).
- Zmiana parametrów w trakcie gry działa od następnego kroku; zmiana `Rate` w trakcie może przeskoczyć fazę (siatka liczona od startu procesu).

## Parametry (20 + Device On)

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
| | `A Shape` | `A Shape` | Up, Down, UpDown, DownUp, OutIn, InOut | Up |
| | `A Phase` | `A Phase` | 0–15 | 0 |
| | `A Gate` | `A Gate` | 5–200% | 70 |
| | `A Octave` | `A Octave` | −2…+2 | 0 |
| Voice B | `B On` | `B On` | Off/On | On |
| | `B Rate` | `B Rate` | 1/32…1/2 | 1/16 |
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
| `A Rate` | Długość kroku głosu A | Wybiera długość kroku głosu A: 1/32, 1/16, 1/8, 1/4 lub 1/2. Krótsze wartości dają szybsze arpeggio, a dłuższe — wolniejsze. |
| `A Shape` | Kształt konturu głosu A | Wybiera kontur przebiegu głosu A: Up, Down, UpDown, DownUp, OutIn lub InOut. Kontur określa kolejność stopni drabiny w kolejnych krokach. |
| `A Phase` | Przesunięcie fazy głosu A | Ustawia stałe przesunięcie głosu A w krokach wzorca: od 0 do 15. Wartość 0 zaczyna kontur od pierwszego kroku, a większe wartości przesuwają go w przód. |
| `A Gate` | Długość nut głosu A | Ustawia długość nut głosu A jako procent kroku: od 5 do 200%. Wartości powyżej 100% powodują nakładanie się kolejnych nut (legato). |
| `A Octave` | Transpozycja oktawowa głosu A | Przesuwa głos A w górę lub w dół o wybraną liczbę oktaw: od -2 do +2. Wartość 0 pozostawia nuty na pierwotnej wysokości. |
| `B On` | Głos B | Włącza lub wyłącza głos B, czyli głos fazowy. Wyłączenie natychmiast zwalnia jego nuty, a ustawienia głosu pozostają zapamiętane. |
| `B Rate` | Długość kroku głosu B | Wybiera długość kroku głosu B: 1/32, 1/16, 1/8, 1/4 lub 1/2. Głos B może mieć inną długość kroku niż głos A, tworząc polirytmię. |
| `B Shape` | Kształt konturu głosu B | Wybiera kontur przebiegu głosu B: Up, Down, UpDown, DownUp, OutIn lub InOut. Kontur działa na tej samej drabinie co głos A, ale z własną fazą. |
| `B Phase` | Początkowa faza głosu B | Ustawia początkową fazę głosu B w krokach wzorca: od 0 do 15. Do tej wartości co Drift Bars taktów dodawany jest dryf fazy. |
| `B Gate` | Długość nut głosu B | Ustawia długość nut głosu B jako procent kroku: od 5 do 200%. Wartości powyżej 100% powodują nakładanie się kolejnych nut (legato). |
| `B Octave` | Transpozycja oktawowa głosu B | Przesuwa głos B w górę lub w dół o wybraną liczbę oktaw: od -2 do +2. Wartość 0 pozostawia nuty na pierwotnej wysokości. |
| `Velocity` | Bazowe velocity nut | Ustawia podstawowe velocity generowanych nut: od 1 do 127. Do tej wartości dodawany jest Accent, gdy nuta wypada na pierwszym stopniu drabiny. |
| `Accent` | Akcent pierwszego stopnia | Ustawia wartość dodawaną do velocity, gdy grany jest pierwszy stopień drabiny: od 0 do 40. Wartość 0 wyłącza akcentowanie. |

## Wygląd i routing (Live 12)

- **Powierzchnie:** baza `#0f0f0f`, pięć modułów charcoal `#343434` (`Process`, `Voice A`, `Voice B`, `Output`, `Flow`) z ramką `#404040`; panel `Ladder` to well `#0f0f0f` z ramką `#242424`. Akcenty: `#ffad56` (Process, Voice A), `#03c3d5` (Voice B), `#d8d8d8` (Output, aktywne stopnie, igła diala), etykiety `#aaaaaa`.
- **Typografia:** `Ableton Sans Small` (etykiety 9,6 px, menu 10 px) i `Ableton Sans Small Bold` (nagłówki 10,8 px, wartości 10,2 px).
- **Kontrolki:** 14 `live.dial` w trybie Free (`appearance 0`, `showname 0`, `shownumber 0`, własne kolory łuku/igły), 4 ciemne `live.menu` `#262626` z akcentową strzałką, 2 `live.toggle` 22×22 (A pomarańczowy, B cyjanowy). Etykiety i wartości (`Gate` w `%`, `Octave` w `st`) rysuje `metamorphosis_ui.js`.
- **Gęstość 944×162:** moduły górnego rzędu `y=6..84`, dolnego `y=89..159`; środki diali `cy=50` i `cy=131` (pitch 81 px), wartości na baseline 76/156 (dolny baseline 6 px nad krawędzią).
- **Drabina:** jasne bloki = aktywne stopnie, ciemne = nieaktywne; pomarańczowy pasek **pod** blokiem = ostatnio zagrany indeks A, cyjanowy **nad** blokiem = ostatnio zagrany indeks B.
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

`build_device.py` działa z dowolnego katalogu, pisze wyłącznie obok siebie (`Path(__file__).resolve().parent`) i przed zapisem waliduje: unikalne id, poprawność patchline'ów (istnienie boxów i indeksów inlet/outlet), jsui jako pierwszy box z `background 1`/`ignoreclick 1`, 20 parametrów w stałej kolejności, polskie `annotation_name` + `annotation` na każdej kontrolce, brak `hint`, styl diali/menu/toggle. Chunk `.amxd` to `mmmm` (MIDI Effect); `aaaa` spowodowałoby załadowanie jako Audio Effect za instrumentem.

Testy `test_metamorphosis.js` uruchamiają prawdziwy `metamorphosis.js` w `vm` Node z podstawionymi `Task`/`LiveAPI`/`outlet`: sprawdzają `activeCountAtBar` (2→6, 6→2, static), `driftAtBar`, wszystkie kontury, `buildLadder`, scheduler 6 taktów głosu A (48 nut, 2→3→4 nuty, akcent) oraz `panic()`.

Audyt stylu (opcjonalnie, jeśli skill jest zainstalowany):

```powershell
python "$env:USERPROFILE\.config\opencode\skills\max-for-live-design-principles\scripts\audit_amxd.py" devices\Metamorphosis\Metamorphosis.amxd
```

## Ograniczenia

- Siatka liczona od startu procesu i tempa odczytywanego przy starcie; zmiana tempa w trakcie utworu nie jest płynnie śledzona.
- Jitter ±6 ms (Task 4 ms) — prototyp, nie sample-accurate.
- `Evolve` i `Drift Bars` liczą takty wg metrum Live (dla 6/8 `beatsPerBar = 3`).
- Brak osobnych presetów `.adv`; konfiguracje są parametrami Live zapisywanymi w Secie.
- Format `.amxd`: legacy `ampf/ptch` (Max 7+), sprawdzony w Live 12.4.17 Suite.
