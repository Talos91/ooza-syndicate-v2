extends Node
## The new menus (2026-12-26) in every state and size, plus a check of every key: on screen, >= 33 pt, no two keys overlapping.
##   Godot --path . res://tests/menu_scenes_shots.tscn -- --no-notice --no-account --out=<dir> [--sizes=2532x1170@390,...] [--only=home,lobby2]
## A size: WxH@<height in points>[n = a notch left and right]. The room is made up (no relay). Exit 0 = every key check passed.
const SIZES := "2532x1170@390,2532x1170@390n,1688x780@390,1334x750@375,1688x640@320,1830x824@412,2048x1536@768,2360x1640@820"
var m
var out := "user://"
var bad := 0
var size_name := ""
var only := []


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


func _snap(n: String) -> void:
	if not only.is_empty() and not n in only:
		return
	Kit45.audit.clear()
	await _frames(45)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s-%s.png" % [out, n, size_name])
	if TextProbe.on:
		TextProbe.dump(get_tree().root, "%s/%s-%s.json" % [out, n, size_name])
	_keys(n)


func _keys(n: String) -> void:
	var vp := get_viewport().get_visible_rect()
	var ppt := UiKit.pt_per_px(vp.size)
	var seen := []
	for b in m.find_children("*", "BaseButton", true, false):
		var r: Rect2 = (b as Control).get_global_rect()
		if not (b as Control).is_visible_in_tree() or (b as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE or b.name in ["ChoosePanel", "PlayPlate"]:
			continue
		var what := str(b.get("text")) if str(b.get("text")) != "" else (str(b.tooltip_text) if b.tooltip_text != "" else str(b.name))
		if not vp.grow(1.0).encloses(r):
			bad += 1
			print("FAIL  %s %s: %s off the screen %s" % [size_name, n, what, r])
		if minf(r.size.x, r.size.y) * ppt < 32.9:
			bad += 1
			print("FAIL  %s %s: %s is %.0f x %.0f pt" % [size_name, n, what, r.size.x * ppt, r.size.y * ppt])
		var tr := r                                    # the touch area (MenuBits.tap44 grows it past the picture)
		if b is Kit45.Btn:
			var sc: Vector2 = (b as Control).get_global_transform().get_scale()
			tr = r.grow_individual(b.tap_more.x * sc.x, b.tap_more.y * sc.y, b.tap_more.z * sc.x, b.tap_more.w * sc.y)
		if minf(tr.size.x, tr.size.y) * ppt < 43.9:       # (a note, not a failure: the 44 pt aim)
			print("small %s %s: %s takes touches on %.1f x %.1f pt" % [size_name, n, what, tr.size.x * ppt, tr.size.y * ppt])
		for o in seen:
			var i: Rect2 = r.intersection(o[1])
			if i.size.x * ppt > 2.0 and i.size.y * ppt > 2.0 and m._lobby_sheet == "" and not is_instance_valid(m._play_pick):
				bad += 1
				print("FAIL  %s %s: %s over %s by %.0f x %.0f pt" % [size_name, n, what, o[0], i.size.x * ppt, i.size.y * ppt])
		seen.append([what, r])
	print("keys  %s %s: %d" % [size_name, n, seen.size()])
	var said := {}                                     # every word the kit drew: under 12.5 pt or cut by an ellipsis (notes)
	var least := 99.0
	for t in Kit45.audit:
		least = minf(least, t[1])
		if (t[1] < 12.4 or t[2]) and not said.has(t[0]):
			said[t[0]] = true
			print("text  %s %s: \"%s\" %.1f pt%s" % [size_name, n, t[0], t[1], " CUT" if t[2] else ""])
	print("least %s %s: %.2f pt" % [size_name, n, least])


func _edge_tap() -> void:
	## A real touch 2 pt above the picture of AI LEVEL opens its sheet where the key is drawn under 44 pt (MenuBits.tap44), and only there.
	await _frames(45)
	var b: Button = m.find_children("*", "Button", true, false).filter(func(x): return x.tooltip_text == "AI LEVEL" and x.is_visible_in_tree())[0]
	var r := b.get_global_rect()
	var ppt := UiKit.pt_per_px(get_viewport().get_visible_rect().size)
	var short := r.size.y * ppt < 40.0
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = Vector2(r.get_center().x, r.position.y - 2.0 / ppt)
		e.global_position = e.position
		get_viewport().push_input(e, true)
		await _frames(3)
	var opened: bool = str(m._lobby_sheet).begins_with("seat:")
	if opened != short:
		bad += 1
	print("%s  %s edge touch on AI LEVEL (%.1f pt drawn): sheet %s" % ["edge" if opened == short else "FAIL", size_name, r.size.y * ppt, "opened" if opened else "closed"])


func _room(n: int, owner: bool, ready := false) -> void:
	Net.bridge = Bridge.new()
	Net.no_reload = true
	Net.hosting = false
	Net.connected = true
	Net.active = false
	Net.room_code = "K7QX"
	Net.remote_host = "host"
	Net.assigned_id = 2
	Net.room_owner = 2 if owner else 3
	Net.mode = "1v1" if n == 2 else "ffa4"
	Net.roster = {3: {"faction": "ember", "slot": 0, "colour": "orange", "loadout": {}, "cosmetic": {}, "name": "MAX", "ready": true},
			2: {"faction": "vex", "slot": 1, "colour": "green", "loadout": {"active": "surge", "map": "portal"}, "cosmetic": {}, "name": "ME", "ready": ready}}
	Net.chat_history = [{"id": 1, "pid": 3, "who": "Max", "text": "one more round?"}]
	Net.map_path = "res://maps4/Y-06-strait-2.json" if ResourceLoader.exists("res://maps4/Y-06-strait-2.json") or FileAccess.file_exists("res://maps4/Y-06-strait-2.json") else m.map_path
	m.faction = "vex"


func _ready() -> void:
	Kit45.audit_on = true
	TextProbe.on = "--text-gaps" in OS.get_cmdline_user_args()
	var sizes := SIZES
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--sizes="):
			sizes = a.substr(8)
		elif a.begins_with("--dir="):
			HomeUnit.pose_dir = a.substr(6)             # painted stand-ins
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	ArmyPresets.path = "user://menu_scenes_armies.cfg"
	UiKit.test_insets = Vector4.ZERO
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(40)
	m = main.menu_layer
	m.mobile = true
	Sfx.set_on(true)                                   # (the pages as a player sees them; the run itself has no sound)
	Music.set_on(true)
	for z in sizes.split(","):
		var q := z.trim_suffix("n").split("@")
		var wh := q[0].split("x")
		var v := Vector2i(int(wh[0]), int(wh[1]))
		size_name = "%dx%d%s" % [v.x, v.y, "-notch" if z.ends_with("n") else ""]
		UiKit.test_pt_h = float(q[1])
		var px := v.y / float(q[1])
		UiKit.test_insets = Vector4(47, 0, 47, 21) * px if z.ends_with("n") else Vector4.ZERO
		get_window().content_scale_size = Vector2i.ZERO
		get_window().size = v
		await _frames(6)
		if get_window().size != v:
			print("window is ", get_window().size)
		Net.leave()
		Net.rejoin = {}
		m._online_open = false
		m.show_main()
		await _snap("home")
		await get_tree().create_timer(3.0).timeout
		await _snap("home-3s")                         # (the same page 3 s on: what moves in the room)
		UiKit.save_last_play("ai")
		for a in [["play-home", m.show_main, "", ""], ["play-profile", m.show_profile, "", ""], ["play-armies", func(): m.show_armies("vex", m.show_main), "", ""],
				["play-online", m.show_main, "", "online"], ["play-off", m.show_main, "No connection", ""]]:
			if not only.is_empty() and not a[0] in only:
				continue
			a[1].call()
			await _frames(20)
			PlayPick.test_why = a[2]
			PlayPick.toggle(m)
			m._play_pick.step = a[3]
			m._play_pick._draw_all()
			await _frames(20)
			await _snap(a[0])
			PlayPick.drop(m)
		m.show_main()
		await _frames(6)                               # (the resize's own redraw of HOME first)
		m.faction = "vex"                              # PLAY VS AI: the same lobby, no room
		if FileAccess.file_exists("res://maps4/Y-06-strait-2.json"):
			m.map_path = "res://maps4/Y-06-strait-2.json"
		for a in [["solo", "ember", ""], ["solo-random", "random", ""], ["solo-choose", "ember", "choose"], ["solo-ai", "ember", "seat:B"], ["solo-rules", "ember", "rules"]]:
			m.rival_picks["B"] = a[1]
			m._lobby_sheet = a[2]
			m.show_setup()
			await _snap(a[0])
		m._lobby_sheet = ""
		m.show_setup()
		await _edge_tap()
		m._lobby_sheet = ""
		_room(2, false)
		m._lobby_sheet = ""
		m.show_lobby()
		await _snap("lobby-guest")
		m._lobby_sheet = "choose"
		m.show_lobby()
		await _snap("lobby-choose")
		m._lobby_sheet = "rules"
		_room(2, true)
		m.show_lobby()
		await _snap("lobby-rules")
		m._lobby_sheet = ""
		m.show_lobby()
		await _snap("lobby-host")
		m._open_maps()
		await _snap("maps-room")
		m._cancel_pick()
		_room(2, true)
		Net.roster.erase(3)
		m.show_lobby()
		await _snap("lobby-host-empty")
		for f in ["null", "bloom", "ember", "solar"]:
			_room(2, false)
			Net.roster[2]["faction"] = f
			m._lobby_sheet = "choose"
			m.show_lobby()
			await _snap("lobby-choose-" + f)
		m._lobby_sheet = ""
		Net.leave()
		for p in [["armies", func(): m.show_armies("vex", m.show_main)], ["armies-aegis", func(): m.show_armies("solar", m.show_main)], ["armies-bloom", func(): m.show_armies("bloom", m.show_main)], ["armies-ember", func(): m.show_armies("ember", m.show_main)], ["armies-pink", func(): m.show_armies("null", m.show_main)], ["armies-null", func(): m.faction = "null"; m.show_armies("vex", m.show_main)], ["armies-lobby", func(): m.show_armies("vex", m.show_factions)], ["army-pick", m.show_factions], ["profile", m.show_profile], ["guide", m.show_help], ["settings", m.show_settings], ["maps", m._open_maps], ["challenges", m.show_challenges], ["leaderboard", m.show_board_demo], ["history", m.show_history_demo], ["account", m.show_account], ["join", m.show_join_demo]]:
			p[1].call()
			await _snap(p[0])
		m._join_open = false
		var own: String = m.faction                    # the light of the chosen keys: every page in every army's colour
		for f in ["vex", "null", "bloom", "ember", "solar"]:
			m.faction = f
			for p in [["home", m.show_main], ["armies", func(): m.show_armies(f, m.show_main)], ["profile", m.show_profile], ["maps", m._open_maps], ["settings", m.show_settings], ["join", m.show_join_demo], ["guide", m.show_help]]:
				p[1].call()
				await _snap("lit-%s-%s" % [p[0], f])
			m._join_open = false
		m.faction = own
	print("menu_scenes_shots: ", "PASS" if bad == 0 else "%d FAILED" % bad)
	get_tree().quit(1 if bad > 0 else 0)
