extends "res://tests/dynamo_shot.gd"
## THE GOO CANNON (Dynamo) in a real match on a map with a launcher relay: T1, T2, T3 aimed, loading and at the throw; whole pictures and close by. Windowed, only through hd.ps1:
##   --fixed-fps 30 -s res://tests/dynamo_cannon_shot.gd -- --no-telemetry --no-account --mobile --pt-height=390 map=G-08 shots=<dir> tag=<name> pairs=vex-ember [--vats=today]
func _run() -> void:
	root.size = Vector2i(2532, 1170)
	await _frames(3)
	var p: PackedStringArray = _arg("pairs", "vex-ember").split("-")
	await _match(p[0], p[1])
	var ids: Array = m.sim.nodes.filter(func(n): return str(n["relay"]) == "launcher").map(func(n): return int(n["id"]))
	print("CANNONS ", ids)
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		if (g as Node3D).is_visible_in_tree():
			var bb: AABB = (g as Node3D).global_transform * (g as GeometryInstance3D).get_aabb()
			if Vector2(bb.get_center().x - m.sim.nodes[ids[0]]["pos"].x, bb.get_center().z - m.sim.nodes[ids[0]]["pos"].z).length() < 3.0 and bb.size.x < 14.0:
				print("NEAR ", root.get_path_to(g), " ", bb.size.snappedf(0.1), " y ", snappedf(bb.position.y - m.sim.nodes[ids[0]]["pos"].y, 0.01))
	for tier in [1, 2, 3]:
		for i in range(ids.size()):
			var n: Dictionary = m.sim.nodes[ids[i]]
			n["owner"] = ["A", "B"][i % 2]
			n["tier"] = tier
			n["units"] = 40.0
			Sim._sync_legacy(n)
		await _frames(70)
		for id in ids:
			MapBuilder.apply_owner(m.vis[id]["parts"], m.sim.nodes[id]["owner"])
		await _frames(3)
		var n0: Dictionary = m.sim.nodes[ids[0]]
		var v: Node3D = null
		for part in m.vis[ids[0]]["parts"]:
			if is_instance_valid(part) and String(part.name).begins_with("Relay_Cannon_v4"): v = part
		print("TIER ", tier, " ", v.name if v else "none", " ", Family.machine_of(Slots3.art(v)) if v else "", " at ", (m.cam as Camera3D).unproject_position(n0["pos"]).round())
		await _whole("T%d" % tier)
		await _near(v, "near-T%d" % tier, 45.0, 14.0, 3.4, 0.0)
		if tier < 3: continue
		await _near(v, "top-T3", 89.9, 14.0, 0.0, 0.0)
		m.sim.fire_relay(ids[0])
		m.sim.step(0.05)
		n0["relay_t"] = 60.0
		n0["relay_move"] = 60.0
		n0["load"] = {"A": {"units": Sim.launcher_load(n0) * 0.9, "faction": p[0]}}
		await _frames(40)
		await _whole("T3-loading")
		await _near(v, "loading-T3", 45.0, 14.0, 3.4, 0.0)
		n0["relay_t"] = 0.01
		await _frames(5)
		await _near(v, "throw-T3", 45.0, 14.0, 3.4, 0.0)
		await _frames(12)
		await _whole("T3-salvo")
	print("SHOTS DONE")
	quit()
func _whole(name: String) -> void:
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("%s/%s-%s.png" % [_arg("shots", ""), _arg("tag", "x"), name])
	print("LOAD ", name, " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
