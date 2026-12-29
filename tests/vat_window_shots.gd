extends "res://tests/menu_scenes_shots.gd"
## The ARMIES vat window for the eye: every army on the page, then a clip of one of them.
##   Godot --path . res://tests/vat_window_shots.tscn -- --no-notice --no-account --mobile --out=<dir> [--tag=2532] [--clip=vex:75]
func _ready() -> void:
	var tag := "2532"
	var clip := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--tag="):
			tag = a.substr(6)
		elif a.begins_with("--clip="):
			clip = a.substr(7)
	ArmyPresets.path = "user://vat_window_armies.cfg"
	UiKit.test_insets = Vector4.ZERO
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(40)
	m = main.menu_layer
	m.mobile = true
	if clip == "":
		for f in Rules.FACTIONS:
			if not f in m.FACTIONS:
				continue
			m._picked = ""
			m.show_armies(f, m.show_main)
			await _frames(70)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/armies-%s-%s.png" % [out, "aegis" if f == "solar" else f, tag])
	else:
		m.show_armies(clip.get_slice(":", 0), m.show_main)
		await _frames(60)
		for i in range(int(clip.get_slice(":", 1))):
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.get_region(Rect2i(0, 150, 680, 850)).save_png("%s/clip-%03d.png" % [out, i])
			await get_tree().process_frame
	get_tree().quit()
