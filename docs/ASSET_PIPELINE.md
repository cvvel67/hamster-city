# Potok zasobów

Wszystko, co widać i słychać, powstaje z kodu w `tools/`. W repozytorium nie ma pobranych modeli, czcionek ani dźwięków.

| Co | Źródło | Polecenie | Wynik |
|---|---|---|---|
| Modele 3D (budynki, chomik, rośliny, towary, ozdoby) | `tools/blender/models/*.py`, biblioteka `hc/geo.py`, `hc/kit.py` | `blender -b --factory-startup --python tools/blender/build.py -- assets/models <nazwa, grupa lub all>` | `assets/models/*.glb` |
| Mapa ogrodu, teren, klify, woda | `tools/blender/mapgen.py` | `blender -b --factory-startup --python tools/blender/mapgen.py` | `assets/world/*`, `data/map.json`, `data/scenery.json` |
| Miejsca pracy przy budynkach | `tools/python/make_spots.py` (rzuca promienie w stronę kamery) | `python tools/python/make_spots.py` (~45 s) | `data/spots.json` |
| Ikony budynków, towarów, skarbów | `tools/godot/render_icons.gd` renderuje modele i składa atlasy | `tools/g.sh icons` | `assets/icons/*.png`, `data/icons.json` |
| Krój pisma „Pestka” + symbole | `tools/python/make_font.py` | `python tools/python/make_font.py` | `assets/fonts/*.ttf` |
| Muzyka i efekty | `tools/python/synth.py`, `make_audio.py` | `python tools/python/make_audio.py [nazwa …]` (~24 s) | `assets/audio/**/*.ogg` |

## Konwencje modeli
- 1 jednostka = 1 pole; środek modelu w środku pola; przód w stronę +Z.
- Budynek = plik `.glb` z siatkami `t1`, `t2`, `t3`. Wspólny materiał świata; kolor w wierzchołkach.
- UV1/UV2/kolor niosą dane shadera: połysk, świecenie w nocy, kołysanie i ruch części (`.anim(...)`), dlatego całe miasto rysuje się jednym materiałem.
- Poziomy szczegółów robi importer Godota; próg w pikselach zależy od jakości (`main.gd::_apply_quality`).

## Goście
`tools/blender/models/guests.py`: ciało, `_e` (oczy, środek na wysokości oczu), `_l`/`_r` (ręce zawieszone w barkach), `_camp` (obozowisko). Wysokości i chód opisuje `look` w `data/guests.json`. Podgląd: `tools/g.sh guests who=jez camp=1 face=20`, w mieście: `tools/g.sh ui shots="guest:jez guest:jez:talk guest:jez2:pick:0"`. Głosy: `v_<id>` w `make_audio.py`, portrety: `tools/g.sh icons only=guest_jez`.

## Stroje i sierści
Element stroju = część w `tools/blender/models/gear.py` (`part`, a `tinted` przyjmuje kolor ubrania), wpis w `data/wear.json`, nazwa w `data/text/people.json`, ikona `tools/g.sh icons only=wear_<id>` → `python tools/python/make_atlas.py` (trzeci atlas, `assets/icons/wear.png`) → `import`. Sierść = funkcja w `assets/shaders/fur.gdshaderinc` i wpis w `data/coats.json` (kolejność w pliku = numer w shaderze). Podgląd: `tools/g.sh ham furs=14,2+27 kid=1 wear=scarf`, w mieście `tools/g.sh town pals="ride tail side hug pose"`, w interfejsie `tools/g.sh ui shots="wardrobe:2 wardrobe:2:crown kid kid:grow rare:star"`.

## Wielkie budowle i bramy
`tools/blender/models/works.py` (węzły części ruchomych pod własnymi nazwami, np. `deck`, `horse`, `scope`), `gates.py` (pięć bram w trzech etapach, `SPAN` pilnuje wolnego pola pośrodku, `emblems` to herby). Tor liczy `tools/python/make_railway.py` → `data/railway.json`, gwiazdozbiory `make_stars.py`. Ikony tych rzeczy mają własny atlas `assets/icons/works.png` (256 px). Podgląd: `tools/g.sh town stage=late at=railway dist=17`, `at=gate:polana`, w interfejsie `tools/g.sh ui shots="district:polana district:staw:none gate:staw:trade dyes:polana"`.

## Nakręcanki i pomniki
`tools/blender/models/toys.py`: korpus, ruchome części `_a`, `_b` i podstawa `_base`; miejsca zawieszenia, krok i wysokość opisuje `look` w `data/toys.json`. Ikony `tools/g.sh icons only=tin_mouse`. Pomnik to pusty cokół (`deco.py`), a figurę odlewa `StatueLayer` z modelu chomika i `assets/shaders/statue.gdshader`; ikonę składa osobne zadanie `_monument` w `render_icons.gd`. Podgląd: `tools/g.sh toys`, w mieście `tools/g.sh town at=toy:mouse`, `at=statue:0`, w interfejsie `tools/g.sh ui shots="toy:duck statue:1:read"`.

## Dodanie budynku
1. Funkcja z dekoratorem `@model('nazwa', 'grupa')` zwracająca trzy wyglądy. 2. Wpis w `data/buildings.json` i nazwy w `data/text/names.json`. 3. `build.py`, `tools/g.sh import`, `make_spots.py`, `tools/g.sh icons`. 4. `tools/g.sh check`, zestawy `rules` i `texts`.
