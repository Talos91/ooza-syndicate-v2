class_name HudP1
extends RefCounted
## THE ONE IN-GAME HUD, style P1 (Daniele 2026-12-03 / 12-04: layout HUD-A "they look good, no extra 15%", geometry G1 "Yes, lock
## G1", style P1 "Yes, lock P1"; answer to his 0.31.0 note "they are actually 3 slightly different interfaces and the skill plate
## are a bit too tight"). Handoff References/UI direction 2026-12 - 3.0 remake/round-05-hud-vat-bezels/hud/BUILD-HANDOFF-HUD.md,
## parts delivery/P1 (parts.json, 2 px per pt) copied 1:1 into assets/ui/hudp1. ONE material for every HUD piece: the top bar
## (420 x 56 pt, centred), the unit portraits' frames (81 x 64), the 44 pt PAUSE / SOUND keys, the skill plates (82 x 86 - ONE plate art for
## every state, Daniele 12-04: the state is the game's overlays only), the status line inside the bar (CATCH-UP / LAST STAND)
## and the dark node card (210 x 72). The parts are opaque: the game draws its words, icons, avatars, goo and tints over them.
## Colour: the player's ONE MAIN COLOUR (Daniele 12-02; Rules.seat_color) for goo, quotas, avatar rings and ARMED; gold = READY.
## Hud12 keeps the zones / pit / keys / dock plumbing; HudP1.on() swaps its pieces. `--hud-12` = the round-12 look.

const DIR := "res://assets/ui/hudp1/"
const ICONS := "res://assets/ui/round3/icons/"
const PX := 2.0                                   # source px per pt
const FLOOR_PT := 12.5                            # the project's text floor (the handoff's 11 pt lines are drawn at 12.5)
# parts.json places at 812 x 375 pt
const BAR := Vector2(420, 56)                     # TOP-BAR, y 4, centred on the screen (x 196 at 812)
const BAR_Y := 4.0
# LIVING UNIT PORTRAITS (Daniele 2026-12-25: no AI screens in the bar, "increase size of your faction frame"): the bronze frame of the
# former AI screens (9-sliced) over each end of the bar and its old 38 pt socket: 81 x 64 pt, y 1..65 (the map's pit starts at 66).
const FACE_H := 64.0
const FACE_Y := -3.0                              # in the bar (y 4)
const FACE_IN := 51.0                             # its inner edge, from the bar's end (the words start at 54)
const FACE_OVER := 30.0                           # how far it stands out past the bar's end; less where a key or a cut-out is near (face_over)
const FACE_OVER_MIN := 6.0
const FACE_GAP := 4.0                             # pt kept to the keys (= the keys' own gap)
const FACE_BEZEL := 4.5
const BAR_YOU := [Vector2(54, 17), Vector2(366, 17)]          # YOU (left-aligned) / RIVAL (right-aligned), middle y
const BAR_QUOTA := [Vector2(54, 35), Vector2(366, 35)]
const BAR_CLOCK := Vector2(210, 15)
const BAR_TUBE := Rect2(150, 27, 120, 11)
const BAR_STATUS := Vector2(210, 47)              # the status line's middle (slot 150, 40, 120 x 14)
const KEY := 44.0                                 # KEY-UTIL: SOUND at (766, 10), PAUSE at (718, 10) = right edge 2, gap 4
const KEY_Y := 10.0
const KEY_EDGE := 2.0
const KEY_GAP := 4.0
const PLATE := Vector2(82, 86)                    # SKILL-PLATE at (724, 66 / 160 / 254) = right edge 6, gap 8
const RAIL_Y := 66.0
const RAIL_GAP := 8.0
const RAIL_EDGE := 6.0
const SOCKET := Vector2(41, 26)                   # the socket's centre; goo radius 18
const SOCKET_R := 18.0
const PLATE_ICON_PT := 21.0
const PLATE_STATE_Y := 57.0                       # row 1 (READY / the count) middle
const PLATE_NAME_Y := 73.5                        # row 2 (the name) middle
const PLATE_ROW_W := 70.0
const CARD := Vector2(210, 72)                    # NODE-CARD
const CARD_SOCKET := Vector2(30, 36)
const CARD_SOCKET_R := 18.0
const CARD_BAR := Rect2(58, 52, 138, 8)
const CARD_TITLE := Rect2(58, 8, 140, 20)
const CARD_SUB := Rect2(58, 30, 140, 16)
# inks (handoff): ivory #F2E6D0, teal #46D6E6, gold READY / upgrade, bronze charging, green CATCH-UP
const INK := Color("f2e6d0")
const TEAL := Color("46d6e6")
const GOLD := Color(240.0 / 255.0, 200.0 / 255.0, 70.0 / 255.0)
const BRONZE := Color(150.0 / 255.0, 110.0 / 255.0, 64.0 / 255.0)
const CLOCK_INK := Color(1.0, 240.0 / 255.0, 205.0 / 255.0)
const GOOD := Color(110.0 / 255.0, 235.0 / 255.0, 150.0 / 255.0)
const DIM_INK := Color(200.0 / 255.0, 190.0 / 255.0, 175.0 / 255.0)
const LOCKED := 0.55                              # a locked plate: the same art modulated to ~55 %
const RUSSO := preload("res://assets/fonts/RussoOne-Regular.ttf")
const RAJ := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const STRUCT_ICON := {"vat": "F1_vat", "machinegoon": "F2_machinegoon", "laser": "F3_laser", "forge": "F4_forge",
		"monster_hub": "F5_monster_hub"}

