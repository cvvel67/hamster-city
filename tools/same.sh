#!/usr/bin/env bash
# The same views painted by the phone renderer and by the browser renderer, compared patch by patch.
cd "$(dirname "$0")/.."
source <(grep '^G=' tools/g.sh)
V=(hud map district:polana building:town_hall star:3 ride:1 cam:42:37:16 weather:rain)
o="stage=late size=1080x2280 cols=4 scale=0.3 time=0.45"
shot() { timeout 100 "$G" --path . $1 --resolution 64x64 --position -3000,-3000 res://tests/visual/ui_shot.tscn -- $o shots="${V[*]}" out=$2 > ${2%.png}.txt 2>&1; }
shot "" shots/same_phone.png & shot "--rendering-method gl_compatibility" shots/same_browser.png & wait
PYTHONIOENCODING=utf-8 python tools/python/same.py shots/same_phone.png shots/same_browser.png 4 "${V[@]}"
