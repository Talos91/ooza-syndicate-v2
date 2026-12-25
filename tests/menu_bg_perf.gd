extends Node
## The moving rooms (menu_room.gd): the first and second show_main() in ms (the first loads the room's pictures), the texture memory of each page,
## and the idle frame time with the room moving vs hidden. Windowed only (off-screen, silent):
##   Godot --path . --resolution 1624x750 --audio-driver Dummy --position -6000,-6000 res://tests/menu_bg_perf.tscn -- --mobile --pt-height=375 --no-notice --no-account --no-telemetry
var m


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _measure(frames: int) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var worst := 0
	var last := t0
	for i in range(frames):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
	var total := Time.get_ticks_usec() - t0
	return {"avg_ms": total / 1000.0 / frames, "fps": frames * 1e6 / total, "worst_ms": worst / 1000.0,
			"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0}


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	var t0 := Time.get_ticks_usec()
	get_tree().root.add_child.call_deferred(main)
	await _frames(40)
	m = main.menu_layer
	print("menu up after ~40 frames, wall %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	m.show_armies()
	await _frames(5)
	var t1 := Time.get_ticks_usec()
	m.show_main()                       # the painting's first load happens here (webp -> texture)
	var first := (Time.get_ticks_usec() - t1) / 1000.0
	await _frames(30)
	var t2 := Time.get_ticks_usec()
	m.show_main()
	var again := (Time.get_ticks_usec() - t2) / 1000.0
	print("show_main first %.1f ms, again %.1f ms" % [first, again])
	await _frames(60)
	print("HOME moving: ", await _measure(600), "  textures %.1f MB" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0))
	m.scene.visible = false
	await _frames(30)
	print("HOME, no room: ", await _measure(600))
	for p in [["pages", m.show_armies], ["army pick", m.show_factions], ["home again", m.show_main]]:
		p[1].call()
		await _frames(30)
		if p[0] == "army pick":
			print("five units: ", await _measure(300))
		print("%s: textures %.1f MB" % [p[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
	get_tree().quit()
