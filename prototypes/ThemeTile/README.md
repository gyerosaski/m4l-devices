# ThemeTile — prototyp stylu „native-first + hybrydowy hero”

ThemeTile to **style tile**, nie docelowy efekt. Służy do sprawdzenia w Ableton Live
gramatyki UI, która ma zastąpić dotychczasowe ciemne, malowane w `jsui` interfejsy:

- natywne kontrolki `live.*` z **natywnymi etykietami, wartościami i jednostkami**
  (bez rysowania podpisów i liczb w tle),
- brak stałych kolorów na kontrolkach — zostają dynamiczne kolory motywu Live,
- jeden read-only „hero” rysowany w `v8ui`/`mgraphics`, który czyta kolory przez
  `max.getcolor("live_…")` w `paint()` i odświeża się po bangu z `live.colors`,
- polskie tytuły i opisy Info View (`annotation_name` + `annotation`) na każdej kontrolce,
- twarde 169 px wysokości i 600 px szerokości — bez pustych kolumn i bez dokumentacji w panelu.

![ThemeTile w ciemnym motywie Live](screenshots/dark.png)

![ThemeTile w jasnym motywie Live](screenshots/light.png)

![Info View po najechaniu na Cutoff](screenshots/infoview.png)

## Co zawiera prototyp

| Element | Realizacja |
|---|---|
| Hero | `v8ui`, 192 × 152 px, wykres odpowiedzi filtru: studiowany `Live` LCD (`live_lcd_bg`, `live_lcd_frame`, `live_lcd_control_fg`, `live_lcd_control_fg_alt`, `live_display_scale_text`, `live_spectrum_grid_lines`). |
| Diale | `live.dial`: `Cutoff` (20–8000 Hz, `parameter_type: 0` = Float, unitstyle 3 = Hz), `Reso` (0–100%), `Drive` (0–24 dB), `Mix` (0–100%). Bez `showname: 0`/`shownumber: 0`, bez kolorów. |
| Menu / toggle / tab | `Mode` (Lowpass/Highpass/Bandpass), `Sync` (toggle), `Shape` (Smooth/Triangle/Stepped), `Tone` (Warm/Bright, `live.tab`). Bez kolorów — domyślne dynamiczne style Live. |
| Podpisy | `live.comment` z `saved_attribute_attributes.textcolor.expression = "themecolor.live_control_fg"`; w jasnym motywie tekst staje się ciemny. |
| Audio | `plugin~` → `plugout~` (stereo pass-through), żeby prototyp ładował się jako Audio Effect. |

## Pliki

```
prototypes/ThemeTile/
├── build_theme_tile.py      # generator .amxd/.maxpat + walidacja + --install
├── theme_tile_hero.js       # v8ui: paint(), max.getcolor(), reakcja na kontrolki
├── ThemeTile.amxd           # produkt buildu
├── ThemeTile.maxpat         # ten sam patcher do otwarcia w Max
├── screenshots/
│   ├── dark.png
│   ├── light.png
│   └── infoview.png
└── README.md
```

## Build i instalacja

```powershell
# sam build (pisze ThemeTile.amxd/.maxpat obok skryptu)
python prototypes\ThemeTile\build_theme_tile.py

# build + instalacja w User Library
python prototypes\ThemeTile\build_theme_tile.py --install

# tylko skopiowanie istniejącego buildu i JS
python prototypes\ThemeTile\build_theme_tile.py --install-only
```

Instalacja trafia do:

```
Documents\Ableton\User Library\Presets\Audio Effects\Max Audio Effect\ThemeTile\
  ThemeTile.amxd
  theme_tile_hero.js
```

Po edycji `theme_tile_hero.js` lub patchera usuń stary egzemplarz z toru i wstaw
nowy (albo odśwież wyszukiwanie w przeglądarce Live). `autowatch = 0` jest celowe —
patrz `references/hero-v8ui.md` w skillu.

## Co zweryfikowano w Live (12.4.17, Windows)

- Ładowanie z User Library: `MxDeviceAudioEffect`, 9 parametrów (`Device On` + 8).
- Domyślne wartości: `Cutoff 1200 Hz`, `Reso 35 %`, `Drive 6.0 dB`, `Mix 100 %`,
  `Mode 0`, `Sync 1`, `Shape 0`, `Tone 0`.
- **Motyw ciemny → jasny → ciemny** (`Default` ↔ `Classic Medium Light`):
  natywne kontrolki, podpisy `live.comment` i hero zmieniają kolory bez przeładowania
  device'u. Hero pozostaje ciemną studnią LCD w obu motywach.
- **Prawdziwy klik** w `Sync` zmienia parametr `1 → 0` (`mouse_event` po współrzędnych
  okna, odczyt przez LOM/OSC).
- **Hover** nad `Cutoff`: Info View pokazuje pogrubiony tytuł „Częstotliwość odcięcia”
  i zawinięty polski opis.
- **Reakcja hero**: `Cutoff 320`, `Reso 82`, `Mode Highpass`, `Tone Bright`,
  `Shape Stepped` → wykres i nagłówek „Highpass · Bright” zmieniają się razem z
  kontrolkami; po teście przywrócono wartości domyślne.
- **Max Console**: brak nowych komunikatów po załadowaniu (pusty `max-log`).
- **Pułapka parametrów**: początkowa wersja miała `parameter_type: 1` przy zakresie
  20–8000. Live potraktował to jako Int i obciął maksimum do **275 Hz** (20 + 255).
  Poprawnie: `parameter_type: 0` (Float) dla zakresów szerszych niż 256 kroków.

## Czego prototyp nie robi

- Nie przetwarza audio (pass-through) — to nie jest efekt użytkowy.
- Nie ma jeszcze pełnego edytora ani integracji Push.
- Nie jest zamrożony (frozen) — podlega tym samym zasadom dystrybucji co device'y
  z `devices/` dopiero po zaakceptowaniu kierunku.
