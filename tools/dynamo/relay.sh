# relay.sh <family work dir> <relay work dir>: the relay parts and their own painted sheet (about a minute)
cd "$(dirname "$0")"; G=../..; R="$(cd $G && pwd -W)"; BL="/c/Program Files/Blender Foundation/Blender 5.2/blender.exe"
python relay_shape.py $G $1 $2 && "$BL" --factory-startup -b -P bake.py -- $2 1024 "$R/assets/family/family_paint.png" 2>&1 | grep -E "BAKED|Error|line " ; python sheet.py $2 $G/assets/dynamo/dynamo_relay_paint.png && python sheet.py $2 $G/assets/dynamo/dynamo_relay_paint_lean.png $2/paint_lean.npy && python relay_build.py $G $1 $2 | grep BUILT
