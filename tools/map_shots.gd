extends SceneTree
## The map pictures of the menus (picker, lobby, HOME's map key, VERSUS, guide): assets/maps4/thumbs/<id>-shot.webp, MapPool.thumb().
## The real match at its start: today's look, no HUD, no units under way, both homes white (no army's and no player's colour), the same
## camera distance and light for every map, the whole map centred. Re-run it after a map or a look changes:
##
##   Godot --path . --resolution 1948x900 -s res://tools/map_shots.gd -- --no-telemetry --no-account --no-notice [maps=Y-06,Z-01] [out=<dir>] [size=974x450]
##
## maps= : the ids (default: every map the picker offers, MapPool.POOL3); out= : another folder (a trial), default the game's own.
## It needs a window (not --headless). Then `--headless --import` takes the new pictures in. A new map's .import is written here (lossy 0.82).
## 974 x 450: the largest place that shows a picture (the guide, 258 pt wide, 150 high) on a phone at 3 px per pt. Shot at twice that, then reduced.
const DIR := "res://assets/maps4/thumbs/"
const MARGIN := 0.045                              # free edge round the map, share of the picture's height
const HOME := Color(0.93, 0.95, 1.0)               # both homes: white
const Q := 0.82
const IMPORT := "[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\ncompress/mode=1\ncompress/lossy_quality=0.82\nmipmaps/generate=false\n"


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _initialize() -> void:
	_run.call_deferred()


func _white() -> void:
	## with every part the match adds, and before every frame: it sets the seats' colours as it starts, then builds with them
	for s in Rules.seat_colors:
		Rules.seat_colors[s] = HOME


func _run() -> void:
	var wh := _arg("size", "974x450").split("x")
	var size := Vector2i(int(wh[0]), int(wh[1]))
	var out := _arg("out", ProjectSettings.globalize_path(DIR)).trim_suffix("/") + "/"
	root.size = size * 2
	process_frame.connect(_white)
	node_added.connect(func(_n: Node) -> void: _white())
	for i in range(3):
		await process_frame
	var codes: Array = MapPool.POOL3.duplicate() if _arg("maps", "") == "" else Array(_arg("maps", "").split(","))
	var total := 0
	for code in codes:
		var path := ""
		for f in DirAccess.get_files_at("res://maps4/"):
			if f.begins_with(str(code) + "-") and f.ends_with(".json"):
				path = "res://maps4/" + f
		if path == "":
			print("MISSING ", code)
			continue
		var vis := root.get_visible_rect().size
		var m := MARGIN * vis.y
		Board3.test_pit = Rect2(Vector2(m, m), vis - Vector2(m, m) * 2.0)
		load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "vex", "mode": "1v1", "map": path}
		change_scene_to_file("res://main.tscn")
		await process_frame
		await process_frame
		var g: Node = current_scene
		while g.get("started") != true:
			await process_frame
		g.ais.clear()                                  # nobody plays
		var start := {}                                # the garrisons of the first moment, held while the screens' start-up faces play
		for n in g.sim.nodes:
			start[n["id"]] = n["units"]
		while g.sim.time < 4.0:
			await process_frame
			for n in g.sim.nodes:
				n["units"] = start[n["id"]]
		for c in root.find_children("*", "CanvasLayer", true, false):
			if (c as CanvasLayer).layer > RenderScale.LAYER:   # (the board itself is drawn on RenderScale's layer, the sky behind it)
				c.visible = false
		for l in g.find_children("*", "Label3D", true, false):   # the board's text tags
			if not str(l.get_path()).contains("Vat"):
				l.visible = false
		if RenderScale.current != null:                # every pixel drawn, never the phone's reduced 3D
			RenderScale.current.scale = 1.0
			RenderScale.sync()
		g.paused = true
		g._fit_camera()
		for i in range(40):                            # the lights and the goo settle
			await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		var file: String = out + str(code) + "-shot.webp"
		im.save_webp(file, true, Q)
		if not FileAccess.file_exists(file + ".import") and _arg("out", "") == "":
			FileAccess.open(file + ".import", FileAccess.WRITE).store_string(IMPORT)
		var bytes := FileAccess.open(file, FileAccess.READ).get_length()
		total += bytes
		var r: Rect2 = Board3.view_rect(g)
		print("SHOT %s  %d B  camera %.2f m  map %.0f x %.0f %% of the picture, margins l %.0f r %.0f t %.0f b %.0f" % [code, bytes, g.cam_dist,
				100.0 * r.size.x / vis.x, 100.0 * r.size.y / vis.y, r.position.x, vis.x - r.end.x, r.position.y, vis.y - r.end.y])
	print("MAP SHOTS DONE %d maps, %d B" % [codes.size(), total])
	quit()
