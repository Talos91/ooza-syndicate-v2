extends Node
## LOBBY FIXES (0.31.21; Daniele on staging 0.31.20, 2026-12-23: "in lobbies when you click army if then you click skill you
## automatically leave the room and then you have to reconnect, which shouldn't happen"), rewritten for the lobby of 2026-12-26 (LobbyPage):
## army, colour and skills are one panel beside your unit; the lobby has no header and no tab bar.
## Only LEAVE ROOM may leave the room. For the room's creator (a server room's owner) and a guest, through the real Menu and
## the Net autoload on a fake transport (no relay, no room server):
##   - lobby > your unit > an army, a skill, a colour, RESET: each reaches the room, the panel stays open, the connection is the same;
##   - every way out of the panel (DONE, a tap beside it, Esc / back) lands on the lobby; no RECONNECT / HOST / JOIN, no LEAVE ROOM inside it;
##   - the rules sheet, a seat's sheet and the map list come back to the lobby;
##   - READY (guest): the panel is read-only until UN-READY and says so;
##   - no SETTING key in the lobby or in PLAY VS AI (every arena has its own fixed background);
##   - LEAVE ROOM leaves.
##   Godot --headless --path . res://tests/test_lobby_stay.tscn -- --no-notice --no-account      Exit 0 = all passed.
## (A scene, not --script: the Menu needs the Net autoload. tools/ci/run_suite.sh runs tests/test_<suite>.tscn when there is one.)

class FakeBridge:
	extends RefCounted
	var sent: Array = []
	var closed := false
	func start(_host, _code) -> void: pass
	func start_with(_host, _reg) -> void: pass
	func send(remote, data) -> bool:
		sent.append([str(remote), str(data)])
		return true
	func close() -> void: closed = true
	func closePeer(_remote) -> void: pass
	func poll() -> String: return "[]"

var m
var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _keys() -> Array:
	var out := []
	for root in [m.content, m.top_bar if "top_bar" in m else null]:
		if is_instance_valid(root):
			for c in root.find_children("*", "BaseButton", true, false):
				if (c as Control).is_visible_in_tree():
					out.append(c)
	return out


func _key(prefix: String, off_too := false) -> BaseButton:
	## A visible key by its text (off_too: greyed ones as well - RECONNECT / HOST are greyed off the web, live on phones).
	for c in _keys():
		if str(c.text).begins_with(prefix) and (off_too or not (c as BaseButton).disabled):
			return c
	return null


func _press(b: BaseButton) -> void:
	if b == null:
		check(false, "a key to tap is missing (page %s)" % m._page)
		return
	b.pressed.emit()                                   # headless: no input routing; the key's own handler (UiKit.acknowledge)
	await _frames(8)


func _sent_ops(fb: FakeBridge) -> Array:
	var ops := []
	for p in fb.sent:
		var d = JSON.parse_string(p[1])
		if d is Dictionary:
			ops.append(str(d.get("op", "")))
	return ops


func _no_way_out(who: String, where: String) -> void:
	for word in ["RECONNECT", "HOST", "JOIN"]:
		check(_key(word, true) == null, "%s, %s: no %s key on screen" % [who, where, word])


func _room(owner: bool) -> FakeBridge:
	## A server room: the room server's match host is id 1 (remote "host"), we are player 2; the other player is 3.
	Net.leave()
	var fb := FakeBridge.new()
	Net.bridge = fb
	Net.no_reload = true
	Net.hosting = false
	Net.connected = true
	Net.active = false
	Net.room_code = "TSTA"
	Net.remote_host = "host"
	Net.assigned_id = 2
	Net.room_owner = 2 if owner else 3
	Net.mode = "1v1"
	Net.roster = {2: {"faction": "vex", "slot": 0, "colour": "", "loadout": {}, "cosmetic": {}, "name": "ME"},
			3: {"faction": "bloom", "slot": 1, "colour": "", "loadout": {}, "cosmetic": {}, "name": "THEM"}}
	Net.rejoin = {"code": "TSTA", "token": "t", "faction": "vex"}   # as after a real join (Net keeps it from "identity" on)
	m.faction = "vex"
	m.show_lobby()
	await _frames(8)
	return fb


