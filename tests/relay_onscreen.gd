extends SceneTree
## IS EVERY RELAY BUTTON INSIDE THE SCREEN (new look 2026-12-25). Real start camera, 844 x 390 and wider / squarer phones: how far the pad's painted disc
## and its low edge stay from the screen's edges, in points (minus = cut off).   --script res://tests/relay_onscreen.gd -- [--new-look] [maps=Y-06] [sizes=844x390,812x375]


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _run() -> void:
	await _frames(3)
	var bad := 0
	for size: String in _arg("sizes", "844x390").split(","):
		var pt := Vector2(float(size.get_slice("x", 0)), float(size.get_slice("x", 1)))
		root.size = Vector2i(pt * 2.0)
		await _frames(3)
		for c in (Array(_arg("maps", "").split(",")) if _arg("maps", "") != "" else Array(MapPool.POOL3)):
			for f in DirAccess.get_files_at("res://maps4/"):
				if not (f.begins_with(str(c) + "-") and f.ends_with(".json")):
					continue
				load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": "res://maps4/" + f}
				change_scene_to_file("res://main.tscn")
				await _frames(60)
				var m: Node = current_scene
				var cam: Camera3D = m.cam
				var k := pt.y / float(cam.get_viewport().get_visible_rect().size.y)
				for n in m.sim.nodes:
					var b = m.vis[n["id"]].get("relay_button")
					if not b is Dictionary:
						continue
					var p: Vector3 = b["tap"]
					var box := Rect2(cam.unproject_position(p), Vector2.ZERO)
					for q in range(32):
						for y: float in [0.0, -0.6]:
							box = box.expand(cam.unproject_position(p + Vector3(cos(TAU * q / 32.0) * Rules.RELAY_PAD_R, y, sin(TAU * q / 32.0) * Rules.RELAY_PAD_R)))
					var vr := cam.get_viewport().get_visible_rect().size
					var edge := minf(minf(box.position.x, box.position.y), minf(vr.x - box.end.x, vr.y - box.end.y)) * k
					bad += 0 if edge >= 0.0 else 1
					print("%s %s %s node %d %s: %.1f pt inside, pad %.0f x %.0f pt, at z %.1f (node %.1f), heading %.0f of gap %.0f, cam %s fov %.1f pitch %.1f pad y %.2f off %.2f/%.2f proj %d" % ["ok  " if edge >= 0.0 else "FAIL", size, c, n["id"], n["relay"],
							edge, box.size.x * k, box.size.y * k, p.z, n["pos"].z, rad_to_deg(atan2(b["dir"].z, b["dir"].x)), b["gap"], cam.global_position.snapped(Vector3.ONE * 0.1), cam.fov, rad_to_deg(cam.global_rotation.x), p.y, cam.h_offset, cam.v_offset, cam.projection])
	print("RELAY ONSCREEN DONE, %d bad" % bad)
	quit(0 if bad == 0 else 1)
