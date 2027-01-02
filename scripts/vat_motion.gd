extends RefCounted
## THE MOVING MOMENTS OF THE NUMBER SCREENS (0.38.0; Daniele 2027-01-02: "great direction i d like them a bit more interesting and less flat
## and arrows", "Yes, paint it"). Astra's painted layers and the times of every moment: assets/art/vat_screen/motion/ (motion.json = every
## number, written by tools/vat_screen/prep_motion.py). VatScreen plays them, VatCount starts them. A layer is a grey body in the moment's
## colour + its glints (_light) as painted. Places are in the 616 x 428 canvas of the paintings (K = canvas px -> screen px).

const DIR := "res://assets/art/vat_screen/motion/"
const K := 0.25
const MID := Vector2(308.0, 214.0)
const LAUNCH_S := 0.8              # s: the take-off after the last second (VatScreen._draw_launch; it has no keys)
const DIGITS := ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "minus", "plus", "question"]

static var _data := {}
static var _tex := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(DIR + "motion.json"))
		_data = d if d is Dictionary else {"boxes": {}, "moments": {}}
	return _data


static func moment(name: String) -> Dictionary:
	return data()["moments"].get(name, {})


static func dur(name: String) -> float:
	return LAUNCH_S if name == "launch" else float(moment(name).get("dur", 0.0))


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var p := DIR + name + ".png"
		_tex[name] = load(p) if ResourceLoader.exists(p) else null
	return _tex[name]


static func names() -> Array:
	return data()["boxes"].keys()


static func box(name: String) -> Rect2:
	## The layer's ink, px of the canvas from its middle.
	var b: Array = data()["boxes"].get(name, [0, 0, 0, 0])
	return Rect2(b[0] - MID.x, b[1] - MID.y, b[2], b[3])


static func key(keys: Array, at: float) -> Array:
	## The values at time `at` (eased between two keys); [] before the first and after the last.
	if at < float(keys[0][0]) or at > float(keys[-1][0]):
		return []
	for i in range(1, keys.size()):
		if at <= float(keys[i][0]):
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var k := smoothstep(0.0, 1.0, (at - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0])))
			var out := []
			for j in range(a.size()):
				out.append(lerpf(float(a[j]), float(b[j]), k))
			return out
	return keys[-1]


static func put(c: CanvasItem, name: String, at: Vector2, sc: Vector2, rot: float, col: Color, shade := 1.0, glint := 1.0) -> void:
	## One layer: `at` = canvas px from the middle, its body in `col` x shade, its glints white. Leaves the transform reset.
	var b := box(name)
	var t := tex(name)
	if t == null:
		return
	c.draw_set_transform((MID + at) * K, rot, sc)
	c.draw_texture_rect(t, Rect2(b.position * K, b.size * K), false, Color(col.r * shade, col.g * shade, col.b * shade, col.a))
	var l := tex(name + "_light")
	if l != null and glint > 0.0:
		b = box(name + "_light")
		c.draw_texture_rect(l, Rect2(b.position * K, b.size * K), false, Color(1, 1, 1, minf(col.a * shade * glint, 1.0)))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func layers(c: CanvasItem, m: Dictionary, z: String, at: float, tint: Color, no_flood := false) -> void:
	for l in m["layers"]:
		if l["z"] != z or (no_flood and l["tex"] == "goo_flood"):
			continue
		var k := key(l["keys"], at)
		if k.is_empty() or float(k[6]) < 0.01:
			continue
		var f := -1.0 if l.get("mirror", false) else 1.0
		put(c, l["tex"], Vector2(k[1] * f, k[2]), Vector2(k[3], k[4]), deg_to_rad(k[5] * f), Color(tint, k[6]), float(l.get("shade", 1.0)))


static func ease_(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)


static func over(a: float, b: float, t: float, o: float) -> float:
	## 0 -> 1 between a and b, a little past it on the way in.
	var k := clampf((t - a) / (b - a), 0.0, 1.0)
	return k + (sin(k * PI) * o if k > 0.5 else 0.0)
