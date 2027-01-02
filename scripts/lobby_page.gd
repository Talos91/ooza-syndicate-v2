class_name LobbyPage
extends RefCounted
## THE ROOM (Daniele 2026-12-26; Astra's lobby-layers): every player's whole unit on its platform before the copper door, in the player's own colour.
## The hanging screen holds the map (tap: map and rules) and the room code (tap: SHARE). Tap your unit: army, colour and skills in one panel beside
## it - opening, choosing and closing never leave the room; only LEAVE ROOM does. Tap a seat: who it is, or invite / AI.
## The menu keeps the logic (menu.show_lobby, _lobby_sheet); this only draws.
## One page for three uses (2026-12-27, Daniele: vs AI "should simply be the same"): "room" (online), "solo" (PLAY VS AI, menu.show_setup: no
## room, the picks are the menu's own) and "opening" (HOST pressed, the server has not answered yet, or it could not: never the JOIN page).

const GREEN := Color("5ae66e")
const GOLD := Color("ffc446")
const NAMES := {"solar": "AEGIS"}


static func seat_list() -> Array:
	## Per seat: id (-1: nobody), f, col, name, state, lit (the lamp), ids (the three skills), me, ai.
	var out := []
	var by_slot := {}
	for id in Net.roster:
		by_slot[int(Net.roster[id]["slot"])] = int(id)
	var colours := Net.room_colours()
	for i in range(mini(Net.slots(), 4)):
		var seat: String = Net.SEATS[i]
		var col: Color = Rules.HUES.get(str(colours.get(seat, "")), Rules.SEATS.get(seat, Color.WHITE))
		var id := int(by_slot.get(i, -1))
		var s := {"id": id, "seat": seat, "f": "", "col": col, "name": "OPEN SEAT", "state": "INVITE OR AI" if Net.can_control() else "WAITING", "lit": Kit45.MUTED44, "ids": [],
				"me": id >= 0 and id == Net.local_id(), "ai": false}
		if id < 0:
			if Net.ai_fill != "":
				var pick := str(Net.ai_picks.get(seat, "random"))
				s["ai"] = true
				s["f"] = pick if UiKit.NAMES.has(pick) else ""
				s["name"] = "AI " + str(UiKit.NAMES.get(pick, "RANDOM"))
				s["state"] = Net.ai_fill.to_upper()
				s["lit"] = GREEN
			out.append(s)
			continue
		s["f"] = str(Net.roster[id]["faction"])
		s["name"] = "YOU" if s["me"] else Net.name_of(id).to_upper()
		if id == Net.room_owner or (id == 1 and not Net.server_hosted()):
			s["state"] = "HOST"
			s["lit"] = GREEN
		elif Net.is_away(id):
			s["state"] = "AWAY"
			s["lit"] = UiKit.STAR
		else:
			s["state"] = "READY" if Net.is_ready(id) else "NOT READY"
			s["lit"] = GREEN if Net.is_ready(id) else GOLD
		out.append(s)
	return out


static func _own_loadout(m) -> Dictionary:
	var eff := ArmyPresets.effective(m.faction, ArmyPresets.loadout_for(m.faction), ArmyPresets.map_has_relays(m._selected_map()))
	return eff


static func solo_seats(m) -> Array:
	## PLAY VS AI: you and the AI, in the colours the match will give (Rules.assign_colors; the match's own colours stay untouched).
	var foes: Array = m._enemy_seats()
	var foe: String = foes[0] if not foes.is_empty() else "B"
	var pick := str(m.rival_picks.get(foe, "random"))
	var known := UiKit.NAMES.has(pick)
	var keep: Dictionary = Rules.seat_colors
	Rules.assign_colors(["A", foe], {"A": m.faction, foe: pick if known else "null"}, "A", m.colour)
	var cols: Dictionary = Rules.seat_colors
	Rules.seat_colors = keep
	var eff := _own_loadout(m)
	return [{"id": 0, "seat": "A", "f": m.faction, "col": cols["A"], "name": "YOU", "state": "READY", "lit": GREEN, "ids": [eff["active"], eff["map"], eff["ultimate"]],
					"me": true, "ai": false},
			{"id": -1, "seat": foe, "f": pick if known else "", "col": cols[foe] if known else Color("60787c"), "name": "AI " + str(UiKit.NAMES.get(pick, "RANDOM")),
					"state": str(m.ai_level).to_upper(), "lit": GREEN, "ids": [], "me": false, "ai": true}]


static func opening_seats(m, failed: bool) -> Array:
	## The room is not there yet: you, as the room will show you (its first free colour unless you picked one).
	var eff := _own_loadout(m)
	var hue: String = Net.colour if Rules.HUES.has(Net.colour) else str(Rules.FFA_ORDER[0])
	return [{"id": 0, "seat": "A", "f": m.faction, "col": Rules.HUES[hue], "name": "YOU", "state": "NO ROOM" if failed else "WAITING", "lit": UiKit.STAR if failed else GOLD,
					"ids": [eff["active"], eff["map"], eff["ultimate"]], "me": true, "ai": false},
			{"id": -1, "seat": "B", "f": "", "col": Color.WHITE, "name": "OPEN SEAT", "state": "WAITING", "lit": Kit45.MUTED44, "ids": [], "me": false, "ai": false}]


