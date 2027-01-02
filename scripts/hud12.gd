class_name Hud12
extends RefCounted
## NO-LEFT-HUD, style round 12 (Daniele 2026-11-28..11-30; master References/UI direction 2026-11-28 no-left-hud/style-round-12,
## measurements.json + cuts.json; pieces cut by tools/board_cut.py into assets/ui/hud12, 2 source px per pt). The in-match HUD with
## no left column: the notch side (left) is free, the TOP BAND (nav capsule: quotas, timer, territory tube, Last Stand window) is
## centred on the SCREEN, PAUSE + SOUND (44 pt shells) top right, DEBUG / CHAT on the sound shell left of PAUSE (only where those
## modes use them), the SKILL RAIL on the right (3 plates 70 x 86 pt from y 66, 6 pt apart: icon socket, charge, name), the AI
## screens (optional) beside the band, SEND = a ring round the TARGET node (SendRing12, the lab's gesture), the build radial on a node tap (hud.gd).
## The parts are clean grey: the game tints goo = faction colour and neon = seat colour (the masks/ overlays) and adds every word
## and icon. Sizes are REAL pt (CSS px on the web build): px = pt * px_per_pt(vp). Hud43 stays the fallback (no hud12 art / --hud-43).

const DIR := "res://assets/ui/hud12/"
const PX := 2.0                                   # source px per pt (the @2x cut)
const TOP := 66.0                                 # the pit's top (pt): under the nav capsule (4..62) and the AI screens (7..59)
const NAV := Vector2(404, 58)                     # the nav capsule (fixed), y 4, centred on the screen
const NAV_Y := 4.0
const KEY := 44.0                                 # PAUSE / SOUND / DEBUG shells (tap = shell)
const KEY_GAP := 5.0
const EDGE := 3.0                                 # right margin of the keys and the rail
const RAIL_GAP := 6.0
const FLOOR_PT := 12.5                            # the text floor (PROJECT.md UI: text >= 12.5 pt)
const INK := Color("eef7f4")                      # words on the dark glass windows
const DIM := Color(0.62, 0.62, 0.64)
# the nav capsule's windows, pt from its top-left (cuts.json 01-top-navigation register, capsule at 204, 4)
const NAV_QUOTA_CAP := [Rect2(46, 8, 61, 12), Rect2(302, 8, 61, 12)]
const NAV_QUOTA_VAL := [Rect2(46, 20, 61, 14), Rect2(302, 20, 61, 14)]
const NAV_SOCKET := [Vector2(29, 21), Vector2(375, 21)]   # AI disc sockets (r 11)
const NAV_SOCKET_R := 11.0
const NAV_TIMER := Rect2(132, 6, 140, 16)
const NAV_GLASS := Rect2(135, 25, 134, 12)        # the territory tube's glass
const NAV_MSG := Rect2(97, 43, 210, 11)           # the Last Stand window (status line)
# a skill plate's windows, pt from its top-left at 70 x 86 (cuts.json 02-skill-* register)
const PLATE := Vector2(70, 86)
const PLATE_ICON := Vector2(35, 23)               # socket centre; icon box 22 pt
const PLATE_ICON_PT := 22.0
const PLATE_CHARGE := Rect2(12, 45, 46, 20)
const PLATE_NAME := Rect2(4, 68, 62, 14)
const PLATE_VIALS := [Rect2(4.5, 5, 4, 59), Rect2(61.5, 5, 4, 59)]   # the vials' glass windows (source px 9..16 / 123..130, rows 10..127)
const VIAL_SRC_Y := Vector2(10, 128)             # the glass window's source rows [top, bottom) = the goo's 0 % .. 100 % (tools/hud12_vials.py)
const PLATE_MARGIN := 18.0                        # the plate's 9-slice margin (source px)
const SKILL_FILE := ["02-skill-ghost", "02-skill-sever", "02-skill-split"]   # the three plates (same shell, own cut each)

static var _tex := {}


static func on() -> bool:
	if "--hud-43" in OS.get_cmdline_user_args():
		return false
	if not Hud43.on():
		return false
	return tex("01-top-navigation") != null


static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		var p := DIR + n + ".png"
		_tex[n] = load(p) if ResourceLoader.exists(p) else null
	return _tex[n]


static func mask(n: String, kind: String) -> Texture2D:
	return tex("masks/%s--%s" % [n, kind])


static func px(vp: Vector2) -> float:
	## Screen px per HUD pt: real pt x the HUD's one factor (VIEWPORT RULE, 📱 foldables 2026-12-14: UiKit.hud_k - 1.0 on phones
	## 375-500 pt tall, so the reference phones are unchanged; smaller on cover strips, bigger on near-square inner screens).
	return UiKit.hud_k(vp) / maxf(UiKit.pt_per_px(vp), 0.01)


static func plate_size(vp: Vector2) -> Vector2:
	## 70 x 86 pt at 375 pt tall, 72 x 88 at 393 (measurements.json), +2 pt per 18 pt of height; never smaller. P1: 82 x 86 fixed.
	if HudP1.on():
		return HudP1.PLATE
	var h := vp.y * UiKit.pt_per_px(vp)
	var d := maxf(0.0, (h - 375.0) / 9.0)
	return PLATE + Vector2(d, d)


