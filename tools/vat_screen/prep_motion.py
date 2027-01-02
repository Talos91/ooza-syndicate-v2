"""VAT SCREEN MOTION art (0.38.0): Astra's approved layers (rounds 2 and 3, 616 x 428) + the moments' times -> res://assets/art/vat_screen/motion/.

Derivatives only. Every layer is halved (308 x 214 = 2 x the screen), its colour is pulled out past the edge (no dark dotted line round the
goo), then it is cropped to its ink; motion.json holds the boxes and the times (one place for every number of the moments).
Run from the game folder:  python tools/vat_screen/prep_motion.py      then import the project once.
"""
import json, os
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.environ.get("OOZE_ROOT", "C:/Users/itisf/projects/Ooze Syndicate")
P = ROOT + "/Docs/Game Design/Ooze Syndicate 2.0/05 Handoff/handoffs/vat-screen-motion-0102/"
DIG = "assets/art/vat_screen/digits/"
OUT = "assets/art/vat_screen/motion/"
USE = {"captured": "captured", "hit": "hit", "arrive-A": "arrive", "sent-A": "sent", "upgraded-A": "upgraded", "full": "full", "idle": "idle"}
R2 = ["goo_flood", "goo_splat", "goo_drop", "goo_blob", "bubble", "fangs_far", "fangs_near", "puff", "bronze_wheel", "bronze_corners"]
R3 = ["rocket", "rocket_flame", "hazard_frame", "shield", "shield_empty", "goo_lip", "goo_run"]
# the two middle goo runs ended above the glass / behind the lip (the round 3 check): lower at their three middle keys
LOWER = {-118.0: 56.0, 146.0: 32.0}
IMPORT = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://%s"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nmipmaps/limit=-1\nprocess/fix_alpha_border=true\n'


def bleed(im):
    """the colour of the solid paint carried out under the soft edge"""
    a = np.asarray(im).astype(np.float32)
    rgb, al = a[..., :3].copy(), a[..., 3]
    known = al > 200
    for _ in range(6):
        w = np.zeros(al.shape, np.float32)
        s = np.zeros(rgb.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            k = np.roll(known, (dy, dx), (0, 1))
            w += k
            s += np.roll(rgb, (dy, dx), (0, 1)) * k[..., None]
        new = ~known & (w > 0)
        rgb[new] = s[new] / w[new][:, None]
        known |= new
    return Image.fromarray(np.dstack([rgb, al]).clip(0, 255).astype("uint8"), "RGBA")


def halve(im):
    """half size without dark fringes (premultiplied)"""
    a = np.asarray(im).astype(np.float32)
    al = a[..., 3:] / 255
    p = np.dstack([a[..., :3] * al, a[..., 3]])
    h = np.dstack([np.asarray(Image.fromarray(p[..., i]).resize((im.width // 2, im.height // 2), Image.BOX)) for i in range(4)])
    k = np.maximum(h[..., 3:] / 255, 1e-4)
    return Image.fromarray(np.dstack([h[..., :3] / k, h[..., 3]]).clip(0, 255).astype("uint8"), "RGBA")


boxes = {}


def save(im, name, crop=True):
    box = [0, 0, im.width, im.height]
    if crop:
        b = im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox() or (0, 0, 1, 1)
        b = (max(b[0] - 1, 0), max(b[1] - 1, 0), min(b[2] + 1, im.width), min(b[3] + 1, im.height))
        im = im.crop(b)
        box = [b[0] * 2, b[1] * 2, (b[2] - b[0]) * 2, (b[3] - b[1]) * 2]
    im.save(OUT + name + ".png", optimize=True)
    if not os.path.exists(OUT + name + ".png.import"):
        open(OUT + name + ".png.import", "w", newline="\n").write(IMPORT % (OUT + name + ".png"))
    boxes[name] = box                                    # in the 616 x 428 canvas


os.makedirs(OUT, exist_ok=True)
for rnd, names in (("round-2", R2), ("round-3", R3)):
    for n in names:
        im = Image.open(P + "output/" + rnd + "/" + n + ".png").convert("RGBA")
        save(halve(im if n == "hazard_frame" else bleed(im)), n)
        save(halve(Image.open(P + "output/" + rnd + "/" + n + "_light.png").convert("RGBA")), n + "_light")
        if n == "rocket":                                # its soft dark edge in front of the goo
            a = im.getchannel("A").filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(3)).point(lambda v: int(v * .85))
            d = Image.new("RGBA", im.size, (255, 255, 255, 0))
            d.putalpha(a)
            save(halve(d), "rocket_shade")
# the digits' dark edge, baked (the sketch drew the number six more times): the cell grown by 12 px on each side
for d in [str(i) for i in range(10)] + ["minus", "plus", "question"]:
    a = Image.open(DIG + d + ".png").convert("RGBA").getchannel("A")
    b = Image.new("L", (a.width + 24, a.height + 24))
    b.paste(a, (12, 12))
    b = b.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(.7)).point(lambda v: int(v * .85))
    o = Image.new("RGBA", b.size, (255, 255, 255, 0))
    o.putalpha(b)
    save(o.resize((o.width // 2, o.height // 2), Image.LANCZOS), "digit_" + d, False)

src = json.load(open(P + "round-3/motion.json"))["moments"]
moments = {}
for old, new in USE.items():
    m = src[old]
    for l in m["layers"]:
        if l["tex"] == "goo_run":
            for k in l["keys"][1:4]:
                k[2] += LOWER.get(float(k[1]), 0.0)
    moments[new] = {k: m[k] for k in ("dur", "col", "layers", "number")}
note = ("Written by tools/vat_screen/prep_motion.py. 616 x 428 canvas, 4 px = 1 screen px. Layer key = [s, dx, dy, scale x, scale y, turn deg, alpha] about the canvas "
        "centre; number key = [s, scale x, scale y, dy, dark 0..1] about its foot. z: back = behind the frame, mid = over it, front = over the number, at the border only.")
json.dump({"note": note, "boxes": boxes, "moments": moments}, open(OUT + "motion.json", "w", newline="\n"), separators=(",", ":"))
px = sum(b[2] * b[3] / 4 for b in boxes.values())
print(len(boxes), "layers,", sum(os.path.getsize(OUT + f) for f in os.listdir(OUT) if f.endswith(".png")) // 1024, "KB on disk, video memory about %.1f MB" % (px * 4 * 1.33 / 1e6))
