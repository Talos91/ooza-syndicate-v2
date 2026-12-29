extends Node
## Every key of every menu page sounds once: a real touch on each, then exactly one menu sound. The keys' calls are left out (UiKit.dry), so no page
## changes; _real() then taps some keys with their calls (a second sound could only come from there), and the switches SOUND and the speaker key.
##   Godot --path . res://tests/sound_keys.tscn -- --hud-i5 --mobile --no-notice --no-telemetry --no-account   (a window: headless plays nothing)
const SIZES := "2532x1170@390"
var m = null
var bad := 0
var n_keys := 0


class Bridge extends RefCounted:
	func start(_a, _b) -> void: pass
	func start_with(_a, _b) -> void: pass
	func send(_a, _b) -> bool: return true
	func close() -> void: pass
	func closePeer(_a) -> void: pass
	func poll() -> String: return "[]"


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _touch(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)


func _sum() -> Dictionary:
	return Sfx.played.duplicate()


func _page(tag: String, page: String, from: Node = null) -> void:
	await _frames(12)
	if page in ["leaderboard", "account"]:                # (they draw again when the server does not answer)
		await get_tree().create_timer(2.5).timeout
	var vp := get_viewport().get_visible_rect().size
	var root: Node = from if from != null else m
	var keys := []
	for b in root.find_children("*", "Control", true, false):
		if not b is BaseButton:
			if b.is_visible_in_tree() and b.mouse_filter == Control.MOUSE_FILTER_STOP and not b.is_queued_for_deletion() and from == null:
				var over: Rect2 = b.get_global_rect()
				if over.size.x > vp.x * 0.9 and over.size.y > vp.y * 0.9:
					keys.clear()
			continue
		if b.is_visible_in_tree() and b.mouse_filter != Control.MOUSE_FILTER_IGNORE and not b.is_queued_for_deletion() and not b.name in ["ChoosePanel", "PlayPlate"] and not b.disabled:
			keys.append(b)
	var line := []
	for b in keys:
		if not is_instance_valid(b):
			bad += 1
			print("FAIL  %s: a key went away" % page)
			continue
		var what: String = str(b.get("text")) if str(b.get("text")) != "" else (str(b.get("label")) if str(b.get("label")) not in ["", "<null>"] else b.tooltip_text)
		what = what if what != "" else str(b.name)
		var none: bool = Sfx.kind_of(b) == "none"
		await get_tree().create_timer(0.09).timeout        # (past SOUND_UI_GAP)
		var before := _sum()
		_touch(b.get_global_rect().get_center())
		await get_tree().create_timer(0.12).timeout        # (a second sound would come through: past the gap again)
		var heard := []
		for k in Sfx.played:
			for i in range(int(Sfx.played[k]) - int(before.get(k, 0))):
				heard.append(str(k).trim_prefix("ui_"))
		if heard.size() != (0 if none else 1):
			bad += 1
			print("FAIL  %s %s: %s sounds %s" % [tag, page, what, heard])
		n_keys += 1
		line.append("%s=%s" % [what.replace("\n", " "), "own" if none else (heard[0] if heard.size() == 1 else heard)])
	print("keys  %s %s: %s" % [tag, page, ", ".join(line)])


func _room(owner: bool) -> void:
	Net.bridge = Bridge.new()
	Net.no_reload = true
	Net.hosting = false
	Net.connected = true
	Net.active = false
	Net.room_code = "K7QX"
	Net.remote_host = "host"
	Net.assigned_id = 2
	Net.room_owner = 2 if owner else 3
	Net.mode = "1v1"
	Net.roster = {3: {"faction": "ember", "slot": 0, "colour": "orange", "loadout": {}, "cosmetic": {}, "name": "MAX", "ready": true},
			2: {"faction": "vex", "slot": 1, "colour": "green", "loadout": {}, "cosmetic": {}, "name": "ME", "ready": false}}


func _pick(step: String) -> void:
	m.show_main()
	PlayPick.test_why = ""
	PlayPick.toggle(m)
	m._play_pick.step = step
	m._play_pick._draw_all()


