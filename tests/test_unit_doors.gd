extends "res://tests/unit_clip.gd"
## UNITS IN / OUT (UnitDoors, view only). Headless, the real match scene on Y-17 (Y-07 for a juicer's relay), the same scripted lines in every setting:
##   godot --headless --fixed-fps 30 --path . -s res://tests/test_unit_doors.gd -- --no-telemetry --no-account [dump=<json>]
## 1. no drawn body touches a machine: all nine and both relay types, 0 overlaps (tests/unit_clip.gd's count, at the current machines);
## 2. each way itself, in fine steps: no skips, clear of the circle, into an opening, up a portal at once, true at the bridge;
## 3. the sim is the same, step for step, in A, B, C and with the portals; every body goes in, none twice.   [only=clip / only=sim / only=baked; kinds=vat1,laser1: a part of the clip count]
const MATCH := [["vat", 1], ["vat", 2], ["vat", 3], ["vat", 4], ["machinegoon", 1], ["machinegoon", 2], ["machinegoon", 3], ["laser", 1], ["forge", 1]]
const SIZES := {19: 1, 20: 2, 39: 2, 40: 3, 69: 3, 70: 99}    # column (units as shown): openings at most (Daniele 2026-12-27)
var bad := 0
var _lines_on := true                 # the ways in fine steps: on the first map only
var ways := {"in": 0, "out": 0, "none": 0, "short": 0, "fast in": 0.0, "fast out": 0.0, "from": 0.0, "end": 0.0, "circle": INF, "soon": 0.0, "true": 0.0, "portal": INF}
var opens := {}                       # machine -> {openings a line of each size uses: lines}, and what it costs
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: bad += 1
func _map() -> String:
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with("Y-17-") and f.ends_with(".json"): return "res://maps4/" + f
	return ""
func _match(way: String, out: bool) -> Dictionary:
	## One scene: every machine, lines from both sides. Returns {"sim": [...], "in", "by": per machine, "bodies"}.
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
	var res := {"bodies": 0, "by": []}
	var pairs := []
	for e in sim.edges:
		for d in [[int(e["a"]), int(e["b"])], [int(e["b"]), int(e["a"])]]:
			if UnitDoors.has_ports(sim.nodes[d[0]]) and UnitDoors.has_ports(sim.nodes[d[1]]): pairs.append(d)
	for n in sim.nodes:
		if UnitDoors.has_ports(n):
			n["owner"] = "A"
			n["units"] = 50.0
	var foe: Dictionary = sim.nodes.filter(func(n): return UnitDoors.has_ports(n))[-1]      # the rival keeps one platform, or the match is over
	foe["owner"] = "B"
	foe["units"] = 9000.0
	pairs = pairs.filter(func(d): return d[0] != int(foe["id"]) and d[1] != int(foe["id"]))
	await _frames(20)
	var t0: float = sim.time
	for ki in range(MATCH.size()):
		var kind: Array = MATCH[ki]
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
		for i in range(900):
			await process_frame
			var row := [snappedf(sim.time - t0, 0.001)]
			for n in sim.nodes: row.append_array([n["owner"], snappedf(n["units"], 0.0001)])
			for h in sim.hordes: row.append_array([h["id"], h["state"], snappedf(h["s"], 0.0001), snappedf(h["units"], 0.0001)])
			log.append(row)
			for key in m.hordes.units._xf: res["bodies"] += m.hordes.units._xf[key].n
			if not mine.any(func(h): return h in sim.hordes): break
		await _frames(15)
		res["by"].append(UnitDoors.landed - before)
	res["sim"] = log
	res["in"] = UnitDoors.landed
	return res
func _lines(sim: Sim, kind: String) -> void:
	if not _lines_on: return
	if opens.keys().any(func(k): return k.begins_with(kind + " ")): return    # (once per machine)
	for e in sim.edges:
		for d in [[int(e["a"]), int(e["b"])], [int(e["b"]), int(e["a"])]]:
			var h: Dictionary = sim._new_horde("A", 50.0, d)
			h["s"] = h["L"]                              # (arriving)
			for units in SIZES:
				var k: Dictionary = h.duplicate()
				k["id"] = int(h["id"]) * 100 + units
				k["ordered"] = units * Rules.SCALE
				_in(sim.nodes[d[1]], k, kind, units)
			_out(sim.nodes[d[0]], h)
