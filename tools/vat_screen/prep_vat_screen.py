"""VAT SCREEN art (0.30.5): the locked round 9 full-a faces (Daniele 12-01) + round 8 digits / symbols -> res://assets/art/vat_screen/.

Derivatives only (the deliveries stay as delivered): every layer is scaled to HALF size (the 616 x 400 glass -> 308 x 200, plenty
for a screen that is ~16-24 pt tall on a phone), cropped to its ink and written with its offset in layers.json, so a match loads
two factions' faces at a few KB each. Run from the game folder:  python tools/vat_screen/prep_vat_screen.py
"""
import json, os, sys
from PIL import Image

ROOT = os.environ.get("OOZE_ROOT", "C:/Users/itisf/projects/Ooze Syndicate")
STY = ROOT + "/References/Art direction 2026-11 - style moods/"
FULLA = STY + "deliveries-round9-style/full-a/"
R8 = STY + "deliveries-round8/"
OUT = "assets/art/vat_screen/"
K = 0.5
AIS = ["vex", "ember", "aegis", "bloom", "null"]
FACE = ["eyes_open", "eyes_happy", "eyes_worried", "eyes_angry", "eyes_x", "eyes_closed", "eyes_dizzy", "eyes_wide",
        "mouth_neutral", "mouth_smile_big", "mouth_wavy", "mouth_determined", "mouth_frown_big", "mouth_yawn", "mouth_o"]
BANNERS = ["CAPTURED", "UNDER_ATTACK", "UPGRADE", "FULL"]
FX = ["fx_upgrade", "fx_relay_ready", "fx_siren", "fx_shield", "fx_fire", "fx_slow", "fx_anchor", "fx_swirl", "fx_skull",
      "fx_crown", "fx_confetti"]
DIGITS = [str(i) for i in range(10)] + ["minus", "plus", "question"]

boxes = {}


def half(im):
    return im.resize((max(1, round(im.width * K)), max(1, round(im.height * K))), Image.LANCZOS)


def put(src, name, crop=True):
    im = half(Image.open(src).convert("RGBA"))
    off = [0, 0, im.width, im.height]
    if crop:
        bb = im.getchannel("A").point(lambda a: 255 if a > 2 else 0).getbbox()
        if bb is None:
            bb = (0, 0, 1, 1)
        bb = (max(bb[0] - 1, 0), max(bb[1] - 1, 0), min(bb[2] + 1, im.width), min(bb[3] + 1, im.height))
        im = im.crop(bb)
        off = [bb[0], bb[1], bb[2] - bb[0], bb[3] - bb[1]]
    os.makedirs(os.path.dirname(OUT + name), exist_ok=True)
    im.save(OUT + name + ".png", optimize=True)
    boxes[name] = off


def main():
    put(FULLA + "glass.png", "glass", crop=False)
    for ai in AIS:
        for f in FACE:
            put(FULLA + ai + "/" + f + ".png", ai + "/" + f)
    for b in BANNERS:
        put(FULLA + "shared/banner_" + b + ".png", "shared/banner_" + b)
    for fx in FX:
        put(R8 + "shared/" + fx + ".png", "shared/" + fx)
    for d in DIGITS:                                   # white digits, same for every AI (round 8); the ? from fix-1
        src = (R8 + "fix-1/vex/digit_question.png") if d == "question" else (R8 + "vex/digit_" + d + ".png")
        put(src, "digits/" + d, crop=False)
    json.dump({"canvas": [308, 200], "k": K, "boxes": boxes,
               "source": "round 9 full-a (locked 2026-12-01) + round 8 digits/fx; tools/vat_screen/prep_vat_screen.py"},
              open(OUT + "layers.json", "w"), indent=1, sort_keys=True)
    tot = sum(os.path.getsize(os.path.join(dp, f)) for dp, _, fs in os.walk(OUT) for f in fs)
    print("VAT_SCREEN layers %d, %d bytes" % (len(boxes), tot))


if __name__ == "__main__":
    main()
