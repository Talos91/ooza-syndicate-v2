extends Node
## Windowed: the VERSUS card in Astra's room, from a room's lobby data (tests/versus_lobby_shot) and as the offline card, at several sizes.
##   Godot --path . --position -6000,-6000 res://tests/versus_room_shots.tscn -- --out=<folder> [--old]
const CASES := [["a_vex_ember", 2532, 1170, "vex", "ember", "green", "orange"], ["b_null_bloom", 2532, 1170, "null", "bloom", "purple", "cyan"],
		["c_solar_solar", 844, 390, "solar", "solar", "gold", "red"], ["d_667", 1334, 750, "ember", "vex", "rose", "blue"],
		["e_tablet", 2048, 1536, "bloom", "null", "cyan", "gold"], ["f_wide", 2640, 1080, "vex", "null", "blue", "rose"]]


func _ready() -> void:
	var out := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6) + "/"
	VersusRoom.forced = not "--old" in OS.get_cmdline_user_args()
	var bad := 0
	for c in CASES:
		get_window().size = Vector2i(c[1], c[2])
		await get_tree().process_frame
		Net.hosting = true
		Net.mode = "1v1"
		Net.room_code = "K7QX"
		Net.map_path = "res://maps4/Y-06-strait-2.json"
		Net.roster = {1: {"faction": c[3], "slot": 0, "colour": c[5], "name": "DANIELE"}, 2: {"faction": c[4], "slot": 1, "colour": c[6], "name": "MAX"}}
		VersusScreen.hold_lobby(get_tree().root)
		for i in range(70):
			await get_tree().process_frame
		var card := get_tree().root.get_node_or_null(LaunchCard.NAME)
		if card == null or (VersusRoom.forced and card.content.get_node_or_null("VersusRoom") == null):
			bad += 1
			print("NO CARD ", c[0])
			continue
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.save_png(out + c[0] + ".png")
		print("SHOT ", c[0], " ", im.get_size())
		card.queue_free()
		VersusScreen._lobby_card = null
		await get_tree().process_frame
		await get_tree().process_frame
	print("VERSUS ROOM SHOTS ", "OK" if bad == 0 else "FAIL %d" % bad)
	get_tree().quit(bad)