func _in(n: Dictionary, h: Dictionary, kind: String, units: int) -> void:
	if n["owner"] != "A" or not UnitDoors.has_ports(n) and n.get("structure", "") != "forge": return
	var o: Vector3 = n["pos"]
	var p := UnitDoors.plan_of(n, m.vis[n["id"]], h, true)
	if p.is_empty():
		ways["none"] += 1
		return
	ways["in"] += 1
	var used := {}
	for g in p["legs"]: used[g["k"]] = true
	var want := mini(SIZES[units], UnitDoors.mouths(n, m.vis[n["id"]]).size())
	if used.size() > want or (want == 1 and used.size() != 1): ways["many"] = int(ways.get("many", 0)) + 1
	var all := UnitDoors.mouths(n, m.vis[n["id"]])     # the closest ones to where the line comes onto the platform, none left out
	var on: Vector3 = Sim.sample(h, float(h["L"]) * 0.5 if (h["spans"] as Array).is_empty() else float(h["spans"][-1]["s1"]))[0]
	var off := func(k: int) -> float: return Vector2(all[k].x - on.x, all[k].z - on.z).length()
	for k in range(all.size()):
		if not used.has(k) and used.keys().any(func(u): return off.call(k) < off.call(u) - 0.3):
			ways["not closest"] = int(ways.get("not closest", 0)) + 1
			print("      not the closest: ", [kind, units, h["route"], "path left", snappedf(float(h["L"]) - float(h["spans"][-1]["s1"]), 0.1), "opening", k, "off", snappedf(off.call(k), 0.1), "used", used.keys().map(func(u): return [u, snappedf(off.call(u), 0.1)])])
	for g in p["legs"]: ways["gap"] = maxf(ways.get("gap", 0.0), float(g["e"]) / Rules.move_speed())
	var side := "front" if ((h["pts"] as PackedVector3Array)[-1] - o).dot(Rules.front_dir()) > 0.0 else "back"
	var row: Dictionary = opens.get_or_add("%s %d %s" % [kind, units, side], {"openings": {}, "want": want, "gap": 0.0, "over the number": 0, "pace": 0.0})
	row["openings"][used.size()] = int(row["openings"].get(used.size(), 0)) + 1
	for g in p["legs"]:
		row["gap"] = maxf(row["gap"], snappedf(float(g["e"]) / Rules.move_speed(), 0.01))
		row["pace"] = maxf(row["pace"], snappedf(g["pace"], 0.01))
		if UnitDoors._hides(g["m"], g["a"], g["r"]): row["over the number"] += 1
	if not units in [19, 70]: return                 # (the ways in fine steps: with one opening and with all)
	for j in range((p["legs"] as Array).size() * 3):
		var lane := float(j % 3 - 1)
		var f := UnitDoors.far(p, j)
		var e: float = p["legs"][j % (p["legs"] as Array).size()]["e"]
		var was := Vector3.INF
		for i in range(int(f / 0.02) + 2):
			var left := maxf(f - 0.001 - i * 0.02, 0.0)
			var walk: Vector3 = Sim.sample(h, float(h["L"]) - left)[0]
			var a := UnitDoors.into(p, "A", j, lane, 0.5, left, walk, 0.0)
			var at: Vector3 = a[0]
			if was == Vector3.INF: ways["from"] = maxf(ways["from"], at.distance_to(walk))
			elif left > 0.0: ways["fast in"] = maxf(ways["fast in"], at.distance_to(was) / 0.02)
			if not a[4] and left - e < lerpf(f - e, p["w"], 0.3): ways["circle"] = minf(ways["circle"], Vector2(at.x - o.x, at.z - o.z).length())
			was = at
		var g: Dictionary = p["legs"][j % (p["legs"] as Array).size()]
		var mo: Vector4 = g["m"]                      # it ends inside its opening (1 = at the rim)
		ways["end"] = maxf(ways["end"], Vector2(was.x - o.x - mo.x, was.z - o.z - mo.z).length() / (mo.w * 0.5))
