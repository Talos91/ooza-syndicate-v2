extends "res://tests/dynamo_shot.gd"
## THE LASER'S CHARGE (Dynamo) in a real match on Y-07: every machine a laser, shot while charging and ready (the state is held by hand), then under a real attack: the match's own clock fires it, and its light is written down beside the clock.
##   --fixed-fps 30 -s res://tests/dynamo_laser_shot.gd -- --no-telemetry --no-account --mobile --pt-height=390 map=Y-07 shots=<dir> tag=<name> pairs=vex-ember
func _hold(ids: Array, cd: float, burst: float, frames: int) -> void:
	for i in range(frames):
		for id in ids:
			m.sim.nodes[id]["cannon_cd"] = cd
			m.sim.nodes[id]["cannon_burst"] = burst
		await process_frame
func _run() -> void:
	root.size = Vector2i(2532, 1170)
	await _frames(3)
	var p: PackedStringArray = _arg("pairs", "vex-ember").split("-")
	await _match(p[0], p[1])
	var a: Vector3 = m.sim.nodes[m.sim.homes["A"]]["pos"]
	var b: Vector3 = m.sim.nodes[m.sim.homes["B"]]["pos"]
	var ids := []
	for n in _vats():
		n["owner"] = "A" if ((n["pos"] as Vector3).distance_to(a) < (n["pos"] as Vector3).distance_to(b)) != (_arg("swap", "") != "") else "B"
		n["structure"] = "laser"
		n["tier"] = 1
		n["units"] = 40.0
		n["cannon_target"] = (n["pos"] as Vector3) + Vector3(7.5 if n["owner"] == "A" else -7.5, 0, 3.5)
		Sim._sync_legacy(n)
		ids.append(int(n["id"]))
	await _hold(ids, 1.3, 0.0, 75)
	for id in ids: MapBuilder.apply_owner(m.vis[id]["parts"], m.sim.nodes[id]["owner"])
	var shows := {}
	for id in ids:
		if not shows.has(m.sim.nodes[id]["owner"]): shows[m.sim.nodes[id]["owner"]] = id
	for st in [["charging", 1.05, 0.0, 30], ["ready", 0.0, 0.0, 30]]:
		await _hold(ids, st[1], st[2], st[3])
		_whole(st[0])
		for own in shows:
			_keep = [ids, st[1], st[2]]
			await _near(m.vis[shows[own]]["vat_node"], "%s-near-%s" % [st[0], own], 45.0, 13.0, 3.2, 0.0)
			_keep = []
	# the real thing: every laser is attacked over each of its bridges, the match's own clock runs it, the light is written down
	for e in m.sim.edges:
		for w in [[e["a"], e["b"]], [e["b"], e["a"]]]:
			if m.sim.nodes[w[0]]["structure"] != "laser" or m.sim.nodes[w[1]]["structure"] == "laser":
				continue
			m.sim.nodes[w[1]]["owner"] = "B" if m.sim.nodes[w[0]]["owner"] == "A" else "A"
			m.sim.nodes[w[1]]["units"] = 90.0
			m.sim.send(w[1], w[0], 1.0)
	var hot := -1
	for i in range(700):
		await process_frame
		if hot < 0:
			for id in ids:
				if float(m.sim.nodes[id]["cannon_burst"]) > 0.0 and m.sim.nodes[id]["owner"] == ("B" if _arg("swap", "") != "" else "A"): hot = id
			if hot < 0: continue
			print("FIRES ", hot, " after ", i, " frames")
			_log_from = i
		var n: Dictionary = m.sim.nodes[hot]
		var mi: MeshInstance3D = Slots3.art(m.vis[hot]["vat_node"]).get_meta("pool")
		if (i - _log_from) % 9 == 0:
			print("STATE burst %.2f recharge %.2f -> light, flash, pool %s" % [n["cannon_burst"], n["cannon_cd"], mi.get_meta("charge")])
		if i - _log_from == 8: _whole("firing")
		for id in ids:                                    # both players' lasers, each from the match camera's own place: the flash must stand on the crystal
			var own: String = m.sim.nodes[id]["owner"]
			if float(m.sim.nodes[id]["cannon_burst"]) > 0.0 and not _shot.has(own):
				_shot[own] = int(_shot.get(own, 0)) + 1
				var fx := [m.combat]
				var at: Vector3 = Family.crystal(m.vis[id]["vat_node"]).global_position
				if not fx.is_empty(): print("BEAM ", own, " laser ", id, " starts ", (fx[0]._emitter(m.sim.nodes[id]) as Vector3).distance_to(at), " m from the crystal's middle, on the screen ", (m.cam as Camera3D).unproject_position(fx[0]._emitter(m.sim.nodes[id])).distance_to((m.cam as Camera3D).unproject_position(at)), " px")
				for k in range(8): await process_frame
				await _from_match(at, "firing-match-" + own)
		if i - _log_from == 12: await _near(m.vis[hot]["vat_node"], "firing-near-" + str(m.sim.nodes[hot]["owner"]), 45.0, 13.0, 3.2, 0.0)
		if i - _log_from > 170: break
	print("SHOTS DONE")
	quit()
var _log_from := 0
var _shot := {}
func _from_match(at: Vector3, name: String) -> void:
	var vp := SubViewport.new()
	vp.world_3d = root.find_world_3d()
	vp.size = Vector2i(1500, 1500)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.global_position = (m.cam as Camera3D).global_position
	cam.look_at(at - Vector3(0, 1.5, 0))
	cam.fov = rad_to_deg(2.0 * atan(6.5 / cam.global_position.distance_to(at)))
	cam.make_current()
	await process_frame
	RenderingServer.force_draw(false)
	vp.get_texture().get_image().save_png("%s/%s-%s.png" % [_arg("shots", ""), _arg("tag", "x"), name])
	vp.queue_free()
func _whole(name: String) -> void:
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("%s/%s-%s.png" % [_arg("shots", ""), _arg("tag", "x"), name])
	print("LOAD ", name, " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
var _keep := []
func _process(_dt: float) -> bool:
	if not _keep.is_empty():
		for id in _keep[0]:
			m.sim.nodes[id]["cannon_cd"] = _keep[1]
			m.sim.nodes[id]["cannon_burst"] = _keep[2]
	return false
