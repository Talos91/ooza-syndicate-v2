class_name HomePage
extends RefCounted
## HOME = main-D, the overlord's box over the arena (Daniele 2026-12-26: "D, over the arena"; keys in the order of layout 2, "very clean and
## nice"). The room moves by itself (MenuRoom "main"); no unit stands in it. Right: INSTALL, the headline and Dr. Vesk, the version, the match key
## (map and rival; tap = MATCH SETUP), the gold PLAY. Foot: ARMIES, PROFILE, GUIDE, ONLINE (opens HOST / JOIN), CAMPAIGN, CHALLENGES.


static func draw(m) -> void:
	var st := MenuBits.stage(m, m.content, m.content.size)
	st.name = "HomeStage"
	m._stage = st
	var W := st.W
	var H := st.H
	var L := 10.0
	var R := W - 10.0
	var cw := 168.0 if W > 700.0 else 150.0
	var x := R - cw
	var page: Vector2 = m.content.position / m.content.scale
	var full: Vector2 = m.get_viewport().get_visible_rect().size / m.content.scale
	MenuBits.shade(st, Rect2(-page.x, st.P(0, H - 96).y, full.x, full.y - st.P(0, H - 96).y), Vector2(0, 0.75), Vector2(0, 0), 0.62)
	MenuBits.shade(st, Rect2(st.P(x - 50, 0).x, -page.y, full.x - st.P(x - 50, 0).x, full.y), Vector2(0.35, 0), Vector2(0, 0), 0.55)
	# the name, and what you own
	st.txt("OOZE", L + 2, 5, 90, 24, 19.0, Kit45.INK44, true)
	st.txt("SYNDICATE", L + 2, 25, 90, 18, 12.5, Kit45.MUTED44, false)
	var q := MenuBits.sound_and_gear(m, st) - 6.0
	for it in [["CUR-2", Progression.balance("premium"), "CHIPS"], ["CUR-1", Progression.balance("soft"), "SCRAP"]]:
		var v := TopBar.group(int(it[1]))
		var w := 36.0 + MenuBits.width(v, 14.0) + 8.0
		q -= w
		st.piece("WELL44", q, 10, w, 34).tooltip_text = str(it[2])
		MenuBits.icon(st, Kit45.art(str(it[0])), q + 17.0, 27, 16)
		st.txt(v, q + 28.0, 10, w - 36.0, 34, 14.0, Kit45.INK44, true, 2)
		q -= 5.0
	Progression.level()
	var lv := "LEVEL %d" % int(Progression.level_for(Progression.xp)["level"])
	var lw := MenuBits.width(lv, 14.0) + 22.0
	q -= lw
	st.piece("WELL44", q, 10, lw, 34)
	st.txt(lv, q + 4, 10, lw - 8, 34, 14.0, Kit45.INK44, true, 1)
	st.tap(q, 5, lw, 44, m.show_profile).tooltip_text = "PROFILE"
	# the right column
	if m._install_available():
		st.key("KEY44", x, 54, cw, 44, "INSTALL THE GAME", m._open_install).size_pt = 13.0
	var words: Array = m.HOME_WORDS[maxi(m._home_words, 0)]
	var hp := 19.0
	for i in [1, 2]:
		hp = minf(hp, 19.0 * (cw - 2.0) / MenuBits.width(str(words[i]), 19.0))
	st.txt(str(words[1]), x + 2, 106, cw, 24, hp, Kit45.INK44, true)
	st.txt(str(words[2]), x + 2, 126, cw, 24, hp, Kit45.INK44, true)
	st.txt("DR. VESK", x + 2, 153, cw, 18, 12.5, Kit45.TEAL44, false)
	var talk := MenuBits.wrap(str(Life44.VESK["home"]), 12.5, cw - 4.0)
	for i in range(mini(talk.size(), 3)):
		st.txt(str(talk[i]), x + 2, 168 + 14 * i, cw, 18, 12.5, Kit45.MUTED44, false)
	st.txt(Rules.version_label(), x, H - 146, cw - 2, 18, 12.5, Kit45.MUTED44, false, 2).name = "HomeVersionText"
	_match(m, st, x, H - 125.0, cw)
	var play := st.key("GOLD44", x, H - 75.0, cw, 66, "PLAY", m.deploy)
	play.size_pt = 26.0
	Life44.gold(play)
	# the foot row
	var y := H - 53.0
	var g := 6.0
	var bw := (x - 8.0 - L - 5.0 * g) / 6.0
	var kx := L
	var tabs := [["ARMIES", "armies"], ["PROFILE", "profile"], ["GUIDE", "guide"]]
	for t in tabs:
		var id: String = t[1]
		var b := st.key("KEY44", kx, y, bw - 8.0, 44, "", func(): m._on_tab(id))
		b.text = str(t[0])
		MenuBits.icon(st, Kit45.art("NAV-%s-INK" % t[0]),
				kx + (bw - 8.0) / 2.0, y + 15.5, 17)
		st.txt(str(t[0]), kx + 2, y + 24, bw - 12.0, 18, 12.5, Kit45.INK44, false, 1)
		kx += bw - 8.0 + g
	var wide := bw + 8.0
	var web := OS.has_feature("web")
	if not Net.rejoin.is_empty():                      # dropped out of a room: back into the same seat
		var rb := st.key("KEY44", kx, y, wide, 44, "", func():
			ArmyPresets.send_to(Net, str(Net.rejoin.get("faction", m.faction)))
			Net.reconnect()
			m.show_lobby(), true, not web)
		rb.text = "RECONNECT %s" % str(Net.rejoin["code"])
		st.txt("RECONNECT", kx + 3, y + 5, wide - 6, 18, 12.5, Kit45.INK44, true, 1)
		st.txt(str(Net.rejoin["code"]), kx + 3, y + 21, wide - 6, 18, 12.5, Kit45.TEAL44, true, 1)
	else:
		st.key("KEY44", kx, y, wide, 44, "ONLINE", func():
			m._online_open = not m._online_open
			m.show_main(), m._online_open).size_pt = 14.0
	var online_x := kx
	kx += wide + g
	_campaign(m, st, kx, y, wide)
	kx += wide + g
	_challenges(m, st, kx, y, wide)
	if m._online_open and Net.rejoin.is_empty():
		_online(m, st, clampf(online_x + wide / 2.0 - 98.0, L, R - 196.0), y - 120.0, web)


