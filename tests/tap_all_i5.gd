extends Node
## Every key of every menu page (--hud-i5) really takes its tap: a real touch in its middle and near its four edges must reach that key and no other,
## and the key's touch area is 44 pt or more. Each key's own call is taken off first, so no page changes and nothing is saved.
##   Godot --path . res://tests/tap_all_i5.tscn -- --hud-i5 --mobile --no-notice --no-telemetry --no-account [--sizes=2532x1170@390,...]
const SIZES := "2532x1170@390,1704x960@320,2001x1125@375"
var m = null
var bad := 0
var got := ""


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


func _page(tag: String, page: String, from: Node = null) -> void:
	await _frames(12)
	var ppt := UiKit.pt_per_px(get_viewport().get_visible_rect().size)
	var keys := []
	var vp := get_viewport().get_visible_rect().size
	for b in (from if from != null else m).find_children("*", "Control", true, false):
		if not b is BaseButton:                            # a layer over the whole page (a sheet, HOST / JOIN): what is under it takes no taps
			if b.is_visible_in_tree() and b.mouse_filter == Control.MOUSE_FILTER_STOP and not b.is_queued_for_deletion() and from == null:
				var over: Rect2 = b.get_global_rect()
				if over.size.x > vp.x * 0.9 and over.size.y > vp.y * 0.9:
					keys.clear()
			continue
		if not b.is_visible_in_tree() or b.mouse_filter == Control.MOUSE_FILTER_IGNORE or b.is_queued_for_deletion() or b.name in ["ChoosePanel", "PlayPlate"]:
			continue
		var what: String = str(b.get("text")) if str(b.get("text")) != "" else (b.tooltip_text if b.tooltip_text != "" else str(b.name))
		var r: Rect2 = b.get_global_rect()
		if b is Kit45.Btn:
			var sc: Vector2 = b.get_global_transform().get_scale()
			r = r.grow_individual(b.tap_more.x * sc.x, b.tap_more.y * sc.y, b.tap_more.z * sc.x, b.tap_more.w * sc.y)
		for c in b.pressed.get_connections():
			b.pressed.disconnect(c["callable"])
		var id := "%s#%d" % [what, keys.size()]
		b.pressed.connect(func(): got = id)
		keys.append([b, r, what, id])
	var ok := 0
	var off := 0
	for k in keys:
		var r: Rect2 = k[1]
		if minf(r.size.x, r.size.y) * ppt < 43.9:
			bad += 1
			print("FAIL  %s %s: %s takes touches on %.1f x %.1f pt" % [tag, page, k[2], r.size.x * ppt, r.size.y * ppt])
		if k[0].disabled:
			off += 1
			continue
		var miss := []
		for s in [Vector2(0.5, 0.5), Vector2(0.08, 0.5), Vector2(0.92, 0.5), Vector2(0.5, 0.08), Vector2(0.5, 0.92)]:
			got = ""
			_touch(r.position + r.size * s)
			if got != k[3]:
				miss.append("%s -> %s" % [s, got if got != "" else "nothing"])
		if miss.is_empty():
			ok += 1
		else:
			bad += 1
			print("FAIL  %s %s: %s: %s" % [tag, page, k[2], ", ".join(miss)])
	if ok == 0:
		bad += 1
		print("FAIL  %s %s: no key at all" % [tag, page])
	print("taps  %s %s: %d keys reached, %d switched off" % [tag, page, ok, off])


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
	ArmyPresets.path = "user://tap_all_armies.cfg"
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(40)
	m = main.menu_layer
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
	print("tap_all_i5: ", "PASS" if bad == 0 else "%d FAILED" % bad)
	get_tree().quit(1 if bad > 0 else 0)