static var _tex := {}


static func on() -> bool:
	if "--hud-12" in OS.get_cmdline_user_args():
		return false
	return tex("TOP-BAR-420x56pt") != null and Hud12.on()


static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		var p := (n if n.begins_with("res://") else DIR + n + ".png")
		_tex[n] = load(p) if ResourceLoader.exists(p) else null
	return _tex[n]


static func icon(n: String) -> Texture2D:
	return tex(ICONS + n + ".png")


static func fpx(pt: float, k: float) -> int:
	## A font size in px for pt (never under the floor).
	return int(round(maxf(pt, FLOOR_PT) * k))


# ------------------------------------------------------------------------------------------------ zones (Hud12.zones swaps these)

static func zones(vp: Vector2, d: Dictionary) -> void:
	## The P1 places (screen px) over Hud12.zones' dictionary: bar, portraits, keys, rail.
	if HudI5.on():                                   # TEST (--hud-i5): Astra's flat shapes
		HudI5.zones(vp, d)
		return
	var k := Hud12.px(vp)
	var ins := UiKit.safe_insets(vp)
	var r := vp.x - ins.z
	var cx := vp.x / 2.0
	d["nav"] = Rect2(cx - BAR.x * k / 2.0, BAR_Y * k, BAR.x * k, BAR.y * k)
	for i in range(3):
		d["key%d" % i] = Rect2(r - (KEY_EDGE + KEY + i * (KEY + KEY_GAP)) * k, KEY_Y * k, KEY * k, KEY * k)
	for i in range(3):
		d["skill%d" % i] = Rect2(r - (RAIL_EDGE + PLATE.x) * k, (RAIL_Y + i * (PLATE.y + RAIL_GAP)) * k, PLATE.x * k, PLATE.y * k)
	var over := face_over(vp, 2, d)
	for i in range(2):
		var f := face_rect(i, over)
		d["face_l" if i == 0 else "face_r"] = Rect2((d["nav"] as Rect2).position + f.position * k, f.size * k)


static func face_over(vp: Vector2, keys: int, z := {}) -> float:
	## How far (pt) the portraits may stand out past the bar's ends: clear of the leftmost of `keys` top keys and of the cut-out, the
	## same on both sides.
	if z.is_empty():
		z = Hud12.zones(vp)
	var k := Hud12.px(vp)
	var bar: Rect2 = z["nav"]
	var ins := UiKit.safe_insets(vp)
	var left_key := vp.x - ins.z - (KEY_EDGE + keys * KEY + (keys - 1) * KEY_GAP) * k
	var room := minf(left_key - FACE_GAP * k - bar.end.x, bar.position.x - ins.x)
	return clampf(room / k, FACE_OVER_MIN, FACE_OVER)


static func face_rect(i: int, over: float) -> Rect2:
	## Portrait i's frame (0 yours, 1 the rival's) in bar pt.
	return Rect2(-over if i == 0 else BAR.x - FACE_IN, FACE_Y, FACE_IN + over, FACE_H)