func _back_to_lobby(who: String, fb: FakeBridge, how: String) -> void:
	check(m._page == "lobby", "%s: %s lands on the lobby (page %s)" % [who, how, m._page])
	check(Net.in_room() and Net.bridge == fb and not fb.closed, "%s: %s keeps the same room connection" % [who, how])
	_no_way_out(who, how)


func _hint(text: String) -> bool:
	return m.content.find_children("*", "", true, false).any(func(c): return str(c.get("text") if "text" in c else "").contains(text))


func _open_panel(who: String) -> void:
	await _press(_key("SEAT A YOU"))
	check(m._lobby_sheet == "choose" and _key("DONE") != null and _key("ARMY ") != null, "%s: a tap on your unit opens the choose panel" % who)
	check(_key("LEAVE ROOM", true) == null, "%s: the open panel has no LEAVE ROOM" % who)


func _in_panel(who: String, fb: FakeBridge, what: String, op: String) -> void:
	check(m._page == "lobby" and m._lobby_sheet == "choose", "%s: after %s the panel is still open" % [who, what])
	check(Net.in_room() and Net.bridge == fb and not fb.closed, "%s: after %s still in the room, same connection" % [who, what])
	check(op in _sent_ops(fb), "%s: %s reaches the room (ops %s)" % [who, what, _sent_ops(fb)])
	fb.sent.clear()


