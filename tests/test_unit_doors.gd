extends SceneTree
## UNITS IN / OUT (UnitDoors, view only). Headless, the real match scene on Y-17, the same scripted lines in every setting:
##   godot --headless --fixed-fps 30 --path . -s res://tests/test_unit_doors.gd -- --no-telemetry --no-account [dump=<json>]
## 1. the sim is the same, step for step, in A, B, C and with the portals; 2. every body goes in and comes out, none twice; 3. no body
## jumps on screen; it is in its true place at the bridge; 4. dump= every drawn body near a machine (tools/units_in/clip.py: against the models).
const KINDS := [["vat", 1], ["vat", 2], ["vat", 3], ["vat", 4], ["machinegoon", 1], ["machinegoon", 2], ["machinegoon", 3], ["laser", 1]]
const PIECE := {"vat": ["VatT1", "VatT2", "VatT3", "VatT4"], "machinegoon": ["GooGatling_T1", "GooGatling_T2", "GooGatling_T3"], "laser": ["Laser"]}
var m: Node
var bad := 0
var dump := []
var paths := []
func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="): return a.substr(name.length() + 1)
	return def
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: bad += 1
func _initialize() -> void:
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in range(n): await process_frame
func _map() -> String:
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with("Y-17-") and f.ends_with(".json"): return "res://maps4/" + f
	return ""
func _plain(n: Dictionary) -> bool:
	return UnitDoors.has_ports(n)
func _play(way: String, out: bool) -> Dictionary:
	## One scene: every machine, lines from both sides. Returns {"sim": [...], "in", "out", "jump": worst step, "seen"}.
	UnitDoors.clear()
	UnitDoors._last = -1.0
	UnitDoors.way_in = way
	UnitDoors.way_out = out
	UnitDoors.landed = 0
	seed(7)
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": _map()}
	change_scene_to_file("res://main.tscn")
	await _frames(120)
	m = current_scene
	for k in ["ais", "seat_ais", "bots"]:
		if m.get(k) != null: m.get(k).clear()
	var sim: Sim = m.sim
	seed(11)
	sim.rng.seed = 11 if "rng" in sim else 0
	var log := []
	var res := {"jump": 0.0, "where": "", "late": 0.0, "bodies": 0, "by": []}
	var pairs := []
	for e in sim.edges:
		for d in [[int(e["a"]), int(e["b"])], [int(e["b"]), int(e["a"])]]:
			if _plain(sim.nodes[d[0]]) and _plain(sim.nodes[d[1]]): pairs.append(d)
	for n in sim.nodes:
		if _plain(n):
			n["owner"] = "A"
			n["units"] = 50.0
	var foe: Dictionary = sim.nodes.filter(func(n): return _plain(n))[-1]      # the rival keeps one platform, or the match is over
	foe["owner"] = "B"
	foe["units"] = 9000.0
	pairs = pairs.filter(func(d): return d[0] != int(foe["id"]) and d[1] != int(foe["id"]))
	await _frames(20)
	var t0: float = sim.time
	for ki in range(KINDS.size()):
		var kind: Array = KINDS[ki]
		var two := [pairs[(ki * 2) % pairs.size()], pairs[(ki * 2 + 1) % pairs.size()]]
		for d in two:
			var g: Dictionary = sim.nodes[d[1]]
			g["structure"] = kind[0]
			g["tier"] = kind[1]
		await _frames(45)                                 # the models change
		var before: int = UnitDoors.landed
		var mine := []
		for d in two:
			sim.nodes[d[0]]["units"] = 150.0
			var had: Array = sim.hordes.map(func(h): return h["id"])
			sim.send(d[0], d[1], 1.0)
			for h in sim.hordes:
				if not h["id"] in had: mine.append(h)
		var last := {}
		for i in range(900):
			await process_frame
			var row := [snappedf(sim.time - t0, 0.001)]
			for n in sim.nodes: row.append_array([n["owner"], snappedf(n["units"], 0.0001)])
			for h in sim.hordes: row.append_array([h["id"], h["state"], snappedf(h["s"], 0.0001), snappedf(h["units"], 0.0001)])
			log.append(row)
			_watch(sim, two, kind, res, last, way)
			if not mine.any(func(h): return h in sim.hordes): break
		await _frames(15)
		res["by"].append(UnitDoors.landed - before)
	res["sim"] = log
	res["in"] = UnitDoors.landed
	return res