static func _skills_on(kind: String) -> bool:
	return Rules.abilities_on if kind == "solo" else Net.abilities


static func draw(m, host: bool, locked: bool, hint: String, kind := "room", op := {}) -> void:
	## op ("opening"): {failed, title, gold, go, back: Callable}.
	var st := MenuBits.stage(m, m.content, m.content.size)
	st.name = "LobbyStage"
	m._stage = st
	var room := kind == "room"
	var list := seat_list() if room else (solo_seats(m) if kind == "solo" else opening_seats(m, op["failed"]))
	var mine := {}
	for s in list:
		if s["me"]:
			mine = s
	for i in range(list.size()):                       # the three chosen skills of everyone who sits
		var id := int(list[i]["id"])
		if room and id >= 0:
			var lo = Net.roster[id].get("loadout", {})
			var eff := ArmyPresets.effective(str(list[i]["f"]), lo if lo is Dictionary else {}, ArmyPresets.map_has_relays(m._selected_map()))
			list[i]["ids"] = [eff["active"], eff["map"], eff["ultimate"]]
	m.room("lobby")
	var scene: MenuRoom = m.scene
	if m._lobby_sheet == "choose" and not mine.is_empty():
		var lw := 206.0 if st.W > 700.0 else (166.0 if HudI5.on() else 176.0)
		var o: Vector2 = m.content.position + st.P(10.0, 0.0) * m.content.scale
		var px: float = lw * st.u * m.content.scale.x
		var foot: float = m.content.position.y + st.P(0.0, st.H - 53.0 - 36.0 - 10.0).y * m.content.scale.y
		scene.seats([{"f": mine["f"], "col": mine["col"]}], Rect2(o.x, foot - px * MenuRoom.STAND_H * 0.66, px, 0))
		_choose(m, st, mine, locked, lw, kind)
		return
	scene.seats(list.map(func(s): return {"f": s["f"], "col": s["col"]}))
	var L := 10.0
	var R := st.W - 10.0
	if kind == "opening":
		_opening_screen(m, st, op)
	else:
		_screen(m, st, kind)
	for i in range(list.size()):
		_seat(m, st, list[i], i, MenuBits.pt_box(st, m.content, scene.stand_box(i)), list.size() > 2, kind)
	var leave: Array = {"room": ["LEAVE ROOM", m._leave_room], "solo": ["BACK", m.show_main], "opening": ["BACK" if op.get("failed", false) else "CANCEL", op.get("back", Callable())]}[kind]
	st.key("KEY44", L, 8, 112, 44, leave[0], leave[1]).size_pt = 13.0
	st.txt("%d / %d SEATS" % [Net.roster.size(), Net.slots()] if room else ("PLAY VS AI" if kind == "solo" else "ONLINE"), L + 2, 56, 120, 18, 12.5, Kit45.MUTED44, false)
	MenuBits.sound_and_gear(m, st)
	# the foot: the chat's last line, what to do next, the gold key
	var bw := 168.0 if st.W > 700.0 else 140.0
	var ch := minf(190.0, st.W * 0.25)
	if room:
		_chat(m, st, L, st.H - 53.0, ch)
	elif kind == "solo":
		_level(m, st, L, st.H - 53.0, ch)
	else:
		ch = 0.0
	var mx := (L + ch + R - bw) / 2.0
	var mw := R - bw - L - ch - 16.0
	var lines := MenuBits.wrap(hint, 14.0, mw)
	st.txt(str(lines[0]) if not lines.is_empty() else "", mx - mw / 2.0, st.H - 50.0, mw, 22, 14.0, Color("ffd15c"), false, 1).name = "LobbyHint"
	var second := "Tap your unit: army, colour, skills."
	if kind == "opening":
		second = "BACK goes to HOME." if op["failed"] else "CANCEL goes back to HOME."
	elif locked and not Net.active:
		second = "You are READY. Un-ready to change your picks."
	st.txt(str(lines[1]) if lines.size() > 1 else second,
			mx - mw / 2.0, st.H - 31.0, mw, 20, 14.0 if lines.size() > 1 else 12.5, Color("ffd15c") if lines.size() > 1 else Kit45.MUTED44, false, 1)
	var gb: Kit45.Btn
	if kind == "opening":
		gb = st.key("GOLD44", R - bw, st.H - 59.0, bw, 51, op["gold"], op["go"], false, not op["failed"])
	elif kind == "solo":
		gb = st.key("GOLD44", R - bw, st.H - 59.0, bw, 51, "START", m.deploy)
	elif host:
		gb = st.key("GOLD44", R - bw, st.H - 59.0, bw, 51, "START", func(): Net.start_match(), false, not Net.can_start())
	else:
		var me_ready := Net.is_ready(Net.local_id())
		gb = st.key("GOLD44", R - bw, st.H - 59.0, bw, 51, "UN-READY" if me_ready else "READY", func():
			m._lobby_note = ""
			Net.set_ready(not Net.is_ready(Net.local_id())), false, Net.active or not Net.connected)
	gb.size_pt = 22.0 if gb.text.length() < 9 else 17.0
	if not gb.disabled:
		Life44.gold(gb)


