class_name HudI5
extends RefCounted
## THE MATCH INTERFACE FROM ASTRA'S PAINTED PARTS (round 8, in the shapes of interface round 6, one tube, chat; Daniele on B5-1: "the ingame seems perfect"),
## THE DEFAULT since 2026-12-28, match and menus; `--hud-old` brings the interface before it back. Copied 1:1 from References/Art direction 2026-12 - menus units first/interface-8/painted (HOME: interface-6/shapes, flat) into
## assets/ui/hud_i5 (3 px per pt, 16 px clear border); every place below is parts.json's, in ITS px (screen 2532 x 1170 = 844 x 390 pt).
## Hud12 / HudP1 keep the plumbing (zones, pit, faces, dock, send gesture); HudP1's and SendRing12's drawing hands over to this file.
## Anchors: bar + portraits + their tubes = the screen's middle; keys, rail and their tubes = the safe right edge; menu = the machine.
## Goo = the faction's colour, neon (rings, armed) = the seat's colour.

const DIR := "res://assets/ui/hud_i5/"
const PAD := 16
const SCREEN := Vector2(2532, 1170)
const BAR := Rect2(630, 12, 1272, 165)
const PORTRAIT := [Rect2(566, 2, 188, 188), Rect2(1778, 2, 188, 188)]
const FACE_WIN := Rect2(13, 13, 162, 162)           # in the portrait
const SHARE := Rect2(1050, 79, 432, 42)
const SHARE_FILL := Rect2(41, 9, 350, 24)           # in the share tube
const KEY_EDGE := 3.0                                # pt: the keys' right edge, gap and size
const KEY_GAP := 4.0
const KEY := 44.0
const RAIL_Y := 188.0 / 3.0                          # pt: the first skill's tap area (82 x 86 pt)
const RAIL_GAP := 37.0 / 3.0
const KEYS_Y := 96.0                                 # the tube's, portraits' and keys' one centre line
const COLLAR := Vector2(16, 42)                      # tube-collar as it is, never stretched
const RAIL_END := 1113.0 / 3.0                       # pt: the foot of the rail's bottom bend
const SKILL_AT := Vector2(15, 1)                     # the skill's shape in its tap area
const GOO_R := 55.0                                  # the goo's window: round about RING_C (6 px inside the ring), cut flat GOO_GAP above the plate
const GOO_GAP := 6.0
const GOO_C := Vector2(108, 84.5)                    # the middle of what shows of it: the icon's place
const RING_C := Vector2(108, 90)
const RING_R := 65.0
const RING_A0 := 146.0
const RING_SPAN := 248.0
const PILL := Rect2(8, 146, 200, 101)                # the pill's window in the skill shape
const PILL_Y := 140.0                                # the pill's top edge in the skill part
const CARD := Vector2(567, 180)
const CARD_AT := Vector2(22, 205)
const CARD_CLOSE := Rect2(426, 23, 132, 132)
const HINT := Rect2(621, 1050, 1290, 93)
const KEY_SZ := Vector2(234, 201)
const RED := Color("ff7a6b")
const METAL := Color("915334")
const INNER := Color("10263b")
const GLASS := Color("79cdf1")

static var _tex := {}
static var _dock                                       # the match's skill column (Pipes)
static var _flag := not "--hud-old" in OS.get_cmdline_user_args()


static func net() -> Node:
	## The room, by path. Kit45 and Life44 pull these scripts into almost every class: one that names the autoload `Net` cannot compile in a
	## `--script` run (all suites), and with it the whole game there falls back to the old look.
	var ml := Engine.get_main_loop() as SceneTree
	return ml.root.get_node_or_null("Net") if ml != null else null


static func on() -> bool:
	return _flag and HudP1.on()


static func tex(n: String) -> Texture2D:
	## The shape without its clear border, with mipmaps (phones draw it at half size and less).
	if not _tex.has(n):
		var img: Image = (load(DIR + n + ".png") as Texture2D).get_image()
		img = img.get_region(Rect2i(PAD, PAD, img.get_width() - 2 * PAD, img.get_height() - 2 * PAD))
		img.generate_mipmaps()
		_tex[n] = ImageTexture.create_from_image(img)
	return _tex[n]


static func tinted(n: String, from: Color, to: Color) -> Texture2D:
	## Shape n with one of the flat palette's colours changed (parts.json "tint").
	var key := "%s/%s" % [n, to.to_html()]
	if not _tex.has(key):
		var img := (tex(n) as ImageTexture).get_image()
		img.clear_mipmaps()
		var mid := img.get_pixelv(img.get_size() / 2)
		if absf(mid.r - from.r) + absf(mid.g - from.g) + absf(mid.b - from.b) > 0.06:   # painted: it has its own colour
			_tex[key] = tex(n)
			return _tex[key]
		for y in img.get_height():
			for x in img.get_width():
				var px := img.get_pixel(x, y)
				if absf(px.r - from.r) + absf(px.g - from.g) + absf(px.b - from.b) < 0.06:
					img.set_pixel(x, y, Color(to, px.a))
		img.generate_mipmaps()
		_tex[key] = ImageTexture.create_from_image(img)
	return _tex[key]


static func dx_small(sx: Array, w: float, u: float) -> bool:
	return w / u < sx[3] - 1.0


static func smooth(ci: CanvasItem) -> void:
	if ci.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func piece(ci: CanvasItem, n: String, r: Rect2, u: float, mod := Color.WHITE, rot90 := false, mirror := false) -> void:
	## Shape n in r (screen px), its 9-slice corners at u px per shape px; rot90 = turned 270 degrees (the light stays on the left), r = where it ends up.
	piece_of(ci, tex(n), n, r, u, mod, rot90, mirror)


static func piece_of(ci: CanvasItem, t: Texture2D, n: String, r: Rect2, u: float, mod := Color.WHITE, rot90 := false, mirror := false) -> void:
	## Texture t laid like shape n (its corners, its repeats).
	if TextProbe.on:
		TextProbe.note(ci, {"p": n, "r": r, "u": u})
	var ts := t.get_size()
	var xf := Transform2D(0.0, r.position)
	var sz := r.size
	if rot90:
		xf = Transform2D(-PI / 2.0, Vector2(r.position.x, r.end.y))
		sz = Vector2(r.size.y, r.size.x)
	elif mirror:
		xf = Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(r.end.x, r.position.y))
	ci.draw_set_transform_matrix(xf)
	if not HudI5Parts.MARGIN.has(n):
		ci.draw_texture_rect(t, Rect2(Vector2.ZERO, sz), false, mod)
	else:
		var m: Array = HudI5Parts.MARGIN[n]
		var rep: Dictionary = HudI5Parts.REPEAT.get(n, {})
		var sx := [0.0, float(m[0]), ts.x - m[2], ts.x]
		var sy := [0.0, float(m[1]), ts.y - m[3], ts.y]
		if dx_small(sx, sz.x, u) and not rep.has("x"):                         # a part drawn shorter than it is: a middle strip of its size (never squeezed = blurred)
			var hw := sz.x / u / 2.0
			sx = [0.0, hw, hw, ts.x - hw, ts.x]                                # its left half and its right half: they mirror each other, so they meet without a seam
		var dx := [0.0, m[0] * u, sz.x - m[2] * u, sz.x] if sx.size() == 4 else [0.0, sz.x / 2.0, sz.x / 2.0, sz.x]
		if sx.size() == 5:
			sx = [0.0, sx[1], sx[3], sx[4]]
		var dy := [0.0, m[1] * u, sz.y - m[3] * u, sz.y]
		for a in range(3):
			for b in range(3):
				if sx[a + 1] > sx[a] and sy[b + 1] > sy[b] and dx[a + 1] > dx[a] and dy[b + 1] > dy[b]:
					tile(ci, t, Rect2(dx[a], dy[b], dx[a + 1] - dx[a], dy[b + 1] - dy[b]),
							Rect2(sx[a], sy[b], sx[a + 1] - sx[a], sy[b + 1] - sy[b]),
							Vector2(float(rep.get("x", 0)) if a == 1 else 0.0, float(rep.get("y", 0)) if b == 1 else 0.0), u, mod)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func tile(ci: CanvasItem, t: Texture2D, to: Rect2, from: Rect2, rep: Vector2, u: float, mod := Color.WHITE) -> void:
	## Part of a shape: stretched into `to`, or (rep > 0 on an axis) its first rep px laid again and again at their own size, the last one cut.
	var st := Vector2(rep.x * u if rep.x > 0.0 else to.size.x, rep.y * u if rep.y > 0.0 else to.size.y)
	var piece_sz := Vector2(rep.x if rep.x > 0.0 else from.size.x, rep.y if rep.y > 0.0 else from.size.y)
	var y := 0.0
	while y < to.size.y - 0.01:
		var h := minf(st.y, to.size.y - y)
		var x := 0.0
		while x < to.size.x - 0.01:
			var w := minf(st.x, to.size.x - x)
			ci.draw_texture_rect_region(t, Rect2(to.position + Vector2(x, y), Vector2(w, h)), Rect2(from.position, piece_sz * Vector2(w / st.x, h / st.y)), mod)
			x += st.x
		y += st.y


