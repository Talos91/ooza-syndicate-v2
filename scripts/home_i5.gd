class_name HomeI5
extends RefCounted
## HOME "B6-2" from Astra's shapes (interface round 6, version 1; Daniele 2026-12-28: the copper logo of the loading screen top left, the motto
## under it, no Dr. Vesk). Behind `--hud-i5` like HudI5, whose pieces it draws with. Places are parts.json's, in ITS px (2532 x 1170; 3 px = 1 pt):
## the logo hangs on the left edge, header and mode panel on the right edge, the bar with PLAY on the middle of the foot.

const S := Vector2(2532, 1170)
const LOGO := Rect2(8, 0, 428, 189)                  # the crop with its glow; the letters fill 39..397 x 30..162
const MOTTO := Rect2(39, 171, 560, 41)
const RED := Color("e0485c")


class Art extends Control:
	var calls := []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		HudI5.smooth(self)
		for c in calls:
			c.call(self)


static func draw(m) -> void:
	var st := MenuBits.stage(m, m.content, m.content.size)
	st.name = "HomeStage"
	m._stage = st
	var u := st.H * st.u / S.y if st.H <= 376.0 else st.u * 375.0 / S.y   # stage units per shape px (a taller page: the same size)
	var size: Vector2 = m.content.size
	var page: Vector2 = m.content.position / m.content.scale
	var full: Vector2 = m.get_viewport().get_visible_rect().size / m.content.scale
	var L := 0.0
	var R := size.x - S.x * u                             # the shapes' x 0 for what hangs on the right
	var M := size.x / 2.0 - S.x / 2.0 * u                 # ... and on the middle
	var B := size.y - S.y * u                             # the shapes' y 0 for the foot
	var P := B / 2.0                                      # the mode panel: midway on a taller page
	var k := u * 3.0                                      # stage units per pt
	var at := func(r: Rect2, ox: float, oy: float) -> Rect2: return Rect2(ox + r.position.x * u, oy + r.position.y * u, r.size.x * u, r.size.y * u)
	MenuBits.shade(st, Rect2(-page.x, -page.y, size.x * 0.42 + page.x, size.y * 0.30 + page.y), Vector2(0, 0), Vector2(0.7, 0.9), 0.72)
	MenuBits.shade(st, Rect2(-page.x, size.y * 0.76, full.x, full.y - size.y * 0.76), Vector2(0, 0.8), Vector2(0, 0), 0.6)
	var art := Art.new()
	art.name = "HomeArt"
	art.size = size
	st.add_child(art)
	var put := func(n: String, r: Rect2, ox: float, oy: float) -> void:
		var q: Rect2 = at.call(r, ox, oy)
		art.calls.append(func(ci): HudI5.piece(ci, n, q, u))
	var say := func(t: String, r: Rect2, ox: float, oy: float, pt: float, col: Color, head := true, align := 0) -> void:
		var q: Rect2 = at.call(r, ox, oy)
		art.calls.append(func(ci): _say(ci, m, t, q, pt * k, col, head, align))
	var pic := func(t: Texture2D, r: Rect2, ox: float, oy: float, col := Kit45.INK44) -> void:
		var q: Rect2 = at.call(r, ox, oy)
		var w := Kit45.white(t) if t != null else null
		art.calls.append(func(ci): if w != null: ci.draw_texture_rect(w, q, false, col))
	var hit := func(r: Rect2, ox: float, oy: float, text: String, call: Callable, off := false) -> Button:
		var q: Rect2 = at.call(r, ox, oy)
		var need: float = 44.2 / (UiKit.pt_per_px(m.get_viewport().get_visible_rect().size) * m.content.scale.y)   # 44 pt also where the page is drawn smaller
		q = q.grow_individual(maxf(need - q.size.x, 0.0) / 2.0, maxf(need - q.size.y, 0.0) / 2.0, maxf(need - q.size.x, 0.0) / 2.0, maxf(need - q.size.y, 0.0) / 2.0)
		var p := st.pt_of(q)
		var b := st.tap(p.position.x, p.position.y, p.size.x, p.size.y, call)
		b.text = text
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, Color.TRANSPARENT)   # (the word is drawn by the art; tests and screen readers find it here)
		b.add_theme_font_size_override("font_size", 1)
		b.disabled = off
		b.clip_text = true
		var lit: Rect2 = at.call(r, ox, oy)
		b.draw.connect(func():
			if b.is_pressed():
				b.draw_colored_polygon(HudP1.round_rect_pts(Rect2(lit.position - b.position, lit.size), minf(lit.size.x, lit.size.y) / 2.0), Color(0, 0, 0, 0.28)))
		return b
	# --- the name
	var lr: Rect2 = at.call(LOGO, L, 0.0)
	art.calls.append(func(ci):
		for i in range(6):                                  # a soft dark area behind it, its own glow, the copper lit: readable over the shelf
			ci.draw_style_box(_dark(u, i), lr.grow_individual(20.0 * u, 0.0, 10.0 * u, 36.0 * u).grow(-i * 12.0 * u))
		for i in range(2):
			ci.draw_texture_rect(raw("logo-glow"), lr, false, Color(1.2, 1.2, 1.2, 1.0))
		ci.draw_texture_rect(raw("logo"), lr, false, Color(1.55, 1.5, 1.4)))
	say.call("HIT QUOTA. OR BECOME IT.", MOTTO, L, 0.0, 12.5, Kit45.INK44, false, -1)
	# --- header: level, SCRAP, CHIPS, sound, settings, on its tube out through the right edge
	var out := maxf(full.x - page.x - R, size.x - R) / u  # the screen's right edge in shape px
	put.call("menu-tube-straight", Rect2(2385, 55.5, out - 2385, 54), R, 0.0)
	put.call("menu-tube-straight", Rect2(2415, 552, out - 2415, 54), R, P)
	put.call(HudI5.menu("tube-collar"), Rect2(2502, 49.5, 24, 66), R, 0.0)
	put.call(HudI5.menu("tube-collar"), Rect2(2502, 546, 24, 66), R, P)
	put.call("header", Rect2(1557, 6, 945, 153), R, 0.0)
	Progression.level()
	say.call("LEVEL %d" % int(Progression.level_for(Progression.xp)["level"]), Rect2(1596, 55, 198, 54), R, 0.0, 14.0, Kit45.INK44)
	hit.call(Rect2(1566, 17, 240, 132), R, 0.0, "", m.show_profile).tooltip_text = "PROFILE"
	for it in [["CUR-1", "soft", 1838.0], ["CUR-2", "premium", 2015.0]]:
		pic.call(Kit45.art(it[0]), Rect2(it[2], 58, 51, 51), R, 0.0)
		say.call(TopBar.group(int(Progression.balance(it[1]))), Rect2(it[2] + 55, 55, 74, 54), R, 0.0, 14.0, Kit45.INK44)
	for x in [1812.0, 1989.0]:
		var q: Rect2 = at.call(Rect2(x - 1.5, 53, 3, 58), R, 0.0)
		art.calls.append(func(ci): ci.draw_rect(q, HudI5.METAL))
	put.call(HudI5.menu("key-oval"), Rect2(2175, 17, 150, 132), R, 0.0)
	put.call(HudI5.menu("key-oval"), Rect2(2334, 17, 150, 132), R, 0.0)
	pic.call(Kit45.art("ICON-SOUND"), Rect2(2217, 50, 66, 66), R, 0.0)
	pic.call(Kit45.art("ICON-SETTINGS"), Rect2(2376, 50, 66, 66), R, 0.0)
	var cross: Rect2 = at.call(Rect2(2250, 66, 33, 34), R, 0.0)
	art.calls.append(func(ci):
		if not Music.music_on():
			ci.draw_line(cross.position, cross.end, RED, 6.0 * u, true)
			ci.draw_line(Vector2(cross.end.x, cross.position.y), Vector2(cross.position.x, cross.end.y), RED, 6.0 * u, true))
	hit.call(Rect2(2175, 17, 150, 132), R, 0.0, "", func():
		Music.toggle_on()
		Sfx.play_ui("tap")
		art.queue_redraw()).tooltip_text = "SOUND"
	var gear: Button = hit.call(Rect2(2334, 17, 150, 132), R, 0.0, "", m.show_settings)
	gear.name = "SettingsGear"
	gear.tooltip_text = "SETTINGS"
	if m._install_available():                            # (not in Astra's picture: the free place beside the header)
		put.call(HudI5.menu("key-oval"), Rect2(1015, 17, 522, 132), R, 0.0)
		say.call("INSTALL THE GAME", Rect2(1055, 55, 442, 56), R, 0.0, 13.0, Kit45.INK44)
		hit.call(Rect2(1015, 17, 522, 132), R, 0.0, "INSTALL THE GAME", m._open_install)
	# --- the modes
	var web := OS.has_feature("web")
	var back := not Net.rejoin.is_empty()                 # dropped out of a room: back into the same seat
	put.call("panel", Rect2(1932, 279, 570, 594), R, P)
	for y in [300.0, 440.0, 579.0]:
		put.call(HudI5.menu("key-oval"), Rect2(1956, y, 522, 132), R, P)
	if m._online_open or back:
		_light(art, at.call(Rect2(1956, 300, 522, 132), R, P), u, m.faction)
	if back:
		say.call("RECONNECT", Rect2(2014, 320, 406, 50), R, P, 15.0, Kit45.INK44)
		say.call(str(Net.rejoin["code"]), Rect2(2014, 368, 406, 44), R, P, 13.0, Kit45.INK44)
		hit.call(Rect2(1956, 300, 522, 132), R, P, "RECONNECT %s" % str(Net.rejoin["code"]), func(): m.open_room("reconnect"), not web)
	else:
		say.call("ONLINE", Rect2(2014, 337, 406, 56), R, P, 16.0, Kit45.INK44)
		hit.call(Rect2(1956, 300, 522, 132), R, P, "ONLINE", func():
			m._online_open = not m._online_open
			m.show_main())
	var top := {}
	for kind in ["daily", "weekly"]:
		for c in Progression.current_challenges(kind):
			if top.is_empty() and not bool(c.get("claimed", false)):
				top = c
	var n := Progression.claimable()
	if n > 0:                                             # a reward waits
		_light(art, at.call(Rect2(1956, 440, 522, 132), R, P), u, m.faction)
	say.call("CHALLENGES", Rect2(2014, 462, 406, 50), R, P, 15.0, Kit45.INK44)
	put.call("progress", Rect2(2037, 524, 360, 21), R, P)
	var bar: Rect2 = at.call(Rect2(2042, 529, 350.0 * (0.0 if top.is_empty() else clampf(float(top.get("progress", 0)) / maxf(1.0, float(top.get("target", 1))), 0.0, 1.0)), 11), R, P)
	if bar.size.x > bar.size.y:
		art.calls.append(func(ci): ci.draw_colored_polygon(HudP1.round_rect_pts(bar, bar.size.y / 2.0), Kit45.TEAL44))
	hit.call(Rect2(1956, 440, 522, 132), R, P, "CHALLENGES", m.show_challenges).tooltip_text = "%d TO CLAIM" % n if n > 0 else ""
	var cf: String = m._hub_faction()
	var camp := Rect2(1956, 579, 522, 132)
	if Campaign.ENABLED and cf != "":
		say.call("CAMPAIGN", Rect2(2014, 617, 406, 56), R, P, 15.0, Kit45.INK44)
		hit.call(camp, R, P, "CAMPAIGN", func():
			m._hub_f = cf
			m.show_campaign())
	elif TutorialDirector.ENABLED:
		say.call("TRAINING", Rect2(2014, 617, 406, 56), R, P, 15.0, Kit45.INK44)
		hit.call(camp, R, P, "TRAINING", m.show_tutorial)
	else:
		say.call("CAMPAIGN", Rect2(2014, 600, 406, 48), R, P, 15.0, Kit45.MUTED44)
		say.call("SOON", Rect2(2109, 648, 216, 42), R, P, 12.5, Kit45.MUTED44, false)
		hit.call(camp, R, P, "CAMPAIGN SOON", Callable(), true)
	_match(m, art, st, put, say, hit, at, R, P, u)
	# --- the foot: the tube across the whole screen, the housing, PLAY
	var x0 := (-page.x - M) / u
	put.call("menu-tube-straight", Rect2(x0, 1026, full.x / u, 93), M, B)
	put.call("menu-tube-collar", Rect2(194, 1017, 135, 111), M, B)
	put.call("menu-tube-collar", Rect2(2203, 1017, 135, 111), M, B)
	put.call("housing-left", Rect2(319, 996, 108, 153), M, B)
	put.call("housing-middle", Rect2(427, 996, 1678, 153), M, B)
	put.call("housing-right", Rect2(2105, 996, 108, 153), M, B)   # (parts.json: 19 px further right = off the middle, over the bands)
	for it in [["HOME", 363.0, ""], ["ARMIES", 699.0, "armies"], ["PROFILE", 1503.0, "profile"], ["GUIDE", 1839.0, "guide"]]:
		var r := Rect2(it[1], 1007, 330, 132)
		put.call("key-bottom", r, M, B)
		var id: String = it[2]
		if id == "":
			_light(art, at.call(r, M, B), u, m.faction)
			pic.call(_house(), Rect2(r.position.x + 36, 1043, 60, 60), M, B)
		else:
			pic.call(Kit45.art("NAV-%s-INK" % it[0]), Rect2(r.position.x + 36, 1043, 60, 60), M, B)
			hit.call(r, M, B, it[0], func(): m._on_tab(id))
		say.call(it[0], Rect2(r.position.x + 105, 1048, 205, 50), M, B, 14.0, Kit45.INK44)
	var pr: Rect2 = at.call(Rect2(1029, 956, 474, 204), M, B)
	art.calls.append(func(ci): ci.draw_texture_rect(HudI5.tinted("play-raised", HudI5.GLASS, Color("e9b04a")), pr, false))
	say.call("PLAY", Rect2(1107, 1016, 318, 84), M, B, 24.0, Color("2a1608"))
	hit.call(Rect2(1041, 966, 450, 183), M, B, "PLAY", m.deploy)
	var low := size.x / u < 2480.0                        # a narrow page: the housing reaches the corner, the version goes above it
	var ver := st.txt(Rules.version_label(), st.W - 126.0, st.pt_of(at.call(Rect2(0, 940, 10, 10), 0.0, B)).position.y if low else st.H - 18.0, 120.0, 17.0, 12.5, Kit45.MUTED44, false, 2)
	ver.name = "HomeVersionText"
	if m._online_open and not back:
		_online(m, st, R, P, u, web)


