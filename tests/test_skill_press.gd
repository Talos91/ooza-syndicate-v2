extends Node
## Daniele on a real folded phone, 0.37.1, 2027-01-02: "i can t select hijack somehow and when i pres a skill the popup comes up very briefly and then
## disappear nothing shows". Every skill of every army pressed as a phone does it: screen touches, down and up, through the viewport.
##   ARMIES: a skill is chosen and its sheet opens; the same spot tapped again at once (a double tap) leaves it open, on the key's middle and on its
##     name, which shows under the sheet; the name of another skill under the sheet chooses that one; DONE, BACK and a tap outside close it.
##   ROOM (creator and guest) and PLAY VS AI, the choose panel: every skill is chosen on a map with relays; without relays HIJACK stays barred (the
##     rule) and the panel says why, above the keys and on a tap. A double tap on your unit leaves the panel open and picks nothing; the room's news
##     under a pressing finger do not swallow the press.
##   Godot --headless --path . res://tests/test_skill_press.tscn -- --no-notice --no-account --no-telemetry [size=916x393]
## [part=vex,null | bloom,ember,solar | room]   (no part = all, about 2 minutes)      Exit 0 = all passed.

class FakeBridge:
	extends RefCounted
	var sent: Array = []
	func start(_host, _code) -> void: pass
	func start_with(_host, _reg) -> void: pass
	func send(remote, data) -> bool:
		sent.append([str(remote), str(data)])
		return true
	func close() -> void: pass
	func closePeer(_remote) -> void: pass
	func poll() -> String: return "[]"

const RING := "res://maps4/Z-01-ring.json"             # no relays
var relay_map := ""
var m
var failures := 0
var passed := 0


