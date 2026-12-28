extends "res://tests/dynamo_shot.gd"
## ALL NINE MACHINES (Dynamo family) in a real match on Y-07: several whole pictures at the match's camera until every machine has stood once for each player, and each one close by. Windowed, only through hd.ps1:
##   --fixed-fps 30 -s res://tests/dynamo_family_shot.gd -- --no-telemetry --no-account --mobile --pt-height=390 map=Y-07 shots=<dir> tag=<name> pairs=ember-null [near=1] [--vats=today]
const KINDS := [["vat", 1], ["vat", 2], ["vat", 3], ["vat", 4], ["machinegoon", 1], ["machinegoon", 2], ["machinegoon", 3], ["laser", 1], ["forge", 1]]
func _stage(turn: int) -> void:
	var a: Vector3 = m.sim.nodes[m.sim.homes["A"]]["pos"]
	var b: Vector3 = m.sim.nodes[m.sim.homes["B"]]["pos"]
	var at := {"A": 0, "B": 4}
	for n in _vats():
		var own := "A" if (n["pos"] as Vector3).distance_to(a) < (n["pos"] as Vector3).distance_to(b) else "B"
		var k: Array = KINDS[(int(at[own]) + turn) % KINDS.size()]
		at[own] += 1
		n["structure"] = k[0]
		n["tier"] = k[1]
		n["owner"] = own
		n["units"] = float(Rules.CAPS[k[1]]) * 0.7
		Sim._sync_legacy(n)
func _run() -> void:
	root.size = Vector2i(2532, 1170)
	await _frames(3)
	for pair in _arg("pairs", "ember-null").split(","):
		var p: PackedStringArray = pair.split("-")
		await _match(p[0], p[1])
		var seen := {}
		for turn in _arg("turns", "0,3,6").split(","):
			_stage(int(turn))
			await _frames(75)
			for n in m.sim.nodes: MapBuilder.apply_owner(m.vis[n["id"]]["parts"], n["owner"])
			await _frames(4)
			_stage(int(turn))
			await _frames(2)
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("%s/%s-%s-%s.png" % [_arg("shots", ""), _arg("tag", "x"), pair, turn])
			print("LOAD ", pair, " ", turn, " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			for n in _vats():
				var vn = m.vis[n["id"]]["vat_node"]
				print("AT ", n["id"], " ", n["structure"], n["tier"], " ", n["owner"], " ", Family.machine(vn), " ", (m.cam as Camera3D).unproject_position(n["pos"]).round())
				var key := Family.machine(vn)
				if _arg("near", "") == "" or n["owner"] != "A" or key == "" or seen.has(key): continue
				seen[key] = true
				await _near(vn, "near-" + key, 45.0, 13.0, 2.6, 0.0)
				await _near(vn, "top-" + key, 89.9, 13.0, 0.0, 0.0)
	print("SHOTS DONE")
	quit()