static func _opening_screen(m, st: Kit45.Stage, o: Dictionary) -> void:
	## The hanging screen while there is no room: what is happening, and three lamps that keep moving while the server is asked.
	var b := MenuBits.pt_box(st, m.content, m.scene.box(MenuRoom.SCREEN))
	b.position.y = maxf(b.position.y, 2.0)
	var t := str(o["title"])
	var pt := minf(18.0, 18.0 * (b.size.x - 16.0) / MenuBits.width(t, 18.0))
	var mid := b.get_center()
	st.txt(t, b.position.x + 4, mid.y - (13.0 if o["failed"] else 26.0), b.size.x - 8, 26, pt, UiKit.STAR if o["failed"] else Kit45.INK44, true, 1).name = "OpeningTitle"
	if o["failed"]:
		return
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := st.R(mid.x - 30.0, mid.y + 8.0, 60, 16)
	c.position = r.position
	c.size = r.size
	c.draw.connect(func():
		for i in range(3):
			var a := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 4.0 - i * 1.1)
			c.draw_circle(Vector2(10.0 + 20.0 * i, 8.0) * st.u, 4.2 * st.u, Color(Kit45.TEAL44, 0.25 + 0.75 * a), true, -1.0, true))
	var tick := Timer.new()
	tick.wait_time = 0.05
	tick.autostart = true
	tick.timeout.connect(c.queue_redraw)
	c.add_child(tick)
	st.add_child(c)


static func _level(m, st: Kit45.Stage, x: float, y: float, w: float) -> void:
	## PLAY VS AI: how strong the AI is (the room's chat sits here online); opens the AI's seat.
	var foes: Array = m._enemy_seats()
	var b := st.key("KEY44", x, y, w, 44, "", func(): m._open_setup_sheet("seat:" + (str(foes[0]) if not foes.is_empty() else "B")))
	b.text = "AI LEVEL " + str(m.ai_level).to_upper()
	b.tooltip_text = "AI LEVEL"
	st.txt("AI LEVEL", x + 12, y + 4, w - 20, 18, 12.5, Kit45.TEAL44, false)
	st.txt(str(m.ai_level).to_upper(), x + 12, y + 20, w - 20, 19, 14.0, Kit45.INK44, true)
	var n: int = Rules.AI_LEVELS.keys().map(func(k): return str(k).to_lower()).find(str(m.ai_level).to_lower()) + 1
	Life44.pips(st, x + w - 66.0, y + 13.0, n)


static func _tile(st: Kit45.Stage, x: float, y: float, w: float, h: float, foot: float) -> void:
	## Over a picture: the dark strip at its foot (foot pt high, rim included), cut to the inside of the one copper rim, and that rim.
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := st.R(x, y, w, h)
	c.position = r.position
	c.size = r.size
	c.draw.connect(func():
		var k := st.u / 3.0
		HudI5.smooth(c)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(PageI5.CARD_BG, 0.82)
		sb.corner_radius_bottom_left = int(round((PageI5.CARD_R - PageI5.CARD_RIM + 1.0) * k))
		sb.corner_radius_bottom_right = sb.corner_radius_bottom_left
		var g := (PageI5.CARD_RIM - 1.0) * k
		c.draw_style_box(sb, Rect2(g, c.size.y - foot * st.u, c.size.x - g * 2.0, foot * st.u - g))
		PageI5.rim(c, Rect2(Vector2.ZERO, c.size), k))
	st.add_child(c)


