extends Node
## LOBBY FIXES (0.31.21) before / after pictures: the room's lobby (creator and guest), PLAY VS AI's setup, and Daniele's
## path ARMY > the nav's ARMIES > SKILLS, then the nav's HOME (before: HOME with RECONNECT; after: back in the lobby).
## Rooms are faked locally (a stub transport): the layout only, no network. Windowed only, on a hidden desktop:
##   Godot --path . --resolution 1624x750 --audio-driver Dummy res://tests/lobby_fix_shots.tscn -- --mobile --pt-height=375 \
##     --no-notice --no-account --no-telemetry --out=<dir>

class FakeBridge:
	extends RefCounted
	func start(_host, _code) -> void: pass
	func start_with(_host, _reg) -> void: pass
	func send(_remote, _data) -> bool: return true
	func close() -> void: pass
	func closePeer(_remote) -> void: pass
	func poll() -> String: return "[]"

var main: Node
var out := "user://"
var m


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(main)
	_run()


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func shot(name: String) -> void:
	await _frames(30)                                  # past the page fade + rise
	await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [out, name]
	get_viewport().get_texture().get_image().save_png(path)
	print("screenshot ", path)


func _room(owner: bool) -> void:
	Net.leave()
	Net.bridge = FakeBridge.new()
	Net.no_reload = true
	Net.hosting = false
	Net.connected = true
	Net.room_code = "K7QD"
	Net.remote_host = "host"
	Net.assigned_id = 2
	Net.room_owner = 2 if owner else 3
	Net.mode = "1v1"
	var pool: Array = Net.maps_for("1v1")
	Net.map_path = str(pool[0]) if not pool.is_empty() else ""
	Net.roster = {2: {"faction": "vex", "slot": 0, "colour": "", "loadout": {}, "cosmetic": {}, "name": "DANIELE"},
			3: {"faction": "bloom", "slot": 1, "colour": "", "loadout": {}, "cosmetic": {}, "name": "MIRA"}}
	Net.chat_history = [{"id": 1, "pid": 3, "who": "MIRA", "seat": "B", "text": "gl hf"}]
	Net.rejoin = {"code": "K7QD", "token": "t", "faction": "vex"}
	m.faction = "vex"
	m.show_lobby()


func _run() -> void:
	await _frames(40)
	m = main.menu_layer
	m.show_setup()
	await shot("01-vs-ai-setup")
	_room(true)
	await shot("02-room-creator-lobby")
	_room(false)
	await shot("03-room-guest-lobby")
	m._pick(m.show_factions)                          # lobby ARMY
	await shot("04-guest-army-pick")
	m._on_tab("armies")                                # the nav's ARMIES (the skills page)
	await shot("05-guest-armies-skills")
	m._on_tab("home")                                  # the nav's HOME
	await shot("06-guest-armies-then-home")
	get_tree().quit()