static var _raw := {}


static func _dark(u: float, i: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.01, 0.015, 0.02, 0.14)
	sb.set_corner_radius_all(int((90.0 - i * 10.0) * u))
	sb.shadow_color = Color(0.01, 0.015, 0.02, 0.10)
	sb.shadow_size = int(26.0 * u)
	return sb


static func raw(n: String) -> Texture2D:
	if not _raw.has(n):
		_raw[n] = load(HudI5.DIR + n + ".png")
	return _raw[n]


static func _house() -> Texture2D:
	return Kit45.art("NAV-HOME-INK")


static func _say(ci: CanvasItem, m, t: String, r: Rect2, px: float, col: Color, head: bool, align: int) -> void:
	## One line in its box: smaller when it must, never under the screen's text floor.
	var f: Font = UiKit.HEAD if head else UiKit.BODY
	var lo := Kit45.floor_px(m)
	var fs := maxf(px, lo)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0
	fs = maxf(minf(fs, r.size.x / maxf(w, 0.01)), lo)
	var x := r.position.x if align < 0 else r.get_center().x - w * fs / 2.0
	var z := int(round(fs))
	ci.draw_string(f, Vector2(x, r.get_center().y + (f.get_ascent(z) - f.get_descent(z)) / 2.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, col)


static func _light(art: Art, r: Rect2, u: float, faction: String) -> void:
	## The picked key: its glass filled with your goo.
	var q := r.grow(-13.0 * u)
	art.calls.append(func(ci): ci.draw_colored_polygon(HudP1.round_rect_pts(q, q.size.y / 2.0 - 1.0, 12), Color(UiKit.accent(faction).darkened(0.25), 0.9)))


static func _match(m, art: Art, st: Kit45.Stage, put: Callable, say: Callable, hit: Callable, at: Callable, R: float, P: float, u: float) -> void:
	## What PLAY starts: the map with your unit, its name, the rival. Tap = MATCH SETUP.
	var r := Rect2(1956, 719, 522, 135)
	put.call("key-map", r, R, P)
	var sel: Dictionary = m._selected_map()
	var q := st.pt_of(at.call(Rect2(r.position.x + 31, r.position.y + 25, 118, 85), R, P))
	Life44.inset(st, UiKit.map_thumb(MapPool.thumb(str(sel.get("code", "")))), q.position.x, q.position.y, q.size.x, q.size.y, 4.0)
	Life44.avatar(st, m.faction, q.end.x - 21.0, q.end.y - 21.0, 20)
	var modes: Array = m._modes_of(sel)
	var foes: int = m._enemy_seats().size()
	var nm := str(sel.get("name", "")).replace("*", "").to_upper()
	if modes.size() > 1:
		nm += " · " + str(m.MODE_NAMES.get(m.mode if m.mode in modes else str(modes[0]), ""))
	var vs := ("VS %s AI" % m.ai_level.to_upper()) if foes <= 1 else ("%d AI · %s" % [foes, m.ai_level.to_upper()])
	say.call(nm, Rect2(r.position.x + 177, r.position.y + 22, 267, 44), R, P, 13.0, Kit45.INK44, true, -1)
	say.call(vs, Rect2(r.position.x + 177, r.position.y + 70, 280, 42), R, P, 12.5, Kit45.TEAL44, false, -1)
	say.call(">", Rect2(r.position.x + 451, r.position.y + 45, 47, 45), R, P, 17.0, Kit45.INK44)
	hit.call(r, R, P, "CHANGE", m.show_setup).tooltip_text = "CHANGE"


static func _online(m, st: Kit45.Stage, R: float, P: float, u: float, web: bool) -> void:
	## HOST / JOIN beside the ONLINE key (not in Astra's round: made of her panel and keys).
	MenuBits.tap_out(st, m.content, func():
		m._online_open = false
		m.show_main())
	var box := Rect2(R + 1236.0 * u, P + 279.0 * u, 678.0 * u, 306.0 * u)
	var bp := st.pt_of(box)
	st.tap(bp.position.x, bp.position.y, bp.size.x, bp.size.y, Callable()).name = "OnlinePlate"
	var art := Art.new()
	art.size = st.size
	st.add_child(art)
	art.calls.append(func(ci):
		HudI5.piece(ci, "panel", box, u)
		_say(ci, m, "PLAY FRIENDS", Rect2(box.position + Vector2(48, 24) * u, Vector2(582, 54) * u), 15.0 * u * 3.0, Kit45.INK44, true, -1)
		_say(ci, m, "Share a room code. 1 v 1.", Rect2(box.position + Vector2(48, 78) * u, Vector2(582, 42) * u), 12.5 * u * 3.0, Kit45.MUTED44, false, -1))
	var calls := {"HOST": func():
			m._online_open = false
			m.open_room("host"),
		"JOIN": func():
			m._online_open = false
			m._join_open = true
			m._room_try = ""
			Net.status = ""
			m._code_error = ""
			m.show_main()}
	var i := 0
	for t in calls:
		var r := Rect2(box.position + Vector2(36 + 309 * i, 141) * u, Vector2(297, 135) * u)
		art.calls.append(func(ci):
			HudI5.piece(ci, HudI5.menu("key-oval"), r, u, Color.WHITE if web else Color(0.6, 0.6, 0.6))
			_say(ci, m, t, r, 15.0 * u * 3.0, Kit45.INK44 if web else Kit45.MUTED44, true, 0))
		var p := st.pt_of(r.grow(6.0 * u))              # (the touch: 44 pt also on a low phone)
		var b := st.tap(p.position.x, p.position.y, p.size.x, p.size.y, calls[t])
		b.disabled = not web
		b.tooltip_text = t if web else "Online rooms run in the browser build"
		i += 1