static func _screen(m, st: Kit45.Stage, kind := "room") -> void:
	## The hanging screen: the map at the left = a key that opens the map picker (2026-12-28, Daniele: it was "hidden" one page further; a guest
	## sees map and rules, the host decides), at the right the room's code (PLAY VS AI: RULES; the room's RULES are in the picker).
	var b := MenuBits.pt_box(st, m.content, m.scene.box(MenuRoom.SCREEN))
	b.position.y = maxf(b.position.y, 2.0)
	var x := b.position.x
	var y := b.position.y
	var w := b.size.x
	var h := b.size.y
	var mw := (w - 14.0) * 0.55
	var sel: Dictionary = m._selected_map()
	var name_t := str(sel.get("name", "")).replace("*", "").to_upper()
	var can: bool = kind == "solo" or (Net.can_control() and not Net.active)
	var fr: Kit45.Btn = null
	var i5 := can and HudI5.on()                       # TEST (--hud-i5): a map tile as in the picker, one rim round picture and strip
	if can and not i5:                                 # the picture sits in a key's frame
		fr = st.key("KEY44", x + 4, y + 4, mw + 2, h - 8, "", Callable())
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := Life44.inset(st, UiKit.map_thumb(MapPool.thumb(str(sel.get("code", "")))), x + (7 if i5 else 6), y + (7 if i5 else 6), mw - (4 if i5 else 2), h - (14 if i5 else 12), 7.0 if i5 else 4.0)
	if i5:
		_tile(st, x + 4, y + 4, mw + 2, h - 8, 36.0)
	else:
		MenuBits.plate(st, x + 6, y + h - 40, mw - 2, 34, Color(0, 0, 0, 0), 0.80)
	var def := (Rules.last_stand and Rules.abilities_on and not Rules.hide_enemy_counts) if kind == "solo" else (Net.last_stand and Net.abilities)
	var np := minf(14.0, 14.0 * (mw - 12.0) / MenuBits.width(name_t, 14.0))
	st.txt(name_t, x + 11, y + h - 40.4, mw - 12, 20, np, Kit45.INK44, true)
	var t: BaseButton
	if can:
		st.txt("CHANGE MAP" if mw > 95.0 else "CHANGE", x + 11, y + h - 25.4, mw - 24, 18, 13.5 if mw > 105.0 else 12.5, Kit45.TEAL44, false)
		st.txt(">", x + mw - 12, y + h - 25.4, 13, 18, 15.0, Kit45.TEAL44, true, 1)
		t = st.tap(x, y, mw + 7, h, m._open_maps)
		t.name = "ChangeMapTap"
		t.tooltip_text = "CHANGE MAP"
		t.button_down.connect(func(): pic.modulate = Color(0.75, 0.75, 0.75))
		t.button_up.connect(func(): pic.modulate = Color.WHITE)
	else:
		st.txt(("RULES: " if mw > 105.0 else "") + ("DEFAULT" if def else "CUSTOM"), x + 11, y + h - 25.4, mw - 12, 18, 12.5, Kit45.TEAL44, false)
		t = st.tap(x, y, mw + 7, h, func(): m._open_lobby_sheet("rules"))
		t.name = "MapAndRules"
		t.tooltip_text = "MAP AND RULES"
	var cx := x + mw + 9.0
	var cw := w - mw - 14.0
	if kind == "solo":
		if h >= 75.0:
			st.txt("RULES", cx, y + 2, cw, 18, 12.5, Kit45.MUTED44, false, 1)
		var rt := "DEFAULT" if def else "CUSTOM"
		st.txt(rt, cx, y + (17.0 if h >= 75.0 else 5.0), cw, 26, minf(18.0, 18.0 * (cw - 4.0) / MenuBits.width(rt, 18.0)), Kit45.INK44, true, 1)
		var ck := st.key("KEY44", cx + 2, y + h - 34, cw - 4, 29, "", Callable())
		ck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.txt("EDIT" if h >= 75.0 else "RULES", cx + 4, y + h - 34.2, cw - 8, 29, 13.0, Kit45.INK44, true, 1)
		var ct := st.tap(x + mw + 7, y, w - mw - 7, h, func(): m._open_setup_sheet("rules"))
		ct.name = "RulesTap"
		ct.tooltip_text = "RULES"
		ct.button_down.connect(func(): ck.modulate = Color(0.8, 0.8, 0.8))
		ct.button_up.connect(func(): ck.modulate = Color.WHITE)
		return
	if h >= 75.0:
		st.txt("ROOM", cx, y + 2, cw, 18, 12.5, Kit45.MUTED44, false, 1)
	st.txt(Net.room_code if Net.room_code != "" else "····", cx, y + (17.0 if h >= 75.0 else 5.0), cw, 26, 18.0, Kit45.INK44, true, 1)
	var sh := st.key("KEY44", cx + 2, y + h - 34, cw - 4, 29, "SHARE", Callable(), false, Net.room_code == "")
	sh.size_pt = 13.0
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Net.room_code != "":                            # the whole right half shares: a small key, a big target
		var s := st.tap(x + mw + 7, y, w - mw - 7, h, m._share_code)
		s.name = "ShareTap"
		s.tooltip_text = "SHARE"
		s.button_down.connect(func(): sh.modulate = Color(0.8, 0.8, 0.8))
		s.button_up.connect(func(): sh.modulate = Color.WHITE)


