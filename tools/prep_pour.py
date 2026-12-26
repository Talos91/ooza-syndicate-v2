"""The pour (splash + loading screen): Astra's 2880 x 1620 layers -> WebP, cropped to their content, and the page that shows them.
  web/pour/shell.src.html + the FIRST picture (inlined)  -> web/shell.html   (the Web presets' custom_html_shell)
  the LATER pictures (faces, tops, VEX b-d, table light) -> web/pour-art.js  (loaded after the first picture is on screen)
Run it again after any change to shell.src.html or the art:  python tools/prep_pour.py ["<folder with splash-layers*>"]
The originals are only read. Limits (Daniele's brief 2026-12-26): first picture <= 200 KB, all together <= 600 KB."""
import base64, hashlib, io, json, os, sys
from PIL import Image, ImageChops, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = next((a for a in sys.argv[1:] if a != '-v'), None) or "C:/Users/itisf/projects/Ooze Syndicate/References/Art direction 2026-12 - menus units first"
L1, L2, L3 = "splash-layers/", "splash-layers-2/", "splash-layers-3/"
# name: (file, scale, quality). Soft light has no detail to lose, so it is stored small.
FIRST = {"room": (L1 + "01-room", 0.6, 70), "glow": (L1 + "01c-name-glow", 0.2, 65), "name": (L1 + "01b-name", 1, 68),
	"edge": (L1 + "04-table-edge", 1, 70), "gback": (L1 + "05-glass-back", 0.75, 72), "goo": (L1 + "06-goo-full", 0.75, 75),
	"surf": (L1 + "07-goo-surface", 1, 75), "stream": (L1 + "10-stream", 1, 75), "vex-a": (L2 + "08-vex-a", 1, 75),
	"gfront": (L1 + "09-glass-front", 0.66, 60), "hand": (L1 + "11-hand", 0.9, 52)}
LATER = {"light": (L1 + "02-table-light", 0.3, 72), "bubbles": (L2 + "08-bubbles", 1, 75)}
SOFT = ("glow", "light", "gback", "goo", "gfront", "bubbles")   # coarse alpha shows as steps and boxes on these
for v in "bcd":
	LATER["vex-" + v] = (L2 + "08-vex-" + v, 1, 75)
for u in ("ember", "bloom", "null", "aegis"):
	FIRST[u + "-body"] = (L3 + u + "-body", 1, 72)
	LATER[u + "-blink"] = (L3 + u + "-blink", 1, 75)
	for n in range(1, 6):
		for part in ("face", "top"):
			if u == "aegis" and part == "top":
				continue
			(FIRST if n == 1 else LATER)["%s-%s-%d" % (u, part, n)] = (L3 + "%s-%s-%d" % (u, part, n), 1, 75)


def load(path):
	im = Image.open(os.path.join(ART, path + ".png"))
	assert im.size == (2880, 1620), path
	return im


def layer(name, path, scale, q):
	im = load(path)
	if name == "gfront":                                # the notes: the cut glass at 16 % over VEX, so his face stays clear
		vex = ImageChops.lighter(load(L2 + "08-vex-a").getchannel("A"), load(L2 + "08-vex-c").getchannel("A"))
		vex = vex.filter(ImageFilter.GaussianBlur(4)).point(lambda a: 255 - round(a * 0.84))
		im.putalpha(ImageChops.multiply(im.getchannel("A"), vex))
	box = (0, 0) + im.size
	if im.mode == "RGBA":
		box = im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox()
		im = im.crop(box)
	if scale != 1:
		im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
	b = io.BytesIO()
	im.save(b, "WEBP", quality=q, alpha_quality=100 if name in SOFT else 70, method=6)
	return [box[0], box[1], box[2] - box[0], box[3] - box[1]], b.getvalue()


def main():
	boxes, first, later, n1, n2 = {}, {}, {}, 0, 0
	for table, out in ((FIRST, first), (LATER, later)):
		for name, (path, scale, q) in table.items():
			boxes[name], data = layer(name, path, scale, q)
			if '-v' in sys.argv:
				print(name, len(data))
			out[name] = base64.b64encode(data).decode()
			if table is FIRST:
				n1 += len(data)
			else:
				n2 += len(data)
	js = "window.OozePour&&OozePour.art(" + json.dumps(later, separators=(",", ":")) + ");\n"
	key = hashlib.sha1(js.encode()).hexdigest()[:8]
	src = open(os.path.join(ROOT, "web/pour/shell.src.html"), encoding="utf-8").read()
	for mark, val in (("/*POUR_BOXES*/", json.dumps(boxes, separators=(",", ":"))), ("/*POUR_FIRST*/", json.dumps(first, separators=(",", ":"))), ("POUR_KEY", key)):
		assert src.count(mark) == 1, mark
		src = src.replace(mark, val)
	open(os.path.join(ROOT, "web/shell.html"), "w", encoding="utf-8", newline="\n").write(src)
	open(os.path.join(ROOT, "web/pour-art.js"), "w", encoding="utf-8", newline="\n").write(js)
	print("first picture %d bytes, later %d, together %d; shell.html %d, pour-art.js %d (%s)" % (n1, n2, n1 + n2, len(src.encode()), len(js), key))
	assert n1 <= 200000 and n1 + n2 <= 600000, "over the weight limit"


main()