static func draw_face_frame(ci: CanvasItem, r: Rect2, k: float, seat_col: Color, out: bool) -> void:
	## The bronze frame (AI-SCREEN-84x52pt, its corners kept) and the player's neon line round the window.
	var t := tex("AI-SCREEN-84x52pt")
	var m := 16.0                                     # source px of a corner (screws and the window's round corner)
	var d := m / PX * k
	var sx := [0.0, m, t.get_size().x - m, t.get_size().x]
	var sy := [0.0, m, t.get_size().y - m, t.get_size().y]
	var dx := [r.position.x, r.position.x + d, r.end.x - d, r.end.x]
	var dy := [r.position.y, r.position.y + d, r.end.y - d, r.end.y]
	for a in range(3):
		for b in range(3):
			ci.draw_texture_rect_region(t, Rect2(dx[a], dy[b], dx[a + 1] - dx[a], dy[b + 1] - dy[b]),
					Rect2(sx[a], sy[b], sx[a + 1] - sx[a], sy[b + 1] - sy[b]))
	var ring := round_rect_pts(r.grow(-(FACE_BEZEL - 0.5) * k), 4.5 * k)
	ring.append(ring[0])
	ci.draw_polyline(ring, Color(seat_col, 0.3 if out else 0.9), maxf(1.0, 1.2 * k), true)


# ------------------------------------------------------------------------------------------------ drawing helpers

static func glow_text(ci: CanvasItem, txt: String, c: Vector2, fs: int, col: Color, font: Font, k: float, align := 0) -> void:
	## A line with a soft glow in its own colour (the mock's 3 pt blur): two wide faint outlines under it. align -1 left, 0 centre,
	## 1 right (c = that end's middle).
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x: float = c.x - w / 2.0 if align == 0 else (c.x if align < 0 else c.x - w)
	var p := Vector2(x, c.y + UiKit.cap(font, fs) / 2.0)
	ci.draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, int(round(6.0 * k))), Color(col, 0.10))
	ci.draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, int(round(3.0 * k))), Color(col, 0.22))
	ci.draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func text(ci: CanvasItem, txt: String, c: Vector2, fs: int, col: Color, font: Font, align := 0) -> void:
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x: float = c.x - w / 2.0 if align == 0 else (c.x if align < 0 else c.x - w)
	var at := Vector2(x, c.y + UiKit.cap(font, fs) / 2.0)
	ci.draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	TextProbe.word(ci, txt, at, font, fs, w, Rect2(), 0 if align < 0 else 1)


static func fit(txt: String, pt: float, k: float, maxw: float, font: Font) -> int:
	return HudLab.fit_px(txt, maxf(pt, FLOOR_PT) * k, maxw, font, FLOOR_PT * k)


static func ink_icon(ci: CanvasItem, t: Texture2D, c: Vector2, side: float, col: Color) -> void:
	## A white icon (round3) tinted, its canvas `side` px square centred on c.
	if t == null:
		return
	ci.draw_texture_rect(t, Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side)), false, col)


static func circle_pts(c: Vector2, r: float, n := 48) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(n):
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


static func round_rect_pts(r: Rect2, rad: float, n := 6) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cs := [[r.end.x - rad, r.end.y - rad, 0.0], [r.position.x + rad, r.end.y - rad, PI / 2.0],
			[r.position.x + rad, r.position.y + rad, PI], [r.end.x - rad, r.position.y + rad, PI * 1.5]]
	for c in cs:
		for i in range(n + 1):
			var a: float = c[2] + PI / 2.0 * i / n
			pts.append(Vector2(c[0], c[1]) + Vector2(cos(a), sin(a)) * rad)
	return pts


static func picture(ci: CanvasItem, t: Texture2D, r: Rect2, rad: float, mod := Color.WHITE, src := Rect2()) -> void:
	## A texture cover-cropped (or its src region) into a rounded rect (a textured polygon: clipped, no shader).
	if t == null:
		return
	var ts := t.get_size()
	if src.size == Vector2.ZERO:
		var want := r.size.x / r.size.y
		src = Rect2(0, 0, ts.x, ts.y)
		if ts.x / ts.y > want:
			src = Rect2((ts.x - ts.y * want) / 2.0, 0, ts.y * want, ts.y)
		else:
			src = Rect2(0, (ts.y - ts.x / want) / 2.0, ts.x, ts.x / want)
	var pts := round_rect_pts(r, rad)
	var uvs := PackedVector2Array()
	for q in pts:
		var u := (q - r.position) / r.size
		uvs.append((src.position + u * src.size) / ts)
	ci.draw_colored_polygon(pts, mod, uvs, t)


static func goo_strip(c: Vector2, rr: float, wave: PackedVector2Array) -> Array:
	## [points, triangle indices] of the part of a circle that lies under a wave (left to right), or [] when none does.
	var pts := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := 32
	var x0 := wave[0].x
	var dx := (wave[wave.size() - 1].x - x0) / (wave.size() - 1)
	var any := false
	for i in range(n + 1):
		var a := PI * i / n
		var x := c.x - rr * cos(a)
		var half := rr * sin(a)
		var u := clampf((x - x0) / dx, 0.0, wave.size() - 1.001)
		var y := lerpf(wave[int(u)].y, wave[int(u) + 1].y, u - int(u))
		var top := clampf(y, c.y - half, c.y + half)
		any = any or c.y + half - top > 0.01
		pts.append(Vector2(x, top))
		pts.append(Vector2(x, c.y + half))
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k, k - 1, k + 1])
	return [pts, idx] if any else []