static func zones(vp: Vector2) -> Dictionary:
	## Every zone in screen px. Per-side safe insets (UiKit.safe_insets): the cut-out side (left on the reference phones) stays free.
	var k := px(vp)
	var ins := UiKit.safe_insets(vp)
	var r := vp.x - ins.z
	var cx := vp.x / 2.0
	var d := {}
	d["nav"] = Rect2(cx - NAV.x * k / 2.0, NAV_Y * k, NAV.x * k, NAV.y * k)
	d["key0"] = Rect2(r - (EDGE + KEY) * k, NAV_Y * k, KEY * k, KEY * k)                  # SOUND (rightmost)
	d["key1"] = Rect2(r - (EDGE + 2.0 * KEY + KEY_GAP) * k, NAV_Y * k, KEY * k, KEY * k)   # PAUSE
	d["key2"] = Rect2(r - (EDGE + 3.0 * KEY + 2.0 * KEY_GAP) * k, NAV_Y * k, KEY * k, KEY * k)   # DEBUG / CHAT
	var ps := plate_size(vp)
	for i in range(3):
		d["skill%d" % i] = Rect2(r - (EDGE + ps.x) * k, (TOP + i * (ps.y + RAIL_GAP)) * k, ps.x * k, ps.y * k)
	if HudP1.on():                                  # style P1 (12-04): the bar 420 x 56, keys 44 at y 10, rail 82 x 86 from y 66
		HudP1.zones(vp, d)
	d["pit"] = pit(vp)
	return d


static func pit(vp: Vector2) -> Rect2:
	## THE PIT with no left column: safe left .. the skill rail's left edge, 66 pt .. the bottom safe edge
	## (812 x 375, notch 47: 47, 66, 692 x 309 = measurements.json map_rect_pt; 852 x 393, notch 62: 62, 66, 715 x 327).
	var k := px(vp)
	var ins := UiKit.safe_insets(vp)
	var x1 := vp.x - ins.z - ((HudP1.RAIL_EDGE if HudP1.on() else EDGE) + plate_size(vp).x) * k
	return Rect2(ins.x, TOP * k, maxf(x1 - ins.x, 100.0), maxf(vp.y - ins.w - TOP * k, 100.0))


static func fs(pt: float, k: float) -> int:
	return int(round(maxf(pt, FLOOR_PT) * k))


static func nine(ci: CanvasItem, t: Texture2D, r: Rect2, margin_px: float, mod := Color.WHITE) -> void:
	## A 9-sliced piece (its source margin in source px, drawn at margin / PX pt).
	if t == null:
		return
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.set_texture_margin_all(margin_px)
	var k := r.size.x / (t.get_size().x / PX) if t.get_size().x > 0 else 1.0
	k = minf(k, r.size.y / (t.get_size().y / PX))
	sb.set_expand_margin_all(0.0)
	sb.modulate_color = mod
	# the margins are drawn at pt size: the style box draws texture margins 1:1 in px, so scale the canvas round the rect
	var s := k / PX
	ci.draw_set_transform(r.position, 0.0, Vector2(s, s))
	ci.draw_style_box(sb, Rect2(Vector2.ZERO, r.size / s))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _nine_axis(u: float, t: float, d: float, m: float) -> float:
	## A source coordinate (px along an axis of size t) where the 9-slice drawn at size d (margins m kept 1:1) puts it.
	if u <= m:
		return u
	if u >= t - m:
		return d - (t - u)
	return m + (u - m) * (d - 2.0 * m) / maxf(t - 2.0 * m, 1.0)


static func nine_region(ci: CanvasItem, t: Texture2D, r: Rect2, margin_px: float, src: Rect2, mod := Color.WHITE) -> void:
	## Part of a texture (src, source px) drawn exactly where nine() draws it in r: the overlay of a 9-sliced piece (its goo
	## mask) cut to a sub-rect, split at the margins so each piece is a plain stretch.
	if t == null or src.size.x <= 0.0 or src.size.y <= 0.0:
		return
	var ts := t.get_size()
	var k := minf(r.size.x / (ts.x / PX), r.size.y / (ts.y / PX)) if ts.x > 0 else 1.0
	var s := k / PX
	var dsz := r.size / s
	var xs := [src.position.x, src.end.x]
	var ys := [src.position.y, src.end.y]
	for cut in [margin_px, ts.x - margin_px]:
		if cut > xs[0] and cut < xs[-1]:
			xs.insert(xs.size() - 1, cut)
	for cut in [margin_px, ts.y - margin_px]:
		if cut > ys[0] and cut < ys[-1]:
			ys.insert(ys.size() - 1, cut)
	for i in range(xs.size() - 1):
		for j in range(ys.size() - 1):
			var a := Vector2(xs[i], ys[j])
			var b := Vector2(xs[i + 1], ys[j + 1])
			var da := Vector2(_nine_axis(a.x, ts.x, dsz.x, margin_px), _nine_axis(a.y, ts.y, dsz.y, margin_px))
			var db := Vector2(_nine_axis(b.x, ts.x, dsz.x, margin_px), _nine_axis(b.y, ts.y, dsz.y, margin_px))
			ci.draw_texture_rect_region(t, Rect2(r.position + da * s, (db - da) * s), Rect2(a, b - a), mod)


