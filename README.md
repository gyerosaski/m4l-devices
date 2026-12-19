# CuePlayer — Max for Live device

Device Max for Live (instrument) do grania semantycznymi cue pointami zapisanymi
w WAV w standardowych chunkach `cue ` + `LIST(adtl)` (`labl` + `ltxt`).
Czyta markery bezpośrednio z pliku (bez sidecara), pokazuje waveform z regionami
i pozwala grać regiony padami MIDI lub kliknięciem, przesuwać granice regionów
(ze zapisem do WAV) i przybliżać waveform jak w Samplerze Abletona.

## Pliki

```
CuePlayer.amxd      # device Max for Live (instrument)
CuePlayer.maxpat    # ten sam patcher do otwarcia w Max (debug)
cueplayer.js        # Node for Max: parser cue chunków, playback, zapis WAV, transport
cueview.js          # jsui/mgraphics: waveform + regiony + playhead + zoom + drag
build_device.py     # generuje CuePlayer.amxd / CuePlayer.maxpat z kodu (Python 3)
```

Wymagania: Ableton Live 12 Suite (Max for Live + Node for Max, dołączone do Suite).
`CuePlayer.amxd`, `cueplayer.js` i `cueview.js` muszą leżeć w tym samym folderze.

## Instalacja i użycie

1. W Live: **Places → Add Folder** i wskaż folder z repo (`D:\repozytoria\m4l`).
2. Przeciągnij `CuePlayer.amxd` na ścieżkę **MIDI** (to instrument).
3. Przeciągnij WAV z markerami (`cue ` + `LIST(adtl)`) na pole **dropfile** w urządzeniu
   (albo z przeglądarki Live). Device parsuje chunki, ładuje audio do `buffer~ cueaudio 0 2`
   i pokazuje listę cue.
4. Grasz nutami: **C3 = cue 1, C#3 = cue 2, D3 = cue 3, ...** (base note 60, kolejne półtony).
   Każdy pad gra od początku cue do końca sekcji (`ltxt` / następny cue / koniec pliku).

Cue pointy do WAV tworzy towarzyszące narzędzie `wavcues.py`
(`D:\projekty audio\_tools\wavcues`): `prompt` → LLM → `apply`.

## Zachowanie

- **Klik w region** na waveformie odtwarza ten cue (to samo co pad MIDI).
- **Przeciąganie krawędzi regionu** przesuwa marker: wspólna granica dwóch cue przesuwa
  oba (`A.end` i `B.start`), krawędź przy luce tylko jeden cue; minimalna długość regionu
  100 ms. Po puszczeniu device zapisuje nowe `cue ` + `LIST(adtl)` do WAV (atomowo, bez
  plików `.orig.wav`), aktualizuje sidecar `.cues.json`, odświeża listę i ustawia status
  `saved`. Kliknięcie krawędzi bez ruchu odtwarza region po prawej stronie.
- **Kursor** nad krawędzią zmienia się na `<->` (`setcursor(8)`), poza krawędzią strzałka.
- **Ctrl + kółko** zoomuje waveform wokół kursora (krok ×1,25, do 60 ms widoku);
  **kółko bez Ctrl** panoramuje w poziomie, gdy przyzoomowane; w rogu widać znacznik
  `start - end  x<zoom>`.
- **Stop w Abletonie** zatrzymuje odtwarzanie cue: `plugsync~` → `change` → `transport 0`
  (transport play → stop) oraz `midiin` → `midiparse` → `route 123` → `cc123`
  (CC123 All Notes Off, także gdy Stop jest wciskany przy zatrzymanym transporcie).
- **Play w Abletonie** nie startuje cue.
- Wszystkie regiony są widoczne na waveformie zawsze (także bez odtwarzania), aktywny
  jest jaśniejszy, playhead to żółta linia; brak siatki/linijki/ticków.

## Komunikaty (patch)

```
dropfile -> prepend parse -> node.script cueplayer.js @autostart 1
notein -> pack i i -> prepend note -> node.script
obj-wave (jsui cueview.js) -> node.script           # click <i>, moved <i> <startMs> <endMs>
plugsync~ -> change -> prepend transport -> node.script   # transport 0/1
midiin -> midiparse -> route 123 -> prepend cc123 -> node.script
node.script -> route to_ui to_play to_buf to_wave to_status
  to_buf   read <path>                     -> buffer~ cueaudio 0 2
  to_play  stop | start <startMs> <endMs>  -> play~ cueaudio 2 -> plugout~
  to_wave  clear | bufferchanged | addcue <i> <startMs> <endMs> <label> | active <i> | playhead <ms>
  to_ui    clear | append <line>           -> textedit (lista cue)
  to_status set <text>                     -> textedit (pozycja / status)
```

Uwagi techniczne:

- `play~` gubi `start` wysłany w krótkim odstępie po `stop` (quirk Maxa), dlatego
  przełączanie cue nie wysyła `stop` przed `start`, a timer nie wysyła `stop` na końcu
  sekcji (`play~` zatrzymuje się sam w `endMs`).
- `node.script` i `jsui` ładują pliki JS przy tworzeniu device'a — po zmianie
  `cueplayer.js` / `cueview.js` przeładuj device w Live.

## Przebudowa device'a

```powershell
python build_device.py
```

Generator zapisuje `CuePlayer.amxd` (kontener `ampf` + `meta` + `ptch` z JSON-em patchera)
oraz `CuePlayer.maxpat` (do otwarcia w Max 8 i debugowania).
