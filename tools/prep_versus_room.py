"""Cuts Astra's versus layers (approved, never edited) into the game's pieces.
  python tools/prep_versus_room.py <"Art direction 2026-12 - menus units first" folder>
OUT assets/ui/versus/: room (0.75 size), screen (with the overlord clipped into its glass), left / right platform, their lights (white, tinted in
the game), goo (the mask as alpha). The units are HomeUnit's (prep_menu_units.py, prep_unit_poses.py). Prints the RECTS table of scripts/versus_room.gd."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
S = sys.argv[1]; V = os.path.join(S, "versus-layers"); O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui", "versus"); os.makedirs(O, exist_ok=True)
op = lambda n: Image.open(os.path.join(V, n + ".png"))
def bbox(im, t=4):
    b = im.getchannel("A").point(lambda v: 255 * (v >= t)).getbbox(); return (max(0, b[0] - 2), max(0, b[1] - 2), min(im.width, b[2] + 2), min(im.height, b[3] + 2))
def save(im, n, q=90): im.save(os.path.join(O, n + ".webp"), quality=q, method=6, alpha_quality=95); print("  %-12s %s %d kB" % (n, im.size, os.path.getsize(os.path.join(O, n + ".webp")) // 1024))
def cut(im, n):
    b = bbox(im); print('\t"%s": Rect2(%d, %d, %d, %d),' % (n, b[0], b[1], b[2] - b[0], b[3] - b[1])); save(im.crop(b), n)
save(op("01-room").convert("RGB").resize((2160, 1215), Image.LANCZOS), "room", 88)
scr = op("03-screen").convert("RGBA"); ov = op("09-overlord").convert("RGBA").resize((512, 256), Image.BOX); lay = Image.new("RGBA", scr.size); lay.paste(ov, (1186, 262))
a = np.asarray(lay).copy(); a[..., 3] = (a[..., 3].astype(int) * np.asarray(op("04-glass-mask").convert("L")).astype(int) // 255).astype("uint8"); scr.alpha_composite(Image.fromarray(a, "RGBA")); cut(scr, "screen")
for n, f in (("left", "05-platform-left"), ("right", "06-platform-right")):
    im = op(f).convert("RGBA"); a = np.asarray(im).copy(); a[:, 1440:] *= (n == "right"); a[:, :1440] *= (n == "left"); cut(Image.fromarray(a, "RGBA"), n)   # (stray alpha on the other half)
for n, f in (("light_left", "07-light-left"), ("light_right", "08-light-right")): cut(op(f).convert("RGBA"), n)
m = op("02-goo-mask").convert("L"); g = Image.new("RGBA", m.size, (255, 255, 255, 0)); g.putalpha(m); cut(g, "goo")