static func vial_level(sl) -> float:
	## The vials' goo level 0..1 (1 = the glass full to its top): READY / running / armed = 1, off = 0, else the charge
	## (the ultimate: its charge; the others: 1 - the cooldown left).
	var dock = sl.dock
	var disabled: bool = sl.id == "" or not dock.sim.abilities_on or dock.sim.over
	if disabled:
		return 0.0
	if sl.is_ready or sl.fires > 0 or dock.armed == sl.index:
		return 1.0
	if sl.cd > 0.0:
		return clampf(float(sl.frac) if sl.index == 2 else 1.0 - float(sl.frac), 0.0, 1.0)
	return 1.0


static func layer(ci: CanvasItem, n: String, r: Rect2, goo := Color(0, 0, 0, 0), neon := Color(0, 0, 0, 0), mod := Color.WHITE,
		margin_px := -1.0) -> void:
	## A grey piece + its tint masks: goo (faction colour) and neon (seat colour) over it. margin_px >= 0 = 9-sliced.
	var layers := [[tex(n), mod]]
	if goo.a > 0.0:
		layers.append([mask(n, "player-goo"), Color(goo, goo.a * mod.a)])
	if neon.a > 0.0:
		layers.append([mask(n, "player-neon"), Color(neon, neon.a * mod.a)])
	for L in layers:
		var t: Texture2D = L[0]
		if t == null:
			continue
		if margin_px >= 0.0:
			nine(ci, t, r, margin_px, L[1])
		else:
			ci.draw_texture_rect(t, r, false, L[1])


static func goo_of(seat: String, sim) -> Color:
	## 0.30.7 ONE MAIN COLOUR (Daniele 2026-12-02): the HUD's goo for a seat = its seat colour (was the faction accent).
	return Hud43.goo_tint(Rules.seat_color(seat)) if sim != null else Color.WHITE


# ------------------------------------------------------------------------------------------------ top keys

static func topkey_face(b: Button, name: String, off := false) -> void:
	## PAUSE / SOUND / DEBUG / CHAT on the round-12 shells (SOUND's shell for DEBUG and CHAT), the glyph in the icon socket.
	if HudP1.on():
		HudP1.topkey_face(b, name, off)
		return
	var r := Rect2(Vector2.ZERO, b.size)
	var k := b.size.x / KEY
	var pressed := b.button_pressed or b.is_hovered()
	var shell := "10-pause-shell" if name == "PAUSE" else "10-mute-shell"
	nine(b, tex(shell), r, 18.0, Color(0.85, 0.85, 0.85) if pressed else Color.WHITE)
	var c := r.get_center()
	var w := maxf(1.5, 2.2 * k)
	if name == "PAUSE":                                # light glyphs drawn in the dark icon well (the hud43 icons are dark ink)
		for dx in [-3.2, 3.2]:
			b.draw_rect(Rect2(c + Vector2(dx * k - 1.6 * k, -6.0 * k), Vector2(3.2 * k, 12.0 * k)), INK)
	elif name == "MUTE":
		var o := c + Vector2(-3.0 * k, 0.0)
		var spk := PackedVector2Array([o + Vector2(-5.5, -2.6) * k, o + Vector2(-2.5, -2.6) * k, o + Vector2(1.5, -6.2) * k,
				o + Vector2(1.5, 6.2) * k, o + Vector2(-2.5, 2.6) * k, o + Vector2(-5.5, 2.6) * k])
		b.draw_colored_polygon(spk, INK)
		if off:
			b.draw_line(o + Vector2(4.5, -3.5) * k, o + Vector2(10.5, 3.5) * k, Color("ff6b6b"), w, true)
			b.draw_line(o + Vector2(4.5, 3.5) * k, o + Vector2(10.5, -3.5) * k, Color("ff6b6b"), w, true)
		else:
			b.draw_arc(o + Vector2(2.0, 0) * k, 4.5 * k, -0.9, 0.9, 10, INK, w * 0.8, true)
			b.draw_arc(o + Vector2(2.0, 0) * k, 8.0 * k, -0.9, 0.9, 12, INK, w * 0.8, true)
	else:
		var word := "DBG" if name == "DEBUG" else "CHAT"
		var f := HudLab.fit_px(word, FLOOR_PT * k, 27.0 * k, HudLab.bold(), FLOOR_PT * k)
		HudLab.text_c(b, word, c, f, Color("ffd26a") if name == "DEBUG" and b.button_pressed else INK, HudLab.bold())


# ------------------------------------------------------------------------------------------------ the skill plates

