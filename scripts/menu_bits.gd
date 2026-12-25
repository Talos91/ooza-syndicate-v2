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
	## Top right, as in the pages' bar: SETTINGS (coming soon) and SOUND with its cross when off. Returns the group's left edge.
	var x := st.W - 10.0 - 44.0
	var gear := st.key("KEY44", x, 5, 44, 44, "", Callable(), false, true)
	gear.name = "SettingsSoon"
	gear.tooltip_text = "SETTINGS · COMING SOON"
	gear.glyph = Kit45.art("ICON-SETTINGS")
	gear.glyph_rect = Rect2(15, 6, 14, 14)
	Life44.t44(st, x + 22.0, 33.0, 44, "SOON", 12.5, Kit45.INK44_OFF, true, 1, true)
	x -= 50.0
	var snd := st.key("KEY44", x, 5, 44, 44, "", Callable())
	snd.tooltip_text = "SOUND"
	snd.glyph = Kit45.art("ICON-SOUND")
	snd.glyph_rect = Rect2(12, 12, 20, 20)
	var cross := Control.new()
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.size = snd.art.size
	cross.draw.connect(func():
		if Music.music_on():
			return
		var q := cross.size
		var lw := maxf(1.5, 1.8 * st.u)
		cross.draw_line(q * Vector2(0.62, 0.36), q * Vector2(0.80, 0.64), Color("e0485c"), lw)
		cross.draw_line(q * Vector2(0.80, 0.36), q * Vector2(0.62, 0.64), Color("e0485c"), lw))
	snd.add_child(cross)
	snd.pressed.connect(func():
		Music.toggle_on()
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
			call.call_deferred())
	st.add_child(c)


static func icon(st: Kit45.Stage, t: Texture2D, cx: float, cy: float, h: float, col := Kit45.INK44) -> void:
	if t != null:
		st.pic(Kit45.white(t), cx - h / 2.0, cy - h / 2.0, h, h, false, col).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