func _flow(owner: bool) -> void:
	var who := "creator" if owner else "guest"
	var fb := await _room(owner)
	check(m._page == "lobby", "%s: the room opens on the lobby" % who)
	check(_key("SETTING") == null, "%s: the lobby has no SETTING key (fixed background per arena)" % who)
	check(not is_instance_valid(m.nav_bar) and _key("SEAT A YOU") != null and _key("SEAT B THEM") != null and _key("LEAVE ROOM") != null,
			"%s: the lobby: both seats, LEAVE ROOM, no tab bar" % who)
	_no_way_out(who, "the lobby")
	fb.sent.clear()
	await _open_panel(who)
	# an army: its own skills go with it
	await _press(_key("ARMY EMBER"))
	_in_panel(who, fb, "an army", "faction")
	Net.roster[2]["faction"] = "ember"                 # (the room's answer)
	m.show_lobby()
	await _frames(8)
	check(m.faction == "ember" and _hint("OPERATIONS") or _hint(str(UiKit.SUBS["ember"])), "%s: the army is EMBER" % who)
	await _press(_key("ARMY VEX"))
	Net.roster[2]["faction"] = "vex"
	m.show_lobby()
	await _frames(8)
	fb.sent.clear()
	# a skill of each kind (Daniele's path: it threw you out of the room)
	for slot in ["active", "map"]:
		var other := ""
		var tapped := false
		for id in (Rules.ACTIVE_SKILLS if slot == "active" else Rules.MAP_SKILLS):
			if id == ArmyPresets.loadout_for("vex").get(slot, "") or tapped:
				continue
			var b := _key(ArmyPresets.skill_name(str(id)).to_upper())
			if b != null:
				other = str(id)
				tapped = true
				await _press(b)
		check(tapped and str(Net.loadout.get(slot, "")) == other, "%s: the room's %s skill is the new one (%s)" % [who, slot, other])
		_in_panel(who, fb, "a %s skill" % slot, "loadout")
	await _press(_key("COLOUR PURPLE"))
	_in_panel(who, fb, "a colour", "colour")
	await _press(_key("RESET"))
	check(ArmyPresets.is_default("vex"), "%s: RESET gives the army's own skills back" % who)
	_in_panel(who, fb, "RESET", "loadout")
	# every way out of the panel
	await _press(_key("DONE"))
	_back_to_lobby(who, fb, "DONE")
	check(m._lobby_sheet == "", "%s: DONE closes the panel" % who)
	await _open_panel(who)
	var out: Control = m.content.find_child("TapOut", true, false)
	check(out != null, "%s: a tap beside the panel can close it" % who)
	if out:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		out.gui_input.emit(e)
		await _frames(8)
	check(m._lobby_sheet == "", "%s: a tap beside the panel closes it" % who)
	_back_to_lobby(who, fb, "a tap beside the panel")
	await _open_panel(who)
	m.bar_back()
	await _frames(8)
	check(m._lobby_sheet == "", "%s: Esc / back closes the panel" % who)
	_back_to_lobby(who, fb, "Esc in the panel")
	# the other sheets and the map list
	for sheet in ["rules", "seat:1"]:
		m._open_lobby_sheet(sheet)
		await _frames(8)
		m.bar_back()
		await _frames(8)
		_back_to_lobby(who, fb, "the %s sheet" % sheet)
	if owner:
		await _press(_tip("CHANGE MAP"))
		check(m._page != "lobby" and m._lobby_sheet == "" and Net.bridge == fb and not fb.closed, "creator: one tap on the map opens the map list, still in the room")
		_no_way_out(who, "the map list")
		var other := ""                                 # RULES from the list and back: the map tapped there is still the picked one
		for e in m._filtered_maps():
			if e["path"] != Net.map_path:
				other = e["path"]
		m.map_path = other
		m.show_maps()
		await _frames(8)
		for how in ["DONE", "back"]:
			await _press(_key("RULES"))
			check(m._lobby_sheet == "rules", "creator: the map list's RULES opens the room's rules")
			if how == "DONE":
				await _press(_key("DONE"))
			else:
				m.bar_back()
				await _frames(8)
			check(m._page != "lobby" and m.map_path == other and other != "", "creator: RULES > %s goes back to the map list, the pick kept" % how)
		m.bar_back()
		await _frames(8)
		_back_to_lobby(who, fb, "the map list's BACK")
	else:
		# READY: picks are locked until UN-READY (the host refuses them anyway); a tap must not pretend otherwise
		Net.roster[2]["ready"] = true
		m.show_lobby()
		await _frames(8)
		check(_key("UN-READY") != null, "guest READY: the lobby shows UN-READY")
		await _open_panel(who)
		check(_hint("Un-ready to change"), "guest READY: the panel says why (Un-ready to change)")
		var before: Dictionary = ArmyPresets.loadout_for("vex").duplicate()
		fb.sent.clear()
		check(_key("ARMY EMBER") == null and _key("COLOUR RED") == null, "guest READY: other armies and colours are off")
		m._choose_skill("active", str(Rules.ACTIVE_SKILLS[-1]))
		m._choose_army("ember")
		await _frames(8)
		check(ArmyPresets.loadout_for("vex") == before and m.faction == "vex" and not "loadout" in _sent_ops(fb), "guest READY: a pick changes nothing and sends nothing")
		await _press(_key("DONE"))
		_back_to_lobby(who, fb, "READY, the panel then DONE")
		check(_key("UN-READY") != null, "guest READY: still READY back in the lobby")
		Net.roster[2]["ready"] = false
	# the one way out
	m.show_lobby()
	await _frames(4)
	var lv := _key("LEAVE ROOM")
	check(lv != null, "%s: the lobby has LEAVE ROOM" % who)
	if lv != null:
		await _press(lv)
	check(not Net.in_room() and fb.closed and m._page != "lobby", "%s: LEAVE ROOM leaves the room" % who)