static func draw_key(sl) -> void:
	## One skill plate: the grey shell (its goo vials tinted the faction colour, filled to the charge), the skill icon in the
	## socket, the charge window (seconds while cooling, READY / xN / the ult's %), the name window. READY = the seat neon round
	## the plate breathing, ARMED = solid in the slot colour, LOCKED = dimmed + padlock, a refused tap flashes it red.
	if HudP1.on():
		HudP1.draw_plate(sl)
		return
	var dock = sl.dock
	var t: float = dock._t
	var k: float = sl.size.x / PLATE.x
	var ky: float = sl.size.y / PLATE.y
	var r := Rect2(Vector2.ZERO, sl.size)
	var disabled: bool = sl.id == "" or not dock.sim.abilities_on or dock.sim.over
	var armed: bool = dock.armed == sl.index
	var full: bool = sl.is_ready or sl.fires > 0 or armed
	var cooling: bool = not disabled and not full and sl.cd > 0.0
	var ult: bool = sl.index == 2
	var col: Color = SkillDock.SLOT_ACCENT[sl.index]
	var seat: Color = Rules.seat_color(str(dock.human))
	var goo := goo_of(str(dock.human), dock.sim)
	var n: String = SKILL_FILE[sl.index]
	# the plate with its vials EMPTY (tools/hud12_vials.py: the cut paints grey goo in them), then the goo: the full-window
	# mask in the FACTION goo colour clipped from the glass bottom up to the charge, the top reached exactly at READY
	var shell := tex(n + "-empty")
	nine(sl, shell if shell != null else tex(n), r, PLATE_MARGIN, Color(0.7, 0.7, 0.7) if disabled else Color.WHITE)
	var lvl := vial_level(sl)
	var m := mask(n, "player-goo-full")
	if m != null and lvl > 0.0:
		var y1 := VIAL_SRC_Y.y
		var y0 := y1 - (y1 - VIAL_SRC_Y.x) * lvl
		nine_region(sl, m, r, PLATE_MARGIN, Rect2(0, y0, m.get_size().x, y1 - y0), Color(goo, 0.95))
		if lvl < 1.0:                                # the surface: a lit meniscus on each vial while it fills
			for v: Rect2 in PLATE_VIALS:
				var sx := v.position.x * PX + 1.0
				nine_region(sl, m, r, PLATE_MARGIN, Rect2(sx, y0, v.size.x * PX - 2.0, minf(1.5, y1 - y0)),
					Color(goo.lightened(0.55), 0.9))
	# the icon in the socket
	var ic := Vector2(PLATE_ICON.x * k, PLATE_ICON.y * ky)
	var tx := HudSkin.skill_icon(sl.id)
	if tx:
		SkillDock.draw_icon_fit(sl, tx, ic, PLATE_ICON_PT * 0.5 * k, Color(1, 1, 1, 0.45) if disabled or cooling else Color.WHITE)
	if cooling:
		Hud40._sweep(sl, ic, 13.0 * k, clampf(float(sl.frac) if not ult else 1.0 - float(sl.frac), 0.0, 1.0))
	if disabled:
		HudLab._padlock(sl, ic, 7.0 * k)
	# the charge window
	var cw := Rect2(PLATE_CHARGE.position * Vector2(k, ky), PLATE_CHARGE.size * Vector2(k, ky))
	var ctext := ""
	if sl.fires > 0:
		ctext = "x%d" % sl.fires
	elif disabled:
		ctext = "—"
	elif cooling:
		ctext = "%d" % int(ceil(sl.cd))               # seconds left (the ultimate: seconds of charge left, as before)
	else:
		ctext = "READY"
	var cf := HudLab.fit_px(ctext, 16.0 * k, cw.size.x - 4.0 * k, HudLab.bold(), FLOOR_PT * k)
	HudLab.text_c(sl, ctext, cw.get_center(), cf, Color(seat.lightened(0.35), 1.0) if ctext == "READY" else INK, HudLab.bold())
	# the name window
	var nw := Rect2(PLATE_NAME.position * Vector2(k, ky), PLATE_NAME.size * Vector2(k, ky))
	var room := nw.size.x - 3.0 * k
	var nm := "—"
	if sl.id != "":
		var lines: Array = dock.name_lines(sl.id, room)
		nm = SkillDock.plate_name(str(lines[0]) if lines.size() == 1 else " ".join(lines))
	var nf := HudLab.fit_px(nm, FLOOR_PT * k, room, HudLab.bold(), FLOOR_PT * k)
	if HudLab.bold().get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, nf).x > room:
		nm = SkillDock.plate_name(nm.get_slice(" ", 0))   # never under the floor: the first word (SPLIT for ECHO SPLIT)
	HudLab.text_c(sl, nm, nw.get_center(), nf, Color(INK, 0.55 if disabled else 1.0), HudLab.bold())
	# states: the seat neon round the plate (READY breathing), ARMED solid in the slot colour, a refused tap red
	var edge := 0.0
	var ecol := seat
	if armed:
		edge = 1.0
		ecol = col
	elif full and not disabled:
		edge = 0.45 + 0.35 * sin(t * 4.0)
	if sl.pulse > 0.0:
		edge = maxf(edge, sl.pulse)
		ecol = ecol.lerp(Color.WHITE, sl.pulse * 0.6)
	if sl.warn > 0.0:
		edge = maxf(edge, sl.warn)
		ecol = HudNoir.ENEMY
	if edge > 0.0:
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.set_corner_radius_all(int(round(9.0 * k)))
		sb.set_border_width_all(maxi(1, int(round(1.6 * k))))
		sb.border_color = Color(ecol, edge)
		sb.anti_aliasing = true
		sl.draw_style_box(sb, r.grow(-0.5 * k))


