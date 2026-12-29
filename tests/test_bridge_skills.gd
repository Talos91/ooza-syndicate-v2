extends SceneTree
## THREE MOMENTS (Daniele 2026-12-27; 01 Rules/PROPOSAL-bridge-skills-2026-12.md): Wreck the wall, Snip the quick trap, Tremor the
## moat of your own platform.  Godot --headless --path . --script res://tests/test_bridge_skills.gd    Exit code 0 = all passed.
## The column: 40 shown units sent over the pool's fixed bridge nearest 12.6 m, cast with the front just on / half-way / nearly over.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _sim(m: Dictionary, map_skill: String) -> Sim:
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	var s := Sim.new()
	s.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "null"}, 1, {"A": {"map": map_skill}, "B": {"map": map_skill}})
	s.skill_cd["A"] = {"active": 0.0, "map": 0.0}
	s.skill_cd["B"] = {"active": 0.0, "map": 0.0}
	return s


func _steps(s: Sim, seconds: float, dt := 0.05) -> void:
	for k in range(int(round(seconds / dt))):
		s.step(dt)


func _column(m: Dictionary, ei: int, id: String, share: float) -> Dictionary:
	## 40 shown units of A cross deck ei; B casts `id` when the front is `share` along it. -> what fell (shown), what arrived.
	var s := _sim(m, id)
	var e: Dictionary = s.edges[ei]
	var a: int = e["a"]
	var b: int = e["b"]
	for n in s.nodes:                                  # nobody else near: a bare road
		n["units"] = 0.0
		if n["id"] in [a, b]:
			n["structure"] = ""
			n["owner"] = "A"
	s.nodes[a]["units"] = 40.0 * Rules.SCALE
	var h := s.send(a, b, 1.0)
	if h.is_empty():
		return {}
	var sp: Dictionary = h["spans"].filter(func(x): return x["edge"] == ei)[0]
	var t := 0.0
	while float(h["s"]) < lerpf(float(sp["s0"]), float(sp["s1"]), share) and t < 30.0:
		s.step(0.02)
		t += 0.02
	if not s.cast("B", "map", ei):
		return {"why": s.cast_check("B", "map", ei)}
	_steps(s, 30.0)
	return {"fell": s.fall_losses.get("A", 0.0) / Rules.SCALE, "len": float(sp["s1"]) - float(sp["s0"])}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Rules.last_stand = false
	var best := {}
	var joint_map := {}
	var relay_map := {}
	for p in MapPool.battlefield():
		var m := MapBuilder.load_map(p)
		if not m["seats"].has("1v1"):
			continue
		var s := _sim(m, "sever")
		for ei in range(s.edges.size()):
			var e: Dictionary = s.edges[ei]
			if e.get("joint", false) and joint_map.is_empty():
				for nid in [e["a"], e["b"]]:
					if not s._quake_decks(nid).is_empty():
						joint_map = {"m": m, "p": p, "n": int(nid)}
			if e["plaza"] or not s._deck_ok(ei):
				continue
			if s.edge_controller.get(ei, -1) >= 0:
				if relay_map.is_empty() and s.is_edge_open(ei):
					relay_map = {"m": m, "p": p, "e": ei}
				continue
			if s.find_route(e["a"], e["b"]) != [e["a"], e["b"]]:
				continue                              # (a shorter way round: the column would not cross it)
			var d := absf(s.deck_length(ei) - 12.6)
			if best.is_empty() or d < best["d"]:
				best = {"d": d, "m": m, "e": ei, "p": p}
	print("bridge: %s edge %d" % [best["p"].get_file(), best["e"]])
	# ------------------------------------------------------------ 1. the column of 40
	var got := {}
	for id in ["demolish", "sever"]:
		got[id] = []
		for share in [0.02, 0.5, 0.95]:
			var r := _column(best["m"], best["e"], id, share)
			got[id].append(r.get("fell", -1.0))
			print("COLUMN  %-9s front at %3d %%: %4.1f of 40 fall (%.1f m) %s" % [id, int(share * 100), r.get("fell", -1.0), r.get("len", 0.0), r.get("why", "")])
	check(got["sever"][1] >= 20.0 and got["sever"][1] <= 24.0, "Snip half-way drops 20 to 24 of 40 (%.1f)" % got["sever"][1])
	check(got["demolish"][1] >= 37.0 and got["demolish"][1] <= 40.0, "Wreck half-way drops 37 to 40 of 40 (%.1f)" % got["demolish"][1])
	check(got["sever"][0] < got["sever"][1] and got["sever"][1] < got["sever"][2], "Snip: waiting for a full bridge pays")
	# ------------------------------------------------------------ 2. Snip on fixed and relay bridges, back after 1 s
	for x in [["fixed", best], ["relay", relay_map]]:
		if (x[1] as Dictionary).is_empty():
			check(false, "a %s bridge in the pool" % x[0])
			continue
		var s := _sim(x[1]["m"], "sever")
		var ei: int = x[1]["e"]
		check(s.cast("A", "map", ei), "Snip takes a %s bridge (%s)" % [x[0], x[1]["p"].get_file()])
		var t := 0.0
		var gone := -1.0
		var back := -1.0
		while t < 4.0:
			s.step(0.01)
			t += 0.01
			if gone < 0.0 and s.demolished.has(ei):
				gone = t
			elif gone >= 0.0 and back < 0.0 and not s.demolished.has(ei):
				back = t
		check(absf(gone - 0.5) < 0.03 and absf(back - gone - 1.0) < 0.03 and s.is_edge_open(ei),
				"Snip, %s: gone after %.2f s, back %.2f s later" % [x[0], gone, back - gone])
		check(absf(s.cooldown("A", "map") - (65.0 - t)) < 0.1, "Snip: 65 s cooldown")
	# ------------------------------------------------------------ 3. Tremor's targets
	var s3 := _sim(joint_map["m"] if not joint_map.is_empty() else best["m"], "quake")
	var home: int = s3.homes["A"]
	check("only guards your own" in s3.cast_check("A", "map", s3.homes["B"]), "Tremor refuses an enemy home (%s)" % s3.cast_check("A", "map", s3.homes["B"]))
	var bad := 0
	var neutral := 0
	for n in s3.nodes:
		if n["owner"] != "A" and n.get("node_kind", "") != "junction":
			neutral += 1
			if s3.cast_check("A", "map", n["id"]) == "":
				bad += 1
	check(neutral > 0 and bad == 0, "Tremor refuses all %d enemy and neutral platforms" % neutral)
	check(s3.targets_for("A", "map").all(func(i): return s3.nodes[int(i)]["owner"] == "A"), "Tremor lights only your own platforms %s" % str(s3.targets_for("A", "map")))
	if not joint_map.is_empty():
		var jn: int = joint_map["n"]
		s3.nodes[jn]["owner"] = "A"
		var joints := []
		for link in s3.adj[jn]:
			if s3.edges[link[1]].get("joint", false):
				joints.append(link[1])
		var decks: Array = s3._quake_decks(jn)
		if not decks.is_empty():
			check(s3.cast("A", "map", jn), "Tremor on a platform that touches another (%s node %d)" % [joint_map["p"].get_file(), jn])
			_steps(s3, 1.6)
			check(decks.all(func(ei): return s3.demolished.has(ei)) and joints.all(func(ei): return s3.is_edge_open(ei) and not s3.demolished.has(ei)),
					"its %d bridges are gone, its %d joins stay" % [decks.size(), joints.size()])
	var hm: Dictionary = best["m"]                     # (some homes only touch other platforms: nothing to drop there, so a map whose home has a bridge)
	for p in MapPool.battlefield():
		var mm := MapBuilder.load_map(p)
		if mm["seats"].has("1v1"):
			var sm := _sim(mm, "quake")
			if not sm._quake_decks(sm.homes["A"]).is_empty():
				hm = mm
				break
	var s4 := _sim(hm, "quake")
	home = s4.homes["A"]
	var hd: Array = s4._quake_decks(home)
	check(not hd.is_empty() and s4.cast("A", "map", home), "Tremor takes the caster's home (%d bridges)" % hd.size())
	var t4 := 0.0
	var g4 := -1.0
	var b4 := -1.0
	while t4 < 12.0:
		s4.step(0.01)
		t4 += 0.01
		if g4 < 0.0 and s4.demolished.has(hd[0]):
			g4 = t4
		elif g4 >= 0.0 and b4 < 0.0 and not s4.demolished.has(hd[0]):
			b4 = t4
	check(absf(g4 - 1.5) < 0.03 and absf(b4 - g4 - 8.0) < 0.03, "Tremor: gone after %.2f s, back %.2f s later" % [g4, b4 - g4])
	check(absf(s4.cooldown("A", "map") - (70.0 - t4)) < 0.1, "Tremor: 70 s cooldown")
	# ------------------------------------------------------------ 4. the AI's moment
	var held := {"sever": [0, 0], "quake": [0, 0]}
	for id in held:
		var paths := MapPool.battlefield().filter(func(p): return MapBuilder.load_map(p)["seats"].has("1v1")).slice(0, 6)
		for k in range(paths.size()):
			var s := _sim(MapBuilder.load_map(paths[k]), id)
			var ais := [SeatAI.new("A", 2.5, "Expert"), SeatAI.new("B", 2.5, "Expert")]
			var seen := 0
			while not s.over and s.time < 300.0:
				for ai in ais:
					ai.think(s, 0.1)
					while seen < s.events.size():
						var ev: Dictionary = s.events[seen]
						seen += 1
						if ev["type"] != "skill" or ev["id"] != id:
							continue
						held[id][0] += 1
						var foe := func(h): return h["owner"] != ev["seat"]
						if id == "sever":
							for h in s.hordes.filter(foe):
								if h["spans"].any(func(sp): return sp["edge"] == ev["target"] and s._overlap(h, sp["s0"], sp["s1"]) > 0.0):
									held[id][1] += 1
									break
						elif s.nodes[ev["target"]]["owner"] == ev["seat"] and s.node_under_attack(ev["target"], ev["seat"]):
							held[id][1] += 1
				s.step(0.1)
		check(held[id][0] > 0 and held[id][0] == held[id][1], "the AI casts %s only at its moment (%d of %d casts, %d matches)" % [id, held[id][1], held[id][0], paths.size()])
	# ------------------------------------------------------------ 5. the skill dock's goo socket: the strip fills what the circle cut did
	var worst := 0.0
	for i in range(1, 60):
		var c := Vector2(100.3, 100.7)
		var rr := 36.0
		var w := PackedVector2Array()
		for j in range(25):
			var x := c.x - rr - 1.0 + (2.0 * rr + 2.0) * j / 24
			w.append(Vector2(x, c.y + rr - 2.0 * rr * i / 60.0 + 3.2 * sin((x - c.x) / 6.4 + i)))
		var area := 0.0
		var st: Array = HudP1.goo_strip(c, rr, w)
		if not st.is_empty():
			for j in range(0, st[1].size(), 3):
				var q: Vector2 = st[0][st[1][j]]
				area += absf((st[0][st[1][j + 1]] - q).cross(st[0][st[1][j + 2]] - q)) / 2.0
		var want := 0.0
		w.append(Vector2(c.x + rr + 1.0, c.y + rr + 6.0))
		w.append(Vector2(c.x - rr - 1.0, c.y + rr + 6.0))
		for part in Geometry2D.intersect_polygons(HudP1.circle_pts(c, rr), w):
			for j in range(part.size()):
				want += part[j].cross(part[(j + 1) % part.size()]) / 2.0
		worst = maxf(worst, absf(area - absf(want)) / (PI * rr * rr))
	check(worst < 0.01, "the goo socket's strip covers the same goo as before (worst %.2f %% of the socket)" % (worst * 100.0))
	print("\n%s (%d failed)" % ["ALL PASSED" if failures == 0 else "FAILURES", failures])
	quit(1 if failures else 0)

