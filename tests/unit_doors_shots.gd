extends SceneTree
## UNITS IN / OUT: clips and frame cost (windowed, only through Tools/Godot/hd.ps1). --fixed-fps 30 for film, none for cost.
##   -s res://tests/unit_doors_shots.gd -- --no-telemetry --no-account --mobile --pt-height=390 mode=film|cost way=A|B|C ports=0|1 map=Y-07 shots=<dir> pw=844 pxs=2
var m: Node
func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="): return a.substr(name.length() + 1)
	return def
func _initialize() -> void:
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in range(n): await process_frame
func _map() -> String:
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(_arg("map", "Y-07") + "-") and f.ends_with(".json"): return "res://maps4/" + f
	return ""
func _scene() -> void:
	UnitDoors.clear()
	UnitDoors.way_in = _arg("way", "A")
	UnitDoors.way_out = _arg("ports", "0") == "1"
	seed(7)
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "ember", "mode": "1v1", "map": _map()}
	change_scene_to_file("res://main.tscn")
	await _frames(120)
	m = current_scene
	for cl in m.find_children("*", "CanvasLayer", true, false):
		if (cl as CanvasLayer).layer >= 0: (cl as CanvasLayer).visible = false
	for k in ["ais", "seat_ais", "bots"]:
		if m.get(k) != null: m.get(k).clear()
	# every machine there is, in turn, the nearest nodes first; relays carry the laser and the juicer
	var kinds := [["vat", 2], ["machinegoon", 2], ["vat", 3], ["machinegoon", 1], ["vat", 1], ["machinegoon", 3], ["vat", 4]]
	var rel := ["laser", "forge"]
	var i := int(_arg("shift", "0"))                  # another start: other machines at the ends of the same lines
	var r := i % 2
	for n in m.sim.nodes:
		if int(n["plaza"]) >= 0 or n["node_kind"] == "junction": continue
		n["owner"] = "A" if i % 2 == 0 or str(n["relay"]) != "" else "B"
		n["units"] = 60.0
		if str(n["relay"]) == "":
			n["structure"] = kinds[i % kinds.size()][0]
			n["tier"] = kinds[i % kinds.size()][1]
			i += 1
		elif str(n["structure"]) in ["laser", "forge", "machinegoon", "vat"]:
			n["structure"] = rel[r % 2]
			r += 1
	await _frames(90)
func _to_a() -> void:
	## all to one side, so that the lines walk in; the rival keeps the last platform (or the match is over)
	var foe := -1
	for n in m.sim.nodes:
		if n["owner"] != "":
			n["owner"] = "A"
			if str(n["relay"]) == "": foe = int(n["id"])
	m.sim.nodes[foe]["owner"] = "B"
	m.sim.nodes[foe]["units"] = 90000.0
func _send_all(units: float) -> int:
	var k := 0
	for e in m.sim.edges:
		for d in [[int(e["a"]), int(e["b"])], [int(e["b"]), int(e["a"])]]:
			var a: Dictionary = m.sim.nodes[d[0]]
			var b: Dictionary = m.sim.nodes[d[1]]
			if a["owner"] != "A" or b["owner"] != "A" and _arg("mode", "film") == "film": continue
			if m.sim.hordes.any(func(h): return h["route"][0] == d[0] and h["streaming"]): continue
			a["units"] = units
			m.sim.send(d[0], d[1], 1.0)
			k += 1
	return k
func _run() -> void:
	root.size = Vector2i(int(float(_arg("pw", "844")) * float(_arg("pxs", "2"))), int(390.0 * float(_arg("pxs", "2"))))
	await _frames(3)
	if _arg("mode", "film") == "film":
		await _scene()
		_to_a()
		await _frames(20)
		print("SENT ", _send_all(float(_arg("units", "120"))))
		for i in range(int(_arg("frames", "330"))):
			await process_frame
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_jpg("%s/f%03d.jpg" % [_arg("shots", ""), i], 0.95)
		for n in m.sim.nodes: print("NODE ", n["id"], " ", n["structure"], " ", n["tier"], " ", (m.cam as Camera3D).unproject_position(n["pos"]))
	else:
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		await _scene()
		_to_a()
		var got := {}
		for i in range(4000):                              # the settings take turns on the same rush, 25 frames each
			if i % 60 == 0: _send_all(150.0)
			var s: Array = [["A", false], ["B", false], ["C", false], ["A", true], ["B", true]][(i / 25) % 5]
			UnitDoors.way_in = s[0]
			UnitDoors.way_out = s[1]
			var t0 := Time.get_ticks_usec()
			await process_frame
			var t1 := Time.get_ticks_usec()
			m.hordes.sync(m.sim, "A")
			var t2 := Time.get_ticks_usec()
			if i < 400 or i % 25 < 5: continue
			var k := "%s%s" % [s[0], " + portals" if s[1] else ""]
			if not got.has(k): got[k] = [[], [], [], []]
			got[k][0].append((t2 - t1) / 1000.0)
			got[k][1].append((t1 - t0) / 1000.0)
			got[k][2].append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			var bodies := 0
			for b in m.hordes.units._xf.values(): bodies += b.n
			got[k][3].append(maxi(bodies, m.sim.hordes.size()))
		for k in got:
			var g: Array = got[k]
			for a in g: a.sort()
			var h: int = g[0].size() / 2
			var p: int = int(g[0].size() * 0.95)
			print("COST %-12s lines drawn in %.2f ms (5%% slow %.2f)  frame %.2f ms (%.2f)  draw calls %d  (%d frames, lines %d)" % [k, g[0][h], g[0][p], g[1][h], g[1][p], g[2][h], g[0].size(), g[3][h]])
	print("SHOTS DONE")
	quit()