static func _seat(m, st: Kit45.Stage, s: Dictionary, i: int, b: Rect2, four: bool, kind := "room") -> void:
	var cx := b.get_center().x
	var h := 36.0 if four else 40.0
	var y := minf(b.position.y + b.size.y * 0.60, st.H - 59.0 - h - 5.0)
	var w := minf(b.size.x - 8.0, 150.0) if four else minf(206.0, b.size.x + 20.0)
	var taken := int(s["id"]) >= 0
	var go := func(): m._open_lobby_sheet("choose" if s["me"] else "seat:%d" % i)
	if kind == "solo" and not s["me"]:
		go = func(): m._open_setup_sheet("seat:" + str(s["seat"]))
	elif kind == "opening":
		go = Callable()
	var top := MenuBits.pt_box(st, m.content, m.scene.box(MenuRoom.SCREEN)).end.y + 2.0   # (clear of the hanging screen's own taps)
	var t := st.tap(b.position.x, top, b.size.x, y + h - top, go)   # the unit, its platform and its plate
	t.text = "SEAT %s %s" % [s["seat"], s["name"]]
	t.add_theme_color_override("font_color", Color(0, 0, 0, 0))
	t.name = "Seat%d" % i
	t.clip_text = true
	if str(s["f"]) == "" and s["ai"]:                  # an AI whose army is drawn at the start
		var q := st.txt("?", cx - 40.0, b.position.y - 72.0, 80, 84, 64.0, Color(Kit45.TEAL44, 0.85), true, 1)
		q.name = "RandomArmy"
	elif str(s["f"]) == "" and kind != "opening":      # nobody yet: a round key where the unit will stand
		var rr := 24.0
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var r := st.R(cx - rr, b.position.y - 32.0 - rr, rr * 2.0, rr * 2.0)
		c.position = r.position
		c.size = r.size
		c.draw.connect(func():
			var q := c.size.x / 2.0
			var o := Vector2(q, q)
			c.draw_circle(o, q, Color(0.063, 0.10, 0.125, 0.88))
			c.draw_arc(o, q - st.u, 0.0, TAU, 48, Kit45.TEAL44, 1.6 * st.u, true)
			c.draw_line(o - Vector2(q * 0.46, 0), o + Vector2(q * 0.46, 0), Kit45.INK44, 4.0 * st.u)
			c.draw_line(o - Vector2(0, q * 0.46), o + Vector2(0, q * 0.46), Kit45.INK44, 4.0 * st.u))
		st.add_child(c)
	var rim: Color = s["col"] if taken or s["ai"] else Color("6e523a")
	MenuBits.plate(st, cx - w / 2.0, y, w, h, rim, 0.88)
	var state := str(s["state"])
	if four or not taken:
		st.txt(str(s["name"]), cx - w / 2.0 + 5, y + (1.9 if HudI5.on() else 1.0), w - 10, 20, 14.0, Kit45.INK44, true, 1)
		var sw := MenuBits.width(state, 12.5, false)
		Life44.glow_dot(st, cx - sw / 2.0 - 7.0, y + h - (11.6 if HudI5.on() else 11.0), 3.2, s["lit"])
		st.txt(state, cx - w / 2.0 + 10, y + h - (20.6 if HudI5.on() else 20.0), w - 14, 18, 12.5, s["lit"], false, 1)
		return
	var bs := 27.0
	var ix := cx + w / 2.0 - 7.0 - 3.0 * bs - 6.0
	st.txt(str(s["name"]), cx - w / 2.0 + 10, y + 2, ix - (cx - w / 2.0) - 13, 21, 14.0, Kit45.INK44, true)
	Life44.glow_dot(st, cx - w / 2.0 + 13.5, y + (27.5 if HudI5.on() else 29.0), 3.4, s["lit"])
	st.txt(state, cx - w / 2.0 + 21, y + (18.5 if HudI5.on() else 20.0), ix - (cx - w / 2.0) - 23, 18, 12.5, s["lit"], false)
	for k in range(3):
		_skill_box(st, str(s["ids"][k]), ix + k * (bs + 3.0), y + 6.5, bs, k == 2, _skills_on(kind))


static func _skill_box(st: Kit45.Stage, id: String, x: float, y: float, d: float, ult: bool, on := true) -> void:
	var gold := Color("ffd15c")
	MenuBits.plate(st, x, y, d, d, gold if ult else Color("60787c"), 1.0).modulate.a = 1.0 if on else 0.4
	MenuBits.icon(st, skill_art(id), x + d / 2.0, y + d / 2.0, d * 0.68, Color(gold if ult else Kit45.INK44, 1.0 if on else 0.35))


static func skill_art(id: String) -> Texture2D:
	var t := Life44.skill_tex(id)
	return t if t != null else ArmyPresets.icon(id)


static func _chat(m, st: Kit45.Stage, x: float, y: float, w: float) -> void:
	## The newest line; tap = write (web: the native chat field).
	var lines: Array = Net.chat_history
	m._chat_seen = int(lines[-1].get("id", lines.size())) if not lines.is_empty() else -1
	m._chat_btn = null
	var off := not Net.connected or not OS.has_feature("web")
	var b := st.key("KEY44", x, y, w, 44, "", Net.open_chat, false, off)
	b.text = "CHAT"
	b.tooltip_text = "CHAT"
	var ink := Kit45.INK44_OFF if off else Kit45.INK44
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := st.R(x + 9, y + 12, 18, 19)
	c.position = r.position
	c.size = r.size
	c.draw.connect(func():
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = ink
		sb.set_border_width_all(maxi(1, int(round(1.6 * st.u))))
		sb.set_corner_radius_all(int(round(4.0 * st.u)))
		c.draw_style_box(sb, Rect2(0, 0, c.size.x, 13.0 * st.u))
		c.draw_colored_polygon(PackedVector2Array([Vector2(4, 12) * st.u, Vector2(4, 19) * st.u, Vector2(11, 12) * st.u]), ink))
	st.add_child(c)
	var last: Dictionary = lines[-1] if not lines.is_empty() else {}
	var who := "CHAT" if last.is_empty() else ("YOU" if int(last.get("pid", -1)) == Net.local_id() else str(last.get("who", "?")).to_upper())
	st.txt(who, x + 34, y + 4.7, w - 40, 18, 12.5, Kit45.INK44_OFF if off else Kit45.TEAL44, false)
	st.txt("Say hi." if last.is_empty() else str(last.get("text", "")), x + 34, y + 20.7, w - 40, 18, 12.5, ink, false)


