extends Node
## LOBBY FIXES (0.31.21; Daniele on staging 0.31.20, 2026-12-23: "in lobbies when you click army if then you click skill you
## automatically leave the room and then you have to reconnect, which shouldn't happen"). The nav bar shows on the room's
## pages: its ARMIES opened ARMIES with no way back to the lobby, and its HOME showed HOME with RECONNECT <code> (the rejoin
## details are kept from the join on) - the room looked gone, and RECONNECT really dropped the connection and joined again.
## Only LEAVE ROOM may leave the room. For the room's creator (a server room's owner) and a guest, through the real Menu and
## the Net autoload on a fake transport (no relay, no room server):
##   - lobby > ARMY > the nav's ARMIES > SKILLS > a skill: the skill reaches the room (a "loadout" op to the host);
##   - every way back (the nav's HOME, ARMIES' SAVE · LOBBY and header BACK, the ARMY page's BACK) lands on the lobby,
##     with the same connection, no RECONNECT / HOST / JOIN on screen;
##   - READY (guest): a skill tap changes nothing (the room keeps the loadout until UN-READY), and the lobby says READY;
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
	for root in [m.content, m.top_bar]:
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


func _tab(id: String) -> bool:
	if not is_instance_valid(m.nav_bar) or not m.nav_bar.buttons.has(id):
		return false
	await _press(m.nav_bar.buttons[id])
	return true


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


func _flow(owner: bool) -> void:
	var who := "creator" if owner else "guest"
	var fb := await _room(owner)
	check(m._page == "lobby", "%s: the room opens on the lobby" % who)
	check(_key("SETTING") == null, "%s: the lobby has no SETTING key (fixed background per arena)" % who)
	check(_key("ARMY") != null and _key("MAP") != null and _key("COLOUR") != null and _key("RULES") != null,
			"%s: the lobby keeps MAP / ARMY / COLOUR / RULES" % who)
	# Daniele's path: ARMY, then SKILL(S), then a skill
	await _press(_key("ARMY"))
	check(m._last_show == m.show_factions, "%s: lobby ARMY opens the army pick" % who)
	check(await _tab("armies"), "%s: the army pick shows the nav's ARMIES" % who)
	check(m._page == "armies", "%s: the nav's ARMIES opens ARMIES (page %s)" % [who, m._page])
	check(_key("SAVE · LOBBY") != null, "%s: ARMIES opened in a room has SAVE · LOBBY" % who)
	var sk := _key("SKILLS")
	check(sk != null, "%s: ARMIES has the SKILLS key" % who)
	if sk != null:
		await _press(sk)
	var lo: Dictionary = ArmyPresets.loadout_for("vex")
	var other := ""
	for id in Rules.ACTIVE_SKILLS:
		if id != lo.get("active", "") and Progression.is_unlocked("skill:" + str(id)):
			other = str(id)
			break
	fb.sent.clear()
	var tapped := false
	for c in _keys():
		if c.tooltip_text == ArmyPresets.skill_name(other).to_upper() and other != "":
			await _press(c)
			tapped = true
			break
	check(tapped, "%s: a skill key to tap (%s)" % [who, other])
	check(Net.in_room() and Net.bridge == fb and not fb.closed, "%s: after ARMY > SKILLS > a skill, still in the room" % who)
	check("loadout" in _sent_ops(fb), "%s: the skill reaches the room (ops %s)" % [who, _sent_ops(fb)])
	check(str(Net.loadout.get("active", "")) == other, "%s: the room loadout is the new skill (%s)" % [who, Net.loadout])
	var tip := _key("DONE")                            # the skill's tip sheet: DONE closes it
	if tip != null:
		await _press(tip)
	# the nav's HOME: back to the lobby, never HOME with RECONNECT
	await _tab("home")
	_back_to_lobby(who, fb, "ARMIES then the nav's HOME")
	var rc := _key("RECONNECT", true)                   # (before the fix: the user's next tap - it dropped and re-joined)
	if rc != null:
		await _press(rc)
		check(Net.bridge == fb and not fb.closed, "%s: RECONNECT on HOME dropped the room connection" % who)
	# ARMIES' SAVE · LOBBY and its header BACK
	await _tab("armies")
	var save := _key("SAVE · LOBBY")
	if save != null:
		await _press(save)
	_back_to_lobby(who, fb, "ARMIES' SAVE · LOBBY")
	await _tab("armies")
	if m.shell_back.is_valid():
		m.bar_back()                                   # the page's own way back (header BACK / Esc)
		await _frames(8)
	_back_to_lobby(who, fb, "ARMIES' BACK")
	# the ARMY pick's BACK, and the other tabs' HOME
	await _press(_key("ARMY"))
	var back := _key("BACK")
	if back != null:
		await _press(back)
	_back_to_lobby(who, fb, "the army pick's BACK")
	for t in ["profile", "guide"]:
		if await _tab(t):
			await _tab("home")
			_back_to_lobby(who, fb, "the nav's %s then HOME" % t.to_upper())
	if not owner:
		# READY: picks are locked until UN-READY (the host refuses them anyway); a skill tap must not pretend otherwise
		Net.roster[2]["ready"] = true
		m.show_lobby()
		await _frames(8)
		check(_key("UN-READY") != null, "guest READY: the lobby shows UN-READY")
		await _tab("armies")
		var before: Dictionary = ArmyPresets.loadout_for("vex").duplicate()
		fb.sent.clear()
		for c in _keys():
			if str(c.tooltip_text) != "" and Rules.ACTIVE_SKILLS.any(func(id): return ArmyPresets.skill_name(str(id)).to_upper() == str(c.tooltip_text)) \
					and str(c.tooltip_text) != ArmyPresets.skill_name(str(before.get("active", ""))).to_upper():
				await _press(c)
				break
		check(ArmyPresets.loadout_for("vex") == before, "guest READY: a skill tap leaves the preset as the room has it")
		check(not "loadout" in _sent_ops(fb), "guest READY: nothing is sent to the room")
		var says: bool = is_instance_valid(m.top_bar) and m.top_bar.find_children("*", "", true, false).any(
				func(c): return str(c.get("text") if "text" in c else "").contains("UN-READY IN THE ROOM"))
		check(says, "guest READY: ARMIES' header says why (UN-READY IN THE ROOM TO CHANGE)")
		await _tab("home")
		_back_to_lobby(who, fb, "READY, ARMIES then HOME")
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
	check(_key("RULES") != null and _key("COLOUR") != null and _key("AI LEVEL") != null, "PLAY VS AI: AI LEVEL / RULES / COLOUR stay")
	check(LookTheme.pick("Y-07") == str(MapPool.THEMES.get("Y-07", LookTheme.LAB)), "an old saved SETTING pick does not change a match's look")
	UiKit.save_setting_choice(LookTheme.LAB)
	ArmyPresets.path = keep_presets
	print("test_lobby_stay: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)
