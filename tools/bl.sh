#!/usr/bin/env bash
# usage: tools/bl.sh <model|group> ...   build models into assets/models
cd "$(dirname "$0")/.."
"/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --factory-startup --python tools/blender/build.py -- assets/models "$@" 2>&1 | grep -E 'BUILT|FAILED|DONE|Error|error|File|line|NAMES|GROUPS|^ '