func _tip(t: String) -> BaseButton:
	for c in _keys():
		if str(c.tooltip_text) == t and (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			return c
	return null


func _solo() -> void:
	## PLAY VS AI is the lobby too (2026-12-27): every option the old MATCH SETUP had is reachable, and nothing touches a room.
	check(_key("SEAT A YOU") != null and _key("SEAT B AI") != null and _key("START") != null and _key("BACK") != null, "PLAY VS AI: the lobby's seats, START and BACK")
	for w in ["CHAT", "LEAVE ROOM", "HOST", "JOIN"]:
		check(_key(w, true) == null, "PLAY VS AI: no %s" % w)
	await _press(_key("SEAT A YOU"))
	check(m._lobby_sheet == "choose", "PLAY VS AI: a tap on your unit opens the choose panel")
	for f in UiKit.ORDER:
		check(_key("ARMY " + str(UiKit.NAMES[f])) != null, "PLAY VS AI: army %s" % f)
	for k in m.COLOUR_NAMES:
		await _press(_key("COLOUR " + str(m.COLOUR_NAMES[k])))
		check(m.colour == k and m._page == "setup" and m._lobby_sheet == "choose", "PLAY VS AI: colour %s, the panel stays" % k)
	await _press(_key("ARMY BLOOM"))
	check(m.faction == "bloom" and m._lobby_sheet == "choose", "PLAY VS AI: the army changes in the panel")
	var id := str(Rules.ACTIVE_SKILLS[1])
	await _press(_key(ArmyPresets.skill_name(id).to_upper()))
	check(ArmyPresets.loadout_for("bloom")["active"] == id, "PLAY VS AI: a skill is picked in the panel (%s)" % id)
	await _press(_key("DONE"))
	check(m._lobby_sheet == "" and m._page == "setup", "PLAY VS AI: DONE closes the panel")
	for how in ["AI LEVEL", "SEAT B AI"]:
		await _press(_key(how))
		for lv in Rules.AI_LEVELS.keys():
			await _press(_key(str(lv).to_upper()))
			check(m.ai_level == lv, "PLAY VS AI: %s > %s" % [how, lv])
		for f in ["ember", "random"]:
			await _press(_key("RANDOM" if f == "random" else str(UiKit.NAMES[f])))
			check(str(m.rival_picks["B"]) == f, "PLAY VS AI: %s > army %s" % [how, f])
		await _press(_key("DONE"))
	await _press(_tip("RULES"))
	await _press(_tip("ABILITIES OFF"))
	await _press(_tip("HIDDEN COUNTS ON"))
	check(not Rules.abilities_on and Rules.hide_enemy_counts, "PLAY VS AI: RULES has ABILITIES and HIDDEN COUNTS")
	await _press(_key("DEFAULTS"))
	check(Rules.abilities_on and not Rules.hide_enemy_counts, "PLAY VS AI: RULES has DEFAULTS")
	await _press(_key("DONE"))
	await _press(_tip("CHANGE MAP"))
	check(m._page != "setup", "PLAY VS AI: CHANGE MAP opens the map list")
	m._cancel_pick()
	await _frames(8)
	check(m._page == "setup", "PLAY VS AI: the map list's BACK lands on it again")
	await _press(_tip("CHANGE MAP"))
	var was: String = m.map_path
	for e in m._filtered_maps():
		if e["path"] != was:
			await _press(_key(str(e["data"]["name"]).replace("*", "").to_upper()))
			break
	await _press(_key("CHOOSE"))
	check(m._page == "setup" and m.map_path != was, "PLAY VS AI: CHOOSE comes back to the lobby with the new map")
	await _press(_key("BACK"))
	check(m._page == "home" and not Net.in_room(), "PLAY VS AI: BACK goes to HOME")


func _ready() -> void:
	var keep_presets: String = ArmyPresets.path
	ArmyPresets.path = "user://test_lobby_stay_armies.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArmyPresets.path))
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(40)
	m = main.menu_layer
	await _flow(true)
	await _flow(false)
	# PLAY VS AI (no room): no SETTING key either; an old saved SETTING pick does not apply to a match
	UiKit.save_setting_choice("golden_hour")
	m.show_setup()
	await _frames(8)
	check(_key("SETTING") == null, "PLAY VS AI: no SETTING key")
	await _solo()
	check(LookTheme.pick("Y-07") == str(MapPool.THEMES.get("Y-07", LookTheme.LAB)), "an old saved SETTING pick does not change a match's look")
	UiKit.save_setting_choice(LookTheme.LAB)
	ArmyPresets.path = keep_presets
	print("test_lobby_stay: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)