func _watch(sim: Sim, two: Array, kind: Array, res: Dictionary, last: Dictionary, way: String) -> void:
	var u = m.hordes.units
	for key in u._xf:
		var b = u._xf[key]
		for k in range(b.n):
			var t: Transform3D = b.xf[k]
			res["bodies"] += 1
			if _arg("dump", "") == "": continue
			for d in two:
				var c: Vector3 = sim.nodes[d[1]]["pos"]
				var p := t.origin - c
				if Vector2(p.x, p.z).length() < 9.0:
					dump.append([way, PIECE[kind[0]][int(kind[1]) - 1], snappedf(sim.time, 0.001), snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001), snappedf(t.basis.y.length() / maxf(u._scale["vex"], 0.001), 0.01)])
func _pieces() -> void:
	## the paths themselves, body by body in fine steps, for every machine and both doors
	var worst := {"B": 0.0, "C": 0.0, "Bn": 0.0, "Cn": 0.0}   # (n: Astra's machines)
	var ends := true
	var starts := true
	var side_ok := true
	var sets := {}
	for piece in UnitDoors.MEASURED: sets[piece] = UnitDoors.MEASURED[piece]
	var fam := _arg("family", "")                        # Astra's files as delivered: their own mouth nodes
	if fam != "":
		for f in DirAccess.get_files_at(fam):
			if not f.ends_with(".glb") or f in ["Iris.glb", "Juicer.glb", "Rocket_missile.glb"]: continue
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			doc.append_from_file(fam + "/" + f, st)
			var sc: Node3D = doc.generate_scene(st)
			root.add_child(sc)
			sets["family/" + f.trim_suffix(".glb")] = UnitDoors._read(sc, "")
			print("      ", f, " ", sets["family/" + f.trim_suffix(".glb")])
			sc.free()
	for way in ["B", "C"]:
		UnitDoors.way_in = way
		for piece in sets:
			for back in [false, true]:
				var out := Rules.front_dir() * (-1.0 if back else 1.0)
				var node := Node3D.new()
				root.add_child(node)
				for i in range(sets[piece].size()):       # as the coming models carry them
					var v: Vector4 = sets[piece][i]
					var mk := Node3D.new()
					mk.name = "mouth_%d" % (i + 1)
					mk.position = Vector3(v.x, v.y, v.z)
					mk.scale = Vector3.ONE * v.w
					node.add_child(mk)
				var n := {"id": 9000, "pos": Vector3.ZERO, "structure": "vat", "build_kind": ""}
				UnitDoors._cache.clear()
				var row := UnitDoors.row(n, {"vat_node": node, "model_key": ""}, out)
				ends = ends and not row.is_empty()
				for j in range(row.size() * 6):
					var was := Vector3(INF, INF, INF)
					var walk: Vector3
					for i in range(701):
						var left := 7.0 - i * 0.01
						walk = out * (Rules.EXIT_R + minf(left, 3.88)) + Vector3.UP.cross(out) * maxf(left - 3.88, 0.0)
						var a := UnitDoors.into(9000, "A", Vector3.ZERO, out * Rules.EXIT_R, row, j, float(j % 3 - 1), left, walk, 0.0)
						var p: Vector3 = walk if a.is_empty() else a[0]
						if was.x != INF:
							var wk: String = way + ("n" if piece.begins_with("family/") else "")
							worst[wk] = maxf(worst[wk], p.distance_to(was) / 0.01)
						if not a.is_empty() and i % 5 == 0: paths.append([way, piece, 0.0, snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001), a[1]])
						if absf(left - UnitDoors.FAN) < 0.011: starts = starts and p.distance_to(walk) < 0.05
						was = p
					var mo: Vector4 = row[j % row.size()]
					ends = ends and was.distance_to(Vector3(mo.x, mo.y, mo.z)) < mo.w * 0.5
				node.free()
	UnitDoors.clear()
	if _arg("paths", "") != "":
		var fo := FileAccess.open(_arg("paths", ""), FileAccess.WRITE)
		fo.store_string(JSON.stringify(paths))
		fo.close()
	check(ends, "every body ends inside an opening read from mouth_1..n, by both doors")
	check(starts, "it leaves the column from its own place")
	check(worst.values().max() < 11.0, "no body skips (under 1.6 m in a 30th of a second): fastest, times the walking speed: B %.1f, C %.1f; Astra's machines B %.1f, C %.1f"
			% [worst["B"], worst["C"], worst["Bn"], worst["Cn"]])
