#!/usr/bin/env bash
# Forge loop: emit every voxel asset family, run every gate, optionally capture a sheet.
# usage: forge.sh <repo-path> [capture]
set -uo pipefail
REPO="${1:?usage: forge.sh <repo-path> [capture]}"
cd "$REPO" || exit 1
fail=0
step() { echo "== $1"; }
step emit characters
python3 tools/make_character_jsons.py | tail -2 || fail=1
step emit anims
python3 tools/make_anims.py >/dev/null && echo "anims ok" || fail=1
step emit accessories
python3 tools/make_accessories.py >/dev/null && echo "accessories ok" || fail=1
step emit buildings
python3 tools/make_buildings.py | tail -3 || fail=1
step emit tiles
python3 tools/make_tiles.py | tail -3 || fail=1
step gates
python3 tools/check_character.py Assets/Resources/characters/*.json || fail=1
python3 tools/check_joint_gaps.py || fail=1
python3 tools/check_anim.py || fail=1
python3 tools/check_accessories.py || fail=1
python3 tools/check_building.py Assets/Resources/buildings/*.json || fail=1
python3 tools/check_tile.py Assets/Resources/tiles/*.json || fail=1
python3 tools/check_tile.py --map Assets/Resources/maps/*.json || fail=1
for f in Assets/Scripts/Characters/*.cs; do python3 tools/balance_check.py "$f" || fail=1; done
python3 validate_scene.py | tail -1 | grep -q "ALL CHECKS PASSED" || fail=1
if [ "${2:-}" = "capture" ]; then
  step capture
  /tmp/boot_unity.sh || fail=1
  sleep 30
  DISPLAY=:99 xdotool mousemove 123 63 click 1
  sleep 45
  S=$(ls -t Captures/ 2>/dev/null | head -1)
  if [ -n "$S" ]; then
    ffmpeg -loglevel error -start_number 1 -i "Captures/$S/frame_%04d.png" \
      -vf "scale=480:270,tile=4x4" -frames:v 1 -y /tmp/forge_sheet.png
    echo "sheet: /tmp/forge_sheet.png  session: $S"
    grep -c "error CS" capture.log | sed 's/^/compile errors: /'
  else
    echo "no capture session found"
  fi
fi
if [ "$fail" = 0 ]; then echo FORGE OK; else echo FORGE FAILED; exit 1; fi