func _out(n: Dictionary, h: Dictionary) -> void:
	if n["owner"] != "A" or not UnitDoors.has_ports(n) or (h["spans"] as Array).is_empty(): return
	var o: Vector3 = n["pos"]
	var w := UnitDoors.way_of(n, m.vis[n["id"]], h)
	if w.is_empty():
		ways["none"] += 1
		return
	ways["out"] += 1
	if (w["ports"] as Array).size() < 2 or float(w["join"]) >= float(h["spans"][0]["s0"]): ways["short"] += 1
	ways["soon"] = maxf(ways["soon"], float(w["ports"][0][1]) / Rules.move_speed())
	var rings := UnitDoors.rings(m.sim, h, m.vis)
	for j in range((w["ports"] as Array).size()):
		var join := UnitDoors.join_of(w, j)
		var fwd := ((Sim.sample(h, join + UnitView.BEND)[0] as Vector3) - (Sim.sample(h, join - UnitView.BEND)[0] as Vector3)) * Vector3(1, 0, 1)
		var place := UnitDoors.on_slabs(rings, Sim.sample(h, join)[0], fwd.normalized(), UnitDoors.half_width(h["faction"]), 0.0)   # clear of the machine, as UnitView has it
		var was := Vector3.INF
		for i in range(int(join / 0.02) + 1):
			var a := UnitDoors.out_of(w, "A", j, i * 0.02, place, 0.0)
			if a.is_empty(): continue
			if was != Vector3.INF: ways["fast out"] = maxf(ways["fast out"], (a[0] as Vector3).distance_to(was) / 0.02)
			was = a[0]
			ways["portal"] = minf(ways["portal"], Vector2(was.x - o.x, was.z - o.z).length())
		ways["true"] = maxf(ways["true"], (UnitDoors.out_of(w, "A", j, join, place, 0.0)[0] as Vector3).distance_to(place))
func _ways() -> void:
	for k in opens: print("      openings  ", k, "  ", opens[k])
	check(not ways.has("many"), "a column under 20 goes in by one opening, none uses more than its size allows (%d do)" % int(ways.get("many", 0)))
	print("      ", ways)
	check(UnitDoors.ports().size() == 4, "four floor portals read from the platform model (%s)" % str(UnitDoors.ports()))
	check(ways["in"] > 0 and ways["out"] > 0 and ways["none"] == 0, "every line has its way: %d in, %d out, %d without" % [ways["in"], ways["out"], ways["none"]])
	check(not ways.has("not closest"), "they go in by the openings closest to where they come onto the platform (%d do not); in before the sim counts them by up to %.2f s" % [int(ways.get("not closest", 0)), ways.get("gap", 0.0)])
	check(ways["short"] == 0, "every line out uses two portals and is in its true place before the bridge")
	check(ways["from"] < 0.05, "going in, they leave the column from their own place (%.3f m off)" % ways["from"])
	check(ways["end"] < 1.0, "every body ends inside its opening (furthest: %.2f of the way to the rim)" % ways["end"])
	check(maxf(ways["fast in"], ways["fast out"]) < 11.0, "no body skips (under 1.6 m in a 30th of a second): fastest, times the walking speed: in %.1f, out %.1f" % [ways["fast in"], ways["fast out"]])
	check(minf(ways["circle"], ways["portal"]) >= UnitDoors.INNER, "on the deck they stay out of the machines' circle, %.2f m (nearest middle: in %.2f, out %.2f)" % [UnitDoors.INNER, ways["circle"], ways["portal"]])
	check(ways["soon"] < 0.1, "the first body starts to come up with the order, on every way (latest %.2f s)" % ways["soon"])
	check(ways["true"] < 0.01, "every body is in its true place at the join (%.3f m off)" % ways["true"])
func _alike(a, b) -> bool:
	## The same but for rounding (a vat breathes while it is measured).
	if a is Dictionary and b is Dictionary: return a.size() == b.size() and a.keys().all(func(k): return b.has(k) and _alike(a[k], b[k]))
	if typeof(a) != typeof(b): return false
	if a is float: return absf(a - b) < 0.0001
	if a is Vector2 or a is Vector3: return a.distance_to(b) < 0.0001
	if typeof(a) >= TYPE_ARRAY: return a.size() == b.size() and range(a.size()).all(func(i): return _alike(a[i], b[i]))
	return a == b