# ------------------------------------------------------------------------------------------------ the top band

class Nav extends Control:
	## The nav capsule (01-top-navigation, fixed 404 x 58 pt) centred on the screen: your quota left, the rival's right (each with
	## its faction AI in the socket, seat neon round it), the match timer, the territory tube (each side's FACTION goo over its
	## share of the units on the map, Sim.seat_strength) and the Last Stand window (hud.status_label sits in it).
	var hud
	var me := "A"
	var foe := "B"
	var _acc := 0.0
	var share := 0.5
	var _share_to := 0.5                             # J4: the tube eases to the 10 Hz reading instead of snapping
	var qpop := [0.0, 0.0]                           # J4: you / rival quota just changed (1 -> 0 over QPOP_S): the number ticks
	var _q_last := [-1, -1]
	var spop := 0.0                                  # J4 slice 2: the status line just appeared (1 -> 0 over SPOP_S): it slides up 8 pt
	var _st_kind := ""
	var cpop := 0.0                                  # J4 slice 3: the clock's pulse (Juice.clock_pulse), the last 10 s before a stage
	var cpop_force := -1.0                           # strip frames: the pulse held at this value
	const SPOP_S := 0.2
	var faces: Array[UnitFace] = []                  # the two living unit portraits: yours, the rival's
	var over := HudP1.FACE_OVER                      # pt their frames stand out past the bar's ends (HudP1.face_over)
	var _show: Array = []                            # dev: --face-show / --face-hold
	var _eased := false
	const QPOP_S := 0.25

	func setup(h) -> void:
		hud = h
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		me = str(hud.human)
		for g in hud._seat_groups():
			for s in g:
				if str(s) != me:
					foe = str(s)
					break

		if HudP1.on():                                # the living unit portraits (Daniele 2026-12-25), over the bar's ends
			for i in range(2):
				var seat := me if i == 0 else foe
				var f := UnitFace.new()
				add_child(f)
				f.setup(str(hud.sim.factions.get(seat, "vex")), Rules.seat_color(seat), UnitFace.Mind.new(seat, me), i == 0)
				faces.append(f)
			for a in OS.get_cmdline_user_args():      # dev: every reaction in turn / one held
				if a == "--face-show":
					_show = UnitFace.REACT.keys()
				elif a.begins_with("--face-hold="):
					_show = Array(a.substr(12).split(","))

	func skill(ev: Dictionary) -> void:
		## main's fx loop (host and guest): a cast, for the portraits.
		for f in faces:
			f.mind.on_fx(ev, hud.sim)

	func _feed() -> void:
		for i in range(faces.size()):
			var f: UnitFace = faces[i]
			var col: Color = Rules.seat_color(f.mind.seat)
			if col != f._seat_col:
				f.colour(col)
			f.out = hud.sim.factions.has(f.mind.seat) and hud._seat_out(f.mind.seat)
			f.mind.feed(hud.sim, _share_to if i == 0 else 1.0 - _share_to)
			if not _show.is_empty():
				var id: String = _show[int(float(hud.sim.time) / 2.4) % _show.size()]
				if id != f.mind.cur and i == 0:
					print("FACE %s t=%.1f" % [id, float(hud.sim.time)])
				f.mind.cur = id

	func lay(r: Rect2) -> void:
		position = r.position
		size = r.size
		var s := r.size.x / HudP1.BAR.x
		for i in range(faces.size()):
			if HudI5.on():
				var win := HudI5.face_window(i, r.size.x / HudI5.BAR.size.x)
				faces[i].lay(win, win.size.x / 2.0)
				continue
			var fr := HudP1.face_rect(i, over)
			faces[i].lay(Rect2(fr.position * s, fr.size * s).grow(-HudP1.FACE_BEZEL * s), 4.0 * s)
		queue_redraw()

	func k() -> float:
		return size.x / Hud12.NAV.x

	func msg_rect() -> Rect2:
		## The Last Stand window in screen px.
		var s := k()
		return Rect2(position + Hud12.NAV_MSG.position * s, Hud12.NAV_MSG.size * s)

	func _process(dt: float) -> void:
		_acc += dt
		var moving := false
		if absf(share - _share_to) > 0.0005:         # J4: ease the tube (about 0.3 s to settle)
			share = lerpf(share, _share_to, minf(1.0, 10.0 * dt)) if not Juice.reduced() else _share_to
			moving = true
		if HudP1.on():                                # J4 slice 2: a status line (LAST STAND / CATCH-UP) that comes in slides up
			var kind := str(HudP1.status(hud).get("icon", ""))
			if kind != _st_kind:
				spop = 1.0 if kind != "" and not Juice.reduced() else 0.0
				_st_kind = kind
			if spop > 0.0:
				spop = maxf(0.0, spop - dt / SPOP_S)
				moving = true
		for i in range(2):
			if qpop[i] > 0.0:
				qpop[i] = maxf(0.0, qpop[i] - dt / QPOP_S)
				moving = true
		var cp: float = cpop_force if cpop_force >= 0.0 else Juice.clock_pulse(hud.sim)
		if cp != cpop:
			cpop = cp
			moving = true
		if _acc < 0.1:
			if moving:
				queue_redraw()
			return
		_acc = 0.0
		if Rules.quota:                               # J4: a quota that changed ticks (scale + brighten, 0.25 s)
			for i in range(2):
				var q := int(hud.sim.quota_of(me if i == 0 else foe)) if hud.sim.factions.has(me if i == 0 else foe) else -1
				if _q_last[i] >= 0 and q != _q_last[i] and not Juice.reduced():
					qpop[i] = 1.0
				_q_last[i] = q
		var a := 0.0
		var b := 0.0
		if hud.sim.factions.has(me) and not hud._seat_out(me):
			a = maxf(float(hud.sim.seat_strength(me)), 0.0)
		if hud.sim.factions.has(foe) and not hud._seat_out(foe):
			b = maxf(float(hud.sim.seat_strength(foe)), 0.0)
		_share_to = a / (a + b) if a + b > 0.0 else 0.5
		if not _eased:                                # the first reading is drawn as is
			_eased = true
			share = _share_to
		_feed()
		queue_redraw()

	func _draw() -> void:
		if size.x < 8.0:                               # not laid out yet (the first frame)
			return
		if HudP1.on():
			HudP1.draw_bar(self)
			return
		var s := k()
		var r := Rect2(Vector2.ZERO, size)
		var sim = hud.sim
		var goo_me := Hud12.goo_of(me, sim)
		var goo_foe := Hud12.goo_of(foe, sim)
		draw_texture_rect(Hud12.tex("01-top-navigation"), r, false)
		var nm := "01-top-navigation"
		for L in [["player-goo", goo_me], ["opponent-goo", goo_foe], ["player-neon", Rules.seat_color(me)],
				["opponent-neon", Rules.seat_color(foe)]]:
			var t := Hud12.mask(nm, L[0])
			if t:
				draw_texture_rect(t, r, false, L[1])
		# the territory tube: your goo from the left to the front, the rival's from the right
		var g := Rect2(Hud12.NAV_GLASS.position * s, Hud12.NAV_GLASS.size * s)
		var front := g.position.x + g.size.x * share
		for side in range(2):
			var t := Hud12.tex("07-territory-left-goo" if side == 0 else "07-territory-right-goo")
			var mk := Hud12.mask("07-territory-left-goo" if side == 0 else "07-territory-right-goo", "player-goo" if side == 0 else "opponent-goo")
			var x0 := g.position.x if side == 0 else front
			var x1 := front if side == 0 else g.end.x
			if x1 - x0 < 0.5 or t == null:
				continue
			var u0 := (x0 - g.position.x) / g.size.x
			var u1 := (x1 - g.position.x) / g.size.x
			var src := Rect2(u0 * t.get_size().x, 0, (u1 - u0) * t.get_size().x, t.get_size().y)
			var dst := Rect2(x0, g.position.y, x1 - x0, g.size.y)
			draw_texture_rect_region(t, dst, src)
			if mk:
				draw_texture_rect_region(mk, dst, src, goo_me if side == 0 else goo_foe)
		var w := Hud12.tex("07-front-b-wave")
		if w and share > 0.001 and share < 0.999:
			var ws := w.get_size() / Hud12.PX * s
			draw_texture_rect(w, Rect2(Vector2(front - ws.x / 2.0, g.position.y + (g.size.y - ws.y) / 2.0), ws), false, Color(1, 1, 1, 0.85))
		# the timer
		var t := float(sim.time)
		var tr := Hud12.NAV_TIMER
		HudLab.text_c(self, "%02d:%02d" % [int(t) / 60, int(t) % 60], (tr.position + tr.size / 2.0) * s,
				Hud12.fs(16.0, s), Hud12.INK, HudLab.bold())
		# the quotas + the AI discs in the sockets
		for i in range(2):
			var seat := me if i == 0 else foe
			var out: bool = sim.factions.has(seat) and hud._seat_out(seat)
			var c: Vector2 = Hud12.NAV_SOCKET[i] * s
			Hud43.draw_unit_disc(self, str(sim.factions.get(seat, "vex")), c, Hud12.NAV_SOCKET_R * s * 0.9, Color(1, 1, 1, 0.45) if out else Color.WHITE)
			draw_arc(c, Hud12.NAV_SOCKET_R * s * 0.9, 0.0, TAU, 40, Color(Rules.seat_color(seat), 0.35 if out else 1.0), maxf(1.0, 1.0 * s), true)
			var cap: Rect2 = Hud12.NAV_QUOTA_CAP[i]
			var val: Rect2 = Hud12.NAV_QUOTA_VAL[i]
			var font := HudLab.bold()
			var cf := Hud12.fs(Hud12.FLOOR_PT, s)
			draw_string(font, Vector2(cap.position.x * s, (cap.position.y + cap.size.y / 2.0) * s + font.get_ascent(cf) * 0.36),
					"YOU" if i == 0 else "RIVAL", HORIZONTAL_ALIGNMENT_LEFT, -1, cf, Color(Hud12.INK, 0.75))
			var q := "QUOTA %d" % int(sim.quota_of(seat)) if Rules.quota else ""
			var vf := HudLab.fit_px(q, 15.0 * s, val.size.x * s, font, Hud12.FLOOR_PT * s)
			draw_string(font, Vector2(val.position.x * s, (val.position.y + val.size.y / 2.0) * s + font.get_ascent(vf) * 0.36),
					q, HORIZONTAL_ALIGNMENT_LEFT, -1, vf, Rules.seat_color(seat).lightened(0.3))


