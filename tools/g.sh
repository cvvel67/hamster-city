#!/usr/bin/env bash
# Helper: run Godot off-screen. usage: tools/g.sh view <args> | import | game <args>
G="${GODOT:-$(command -v godot || ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/Godot_v4*_console.exe 2>/dev/null | head -1)}"
cd "$(dirname "$0")/.."
LIMIT="${LIMIT:-55}"
case "$1" in
  view) shift; "$G" --path . --resolution 64x64 --position -3000,-3000 -s tests/visual/viewer.gd -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  ham) shift; "$G" --path . --resolution 64x64 --position -3000,-3000 -s tests/visual/hamsters.gd -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  gear) shift; "$G" --path . --resolution 64x64 --position -3000,-3000 -s tests/visual/gear.gd -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  guests) shift; "$G" --path . --resolution 64x64 --position -3000,-3000 -s tests/visual/guests.gd -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  lods) shift; "$G" --path . --resolution 64x64 --position -3000,-3000 -s tests/visual/lods.gd -- "$@" 2>&1 | grep -E "lods" ;;
  shot) shift; "$G" --path . --resolution 64x64 --position -3000,-3000 res://tests/visual/shot.tscn -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  town) shift; timeout "$LIMIT" "$G" --path . --resolution 64x64 --position -3000,-3000 res://tests/visual/town.tscn -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  moments) shift; timeout "$LIMIT" "$G" --path . --resolution 64x64 --position -3000,-3000 res://tests/visual/moments.tscn -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  feast) shift; timeout "$LIMIT" "$G" --path . --resolution 64x64 --position -3000,-3000 res://tests/visual/feast.tscn -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  toys) shift; timeout "$LIMIT" "$G" --path . --resolution 64x64 --position -3000,-3000 res://tests/visual/toys.tscn -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  ui) shift; timeout "$LIMIT" "$G" --path . --resolution 64x64 --position -3000,-3000 res://tests/visual/ui_shot.tscn -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  suite) shift; timeout "$LIMIT" "$G" --headless --path . res://tests/suite.tscn -- "$@" 2>&1 | grep -E "FAIL|SUITE|INFO|ERROR|  stock|res://" | grep -v "Unreferenced\|RID alloc\|PagedAlloc" ;;
  reopen)
    run() { timeout 25 "$G" --headless --path . res://tests/reopen.tscn -- "$1" 2>&1 | grep -E "PASS|FAIL|INFO|DONE|SCRIPT|at: "; }
    run found; run again; run away
    "$G" --headless --path . res://tests/reopen.tscn -- crash > shots/crash.txt 2>&1 &
    P=$!
    for i in $(seq 60); do grep -q "READY TO BE KILLED" shots/crash.txt && break; sleep 0.25; done
    kill -9 $P 2>/dev/null; wait $P 2>/dev/null; echo "killed in the middle of play"
    run after ;;
  play) shift; H="--headless"; case " $* " in *" shots=1 "*) H="--resolution 540x1140 --position -3000,-3000" ;; esac; timeout "$LIMIT" "$G" $H --path . res://tests/play.tscn -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  icons) shift; timeout "$LIMIT" "$G" --path . --disable-vsync --resolution 64x64 --position -3000,-3000 res://tools/godot/render_icons.tscn -- "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  appicon) timeout "$LIMIT" "$G" --path . --resolution 64x64 --position -3000,-3000 res://tools/godot/render_app_icon.tscn 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" && python tools/python/make_app_icon.py ;;
  import) "$G" --headless --path . --import 2>&1 | grep -E 'ERROR|WARN|rror:|at:' | grep -v 'main.tscn' | head -40 ;;
  check) O="$(timeout "$LIMIT" "$G" --headless --path . res://tests/compile_check.tscn 2>&1 | grep -E "Parse Error|Compile Error|SCRIPT|at: GDScript|BAD|COMPILE" | head -30)"; echo "$O"; [[ "$O" == *"COMPILE OK"* ]] ;;
  test) shift; timeout "$LIMIT" "$G" --headless --path . "$@" 2>&1 | grep -vE "^(Godot Engine|Vulkan|$)" ;;
  *) "$G" --path . "$@" ;;
esac
