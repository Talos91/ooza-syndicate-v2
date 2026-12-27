class_name PageI5
extends RefCounted
## What every menu page of the new interface shares (`--hud-i5`, Astra's painted parts of round 12): places in shape px of a 2532 x 1170 page,
## pieces, words, keys, the pipe with its sleeves, the bottom bar with PLAY. Pages: ArmiesI5 (HomeI5 uses the bar). Everything left of the middle
## is the mirror of what is right of it. The game draws words, icons, goo and the player's colour; the parts are neutral.

const S := Vector2(2532, 1170)
const TABS := [["HOME", 363.0, "home"], ["ARMIES", 699.0, "armies"], ["PROFILE", 1503.0, "profile"], ["GUIDE", 1839.0, "guide"]]
var m
var st: Kit45.Stage
var art: HomeI5.Art                                  # what pieces are drawn on (over() starts a new layer)
var u: float                                         # stage units per shape px
var o: Vector2                                       # the page's 0, 0: centred
var size: Vector2
var page: Vector2                                    # the content's offset on the screen (notch)
var full: Vector2


static func open(menu, stage: Kit45.Stage, wide := 2440.0) -> PageI5:
	## wide = the shape px that must fit across: a narrower screen draws the page smaller.
	var p := PageI5.new()
	p.m = menu
	p.st = stage
	p.size = menu.content.size
	p.page = menu.content.position / menu.content.scale
	p.full = menu.get_viewport().get_visible_rect().size / menu.content.scale
	p.u = minf(stage.H * stage.u / S.y if stage.H <= 376.0 else stage.u * 375.0 / S.y, p.size.x / wide)
	p.o = Vector2((p.size.x - S.x * p.u) / 2.0, (p.size.y - S.y * p.u) / 2.0)
	p.over()
	return p


func row(i: int) -> void:
	## A page taller than 2532 x 1170: 0 = the header stays at the top, 1 / 2 = the rows between stand in the middle, a little further apart, so touches
	## never meet (bar() keeps to the foot by itself).
	var spare := maxf(size.y - S.y * u, 0.0)
	var gap := minf(spare / 3.0, 40.0 * u)
	o.y = [minf(spare / 6.0, 45.0 * u) if spare > 0.0 else (size.y - S.y * u) / 2.0, (spare - gap) / 2.0, (spare + gap) / 2.0][i]


func need() -> float:
	## 44 pt in shape px.
	return 44.2 / (UiKit.pt_per_px(m.get_viewport().get_visible_rect().size) * m.content.scale.y) / u


func over() -> void:
	art = HomeI5.Art.new()
	art.size = size
	st.add_child(art)


func at(r: Rect2) -> Rect2:
	return Rect2(o + r.position * u, r.size * u)


func put(n: String, r: Rect2, mod := Color.WHITE, mirror := false) -> void:
	var q := at(r)
	art.calls.append(func(ci): HudI5.piece(ci, n, q, u, mod, false, mirror))


func tabbed(n: String, r: Rect2, tab: float) -> void:
	## panel-tab / quote-box as ONE frame of any size: `tab` = the width of its tab.
	var q := at(r)
	art.calls.append(func(ci): HudI5.tabbed(ci, n, q, tab, u))


func say(t: String, r: Rect2, pt: float, col := Kit45.INK44, head := true, align := 0, lit := false) -> void:
	var q := at(r)
	if lit:                                              # on a lit key: a dark edge under the word
		for d in [Vector2(0, 4), Vector2(3, 2), Vector2(-3, 2), Vector2(0, -2)]:
			say(t, Rect2(r.position + d, r.size), pt, Color(0.02, 0.03, 0.05, 0.42), head, align)
	art.calls.append(func(ci):
		if align > 0:                                    # to the right edge
			var f: Font = UiKit.HEAD if head else UiKit.BODY
			var w := minf(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(maxf(pt * u * 3.0, Kit45.floor_px(m))))).x, q.size.x)
			HomeI5._say(ci, m, t, Rect2(q.end.x - w, q.position.y, w + 1.0, q.size.y), pt * u * 3.0, col, head, -1)
		else:
			HomeI5._say(ci, m, t, q, pt * u * 3.0, col, head, align))