# ------------------------------------------------------------------------------------------------ the build triangles (node tap)

# cuts.json 03-build-normal collider polygons, pt from the placement origin (the "down" pieces; "-up" = mirrored in y)
const TRI := [[Vector2(-12.647, 18.095), Vector2(-38.05, 62.095), Vector2(-72.801, 1.905), Vector2(-21.994, 1.905)],
		[Vector2(21.994, 1.905), Vector2(72.801, 1.905), Vector2(38.05, 62.095), Vector2(12.647, 18.095)]]
const TRI_VIEW := Rect2(-74, -1, 148, 65)         # the piece's box round the origin ("-up": y mirrored)
const TRI_LIFT := 20.0                            # origin = the node's centre, 20 pt up (or down) - clear of its count screen
const SHORT := {"UPGRADE": "", "MACHINEGOON": Rules.GAT_SHORT, "VAT": "VAT", "LASER": "LASER", "FORGE": "JUICER", "JUICER": "JUICER", "SWITCH": "SWITCH"}


static func tri_width(poly: PackedVector2Array, y: float) -> Vector2:
	## How wide the piece is at height y, and its middle there.
	var x := []
	for i in range(poly.size()):
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		if (p.y - y) * (q.y - y) < 0.0:
			x.append(lerpf(p.x, q.x, (y - p.y) / (q.y - p.y)))
	return Vector2.ZERO if x.size() < 2 else Vector2(float(x.max()) - float(x.min()), (float(x.max()) + float(x.min())) / 2.0)


