extends "res://tests/relay_look_shot.gd"
## THE JUICER'S JET ENGINE in a real match (MILL): idle, two frames of the slow turning, then a crowd really sent in: spin-up, blur, bodies sucked in, spin-down. Windowed, only through hd.ps1:
##   --fixed-fps 30 -s res://tests/dynamo_engine_shot.gd -- --no-telemetry --no-account --mobile --pt-height=390 map=X-02 shots=<dir> tag=<name> [seat=B] [--juicer=B]
func _run() -> void:
	root.size = Vector2i(2532, 1170)
	await _frames(3)
	await _match("vex", "ember")
	var n: Dictionary = m.sim.nodes.filter(func(q): return q.get("structure", "") == "forge")[0]
	var seat := _arg("seat", "A")
	n["owner"] = seat
	n["units"] = 20.0
	await _frames(150)
	for q in m.sim.nodes: MapBuilder.apply_owner(m.vis[q["id"]]["parts"], q["owner"])
	await _frames(20)
	var at: Vector3 = n["pos"] + Vector3(0, 2.0, 0)
	_whole("idle")
	for i in range(3):
		_spot(at, "idle%d" % i, 13.0)
		await _frames(4)
	var from: Dictionary = {}
	for q in m.sim.nodes:
		if q["id"] == n["id"]: continue
		q["owner"] = seat if from.is_empty() else q["owner"]
		var was: float = q["units"]
		if from.is_empty():
			q["units"] = 80.0
			var got: Dictionary = m.sim.send(q["id"], n["id"], 1.0)
			if got.is_empty() or got.has("error") or got.get("ok", true) == false:
				q["units"] = was
				q["owner"] = ""
			else:
				from = q
				print("SENT from ", q["id"], " ", str(got).left(160))
	var fed := -1
	for i in range(30 * 40):
		if fed < 0 and LowStructures._fed.has(n["id"]):
			fed = i
			print("FIRST BODY IN at frame ", i)
		if fed >= 0:
			var k := i - fed
			if k in [2, 6, 12, 30, 31, 32, 33]: _spot(at, "fed%02d" % k, 13.0)
			if k == 34: _whole("fed")
			if k > 34 and m.sim.time - float(LowStructures._fed[n["id"]]) > 0.9:
				_spot(at, "after", 13.0)
				break
		await process_frame
	print("ROTOR ", LowStructures._rotor.get(n["id"], {}).get("v"))
	print("SHOTS DONE")
	quit()
