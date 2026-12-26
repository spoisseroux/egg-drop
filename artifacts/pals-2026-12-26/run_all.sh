#!/bin/bash
# Build and render pals, at most 4 Blender processes at once. Usage: bash artifacts/pals-2026-12-26/run_all.sh [species...]
cd "$(dirname "$0")/../.."
B="/c/Users/skunk/AppData/Local/Programs/Blender Foundation/Blender 5.2 LTS/blender.exe"
PALS="${@:-puppy kitten fox fawn axolotl dragon}"
one() {
  "$B" -b assets/art-source/pets/pet-bear-v2-cute.blend --python assets/art-source/pets/build_pals.py -- $1 2>&1 | grep -E "NOT_OK|SAVED|Error|Traceback|File \"|assert" | cut -c1-600
  "$B" -b assets/art-source/pets/pet-$1.blend --python artifacts/pals-2026-12-26/render_pal.py 2>&1 | grep -E "RENDERED|Error|Traceback|File \""
}
n=0
for s in $PALS; do one $s & n=$((n+1)); if [ $((n % 4)) -eq 0 ]; then wait; fi; done
wait