static func tabbed(ci: CanvasItem, n: String, r: Rect2, tab: float, u: float) -> void:
	## panel-tab / quote-box: ONE painted frame whose tab is `tab` shape px wide and whose plate has any size. Kept 1:1: the two left corners with their
	## screws (60 px), the tab's round end (100 px), the right rim; stretched: the plain rims between them. Rows: MARGIN's top / bottom.
	if TextProbe.on:
		TextProbe.note(ci, {"p": n, "r": r, "u": u, "tab": tab})
	var t := tex(n)
	var ts := t.get_size()
	var m: Array = HudI5Parts.MARGIN[n]
	var te: float = m[0]                                   # where the painted tab ends
	var sx := [0.0, 60.0, te - 100.0, te, ts.x - m[2], ts.x]
	var dx := [0.0, 60.0 * u, (tab - 100.0) * u, tab * u, r.size.x - m[2] * u, r.size.x]
	var sy := [0.0, float(m[1]), ts.y - m[3], ts.y]
	var dy := [0.0, m[1] * u, r.size.y - m[3] * u, r.size.y]
	for a in range(5):
		for b in range(3):
			if dx[a + 1] > dx[a] and dy[b + 1] > dy[b]:
				var room: float = (dx[a + 1] - dx[a]) / u
				if room < sx[a + 1] - sx[a] - 0.5:             # shorter than painted: at its own size (squeezed = a blurred step in the rim), its start fading into its end
					var to := Rect2(r.position + Vector2(dx[a], dy[b]), Vector2(dx[a + 1] - dx[a], dy[b + 1] - dy[b]))
					ci.draw_texture_rect_region(t, to, Rect2(sx[a], sy[b], room, sy[b + 1] - sy[b]))
					for i in range(12):
						var x0 := i / 12.0
						ci.draw_texture_rect_region(t, Rect2(to.position + Vector2(to.size.x * x0, 0), Vector2(to.size.x / 12.0, to.size.y)),
								Rect2(sx[a + 1] - room * (1.0 - x0), sy[b], room / 12.0, sy[b + 1] - sy[b]), Color(1, 1, 1, i / 11.0))
					continue
				ci.draw_texture_rect_region(t, Rect2(r.position + Vector2(dx[a], dy[b]), Vector2(dx[a + 1] - dx[a], dy[b + 1] - dy[b])), Rect2(sx[a], sy[b], sx[a + 1] - sx[a], sy[b + 1] - sy[b]))


static func menu(n: String) -> String:
	## The menu's own copy of a part while its painting is not in yet (tools/hud_i5_parts.py takes the flat one away).
	return "flat-" + n if ResourceLoader.exists(DIR + "flat-" + n + ".png") else n


## The copper rim of a painted part above and below its glass, shape px: they differ, and words stand in the middle of the GLASS.
const RIMS := {"key-oval": Vector2(5, 7), "key-bottom": Vector2(5, 7), "key-map": Vector2(5, 7), "key-picture": Vector2(5, 7), "key-gold": Vector2(11, 12), "key-round": Vector2(12, 19),
		"header": Vector2(7, 13), "hint-bar": Vector2(10, 12), "panel": Vector2(7, 13), "machine-card": Vector2(12, 14), "quote-box": Vector2(7, 13), "panel-tab": Vector2(7, 13),
		"price-plate": Vector2(5, 6), "play-raised": Vector2(21, 25)}


static func glass(n: String, r: Rect2, u: float) -> Rect2:
	## Part n drawn in r: the glass between its upper and lower rim.
	var e: Vector2 = RIMS.get(n, Vector2.ZERO) * u
	return Rect2(r.position + Vector2(0, e.x), r.size - Vector2(0, e.x + e.y))


static func two(mid: float, dist: float, cap1: float, cap2: float) -> Vector2:
	## Two lines whose middles are `dist` apart: where those middles go so that the block of visible letters stands round `mid`.
	var a := mid - dist / 2.0 - (cap2 - cap1) / 4.0
	return Vector2(a, a + dist)


static func slot(x: float, y: float, w: float, h: float, u: float) -> Rect2:
	## A parts.json word / icon box (measured with the 16 px border) in the shape's own drawn px.
	return Rect2((x - PAD) * u, (y - PAD) * u, w * u, h * u)


static func words(ci: CanvasItem, t: String, r: Rect2, pt: float, k: float, col: Color, font: Font, align := 0) -> bool:
	## t in its box at pt or smaller, never under the 12.5 pt floor; false = it did not fit the box at the floor.
	var fs := HudP1.fit(t, pt, k, r.size.x, font)
	var x := r.get_center().x if align == 0 else (r.position.x if align < 0 else r.end.x)
	HudP1.text(ci, t, Vector2(x, r.get_center().y), fs, col, font, align)
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= r.size.x + 0.5


# ------------------------------------------------------------------------------------------------ places

static func zones(vp: Vector2, d: Dictionary) -> void:
	var k := Hud12.px(vp)
	var u := k / 3.0
	var r := vp.x - UiKit.safe_insets(vp).z
	d["nav"] = Rect2(vp.x / 2.0 - BAR.size.x * u / 2.0, BAR.position.y * u, BAR.size.x * u, BAR.size.y * u)
	var ks := maxf(KEY * k, 44.0 / UiKit.pt_per_px(vp))    # never under 44 pt, also where the HUD shrinks (360 pt high)
	for i in range(3):
		d["key%d" % i] = Rect2(r - (key_edge(vp) + KEY / 2.0 + i * (KEY + KEY_GAP)) * k - ks / 2.0, (10.0 + KEY / 2.0) * k - ks / 2.0, ks, ks)
		d["skill%d" % i] = Rect2(r - (HudP1.RAIL_EDGE + HudP1.PLATE.x) * k, (RAIL_Y + i * (HudP1.PLATE.y + RAIL_GAP)) * k, HudP1.PLATE.x * k, HudP1.PLATE.y * k)
	for i in range(2):
		var f: Rect2 = portrait_rect(i, u)
		d["face_l" if i == 0 else "face_r"] = Rect2((d["nav"] as Rect2).position + f.position, f.size)


static func key_edge(vp: Vector2) -> float:
	## KEY_EDGE, a little more where the HUD shrinks (568 pt): SOUND's 44 pt touch stays on the glass.
	return maxf(KEY_EDGE, 22.0 / UiKit.pt_per_px(vp) / Hud12.px(vp) - KEY / 2.0)


static func portrait_rect(i: int, u: float) -> Rect2:
	## In the bar's px.
	var p: Rect2 = PORTRAIT[i]
	return Rect2((p.position - BAR.position) * u, p.size * u)


static func face_window(i: int, u: float) -> Rect2:
	var p := portrait_rect(i, u)
	return Rect2(p.position + FACE_WIN.position * u, FACE_WIN.size * u)


# ------------------------------------------------------------------------------------------------ the tubes (under everything)

class Pipes:
	extends Control
	var keys := 2
	var dock
	var _rail := []

	func _process(_dt: float) -> void:                  # the column settles a frame after the layout: draw again when it moved
		if is_instance_valid(dock) and dock.slots.size() > 2:
			var now := [dock.global_position, dock.slots[1].position, dock.slots[2].position]
			if now != _rail:
				_rail = now
				queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		HudI5._dock = dock
		HudI5.draw_pipes(self, get_viewport_rect().size, keys)


