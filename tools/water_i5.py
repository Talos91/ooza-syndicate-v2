"""Astra's water behind the ARMIES porthole (interface round 13) into the game: water_i5.py <folder with water-vex.png ...>
Each 1254 square painting -> assets/ui/hud_i5/water-<army>.jpg, 512 px (the window is 464 px at 3 px per pt). ArmiesI5 uses them as soon as they are there."""
import os, sys
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "ui", "hud_i5")
bad = 0
for army in ("vex", "null", "bloom", "ember", "aegis"):
    src = os.path.join(sys.argv[1], "water-%s.png" % army)
    if not os.path.exists(src):
        print("FAIL  missing", src); bad += 1; continue
    im = Image.open(src).convert("RGB")
    if im.width != im.height or im.width < 512:
        print("FAIL  %s is %d x %d, not a square of 512 or more" % (src, *im.size)); bad += 1; continue
    to = os.path.join(OUT, "water-%s.jpg" % army)
    im.resize((512, 512), Image.LANCZOS).save(to, quality=92, subsampling=0)
    print("ok   ", to, os.path.getsize(to) // 1024, "KB")
sys.exit(1 if bad else 0)