static func _match(m, st: Kit45.Stage, x: float, y: float, w: float) -> void:
	## What PLAY starts: the map's picture with your unit, its name, the rival. Tap = MATCH SETUP.
	var b := st.key("KEY44", x, y, w, 44, "", m.show_setup)
	b.text = "CHANGE"
	b.tooltip_text = "CHANGE"
	var sel: Dictionary = m._selected_map()
	Life44.inset(st, UiKit.map_thumb(MapPool.thumb(str(sel.get("code", "")))), x + 6, y + 6, 46, 32, 4.0)
	Life44.ring(st, st.R(x + 6, y + 6, 46, 32), st.u, Life44.RING_TOP, Life44.RING_BOT, 4.0)
	Life44.avatar(st, m.faction, x + 31, y + 17, 20)
	var modes: Array = m._modes_of(sel)
	var md: String = m.mode if m.mode in modes else str(modes[0])
	var foes: int = m._enemy_seats().size()
	var nm := str(sel.get("name", "")).replace("*", "").to_upper()
	if modes.size() > 1:
		nm += " · " + str(m.MODE_NAMES.get(md, md))
	var tw := w - 58.0 - (20.0 if w > 160.0 else 6.0)
	st.txt(nm, x + 58, y + 5, tw, 20, minf(13.0, 13.0 * tw / MenuBits.width(nm, 13.0)), Kit45.INK44, true)
	var vs := ("VS %s AI" % m.ai_level.to_upper()) if foes <= 1 else ("%d AI · %s" % [foes, m.ai_level.to_upper()])
	if MenuBits.width(vs, 12.5, false) > tw:
		vs = vs.trim_prefix("VS ")
	st.txt(vs, x + 58, y + 22, tw, 18, 12.5, Kit45.TEAL44, false)
	if w > 160.0:
		st.txt(">", x + w - 20, y, 14, 44, 14.0, Kit45.MUTED44, true, 1)


