class_name TopBar
extends Control
## The app shell's header (UI remake 45B, Daniele 11-18; GAP-LIST §0): the 45B HEADER-CABINET full width, OOZE /
## SYNDICATE in cream type and the Overlord crest at the left, two currency wells (SCRAP, CHIPS, thousands comma), the
## LEVEL well (tap: PROFILE) and three square cream keys (SOUND, SETTINGS, ?) at the right - the remake's HOME header,
## 812 x 34 pt, left group anchored left, right group anchored right. `slim` (a phone's subflow): BACK replaces the
## wordmark and the right group stays off, so the page keeps its height.

signal help_pressed
signal options_pressed
signal profile_pressed
signal back_pressed

const SLIM_H_PT := 37.0                            # the slim bar (a phone's subflow: BACK only) keeps the native height
const H_PT := 42.0                                 # ui-home-0307: 42 pt (was the native 37) to hold its keys 30 % bigger (32 pt)

var menu                                           # the Menu (untyped: the pieces load without menu.gd)
var slim := false
var glass := false                                 # (kept for callers: HOME's header is the same cabinet now)
var u := 1.0                                       # canvas units per pt (Kit45.Stage of the content)


static func make(m, crumb: String, f := "vex", p_slim := false) -> TopBar:
	var t := TopBar.new()
	t.menu = m
	t.slim = p_slim
	t._build(crumb, f)
	return t


func bar_height() -> float:
	return size.y


