extends Node
## THE LIVING UNITS' MOODS (HomeUnit), a strip per unit over time; windowed off-screen. Flags: --out=<png> --mood=win [--dir=<stand-ins>] [--times=..] [--tint]
func _ready() -> void:
	var a := {"out": "user://moods.png", "mood": "win", "dir": "", "times": "0.1,0.31,0.62,0.93,1.24,1.6", "tint": "1"}
	for q in OS.get_cmdline_user_args():
		var s := q.trim_prefix("--").split("=", true, 1)
		if s.size() == 2 and a.has(s[0]):
			a[s[0]] = s[1]
	HomeUnit.pose_dir = a["dir"]
	var times := Array(str(a["times"]).split(",")).map(func(t): return float(t))
	var fs := ["vex", "null", "bloom", "ember", "solar"]
	var cell := Vector2(270, 230)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(cell * Vector2(times.size(), fs.size()))
	RenderingServer.set_default_clear_color(Color("28323a"))
	seed(4)
	for j in range(fs.size()):
		for i in range(times.size()):
			var u := HomeUnit.new()
			add_child(u)
			u.set_process(false)
			u.setup(fs[j], Rules.HUES.values()[j + 2] if a["tint"] == "1" and i % 2 == 1 else Rules.FACTIONS[fs[j]][1], null, a["mood"] == "versus" and i % 2 == 1)
			u.stand(cell * Vector2(i + 0.5, j + 0.9), 0.26)
			if a["mood"] == "chosen":
				u.chosen()
			else:
				u.act(a["mood"])
			var t := 0.0
			while t < times[i]:
				u.advance(1.0 / 30.0)
				t += 1.0 / 30.0
			u.queue_redraw()
	for i in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a["out"])
	get_tree().quit()
