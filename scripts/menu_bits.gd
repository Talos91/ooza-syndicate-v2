class_name MenuBits
extends RefCounted
## Small parts the new menu pages share (HOME, the lobby, VICTORY / DEFEAT, 2026-12-26): the page's canvas in points, dark plates, soft shades,
## the sound and settings keys, text on two lines.

const MUTED := Kit45.MUTED44
static var floor_pt := 12.5                        # the smallest letter this screen may show, in the last stage's points (a low phone draws text larger)


static func stage(m, parent: Control, area: Vector2) -> Kit45.Stage:
	## A canvas whose point is the area's height / 375: the keys stay the same size on every phone, a wider phone only gets more room between
	## them. Under 640 pt wide (a tablet) everything grows with the width instead.
	var st := Kit45.Stage.new()
	st.setup(m, area, true)
	st.u = minf(area.y / Kit45.DH, area.x / 640.0)
	st.W = area.x / st.u
	st.H = area.y / st.u
	parent.add_child(st)
	floor_pt = Kit45.floor_px(m) / st.u
	return st


static func plate(st: Kit45.Stage, x: float, y: float, w: float, h: float, rim := Color("96623a"), alpha := 0.84) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if HudI5.on() and rim.a > 0.0 and alpha > 0.0:       # TEST (--hud-i5): the painted panel; a player's colour = a neon line inside its rim
		var q := st.R(x, y, w, h)
		p.position = q.position
		p.size = q.size
		p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		p.draw.connect(func(): PageI5.plate(p, st.u, rim))
		st.add_child(p)
		return p
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.078, 0.063, 0.059, alpha)
	sb.border_color = rim
	sb.set_border_width_all(maxi(1, int(round(1.2 * st.u))))
	sb.set_corner_radius_all(int(round(6.0 * st.u)))
	sb.anti_aliasing = true
	p.add_theme_stylebox_override("panel", sb)
	var r := st.R(x, y, w, h)
	p.position = r.position
	p.size = r.size
	st.add_child(p)
	return p


static func tabbed(st: Kit45.Stage, x: float, y: float, w: float, h: float, tab: float, part := "quote-box") -> void:
	## TEST (--hud-i5): the painted plate with its tab, one frame; tab = the tab's width in points.
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := st.R(x, y, w, h)
	c.position = r.position
	c.size = r.size
	c.draw.connect(func():
		HudI5.smooth(c)
		HudI5.tabbed(c, part, Rect2(Vector2.ZERO, c.size), tab * 3.0, st.u / 3.0))
	st.add_child(c)


static func stub(st: Kit45.Stage, x: float, y: float, left: bool, out: float) -> void:
	## TEST (--hud-i5): the pipe that holds a plate, from the plate's edge x out through the screen's side (`out` points past the stage), a brass band on it.
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := st.R(-out if left else x - 6.0, y - 9.0, x + out + 6.0 if left else st.W + out - x + 6.0, 18.0)
	c.position = r.position
	c.size = r.size
	c.draw.connect(func():
		var k := st.u / 3.0
		HudI5.smooth(c)
		HudI5.piece(c, "menu-tube-straight", Rect2(0, 2.0 * st.u, c.size.x, 14.0 * st.u), k * 42.0 / 93.0, Color.WHITE, false, not left)
		var w := 27.0 * k                                # (the band over the pipe as on the bars: 50 : 42)
		HudI5.piece(c, "menu-sleeve", Rect2(c.size.x - 6.0 * st.u - w - 1.0 * k if left else 6.0 * st.u + 1.0 * k, 0.65 * st.u, w, 16.7 * st.u), k, Color.WHITE, false, not left))
	st.add_child(c)


static func shade(st: Kit45.Stage, r: Rect2, from: Vector2, to: Vector2, a: float) -> void:
	## A dark wash over r (canvas units), `a` at `from`, clear at `to` (shares of r).
	var g := Gradient.new()
	g.set_color(0, Color(0.012, 0.02, 0.035, a))
	g.set_color(1, Color(0.012, 0.02, 0.035, 0.0))
	var t := GradientTexture2D.new()
	t.width = 64
	t.height = 64
	t.gradient = g
	t.fill_from = from
	t.fill_to = to
	var x := TextureRect.new()
	x.texture = t
	x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	x.position = r.position
	x.size = r.size
	st.add_child(x)