# ------------------------------------------------------------------ your unit: army, colour, skills
static func _lit(st: Kit45.Stage, x: float, y: float, w: float, h: float, col := PageI5.lit()) -> void:
	if HudI5.on():                                       # TEST (--hud-i5): the key's own lit glass
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var r := st.R(x, y, w, h)
		c.position = r.position
		c.size = r.size
		c.draw.connect(func():
			HudI5.smooth(c)
			PageI5.light(c, "key-oval", Rect2(Vector2.ZERO, c.size), minf(st.u / 3.0, minf(c.size.x, c.size.y) / 132.0), col))
		st.add_child(c)
		return
	var p := MenuBits.plate(st, x, y, w, h, Kit45.TEAL44, 0.0)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(Kit45.TEAL44, 0.17)


static func _choose(m, st: Kit45.Stage, mine: Dictionary, locked: bool, lw: float, kind := "room") -> void:
	var solo := kind == "solo"
	var skills := _skills_on(kind)
	var L := 10.0
	var f: String = mine["f"]
	var col: Color = mine["col"]
	var close: Callable = m._close_lobby_sheet
	var px := L + lw + 8.0
	var pw := st.W - 10.0 - px
	MenuBits.shade(st, Rect2(st.P(px - 60, 0).x, -m.content.position.y / m.content.scale.y, st.size.x + 400.0, m.get_viewport().get_visible_rect().size.y / m.content.scale.y),
			Vector2(0.12, 0), Vector2(0, 0), 0.86)
	MenuBits.tap_out(st, m.content, close)
	MenuBits.plate(st, L, 8, MenuBits.width(str(NAMES.get(f, UiKit.NAMES[f])), 22.0) + 16.0, 34, Color("96623a"), 0.80)
	st.txt(str(NAMES.get(f, UiKit.NAMES[f])), L + 8, 10.0, lw, 30, 22.0, col, true)
	var eff := ArmyPresets.effective(f, ArmyPresets.loadout_for(f), ArmyPresets.map_has_relays(m._selected_map()))
	var uy := st.H - 53.0 - 36.0 - 4.0
	MenuBits.plate(st, L + 2, uy, lw - 4, 36, col, 0.88)
	_skill_box(st, str(eff["ultimate"]), L + 8, uy + 4.5, 27, true, skills)
	st.txt(ArmyPresets.skill_name(str(eff["ultimate"])).to_upper(), L + 42, uy + (1.5 if HudI5.on() else 1.0), lw - 50, 20, 13.0, Kit45.INK44, true)
	st.txt("Ultimate, fixed per army" if lw > 190.0 else "Ultimate, fixed", L + 42, uy + (15.5 if HudI5.on() else 17.0), lw - 50, 18, 12.5, Kit45.MUTED44, false)
	st.key("KEY44", L, st.H - 52.0, lw, 44, "DONE", close).size_pt = 16.0
	# the panel
	var stop := st.tap(px, 8, pw, st.H - 16.0, Callable())
	stop.name = "ChoosePanel"
	MenuBits.plate(st, px, 8, pw, st.H - 16.0, Color("96623a"), 0.93)
	var rim := 6.0 if HudI5.on() else 0.0                  # (the painted panel's rim and screws)
	var ix := px + 10.0 + rim
	var iw := pw - 20.0 - rim * 2.0
	var y0 := 8.0 + rim + maxf(0.0, (st.H - 375.0) * 0.42)   # (a taller page: the rows in its middle)
	var cap := func(y: float, a: String, b: String) -> void:
		st.txt(a, ix + 1, y, 160, 18, 12.5, Kit45.TEAL44, false)
		st.txt(b, ix + 120, y, iw - 121, 18, 12.5, Kit45.MUTED44, false, 2)
	var row := func(i: int, n: int) -> Vector2:
		var gap := 2.5 if HudI5.on() and n > 5 else 5.0   # (seven skill keys: as wide as on ARMIES, 78 pt)
		var w := (iw - gap * (n - 1)) / n
		return Vector2(ix + i * (w + gap), w)
	cap.call(y0 + 1, "ARMY", "Un-ready to change" if locked else "Skills follow the army")
	var names := []
	for i in range(UiKit.ORDER.size()):
		var g: String = UiKit.ORDER[i]
		var r: Vector2 = row.call(i, 5)
		var b := st.key("KEY44", r.x, y0 + 19, r.y, 44, "", func(): m._choose_army(g), false, locked and g != f)
		b.text = "ARMY " + str(UiKit.NAMES[g])
		Sfx.mark(b, "select")
		if g == f:
			_lit(st, r.x, y0 + 19, r.y, 44, PageI5.lit(g))      # (the army's own colour, as in ARMIES)
		var d := 30.0 if r.y > 85.0 else 25.0
		Life44.avatar(st, g, r.x + 5, y0 + 40.7 - d / 2.0, d)
		names.append(st.txt(str(NAMES.get(g, UiKit.NAMES[g])), r.x + d + 7, y0 + 18.7, r.y - d - 10, 44, 13.0 if r.y > 85.0 else 12.5, Kit45.INK44_OFF if b.disabled else Kit45.INK44, true, 1))
	PageI5.letters(m, names)
	cap.call(y0 + 65, "COLOUR", "Safe colours are on" if Rules.colour_blind() else (("Unit, lights and numbers" if solo else "Unit, lights and numbers. Lock = taken") if iw > 440.0 else
			("Unit and lights" if solo else "Unit and lights. Lock = taken")))
	if solo:
		_solo_colours(m, st, y0 + 83.0, row)
	var hue := Net.colour_of(Net.local_id())
	for i in range(0 if solo else m.HUE_NAMES.size()):
		var h: String = m.HUE_NAMES[i]
		var r: Vector2 = row.call(i, 8)
		var mine_h := h == hue
		var free: bool = mine_h or Net.colour_allowed(Net.local_id(), h)
		var b := st.key("KEY44", r.x, y0 + 83, r.y, 44, "", func():
			Net.set_colour(h)
			m.show_lobby(), false, not free or (locked and not mine_h))
		b.text = "COLOUR " + h.to_upper()
		if mine_h:
			_lit(st, r.x, y0 + 83, r.y, 44)
		_dot(st, r.x + r.y / 2.0, y0 + 105, 13.0 if mine_h else 11.0, Rules.HUES[h] if free else (Rules.HUES[h] as Color).darkened(0.55), mine_h, not free)
	var relays := ArmyPresets.map_has_relays(m._selected_map())
	var info: String = m._choose_info
	var barred := func(id: String) -> bool: return not relays and bool(Rules.SKILLS[id].get("needs_relays", false))   # (the rule: no relays, no relay skill)
	if not info in [eff["active"], eff["map"]] and not (info != "" and barred.call(info)):
		info = str(eff["map"])
	for q in [["ACTIVE SKILL", "active", Rules.ACTIVE_SKILLS, 129.0], ["MAP SKILL", "map", Rules.MAP_SKILLS, 202.0]]:
		var y: float = y0 + float(q[3])
		var slot: String = q[1]
		cap.call(y, str(q[0]), ("Skills are off: RULES" if solo else "Skills are off in this room") if not skills else (
				"No relays on this map: no HIJACK" if slot == "map" and barred.call("relay_hack") else "Pick one"))
		var ids: Array = q[2]
		var bold: bool = (Rules.ACTIVE_SKILLS + Rules.MAP_SKILLS).all(func(s): return MenuBits.width(ArmyPresets.skill_name(str(s)).to_upper(), 12.5) <= row.call(0, ids.size()).y - 6.0)   # one kind of letters
		for i in range(ids.size()):
			var id := str(ids[i])
			var r: Vector2 = row.call(i, ids.size())
			var bar: bool = barred.call(id)
			var no: bool = bar or not Progression.is_unlocked("skill:" + id)
			var sel := id == str(eff[slot])
			var b := st.key("KEY44", r.x, y + 18, r.y, 52, "", func(): m._choose_skill(slot, id, bar), false, (no and not (bar and HudI5.on())) or (locked and not sel and not bar))   # (a barred skill takes the tap and says why)
			var nm := ArmyPresets.skill_name(id).to_upper()
			b.text = nm
			b.tooltip_text = nm
			Sfx.mark(b, "select")
			var dimmed := b.disabled or no or not skills
			if HudI5.on():
				_skill_key(m, st, b, id, nm, r, y + 18.0, sel, dimmed, bold)
				continue
			if sel:
				_lit(st, r.x, y + 18, r.y, 52)
			MenuBits.icon(st, skill_art(id), r.x + r.y / 2.0, y + 37, 24, Kit45.INK44_OFF if dimmed else Kit45.INK44)
			st.txt(nm, r.x + 1, y + 50, r.y - 2, 18, minf(13.0, 13.0 * (r.y - 4.0) / MenuBits.width(nm, 13.0, false)), Kit45.INK44_OFF if dimmed else Kit45.INK44, false, 1)
	# what the last picked skill does
	var iy := y0 + 282.0
	var ln := ColorRect.new()
	ln.color = Color("96623a")
	ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lr := st.R(ix, iy - 5, iw, 1)
	ln.position = lr.position
	ln.size = Vector2(lr.size.x, maxf(1.0, lr.size.y))
	st.add_child(ln)
	var nm := ArmyPresets.skill_name(info).to_upper()
	st.txt(nm, ix + 2, iy, 200, 22, 14.0, Kit45.INK44, true)
	st.txt(ArmyPresets.cd_text(info), ix + 10 + MenuBits.width(nm, 14.0), iy + 1, 90, 20, 12.5, Kit45.TEAL44, false)
	var say := ArmyPresets.line(info)
	if str(eff["swapped"]) != "" and info == str(eff["map"]):
		say = "%s needs relays; on this map you play %s. " % [ArmyPresets.skill_name(str(eff["swapped"])).to_upper(), nm] + say
	if barred.call(info):
		say = "%s needs relays and %s has none. Choose another map to use it. You play %s here." % [nm, str(m._selected_map().get("name", "this map")).to_upper(), ArmyPresets.skill_name(str(eff["map"])).to_upper()]
	var lines := MenuBits.wrap(say, 13.0, iw - 104.0)
	for i in range(mini(3, lines.size())):
		st.txt(str(lines[i]), ix + 2, iy + 19 + 16 * i, iw - 102, 19, 13.0, Kit45.MUTED44, false)
	st.key("KEY44", ix + iw - 94.0, iy + 14.0, 94, 44, "RESET", m._choose_reset, false, locked or ArmyPresets.is_default(f)).size_pt = 14.0
	m._choose_shield(st)


