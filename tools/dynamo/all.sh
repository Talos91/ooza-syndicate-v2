# all.sh <work dir>: the whole chain (about a minute)
cd "$(dirname "$0")"; W=$1; G=../..; BL="/c/Program Files/Blender Foundation/Blender 5.2/blender.exe"
python shape.py $G $W && "$BL" --factory-startup -b -P bake.py -- $W 1024 "$(cd $G && pwd -W)/assets/family/family_paint.png" 2>&1 | grep -E "BAKED|Error|line " ; python sheet.py $W $G/assets/dynamo/dynamo_paint.png && python build.py $W "$(cd $G && pwd -W)" | grep BUILT