static func draw_tri(w) -> void:
	## One build action on its round-12 triangle: the grey glass (the piece's half), the seat neon on its rim (dimmed when you
	## can't), the action's short name (UPGRADE = the next tier) and its price, all at the floor size or more.
	var tr: Dictionary = w.tri12
	var k: float = tr["k"]
	var up: bool = tr["up"]
	var half: int = tr["half"]
	var o: Vector2 = tr["origin"]
	var t := tex(str(tr["piece"]))
	var view := Rect2(TRI_VIEW.position.x, -64.0 if up else -1.0, TRI_VIEW.size.x, TRI_VIEW.size.y)
	var off: bool = w.disabled
	var hot: bool = w.is_hovered() or w.button_pressed
	if t:
		var ts := t.get_size()
		var src := Rect2(ts.x / 2.0 * half, 0, ts.x / 2.0, ts.y)
		var dst := Rect2(o + Vector2(view.position.x + view.size.x / 2.0 * half, view.position.y) * k, Vector2(view.size.x / 2.0, view.size.y) * k)
		w.draw_texture_rect_region(t, dst, src, Color(0.6, 0.6, 0.62) if off else (Color(1.15, 1.15, 1.15) if hot else Color.WHITE))
		var m := mask(str(tr["piece"]), "player-neon")
		if m:
			w.draw_texture_rect_region(m, dst, src, Color(w.accent, 0.35 if off else 1.0))
	var poly: PackedVector2Array = w.tri12_poly()
	var base_y := (poly[2].y + poly[3].y) / 2.0 if half == 0 else (poly[0].y + poly[1].y) / 2.0   # the flat edge
	var apex_y := (poly[1].y if half == 0 else poly[2].y)
	var cx := (poly[0].x + poly[1].x + poly[2].x + poly[3].x) / 4.0
	var font := HudLab.bold()
	var word: String = SHORT.get(str(w.kind), str(w.title).get_slice(" ", 0))
	if str(w.kind) == "UPGRADE":
		word = str(w.title).get_slice(" ", 1) if str(w.title).get_slice_count(" ") > 1 else "UP"
	var price := str(w.cost).replace(" UNITS", "")
	var y1 := lerpf(base_y, apex_y, 0.42)
	var y2 := lerpf(base_y, apex_y, 0.16)
	var ink := Color(INK, 0.5 if off else 1.0)
	var wfs := fs(15.0, k)
	if font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs).x > tri_width(poly, y1).x - 6.0 * k:   # a long name: on the wide edge, the price over it
		wfs = fs(FLOOR_PT, k)
		var y0 := y1
		y1 = lerpf(base_y, apex_y, 0.15)
		y2 = lerpf(y0, apex_y, 0.08)
		cx = tri_width(poly, y1).y
	if RelaySign.WORDS.has(str(w.glyph)):             # (12-28) a full turn, or away for a moment: its sign instead of the word SWITCH
		RelaySign.draw(w, Vector2(cx, lerpf(base_y, apex_y, 0.46)), 16.0 * k, ink, font, str(w.glyph))
		y2 = lerpf(base_y, apex_y, 0.1)
	else:
		HudLab.text_c(w, word, Vector2(cx, y1), wfs, ink, font, maxi(2, int(round(2.0 * k))), Color(0, 0, 0, 0.75))
	HudLab.text_c(w, price, Vector2(cx, y2), fs(FLOOR_PT, k), Color("ff8a8a") if off else Color(w.accent.lightened(0.4), 1.0), font,
			maxi(2, int(round(2.0 * k))), Color(0, 0, 0, 0.75))