func _portals() -> void:
	var sim: Sim = m.sim
	var ok := true
	var far := 0.0
	var many := true
	var n_lines := 0
	var fast := 0.0
	var clear := INF
	var soon := 0.0
	for e in sim.edges:
		for d in [[int(e["a"]), int(e["b"])], [int(e["b"]), int(e["a"])]]:
			var n: Dictionary = sim.nodes[d[0]]
			if not _plain(n): continue
			var h: Dictionary = sim._new_horde("A", 50.0, d)
			if (h["spans"] as Array).is_empty(): continue
			var w := UnitDoors.way(n, h)
			ok = ok and not w.is_empty()
			if w.is_empty(): continue
			n_lines += 1
			many = many and (w["ports"] as Array).size() >= 2
			ok = ok and float(w["join"]) < float(h["spans"][0]["s0"])
			soon = maxf(soon, float(w["ports"][0][1]))
			for j in range((w["ports"] as Array).size()):
				var join := UnitDoors.join_of(w, j)
				var place: Vector3 = Sim.sample(h, join)[0]
				var was := Vector3(INF, INF, INF)
				for i in range(int(join / 0.02) + 1):
					var a := UnitDoors.out_of(w, "A", j, i * 0.02, place, 0.0)
					if a.is_empty(): continue
					if was.x != INF: fast = maxf(fast, (a[0] as Vector3).distance_to(was) / 0.02)
					was = a[0]
					clear = minf(clear, Vector2(was.x - n["pos"].x, was.z - n["pos"].z).length())
				far = maxf(far, (UnitDoors.out_of(w, "A", j, join, place, 0.0)[0] as Vector3).distance_to(place))
	check(UnitDoors.ports().size() == 4, "four floor portals read from the platform model (%s)" % str(UnitDoors.ports()))
	check(ok and many and n_lines > 0, "every line out of a normal platform uses two portals (%d ways)" % n_lines)
	check(soon < 0.05 * Rules.move_speed(), "the first body starts to come up with the order, on every way (latest %.2f s)" % (soon / Rules.move_speed()))
	check(far < 0.01, "every body is in its true place before the bridge (%.3f m off)" % far)
	check(clear > 3.9, "they never cross the machine (nearest %.2f m from its centre)" % clear)
	print("      fastest body from a portal: %.2f times the walking speed" % fast)
	UnitDoors.clear()
func _run() -> void:
	root.size = Vector2i(1688, 780)
	await _frames(3)
	_pieces()
	var a := await _play("A", false)
	_portals()
	check(a["in"] == 0 and UnitDoors._use.is_empty(), "A: nothing of this is used")
	var runs := {"A again (control)": await _play("A", false), "B": await _play("B", false), "C": await _play("C", false), "A + portals": await _play("A", true), "B + portals": await _play("B", true)}
	for k in runs:
		var r: Dictionary = runs[k]
		check(r["sim"].size() > 500 and r["sim"] == a["sim"], "%s: the sim is the same as in A, all %d steps (units, owners, lines)" % [k, r["sim"].size()])
		for i in range(mini(r["sim"].size(), a["sim"].size())):
			if r["sim"][i] != a["sim"][i]:
				var x: Array = a["sim"][i]
				var y: Array = r["sim"][i]
				var at := range(mini(x.size(), y.size())).filter(func(q): return x[q] != y[q])
				print("      first difference: step %d, %d values against %d, fields %s: %s / %s" % [i, x.size(), y.size(), str(at.slice(0, 4)), str(at.slice(0, 4).map(func(q): return x[q])), str(at.slice(0, 4).map(func(q): return y[q]))])
				break
	for k in ["B", "C", "B + portals"]:                # each machine by itself, its vats full and breathing (2026-12-26: only the laser was entered)
		check((runs[k]["by"] as Array).min() >= 30, "%s: units go in through the openings of every machine: %s" % [k, str(range(KINDS.size()).map(func(i): return "%s T%d %d" % [KINDS[i][0], KINDS[i][1], runs[k]["by"][i]]))])
	check(runs["B"]["in"] > 100 and runs["B"]["in"] == runs["C"]["in"], "every body goes in once: %d in B, %d in C" % [runs["B"]["in"], runs["C"]["in"]])
	print("      bodies drawn: A %d, B %d, C %d, portals %d" % [a["bodies"], runs["B"]["bodies"], runs["C"]["bodies"], runs["A + portals"]["bodies"]])
	if _arg("dump", "") != "":
		var fo := FileAccess.open(_arg("dump", ""), FileAccess.WRITE)
		fo.store_string(JSON.stringify(dump))
		fo.close()
	print("ALL PASSED" if bad == 0 else "FAILURES (%d)" % bad)
	quit(0 if bad == 0 else 1)