func _baked() -> void:
	## UnitDoors.SHAPES holds what the models give today, for every machine and faction, and a match measures nothing itself (0.35.0: up to 1.2 s stops).
	var bake := load("res://tests/bake_unit_shapes.gd")
	UnitDoors.fresh = true
	UnitDoors._shapes.clear()
	UnitDoors.clear()
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": _map()}
	change_scene_to_file("res://main.tscn")
	await _frames(120)
	m = current_scene
	for k in ["ais", "seat_ais", "bots"]:
		if m.get(k) != null: m.get(k).clear()
	var seen := {}
	var stale := []
	for kind in MATCH + [["", 1]]:
		for i in range(50):
			for n in m.sim.nodes:
				n["owner"] = "A" if n["id"] != m.sim.homes["B"] else "B"
				if n["node_kind"] != "junction" and int(n["plaza"]) < 0 and (n["relay"] != "") == (kind[0] in ["laser", "forge", ""]):
					n["structure"] = kind[0]
					n["tier"] = kind[1]
			await process_frame
		for n in m.sim.nodes:
			if n["node_kind"] == "junction" or int(n["plaza"]) >= 0: continue
			var sh: Dictionary = UnitDoors.shape_of(n, m.vis[n["id"]])
			if sh.is_empty(): continue
			var key: String = UnitDoors._shapes.find_key(sh)
			if seen.has(key): continue
			seen[key] = true
			bake.complete(n, m.vis[n["id"]], sh)
			var had: Dictionary = UnitDoors.baked().get(key, {}).duplicate()
			if key.contains("Juicer") and had.has("h"): had["h"] = sh["h"]      # (its blade turns)
			if had.has("h") and had["h"].size() == sh["h"].size():       # a model's point right on a cell's line falls to either side with rounding: 2 of the 2,704 cells may differ, the paths worked out from them may not
				var flips := range(sh["h"].size()).filter(func(i): return not _alike(had["h"][i], sh["h"][i]))
				if flips.size() <= 2: had["h"] = sh["h"]
			if not _alike(had, sh):
				stale.append(key)
				for k in sh:
					if not had.has(k): print("  STALE ", key, " ", k, " missing")
					elif not _alike(had[k], sh[k]):
						var off := range(sh[k].size()).filter(func(i): return not _alike(had[k][i], sh[k][i])) if typeof(sh[k]) >= TYPE_ARRAY else []
						print("  STALE ", key, " ", k, " ", off.size(), " of ", sh[k].size(), " ", off.slice(0, 4).map(func(i): return [i, had[k][i], sh[k][i]]) if not off.is_empty() else str(had[k]).left(200) + " | " + str(sh[k]).left(200))
	UnitDoors.fresh = false
	check(seen.size() >= 10 and stale.is_empty(), "the shapes worked out beforehand are the machines' own: %d compared, %s (else run tests/bake_unit_shapes.gd)" % [seen.size(), "all the same" if stale.is_empty() else "stale: " + str(stale)])
func _run() -> void:
	root.size = Vector2i(1688, 780)
	await _frames(3)
	if _arg("only", "") in ["", "clip"]:
		var clips := await _count(Array(_arg("kinds", ",".join(KINDS)).split(",")), ["Y-17"])
		_lines_on = false
		clips += await _count(["vat1"], ["Y-07"])        # (its relay holds a juicer; the redrawn Y-17 has lasers only)
		check(clips == 0, "no body touches a machine, stands in its circle or over the edge: nine machines and the relays")
		for r in ["relay laser", "relay forge"]:
			check(sum.keys().any(func(k): return k.begins_with(r)), "%s seen" % r)
		_ways()
	if _arg("only", "") in ["", "baked"]: await _baked()
	if _arg("only", "") in ["", "sim"]: await _same()
	print("ALL PASSED" if bad == 0 else "FAILURES (%d)" % bad)
	quit(0 if bad == 0 else 1)
func _same() -> void:
	var a := await _match("A", false)
	check(a["in"] == 0 and UnitDoors._use.is_empty(), "A: nothing of this is used")
	var runs := {"A again (control)": await _match("A", false), "B": await _match("B", false), "C": await _match("C", false), "A + portals": await _match("A", true), "B + portals": await _match("B", true)}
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
		check((runs[k]["by"] as Array).min() >= 30, "%s: units go in through the openings of every machine: %s" % [k, str(range(MATCH.size()).map(func(i): return "%s T%d %d" % [MATCH[i][0], MATCH[i][1], runs[k]["by"][i]]))])
	check(runs["B"]["in"] > 100 and runs["B"]["in"] == runs["C"]["in"], "every body goes in once: %d in B, %d in C" % [runs["B"]["in"], runs["C"]["in"]])
	print("      bodies drawn: A %d, B %d, C %d, portals %d" % [a["bodies"], runs["B"]["bodies"], runs["C"]["bodies"], runs["A + portals"]["bodies"]])