static func probe(hud, vp: Vector2, keys: Array) -> void:
	## --hud12-probe: the round-12 numbers in real pt, printed once (taps >= 44 pt, text >= 12.5 pt, top band centred).
	var ppt := UiKit.pt_per_px(vp)
	var ins := UiKit.safe_insets(vp)
	print("HUD12 PROBE vp %s px  %.1f x %.1f pt  insets L%.1f R%.1f pt" % [vp, vp.x * ppt, vp.y * ppt, ins.x * ppt, ins.z * ppt])
	var nav: Control = hud.nav12
	if nav:
		var off := (nav.position.x + nav.size.x / 2.0 - vp.x / 2.0) * ppt
		print("HUD12 nav %.1f x %.1f pt at x %.1f; centre offset from the screen centre %.2f pt (%s)" % [nav.size.x * ppt, nav.size.y * ppt,
				nav.position.x * ppt, off, "PASS" if absf(off) <= 1.0 else "FAIL"])
	var worst := INF
	for b: Button in keys:
		var sz: Vector2 = b.size * ppt
		worst = minf(worst, minf(sz.x, sz.y))
		print("HUD12 key %s %.1f x %.1f pt at (%.1f, %.1f)" % [b.get_meta("h40", "?"), sz.x, sz.y, b.position.x * ppt, b.position.y * ppt])
	for sl in hud.dock.slots:
		var sz: Vector2 = (sl as Control).size * ppt
		worst = minf(worst, minf(sz.x, sz.y))
		print("HUD12 skill plate %d %.1f x %.1f pt at (%.1f, %.1f)" % [sl.index, sz.x, sz.y, (sl as Control).global_position.x * ppt,
				(sl as Control).global_position.y * ppt])
	var srr := SendRing12.radii(0.0, 1.0)              # the lab's send ring at its smallest centre; the narrowest layout = a 135 deg fan
	var fan := {"c": Vector2.ZERO, "r_in": srr.x, "r_out": srr.y, "a0": 0.0, "span": PI * 0.75}
	var ssz := SendRing12.seg_size_pt(fan, 1.0)
	worst = minf(worst, float(ssz["min"]))
	print("HUD12 send ring (lab): band %.1f pt, 135 deg fan chord at mid radius %.1f pt" % [ssz["depth"], ssz["chord"]])
	var full := {"c": Vector2.ZERO, "r_in": srr.x, "r_out": srr.y, "a0": -PI, "span": TAU}
	var fsz := SendRing12.seg_size_pt(full, 1.0)
	worst = minf(worst, float(fsz["min"]))
	var ring_px := px(vp)
	print("HUD12 send ring art (style r01): %s, r_in %.1f / r_out %.1f pt, full-ring sector %.1f x %.1f pt; labels 25%%/50%%/75%%/ALL %.1f pt (font px %d = %.2f pt), counts %.1f pt (font px %d = %.2f pt)" % [
			"ON" if SendRing12.art_on() else "OFF", srr.x, srr.y, fsz["depth"], fsz["chord"], SendRing12.LABEL_PT,
			int(ceil(SendRing12.LABEL_PT * ring_px - 0.01)), ceil(SendRing12.LABEL_PT * ring_px - 0.01) / ring_px, SendRing12.COUNT_PT,
			int(ceil(SendRing12.COUNT_PT * ring_px - 0.01)), ceil(SendRing12.COUNT_PT * ring_px - 0.01) / ring_px])
	print("HUD12 build triangles: tap depth 44 pt (cuts.json tap_depth_pt)")
	print("HUD12 TAPS min %.1f pt (%s)" % [worst, "PASS" if worst >= 44.0 - 0.05 else "FAIL"])
	var texts := {"nav caption": FLOOR_PT, "nav quota": FLOOR_PT, "timer": 16.0, "skill charge": FLOOR_PT, "skill name": FLOOR_PT,
		"ring label": SendRing12.LABEL_PT, "ring count": SendRing12.COUNT_PT, "triangle word": 15.0, "triangle price": FLOOR_PT, "map name / version": FLOOR_PT,
		"Last Stand line": FLOOR_PT}
	var lo := INF
	for t in texts:
		lo = minf(lo, float(texts[t]))
	var fs_px := float(fs(FLOOR_PT, px(vp)))
	print("HUD12 TEXT floor %.1f pt (font px %d = %.2f pt); smallest kind %.1f pt (%s)" % [FLOOR_PT, int(fs_px), fs_px * ppt, lo,
			"PASS" if lo >= FLOOR_PT and fs_px * ppt >= FLOOR_PT - 0.3 else "FAIL"])
	var pr: Rect2 = hud.main.pit_rect()
	print("HUD12 pit %.1f, %.1f, %.1f x %.1f pt" % [pr.position.x * ppt, pr.position.y * ppt, pr.size.x * ppt, pr.size.y * ppt])