static func sound_and_gear(m, st: Kit45.Stage) -> float:
	## Top right, as in the pages' bar: SETTINGS and SOUND with its cross when off. Returns the group's left edge.
	var x := st.W - 10.0 - 44.0
	var gear := st.key("KEY44", x, 5, 44, 44, "", m.show_settings)
	gear.name = "SettingsGear"
	gear.tooltip_text = "SETTINGS"
	gear.glyph = Kit45.art("ICON-SETTINGS")
	gear.glyph_rect = Rect2(12, 12, 20, 20)
	x -= 50.0
	var snd := st.key("KEY44", x, 5, 44, 44, "", Callable())
	snd.tooltip_text = "SOUND"
	snd.glyph = Kit45.art("ICON-SOUND")
	snd.glyph_rect = Rect2(12, 12, 20, 20)
	var cross := Control.new()
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.size = snd.art.size
	cross.draw.connect(func():
		if Sfx.heard():
			return
		var q := cross.size
		var lw := maxf(1.5, 1.8 * st.u)
		cross.draw_line(q * Vector2(0.62, 0.36), q * Vector2(0.80, 0.64), Color("e0485c"), lw)
		cross.draw_line(q * Vector2(0.80, 0.36), q * Vector2(0.62, 0.64), Color("e0485c"), lw))
	snd.add_child(cross)
	snd.pressed.connect(func():
		Sfx.toggle_all()
		Sfx.play_ui("tap")
		cross.queue_redraw())
	return x


static func width(t: String, pt: float, head := true) -> float:
	return (UiKit.HEAD if head else UiKit.BODY).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x * maxf(pt, floor_pt) / 100.0


static func wrap(t: String, pt: float, w: float, head := false) -> Array:
	## The words of t on lines of at most w points.
	var out := []
	var cur := ""
	for word in t.split(" ", false):
		var next := word if cur == "" else cur + " " + word
		if cur != "" and width(next, pt, head) > w:
			out.append(cur)
			cur = word
		else:
			cur = next
	if cur != "":
		out.append(cur)
	return out


static func pt_box(st: Kit45.Stage, page: Control, r: Rect2) -> Rect2:
	## A screen rect (MenuRoom.box) in the stage's points; page = the Control the stage fills.
	return st.pt_of(Rect2((r.position - page.position) / page.scale, r.size / page.scale))


static func tap_out(st: Kit45.Stage, page: Control, call: Callable) -> void:
	## Everything behind what is drawn next: a tap there closes it.
	var c := Control.new()
	c.name = "TapOut"
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.position = -page.position / page.scale
	c.size = page.get_viewport_rect().size / page.scale
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			Sfx.play_ui("back")
			call.call_deferred())
	st.add_child(c)


static func tap44(m) -> void:
	## Keys drawn under 44 pt (short phones, a notch, a sheet) take touches on 44 pt: the area grows past the picture, at most
	## to the middle of the gap to the next key beside it. Nothing is drawn differently. Call it when the page is built.
	var pt: float = UiKit.pt_per_px(m.get_viewport().get_visible_rect().size)
	for b in m.find_children("*", "Button", true, false):
		if not b is Kit45.Btn or b.is_queued_for_deletion():
			continue
		var per: Vector2 = b.get_parent().get_global_transform().get_scale() * pt
		var need := Vector2(44.2 / maxf(per.x, 0.001), 44.2 / maxf(per.y, 0.001))
		var r := Rect2(b.position, b.size)
		var free := [1e6, 1e6, 1e6, 1e6]                   # left, top, right, bottom
		for o in b.get_parent().get_children():
			if o == b or not o is BaseButton or o.is_queued_for_deletion() or not o.visible or o.mouse_filter == Control.MOUSE_FILTER_IGNORE:
				continue
			var q := Rect2(o.position, o.size)
			if q.intersects(r):
				continue
			if q.position.x < r.end.x and q.end.x > r.position.x:
				if q.end.y <= r.position.y:
					free[1] = minf(free[1], (r.position.y - q.end.y) / 2.0)
				else:
					free[3] = minf(free[3], (q.position.y - r.end.y) / 2.0)
			elif q.position.y < r.end.y and q.end.y > r.position.y:
				if q.end.x <= r.position.x:
					free[0] = minf(free[0], (r.position.x - q.end.x) / 2.0)
				else:
					free[2] = minf(free[2], (q.position.x - r.end.x) / 2.0)
		var grow := [0.0, 0.0, 0.0, 0.0]
		for ax in range(2):
			var miss: float = maxf(need[ax] - r.size[ax], 0.0)
			var a: float = minf(miss / 2.0, free[ax])
			var c: float = minf(miss - a, free[ax + 2])
			grow[ax] = minf(miss - c, free[ax])
			grow[ax + 2] = c
		b.tap_more = Vector4(grow[0], grow[1], grow[2], grow[3])


static func icon(st: Kit45.Stage, t: Texture2D, cx: float, cy: float, h: float, col := Kit45.INK44) -> void:
	if t != null:
		st.pic(Kit45.white(t), cx - h / 2.0, cy - h / 2.0, h, h, false, col).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