func check(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failures += 1
		print("FAIL  " + what)


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = get_viewport().get_screen_transform() * at
	e.pressed = down
	Input.parse_input_event(e)


func _tap(at: Vector2, after := 8) -> void:
	_touch(at, true)
	await _frames(2)
	_touch(at, false)
	await _frames(after)


func _btn(word: String, off_too := false) -> Button:
	## The last (topmost) visible key with that text or name.
	var hit: Button = null
	for b in m.content.find_children("*", "Button", true, false):
		if (b.text == word or b.tooltip_text == word) and b.is_visible_in_tree() and (off_too or not b.disabled):
			hit = b
	return hit


func _spot(b: Button, fy := 0.5) -> Vector2:
	return b.get_global_transform_with_canvas() * (b.size * Vector2(0.5, fy))


func _dim() -> Control:
	for c in m.content.get_children():
		if c.has_meta("modal") and not c.is_queued_for_deletion():
			return c
	return null


func _up(id: String) -> bool:
	return m._page == "armies" and m._skill_tip == id and _dim() != null and _says("· TRAIT" if id == "trait" else SkillSheet.line(id).substr(0, 12))


func _name(id: String) -> String:
	return ArmyPresets.skill_name(id).to_upper()


func _shut() -> void:
	if _dim() != null:
		m._skill_tip = ""
		m.show_skills("active")
		await _frames(4)


func _armies(army: String) -> void:
	var who := str(UiKit.NAMES[army])
	m.show_armies(army, m.show_main)
	await _frames(6)
	for slot in ["active", "map"]:
		var ids: Array = Rules.ACTIVE_SKILLS if slot == "active" else Rules.MAP_SKILLS
		for i in range(ids.size()):
			var id := str(ids[i])
			for fy in [0.5, 0.88]:                     # the key's middle, its name
				await _shut()
				var at := _spot(_btn(_name(id)), fy)
				await _tap(at)
				check(_up(id), "%s %s: a press at %.2f opens its sheet" % [who, _name(id), fy])
				check(str(ArmyPresets.loadout_for(army)[slot]) == id, "%s %s: the press chooses it" % [who, _name(id)])
				await _tap(at)
				check(_up(id), "%s %s: the second tap of a double tap at %.2f leaves the sheet open" % [who, _name(id), fy])
			if slot == "map":                          # its sheet is up: the next skill's name shows under it
				var next := str(ids[(i + 1) % ids.size()])
				if not _up(id):
					await _tap(_spot(_btn(_name(id))))
				var done := _btn("DONE")
				var at := _spot(_btn(_name(next)), 0.88)
				if done != null and not done.get_global_rect().has_point(at):
					await _tap(at)
					check(_up(next) and str(ArmyPresets.loadout_for(army)["map"]) == next, "%s: with %s's sheet up, the name %s chooses it" % [who, _name(id), _name(next)])
	# the fixed ultimate and the trait
	for it in [[_name(Rules.FACTION_ULTIMATE_ID[army]), str(Rules.FACTION_ULTIMATE_ID[army])], ["TRAIT", "trait"]]:
		await _shut()
		var at := _spot(_btn(it[0]), 0.5)
		await _tap(at)
		check(_up(it[1]), "%s %s: the press opens its sheet" % [who, it[0]])
		await _tap(at)
		check(_up(it[1]), "%s %s: a double tap leaves it open" % [who, it[0]])


func _closes() -> void:
	await _shut()
	m.show_armies("vex", m.show_main)
	await _frames(6)
	for how in ["DONE", "BACK", "outside"]:
		await _tap(_spot(_btn("HIJACK")))
		check(_up("relay_hack"), "before %s the sheet is open" % how)
		await get_tree().create_timer(0.8).timeout
		check(_up("relay_hack"), "nobody touches it: the sheet stays (%s)" % how)
		await _tap(Vector2(4, get_viewport().get_visible_rect().size.y * 0.3) if how == "outside" else _spot(_btn(how)))
		check(m._page == "armies" and _dim() == null, "%s closes the sheet" % how)


func _room(owner: bool, map: String) -> FakeBridge:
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
	Net.map_path = map
	Net.roster = {2: {"faction": "vex", "slot": 0, "colour": "", "loadout": {}, "cosmetic": {}, "name": "ME"},
			3: {"faction": "bloom", "slot": 1, "colour": "", "loadout": {}, "cosmetic": {}, "name": "THEM"}}
	m.faction = "vex"
	m._lobby_sheet = ""
	m.show_lobby()
	await _frames(6)
	return fb


func _says(t: String) -> bool:
	return m.content.find_children("*", "", true, false).any(func(c): return "text" in c and str(c.text).contains(t))


func _mine() -> Array:
	return [m._lobby_sheet, m.faction, ArmyPresets.loadout_for(m.faction), Net.colour]


func _twice(who: String, redraw: Callable) -> void:
	## A double tap on your own unit, anywhere on it: the panel opens, stays, and the second tap picks nothing that now lies under the finger.
	for at in [Vector2(0.08, 0.5), Vector2(0.3, 0.15), Vector2(0.5, 0.5), Vector2(0.15, 0.93), Vector2(0.7, 0.93), Vector2(0.92, 0.5), Vector2(0.9, 0.93)]:
		m._lobby_sheet = ""
		redraw.call()
		await _frames(4)
		var b := _btn("SEAT A YOU") if _btn("SEAT A YOU") != null else _btn("SEAT B YOU")
		var p: Vector2 = b.get_global_transform_with_canvas() * (b.size * at)
		var was := _mine()
		was[0] = "choose"
		await _tap(p)
		check(m._lobby_sheet == "choose", "%s: a tap on your unit at %s opens the panel" % [who, at])
		await _tap(p)
		check(_mine() == was, "%s: a double tap on your unit at %s leaves the panel open and picks nothing (%s, was %s)" % [who, at, _mine(), was])
	await get_tree().create_timer(0.8).timeout        # later a tap outside closes it, as before
	await _tap(Vector2(_btn("DONE").get_global_rect().get_center().x, get_viewport().get_visible_rect().size.y * 0.35))
	check(m._lobby_sheet == "", "%s: a tap outside closes the panel" % who)


func _news_under_the_finger(who: String) -> void:
	## The room's news (the other player's pick, the echo of your own) come while the finger is down: the press still counts, the news show after it.
	m._open_lobby_sheet("choose")
	await get_tree().create_timer(0.8).timeout
	for id in ["fog", "sever", "scorch"]:
		var at := _spot(_btn(_name(id)))
		_touch(at, true)
		await _frames(2)
		Net.roster[3]["faction"] = "ember" if str(Net.roster[3]["faction"]) == "bloom" else "bloom"
		Net.lobby_changed.emit()
		await _frames(2)
		_touch(at, false)
		await _frames(12)
		check(str(ArmyPresets.loadout_for("vex")["active" if id in Rules.ACTIVE_SKILLS else "map"]) == id, "%s: news while the finger is on %s: it is chosen all the same" % [who, _name(id)])
	m._close_lobby_sheet()
	await _frames(4)
	var old: Node = m._stage
	_touch(Vector2(2, get_viewport().get_visible_rect().size.y * 0.5), true)
	await _frames(2)
	Net.lobby_changed.emit()
	await get_tree().create_timer(2.2).timeout
	check(m._stage != old, "%s: a finger left on the glass does not hold the news back for good" % who)
	_touch(Vector2(2, get_viewport().get_visible_rect().size.y * 0.5), false)
	await _frames(4)


func _panel(who: String, army: String, relays: bool) -> void:
	await get_tree().create_timer(0.8).timeout        # (the spot under the finger that opened the panel is shielded for half a second)
	for slot in ["active", "map"]:
		for id in (Rules.ACTIVE_SKILLS if slot == "active" else Rules.MAP_SKILLS):
			var b := _btn(_name(id), true)
			if b == null:
				check(false, "%s: no key for %s" % [who, _name(id)])
				continue
			var was := str(ArmyPresets.loadout_for(army)[slot])
			await _tap(_spot(b))
			await _tap(_spot(_btn(_name(id), true), 0.85))
			var now := str(ArmyPresets.loadout_for(army)[slot])
			check(m._lobby_sheet == "choose", "%s %s: the panel stays open" % [who, _name(id)])
			if relays or not Rules.SKILLS[id].get("needs_relays", false):
				check(now == id, "%s: %s is chosen" % [who, _name(id)])
			else:
				check(now == was, "%s: %s stays barred without relays" % [who, _name(id)])
				check(_says("HIJACK needs relays and RING has none"), "%s: a press on HIJACK says why it cannot be chosen" % who)
	check(_says("No relays on this map: no HIJACK") != relays, "%s: the row says it before any press" % who)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Progression.path = "user://test_skill_press.cfg"
	ArmyPresets.path = "user://test_skill_press_armies.cfg"
	var size := Vector2i(916, 393)
	var part := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("size="):
			size = Vector2i(int(a.substr(5).get_slice("x", 0)), int(a.substr(5).get_slice("x", 1)))
		elif a.begins_with("part="):
			part = a.substr(5).split(",")
	get_window().size = size
	var main = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(main)
	await _frames(20)
	m = find_children("*", "", true, false).filter(func(n): return n.has_method("show_armies"))[0]
	m._warm_done = true
	for p in MapPool.battlefield():
		if relay_map == "" and ArmyPresets.map_has_relays(main.pool_map(p)):
			relay_map = p
	print("window %s, view %s, relay map %s" % [size, get_viewport().get_visible_rect().size, relay_map])
	for f in UiKit.ORDER:
		if part.is_empty() or f in part:
			await _armies(f)
	if part.is_empty() or "room" in part:
		await _closes()
		await _rooms()
	print("test_skill_press: %s (%d passed, %d failed)" % ["PASS" if failures == 0 else "FAILED", passed, failures])
	get_tree().quit(0 if failures == 0 else 1)


func _rooms() -> void:
	print("ARMIES done: %d passed, %d failed" % [passed, failures])
	for map in [relay_map, RING]:
		for owner in [true, false]:
			var who := "%s, %s" % ["creator" if owner else "guest", map.get_file().get_basename()]
			ArmyPresets.reset("vex")
			var fb := await _room(owner, map)
			await _tap(_spot(_btn("SEAT A YOU")))
			check(m._lobby_sheet == "choose", "%s: your unit opens the panel" % who)
			await _panel(who, "vex", map != RING)
			var last := ""
			for s in fb.sent:
				if str(s[1]).contains("loadout"):
					last = str(s[1])
			check(last.contains(str(ArmyPresets.loadout_for("vex")["map"])), "%s: the room has the last pick" % who)
			if map == RING:
				await _twice(who, m.show_lobby)
				await _news_under_the_finger(who)
	Net.leave()
	for map in [relay_map, RING]:
		m.faction = "vex"
		m.map_path = map
		m._lobby_sheet = ""
		m.show_setup()
		await _frames(6)
		await _tap(_spot(_btn("SEAT A YOU")))
		await _panel("PLAY VS AI, " + map.get_file().get_basename(), "vex", map != RING)
		if map == RING:
			await _twice("PLAY VS AI", m.show_setup)