static func foot_x(vp: Vector2) -> float:
	## The left edge of the rail's tube at its foot (its collars included).
	return vp.x - UiKit.safe_insets(vp).z - (SCREEN.x - 2362.0) * Hud12.px(vp) / 3.0


static func draw_pipes(ci: CanvasItem, vp: Vector2, keys: int) -> void:
	smooth(ci)
	var u := Hud12.px(vp) / 3.0
	var mid := vp.x / 2.0 - SCREEN.x / 2.0 * u           # the shapes' x 0, middle-anchored
	var right := vp.x - UiKit.safe_insets(vp).z - SCREEN.x * u   # ... and anchored to the safe right edge
	var put := func(n: String, x: float, y: float, w: float, h: float, o: float, rot := false, mir := false) -> void:
		HudI5.piece(ci, n, Rect2(o + x * u, y * u, w * u, h * u), u, Color.WHITE, rot, mir)
	# ONE tube (Daniele's sketch, round 6): in through the top, straight on behind bar and keys to the right edge, a T between PAUSE and
	# SOUND down behind the skills and out through the right edge.
	var y := KEYS_Y * u
	var x0 := mid + 531.0 * u
	var tee := right + 2391.0 * u
	var foot := rail_shape(2, u).y + 3.0 * u              # the bend starts inside the last collar
	put.call("tube-upright", 456, 0, 36, 39, mid, true)
	put.call("tube-bend-90", 456, 39, 75, 75, mid)
	piece(ci, "tube-straight", Rect2(x0, y - 18.0 * u, vp.x - x0, 36.0 * u), u)
	put.call("tube-upright", 2373, 114, 36, foot / u - 114.0, right, true)
	put.call("tube-tee", 2340, 78, 102, 66, right)
	put.call("tube-bend-90", 2373, foot / u, 75, 75, right)
	piece(ci, "tube-straight", Rect2(right + 2448.0 * u, foot + 39.0 * u, maxf(vp.x - right - 2448.0 * u, 2.0), 36.0 * u), u)
	for c in collars(vp, keys):
		collar(ci, c[0], c[1], u)


static func rail_shape(i: int, u: float) -> Vector2:
	## Skill i's drawn top and foot on the screen, from where the dock's column really put it (it rounds its gaps to whole units).
	var top := RAIL_Y * 3.0 * u + SKILL_AT.y * u + i * (HudP1.PLATE.y + RAIL_GAP) * 3.0 * u
	if is_instance_valid(_dock) and i < _dock.slots.size():
		top = _dock.global_position.y + (_dock.slots[i] as Control).position.y + SKILL_AT.y * u
	return Vector2(top, top + 255.0 * u)


static func collars(vp: Vector2, keys: int) -> Array:
	## Every connector of the tube: [centre, true = on an upright tube]. Rule (Daniele 2026-12-28): one kind, one size, touching the part, wherever
	## the tube enters or leaves one; one in the middle of the small gaps between the keys, one over the open joint of each bend (Daniele, later that day); none at the screen's edge.
	var u := Hud12.px(vp) / 3.0
	var mid := vp.x / 2.0 - SCREEN.x / 2.0 * u
	var right := vp.x - UiKit.safe_insets(vp).z - SCREEN.x * u
	var h := COLLAR.x / 2.0 - 1.0                          # (1 px under the part, which is drawn over it; between two keys 2 px each side)
	var out := [[Vector2(mid + (PORTRAIT[0].position.x - h) * u, KEYS_Y * u), false], [Vector2(mid + (PORTRAIT[1].end.x + h) * u, KEYS_Y * u), false]]
	var edge := SCREEN.x - key_edge(vp) * 3.0                  # SOUND's right side
	for i in range(1, maxi(keys, 2)):                      # between two keys
		out.append([Vector2(right + (edge - i * 132.0 - (i - 0.5) * 12.0) * u, KEYS_Y * u), false])
	out.append([Vector2(right + (edge - maxi(keys, 2) * 144.0 + 12.0 - h) * u, KEYS_Y * u), false])
	if vp.x - right - edge * u > 30.0 * u:                 # (a notch at the right: the tube is seen again behind SOUND)
		out.append([Vector2(right + (edge + h) * u, KEYS_Y * u), false])
	out.append([Vector2(mid + 474.0 * u, 39.0 * u), true])     # the joints of the two bends: the tube in from the top, the tube out at the foot
	out.append([Vector2(right + 2448.0 * u, rail_shape(2, u).y + 60.0 * u), false])
	out.append([Vector2(right + 2391.0 * u, 143.0 * u), true])   # the T's foot
	for i in range(3):
		var r := rail_shape(i, u)
		out.append([Vector2(right + 2391.0 * u, r.x - h * u), true])
		out.append([Vector2(right + 2391.0 * u, r.y + h * u), true])
	return out


static func collar(ci: CanvasItem, c: Vector2, upright: bool, u: float) -> void:
	## The one slim connector, on whole screen pixels so that all of them are the same.
	var f: float = ci.get_viewport().get_screen_transform().get_scale().x
	var sz := (COLLAR * u * f).round()
	if upright:
		sz = Vector2(sz.y, sz.x)
	piece(ci, "tube-collar", Rect2((c * f - sz / 2.0).round() / f, sz / f), u, Color.WHITE, upright)


# ------------------------------------------------------------------------------------------------ the top bar

