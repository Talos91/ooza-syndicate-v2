extends SceneTree
## The skill cards of Snip and Tremor (ARMIES > SKILLS and the detail sheet). Windowed: only through Tools/Godot/hd.ps1.
##   -s tests/bridge_skills_cards.gd -- --mobile --pt-height=390 out=<dir>


func _initialize() -> void:
	_run.call_deferred()


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _run() -> void:
	var out := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	root.size = Vector2i(2026, 936)
	change_scene_to_file("res://main.tscn")
	var menu: Node = null
	while menu == null and Time.get_ticks_msec() < 70000:
		await _wait(0.5)
		if current_scene and current_scene.get("menu_layer") != null:
			menu = current_scene.menu_layer
	await _wait(3.0)
	menu.show_skills("map")
	await _wait(2.0)
	for id in ["", "sever", "quake"]:
		if id != "":
			menu.show_skills("map")
			await _wait(0.3)
			menu._skill_popup(id, Rect2(), "map")
			await _wait(1.0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/card-%s.png" % [out, {"": "list", "sever": "snip", "quake": "tremor"}[id]])
		printerr("SAVED ", id)
	quit()