func pic(t: Texture2D, r: Rect2, col := Kit45.INK44, white := true) -> void:
	if t == null:
		return
	var q := at(r)
	var w: Texture2D = Kit45.white(t) if white else t
	art.calls.append(func(ci): ci.draw_texture_rect(w, q, false, col))


func hit(r: Rect2, text: String, call: Callable, off := false) -> Button:
	## The touch: 44 pt or more, also where the page is drawn smaller.
	var q := at(r)
	var least := need() * u
	var gx := maxf(least - q.size.x, 0.0) / 2.0
	var gy := maxf(least - q.size.y, 0.0) / 2.0
	var p := st.pt_of(q.grow_individual(gx, gy, gx, gy))
	var b := st.tap(p.position.x, p.position.y, p.size.x, p.size.y, call)
	b.text = text
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.TRANSPARENT)   # (the word is drawn by the art; tests and screen readers find it here)
	b.add_theme_font_size_override("font_size", 1)
	b.disabled = off
	b.clip_text = true
	b.draw.connect(func():
		if b.is_pressed():
			b.draw_colored_polygon(HudP1.round_rect_pts(Rect2(q.position - b.position, q.size), minf(q.size.x, q.size.y) / 2.0), Color(0, 0, 0, 0.28)))
	return b


func key(n: String, r: Rect2, lit := false, col := Color.WHITE) -> void:
	## A key; lit = its neutral lit painting in `col`, with a glow of that colour round it.
	put(n, r)
	if not lit:
		return
	var q := at(r)
	var rad := minf(q.size.y, q.size.x) * 0.45
	art.calls.append(func(ci):
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.set_corner_radius_all(int(rad))
		sb.shadow_color = Color(col, 0.55)
		sb.shadow_size = int(18.0 * u)
		ci.draw_style_box(sb, q.grow(-2.0 * u))
		HudI5.piece(ci, n + "-lit", q, u, lamp(col))
		var ln := StyleBoxFlat.new()                       # the light's edge along the rim
		ln.draw_center = false
		ln.set_corner_radius_all(int((minf(r.size.y, 132.0) / 2.0 - 7.0) * u))
		ln.set_border_width_all(maxi(1, int(round(4.0 * u))))
		ln.border_color = Color(col.lightened(0.35), 0.9)
		ci.draw_style_box(ln, q.grow(-7.0 * u)))


static func pill(r: Rect2) -> PackedVector2Array:
	## A bar or a circle with round ends (no point twice: the triangulation needs that).
	var rad := minf(r.size.x, r.size.y) / 2.0
	var pts := PackedVector2Array()
	for i in range(48):
		var a := TAU * (i + 0.5) / 48.0
		var d := Vector2(cos(a), sin(a))
		pts.append(r.get_center() + d * rad + Vector2(signf(d.x) * (r.size.x / 2.0 - rad), signf(d.y) * (r.size.y / 2.0 - rad)))
	return pts


static func lamp(col: Color) -> Color:
	## A player's colour as light through the neutral lit glass (its grey is about 0.6).
	return Color(col.r * 1.35 + 0.05, col.g * 1.35 + 0.05, col.b * 1.35 + 0.05, 1.0)


func pipe(x0: float, x1: float, y: float, h: float, flip := false) -> void:
	## The menu's pipe: its bands repeat at their own size; flip = the mirror (the right half of a page).
	var q := at(Rect2(x0, y, x1 - x0, h))
	art.calls.append(func(ci): HudI5.piece(ci, "menu-tube-straight", q, u * h / 93.0, Color.WHITE, false, flip))


func sleeve(x: float, y: float, h: float, flip := false) -> void:
	## One brass band round a pipe; x = its outer edge towards the screen's side, y = the pipe's middle.
	var w := 56.0 * h / 111.0
	put("menu-sleeve", Rect2(x - (w if flip else 0.0), y - h / 2.0, w, h), Color.WHITE, flip)


func both(call: Callable) -> void:
	## call(x -> px, flip): once for the left side, once mirrored for the right.
	call.call(func(x: float) -> float: return x, false)
	call.call(func(x: float) -> float: return S.x - x, true)