static func draw_bar(nav) -> void:
	## Hud12.Nav._draw: the bar, both portraits' rings (UnitFace draws the units over them), YOU / RIVAL, QUOTA, clock, share, status.
	var u: float = nav.size.x / BAR.size.x
	var k := u * 3.0
	var hud = nav.hud
	var sim = hud.sim
	piece(nav, "top-bar", Rect2(Vector2.ZERO, nav.size), u)
	for i in range(2):
		var seat: String = nav.me if i == 0 else nav.foe
		var out: bool = sim.factions.has(seat) and hud._seat_out(seat)
		var col: Color = Rules.seat_color(seat)
		var pr := portrait_rect(i, u)
		nav.draw_circle(pr.get_center(), 86.0 * u, col.darkened(0.8), true, -1.0, true)   # (the window is open: not the bar behind the unit)
		piece(nav, "portrait", pr, u)
		nav.draw_arc(pr.get_center(), 82.5 * u, 0.0, TAU, 64, Color(col, 0.3 if out else 1.0), 3.0 * u, true)
		words(nav, "YOU" if i == 0 else "RIVAL", slot(201 if i == 0 else 898, 46, 205, 42, u), 12.5, k, HudP1.INK, HudP1.RAJ)
		if Rules.quota:
			var pop: float = float(nav.qpop[i])
			words(nav, "QUOTA %d" % int(sim.quota_of(seat)), slot(192 if i == 0 else 888, 102, 224, 46, u), 15.0 * (1.0 + 0.1 * sin(PI * pop)), k,
					Color(col.lightened(0.15).lerp(Color.WHITE, 0.45 * pop), 0.5 if out else 1.0), HudP1.RUSSO)
	var t := float(sim.time)
	var cp := float(nav.cpop)
	words(nav, "%02d:%02d" % [int(t) / 60, int(t) % 60], slot(536, 29.5, 232, 52, u), 17.0 * (1.0 + float(Juice.CLOCK_PULSE["amp"]) * cp * cp), k,
			HudP1.CLOCK_INK.lerp(HudP1.GOLD, 0.75 * cp), HudP1.RUSSO)
	var st := Rect2((SHARE.position - BAR.position) * u, SHARE.size * u)
	piece(nav, "share-tube", st, u)
	share_fill(nav, Rect2(st.position + SHARE_FILL.position * u, SHARE_FILL.size * u), nav.share, Hud12.goo_of(nav.me, sim), Hud12.goo_of(nav.foe, sim), u)
	var s: Dictionary = HudP1.status(hud)
	if s.is_empty():
		return
	var a := float(s["a"]) * (1.0 - float(nav.spop))
	var box := slot(509, 127.5, 286, 38, u)
	box.position.y += 8.0 * k * float(nav.spop) * float(nav.spop)
	var ic := 12.0 * k
	var fs := HudP1.fit(str(s["text"]), 12.5, k, box.size.x - ic - 2.0 * k, HudP1.RAJ)
	var tw := HudP1.RAJ.get_string_size(str(s["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x0 := box.get_center().x - (tw + ic + 2.0 * k) / 2.0
	HudP1.ink_icon(nav, HudP1.icon(s["icon"]), Vector2(x0 + ic / 2.0, box.get_center().y), ic, Color(s["col"], a))
	HudP1.text(nav, str(s["text"]), Vector2(x0 + ic + 2.0 * k, box.get_center().y), fs, Color(s["col"], a), HudP1.RAJ, -1)


static func share_fill(ci: CanvasItem, r: Rect2, share: float, left: Color, right: Color, u: float) -> void:
	var x := r.position.x + r.size.x * clampf(share, 0.0, 1.0)
	var pts := HudP1.round_rect_pts(r, r.size.y / 2.0)
	for side in [[r.position.x - 1.0, x, left], [x, r.end.x + 1.0, right]]:
		var b := PackedVector2Array([Vector2(side[0], r.position.y - 1), Vector2(side[1], r.position.y - 1), Vector2(side[1], r.end.y + 1), Vector2(side[0], r.end.y + 1)])
		if side[1] - side[0] > 0.5:
			for part in Geometry2D.intersect_polygons(pts, b):
				ci.draw_colored_polygon(part, side[2])
	ci.draw_rect(Rect2(r.position + Vector2(10, 4) * u, Vector2(r.size.x - 20.0 * u, 4.0 * u)), Color(1, 1, 1, 0.3))   # the glass's light
	if share > 0.01 and share < 0.99:
		ci.draw_rect(Rect2(x - 3.0 * u, r.position.y, 6.0 * u, r.size.y), Color.WHITE)


static func chat_dot(dot: Control, key: Button) -> void:
	## The unread count: Astra's counter on the chat key's upper right edge (hud.gd shows it and writes the number).
	var u := key.size.x / 132.0
	var sb := StyleBoxTexture.new()
	sb.texture = tex("chat-counter")
	dot.add_theme_stylebox_override("panel", sb)
	dot.size = Vector2(60, 60) * u
	dot.position = Vector2(81, -18) * u
	var l: Label = dot.get_child(0)
	l.add_theme_font_override("font", HudP1.RUSSO)
	l.add_theme_font_size_override("font_size", HudP1.fpx(12.5, u * 3.0))
	l.size = dot.size
	l.position = Vector2.ZERO
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


static func shine(ci: CanvasItem, c: Vector2, r: float) -> void:
	## The glass over a round goo window: light from above, fading to nothing at the middle.
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var rr := r - 1.0
	for i in range(25):
		var a := PI + PI * i / 24.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
		cols.append(Color(1, 1, 1, 0.34 * pow(-sin(a), 1.5) + 0.01))
	ci.draw_polygon(pts, cols)
	for i in range(25):                                    # ... and the goo deeper towards the foot
		var a := PI * i / 24.0
		pts[i] = c + Vector2(cos(a), sin(a)) * rr
		cols[i] = Color(0.08, 0.0, 0.06, 0.42 * sin(a))
	ci.draw_polygon(pts, cols)


static func goo_shape(r: float, foot: float, soft: float) -> PackedVector2Array:
	## A circle about RING_C cut flat at y = foot (skill px), its two lower corners rounded by `soft`.
	var h := foot - RING_C.y
	var cy := h - soft                                     # the corner circles touch the flat foot and, from inside, the big circle
	var cx := sqrt(maxf((r - soft) * (r - soft) - cy * cy, 0.0))
	var a := atan2(cy, cx)
	var pts := PackedVector2Array()
	for i in range(65):                                    # over the top, from the left corner to the right one
		var t := lerpf(PI - a, TAU + a, i / 64.0)
		pts.append(RING_C + Vector2(cos(t), sin(t)) * r)
	for i in range(1, 9):
		var t := lerpf(a, PI / 2.0, i / 8.0)
		pts.append(RING_C + Vector2(cx, cy) + Vector2(cos(t), sin(t)) * soft)
	for i in range(8):
		var t := lerpf(PI / 2.0, PI - a, i / 8.0)
		pts.append(RING_C + Vector2(-cx, cy) + Vector2(cos(t), sin(t)) * soft)
	return pts


static func goo_window(ci: CanvasItem, o: Vector2, u: float, lvl: float, col: Color, t: float) -> void:
	## The skill's goo: dark glass, the goo up to lvl with its lit surface, deeper towards the foot, light from above. All of it inside
	## goo_shape: nothing lies on the ring, its ticks or the plate.
	var foot := PILL_Y - GOO_GAP
	var top := RING_C.y - GOO_R
	var shape := goo_shape(GOO_R, foot, 9.0)
	var xf := Transform2D(0.0, Vector2(u, u), 0.0, o)
	ci.draw_colored_polygon(xf * shape, Color(12.0 / 255.0, 10.0 / 255.0, 8.0 / 255.0))
	if lvl > 0.0:
		var y := foot - (foot - top) * clampf(lvl, 0.0, 1.0)
		var wave := PackedVector2Array()
		for i in range(33):
			var x := RING_C.x - GOO_R - 1.0 + (GOO_R * 2.0 + 2.0) * i / 32.0
			wave.append(Vector2(x, y + (4.0 * sin((x - RING_C.x) / 9.6 + 0.8 + t * 2.0) if lvl < 0.999 else -9.0)))
		var body := Color(col.r * 0.85, col.g * 0.85, col.b * 0.85)
		var below := wave.duplicate()
		below.append(Vector2(RING_C.x + GOO_R + 1.0, foot + 2.0))
		below.append(Vector2(RING_C.x - GOO_R - 1.0, foot + 2.0))
		for part in Geometry2D.intersect_polygons(shape, below):
			var cols := PackedColorArray()
			for q in part:
				cols.append(body.lerp(Color(body.r * 0.52, body.g * 0.46, body.b * 0.52), smoothstep(RING_C.y - 10.0, foot, q.y)))
			ci.draw_polygon(xf * part, cols)
		if lvl < 0.999:
			for line in Geometry2D.intersect_polyline_with_polygon(wave, goo_shape(GOO_R - 1.5, foot - 1.5, 8.0)):
				if line.size() >= 2:
					ci.draw_polyline(xf * line, Color(minf(col.r + 0.31, 1.0), minf(col.g + 0.31, 1.0), minf(col.b + 0.31, 1.0), 0.8), maxf(1.0, 3.0 * u), true)
	var glass := PackedVector2Array()                      # the light on the glass, gone at the middle
	var gc := PackedColorArray()
	for i in range(25):
		var a := PI + PI * i / 24.0
		glass.append(RING_C + Vector2(cos(a), sin(a)) * (GOO_R - 1.0))
		gc.append(Color(1, 1, 1, 0.34 * pow(-sin(a), 1.5) + 0.01))
	ci.draw_polygon(xf * glass, gc)
	ci.draw_arc(o + RING_C * u, (GOO_R - 8.0) * u, deg_to_rad(205.0), deg_to_rad(285.0), 20, Color(1, 1, 1, 0.42), maxf(1.0, 3.5 * u), true)
	var edge := xf * shape                                 # the polygons' own edge has no soft pixels
	edge.append(edge[0])
	ci.draw_polyline(edge, Color(0.02, 0.016, 0.02, 0.9), maxf(1.0, 1.6 * u), true)


static func topkey(b: Button) -> void:
	smooth(b)
	var d := minf(KEY * Hud12.px(b.get_viewport_rect().size), b.size.x)   # (the touch stays 44 pt where the HUD shrinks, the key does not grow)
	piece(b, "key-round", Rect2((b.size - Vector2(d, d)) / 2.0, Vector2(d, d)), d / 132.0, Color(0.8, 0.8, 0.8) if b.button_pressed or b.is_hovered() else Color.WHITE)


# ------------------------------------------------------------------------------------------------ the skills

static func draw_skill(sl) -> void:
	## charging = the goo and the seat ring grow, the seconds; READY = full, gold ring and word; ARMED = the pill lit in the seat colour;
	## refused tap = red; not usable = dimmed + padlock.
	smooth(sl)
	var dock = sl.dock
	var u: float = sl.size.x / 246.0
	var k := u * 3.0
	var off: bool = sl.id == "" or not dock.sim.abilities_on or dock.sim.over
	var armed: bool = dock.armed == sl.index
	var full: bool = sl.is_ready or sl.fires > 0 or armed
	var goo: Color = Hud12.goo_of(str(dock.human), dock.sim)
	var seat: Color = Rules.seat_color(str(dock.human))
	var o := SKILL_AT * u
	var dim := Color(0.55, 0.55, 0.55) if off else Color.WHITE
	var c: Color = HudNoir.ENEMY if sl.warn > 0.0 else seat
	var lit := maxf(1.0 if armed else 0.0, sl.warn)
	if lit > 0.0:                                          # the soft light round the armed pill
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(c, 0.35 * lit)
		sb.set_corner_radius_all(int(50.0 * u))
		sb.shadow_color = Color(c, 0.45 * lit)
		sb.shadow_size = int(26.0 * u)
		sl.draw_style_box(sb, Rect2(o + PILL.position * u, PILL.size * u).grow(3.0 * u))
	piece(sl, "skill", Rect2(o, Vector2(216, 255) * u), u, dim)
	if lit > 0.0:                                          # Astra's neutral lit pill in that colour
		sl.draw_texture_rect_region(tex("skill-armed"), Rect2(o + Vector2(0, PILL_Y) * u, Vector2(216, 255.0 - PILL_Y) * u), Rect2(0, PILL_Y, 216, 255.0 - PILL_Y),
				Color(0.12 + c.r * 1.5, 0.12 + c.g * 1.5, 0.12 + c.b * 1.5, lit))
	var lvl: float = Hud12.vial_level(sl)
	goo_window(sl, o, u, lvl, Color(goo, 0.55) if off else goo, dock._t)
	var arc := deg_to_rad(RING_SPAN) * clampf(lvl, 0.0, 1.0)
	if arc > 0.01 and not off:
		var rc: Color = seat if armed or not full else HudP1.GOLD
		sl.draw_arc(o + RING_C * u, RING_R * u, deg_to_rad(RING_A0), deg_to_rad(RING_A0) + arc, 48, rc.lerp(Color.WHITE, sl.pulse * 0.6), 7.0 * u, true)
	var tx: Texture2D = HudSkin.skill_icon(sl.id)
	if tx:
		SkillDock.draw_icon_fit(sl, tx, o + GOO_C * u, 63.0 * u, Color.WHITE if full and not off else HudP1.DIM_INK * Color(1, 1, 1, 0.6 if off else 1.0))
	if off:
		HudLab._padlock(sl, o + (GOO_C + Vector2(28, 24)) * u, 6.0 * k)
	var state := "—"
	if full and not off and sl.fires <= 0:
		state = "READY"
	elif sl.fires > 0:
		state = "x%d" % sl.fires
	elif not off and sl.cd > 0.0:
		state = "%d" % int(ceil(sl.cd))
	var r1 := slot(SKILL_STATE[0], SKILL_STATE[1], SKILL_STATE[2], SKILL_STATE[3], u)
	var r2 := slot(SKILL_NAME[0], SKILL_NAME[1], SKILL_NAME[2], SKILL_NAME[3], u)
	r1.position += o
	r2.position += o
	words(sl, state, r1, 15.0, k, HudP1.GOLD if state == "READY" else Color(HudP1.INK, 0.55 if off else 1.0), HudP1.RUSSO)
	var nm := "—"
	if sl.id != "":
		nm = SkillDock.plate_name(" ".join(dock.name_lines(sl.id, r2.size.x)))
		if HudP1.RUSSO.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, HudP1.fpx(12.5, k)).x > r2.size.x:
			nm = SkillDock.plate_name(nm.get_slice(" ", 0))
	words(sl, nm, r2, 13.0, k, Color(HudP1.INK, 0.55 if off else 1.0), HudP1.RUSSO)


static func place_hint(dock) -> void:
	## The hint bar of an armed skill: as painted, wider only when the words need it, never under the rail or past the left edge.
	var pn: Control = dock.hint_panel
	if not pn.has_meta("i5"):
		pn.set_meta("i5", true)
		pn.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		dock.hint_label.visible = false
		pn.draw.connect(func(): HudI5.draw_hint(dock))
	var vp: Vector2 = dock.get_viewport_rect().size
	var u := Hud12.px(vp) / 3.0
	var ins := UiKit.safe_insets(vp)
	var room := Vector2(ins.x + 24.0 * u, dock.position.x - 12.0 * u)
	var w := clampf(HINT.size.x * u, 0.0, room.y - room.x)
	pn.size = Vector2(w, HINT.size.y * u)
	pn.position = Vector2(clampf((vp.x - w) / 2.0, room.x, room.y - w), vp.y - ins.w - (SCREEN.y - HINT.end.y) * u - pn.size.y)
	pn.queue_redraw()


static func draw_hint(dock) -> void:
	var pn: Control = dock.hint_panel
	smooth(pn)
	var u := pn.size.y / HINT.size.y
	var k := u * 3.0
	piece(pn, "hint-bar", Rect2(Vector2.ZERO, pn.size), u)
	var all: String = dock.hint_label.text
	var nm := all.get_slice("  ·  ", 0)
	var rest := "·  " + all.substr(nm.length() + 5)
	var room := pn.size.x - 56.0 * u
	var fs := HudP1.fpx(13.5, k)
	var gap := 30.0 * u
	var nw := 0.0
	var rw := 0.0
	while true:
		nw = HudP1.RUSSO.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		rw = HudP1.RAJ.get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if nw + gap + rw <= room or fs <= HudP1.fpx(12.5, k):
			break
		fs -= 1
	if nw + gap + rw > room:                               # a narrow screen: without "tap the slot again to cancel"
		rest = rest.get_slice("  ·  tap the slot", 0)
		rw = HudP1.RAJ.get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := (pn.size.x - nw - gap - rw) / 2.0
	var y := glass("hint-bar", Rect2(Vector2.ZERO, pn.size), u).get_center().y
	HudP1.text(pn, nm, Vector2(x, y), fs, Rules.seat_color(str(dock.human)), HudP1.RUSSO, -1)
	HudP1.text(pn, rest, Vector2(x + nw + gap, y), fs, HudP1.INK, HudP1.RAJ, -1)


# ------------------------------------------------------------------------------------------------ the machine's menu

static func layout_menu(hud, vp: Vector2) -> void:
	## Ring on the platform; the action keys on its arc, turned as little as needed from their painted side so they stay in the play
	## area and off every number; the card in the first corner (top left as painted) that hides neither the menu nor a number.
	var u := Hud12.px(vp) / 3.0
	var sim = hud.sim
	var cam: Camera3D = hud.main.cam
	var at: Vector2 = cam.unproject_position(sim.nodes[hud.inspector_id]["pos"])
	hud.inspector.position = at
	var acts: Array = hud.inspector_actions
	var n := acts.size()
	var relay := n >= 3
	var ks := 58.0 / 67.0 if relay else 1.0
	var dist := (271.5 if relay else 321.0) * u
	var step := 65.0 if relay else 49.0
	var home := 75.0 if relay else 0.0
	var ksz := KEY_SZ * u * ks
	var area: Rect2 = hud._inspector_bounds()
	var numbers: Array[Rect2] = []
	for nd in sim.nodes:
		if not sim.collapsed.get(nd["id"], false) and hud.main.vat_count != null:
			var sr: Rect2 = hud.main.vat_count.screen_rect(nd["id"], cam)
			if sr.has_area():
				numbers.append(sr)
	var key := [hud.inspector_id, n, at.round(), area, numbers.size(), hud.inspector.get_meta("card")]
	var lay: Dictionary = hud.get_meta("i5_menu", {})
	if lay.get("key") != key:
		var room := minf(minf(at.x, vp.x - at.x), minf(at.y, vp.y - at.y)) - 2.0 * u   # by the screen's edge the ring is drawn a little tighter
		lay = {"key": key, "relay": relay, "ring": minf(153.0 / 189.0 if relay else 1.0, maxf(room / (196.0 * u), 0.8))}
		var best := INF
		for q in range(72 * (4 if n == 2 else 1)):          # every turn; two keys also try opening wider, round a number between them
			var wide := (q / 72) * 8.0
			var b := home + (q % 72 / 2 + q % 2) * 5.0 * (1.0 if q % 2 == 0 else -1.0)
			var st := step + wide                                  # slanting, two keys would touch at the painted step: open it a little
			var rects := _key_rects(at, n, b, st, dist, ksz)
			while n == 2 and st < 70.0 and (rects[0] as Rect2).grow(3.0 * u).intersects(rects[1]):
				st += 1.0
				rects = _key_rects(at, n, b, st, dist, ksz)
			var cost := absf(b - home) * 0.4 + wide
			for r: Rect2 in rects:
				var lost := 1.0 - r.intersection(area).get_area() / r.get_area()
				cost += 90.0 + 600.0 * lost if lost > 0.001 else 0.0
				for sr in numbers:
					cost += _hides(r, sr)
			if cost < best:
				best = cost
				lay["base"] = b
				lay["step"] = st
				lay["keys"] = rects
		var ins := UiKit.safe_insets(vp)
		var cs := CARD * u
		var x1: float = hud.dock.position.x - 6.0 * u if hud.dock.visible else vp.x - ins.z - 22.0 * u
		var top := CARD_AT.y * u
		var low := vp.y - ins.w - 60.0 * u - cs.y                # over the map's name
		var ring_r := 196.0 * float(lay["ring"]) * u
		best = INF
		var x0 := ins.x + CARD_AT.x * u
		var tries := []                                      # along the top from the painted corner, then along the bottom
		for y in [top, low]:
			for j in range(9):
				tries.append(Vector2(lerpf(x0, x1 - cs.x, j / 8.0), y))
		for i in range(tries.size()):
			var r := Rect2(tries[i], cs)
			var cost := i * 2.0
			if at.distance_to(at.clamp(r.position, r.end)) < ring_r + 6.0 * u:   # the ring is round
				cost += 200.0
			for nd in sim.nodes:                             # never on a machine's middle (its tap)
				if not sim.collapsed.get(nd["id"], false) and r.has_point(cam.unproject_position(nd["pos"])):
					cost += 60.0
			for kr: Rect2 in lay["keys"]:
				if r.grow(3.0 * u).intersects(kr):
					cost += 200.0
			for sr in numbers:
				cost += _hides(r, sr)
			if cost < best:
				best = cost
				lay["card"] = r
		hud.set_meta("i5_menu", lay)
	var now: float = Time.get_ticks_msec() - hud._inspector_opened_ms
	for i in range(n):
		var w = acts[i]["button"]
		var r: Rect2 = lay["keys"][i]
		var t := clampf((now - i * 45.0) / 230.0, 0.0, 1.0)
		w.grow = 1.0 - pow(1.0 - t, 3.0)
		w.i5 = Rect2(Vector2.ZERO, r.size)
		w.custom_minimum_size = r.size
		w.size = r.size
		w.position = r.position - at
		for c in w.get_children():
			if c is CanvasItem:
				(c as CanvasItem).visible = false
	var card: Control = hud.inspector.get_meta("card")
	card.position = (lay["card"] as Rect2).position - at
	var hub: Control = hud.inspector.get_meta("close")
	hub.custom_minimum_size = Vector2.ONE * maxf(CARD_CLOSE.size.x * u, 44.0 / UiKit.pt_per_px(vp))
	hub.size = hub.custom_minimum_size
	hub.position = card.position + CARD_CLOSE.get_center() * u - hub.size / 2.0
	hud.inspector.move_child(hub, -1)
	hud._inspector_guides.queue_redraw()


static func on_number(main, r: Rect2) -> bool:
	for nd in main.sim.nodes:
		var sr: Rect2 = main.vat_count.screen_rect(nd["id"], main.cam)
		if sr.has_area() and r.intersects(sr):
			return true
	return false


static func _hides(r: Rect2, number: Rect2) -> float:
	## The cost of piece r over a machine's number: any real overlap weighs more than any turn of the keys.
	var part := r.grow(3.0).intersection(number).get_area() / number.get_area()
	return 80.0 + 300.0 * part if part > 0.0 else 0.0


static func _key_rects(at: Vector2, n: int, base: float, step: float, dist: float, ksz: Vector2) -> Array:
	var out := []
	for i in range(n):
		var a := deg_to_rad(base + key_off(i, n, step))
		out.append(Rect2(at + Vector2(cos(a), sin(a)) * dist - ksz / 2.0, ksz))
	return out


static func key_off(i: int, n: int, step: float) -> float:
	## Two keys: the first on top (-24.5); a relay's three: the first at +65 (140 deg), as painted.
	return (float(i) - (n - 1) / 2.0) * step * (-1.0 if n >= 3 else 1.0)


static func draw_ring(hud) -> void:
	var g: Control = hud._inspector_guides
	var lay: Dictionary = hud.get_meta("i5_menu", {})
	if lay.is_empty():
		return
	smooth(g)
	var u := Hud12.px(g.get_viewport_rect().size) / 3.0
	var s: float = lay["ring"]
	var d := Vector2(392, 392) * u * s
	piece(g, "machine-ring", Rect2(-d / 2.0, d), u * s)
	var n: int = (lay["keys"] as Array).size()
	lay["collars"] = []
	for i in range(n):
		var a := deg_to_rad(float(lay["base"]) + key_off(i, n, float(lay["step"])))
		var dir := Vector2(cos(a), sin(a))               # a short piece of the tube to the key, the same connector where it leaves the ring
		var from := 196.0 * u * s                        # the ring's outer edge
		var to := (((lay["keys"] as Array)[i] as Rect2).get_center() - g.global_position).length()
		var c := COLLAR * u
		g.draw_set_transform(dir * from, a)
		var long := maxf(to - from, 1.0)
		var tw := float(tex("tube-straight").get_width())
		tile(g, tex("tube-straight"), Rect2(0, -18.0 * u, long, 36.0 * u), Rect2(0, 0, minf(long / u, tw), 36),
				Vector2(float((HudI5Parts.REPEAT.get("tube-straight", {}) as Dictionary).get("x", 0)), 0), u)
		g.draw_texture_rect(tex("tube-collar"), Rect2(-1.0 * u, -c.y / 2.0, c.x, c.y), false)
		lay["collars"].append([g.global_position + dir * (from - 1.0 * u + c.x / 2.0), a])
	g.draw_set_transform(Vector2.ZERO)


const ACTION_NAME := [30.0, 111.5, 206.0, 44.0]        # an action key's name and its price, as slot() takes them
const ACTION_PRICE := [89.0, 168.5, 88.0, 44.0]
const SKILL_STATE := [35.0, 168.0, 178.0, 44.0]        # a skill key's READY / seconds and its name, from SKILL_AT
const SKILL_NAME := [31.0, 217.0, 186.0, 39.0]


static func words_on(w: Control, skill: bool) -> Array:
	## Where the words of an action key or a skill key stand on the screen (the tutorial's hand keeps clear of them).
	var u: float = w.size.x / (246.0 if skill else KEY_SZ.x)
	var out := []
	for s in ([SKILL_STATE, SKILL_NAME] if skill else [ACTION_NAME, ACTION_PRICE]):
		var r := slot(s[0], s[1], s[2], s[3], u)
		if skill:
			r.position += SKILL_AT * u
		out.append(w.get_global_transform() * r)
	return out


static var _airy := {}


static func airy(t: String, pt: float, k: float, maxw: float) -> Font:
	## RUSSO with air between the letters when the word has room for it (Daniele read GOOKET as "goket": its two O's touch).
	var gap := maxi(1, int(round(1.1 * k)))
	if not _airy.has(gap):
		var f := FontVariation.new()
		f.base_font = HudP1.RUSSO
		f.spacing_glyph = gap
		_airy[gap] = f
	return _airy[gap] if _airy[gap].get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, HudP1.fpx(pt, k)).x <= maxw else HudP1.RUSSO


static func draw_action(w) -> void:
	## One action key: the symbol, the short name, the price (red = too dear) or why not.
	smooth(w)
	var k := Hud12.px(w.get_viewport_rect().size)
	var u: float = w.size.x / KEY_SZ.x
	var lit: bool = not w.disabled and w.afford >= 1.0
	var hot: bool = w.is_hovered() or w.button_pressed
	w.modulate.a = clampf(w.grow * 1.5, 0.0, 1.0)
	piece(w, "action-key", Rect2(Vector2.ZERO, w.size), u, Color(1.25, 1.25, 1.25) if hot and lit else (Color.WHITE if lit else Color(0.72, 0.72, 0.72)))
	var ink: Color = (HudP1.GOLD if w.kind == "SWITCH" else HudP1.INK) if lit else HudP1.DIM_INK
	var ic: String = {"VAT": "F1_vat", "MACHINEGOON": "F2_missile", "LASER": "F3_laser", "FORGE": "F4_forge", "JUICER": "F4_forge"}.get(w.kind, "")
	var im := slot(105, 43, 56, 56, u).get_center()
	if ic != "":
		HudP1.ink_icon(w, HudP1.icon(ic), im, 62.0 * u, ink)
	else:
		var signed := RelaySign.WORDS.has(str(w.glyph))    # (360 / 5s: a ring with its knob, all of it inside the key's glass)
		w._icon(im + Vector2(0, 5.0 * u if signed else 0.0), (34.0 if signed else (42.0 if w.kind == "SWITCH" else 26.0)) * u, ink)
	var nm := str(Hud12.SHORT.get(w.kind, w.title))
	if w.kind in ["UPGRADE", "SWITCH"]:
		nm = str(w.title).get_slice(" ", 0)
	if RelaySign.WORDS.has(str(w.glyph)):             # (the sign says 360, or 5 s)
		nm = "TURN" if str(w.glyph) == "full" else "SWITCH"
	words(w, nm, slot(ACTION_NAME[0], ACTION_NAME[1], ACTION_NAME[2], ACTION_NAME[3], u), 13.0, k, HudP1.INK if lit else HudP1.DIM_INK, airy(nm, 13.0, k, 192.0 * u))
	var low: String = w.why if w.why != "" else str(w.cost).replace(" UNITS", "")
	var box := slot(ACTION_PRICE[0], ACTION_PRICE[1], ACTION_PRICE[2], ACTION_PRICE[3], u)
	var tw := HudP1.RAJ.get_string_size(low, HORIZONTAL_ALIGNMENT_LEFT, -1, HudP1.fpx(12.5, k)).x
	if tw > box.size.x - 8.0 * u:                          # FREE · 7.5 s, COOLDOWN: the long plate over the short one, same foot
		var pw := maxf(tw + 26.0 * u, 96.0 * u)
		box = Rect2((w.size.x - pw) / 2.0, w.size.y - 52.0 * u, pw, 52.0 * u)
		piece(w, "price-plate", box, u, Color.WHITE if lit else Color(0.72, 0.72, 0.72))
		box = glass("price-plate", box, u)
	var short_ := low.is_valid_int()
	HudP1.text(w, low, box.get_center(), HudP1.fpx(13.5 if short_ else 12.5, k), RED if w.afford < 1.0 else (HudP1.GOLD if lit else HudP1.DIM_INK), HudP1.RUSSO if short_ else HudP1.RAJ)


static func draw_close(hub) -> void:
	smooth(hub)
	var u: float = hub.size.x / 132.0
	piece(hub, "key-round", Rect2(Vector2.ZERO, hub.size), u, Color(1.3, 1.3, 1.3) if hub.is_hovered() or hub.button_pressed else Color.WHITE)
	var c: Vector2 = hub.size / 2.0
	for d in [Vector2(1, 1), Vector2(1, -1)]:
		hub.draw_line(c - d * 16.0 * u, c + d * 16.0 * u, HudP1.INK, 6.0 * u, true)


static func draw_card(hud, ci: Control) -> void:
	if hud.inspector_id < 0:
		return
	smooth(ci)
	var n: Dictionary = hud.sim.nodes[hud.inspector_id]
	var u: float = ci.size.x / CARD.x
	var k := u * 3.0
	piece(ci, "machine-card", Rect2(Vector2.ZERO, ci.size), u)
	var owner := str(n["owner"])
	var goo: Color = Hud12.goo_of(owner, hud.sim) if owner != "" else Color(0.75, 0.75, 0.75)
	var cap := maxf(float(hud.sim.node_cap(n)), 1.0)
	var f := clampf(float(n["units"]) / cap, 0.0, 1.0)
	var c := slot(32, 52, 106, 106, u).get_center()
	var hidden: bool = not hud.inspector_units.visible
	piece(ci, "key-round", Rect2(c - Vector2(53, 53) * u, Vector2(106, 106) * u), u * 106.0 / 132.0)
	HudP1.goo_socket(ci, c, 43.0 * u, 0.0 if hidden else f, goo, float(hud.sim.time), k)
	shine(ci, c, 43.0 * u)
	if str(n["relay"]) != "":                              # the relay's own sign, as on its pad and its key
		if hud.sim.relay_sign(n) != "":
			RelaySign.draw(ci, c, 33.0 * u, HudP1.INK, HudP1.RUSSO, hud.sim.relay_sign(n))
		else:
			HudP1.text(ci, str(Rules.RELAY_GLYPH.get(n["relay"], "")), c - Vector2(0, 2.0 * u), int(74.0 * u), HudP1.INK, hud.SYMBOL_FONT)
	else:
		HudP1.ink_icon(ci, HudP1.icon(str(HudP1.STRUCT_ICON.get(str(n["structure"]), "F24_ooze_mark"))), c, 62.0 * u, HudP1.INK)
	var head := str(hud.inspector_first.text).trim_prefix("·").strip_edges().to_upper()
	if hud.inspector_tier.visible and int(n["tier"]) > 0:
		head += " T%d" % int(n["tier"])
	var r := slot(151, 36.5, 282, 46, u)
	if HudP1.RUSSO.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, HudP1.fpx(12.5, k)).x > r.size.x:   # GOOKET LAUNCHER T3
		head = head.replace(Rules.GAT_CAPS, Rules.GAT_SHORT).get_slice(" + ", 0)
		if HudP1.RUSSO.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, HudP1.fpx(12.5, k)).x > r.size.x:   # ROTATION RELAY ran under the X
			head = head.trim_suffix(" RELAY")
	words(ci, head, r, 14.0, k, HudP1.INK, HudP1.RUSSO, -1)
	var building: bool = hud.inspector_progress.visible
	var sub := "HIDDEN" if hidden else "%d / %d UNITS" % [Rules.shown(float(n["units"])), Rules.shown(cap)]
	if building:
		sub = "%d s" % int(ceil(float(n["build_timer"])))
	words(ci, sub, slot(151, 88.5, 209, 44, u), 12.5, k, HudP1.TEAL, HudP1.RAJ, -1)
	var shields := NodeNoir.shield_count(float(n["armour_cap"])) if owner != "" else 0
	if shields > 0:
		NodeNoir.plain_shields(ci, slot(366, 89.5, 69, 39, u).get_center(), shields, float(n["armour"]), 11.0 * k, 2.0 * k, 1.2 * k, hud.inspector_col)
	var pr := slot(151, 142.5, 282, 21, u)
	var pt := Rect2(pr.position.x, pr.get_center().y - 12.6 * u, pr.size.x, 25.2 * u)     # the share tube at 60 %
	piece(ci, "share-tube", pt, u * 0.6)
	var v := clampf(float(hud.inspector_progress.value) / 100.0, 0.0, 1.0) if building else (0.0 if hidden else f)
	if v > 0.01:
		var fr := Rect2(pt.position + SHARE_FILL.position * 0.6 * u, Vector2(maxf((pr.size.x - 2.0 * SHARE_FILL.position.x * 0.6 * u) * v, 14.4 * u), 14.4 * u))
		ci.draw_colored_polygon(HudP1.round_rect_pts(fr, 7.1 * u), HudP1.GOLD if building else goo)
		ci.draw_rect(Rect2(fr.position + Vector2(6, 2.5) * u, Vector2(maxf(fr.size.x - 12.0 * u, 0.0), 2.5 * u)), Color(1, 1, 1, 0.35))


