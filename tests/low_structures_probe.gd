extends SceneTree
## LOW STRUCTURES (2026-12-24): strips, body dump, arrival log and cost of the low juicer / laser on Y-17. Windowed off-screen:
##   --fixed-fps 30 -s res://tests/low_structures_probe.gd -- --no-telemetry --no-account --mobile --pt-height=390 [--low-structures]
##     pw=844 pxs=4 mode=juicer|out|dump|laser|cost shots=<dir> out=<json>
## juicer: lines in through the front door, from the side bridge and through the back door; out: a line leaving. dump: every drawn body
## near a juicer, five factions (tools/low_structures/clip.py tests them against the model). laser: far / near / side beams.
const LINES := {"front": [5, 0], "back": [5, 8], "side": [6, 8]}
var m: Node
func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="): return a.substr(name.length() + 1)
	return def
func _initialize() -> void:
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in range(n): await process_frame
func _snap(name: String, at: Vector3, half := Vector2(250, 220)) -> void:
	RenderingServer.force_draw(false)
	var im := root.get_texture().get_image()
	var c: Vector2 = (m.cam as Camera3D).unproject_position(at) * (Vector2(im.get_size()) / root.get_visible_rect().size)
	var k := float(_arg("pxs", "4")) / 4.0
	var r := Rect2i(Vector2i(c - half * k), Vector2i(half * 2.0 * k)).intersection(Rect2i(Vector2i.ZERO, im.get_size()))
	im.get_region(r).save_png("%s/%s.png" % [_arg("shots", ""), name])
func _give(kind: String, owner := "A") -> void:
	for n in m.sim.nodes:
		if str(n["relay"]) != "":
			n["owner"] = owner
			n["cannon_burst"] = 0.0
		elif n["id"] in [3, 4, 5, 6, 7]:
			n["owner"] = "A"
	await _frames(20)
	for n in m.sim.nodes:
		if str(n["relay"]) != "": n["structure"] = kind
func _send(a: int, b: int, units: float, faction := "") -> Dictionary:
	m.sim.nodes[a]["units"] = units
	var had: Array = m.sim.hordes.map(func(h): return h["id"])
	var r = m.sim.send(a, b, 1.0)
	for h in m.sim.hordes:
		if not h["id"] in had and h["route"][0] == a:
			if faction != "": h["faction"] = faction
			return h
	print("NO LINE ", a, " ", b, " ", r)
	return {}
func _run() -> void:
	root.size = Vector2i(int(float(_arg("pw", "844")) * float(_arg("pxs", "4"))), int(390.0 * float(_arg("pxs", "4"))))
	await _frames(3)
	seed(7)
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": _map()}
	change_scene_to_file("res://main.tscn")
	await _frames(120)
	m = current_scene
	for cl in m.find_children("*", "CanvasLayer", true, false):
		if (cl as CanvasLayer).layer >= 0: (cl as CanvasLayer).visible = false
	for k in ["ais", "seat_ais", "bots"]:
		if m.get(k) != null: m.get(k).clear()
	match _arg("mode", "juicer"):
		"juicer": await _juicer()
		"out": await _out()
		"dump": await _dump()
		"laser": await _laser()
		"cost": await _cost()
	print("PROBE DONE")
	quit()
func _map() -> String:
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with("Y-17-") and f.ends_with(".json"): return "res://maps4/" + f
	return ""
func _juicer() -> void:
	await _give("forge")
	await _frames(40)
	for v in LINES:
		var l: Array = LINES[v]
		var h := _send(l[0], l[1], 70.0)
		if h.is_empty(): continue
		var log := []
		for i in range(900):
			await process_frame
			if float(h["L"]) - float(h["s"]) < 1.6: break
			if not h in m.sim.hordes: break
		print("ARRIVE ", v, " state ", h["state"], " t %.3f" % m.sim.time)
		for k in range(6):
			_snap("%s-%s-%d" % [_arg("tag", "new"), v, k], m.sim.nodes[l[1]]["pos"] + Vector3(0, 2.4, 0))
			for i in range(int(_arg("every", "4"))): await process_frame
		while h in m.sim.hordes:
			await process_frame
		print("GONE ", v, " t %.3f units %.3f" % [m.sim.time, m.sim.nodes[l[1]]["units"]])
		await _frames(20)