func bar(sel: String) -> void:
	## The bottom bar: pipe, two sleeves a side, housing, four keys, PLAY. It stays at the foot, also of a taller page.
	var keep := o
	o.y = size.y - S.y * u
	var x0 := (-page.x - o.x) / u
	var x1 := x0 + full.x / u
	pipe(x0, S.x / 2.0, 1026, 93)
	pipe(S.x / 2.0, x1, 1026, 93, true)
	both(func(x: Callable, f: bool):
		sleeve(x.call(200.0), 1072.5, 111, f)
		sleeve(x.call(279.0), 1072.5, 111, f))
	put("housing-left", Rect2(319, 996, 108, 153))
	put("housing-middle", Rect2(426, 996, 1680, 153))
	put("housing-right", Rect2(2105, 996, 108, 153))
	var seat: Color = UiKit.accent(m.faction)
	for it in TABS:
		var r := Rect2(it[1], 1006.5, 330, 132)
		var id: String = it[2]
		key("key-bottom", r, id == sel, seat)
		pic(HomeI5._house() if id == "home" else Kit45.art("NAV-%s-INK" % it[0]), Rect2(r.position.x + 40, 1042.5, 60, 60))
		say(it[0], Rect2(r.position.x + 108, 1047, 196, 50), 14.0, Kit45.INK44, true, 0, id == sel)
		if id != sel or id != "home":
			hit(r, it[0], func(): m._on_tab(id))
	put("play-raised", Rect2(1029, 960, 474, 204))
	say("PLAY", Rect2(1107, 1020, 318, 84), 24.0, Color("2a1608"))
	hit(Rect2(1041, 966, 450, 183), "PLAY", m.deploy)
	o = keep


func top(title: String, sub: String, back := Callable(), back_word := "") -> void:
	## The page header on its pipe: name and what to do, SCRAP, CHIPS, LEVEL (-> PROFILE), sound, settings.
	var x0 := (-page.x - o.x) / u
	pipe(x0, 160, 49, 60)
	pipe(S.x - 160, x0 + full.x / u, 49, 60, true)
	both(func(x: Callable, f: bool): sleeve(x.call(80.0), 79.0, 78, f))
	put("header", Rect2(117, 6, 2298, 146))
	say(title, Rect2(183, 20, 700, 62), 19.0, Kit45.INK44, true, -1)
	say(sub, Rect2(183, 86, 980, 45), 13.0, Kit45.TEAL44, false, -1)
	if back.is_valid():
		key("key-oval", Rect2(860, 13, 390, 132))
		say(back_word, Rect2(890, 51, 330, 56), 13.0)
		hit(Rect2(860, 13, 390, 132), back_word, back)
	var sx := 2235.0 - maxf(150.0, need() + 1.0)            # (a small phone: SOUND steps aside, so the two touches never meet)
	Progression.level()
	for it in [["CUR-1", "soft", 1300.0], ["CUR-2", "premium", 1558.0]]:
		pic(Kit45.art(it[0]), Rect2(it[2], 53, 52, 52))
		say(TopBar.group(int(Progression.balance(it[1]))), Rect2(it[2] + 70, 52, 130, 54), 15.0)
	for x in [1511.0, 1769.0]:
		var q := at(Rect2(x, 48, 3, 62))
		art.calls.append(func(ci): ci.draw_rect(q, HudI5.METAL))
	say("LEVEL %d" % int(Progression.level_for(Progression.xp)["level"]), Rect2(1782, 52, sx - 1794, 54), 15.0)
	hit(Rect2(1782, 13, sx - 1794 - maxf(need() - 144.0, 0.0) / 2.0, 132), "", m.show_profile).tooltip_text = "PROFILE"
	for x in [sx, 2235.0]:
		key("key-oval", Rect2(x, 13, 144, 132))
	pic(Kit45.art("ICON-SOUND"), Rect2(sx + 39, 46, 66, 66))
	pic(Kit45.art("ICON-SETTINGS"), Rect2(2274, 46, 66, 66))
	var cross := at(Rect2(sx + 54, 61, 36, 36))
	art.calls.append(func(ci):
		if not Music.music_on():
			ci.draw_line(cross.position, cross.end, HomeI5.RED, 7.0 * u, true))
	var a := art
	hit(Rect2(sx, 13, 144, 132), "", func():
		Music.toggle_on()
		Sfx.play_ui("tap")
		a.queue_redraw()).tooltip_text = "SOUND"
	var gear := hit(Rect2(2235, 13, 144, 132), "", m.show_settings)
	gear.name = "SettingsGear"
	gear.tooltip_text = "SETTINGS"
