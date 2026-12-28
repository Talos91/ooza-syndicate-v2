extends "res://tests/vat_tiers_shot.gd"
## THE DYNAMO VAT T4 (trial) in a real match: whole picture at the match's camera, and the same vat close by, from above, closed and open. Windowed, only through hd.ps1:
##   --fixed-fps 30 -s res://tests/dynamo_shot.gd -- --no-telemetry --no-account --mobile --pt-height=390 map=Y-07 shots=<dir> tag=<name> pairs=ember-null,vex-ember [--vats=today]
func _near(vn: Node3D, name: String, pitch: float, wide: float, up: float, open: float, side := 0.0) -> void:
	var vp := SubViewport.new()
	vp.world_3d = root.find_world_3d()
	vp.size = Vector2i(1500, 1500)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = wide
	vp.add_child(cam)
	var art := Slots3.art(vn)
	var yaw := art.global_basis.get_euler().y
	cam.global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -deg_to_rad(pitch))
	cam.global_position = art.global_transform * Vector3(side, up, 0) + cam.global_basis.z * 40.0
	cam.make_current()
	for i in range(4):
		for t in range(Family.mouths(vn)): Family.open_iris(vn, t, open)
		await process_frame
	for t in range(Family.mouths(vn)): Family.open_iris(vn, t, open)
	RenderingServer.force_draw(false)
	vp.get_texture().get_image().save_png("%s/%s-%s.png" % [_arg("shots", ""), _arg("tag", "x"), name])
	for t in range(Family.mouths(vn)): Family.open_iris(vn, t, 0.0)
	vp.queue_free()
func _shoot(name: String, tier_of: Callable, owned: bool) -> void:
	await super(name, tier_of, owned)                     # (once to set the owners, once more with their lights on: a real capture calls apply_owner)
	for n in m.sim.nodes: MapBuilder.apply_owner(m.vis[n["id"]]["parts"], n["owner"])
	await super(name, tier_of, owned)
func _run() -> void:
	root.size = Vector2i(2532, 1170)
	await _frames(3)
	for pair in _arg("pairs", "ember-null").split(","):
		var p: PackedStringArray = pair.split("-")
		await _match(p[0], p[1])
		for n in _vats(): n["units"] = 0.0
		await _shoot(pair, func(i): return [4, 1, 4, 3, 4, 2][i % 6], true)
		print("LOAD ", pair, " draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		for hidden in [false, true]:                      # what the four T4 vats themselves cost, in one and the same picture
			for n in _vats():
				if int(n["tier"]) == 4: m.vis[n["id"]]["vat_node"].visible = not hidden
			await _frames(4)
			RenderingServer.force_draw(false)
			print("COST ", pair, " T4 hidden " if hidden else " T4 shown ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " triangles")
		for n in _vats(): m.vis[n["id"]]["vat_node"].visible = true
		for own in ["A", "B"]:
			var l := _vats().filter(func(n): return n["owner"] == own and int(n["tier"]) == 4)
			if l.is_empty(): continue
			var n: Dictionary = l[0]
			n["units"] = float(Rules.CAPS[4]) * (0.8 if own == "A" else 0.35)
			Sim._sync_legacy(n)
			await _frames(60)
			var vn: Node3D = m.vis[n["id"]]["vat_node"]
			var f: String = p[0] if own == "A" else p[1]
			print("NEAR ", f, " node ", n["id"], " ", Family.machine(vn), " ", vn.global_transform.origin)
			await _near(vn, f + "-close", 45.0, 13.0, 2.0, 0.0)
			await _near(vn, f + "-astra", 35.0, 11.0, 2.3, 0.0)                       # her angle
			await _near(vn, f + "-detail", 35.0, 5.6, 2.9, 0.0, -2.2)
			if pair == _arg("pairs", "ember-null").split(",")[0]:
				await _near(vn, f + "-open", 45.0, 13.0, 2.0, 1.0)
				await _near(vn, f + "-top", 89.9, 17.0, 0.0, 0.0)
				await _near(vn, f + "-topopen", 89.9, 17.0, 0.0, 1.0)
	print("SHOTS DONE")
	quit()