# ------------------------------------------------------------------------------------------------ the send ring (SendRing12._draw_art)

static func draw_send(sr, c: Vector2, accent: Color, goo: Color, units: float) -> void:
	smooth(sr)
	var u: float = sr.ppx / 3.0
	var o := c - Vector2(360, 360) * u
	var at := [Vector2(0, 0), Vector2(360, 0), Vector2(360, 360), Vector2(0, 360)]
	var name_box := [Vector2(133, 144), Vector2(143, 144), Vector2(143, 154), Vector2(133, 154)]
	var count_box := [Vector2(140, 197), Vector2(150, 197), Vector2(150, 207), Vector2(140, 207)]
	var pcs := ["send-25", "send-50", "send-75", "send-all"]
	for i in range(4):
		var on_it: bool = sr.pick == i + 1
		var p: Vector2 = o + at[i] * u
		piece(sr, pcs[i], Rect2(p, Vector2(360, 360) * u), u)
		var a: Vector2 = SendRing12.seg_angles(sr.lay, i)
		sr._goo(c, a, i, goo, on_it, 195.0 * u, 314.0 * u)
		if on_it:
			sr._lit_socket(c, a, accent, 195.0 * u, 314.0 * u)
		var b1 := slot(name_box[i].x, name_box[i].y, 116, 49, u)
		var b2 := slot(count_box[i].x, count_box[i].y, 102, 40, u)
		ring_word(sr, p + b1.get_center(), SendRing12.NAMES[i], 15.0, HudP1.INK, accent)
		ring_word(sr, p + b2.get_center(), "-%d" % Rules.shown(int(floorf(units * float(SendRing12.FRACTIONS[i])))), 12.5, accent.lerp(Color.WHITE, 0.6), accent)
	draw_centre(sr, centre_at(sr, c, u), accent, u)


