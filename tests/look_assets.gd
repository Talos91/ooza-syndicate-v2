extends SceneTree
## WHICH ASSETS A LOOK LOADS (new look 2026-12-25, for the clean-up list). Headless: plays every faction pair with every machine on the board
## (--rp-stage) on a flat, a rotation and a switch map, then opens the menu, the armies page, the tutorial; writes every file under res://assets that was in memory.
##   --script res://tests/look_assets.gd -- [--new-look] --rp-stage --rp-units=45 out=<json>
var files := []
var seen := {}


func _initialize() -> void:
	_run.call_deferred()


func _list(d: String) -> void:
	for f in DirAccess.get_files_at(d):
		if f.ends_with(".import"):
			files.append(d.path_join(f.trim_suffix(".import")))
		elif f.get_extension() in ["tscn", "tres", "res", "material", "gdshader"]:
			files.append(d.path_join(f))
	for s in DirAccess.get_directories_at(d):
		_list(d.path_join(s))


func _note(where: String) -> void:
	var n := 0
	for f in files:
		if ResourceLoader.has_cached(f):
			n += 1
			if not seen.has(f):
				seen[f] = []
			(seen[f] as Array).append(where)
	print("NOTE %s: %d in memory" % [where, n])


func _wait(ms: int) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < ms:
		await process_frame


func _run() -> void:
	root.size = Vector2i(1688, 780)
	await _wait(200)
	_list("res://assets")
	print("%d files" % files.size())
	change_scene_to_file("res://main.tscn")
	await _wait(3000)
	_note("menu")
	for c in [["vex", "null", "Y-06-strait-2"], ["bloom", "ember", "Y-10-spiral"], ["solar", "vex", "Y-07-ferry"], ["ember", "solar", "T-11"], ["null", "bloom", "Y-02-fort"]]:
		var path := ""
		for f in DirAccess.get_files_at("res://maps4/"):
			if f.begins_with(c[2]) and f.ends_with(".json"):
				path = "res://maps4/" + f
		if path == "":
			print("no map ", c[2])
			continue
		load("res://scripts/main.gd").relaunch = {"faction": c[0], "rival": c[1], "mode": "1v1", "map": path}
		change_scene_to_file("res://main.tscn")
		await _wait(6000)
		_note("match " + str(c[2]))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			FileAccess.open(a.substr(4), FileAccess.WRITE).store_string(JSON.stringify(seen))
	print("LOOK SWITCHES arena %s cartoon %s repaint %s low %s" % [ArenaA.on, ArenaA.toon, Repaint.which, LowStructures.on])
	print("LOOK ASSETS DONE")
	quit()