static func goo_socket(ci: CanvasItem, c: Vector2, rr: float, frac: float, col: Color, t: float, k: float) -> void:
	## A round glass socket: dark glass, the goo up to frac with a wavy lit meniscus, a soft glow, a glass highlight (hud_pop.py).
	if frac > 0.0:
		for i in range(3):                             # the glow round it
			ci.draw_circle(c, rr * (1.08 + 0.12 * i), Color(col, 0.10 * frac))
	ci.draw_circle(c, rr, Color(12.0 / 255.0, 10.0 / 255.0, 8.0 / 255.0, 1.0))
	if frac > 0.0:
		var lvl := c.y + rr - 2.0 * rr * clampf(frac, 0.0, 1.0)
		var wave := PackedVector2Array()
		var steps := 24
		for i in range(steps + 1):
			var x := c.x - rr - 1.0 + (2.0 * rr + 2.0) * i / steps
			wave.append(Vector2(x, lvl + 1.6 * k * sin((x - c.x) / (3.2 * k) + 0.8 + t * 2.0)))
		# The goo is a strip of triangles under the wave, laid out by hand. (It was the circle cut by the wave with
		# intersect_polygons: the cut left hair-thin slivers and doubled points that draw_colored_polygon could not
		# triangulate - "Invalid polygon data" - mostly at a low level.)
		var body := Color(col.r * 0.85, col.g * 0.85, col.b * 0.85, 1.0)
		var strip := goo_strip(c, rr, wave)
		if not strip.is_empty():
			var cols := PackedColorArray()
			cols.resize(strip[0].size())
			cols.fill(body)
			RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), strip[1], strip[0], cols)
		if frac < 0.999:                               # the lit surface
			var lit := PackedVector2Array()
			for q in wave:
				var dx := q.x - c.x
				if absf(dx) < rr and absf(q.y + 1.5 * k - c.y) < rr:
					var lim := sqrt(maxf(rr * rr - pow(q.y + 1.5 * k - c.y, 2.0), 0.0))
					if absf(dx) <= lim:
						lit.append(q + Vector2(0, 1.5 * k))
			if lit.size() >= 2:
				ci.draw_polyline(lit, Color(minf(col.r + 0.31, 1.0), minf(col.g + 0.31, 1.0), minf(col.b + 0.31, 1.0), 0.8), maxf(1.0, 1.0 * k), true)
	ci.draw_arc(c, rr - 3.0 * k, deg_to_rad(200.0), deg_to_rad(290.0), 14, Color(1, 1, 1, 0.47), maxf(1.0, 1.5 * k), true)


static func tube(ci: CanvasItem, r: Rect2, share: float, left: Color, right: Color, k: float) -> void:
	## The score tube: the two seats' goo meeting at the front (your share of the units), a glass highlight, a glow.
	var rad := r.size.y / 2.0
	var x := r.position.x + r.size.x * clampf(share, 0.0, 1.0)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(12.0 / 255.0, 10.0 / 255.0, 8.0 / 255.0, 1.0)
	bg.set_corner_radius_all(int(round(rad)))
	bg.anti_aliasing = true
	ci.draw_style_box(bg, r)
	var inner := r.grow(-1.0 * k)
	var tube_pts := round_rect_pts(inner, inner.size.y / 2.0)
	var lp := PackedVector2Array([Vector2(inner.position.x - 1, inner.position.y - 1), Vector2(x, inner.position.y - 1),
			Vector2(x, inner.end.y + 1), Vector2(inner.position.x - 1, inner.end.y + 1)])
	var rp := PackedVector2Array([Vector2(x, inner.position.y - 1), Vector2(inner.end.x + 1, inner.position.y - 1),
			Vector2(inner.end.x + 1, inner.end.y + 1), Vector2(x, inner.end.y + 1)])
	for part in Geometry2D.intersect_polygons(tube_pts, lp):
		ci.draw_colored_polygon(part, left)
	for part in Geometry2D.intersect_polygons(tube_pts, rp):
		ci.draw_colored_polygon(part, right)
	if share > 0.01 and share < 0.99:                  # the front: a 2 pt lit divider where the goos meet
		ci.draw_rect(Rect2(x - 1.0 * k, r.position.y - 1.5 * k, 2.0 * k, r.size.y + 3.0 * k), Color(1.0, 0.95, 0.9, 0.95))
	ci.draw_line(Vector2(r.position.x + rad, r.position.y + 2.0 * k), Vector2(r.end.x - rad, r.position.y + 2.0 * k),
			Color(1, 1, 1, 0.43), maxf(1.0, 1.0 * k), true)
	var rim := StyleBoxFlat.new()
	rim.draw_center = false
	rim.set_border_width_all(maxi(1, int(round(1.0 * k))))
	rim.border_color = Color(INK, 0.55)
	rim.set_corner_radius_all(int(round(rad + 1.0 * k)))
	rim.anti_aliasing = true
	ci.draw_style_box(rim, r.grow(1.0 * k))