static func ring_word(sr, p: Vector2, t: String, pt: float, col: Color, goo: Color) -> void:
	var fs := int(ceil(pt * sr.ppx - 0.01))
	var f: Font = HudP1.RUSSO
	var at := p + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0, UiKit.cap(f, fs) / 2.0)
	sr.draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, int(fs * 0.2)), Color(goo.darkened(0.88), 0.9))
	sr.draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	TextProbe.word(sr, t, at, f, fs, f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, Rect2(), 1)


static func draw_send_fan(sr, c: Vector2, accent: Color, goo: Color, units: float) -> void:
	## Near an edge: four of Astra's narrow sectors (67.5, 45 or 33.75 degrees each), turned round the centre; the words stay upright.
	smooth(sr)
	var u: float = sr.ppx / 3.0
	var step := rad_to_deg(float(sr.lay["span"])) / 4.0
	var n := "send-sector-67" if step > 60.0 else ("send-sector-45" if step > 40.0 else "send-sector-34")
	var t := tex(n)
	for i in range(4):
		var on_it: bool = sr.pick == i + 1
		var a: Vector2 = SendRing12.seg_angles(sr.lay, i)
		var m := (a.x + a.y) / 2.0
		sr.draw_set_transform(c, m + PI / 2.0)
		sr.draw_texture_rect(t, Rect2(-t.get_width() / 2.0 * u, -360.0 * u, t.get_width() * u, t.get_height() * u), false)
		sr.draw_set_transform(Vector2.ZERO)
		sr._goo(c, a, i, goo, on_it, 195.0 * u, 314.0 * u)
		if on_it:
			sr._lit_socket(c, a, accent, 195.0 * u, 314.0 * u)
		var p := c + Vector2(cos(m), sin(m)) * 250.0 * u
		ring_word(sr, p - Vector2(0, 22) * u, SendRing12.NAMES[i], 15.0, HudP1.INK, accent)
		ring_word(sr, p + Vector2(0, 25) * u, "-%d" % Rules.shown(int(floorf(units * float(SendRing12.FRACTIONS[i])))), 12.5, accent.lerp(Color.WHITE, 0.6), accent)
	draw_centre(sr, centre_at(sr, c, u), accent, u)