func _ready() -> void:
	var sizes := SIZES
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sizes="):
			sizes = a.substr(8)
	ArmyPresets.path = "user://sound_keys_armies.cfg"
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(40)
	m = main.menu_layer
	UiKit.dry = true
	m.mobile = true
	for z in sizes.split(","):
		var q := z.split("@")
		var wh := q[0].split("x")
		UiKit.test_pt_h = float(q[1])
		get_window().content_scale_size = Vector2i.ZERO
		get_window().size = Vector2i(int(wh[0]), int(wh[1]))
		await _frames(8)
		Net.leave()
		Net.rejoin = {}
		m._lobby_sheet = ""
		var pages := {"home": m.show_main, "play": func(): _pick(""), "play-online": func(): _pick("online"),
			"armies": func(): m.show_armies("vex", m.show_main),
			"armies-lobby": func(): m.show_armies("vex", m.show_factions), "profile": m.show_profile, "challenges": m.show_challenges, "leaderboard": m.show_leaderboard,
			"history": m.show_history, "account": m.show_account, "settings": m.show_settings,
			"join": func():
				m._join_open = true
				m.show_main(),
			"maps": func():
				m._join_open = false
				m._open_maps(), "army-pick": m.show_factions, "solo": m.show_setup}
		for t in ["basics", "factions", "skills", "maps"]:
			pages["guide-" + t] = func():
				m._guide_tab = t
				m.show_help()
		for s in ["choose", "seat:B", "rules"]:
			pages["solo-" + s] = func():
				m._lobby_sheet = s
				m.show_setup()
		pages["lobby-host"] = func():
			m._lobby_sheet = ""
			_room(true)
			m.show_lobby()
		pages["lobby-guest"] = func():
			_room(false)
			m.show_lobby()
		pages["lobby-choose"] = func():
			m._lobby_sheet = "choose"
			m.show_lobby()
		for p in pages:
			pages[p].call()
			await _page(q[0], p)
		m._lobby_sheet = ""
		var layer := CanvasLayer.new()                    # the end of a match
		layer.layer = 90
		add_child(layer)
		var page := Control.new()
		page.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(page)
		var none := func(): pass
		for won in [true, false]:
			MatchScreens.open(page, true, "null").result({"won": won, "draw": false, "kicker": "BONUSES ALL ROUND", "headline": "MONOPOLY ACHIEVED.", "name": "STRAIT 2",
					"sub": "NULL vs EMBER", "metrics": [["05:12", "Match time"], ["7 / 11", "Nodes held"], ["9", "Captures"]], "primary": ["PLAY AGAIN", none], "details": none,
					"quiet": [["HOME", none], ["RANDOM MAP", none], ["CHANGE SETUP", none]], "extras": [], "rewards": {}, "scene": {"f": "null", "col": Color.MAGENTA, "winner": "null", "who": ["WINNER", Color.MAGENTA, "YOU · NULL"],
					"notes": ["vs EMBER · STANDARD AI", "1V1 · 05:12"], "map": UiKit.map_thumb(MapPool.thumb("Y-06"))}})
			await _page(q[0], "result-" + ("win" if won else "lose"), page)
		# the cards over a match, as hud.gd builds them (PAUSE, a room's menu, PAUSE > SETTINGS, a lost connection, MATCH DETAILS)
		var who := [["null", "YOU", 4], ["ember", "STANDARD AI", 3]]
		var cards := {"pause": {"kicker": "STRAIT 2 · 05:12", "headline": "PAUSED.", "players": who, "actions": [["RESUME  →", none], ["RESTART MATCH", none], ["SETTINGS", none], ["EXIT MATCH", none, "secondary"]]},
			"pause-room": {"kicker": "ROOM K7QX", "headline": "MATCH MENU.", "players": who, "body": "STRAIT 2 · the match keeps running", "actions": [["RESUME  →", none], ["SETTINGS", none], ["LEAVE ROOM", none, "secondary"]]},
			"reconnect": {"kicker": "ONLINE MATCH", "headline": "CONNECTION INTERRUPTED.", "body": "RECONNECTING...  7 s", "actions": [["LEAVE MATCH", none, "secondary"]]}}
		var rows := SettingsRows.rows()
		var key := func(id: String) -> Array: return SettingsRows.pause_key(rows[id], none)
		cards["pause-settings"] = {"kicker": "PAUSED", "headline": "SETTINGS.", "body": "Tap a setting to change it.", "row_gap": 6.0, "pad": 24.0,
				"pairs": [key.call("sound"), key.call("volume"), key.call("test")], "pairs2": [key.call("music"), key.call("match_music")],
				"actions": [["BACK  →", none], key.call("graphics"), key.call("fps"), key.call("detail")]}
		for c in cards:
			MatchScreens.open(page, true, "null").card(cards[c])
			await _page(q[0], c, page)
		MatchScreens.open(page, true, "null").details({"name": "STRAIT 2", "sub": "1V1 · 05:12", "outcome": "VICTORY", "primary": ["PLAY AGAIN  →", none], "back": none},
				{"cols": [{"seat": "A", "head": "YOU", "faction": "null"}, {"seat": "B", "head": "EMBER", "faction": "ember"}], "rows": [["Nodes held", ["7 / 11", "4 / 11"]]]})
		await _page(q[0], "details", page)
		layer.free()
	UiKit.dry = false
	await _real()
	print("sound_keys: %d taps, %s" % [n_keys, "PASS" if bad == 0 else "%d FAILED" % bad])
	get_tree().quit(1 if bad > 0 else 0)


