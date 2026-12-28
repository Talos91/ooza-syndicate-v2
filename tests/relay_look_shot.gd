extends "res://tests/dynamo_shot.gd"
## RELAYS in a real match: one relay fired by the match's own clock, shot ready, in its warning, moving (5 frames) and recharging; whole pictures at the match's camera and the relay close by. Windowed, only through hd.ps1:
##   --fixed-fps 30 -s res://tests/relay_look_shot.gd -- --no-telemetry --no-account --mobile --pt-height=390 map=Y-07 kind=switch shots=<dir> tag=<name> [wide=34]
func _spot(at: Vector3, name: String, wide: float) -> void:
	var vp := SubViewport.new()
	vp.world_3d = root.find_world_3d()
	vp.size = Vector2i(1900, 1400)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = wide
	vp.add_child(cam)
	cam.global_basis = Basis(Vector3.RIGHT, -deg_to_rad(50.0))
	cam.global_position = at + cam.global_basis.z * 60.0
	cam.make_current()
	cam.force_update_transform()
	RenderingServer.force_draw(false)
	vp.get_texture().get_image().save_png("%s/%s-%s.png" % [_arg("shots", ""), _arg("tag", "x"), name])
	vp.queue_free()
func _whole(name: String) -> void:
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("%s/%s-%s.png" % [_arg("shots", ""), _arg("tag", "x"), name])
	print("LOAD ", name, " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func _run() -> void:
	root.size = Vector2i(2532, 1170)
	await _frames(3)
	await _match("vex", "ember")
	var kind := _arg("kind", "switch")
	var l: Array = m.sim.nodes.filter(func(n): return str(n["relay"]) == kind)
	if l.is_empty():
		print("NO RELAY ", kind, " ", m.sim.nodes.map(func(n): return n["relay"]))
		quit()
		return
	var n: Dictionary = l[-1]
	n["owner"] = "A"
	n["units"] = 40.0
	await _frames(150)                                     # (the opening ring is over)
	for q in m.sim.nodes: MapBuilder.apply_owner(m.vis[q["id"]]["parts"], q["owner"])
	await _frames(5)
	var at: Vector3 = n["pos"]
	var wide := float(_arg("wide", "34"))
	var ids := []
	for i in m.sim.edge_controller:
		if int(m.sim.edge_controller[i]) == int(n["id"]): ids.append(i)
	print("RELAY ", n["id"], " ", kind, " at ", at, " bridges ", ids, " states ", n.get("relay_states"), " screen ", (m.cam as Camera3D).unproject_position(at).round(), " parts ", (m.vis[n["id"]]["parts"] as Array).map(func(p): return str(p.name) if is_instance_valid(p) else "-"))
	_whole("ready")
	_spot(at, "ready-near", wide)
	print("FIRE ", m.sim.fire_relay(int(n["id"])))
	var last := ""
	for i in range(30 * 32):
		var st := "%s t %.2f move %.2f cd %.2f index %s" % [n.get("relay_phase", "?"), float(n.get("relay_t", 0.0)), float(n.get("relay_move", 0.0)), float(n.get("relay_cd", n.get("relay_cooldown", 0.0))), n["relay_index"]]
		if i % 15 == 0: print("F%d " % i, st)
		if i in [6, 14, 24, 32, 38, 44, 52, 60, 75, 120, 200]:
			_spot(at, "f%03d" % i, wide)
		if i in [20, 40, 120]: _whole("w%03d" % i)
		if i > 260: break
		await process_frame
	print("SHOTS DONE")
	quit()