static func centre_at(sr, c: Vector2, u: float) -> Vector2:
	## The machine stays in sight inside the open ring: its number must be readable, so the disc moves aside, as little as needed
	## and always inside the ring's hole (the whole hole takes the finger, wherever the disc is drawn).
	var nums := []
	for nd in sr.main.sim.nodes:
		var r: Rect2 = sr.main.vat_count.screen_rect(nd["id"], sr.main.cam)
		if r.has_area():
			nums.append(r)
	var best := c
	var low := INF
	for i in range(12):
		for j in range(1 if i == 0 else 32):
			var p := c + Vector2.from_angle(TAU * j / 32.0 - PI / 2.0) * 10.0 * i * u
			var cost := 10.0 * i * u
			for r: Rect2 in nums:
				var gap := p.distance_to(p.clamp(r.position, r.end)) - 87.0 * u      # (the disc is 81, 2 pt of air)
				if gap < 0.0:
					cost += 1000.0 - gap * 10.0
			if not (sr.screen_bounds as Rect2).encloses(Rect2(p, Vector2.ZERO).grow(81.0 * u)):
				cost += 500.0
			if cost < low - 0.01:
				low = cost
				best = p
	return best


static func draw_centre(sr, c: Vector2, accent: Color, u: float) -> void:
	var cp := c - Vector2(81, 81) * u
	piece(sr, "send-centre", Rect2(cp, Vector2(162, 162) * u), u)
	if sr.pick == 0:
		sr.draw_arc(c, 76.0 * u, 0.0, TAU, 48, accent, 7.0 * u, true)
	ring_word(sr, cp + slot(34, 44, 126, 55, u).get_center(), "-%d" % sr.leaving(), 16.0, accent.lerp(Color.WHITE, 0.45), accent)
	ring_word(sr, cp + slot(49, 105, 96, 39, u).get_center(), sr._share_name(SendRing12.last_fraction), 12.5, HudP1.INK, accent)