static func _skill_key(m, st: Kit45.Stage, b: Kit45.Btn, id: String, nm: String, r: Vector2, y: float, sel: bool, dimmed: bool, bold: bool) -> void:
	## A skill as on ARMIES: the symbol in its ring, the word clear of the lower rim, the chosen one lit.
	b.self_modulate.a = 0.0                              # (its own picture; the touch stays)
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var q := st.R(r.x, y, r.y, 52)
	c.position = q.position
	c.size = q.size
	c.modulate = Color(0.66, 0.66, 0.66) if dimmed else Color.WHITE
	c.draw.connect(func(): PageI5.skill_key(c, Rect2(Vector2.ZERO, c.size), st.u, PageI5.lit() if sel else Color.TRANSPARENT))
	st.add_child(c)
	b.button_down.connect(func(): c.self_modulate = Color(0.75, 0.75, 0.75))
	b.button_up.connect(func(): c.self_modulate = Color.WHITE)
	var ink := Kit45.INK44_OFF if dimmed else Kit45.INK44
	MenuBits.icon(st, skill_art(id), r.x + r.y / 2.0, y + 18.0, 20.5, ink)
	if sel:
		for d in [Vector2(0, 1.2), Vector2(0.9, 0.6), Vector2(-0.9, 0.6), Vector2(0, -0.6)]:
			st.txt(nm, r.x - 1 + d.x, y + 31.9 + d.y, r.y + 2, 16, 12.5, Color(0.02, 0.03, 0.05, 0.42), bold, 1)
	st.txt(nm, r.x - 1, y + 31.9, r.y + 2, 16, 12.5, ink, bold, 1)