# ------------------------------------------------------------------------------------------------ the top bar (Hud12.Nav._draw)

static func draw_bar(nav) -> void:
	## TOP-BAR 420 x 56: the two living unit portraits' frames over its ends (UnitFace draws the units), YOU / RIVAL teal, QUOTA 15 pt in the
	## seat colour with a soft glow, the clock 17 pt, the score tube (the two seats' goo meeting), the status line (y + 47):
	## LAST STAND gold (E22) or CATCH-UP green (E21).
	if HudI5.on():                                   # TEST (--hud-i5): Astra's flat shapes
		HudI5.draw_bar(nav)
		return
	var s: float = nav.size.x / BAR.x
	var hud = nav.hud
	var sim = hud.sim
	nav.draw_texture_rect(tex("TOP-BAR-420x56pt"), Rect2(Vector2.ZERO, nav.size), false)
	var me: String = nav.me
	var foe: String = nav.foe
	for i in range(2):
		var seat: String = me if i == 0 else foe
		var out: bool = sim.factions.has(seat) and hud._seat_out(seat)
		var main_col: Color = Rules.seat_color(seat)
		var fr := face_rect(i, nav.over)
		draw_face_frame(nav, Rect2(fr.position * s, fr.size * s), s, main_col, out)
		var al: int = -1 if i == 0 else 1
		text(nav, "YOU" if i == 0 else "RIVAL", BAR_YOU[i] * s, fpx(11.0, s), TEAL, RAJ, al)
		if Rules.quota:
			var q := "QUOTA %d" % int(sim.quota_of(seat))
			var pop: float = float(nav.qpop[i]) if nav.get("qpop") != null else 0.0   # J4: the number ticks when it changes
			var qc := Color(main_col.lightened(0.15).lerp(Color.WHITE, 0.45 * pop), 0.5 if out else 1.0)
			glow_text(nav, q, BAR_QUOTA[i] * s, int(round(fit(q, 15.0, s, 80.0 * s, RUSSO) * (1.0 + (0.10 * sin(PI * (1.0 - pop)) if pop > 0.0 else 0.0)))), qc, RUSSO, s, al)
	var t: float = float(sim.time)
	var cp: float = float(nav.cpop) if nav.get("cpop") != null else 0.0   # J4 slice 3: the last 10 s before a stage pulse
	var cfs: int = int(round(fpx(17.0, s) * (1.0 + float(Juice.CLOCK_PULSE["amp"]) * cp * cp)))
	glow_text(nav, "%02d:%02d" % [int(t) / 60, int(t) % 60], BAR_CLOCK * s, cfs, CLOCK_INK.lerp(GOLD, 0.75 * cp), RUSSO, s)
	tube(nav, Rect2(BAR_TUBE.position * s, BAR_TUBE.size * s), nav.share, Hud12.goo_of(me, sim), Hud12.goo_of(foe, sim), s)
	var st: Dictionary = status(hud)
	if st.is_empty():
		return
	var fs: int = fit(st["text"], 11.0, s, 150.0 * s, RAJ)
	var tw: float = RAJ.get_string_size(st["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var sp: float = float(nav.spop) if nav.get("spop") != null else 0.0   # J4 slice 2: slides up 8 pt with the fade in
	var a: float = float(st["a"]) * (1.0 - sp)
	var c: Vector2 = BAR_STATUS * s + Vector2(7.0 * s, 8.0 * s * sp * sp)
	glow_text(nav, st["text"], c, fs, Color(st["col"], a), RAJ, s)
	ink_icon(nav, icon(st["icon"]), Vector2(c.x - tw / 2.0 - 10.0 * s, c.y), 12.0 * s, Color(st["col"], a))


static func status(hud) -> Dictionary:
	## The status line inside the bar: the game's status text (the Last Stand countdown) in gold, else CATCH-UP in green while
	## your side's vats make +15 % (the tag's own fade). hud.p1_force_status = a shot's override ("catchup" / any line).
	var force: String = str(hud.get("p1_force_status")) if hud.get("p1_force_status") != null else ""
	var t: String = hud.status_label.text if hud.status_label else ""
	if force != "" and force != "catchup":
		t = force
	if t != "":
		return {"text": t.to_upper(), "col": GOLD, "icon": "E22_last_stand", "a": 1.0}
	var a: float = hud.catchup_tag.modulate.a if hud.catchup_tag else 0.0
	if force == "catchup":
		a = 1.0
	if a > 0.0:
		return {"text": "CATCH-UP +%d %%" % int(round((Rules.CATCHUP_PRODUCTION - 1.0) * 100.0)), "col": GOOD, "icon": "E21_upgrade", "a": a}
	return {}


# ------------------------------------------------------------------------------------------------ the top keys

static func topkey_face(b: Button, name: String, off := false) -> void:
	## KEY-UTIL 44 x 44: PAUSE (D7, 18 pt), SOUND (ICON-SOUND, 20 pt; off = struck through red), DEBUG / CHAT words.
	var r := Rect2(Vector2.ZERO, b.size)
	var k := b.size.x / KEY
	var pressed := b.button_pressed or b.is_hovered()
	if HudI5.on():
		HudI5.topkey(b)
	else:
		b.draw_texture_rect(tex("KEY-UTIL-44x44pt"), r, false, Color(0.85, 0.85, 0.85) if pressed else Color.WHITE)
	var c := r.get_center()
	if name == "PAUSE":
		ink_icon(b, icon("D7_pause"), c, 18.0 * k, INK)
	elif name == "MUTE":
		# the speaker in ivory (ICON-SOUND is dark ink: unreadable on the dark key); off = the waves out, a red slash over it
		var o := c + Vector2(-3.0 * k, 0.0)
		var w := maxf(1.5, 2.0 * k)
		var spk := PackedVector2Array([o + Vector2(-5.5, -2.8) * k, o + Vector2(-2.3, -2.8) * k, o + Vector2(2.0, -7.0) * k,
				o + Vector2(2.0, 7.0) * k, o + Vector2(-2.3, 2.8) * k, o + Vector2(-5.5, 2.8) * k])
		b.draw_colored_polygon(spk, Color(INK, 0.8) if off else INK)
		if off:
			b.draw_line(c + Vector2(-8, -8) * k, c + Vector2(8, 8) * k, Color(1.0, 0.42, 0.42, 0.85), w, true)
		else:
			b.draw_arc(o + Vector2(2.5, 0) * k, 4.5 * k, -0.9, 0.9, 10, INK, w * 0.8, true)
			b.draw_arc(o + Vector2(2.5, 0) * k, 8.0 * k, -0.9, 0.9, 12, INK, w * 0.8, true)
	elif name == "CHAT" and HudI5.on():
		ink_icon(b, icon("D10_chat"), c, 23.0 * k, INK)
	else:
		var word := "DBG" if name == "DEBUG" else "CHAT"
		var f := HudLab.fit_px(word, FLOOR_PT * k, 30.0 * k, RUSSO, FLOOR_PT * k)
		HudLab.text_c(b, word, c, f, GOLD if name == "DEBUG" and b.button_pressed else INK, RUSSO)


# ------------------------------------------------------------------------------------------------ the skill plates

static func draw_plate(sl) -> void:
	## SKILL-PLATE 82 x 86, ONE art for every state (Daniele 12-04): the socket with the player's goo filled to the charge, the
	## SOCKET-RING tinted gold when READY (soft glow) or bronze while charging, the icon 21 pt, row 1 = READY gold 15 pt with a glow
	## or the count 17 pt ivory, row 2 = the name teal. ARMED = ARMED-WHITE in the seat colour with its glow; LOCKED = the plate at
	## ~55 % + the padlock; a cast flashes the ring, a refused tap flashes the rim red. The whole plate is the tap (>= 44 pt).
	if HudI5.on():                                   # TEST (--hud-i5): Astra's flat shapes
		HudI5.draw_skill(sl)
		return
	var dock = sl.dock
	var t: float = dock._t
	var k: float = sl.size.x / PLATE.x
	var r := Rect2(Vector2.ZERO, sl.size)
	var disabled: bool = sl.id == "" or not dock.sim.abilities_on or dock.sim.over
	var armed: bool = dock.armed == sl.index
	var full: bool = sl.is_ready or sl.fires > 0 or armed
	var cooling: bool = not disabled and not full and sl.cd > 0.0
	var goo: Color = Hud12.goo_of(str(dock.human), dock.sim)
	var seat: Color = Rules.seat_color(str(dock.human))
	var dim: Color = Color(LOCKED, LOCKED, LOCKED) if disabled else Color.WHITE
	sl.draw_texture_rect(tex("SKILL-PLATE-82x86pt--NORMAL"), r, false, dim)
	if armed or sl.warn > 0.0:                         # ARMED: the seat neon rim + bottom lamp, glowing; a refused tap red
		var ac: Color = HudNoir.ENEMY if sl.warn > 0.0 else seat
		var aa: float = sl.warn if sl.warn > 0.0 and not armed else 1.0
		var aw := tex("SKILL-PLATE-82x86pt--ARMED-WHITE")
		sl.draw_texture_rect(aw, r, false, Color(ac, aa))
		sl.draw_texture_rect(aw, r, false, Color(ac.lightened(0.3), 0.5 * aa))   # crisp: lit twice, no spill outside the plate
	var c: Vector2 = SOCKET * k
	var lvl: float = Hud12.vial_level(sl)
	goo_socket(sl, c, SOCKET_R * k, lvl, Color(goo, 0.55) if disabled else goo, t, k)
	var ring: Texture2D = tex("SKILL-PLATE-82x86pt--SOCKET-RING-WHITE")
	var rc: Color = GOLD if full and not disabled else BRONZE
	if disabled:
		rc = Color(BRONZE * LOCKED, 1.0)
	if full and not disabled:
		var breathe: float = 0.55 + 0.25 * sin(t * 4.0)
		for g in [2.5, 1.2]:
			sl.draw_texture_rect(ring, r.grow(g * k), false, Color(GOLD, 0.35 * breathe))
	if sl.pulse > 0.0:
		rc = rc.lerp(Color.WHITE, sl.pulse * 0.6)
	sl.draw_texture_rect(ring, r, false, rc)
	var tx: Texture2D = HudSkin.skill_icon(sl.id)
	if tx:
		SkillDock.draw_icon_fit(sl, tx, c, PLATE_ICON_PT * k, Color.WHITE if full and not disabled else (Color(DIM_INK, 0.6) if disabled else DIM_INK))
	if disabled:
		HudLab._padlock(sl, c + Vector2(13.0, 12.0) * k, 6.0 * k)
	# row 1: READY (gold, glow) or the count
	var row: float = PLATE_ROW_W * k
	var cy: float = PLATE_STATE_Y * k
	if full and not disabled and sl.fires <= 0:
		glow_text(sl, "READY", Vector2(c.x, cy), fit("READY", 15.0, k, row, RUSSO), GOLD, RUSSO, k)
	else:
		var ct: String = "—"
		if sl.fires > 0:
			ct = "x%d" % sl.fires
		elif cooling:
			ct = "%d" % int(ceil(sl.cd))
		text(sl, ct, Vector2(c.x, cy), fit(ct, 17.0, k, row, RUSSO), Color(INK, 0.55 if disabled else 1.0), RUSSO)
	# row 2: the name
	var nm := "—"
	if sl.id != "":
		var lines: Array = dock.name_lines(sl.id, row)
		nm = SkillDock.plate_name(str(lines[0]) if lines.size() == 1 else " ".join(lines))
	var nrow: float = row - 6.0 * k                  # 3 pt clear of the name window's ends
	var nf: int = fit(nm, 11.0, k, nrow, RAJ)
	if RAJ.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, nf).x > nrow * 0.85:   # tight: the first word (GHOST / FOG / ECHO, as the targets)
		nm = SkillDock.plate_name(nm.get_slice(" ", 0))
	text(sl, nm, Vector2(c.x, PLATE_NAME_Y * k), nf, Color(TEAL, 0.55 if disabled else 1.0), RAJ)


# ------------------------------------------------------------------------------------------------ the node card

static func card_size(hud) -> Vector2:
	return (HudI5.CARD / 3.0 if HudI5.on() else CARD) * Hud12.px(hud.root.get_viewport_rect().size)


static func draw_card(hud, ci: Control) -> void:
	## NODE-CARD 210 x 72 (dark, no ivory): the socket with the structure icon over the owner's goo (units / cap), the title 14 pt
	## "WHO · STRUCTURE T1", the teal sub (units / cap + the card's status line), the progress bar (building, else the units).
	if HudI5.on():                                   # TEST (--hud-i5): Astra's flat shapes
		HudI5.draw_card(hud, ci)
		return
	if hud.inspector_id < 0:
		return
	var n: Dictionary = hud.sim.nodes[hud.inspector_id]
	var k: float = ci.size.x / CARD.x
	ci.draw_texture_rect(tex("NODE-CARD-210x72pt"), Rect2(Vector2.ZERO, ci.size), false)
	var owner := str(n["owner"])
	var col: Color = hud.inspector_col if owner != "" else Color(0.75, 0.75, 0.75)
	var cap := maxf(float(hud.sim.node_cap(n)), 1.0)
	var units: float = float(n["units"])
	var f := clampf(units / cap, 0.0, 1.0)
	var c := CARD_SOCKET * k
	goo_socket(ci, c, CARD_SOCKET_R * k, f, col, float(hud.sim.time), k)
	var st := str(n.get("structure", ""))
	var ic: Texture2D = icon(str(STRUCT_ICON.get(st, "F24_ooze_mark")))
	if str(n.get("relay", "")) != "":
		ic = icon("E24_relay_switch")
	ink_icon(ci, ic, c, 22.0 * k, INK)
	var who := str(hud.inspector_who.text).strip_edges()
	var first := str(hud.inspector_first.text).strip_edges()
	var head: String = who.trim_suffix("·").strip_edges() + (" · " if who != "" and first != "" else "") + first.trim_prefix("·").strip_edges()
	if int(n["tier"]) > 0 and n["relay"] == "" and not ("T%d" % int(n["tier"])) in head:
		head += " T%d" % int(n["tier"])
	head = head.to_upper()
	if RUSSO.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, fpx(12.5, k)).x > CARD_TITLE.size.x * k and who != "":   # GOOKET LAUNCHER T3: without the faction (the goo has its colour)
		head = head.trim_prefix(who.trim_suffix("·").strip_edges().to_upper()).strip_edges().trim_prefix("·").strip_edges()
	text(ci, head, Vector2(CARD_TITLE.position.x, CARD_TITLE.get_center().y) * k, fit(head, 14.0, k, CARD_TITLE.size.x * k, RUSSO), INK, RUSSO, -1)
	var sub: String = "%d / %d UNITS" % [Rules.shown(units), Rules.shown(cap)]
	var sub_w: float = CARD_SUB.size.x
	var shields := NodeNoir.shield_count(float(n["armour_cap"])) if owner != "" else 0
	if shields > 0:                                    # ARMOUR: its shields at the right end of the units line, filling as it regains
		var sh := 14.0
		var row := shields * sh * 0.84 + (shields - 1) * 4.0
		sub_w -= row + 6.0
		NodeNoir.plain_shields(ci, Vector2(CARD_SUB.end.x - row / 2.0, CARD_SUB.get_center().y) * k, shields, float(n["armour"]), sh * k,
				4.0 * k, 1.2 * k, col)
	var l3 := str(hud.inspector_label.text).replace("\n", " · ").strip_edges()
	if l3 != "":
		var both := sub + " · " + l3
		if RAJ.get_string_size(both, HORIZONTAL_ALIGNMENT_LEFT, -1, fpx(12.5, k)).x <= sub_w * k:
			sub = both
		else:
			sub = l3 if hud.inspector_progress.visible else sub
	text(ci, sub, Vector2(CARD_SUB.position.x, CARD_SUB.get_center().y) * k, fit(sub, 12.5, k, sub_w * k, RAJ), TEAL, RAJ, -1)
	var bar := Rect2(CARD_BAR.position * k, CARD_BAR.size * k)
	var bf: float = f
	var bc: Color = col
	if hud.inspector_progress.visible and hud.inspector_progress.max_value > 0.0:
		bf = clampf(float(hud.inspector_progress.value / hud.inspector_progress.max_value), 0.0, 1.0)
		bc = GOLD
	var track := StyleBoxFlat.new()
	track.bg_color = Color(12.0 / 255.0, 10.0 / 255.0, 8.0 / 255.0, 0.95)
	track.set_corner_radius_all(int(round(4.0 * k)))
	ci.draw_style_box(track, bar)
	if bf > 0.0:
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(bc, 0.95)
		fill.set_corner_radius_all(int(round(4.0 * k)))
		ci.draw_style_box(fill, Rect2(bar.position, Vector2(maxf(bar.size.x * bf, 8.0 * k), bar.size.y)))
		ci.draw_line(bar.position + Vector2(4.0 * k, 1.5 * k), bar.position + Vector2(maxf(bar.size.x * bf - 4.0 * k, 4.0 * k), 1.5 * k),
				Color(1, 1, 1, 0.35), maxf(1.0, 1.0 * k))