# ------------------------------------------------------------------------------------------------ the chat window (online)

const CHAT := Rect2(1404, 216, 852, 534)

static func chat_skin(vp: Vector2, sim, roster: Dictionary, me: int) -> String:
	## Everything web/chat-ui.js needs to draw the window in Astra's shapes: its place in shares of the screen, the size of a shape px, the
	## shapes and fonts themselves, each player's word and colour. The typing stays the page's (a phone's keyboard needs a real field).
	var u := Hud12.px(vp) / 3.0
	var right := vp.x - UiKit.safe_insets(vp).z - SCREEN.x * u
	var img := {}
	var rep := {}                                         # a middle that repeats (CSS border-image)
	for n in ["panel-tab", "machine-card", "key-round", "key-oval", "chat-field"]:
		img[n] = "data:image/png;base64," + Marshalls.raw_to_base64((tex(n) as ImageTexture).get_image().save_png_to_buffer())
		var ax: Dictionary = HudI5Parts.REPEAT.get(n, {})
		rep[n] = "%s %s" % ["repeat" if ax.has("x") else "stretch", "repeat" if ax.has("y") else "stretch"]
	var who := {}
	var seen := []
	for id in roster:
		var f := str(roster[id]["faction"])
		seen.append(f)
		who[str(id)] = {"name": f.to_upper(), "color": "#" + Hud12.goo_of(str(_seat(roster, id)), sim).lightened(0.15).to_html(false)}
	if seen.size() > 1 and seen.count(seen[0]) > 1:      # the same goo twice: say who
		for id in roster:
			who[str(id)]["name"] = "YOU" if int(id) == me else "RIVAL"
	return JSON.stringify({"x": (right + CHAT.position.x * u) / vp.x, "y": CHAT.position.y * u / vp.y, "u": u / vp.y, "w": CHAT.size.x, "h": CHAT.size.y,
			"img": img, "rep": rep, "who": who, "head": Marshalls.raw_to_base64((HudP1.RUSSO as FontFile).data), "body": Marshalls.raw_to_base64((HudP1.RAJ as FontFile).data)})


static func _seat(roster: Dictionary, id) -> String:
	return ["A", "B", "C", "D"][clampi(int(roster[id]["slot"]), 0, 3)]
