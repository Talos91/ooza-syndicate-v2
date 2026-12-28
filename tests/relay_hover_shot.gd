extends "res://tests/relay_look_shot.gd"
## THE HOVER BRIDGE in a real match: safe, about to leave, leaving, away, coming back. Windowed --fixed-fps 30 -s res://tests/relay_hover_shot.gd -- --no-telemetry --no-account --mobile --pt-height=390 map=X-02 shots=<dir> tag=<name> --relays=new
func _run() -> void:
	root.size = Vector2i(2532, 1170)
	await _frames(3)
	await _match("vex", "ember")
	var ei: int = m.sim._ferry_edges.keys()[-1]
	var e: Dictionary = m.sim.edges[ei]
	var at: Vector3 = (m.sim.nodes[e["a"]]["pos"] + m.sim.nodes[e["b"]]["pos"]) * 0.5
	await _frames(100)
	var got := {}
	for i in range(30 * 45):
		var f: Dictionary = m.sim.ferry_phase_e(ei)
		var name := ""
		if f["part"] == "open" and float(f["left"]) > 2.0 and not got.has("away"): name = "safe"
		elif f["part"] == "open" and float(f["left"]) < 0.8 and int(m.sim.time * 8.0) % 2 == 0: name = "soon"
		elif f["part"] == "out" and float(f["off"]) > 0.3: name = "leaving"
		elif f["part"] == "away" and float(f["left"]) < 8.0: name = "away"
		elif f["part"] == "back" and float(f["off"]) < 0.6: name = "back"
		if name != "" and not got.has(name):
			got[name] = true
			print("HOVER ", name, " ", f)
			_spot(at, name, 30.0)
			if name in ["safe", "away"]: _whole("w-" + name)
			if name == "back": break
		await process_frame
	print("SHOTS DONE")
	quit()