static func _campaign(m, st: Kit45.Stage, x: float, y: float, w: float) -> void:
	var cf: String = m._hub_faction()
	if Campaign.ENABLED and cf != "":
		st.key("KEY44", x, y, w, 44, "CAMPAIGN", func():
			m._hub_f = cf
			m.show_campaign()).size_pt = 13.0
	elif TutorialDirector.ENABLED:
		st.key("KEY44", x, y, w, 44, "TRAINING", m.show_tutorial).size_pt = 13.0
	else:
		var b := st.key("KEY44", x, y, w, 44, "", Callable(), false, true)
		b.text = "CAMPAIGN SOON"
		st.txt("CAMPAIGN", x + 3, y + 5, w - 6, 20, 13.0, Kit45.INK44_OFF, true, 1)
		st.txt("SOON", x + 3, y + 22, w - 6, 18, 12.5, Kit45.INK44_OFF, false, 1)


static func _challenges(m, st: Kit45.Stage, x: float, y: float, w: float) -> void:
	## The word over the top open challenge's progress; lit while a reward waits.
	var top := {}
	for kind in ["daily", "weekly"]:
		for c in Progression.current_challenges(kind):
			if top.is_empty() and not bool(c.get("claimed", false)):
				top = c
	var n := Progression.claimable()
	var b := st.key("KEY44", x, y, w, 44, "", m.show_challenges, n > 0)
	b.text = "CHALLENGES"
	b.tooltip_text = "%d TO CLAIM" % n if n > 0 else ""
	var head := MenuBits.width("CHALLENGES", 12.5) <= w - 8.0   # (a narrow phone: the slimmer letters, whole)
	var wide := MenuBits.width("CHALLENGES", 14.0, head)
	st.txt("CHALLENGES", x + 3, y + 5, w - 6, 20, minf(14.0, 14.0 * (w - 8.0) / wide), Kit45.INK44, head, 1)
	var bar := st.piece("PROGRESS44", x + 12, y + 29, w - 24, 6)
	bar.fill = 0.0 if top.is_empty() else clampf(float(top.get("progress", 0)) / maxf(1.0, float(top.get("target", 1))), 0.0, 1.0)
	bar.tints = {"fill": Kit45.TEAL44}


static func _online(m, st: Kit45.Stage, x: float, y: float, web: bool) -> void:
	MenuBits.tap_out(st, m.content, func():
		m._online_open = false
		m.show_main())
	var box := st.tap(x, y, 196, 112, Callable())      # (a tap on the plate itself does not close it)
	box.name = "OnlinePlate"
	MenuBits.plate(st, x, y, 196, 112, Color("b07a42"), 0.95)
	st.txt("PLAY FRIENDS", x + 12, y + 6, 172, 22, 14.0, Kit45.INK44, true)
	st.txt("Share a room code. 1 v 1.", x + 12, y + 25, 172, 18, 12.5, Kit45.MUTED44, false)
	var hb := st.key("KEY44", x + 8, y + 54, 86, 48, "HOST", func():
		m._online_open = false
		ArmyPresets.send_to(Net, m.faction)
		Net.host_room(m.faction)
		m.show_lobby(), false, not web)
	var jb := st.key("KEY44", x + 102, y + 54, 86, 48, "JOIN", func():
		m._online_open = false
		m._join_open = true
		Net.status = ""
		m._code_error = ""
		m.show_main(), false, not web)
	if not web:
		hb.tooltip_text = "Online rooms run in the browser build"
		jb.tooltip_text = hb.tooltip_text
