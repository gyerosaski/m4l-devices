# CueSampler — Max for Live device

> Folder device'a: `devices/CueSampler/`. Konwencje całego repo (nowe device'y, build/testy):
> [`../../README.md`](../../README.md).

Device Max for Live (instrument) do grania semantycznymi cue pointami zapisanymi
w WAV w standardowych chunkach `cue ` + `LIST(adtl)` (`labl` + `ltxt`).
Czyta markery bezpośrednio z pliku (bez plików sidecar), pokazuje waveform z regionami
i pozwala grać regiony padami MIDI lub kliknięciem, dodawać/dzielić i usuwać regiony,
przesuwać granice regionów (ze zapisem do WAV) i przybliżać waveform jak w Samplerze Abletona.

Dodatkowo każdy cue ma atrybuty w stylu Simplera (Trigger/Gate, Fade In/Out,
Reverse, Pitch), edytowane w panelu inspektora; kontrolki są parametrami Live
(automatyzacja).
Każdy region może mieć do **12 wariantów wysokości (Pitch)** wybieranych przy grze
klawiszem-modyfikatorem — na klawiaturze MIDI klawiszem z oktawy powyżej padów regionów,
a z klawiatury numerycznej cyframi `1`–`9`, `0`, `.`, `+`. Pady regionów pozostają
przypisane na stałe (`C3 + indeks`) — dodanie wariantów nigdy ich nie przesuwa.
Atrybuty cue i warianty są zapisywane **tylko w projekcie Live / presetach urządzenia**
(`pattrstorage` w stanie device'a) — device nie tworzy ani nie czyta żadnych
plików obok WAV. Globalny wybór algorytmu pitch shiftu (`Pitch alg`: `Varispeed` /
`Pitchshift~`) i jakości `pitchshift~` (`Quality`: `Basic` / `Good` / `Better` / `Best`)
również jest zapisywany w stanie projektu i dotyczy wszystkich regionów. Polskie opisy
interfejsu (Info View) są w atrybutach `annotation_name` + `annotation` każdej kontrolki
(patrz „Automatyzacja i Info View”).

Device ma też przycisk **POP-OUT** (ikona `⧉` na końcu wiersza tytułu) otwierający
powiększony interfejs w odłączonym, zmienialnym oknie (floating window); okno zamyka się jego `X`.

## Pliki

```
CueSampler.amxd      # device Max for Live (instrument)
CueSampler.maxpat    # ten sam patcher do otwarcia w Max (debug)
cuesampler.js        # Node for Max: parser cue chunków, playback, zapis WAV, transport, atrybuty cue
cueview.js           # jsui/mgraphics: waveform + regiony + playhead + zoom + drag + zaznaczenie/badge
cuesampler_ui.js     # jsui/mgraphics: natywna paleta Live 12 (#343434/#0f0f0f), podpisy, wartości Gain/Reverse, lista cue POP-OUT
build_device.py      # generuje CueSampler.amxd / CueSampler.maxpat z kodu (Python 3)
test_cuesampler.js   # testy headless logiki Node (node test_cuesampler.js / python tools/test_all.py)
```

Wymagania: Ableton Live 12 Suite (Max for Live + Node for Max, dołączone do Suite).
`CueSampler.amxd`, `cuesampler.js`, `cueview.js` i `cuesampler_ui.js` muszą leżeć w tym samym folderze.

## Instalacja i użycie

1. W Live: **Places → Add Folder** i wskaż folder tego device'a
   (`D:\repozytoria\m4l-devices\devices\CueSampler`).
2. Przeciągnij `CueSampler.amxd` na ścieżkę **MIDI** (to instrument).
3. Przeciągnij WAV z markerami (`cue ` + `LIST(adtl)`) na **obszar waveformu** w urządzeniu
   (albo w oknie POP-OUT; działa też przeciąganie z przeglądarki Live). Osobnych pól dropfile
   nie ma — dropfile jest przezroczystym dla kliknięć polem nałożonym na waveform
   (`ignoreclick 1`, więc klikanie i edycja regionów nadal działają). Device parsuje chunki,
   ładuje audio do `buffer~ cueaudio 0 2`
   i ładuje cue (pełna lista cue jest w oknie POP-OUT; na urządzeniu widać status/wybrany cue).
   Jeśli w projekcie Live (stanie urządzenia) są zapisane atrybuty dla
   pliku o tej samej nazwie, są one automatycznie nakładane na cue (szczegóły: „Zapis atrybutów
   w projekcie”).
4. Grasz nutami: **C3 = cue 1, C#3 = cue 2, D3 = cue 3, ...** (base note 60, kolejne półtony).
   Każdy pad gra od początku cue do końca sekcji (`ltxt` / następny cue / koniec pliku).
   Sam pad gra **wariant 1** (pierwszy Pitch). Inny wariant wybierasz, trzymając klawisz
   wariantu i naciskając pad regionu: na MIDI klawisz z oktawy powyżej padów (`C4` = wariant 1,
   `C#4` = 2, … dla ≤12 regionów; przy 13–24 regionach `C5..`, itd.), a z klawiatury numerycznej
   `1..9`, `0`=10, `.`=11, `+`=12 (szczegóły i ograniczenie fokusu: „Warianty pitchu”).
5. Kliknięcie regionu na waveformie **wybiera** cue (biała ramka) i odtwarza go
   (aktualnie wybrany wariant regionu; kliknięcie innego regionu wybiera jego wariant 1).

Cue pointy do WAV tworzy towarzyszące narzędzie `wavcues.py`
(`D:\projekty audio\_tools\wavcues`): `prompt` → LLM → `apply`.

## Zachowanie

- **Klik w region** na waveformie zaznacza cue i odtwarza go (to samo co pad MIDI,
  z pełną głośnością). **Kliknięcie krawędzi** bez ruchu zaznacza i odtwarza region po prawej stronie.
- **Dwuklik na waveformie** (poza krawędzią) dodaje region, wzorem Simplera:
  - wewnątrz regionu w punkcie `T` (min. 100 ms od obu krawędzi) dzieli go na
    `[start, T]` i `[T, end]`; lewy zachowuje etykietę i atrybuty, prawy dostaje
    domyślne atrybuty i unikalną etykietę (`<etykieta> 2`, ...),
  - w luce tworzy nowy region `[T, następny region]` (albo `[T, koniec pliku]`),
    z domyślnymi atrybutami i etykietą `cue N`.
  Zbyt krótki fragment (< 100 ms) jest ignorowany ze statusem `edit ignored: ...`;
  limit to **64 regiony** (jak w Simplerze).
- **Dwuklik na wspólnej krawędzi** dwóch regionów usuwa granicę i scala je w jeden
  region (lewy zachowuje etykietę i atrybuty, `end` przejmuje koniec prawego) —
  odpowiednik usunięcia cięcia w Simplerze. Krawędź bez sąsiada jest ignorowana.
- **Alt/Option + dwuklik na regionie** albo przycisk **Delete** (device) / **Delete cue**
  (POP-OUT) usuwa cały wybrany region, zostawiając w WAV lukę (regiony się nie przesuwają
  ani nie wydłużają). Nie można usunąć ostatniego regionu. Każda zmiana struktury zatrzymuje
  odtwarzanie, odświeża oba widoki, zapisuje nowe `cue ` + `LIST(adtl)` do WAV i stan projektu.
  Uwaga: nuty są przypisane pozycyjnie (`C3 + indeks`), więc po dodaniu/usunięciu regionu
  kolejne regiony dostają przesunięte nuty (jak pady po zmianie liczby slice'ów w Simplerze).
- **Nazwa regionu**: pole nazwy w wierszu tytułu urządzenia (obok `Set`) oraz w nagłówku
  POP-OUT (obok `Set name`) pokazuje etykietę wybranego cue. Enter (`keymode 1`) albo przycisk
  `Set`/`Set name` zatwierdza zmianę nazwy **wybranego** regionu; zmiana wyboru nadpisuje pole
  niezapisanym tekstem. Nazwa jest normalizowana (zwijanie spacji, usuwanie znaków kontrolnych,
  NFC, max 64 znaki) i musi być niepusta oraz unikalna (bez wielkości liter); odrzucenie daje
  status `name ignored: ...` i przywraca starą nazwę w polu. Zmiana nazwy **nie zatrzymuje
  odtwarzania** i nie resetuje zoomu — aktualizuje etykietę na waveformie (`addcue`), listę cue,
  inspektora i zapisuje `labl`/`ltxt` w WAV oraz stan projektu. Nazwa nie jest parametrem Live
  (pole `textedit` bez `parameter_enable`), więc nie tworzy parametru automatyzacji.
- **Przeciąganie krawędzi regionu** przesuwa marker: wspólna granica dwóch cue przesuwa
  oba (`A.end` i `B.start`), krawędź przy luce tylko jeden cue; minimalna długość regionu
  100 ms. Po puszczeniu device zapisuje nowe `cue ` + `LIST(adtl)` do WAV (atomowo, bez
  plików `.orig.wav`), aktualizuje stan projektu, odświeża listę i ustawia status
  `saved`. Żadne pliki `.cues.json` nie są tworzone.
- **Kursor** nad krawędzią zmienia się na `<->` (`setcursor(8)`), poza krawędzią strzałka.
- **Ctrl + kółko** zoomuje waveform wokół kursora (krok ×1,25, do 60 ms widoku);
  **kółko bez Ctrl** panoramuje w poziomie, gdy przyzoomowane; w rogu widać znacznik
  `start - end  x<zoom>`.
- **Stop w Abletonie** zatrzymuje odtwarzanie cue: `plugsync~` → `change` → `transport 0`
  (transport play → stop) oraz `midiin` → `midiparse` → `route 123` → `cc123`
  (CC123 All Notes Off, także gdy Stop jest wciskany przy zatrzymanym transporcie).
  Zatrzymanie ma krótki fade antytrzaskowy (3 ms).
- **Play w Abletonie** nie startuje cue.
- Wszystkie regiony są widoczne na waveformie zawsze (także bez odtwarzania), aktywny
  jest jaśniejszy, wybrany ma białą ramkę; playhead to żółta linia; brak siatki/linijki/ticków.
  Ustawione atrybuty cue są pokazywane jako badge na dole regionu (`Gate`, `Rev`, `+3 st`
  dla jednego wariantu, `P2: 0 +3 +5 +7` lub `P2 pads` dla wielu wariantów).
- **Warianty pitchu (pitch variants) regionu** — każdy region ma listę `pitches` (1–12 wartości
  w półtonach, −48…+48; pierwsza to Pitch wariantu 1). Pady regionów są **stałe**:
  `C3 = cue 1, C#3 = cue 2, ...` — dodanie, usunięcie ani zmiana wariantu nie przesuwa
  żadnego padu.
  - **Klawisze wariantów na MIDI** leżą w oktawie powyżej ostatniego padu regionu:
    `variantBase = baseNote + 12 * max(1, ceil(N/12))`. Dla `N ≤ 12` regionów to `C4..B4`,
    dla 13–24 `C5..B5`, 25–36 `C6..B6`, 37–48 `C7..B7`; wariant `k` = `variantBase + k - 1`
    (`C` = 1, `C#` = 2, … `B` = 12). Przy 49–60 regionach mieści się tylko 8 klawiszy wariantów
    (do MIDI 127), przy 61+ brak klawiszy MIDI — zostaje numpad.
  - **Numpad** (Max `key`/`keyup`): `1..9` = warianty 1–9, `0` = 10, `.` = 11, `+` = 12
    (NumLock włączony). W M4L klawisze komputera docierają tylko wtedy, gdy okno urządzenia
    lub POP-OUT ma fokus — kliknij device/okno POP-OUT; po kliknięciu w inne miejsce Live
    trzeba kliknąć ponownie. `key`/`keyup` są w root i w popupie, więc numpad działa w obu
    oknach. Cyfry górnego rzędu też działają (`.`/`+` wygodniej z numpada).
  - **Modyfikator najpierw**: przytrzymaj klawisz wariantu (MIDI lub numpad), potem naciśnij
    pad regionu. Sam pad = wariant 1. Wciśnięcie wariantu przy już trzymanym padzie nie
    zmienia zagranego dźwięku — działa od następnego padu. Kilka trzymanych modyfikatorów:
    wygrywa ostatnio wciśnięty; po puszczeniu wraca poprzedni. Klawisz wariantu sam nie gra;
    jego puszczenie nie zatrzymuje zagranego dźwięku (Gate kończy się na note-off klawisza
    regionu). Jeśli numer wariantu przekracza liczbę wariantów regionu, gra ostatni dostępny.
    Status na urządzeniu pokazuje trzymany modyfikator jako `[VAR n]`.
  - Stop transportu (transport 0 / CC123), `stop`, wczytanie WAV i edycja struktury regionów
    czyszczą trzymane modyfikatory.
  - Edycja listy w POP-OUT nie przepisuje WAV i nie zatrzymuje odtwarzania; zmiana trafia do
    stanu projektu (`v: 2`, pole `pitches`). Split zostawia warianty lewemu regionowi, prawy
    dostaje `[0]`; merge zostawia warianty lewego; usunięcie regionu usuwa jego warianty.
- **Globalny algorytm pitch shiftu (Pitch alg)** — pionowy przełącznik jak `Mode`:
  `Varispeed` nad `Pitchshift~`, przyklejone do siebie, oba napisy widoczne, wybrany
  podświetlony — w wierszu inspektora urządzenia (parametr Live o Short Name `Pitch Alg`).
  Dotyczy **wszystkich regionów**:
  - `Varispeed` (domyślny): `Pitch` zmienia prędkość `groove~`, więc zmienia wysokość
    i czas trwania (jak dotychczas); tor `pitchshift~` jest wyciszony.
  - `Pitchshift~`: `Pitch` jest realizowany przez dwa obiekty `pitchshift~` (L/R), a `groove~`
    gra z prędkością 1× — wysokość nie zmienia już czasu trwania regionu.
  - **Quality** (`Basic` / `Good` / `Better` / `Best`) wybiera `quality`
    obu obiektów `pitchshift~`; zmiana działa od razu (także w trakcie gry) i jest zapisywana
    w stanie projektu jako `pitch_quality`. W trybie `Varispeed` nie ma wpływu na dźwięk.
  - przełączenie algorytmu w trakcie gry nie przerywa aktualnie grającego głosu — nowy algorytm
    (crossfade dry/wet 5 ms) obowiązuje od następnego zagrania; wybór algorytmu i jakości jest
    zapisywany w stanie projektu (także przed wczytaniem WAV).
- **Interfejs w stylu natywnych urządzeń Live 12 (standardy z `max-for-live-design-principles`).**
  Wysokość device view w Live jest stała (169 px, wszystko w `y <= 168`), a panel ma
  480×168 px. Tło, paski, ramki paneli, podpisy i wartości dynamiczne rysuje warstwa `jsui`
  `cuesampler_ui.js` — **pierwszy boks** patchera z `background 1`, `ignoreclick 1`, `border 0`,
  na całą powierzchnię urządzenia (dzięki temu kontrolki `live.*` nad nią pozostają klikalne
  i mają Info View). Paleta: powierzchnia `#343434`, wells/status/waveform `#0f0f0f`, ramki
  `#242424`, akcent główny (tryb, fading, Reverse) `#ffad56`, akcent grupy pitch (`Pitch`,
  `Pitch Alg`, `Quality`) `#03c3d5`, wyjście `Gain` `#d8d8d8`; typografia
  `Ableton Sans Small` / `Ableton Sans Small Bold`, etykiety i przyciski w sentence case.
  Układ od góry (marginesy zewnętrzne 8 px): **pasek statusu (`ready` / odczyt cue) na samej
  górze** (well `#0f0f0f` z pomarańczową kropką), wiersz tytułu (`CueSampler`, pole nazwy,
  `Set`, `Delete`, ikona POP-OUT `⧉`), waveform 464×55 z nałożonym polem `dropfile`, pod nim
  podpisy i wiersz kontrolek: `Mode` (pionowy `live.tab` 2 wiersze: `Trigger`/`Gate`, 52×40),
  `Reverse` (`live.toggle` 22×22 z podpisem `Off`/`On` pod spodem), `Fade In`/`Fade Out`/`Pitch`
  (pola `live.numbox` 52×24 / 48×24 z jednostkami `ms`/`st`), `Pitch Alg` (pionowy `live.tab`
  2 wiersze: `Varispeed`/`Pitchshift~`, 66×40), `Quality` (`live.menu` 60×24) i `Gain` jako
  ostatnia kontrolka po prawej (Free-style `live.dial` 44×44 z ukrytymi `showname`/`shownumber`,
  podpis `Gain` i wartość procentowa rysowane przez `cuesampler_ui.js`). Podpisy są
  wyśrodkowane nad kontrolkami. Pełny widok — większy waveform, nagłówek wybranego cue i lista
  cue — znajduje się w oknie **POP-OUT** (ta sama paleta `#343434`/`#0f0f0f`).

## Inspektor cue (atrybuty per cue)

Inspektor edytuje **wybrany cue** i jego **wybrany wariant pitchu**. W device view w wierszu
tytułu jest pole nazwy + `Set`, a pod paskiem statusu wiersz atrybutów
(`Mode`, `Reverse`, `Fade in`, `Fade out`, `Pitch`, `Pitch alg`, `Quality`, `Gain`);
wybrany cue widać w pasku statusu jako
`cue n/N Pk/M label +3 st x<rate> <czas> s` (dla jednego wariantu bez `Pk/M`). Wybór wariantu
zmienia się przez zagranie wariantu klawiszem-modyfikatorem (wybiera się wtedy region + wariant),
strzałki `< >` w POP-OUT albo kliknięcie regionu (ten sam region odtwarza wybrany wariant,
inny region wybiera wariant 1). W oknie POP-OUT jest dodatkowo nagłówek `Cue n`, pole nazwy +
`Set name`, odczyt `Rate x<rate> · <czas> s · Reverse`, panel `Pitch pads` oraz pełna lista cue.
Atrybuty `Mode`, `Reverse`, `Fade in/out`, `Pitch`, `Pitch alg`, `Quality`, `Gain` są edytowane
wyłącznie na urządzeniu — okno POP-OUT służy do pracy na waveformie i regionach.
Zmiana atrybutu nie przepisuje WAV — atrybuty i lista wariantów trafiają do stanu urządzenia
w projekcie Live. Zmiana **nazwy** natomiast zapisuje nową etykietę zarówno w WAV
(`labl` + `ltxt`), jak i w stanie projektu (format bez zmian).

| Kontrolka | Atrybut | Działanie |
|---|---|---|
| **Mode** (`Trigger`/`Gate`) | `mode` | Przełącznik jak w Simplerze: dwie opcje jedna pod drugą, przyklejone do siebie (`Trigger` na górze, `Gate` pod spodem), oba napisy zawsze widoczne, aktywna opcja podświetlona (`live.tab`, 2 wiersze, parametr Live o Short Name `Mode`, enum `Trigger`/`Gate`). `Trigger` (jak Simpler One-Shot): cue gra cały region do końca, note-off ignorowany. `Gate`: cue gra dopóki pad jest trzymany; puszczenie (note-off) uruchamia wybrzmienie `Fade out` i zatrzymuje głos. |
| **Reverse** | `reverse` | Odtwarzanie regionu od końca do początku (ujemny rate `groove~`); playhead idzie w lewo. Przełącznik `live.toggle` 22×22 z podpisem `Off`/`On` pod spodem. |
| **Pitch** | `pitches[slot]` | Przesunięcie wysokości **wybranego wariantu** cue w półtonach (może być ułamkowe, np. `0.5` = 50 centów), zakres −48…+48. W `Varispeed` realizowane zmianą prędkości odtwarzania (varispeed), więc zmienia też czas trwania; w `Pitchshift~` przez `pitchshift~` — czas trwania regionu się nie zmienia. W POP-OUT wariant wybiera się przez `< >` / `+ Pitch` / `Remove`, a pitch koryguje przyciskami `-12/-1/+1/+12` (panel `Pitch pads`). |
| **Fade in** | `fadeIn` | Liniowy fade-in na początku odtwarzanego regionu (0…5000 ms, czas rzeczywisty). |
| **Fade out** | `fadeOut` | Liniowy fade-out kończący się dokładnie na końcu regionu (0…5000 ms). W trybie Gate to również czas wybrzmienia po puszczeniu pada. |
| **Gain** (pokrętło) | — | Globalne wzmocnienie wyjścia (0…2, domyślnie 1), z wygładzaniem ~20 ms. Działa także na już grający głos. Free-style `live.dial` 44×44; procent wartości pod pokrętłem rysuje `cuesampler_ui.js`. |
| **Pitch alg** (`Varispeed`/`Pitchshift~`) | globalny `pitch_mode` | Pionowy przełącznik (2 wiersze, przyklejone): `Varispeed` na górze, `Pitchshift~` na dole, oba widoczne, aktywny podświetlony (Short Name `Pitch Alg`). Wybór algorytmu pitch shiftu dla wszystkich regionów (szczegóły w „Zachowanie”). Nie jest atrybutem pojedynczego cue — zapisywany w stanie projektu jako `pitch_mode`. |
| **Quality** | globalny `pitch_quality` | Jakość `pitchshift~`: `Basic`, `Good`, `Better`, `Best` (Short Name `Pitch Quality`). Dotyczy obu obiektów `pitchshift~` (L/R), działa od razu; zapisywana w stanie projektu jako `pitch_quality`. W trybie `Varispeed` bez efektu. |

Uwagi:
- Jeśli `Fade in + Fade out` przekracza czas odtwarzania, oba są proporcjonalnie skracane.
- Zmiana atrybutów w trakcie gry działa od następnego zagrania cue (bez live-retune).
- Kliknięcie regionu w trybie Gate traktowane jest jak pełne przytrzymanie (gra do końca regionu).
- Pojedynczy głos (monofoniczny): nowy trigger przejmuje głos.
- Warianty regionu są zapisywane w stanie projektu (`v: 2`); parametr `Pitch` dotyczy wybranego
  wariantu, a `Mode`, `Reverse`, fading i nazwa — całego regionu (wszystkich wariantów).
- Wartości domyślne (`trigger`, bez reverse, pitch 0, fade 0, jeden wariant `[0]`) dają
  zachowanie jak przed zmianami (poza nowym silnikiem odtwarzania opartym o `groove~`).

## Automatyzacja i Info View w Live

Kontrolki inspektora, `Pitch alg`, `Quality` oraz `Gain` to obiekty `live.*` w prezentacji, więc są parametrami
urządzenia widocznymi na liście automatyzacji i zapisywanymi w presecie Live. Live udostępnia
stabilne **Short Names** (LOM/OSC oraz mapping):
`Mode`, `Reverse`, `Pitch`, `Fade In`, `Fade Out`, `Pitch Alg`, `Pitch Quality`, `Gain`.

Każda kontrolka (parametr Live oraz przyciski/pola/waveform w docku i w POP-OUT) ma polskie
atrybuty **`annotation_name`** (pogrubiony tytuł, max 48 znaków) i **`annotation`** (opis
1–3 zdań, max 300 znaków), ustawione jako klucze najwyższego poziomu w JSON patchera.
Po najechaniu Live pokazuje je w Info View dokładnie jak w urządzeniach natywnych —
**bez** tooltipów Maxa (nigdzie nie ma atrybutu `hint`).
Przykłady: `Mode` → „Tryb odtwarzania” + opis Trigger/Gate, `Fade In` → „Czas narastania”,
`Pitch Alg` → „Algorytm pitch shiftu”, `Gain` → „Wzmocnienie wyjścia”.
**Long Names** parametrów są teraz krótkimi nazwami automatyzacji (`Mode`, `Reverse`, `Pitch`,
`Fade In`, `Fade Out`, `Pitch Alg`, `Pitch Quality`, `Gain`); nie służą już do opisów.
Short Names pozostają bez zmian, a legacy top-level `parameters` w patcherze jest usunięte.

Paleta i układ docka są zgodne z wytycznymi `max-for-live-design-principles`:
powierzchnia `#343434`, wells `#0f0f0f`, ramki `#242424`, akcenty `#ffad56` (odtwarzanie),
`#03c3d5` (pitch) i `#ff697f` (akcje destrukcyjne), tekst `#d8d8d8`/`#aaaaaa`, marginesy
zewnętrzne 8 px, dial Gain Free-style 44×44, toggle 22×22, menu/pola 24 px wysokości
z jednostkami (`ms`, `st`). Przyciski to natywne `live.text` (`parameter_enable: 0`, bez
dodatkowych parametrów automatyzacji, prostokątne — `rounded: 0`): `Set` — wariant neutralny (`#1d1d1d`, border
`#404040`, tekst `#d8d8d8`, pressed `#ffad56`), `Delete` — outline destrukcyjny (`#0f0f0f`,
border i tekst `#ff697f`, pressed `#ff697f`), `Pop out` — ikona (`#262626`, border `#3f3f3f`,
pressed `#ffad56`). `python C:\Users\gyero\.config\opencode\skills\max-for-live-design-principles\scripts\audit_amxd.py CueSampler.amxd`
przechodzi 23/23 kontroli (8 parametrów, wszystkie kontrolki z polskimi adnotacjami).

Parametry o Short Names `Mode`, `Reverse`, `Pitch`, `Fade In`, `Fade Out` są współdzielone
przez urządzenie i dotyczą **aktualnie wybranego cue / wariantu** (przy zmianie wyboru wartość
jest przełączana na atrybuty tego cue/wariantu). Automatyzacja np. `Pitch` zmienia więc pitch
wybranego wariantu wybranego cue (wariant wybiera się też przez zagranie klawisza wariantu,
więc przy multi-wariantach warto pamiętać, który wariant jest aktualnie wybrany).
`Pitch Alg` i `Pitch Quality` są globalne (wszystkie cue), a `Gain` działa niezależnie od wyboru.

## Odłączone okno (POP-OUT / detached window)

W prawym górnym rogu urządzenia (obok przycisku `Delete`) jest przycisk **POP-OUT** — mała
ikona `⧉` (32×20 px; glif z fontu Segoe UI Symbol; Info View: „Pop out” + polski opis). Dzięki temu
pole nazwy cue ma 252 px:

- **POP-OUT** otwiera subpatcher `p cuepop` w osobnym oknie pływającym
  (`pcontrol` → `p cuepop`). Konfiguracja okna jest wysyłana **dopiero po kliknięciu POP-OUT**
  (nie ma `loadbang` w popupie): `receive #0popsetup` → `delay 60` → `thispatcher`
  `window flags float grow zoom, window size 120 120 1120 780, window exec, presentation 1, front`.
  Rozmiar okna (1120−120 = 1000 × 780−120 = 660) jest dokładnie równy interfejsowi
  (`pop-bg` / prezentacja 1000×660), bez pustych marginesów. Dzięki temu przy starcie urządzenia nic się
  nie otwiera i nie konfiguruje.
  Flagi `float` (nie wyrywa Live z pełnego ekranu) oraz `grow zoom` pozwalają rozciągnąć okno
  myszą za krawędź — okno można powiększyć np. na cały drugi monitor.
- **Zamknięcie okna** następuje przyciskiem `X` na pasku tytułu odłączonego okna (nie ma
  osobnego przycisku `CLOSE` ani na urządzeniu, ani w oknie); ponowne **POP-OUT** otwiera je
  z powrotem. Po ponownym otwarciu projektu okno jest zamknięte.
- Okno służy **wyłącznie do operacji na waveformie i regionach** (dodawanie/split, usuwanie,
  scalanie, przesuwanie granic, zmiana nazwy, drop WAV, pitch pads). Nie ma w nim wiersza
  inspektora (`Mode`, `Reverse`, `Fade in/out`, `Pitch`, `Pitch alg`, `Quality`, `Gain`) — te
  atrybuty edytuje się tylko na urządzeniu.
  Zawiera: **pasek statusu na samej górze**, pod nim nagłówek (`CueSampler` · `Detached view ·
  waveform and regions`) z przyciskiem `Delete cue` (outline destrukcyjny `#ff697f`), powiększony
  waveform `jsui` 984×340 (z nałożonym dropfile, marginesy zewnętrzne 8 px), nagłówek wybranego
  cue (`Cue n` / `No cue selected`) z polem nazwy (`Set name` — neutralny `live.text`) i odczytem
  `Rate x<rate> · <czas> s · Reverse`, listę cue oraz panel `Pitch pads` (po prawej liście:
  `<`/`>` — ikonowe przyciski cyan 34/38×22, odczyt `Variant k/M · pad · ±st · key`, `+ Pitch` =
  neutralny cyan, `Remove` = outline destrukcyjny `#ff697f`, `-12/-1/+1/+12` = neutralne cyan
  78×20, linia `Variant keys … · Pads …` oraz dwuliniowa legenda zamiast akapitu pomocy).
  Wszystkie przyciski POP-OUT to natywne `live.text` (`parameter_enable: 0`, wysokości 20/22 px)
  z wariantów `neutral`, `neutral_cyan`, `destructive`, `icon_cyan`.
  Tło, ramki paneli, nagłówki, lista cue i legenda są rysowane przez `jsui` `pop-bg` —
  **pierwszy boks** subpatchera (`background 1`, `ignoreclick 1`, `border 0`, prezentacja 1000×660);
  kontrolki `live.text` i pola `textedit` leżą nad nim. Lista cue nie jest osobnym `textedit`
  (unika cudzysłowów symboli i wymusza natywną typografię): `pop-bg` odbiera `to_ui clear` /
  `append <linia>` i rysuje do 10 wierszy (przy większej liczbie cue pojawia się `... and N more cues`).
- **Synchronizacja obu widoków**: stan (lista cue, wybór regionu i wariantu, atrybuty, status, playhead) żyje
  w `node.script`, a UI tylko go wyświetla i wysyła zdarzenia:
  - node → oba widoki: `send #0ui / #0wave / #0status / #0insp` → `receive ...` w popupie
    (docked dostaje `to_wave` / `to_status` / `to_insp` bezpośrednio); `#0ui` trafia do
    `pop-bg` (lista cue), `#0status` do `pop-pos`, `#0wave` do `pop-wave`, `#0insp` do
    `pop-insproute` (popup ignoruje pola, których nie wyświetla),
  - popup → node: `pop-wave` → `#0waveevents`, name field → `prepend rename` → `#0waveevents`,
    `pop-drop` (dropfile na waveformie) → `#0drop`; panel `Pitch pads` → `pop-ps-*` → message
    (`slotstep ±1`, `addpitch`, `removepitch`, `adjustpitch ±delta`) → `#0waveevents`;
    `pop-key`/`pop-keyup` (numpad przy fokusie POP-OUT) → `prepend keydown/keyup` → `#0waveevents`.
  Dzięki temu clicked region, playhead, aktywny cue, lista i status są identyczne w obu oknach.
- **Brak duplikatów parametrów**: POP-OUT nie ma kontrolek inspektora (`Mode`, `Reverse`,
  `Fade in/out`, `Pitch`, `Pitch alg`, `Quality`, `Gain`) ani drugiego zestawu parametrów Live —
  atrybuty cue i ustawienia globalne edytuje się na urządzeniu, a okno służy do operacji na
  waveformie i regionach.
- **Info View / hover hints**: wszystkie kontrolki (parametry `live.*` w docku oraz przyciski
  `live.text`: `Set`, `Delete`, `Set name`, `Delete cue`, ikony `Pitch pads`, pola nazwy,
  waveform i pozostałe elementy) mają polskie `annotation_name` + `annotation` — bez atrybutu
  `hint` i bez tooltipów Maxa. Parametry definiują je w `PARAM_SPECS`, pozostałe elementy
  w `DOCKED_HINTS` / `POPUP_HINTS` (nakładane przez `apply_hints()`); build waliduje obecność
  opisów i wariantów przycisków w obu oknach.
- Komunikaty `s`/`r` używają nazw z `#0`, więc każda instancja urządzenia w projekcie ma
  własny, izolowany kanał.

## Zapis atrybutów w projekcie

Atrybuty cue nie są zapisywane do żadnych plików obok WAV. Żyją w stanie urządzenia:

```
node.script --to_state <URL-encoded JSON--> pattr attrs_json (@type symbol @thru 0)
                                          --delay 0--> pattrstorage cuesampler_attrs "store 1"

Live set / preset (.als/.adv)  ==  parametr "CueSampler State" (blob) pattrstorage
```

- `pattrstorage cuesampler_attrs` ma włączony Parameter Mode (`@parameter_enable 1`),
  Initial Enable (`@_parameter_initial_enable 1`) i Auto-update Initial Value
  (`@paraminitmode 1`), `@savemode 0 @autorestore 0` — dzięki temu Live zapisuje cały stan
  storage wewnątrz zestawu i presetów urządzenia, bez plików JSON/XML i bez okienek zapisu.
- Stan to jeden symbol: URL-zakodowany JSON `{ v: 2, source, pitch_mode, pitch_quality, cues: [...] }` z atrybutami
  wszystkich cue (`mode`, `reverse`, `pitches`, `fade_in_ms`, `fade_out_ms`)
  oraz nazwą pliku (`source`), etykietami i czasami `start_ms`/`end_ms` do dopasowania;
  `pitches` to lista wariantów wysokości (1–12 wartości). Dekoder przyjmuje też starszy stan
  `v: 1` i mapuje stare `pitch` na `pitches: [pitch]`; przy wczytywaniu `pitches` jest
  sanityzowane (liczba, `round2`, clamp −48…+48, max 12). `pitch_mode` (`varispeed`/`pitchshift`)
  i `pitch_quality` (`basic`…`best`) to globalne ustawienia. Gdy WAV nie jest jeszcze wczytany,
  `sendState` zapisuje je zachowując wcześniej odtworzone `cues` (nie nadpisuje ich pustą listą).
- `pattr` ma `@thru 0`, więc zapis z node nie wraca do niego (brak pętli zwrotnej).
- Po otwarciu projektu: `live.thisdevice`/`loadbang` → `delay 100` → `recall 1` do
  `pattrstorage` (wpycha zapisane dane do `pattr`) → `delay 200` → `bang` do `pattr` →
  `state <symbol>` → node. Node trzyma odebrany stan jako `projectState`.
- `buffer~` nie jest zapisywany w projekcie, więc po ponownym otwarciu seta WAV trzeba
  ponownie wrzucić na waveform (ta sama nazwa pliku co przy zapisie). Przy `parse` atrybuty
  ze stanu projektu są nakładane: po indeksie, gdy liczba cue jest zgodna, inaczej po
  etykiecie lub czasie startu (±50 ms). Stan dla innej nazwy pliku jest ignorowany.
- Po wczytaniu WAV (i po każdej edycji atrybutów / przesunięciu granic) node wysyła
  aktualny stan do `pattrstorage` (`store 1`), więc zapis seta/przyciskiem Zapisz utrwala go.
- Ten sam WAV użyty w innym projekcie Live startuje z wartościami domyślnymi (atrybuty są
  przypisane do projektu/instancji urządzenia, nie do pliku). Skopiowanie urządzenia w obrębie
  seta kopiuje jego stan.

## Komunikaty (patch)

```
obj-drop (dropfile na obj-wave, ignoreclick 1) -> prepend parse -> node.script cuesampler.js @autostart 1
pop-drop (dropfile na pop-wave, ignoreclick 1) -> send #0drop -> receive #0drop -> prepend parse
notein -> pack i i -> prepend note -> node.script     # vel 0 = note-off (Gate release);
                                                      # nuty w bloku wariantów = przytrzymywany modyfikator
key -> prepend keydown -> node.script                 # numpad 1..9/0/./+ (fokus device'a)
keyup -> prepend keyup -> node.script
  # w POP-OUT: pop-key/pop-keyup -> prepend keydown/keyup -> #0waveevents -> node (fokus POP-OUT)
plugsync~ -> change -> prepend transport -> node.script       # transport 0/1
midiin -> midiparse -> route 123 -> prepend cc123 -> node.script
obj-wave (jsui cueview.js) -> node.script   # select <i>, click <i>, moved <i> <startMs> <endMs>
                                           # addregion <ms>, delboundary <ms>, delregion <i>
obj-btn-del -> message delselected -> node.script          # Delete (docked)
pop-del -> message delselected -> #0waveevents -> node.script  # Delete cue (POP-OUT)
live.* inspektor -> prepend setcue <param> -> node.script
obj-mode (docked live.tab) -> prepend setcue mode -> node.script   # outlet 0 = indeks 0/1 (Trigger/Gate)
obj-pitchmode (docked live.tab) -> prepend setpitchmode -> node.script   # outlet 0 = indeks 0/1 (Varispeed/Pitchshift~)
obj-pitchquality (docked live.menu) -> prepend setpitchquality -> node.script
obj-name (docked) / pop-name (POP-OUT) -> route text -> prepend rename -> node.script
  # textedit: keymode 1 (Enter), outputmode 1, nosymquotes 1; Set/Set name bangs the field to output its buffer;
  # route text strips the "text" prefix; route outlet 0 (match) + 1 (pass-through) both feed prepend rename

pattrstorage cuesampler_attrs + pattr attrs_json:
  to_state <symbol> -> pattr attrs_json -> delay 0 -> pattrstorage "store 1"
  live.thisdevice / loadbang -> delay 100 -> pattrstorage "recall 1"
                             -> delay 200 -> bang -> pattr attrs_json
                             -> prepend state -> node.script

node.script -> route to_ui to_play to_rate to_env to_buf to_wave to_status to_insp to_state to_dsp
  to_ui     clear | append <line>           -> send #0ui -> receive #0ui w popupie -> pop-bg (rysuje listę cue)
  to_play   stop | <positionMs>             -> groove~ cueaudio 2 (lewy inlet)
  to_rate   <float>                         -> sig~ -> groove~ (rate / kierunek)
  to_dsp    pitch <factor>                  -> sig~ -> pitchshift~ L/R (pitch factor)
            dry <gain> <ms> | wet <gain> <ms> -> line~ -> crossfade dry/wet
            quality <basic|good|better|best>  -> prepend quality -> pitchshift~ L/R
  to_env    <target> <ms> <target> <ms> ... -> line~ (obwiednia: fade in/hold/fade out, gate release)
  to_buf    read <path>                     -> buffer~ cueaudio 0 2
  to_wave   clear | clearcues | attrsClear | bufferchanged | addcue <i> <startMs> <endMs> <label URL-encoded>
            | cueattrs <i> <mode> <rev> <pitch> <fadeIn> <fadeOut>
            | cuepitches <i> <count> <p0> <p1> ...   # lista wariantów do badge
            | select <i> | active <i> | playhead <ms>
            (clearcues czyści regiony/atrybuty/selekcję bez resetowania zoomu i cache peaks;
             używane po dodaniu/scaleniu/usunięciu regionu — potem lecą addcue + cueattrs + cuepitches)
  to_status set <text>                      -> textedit na urządzeniu + send #0status do popupu
  to_insp   title <text> | name <text> | nameclear 1 | pitchmode <0|1> | pitchquality <0..3>
            | slotinfo <text> | variantinfo <text> | info <text>
            | mode|reverse|pitch|fadein|fadeout <value>
            -> route -> prepend set -> controlki (bez pętli zwrotnej);
               name -> pole nazwy na urządzeniu i w POP-OUT; title/info/slotinfo/variantinfo tylko POP-OUT;
               title -> `Cue n` / `No cue selected`;
               slotinfo -> odczyt `Variant k/M · pad · ±st · key` w panelu `Pitch pads`;
               variantinfo -> linia `Variant keys … · Pads …` w panelu `Pitch pads`;
               mode -> live.tab `Mode` na urządzeniu;
               pitchmode -> live.tab `Pitch alg` na urządzeniu;
               pitchquality -> live.menu `Quality` na urządzeniu;
               reverse -> live.toggle `Reverse` + podpis `Off`/`On` w `cuesampler_ui.js`;
               nameclear -> message clear -> pole nazwy (brak wyboru)
  to_state  <URL-encoded JSON>              -> pattr attrs_json -> pattrstorage store 1

live.dial Gain -> line~ (gain) + prepend ui_gain -> cuesampler_ui.js (odczyt `125%`)
live.thisdevice -> prepend outputvalue -> live.dial Gain (po wczytaniu procent z presetu)
line~ (env) ────────────────────┴─ *~ ── *~ (suma dry+wet) ── plugout~
groove~ L/R ─┬─ *~ dryline (Varispeed) ─┐
             └─ pitchshift~ L/R ─ *~ wetline (Pitchshift~) ─┴─ +~ -> *~ (env*gain)
pitch <factor> -> sig~ -> pitchshift~ L/R prawy inlet

POP-OUT -> message open -> pcontrol -> p cuepop   (okno pływające; zamykanie X okna)
POP-OUT dodatkowo -> send #0popsetup -> receive #0popsetup w popupie -> delay 60 -> thispatcher
          (window flags float grow zoom, window size 120 120 1120 780,  # = pop-bg 1000x660
           window exec, presentation 1, front)
          # brak loadbangu w popupie: nic nie startuje przy ładowaniu urządzenia
root -> popup:  send #0ui (do pop-bg: lista cue) / #0wave / #0status / #0insp -> receive w p cuepop
popup -> root:  send #0waveevents / #0drop
                # #0waveevents: slotstep / addpitch / removepitch / adjustpitch / keydown / keyup
```

Uwagi techniczne:

- Silnikiem głosu jest `groove~ cueaudio 2` (`loop 0`): float na lewym inletcie ustawia pozycję
  i startuje odtwarzanie; ujemny rate (`sig~`) gra wstecz. `line~` domyka obwiednię do 0
  dokładnie na granicy regionu, a tick node (40 ms) wysyła wtedy `stop` do `groove~`
  (odczyt po granicy jest już niemy, więc spóźnienie ticka nie jest słyszalne).
- Warianty w `computePlayback`: `triggerCue(idx, vel, { slotIndex })` liczy playback z
  `cuePitch(c, slotIndex)` (niezależnie od `c.pitches[0]`); w `Varispeed` wysokość zmienia
  rate/długość, w `Pitchshift~` tylko faktor `pitchshift~`. Edycja listy wariantów nie
  zmienia czasów regionów w WAV.
- `groove~` nie ma `stop`/`start` race jak `play~`: przy triggerze nie wysyłamy `stop`,
  tylko nową pozycję; `stop` wysyłany jest dopiero po zakończeniu (lub po release w Gate).
- Pitch shift: dwa mono `pitchshift~` (L/R) pracują równolegle z torem suchym `groove~`.
  `dryline`/`wetline` (`line~`) przełączają crossfade 5 ms przy triggerze na podstawie
  `to_dsp dry/wet`; dzięki temu zmiana `Pitch alg` w trakcie gry nie ucina ani nie
  zmienia aktualnie grającego głosu — nowy tryb działa od następnego zagrania. W trybie
  `Varispeed` `to_dsp pitch 1`, w `Pitchshift~` `to_dsp pitch <2^(pitch/12)>`, a `computePlayback`
  rozdziela `groove~` rate od faktora `pitchshift~` (czas trwania nie zależy od `Pitch`). Obiekty `pitchshift~` są dostępne w runtime Maxa dołączonym do Live 12.4.17
  (sprawdzone testem in-Live). Jakość ustawia `to_dsp quality <name>` → `prepend quality` →
  komunikat `quality <name>` do obu `pitchshift~` (`basic`/`good`/`better`/`best`);
  wybór `Pitch Quality` jest wyłącznie na urządzeniu (POP-OUT nie ma inspektora).
- `cueview.js` działa w silniku JS Maksa (bez `String.padStart` i nowszych API) — formatowanie
  czasu jest robione ręcznie, bez metod ES6+. Lista wariantów przychodzi osobnym komunikatem
  `cuepitches <i> <count> <p0> ...`; badge rysuje pełną listę (`P2: 0 +3 +5 +7`), gdy mieści
  się w regionie, inaczej skrót `P2 pads`, a przy zbyt wąskim regionie zostaje część wspólna
  (`Gate`, `Rev`). Regiony mają natywną paletę Live 12 (well `#0f0f0f`, pomarańczowe tinty,
  aktywny jaśniejszy, zaznaczenie srebrną ramką rysowaną nad wszystkimi regionami, playhead
  cyjanowy).
- `cuesampler_ui.js` (jsui tła) jest pierwszym boksem root i popup: `background 1`,
  `ignoreclick 1`, `border 0`, pełny rozmiar (480×168 / 1000×660). Wybór widoku działa po
  szerokości canvasa (`w > 700` = POP-OUT), bo argumenty jsui nie zawsze docierają. Warstwa
  rysuje tło, paski statusu, panele, podpisy (Ableton Sans Small / Bold), wartości
  `Reverse` (`Off`/`On`) i `Gain` (`%`) oraz listę cue w POP-OUT. `mgraphics.text_measure`
  jest wołane po `select_font_face` + `set_font_size`, a `text()` czyści ścieżkę `new_path()`
  przed `move_to`/`show_text`.
- Warianty (Pitch) i modyfikatory: `pitches` należy do regionu (max 12); pady regionów to
  zawsze `baseNote + indeks`. `assignNotesList` ustawia nuty regionów, a `buildVariantLayout`
  wyznacza `variantBase = base + 12 * max(1, ceil(N/12))` i mapę `byNote` (nuta → numer wariantu
  1..12, tylko dla nut ≤ 127). W node `heldModifiers` to stos `{ id, variant }` trzymanych
  klawiszy (MIDI: `m<nuta>`, numpad: `k<wariant>`); nowy pad czyta ostatni wpis (albo 1).
  Klawisze MIDI w bloku wariantów nigdy nie wywołują `triggerCue` ani nie kończą głosu —
  tylko dodają/usuwają wpis stosu. Numpad: kody ASCII z lewego outletu `[key]`/`[keyup]`
  (`49..57`, `48`=10, `46`=11, `43`=12). `key`/`keyup` w M4L działają tylko przy fokusie
  okna patchera (root po kliknięciu device'a, popup po kliknięciu okna POP-OUT).
  Edycja listy wariantów (`addPitchSlot`/`removePitchSlot`/`setPitchSlot`) przelicza nuty
  i wysyła `cuepitches` + listę cue + inspektora, ale nie zapisuje WAV (`scheduleStateSave`).
- Odczyt/zapis nazwy regionu: `rename <label>` w node normalizuje tekst (`normalizeCueLabel`),
  sprawdza unikalność (`renameRegion`), wysyła `to_wave addcue <i> ... <encoded label>` (bez
  `clearcues`, więc gra/zoom/aktywny cue zostają), a następnie `scheduleSave` zapisuje WAV i stan.
  `textedit` w Max wymaga `keymode 1` do emisji na Enter; `set`/`clear` nie emitują wyjścia,
  `bang` z przycisku `Set` wypycha bufor. `outputmode 1` + `route text` zdejmują prefiks `text`
  (gdyby wersja Max nie dodawała prefiksu, drugi outlet `route` przepuszcza wiadomość bez zmian).
  Wszystkie pola `textedit` mają `nosymquotes 1`, żeby nie pokazywać cudzysłowów wokół symboli
  ze spacjami. Lista cue w POP-OUT jest rysowana przez `pop-bg`, nie przez `textedit`.
- `node.script` i `jsui` ładują pliki JS przy tworzeniu device'a — po zmianie
  `cuesampler.js` / `cueview.js` / `cuesampler_ui.js` przeładuj device w Live.
- Patcher nie ma legacy top-level `parameters` (nadpisywało nazwy parametrów); parametry Live
  są definiowane wyłącznie przez `saved_attribute_attributes.valueOf` obiektów `live.*`.
  `parameter_longname` to krótka nazwa automatyzacji (`PARAM_SPECS`), a polskie podpowiedzi
  Info View mieszkają w `annotation_name` + `annotation` (walidowane przez build i
  `scripts/audit_amxd.py`).
- `pattr attrs_json` (@type symbol @thru 0 @autorestore 0) jest klientem `pattrstorage`
  i przechowuje pojedynczy, URL-zakodowany symbol JSON (bez spacji, bezpieczny dla pattr).
  `recall 1` przywraca wartość do `pattr`, a `bang` wypycha ją do node jako `state <symbol>`;
  niepoprawny lub obcy symbol jest po stronie node ignorowany.
- Atrybuty w starych plikach `.cues.json` (jeśli takie zostały na dysku) nie są już czytane
  ani nadpisywane — device ich nie używa.

## Testy w Live (Windows)

Oprócz testów headless (`test_cuesampler.js`) device ma test akceptacyjny w prawdziwym Live:
`tests/live/cuesampler-check.js`. Nagrywa audio z toru CueSamplera (Post FX) przez
AbletonOSC z forka harnessu (`https://github.com/gyerosaski/ableton-live-test-harness`,
`docs/windows.md`) i sprawdza Trigger/Gate, Fade In/Out, Reverse, Pitch +12,
`Pitch Alg` = 1 (`Pitchshift~`) z `Pitch Quality` = 3 (`Best`) (Pitch +12 bez skracania 1 s cue), edycję regionów
(split + usunięcie, split + scalenie), zmianę nazwy (normalizacja + zapis do WAV), wariant pitchu
2 przez trzymany klawisz `C#4` + pad `C3` (880 Hz, 0,5 s) oraz brak wariantu przy samym padzie
`C3` (440 Hz, 1 s), a także brak błędów w `Log.txt`.

- Dev build: `python devices\CueSampler\build_device.py --dev` → `CueSampler YYYY.MM.DD.N.amxd`
  obok JS (dodaje ukryte parametry Live `TestFixture`, `TestSelect`, `TestEdit` i hook UDP na 11002;
  release `CueSampler.amxd` pozostaje bez nich; dev buildy są w `.gitignore`). `TestEdit`
  (1 = split zaznaczonego, 2 = usuń zaznaczony, 3 = scal granicę, 4 = zmień nazwę na
  `Refren — żółć`, 5 = dodaj wariant pitchu i wybierz go, 6 = usuń wybrany wariant) ćwiczy
  edycję regionów i wariantów w testach in-Live na kopii fixture'a w
  `%TEMP%\cuesampler-dev-fixtures`.
- Fixture WAV: `tests/live/fixtures/` (`tones.wav`, `two-tones.wav`, `ramp.wav`), generator
  `make_fixtures.js`.
- Uruchomienie: `python tools\test_live.py CueSampler` (szczegóły i jednorazowa konfiguracja:
  `devices/CueSampler/tests/live/README.md`).
- Nieobjęte automatyzmem w testach in-Live: klikanie/dwukliki na waveformie, pola `textedit`
  nazwy i przyciski `Set`/`Set name`/POP-OUT/inspektor oraz zapis/odtworzenie projektu
  (`pattrstorage`) — wymagają automatyzacji GUI (macOS-only w harnessie). Numpad (`[key]`/`[keyup]`)
  zależy od fokusu okna Live/Max i nie jest testowany automatycznie — wymaga sprawdzenia ręcznego
  (kliknięcie device lub POP-OUT, NumLock, trzymanie cyfry + pad MIDI).
  Logika dodawania/dzielenia, scalania, usuwania, zmiany nazwy, wariantów pitchu
  (`variantBaseNote`, `buildVariantLayout`, `addPitchSlot`/`removePitchSlot`/`setPitchSlot`,
  `computePlayback`) oraz roundtrip WAV + stanu projektu są sprawdzane w testach headless
  (`test_cuesampler.js`); in-Live `TestEdit` sprawdza m.in. zapis nowej nazwy do WAV,
  wariant 2 przez klawisz `C#4` + pad `C3` (varispeed) oraz `pitchshift~` z `Pitch Alg` = 1.

## Przebudowa device'a

```powershell
# z root repo (wszystkie device'y)
python tools/build_all.py

# tylko CueSampler (z root repo)
python tools/build_all.py CueSampler

# albo bezpośrednio w folderze device'a
cd devices\CueSampler
python build_device.py

# testy logiki Node
node test_cuesampler.js
# lub z root repo:
python tools/test_all.py CueSampler

# dev build + test w działającym Live (Windows):
python build_device.py --dev
python ..\..\tools\test_live.py CueSampler
```

Generator zapisuje `CueSampler.amxd` (kontener `ampf` + `meta` + `ptch` z JSON-em patchera)
oraz `CueSampler.maxpat` (do otwarcia w Max 8 i debugowania) w folderze `devices/CueSampler/`,
sprawdza spójność patchline'ów w root i w popupie oraz waliduje logikę w `test_cuesampler.js`.
