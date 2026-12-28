extends "res://tests/relay_look_shot.gd"
## UNITS OUT OF A RELAY'S PORTALS: real sends from a relay before, in the warning of, during and after its move; prints where the first body is seen (metres from the nearest portal)
##   and shoots it. Windowed --fixed-fps 30 -s res://tests/relay_ports_shot.gd -- --no-telemetry --no-account --mobile --pt-height=390 map=X-02 kind=rotation shots=<dir> tag=<name> --relays=new
func _send(n: Dictionary, name: String) -> void:
	var sim: Sim = m.sim
	n["owner"] = "A"
	n["units"] = 60.0
	var had: Array = sim.hordes.map(func(h): return h["id"])
	var said := []
	for q in sim.nodes:
		if q["id"] != n["id"] and sim.edges.any(func(e): return int(e["a"]) in [q["id"], n["id"]] and int(e["b"]) in [q["id"], n["id"]]):
			said.append([q["id"], "ok" if not (sim.send(int(n["id"]), int(q["id"]), 0.3) as Dictionary).is_empty() else "no"])
	var mine: Array = sim.hordes.filter(func(h): return not h["id"] in had and int(h["route"][0]) == int(n["id"]))
	print("SEND ", name, " phase '", n["relay_phase"], "' lines out ", mine.size(), " answers ", said)
	if mine.is_empty(): return
	var t0 := sim.time
	for i in range(60):
		await process_frame
		var spots := []
		for key in m.hordes.units._xf:
			var b = m.hordes.units._xf[key]
			for k in range(b.n):
				var d: Vector3 = (b.xf[k].origin - n["pos"]) * Vector3(1, 0, 1)
				if d.length() < 7.4: spots.append(d)
		if spots.is_empty(): continue
		if not has_meta(name):
			set_meta(name, true)
			print("  FIRST ", name, " after %.2f s:" % (sim.time - t0), spots.map(func(d): return " %.2f m from a portal (%.1f from the middle)" % [Array(UnitDoors.ports()).map(func(p): return p.distance_to(d)).min(), d.length()]))
		if i in [10, 24]: _spot(n["pos"], "%s-%02d" % [name, i], 26.0)
	for h in mine: print("  LINE to ", h["route"][-1], " ports ", (UnitDoors.way_of(n, m.vis[n["id"]], h).get("ports", []) as Array).size())
func _until(n: Dictionary, phase: String) -> void:
	for i in range(400):
		if n["relay_phase"] == phase: return
		await process_frame
func _run() -> void:
	root.size = Vector2i(2532, 1170)
	await _frames(3)
	await _match("vex", "ember")
	var kind := _arg("kind", "rotation")
	var n: Dictionary = m.sim.nodes.filter(func(q): return str(q["relay"]) == kind)[-1]
	n["owner"] = "A"
	await _frames(150)
	for q in m.sim.nodes: MapBuilder.apply_owner(m.vis[q["id"]]["parts"], q["owner"])
	await _send(n, "before")
	await _frames(240)
	print("FIRE ", m.sim.fire_relay(int(n["id"])))
	await _send(n, "warning")
	await _until(n, "moving")
	await _send(n, "moving")
	for i in range(400):
		if n["relay_phase"] in ["", "away"]: break
		await process_frame
	await _send(n, "after")
	print("PORTS DONE")
	quit()