func _out() -> void:
	await _give("forge")
	await _frames(40)
	for l in [[0, 5], [8, 5]]:
		var h := _send(l[0], l[1], 70.0)
		await _frames(8)
		for k in range(6):
			_snap("%s-out%d-%d" % [_arg("tag", "new"), l[0], k], m.sim.nodes[l[0]]["pos"] + Vector3(0, 2.4, 0))
			await _frames(3)
		while h in m.sim.hordes: await process_frame
func _dump() -> void:
	await _give("forge")
	await _frames(40)
	var res := []
	for id in [0, 8]: print("CAM ", id, " ", (m.cam as Camera3D).global_position - (m.sim.nodes[id]["pos"] as Vector3))
	for f in ["vex", "null", "bloom", "ember", "solar"]:
		for l in LINES.values() + [[0, 5], [8, 5], [8, 6], [6, 7], [3, 4]]:
			var h := _send(l[0], l[1], 45.0, f)
			var j: int = l[0] if l[0] in [0, 8] else l[1] if l[1] in [0, 8] else 8 if l[0] == 6 else 0
			var c: Vector3 = m.sim.nodes[j]["pos"]
			for i in range(900):
				if h.is_empty() or not h in m.sim.hordes: break
				await process_frame
				var u = m.hordes.units
				for key in u._xf:
					if not String(key).begins_with(f + "|"): continue
					var b = u._xf[key]
					for k in range(b.n):
						var t: Transform3D = b.xf[k]
						if Vector2(t.origin.x - c.x, t.origin.z - c.z).length() < 9.0:
							var g := t.basis
							res.append([f, l, snappedf(m.sim.time, 0.001), g.x.x, g.x.y, g.x.z, g.y.x, g.y.y, g.y.z, g.z.x, g.z.y, g.z.z, t.origin.x - c.x, t.origin.y - c.y, t.origin.z - c.z])
			print("LINE ", f, h.get("route"), " bodies ", res.size())
	var fo := FileAccess.open(_arg("out", ""), FileAccess.WRITE)
	fo.store_string(JSON.stringify(res))
	fo.close()
func _beam(n: Dictionary, deg: float, dist: float) -> void:
	n["cannon_burst"] = 1.5
	n["cannon_target"] = (n["pos"] as Vector3) + Vector3(sin(deg_to_rad(deg)), 0, cos(deg_to_rad(deg))) * dist
func _laser() -> void:
	await _give("laser")
	await _frames(80)
	m.set_process(false)
	var n: Dictionary = m.sim.nodes[8]
	for dist in [12.0, 7.0, 4.0]:
		for deg in [0, 45, 90, 135, 180, 225, 270, 315]:
			for i in range(24):
				_beam(n, deg, dist)
				m.combat._cannons_step(0.033, m.cam)
				await process_frame
			_snap("%s-beam-%d-%d" % [_arg("tag", "new"), int(dist), deg], (n["pos"] as Vector3) + Vector3(0, 1.5, 0), Vector2(420, 340))
	print("EMITTER ", m.combat._emitter(n) - (n["pos"] as Vector3))
func _cost() -> void:                      # same stage on and off: two juicers fed by three lines, then two lasers firing
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for st in ["idle", "feed", "laser"]:
		await _give("laser" if st == "laser" else "forge")
		await _frames(120)
		var cpu := []
		var us := []
		var dr := []
		var gpu := []
		var dc := []
		var pr := []
		for i in range(600):
			if st == "feed":
				for l in LINES.values():
					if not m.sim.hordes.any(func(h): return h["route"][0] == l[0] and h["route"][-1] == l[1] and h["streaming"]): _send(l[0], l[1], 30.0)
			if st == "laser":
				for id in [0, 8]: _beam(m.sim.nodes[id], i * 3.0, 9.0)
			var t0 := Time.get_ticks_usec()
			await process_frame
			var t1 := Time.get_ticks_usec()          # the line drawing once more, on its own
			m.hordes.sync(m.sim, "A")
			dr.append((Time.get_ticks_usec() - t1) / 1000.0)
			us.append((Time.get_ticks_usec() - t0) / 1000.0)
			cpu.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			dc.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			pr.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		for a in [dr, us, cpu, gpu, dc, pr]: a.sort()
		print("COST %s lines drawn in %.3f ms (p95 %.3f)  frame %.2f ms  script %.2f ms  gpu %.2f ms  draws %d  tris %d" % [st, dr[300], dr[570], us[300], cpu[300], gpu[300], dc[300], pr[300]])