func _L(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(Vector2(x, y) * u, Vector2(w, h) * u)


func _Rt(x: float, y: float, w: float, h: float) -> Rect2:
	## A right-group rect: the remake's x measured from the 812 pt right edge, anchored to this bar's right edge.
	return Rect2(Vector2(size.x - (Kit45.DW - x) * u, y * u), Vector2(w, h) * u)


func _build(crumb: String, _f: String) -> void:
	var w: float = menu.content.size.x
	u = minf(w / Kit45.DW, float(menu.content.size.y) / Kit45.DH)
	position = Vector2.ZERO
	size = Vector2(w, (SLIM_H_PT if slim else H_PT) * u)   # (slim: BACK alone fits the native 37 pt, the legacy pages keep their room)
	mouse_filter = Control.MOUSE_FILTER_PASS
	var c := UiKit.label(menu, crumb.to_upper(), 12, UiKit.MUTED, true, 3)
	c.visible = false                                # Daniele 2026-11-05: no breadcrumbs (kept, hidden: the string names the page)
	add_child(c)
	if slim:
		var back := _key("KEY-SMALL", _L(14, 3.5, 86, 30), "←  BACK", Callable(menu, "bar_back"))   # 64 x 22 -> 86 x 30 pt
		back.size_pt = 12.5
		queue_redraw()
		return
	_text("OOZE", _L(16, 6, 104, 20), 17.0, UiKit.INK, true)
	_text("SYNDICATE", _L(16, 25, 104, 11), 7.5, UiKit.MUTED, false)
	# IMPORT-45B-SPEC fix 1 (Daniele: the dash rule "very small almost invisible"): FLUTED-TRIM at mockup size (85.5 x 7.75 pt)
	# either side of the crest, centre y 19.75, as painted; kept only with >= 6 pt clear of the right group, never scaled
	var right_x := size.x - (Kit45.DW - 356.0) * u
	for tx in [127.0, 282.0]:
		if (tx + 85.5 + 6.0) * u <= right_x:
			Bars45.ornament(self, "FLUTED-TRIM", _L(tx, 17.125, 85.5, 7.75))
	Bars45.bolts(self, size, u)
	var crest := TextureRect.new()
	crest.texture = Kit45.art("OVERLORD-CREST")
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cr := _L(235, 9.75, 28, 22.5)                # the mockup crest (spec fix 1), centred in the 42 pt bar
	crest.position = cr.position
	crest.size = cr.size
	add_child(crest)
	# right group: SCRAP, CHIPS, LEVEL, SOUND, SETTINGS, ? (ui-home-0307: every key and well x1.3, A6 HOME master)
	_well("COUNTER-WELL", _Rt(356, 5, 107, 32), "CUR-1", Progression.balance("soft"), "SCRAP")
	_well("COUNTER-WELL", _Rt(469, 5, 82, 32), "CUR-2", Progression.balance("premium"), "CHIPS")
	var lv := Kit45.Piece.new()
	lv.fam = "LEVEL-WELL"
	lv.key = "80x24pt"
	lv.a6 = true
	lv.u = u
	var lr := _Rt(557, 5, 104, 32)                   # 80 x 24 -> 104 x 32 pt (tap: PROFILE)
	lv.position = lr.position
	lv.size = lr.size
	add_child(lv)
	var level := int(Progression.level_for(Progression.xp)["level"])
	_text("LEVEL %d" % level, lr, 13.0, UiKit.INK, false, 1)
	var prof := _tap(lr.grow_individual(3 * u, 5 * u, 3 * u, 6 * u), Callable(menu, "show_profile"))   # 83 x 35 -> 110 x 43 pt
	prof.tooltip_text = "PROFILE"
	var snd := _key("UTILITY-BUTTON", _Rt(667, 5, 41, 32), "", Callable())   # 31 x 24 -> 41 x 32 pt
	snd.tooltip_text = "SOUND"
	snd.glyph = Kit45.art("ICON-SOUND")
	snd.glyph_rect = Rect2(8, 4, 15, 16)
	snd.selected = false
	var cross := Control.new()                       # SOUND OFF: a cross beside the speaker (note 16: never a broken glyph)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.position = snd.art.position
	cross.size = snd.art.size
	cross.draw.connect(func():
		if Music.music_on():
			return
		var q := cross.size
		var lw := maxf(1.5, 1.6 * u)
		cross.draw_rect(Rect2(q * Vector2(0.18, 0.12), q * Vector2(0.64, 0.76)), Color(Kit45.INK_DARK, 0.0))
		cross.draw_line(q * Vector2(0.58, 0.32), q * Vector2(0.82, 0.68), Color("b3263a"), lw)
		cross.draw_line(q * Vector2(0.82, 0.32), q * Vector2(0.58, 0.68), Color("b3263a"), lw))
	snd.add_child(cross)
	snd.pressed.connect(func():
		Music.toggle_on()                            # OFF at once, everywhere (Music.set_on stops the players itself)
		Sfx.play_ui("tap")
		cross.queue_redraw())
	var gear := _key("UTILITY-BUTTON", _Rt(714, 5, 41, 32), "", Callable(menu, "show_options"))
	gear.tooltip_text = "OPTIONS"
	gear.glyph = Kit45.art("ICON-SETTINGS")
	gear.glyph_rect = Rect2(8, 4, 15, 16)
	var help := _key("UTILITY-BUTTON", _Rt(761, 5, 41, 32), "?", Callable(menu, "show_help"))
	help.tooltip_text = "HELP"
	help.glyph = Kit45.art("ICON-HELP")
	help.glyph_rect = Rect2(8, 4, 15, 16)
	help.label = ""
	queue_redraw()


func _key(fam: String, r: Rect2, label: String, call: Callable) -> Kit45.Btn:
	var b := Kit45.Btn.new()
	b.m = menu
	b.fam = fam
	b.a6 = true                                       # the header is A6 (the LOCKED HOME master) on every page
	b.key = Kit45.nearest(fam, r.size.x / u / Kit45.GROW, r.size.y / u / Kit45.GROW, true)
	b.label = label
	b.u = u
	var hit := maxf(r.size.y, Kit45.MIN_HIT * u)
	b.position = Vector2(r.position.x, maxf(0.0, r.position.y - (hit - r.size.y) / 2.0))
	b.size = Vector2(r.size.x, hit)
	b.art = Rect2(Vector2(0, r.position.y - b.position.y), r.size)
	if call.is_valid():
		b.pressed.connect(func(): UiKit.acknowledge(b, call))
	add_child(b)
	return b


func _tap(r: Rect2, call: Callable) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for sn in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(sn, StyleBoxEmpty.new())
	b.position = r.position
	b.size = r.size
	b.pressed.connect(func(): UiKit.acknowledge(b, call))
	add_child(b)
	return b


func _text(t: String, r: Rect2, size_pt: float, col: Color, head := false, align := 0) -> Kit45.Txt:
	var l := Kit45.Txt.new()
	l.m = menu
	l.text = t
	l.size_cu = size_pt * u
	l.col = col
	l.head = head
	l.align = align
	l.position = r.position
	l.size = r.size
	add_child(l)
	return l


func _well(fam: String, r: Rect2, glyph: String, amount: int, tip: String) -> void:
	var p := Kit45.Piece.new()
	p.fam = fam
	p.a6 = true
	p.key = Kit45.nearest(fam, r.size.x / u / Kit45.GROW, r.size.y / u / Kit45.GROW, true)
	p.u = u
	p.position = r.position
	p.size = r.size
	p.tooltip_text = tip
	add_child(p)
	var g := TextureRect.new()
	g.texture = Kit45.art(glyph)
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.position = r.position + Vector2(11, 7) * u
	g.size = Vector2(18, 18) * u
	add_child(g)
	_text(group(amount), Rect2(r.position + Vector2(33, 0) * u, Vector2(r.size.x - 41.0 * u, r.size.y)), 13.0, UiKit.INK, false, 2)


static func group(n: int) -> String:
	## 6620 -> "6,620" (the remake's thousands comma).
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _draw() -> void:
	var sf: Vector4 = menu.safe                       # the cabinet reaches over the notch bands and the status bar
	Kit45.nine(self, Kit45.tex("HEADER-CABINET-812x37pt-STATIC.png", true), Rect2(-sf.x, -sf.y, size.x + sf.x + sf.z, size.y + sf.y),
			Kit45.variant("HEADER-CABINET", "", true)["slice"], u)