static func _solo_colours(m, st: Kit45.Stage, y: float, row: Callable) -> void:
	## PLAY VS AI's colours: FACTION (your army's own colour, the default) over two places, then the six seat colours.
	var a: Vector2 = row.call(0, 8)
	var b2: Vector2 = row.call(1, 8)
	for i in range(m.COLOUR_NAMES.size()):
		var key: String = "faction" if i == 0 else str(m.COLOUR_NAMES.keys()[i - 1])
		var r: Vector2 = Vector2(a.x, b2.x + b2.y - a.x) if i == 0 else row.call(i + 1, 8)
		var on: bool = key == m.colour
		var k := st.key("KEY44", r.x, y, r.y, 44, "", func():
			m.colour = key
			m._lobby_again())
		k.text = "COLOUR " + str(m.COLOUR_NAMES[key])
		k.tooltip_text = str(m.COLOUR_NAMES[key])
		if on:
			_lit(st, r.x, y, r.y, 44)
		if i == 0:
			_dot(st, r.x + 17.0, y + 21.7, 9.0, Rules.FACTIONS[m.faction][1], on, false)
			st.txt("ARMY'S", r.x + 30.0, y - 0.3, r.y - 33.0, 44, minf(13.0, 13.0 * (r.y - 34.0) / MenuBits.width("ARMY'S", 13.0)), Kit45.INK44, true, 1)
		else:
			_dot(st, r.x + r.y / 2.0, y + 22.0, 13.0 if on else 11.0, Rules.SEATS[key], on, false)


static func _dot(st: Kit45.Stage, cx: float, cy: float, rad: float, col: Color, ring: bool, lock: bool) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := st.R(cx - 16, cy - 16, 32, 32)
	c.position = r.position
	c.size = r.size
	c.draw.connect(func():
		var o := c.size / 2.0
		var u := st.u
		c.draw_circle(o, rad * u, col, true, -1.0, true)
		if ring:
			c.draw_arc(o, rad * u, 0.0, TAU, 48, Color.WHITE, 2.0 * u, true)
		if lock:
			c.draw_arc(o + Vector2(0, -2) * u, 4.0 * u, PI, TAU, 16, Kit45.INK44, 1.8 * u, true)
			c.draw_rect(Rect2(o + Vector2(-6, -2) * u, Vector2(12, 9) * u), Kit45.INK44))
	st.add_child(c)
