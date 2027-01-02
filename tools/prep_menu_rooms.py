"""The menu rooms: Astra's layers (approved, never edited) -> small game copies in assets/ui/rooms.
  python tools/prep_menu_rooms.py "<References root>/Art direction 2026-12 - menus units first" [preview folder] [only: file names that start with this, e.g. main]
Every room is one 2880 x 1620 canvas; whatever never moves is flattened into ONE opaque picture (0.75 size), the rest are tight cuts.
  <room>.webp      main (gorge, arena, box, jars, sofa), lobby (room, doors, frame), pages, result
  <room>_fx.webp   1/4 size: R where the goo flows (0 at its shore), G lights that pulse (arena neon, lanterns), B unused
Prints the RECTS table of scripts/menu_room.gd (canvas px)."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
S = sys.argv[1]; DBG = sys.argv[2] if len(sys.argv) > 2 else ""; ONLY = sys.argv[3] if len(sys.argv) > 3 else ""
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui", "rooms"); os.makedirs(O, exist_ok=True)
K = 0.75; W, H = 2880, 1620
HEADER = open(os.path.join(O, "..", "life44", "hero_vex.webp.import"), encoding="utf-8").read()


def op(d, n, mode="RGBA"): return Image.open(os.path.join(S, d, n + ".png")).convert(mode)


def save(im, n, q=88):
    if not n.startswith(ONLY): return
    p = os.path.join(O, n + ".webp"); im.save(p, quality=q, method=6, alpha_quality=92); print("  %-16s %-12s %4d kB" % (n, im.size, os.path.getsize(p) // 1024))


def bleed(im):      # colour under clear pixels = the nearest solid one: no fringe when filtered
    a = np.asarray(im).copy(); i = nd.distance_transform_edt(a[..., 3] < 8, return_distances=False, return_indices=True); a[..., :3] = a[..., :3][i[0], i[1]]; return Image.fromarray(a, "RGBA")


def shrink(im, size):   # premultiplied
    a = np.asarray(im.convert("RGBA"), "float32"); a = np.dstack([a[..., :3] * a[..., 3:] / 255, a[..., 3]])
    s = np.dstack([np.asarray(Image.fromarray(a[..., c]).resize(size, Image.LANCZOS)) for c in range(4)]); s[..., :3] /= np.maximum(s[..., 3:] / 255, 1e-3)
    return Image.fromarray(np.clip(s, 0, 255).round().astype("uint8"), "RGBA")


def cut(im, n, k=K, q=90):
    b = im.getchannel("A").point(lambda v: 255 * (v > 3)).getbbox(); b = (max(0, b[0] - 4) // 4 * 4, max(0, b[1] - 4) // 4 * 4, -(-(b[2] + 4) // 4) * 4, -(-(b[3] + 4) // 4) * 4)
    print('\t"%s": Rect2(%d, %d, %d, %d),' % (n, b[0], b[1], b[2] - b[0], b[3] - b[1])); c = im.crop(b); save(bleed(shrink(c, (round(c.width * k), round(c.height * k)))), n, q)


def goo(m, seen=None):  # soft from the shore in, so the drift never pulls a rock along
    m = np.asarray(m.convert("L"), float) / 255
    if seen is not None: m = m * seen
    m = np.asarray(Image.fromarray((m * 255).astype("uint8")).resize((720, 405), Image.BOX), float) / 255
    d = nd.distance_transform_edt(np.pad(m > 0.4, 40, mode="edge"))[40:-40, 40:-40]; return np.clip(d / 9.0, 0, 1) * np.clip(m * 1.5, 0, 1)


def currents(m, seen):   # the arena's dark pool: its soft currents are only 2 to 10 % in the mask. They drift too, fading out to nothing at the pool's edge and before a road
    m = np.asarray(m.convert("L"), float) / 255; m = quarter(np.where(m > 0.25, 0, m)); near = nd.distance_transform_edt(quarter(seen) > 0.98)
    return np.clip((nd.gaussian_filter(m, 2.0) - 0.004) / 0.07, 0, 1) * 0.7 * np.clip((near - 1) / 7.0, 0, 1)


def fx(n, r, g=None):
    g = np.zeros_like(r) if g is None else g; save(Image.fromarray((np.dstack([r, g, g * 0]) * 255).round().astype("uint8")), n + "_fx", 90)


def flat(im, n, q=86): im = im.convert("RGB"); save(im.resize((round(W * K), round(H * K)), Image.LANCZOS), n, q); DBG and im.resize((1440, 810), Image.LANCZOS).save(os.path.join(DBG, n + ".png"))


def quarter(a): return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).resize((720, 405), Image.BOX), float) / 255


# --- MAIN MENU: main-D (2026-12-27: gorge, goo and arena from main-D-layers-2, the map Overpass; the box and all in it unchanged)
D = "main-D-layers"; D2 = "main-D-layers-2"; al = lambda im: np.asarray(im.getchannel("A"), float) / 255
box = op(D, "05-box"); a = np.asarray(box).copy(); lab, n = nd.label(a[..., 3] > 8); sz = np.bincount(lab.ravel()); sz[0] = 0
a[..., 3] = np.where((lab == sz.argmax()) | (a[..., 3] <= 8), a[..., 3], 0); a[..., 3][nd.binary_dilation((lab > 0) & (lab != sz.argmax()), iterations=2) & (lab != sz.argmax())] = 0
box = Image.fromarray(a, "RGBA"); print("main: %d loose specks taken out of the box" % (n - 1))
c = op(D2, "01-gorge"); ar = op(D2, "03-arena"); c.alpha_composite(ar); c.alpha_composite(box)
g = np.asarray(op(D, "06-screens-mask", "L"), float)[225:1395, 174:2706, None] / 255; m = np.asarray(op(D2, "check-master", "RGB"), float); q = np.asarray(c).astype(float).copy()   # graph and bars from the original
q[225:1395, 174:2706, :3] = q[225:1395, 174:2706, :3] * (1 - g) + m * g; c = Image.fromarray(q.round().astype("uint8"), "RGBA")
jars = op(D, "07-jars"); sofa = op(D, "09-sofa"); lord = op(D, "08-overlord"); cart = op(D, "10-cart"); c.alpha_composite(jars); c.alpha_composite(sofa)
# 2027-01-02 the one Overseer (Daniele: the lizard of VICTORY / DEFEAT): his back, his tail and the shadow he throws on the sofa (seat.py in that folder). Tail and shadow never move: flattened into the room
P = "../Art direction 2027-01 - overlord lizard/output/home-3-seated"
def at(n, x, y, w, h): t = Image.new("RGBA", (W, H)); t.paste(shrink(op(P, n), (w, h)), (x, y)); return t
lord = at("body", 400, 640, 1196, 524); tail = at("tail", 440, 1160, 810, 350); c.alpha_composite(op(P, "shadow")); c.alpha_composite(tail)
a = np.asarray(cart).copy(); a[1250:1280, 590:640, 3] = np.where(np.asarray(tail)[1250:1280, 590:640, 3] > 40, 0, a[1250:1280, 590:640, 3]); cart = Image.fromarray(a, "RGBA")   # the cut end of the cart's leg lay on his tail
clear = (1 - al(box)) * (1 - al(sofa)); flat(c, "main")
seen = clear * (1 - al(ar)) * (1 - al(lord)); gm = op(D2, "02-goo-mask")
fx("main", np.maximum(goo(gm, seen), currents(gm, seen)), quarter(np.asarray(op(D2, "04-arena-light-mask", "L"), float) / 255 * clear))
line = [(-400, 786), (200, 786), (275, 799), (357, 814), (433, 828), (498, 841), (560, 856), (618, 864), (650, 872), (680, 874), (719, 877), (750, 882), (790, 889), (822, 891), (822, 2000), (3000, 2000), (3000, -400), (-400, -400)]
k = Image.new("L", (W, H)); ImageDraw.Draw(k).polygon([(x + 174, y + 225) for x, y in line], fill=255); a = np.asarray(lord).copy(); a[..., 3] = (a[..., 3] * (nd.gaussian_filter(np.asarray(k, float) / 255, 0.7))).round(); cut(Image.fromarray(a, "RGBA"), "main_lord")
cut(cart, "main_cart"); lamp = np.asarray(op(D, "11-lamp-light")).copy(); lamp[..., :3] = 255; cut(Image.fromarray(lamp, "RGBA"), "main_lamp", 0.25)
if DBG: t = c.copy(); t.alpha_composite(Image.fromarray(a, "RGBA")); t.alpha_composite(cart); d = np.abs(np.asarray(t.convert("RGB"), float)[225:1395, 174:2706] - m).mean(2); print("main against Astra's master: mean", d.mean().round(2), "p99", np.percentile(d, 99).round(1))
# the jars with their eyes shut (a strip over the shelf; the game shows one jar's part for a moment)
X0, Y0 = 336, 440; j = c.crop((X0, Y0, X0 + 376, Y0 + 140)).convert("RGB").resize((1504, 560), Image.LANCZOS); d = ImageDraw.Draw(j); u = 4 / 5.0
def lid(x, y, rx, ry, col, ink=(20, 20, 26), up=False, w=5): x, y, rx, ry = [v * u for v in (x, y, rx, ry)]; d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=col); d.arc([x - rx * .82, y - ry * .5, x + rx * .82, y + ry * .55], 15, 165, fill=ink, width=w)
lid(187, 510, 42, 44, (26, 146, 196)); lid(933, 493, 28, 30, (142, 200, 20)); lid(1027, 486, 28, 30, (142, 200, 20))
for x0, x1, y0, y1 in ((510, 576, 495, 530), (624, 690, 530, 495)): d.polygon([(x0 * u, y0 * u - 10), (x1 * u, y1 * u - 10), (x1 * u, y1 * u + 16), (x0 * u, y0 * u + 16)], fill=(44, 40, 46)); d.line([(x0 * u + 4, y0 * u), (x1 * u - 4, y1 * u)], fill=(150, 10, 90), width=4)
d.rounded_rectangle([1296 * u, 462 * u, 1410 * u, 500 * u], 12, fill=(176, 66, 8)); d.line([(1304 * u, 484 * u), (1402 * u, 484 * u)], fill=(60, 18, 4), width=5)
for x, y in ((1696, 316), (1665, 354), (1725, 352)): lid(x, y, 23, 14, (232, 170, 18), w=4)
j = j.resize((376, 140), Image.LANCZOS); save(j, "main_jars", 92); DBG and j.resize((1504, 560)).save(os.path.join(DBG, "jars_shut.png"))

# --- LOBBY
D = "lobby-layers"; c = op(D, "01-room")
for f in ("02-door-left", "03-door-right", "04-door-frame-pipes"): c.alpha_composite(op(D, f))
flat(c, "lobby"); m = np.asarray(op(D, "06-light-mask", "L"), float) / 255; fx("lobby", np.zeros((405, 720)), quarter(m)); cut(op(D, "05-screen"), "lobby_screen")
for f, n in (("platform", "stand"), ("platform-light", "stand_light")): save(bleed(shrink(op(D, f), (736, 401))), n, 90)

# --- PAGES
D = "pages"; flat(op(D, "pages-background"), "pages", 84); fx("pages", quarter(np.asarray(op(D, "pages-goo-mask", "L"), float) / 255))

# --- VICTORY / DEFEAT: home-A
D = "home-A-layers"; c = op(D, "01-room"); flat(c, "result"); scr = op(D, "03-screens"); pl = op(D, "05-platform"); fx("result", goo(op(D, "02-goo-mask"), (1 - al(pl)) * (1 - al(scr))))
s = np.asarray(scr).copy(); g = np.asarray(op(D, "04-glass-mask", "L"), float) / 255; s[..., 3] = (s[..., 3] * (1 - g)).round(); cut(Image.fromarray(s, "RGBA"), "result_screens")
lab, n = nd.label(g > .5); print("  glass", [[int(z[1].start), int(z[0].start), int(z[1].stop - z[1].start), int(z[0].stop - z[0].start)] for z in nd.find_objects(lab) if (z[0].stop - z[0].start) > 40])
p = np.asarray(pl).astype(float).copy(); hi, lo = p[..., :3].max(2), p[..., :3].min(2); yy = np.mgrid[0:H, 0:W][0]
r = np.clip((hi - 135) / 70, 0, 1) * np.clip(1.6 - (hi - lo) / 22, 0, 1) * (p[..., 3] / 255) * (yy < 1300); lab, n = nd.label(r > .35); sz = np.bincount(lab.ravel()); sz[0] = 0
r *= np.clip(nd.gaussian_filter(nd.binary_dilation(np.isin(lab, np.where(sz > 200)[0]), iterations=3).astype(float), 1.0) * 1.3, 0, 1); p[..., :3] *= 1 - .8 * r[..., None]
cut(Image.fromarray(p.round().astype("uint8"), "RGBA"), "result_stand"); w = np.full(r.shape, 255.); cut(Image.fromarray(np.dstack([w, w, w, r * 255]).round().astype("uint8"), "RGBA"), "result_ring")
for f, n in (("06-glow-back", "result_back"), ("07-glow-front", "result_front")): t = np.asarray(op(D, f)).copy(); t[..., :3] = 255; cut(Image.fromarray(t, "RGBA"), n, .25, 92)
for f in ("calm", "pleased", "angry", "laugh", "rage"): im = op(D, {"calm": "08-", "pleased": "09-", "angry": "10-"}[f] + "overlord-" + f, "RGB") if f in ("calm", "pleased", "angry") else op("unit-poses", "overlord-" + f, "RGB"); save(im.crop((0, 37, 1024, 475)).resize((672, 288), Image.LANCZOS), "lord_" + f)

# --- every picture: lossy, mip-maps (the phone shows them smaller), as the other menu pictures
import re
for f in sorted(os.listdir(O)):
    if f.endswith(".webp") and not os.path.exists(os.path.join(O, f + ".import")):
        t = re.sub(r'\n(uid|path|source_file|dest_files)=.*', '', HEADER); t = t.replace("mipmaps/generate=false", "mipmaps/generate=true"); t = re.sub(r"compress/mode=\d", "compress/mode=1", t); t = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=0.88", t)
        t = t.replace("[deps]\n", '[deps]\n\nsource_file="res://assets/ui/rooms/%s"' % f); open(os.path.join(O, f + ".import"), "w", encoding="utf-8", newline="\n").write(t)
