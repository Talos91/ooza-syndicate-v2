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
const H_PT := 54.0                                 # menu44 (Daniele "Yes, lock S2" 2026-12-02): the 54 pt HEADER-BAR, 44 pt keys, 36 pt wells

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
	_build44()
	queue_redraw()


func _build44() -> void:
	## menu44 (BUILD-HANDOFF rule 5): the OOZE / SYNDICATE logo on HOME only, every other page its title + a teal sub-line
	## (menu.hdr44_title / hdr44_sub); the right group = SCRAP, CHIPS, LEVEL (tap: PROFILE), SOUND, SETTINGS ("?" is gone:
	## the GUIDE tab). Rects from the S2 manifest, anchored to the bar's right edge (16 pt in).
	var W := size.x / u
	var title := str(menu.get("hdr44_title")) if menu.get("hdr44_title") != null else ""
	if title != "":
		_text(title, _L(28, 7, 340, 25), 19.0, Kit45.INK44, true)
		_text(str(menu.get("hdr44_sub")), _L(29, 32, 340, 16), 12.5, Kit45.TEAL44, false)
	else:
		_text("OOZE", _L(28, 6, 200, 24), 18.0, Kit45.INK44, true)
		_text("SYNDICATE", _L(28, 28, 200, 17), 13.0, Kit45.MUTED44, false)
	var ux := W - 16.0 - 94.0
	var x := ux - 10.0 - 288.0 - 12.0
	_well44("WELL44", _L(x, 9, 92, 36), "CUR-1", Progression.balance("soft"), "SCRAP")
	_well44("WELL44", _L(x + 98, 9, 92, 36), "CUR-2", Progression.balance("premium"), "CHIPS")
	var lv := Kit45.Piece.new()
	lv.fam = "LEVEL44"
	lv.u = u
	var lr := _L(x + 196, 9, 104, 36)
	lv.position = lr.position
	lv.size = lr.size
	add_child(lv)
	var level := int(Progression.level_for(Progression.xp)["level"])
	_text("LEVEL %d" % level, lr, 15.0, Kit45.INK44, true, 1)
	var prof := _tap(lr.grow_individual(0, 4 * u, 0, 4 * u), Callable(menu, "show_profile"))   # 104 x 44 pt
	prof.tooltip_text = "PROFILE"
	var snd := _key44(_L(ux, 5, 44, 44), Callable())
	snd.tooltip_text = "SOUND"
	snd.glyph = Kit45.art("ICON-SOUND")
	snd.glyph_rect = Rect2(12, 12, 20, 20)
	var cross := Control.new()                       # SOUND OFF: a cross beside the speaker (note 16: never a broken glyph)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.position = snd.art.position
	cross.size = snd.art.size
	cross.draw.connect(func():
		if Music.music_on():
			return
		var q := cross.size
		var lw := maxf(1.5, 1.8 * u)
		cross.draw_line(q * Vector2(0.62, 0.36), q * Vector2(0.80, 0.64), Color("e0485c"), lw)
		cross.draw_line(q * Vector2(0.80, 0.36), q * Vector2(0.62, 0.64), Color("e0485c"), lw))
	snd.add_child(cross)
	snd.pressed.connect(func():
		Music.toggle_on()                            # OFF at once, everywhere (Music.set_on stops the players itself)
		Sfx.play_ui("tap")
		cross.queue_redraw())
	# SETTINGS COMING SOON (Daniele 2026-12-04: "remove the SETTINGS picker for now (just mark it coming soon)"): the gear is a
	# disabled key like HOME's CAMPAIGN / TRAINING SOON key (Kit45 DISABLED art, no call: a tap does nothing), the gear glyph
	# small at the top and SOON under it. The SETTINGS page (menu.show_options) stays in the code for when it comes back;
	# sound / music / volume live on in the speaker here and in PAUSE > SETTINGS, sharing / privacy / delete in PROFILE > ACCOUNT.
	var gear := _key44(_L(ux + 50, 5, 44, 44), Callable())
	gear.disabled = true
	gear.tooltip_text = "SETTINGS · COMING SOON"
	gear.glyph = Kit45.art("ICON-SETTINGS")
	gear.glyph_rect = Rect2(15, 6, 14, 14)
	gear.name = "SettingsSoon"
	_text("SOON", _L(ux + 50, 23, 44, 20), 12.5, Kit45.INK44_OFF, true, 1)


func _key44(r: Rect2, call: Callable) -> Kit45.Btn:
	var b := Kit45.Btn.new()
	b.m = menu
	b.fam = "KEY44"
	b.key = "44x44pt"
	b.u = u
	b.position = r.position
	b.size = r.size
	b.art = Rect2(Vector2.ZERO, r.size)
	if call.is_valid():
		b.pressed.connect(func(): UiKit.acknowledge(b, call))
	add_child(b)
	return b


func _well44(fam: String, r: Rect2, glyph: String, amount: int, tip: String) -> void:
	var p := Kit45.Piece.new()
	p.fam = fam
	p.u = u
	p.position = r.position
	p.size = r.size
	p.tooltip_text = tip
	add_child(p)
	var g := TextureRect.new()
	g.texture = Kit45.white(Kit45.art(glyph))
	g.modulate = Kit45.INK44
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.position = r.position + Vector2(9, 10) * u
	g.size = Vector2(16, 16) * u
	add_child(g)
	_text(group(amount), Rect2(r.position + Vector2(28, 1) * u, Vector2(r.size.x - 40.0 * u, r.size.y)), 15.0, Kit45.INK44, true, 2)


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
	if slim:
		Kit45.nine(self, Kit45.tex("HEADER-CABINET-812x37pt-STATIC.png", true), Rect2(-sf.x, -sf.y, size.x + sf.x + sf.z, size.y + sf.y),
				Kit45.variant("HEADER-CABINET", "", true)["slice"], u)
		return
	Kit45.draw_part(self, "HEADER44", "", "STATIC", Rect2(-sf.x, -sf.y, size.x + sf.x + sf.z, size.y + sf.y), u)