func _tap_word(word: String) -> Array:
	## Taps the key with this word (its call runs); returns what was played in the 0.7 s after it.
	await _frames(12)
	for b in m.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion() and word in [str(b.text), str(b.get("label")), b.tooltip_text]:
			var before := _sum()
			_touch(b.get_global_rect().get_center())
			await get_tree().create_timer(0.7).timeout
			var heard := []
			for k in Sfx.played:
				for i in range(int(Sfx.played[k]) - int(before.get(k, 0))):
					heard.append(str(k).trim_prefix("ui_"))
			return heard
	return ["no key " + word]


func _want(what: String, heard: Array, want: Array) -> void:
	var good := heard == want
	bad += 0 if good else 1
	print("%s  real %s: %s%s" % ["ok  " if good else "FAIL", what, heard, "" if good else " (wanted %s)" % [want]])


func _muted() -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(Rules.SOUND_SFX_BUS))


func _real() -> void:
	Net.leave()
	Net.rejoin = {}
	PlayPick.test_why = ""
	m._lobby_sheet = ""
	m._join_open = false
	m._guide_tab = "basics"
	Sfx.set_on(true)
	Music.set_on(true)
	m.show_main()
	_want("GUIDE tab", await _tap_word("GUIDE"), ["page"])
	_want("guide >", await _tap_word(">"), ["page"])
	_want("PLAY", await _tap_word("PLAY"), ["play"])
	_want("PLAY again (closes)", await _tap_word("PLAY"), ["back"])
	m.show_armies("vex", m.show_main)
	_want("an army", await _tap_word("EMBER"), ["select"])
	m.show_setup()
	_want("CHANGE MAP", await _tap_word("CHANGE MAP"), ["tap"])
	_want("CANCEL", await _tap_word("CANCEL"), ["back"])
	m.show_settings()
	_want("TEST", await _tap_word("TEST"), ["test"])
	_want("SOUND OFF", await _tap_word("OFF"), ["tap"])
	bad += 0 if _muted() else 1
	print("%s  SOUND OFF mutes the effects" % ("ok  " if _muted() else "FAIL"))
	_want("SOUND ON", await _tap_word("ON"), ["tap"])
	Sfx.set_on(true)
	Music.set_on(true)
	m.show_settings()
	_want("speaker key off", await _tap_word("SOUND"), ["tap"])
	var all := _muted() and not Music.music_on()
	bad += 0 if all else 1
	print("%s  the speaker key silences effects and music" % ("ok  " if all else "FAIL"))
	_want("speaker key on", await _tap_word("SOUND"), ["tap"])
	bad += 1 if _muted() or not Music.music_on() else 0
	print("%s  and brings both back" % ("FAIL" if _muted() or not Music.music_on() else "ok  "))
	m.show_main()
	PlayPick.toggle(m)
	await _frames(30)
	var before := _sum()
	_touch(Vector2(40, 600))
	await get_tree().create_timer(0.5).timeout
	_want("a tap beside the PLAY plate", ["back"] if int(Sfx.played.get("ui_back", 0)) == int(before.get("ui_back", 0)) + 1 else [], ["back"])
