# all.sh <models dir> <work dir> [size]: check -> layout -> uv + open-ness (background Blender) -> paint -> game copies
set -e; cd "$(dirname "$0")"; D="$1"; W="$2"; S=${3:-2048}; mkdir -p "$W"; python check.py "$D" > "$W/check.txt" || true; grep -A40 "^FAULTS" "$W/check.txt"
python layout.py "$D" "$W" -v > "$W/layout.txt"; head -1 "$W/layout.txt"
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" --factory-startup -b -P uv_ao.py -- "$W" $S 2>&1 | grep -E "UV_AO|Error|error|line" || true
python paint.py "$W" $S && mkdir -p ../../assets/family && cp "$W/family_paint.png" copper_master.png && python metal.py copper_master.png "$W" && cp "$W/family_paint_B3.png" ../../assets/family/family_paint.png && cp "$W/family_paint_B2.png" ../../assets/family/family_paint_b2.png && python build.py "$D" "$W" "$(cd ../.. && pwd -W)"
