extends SceneTree
## BRIDGE SPEED probe (Daniele 2026-12-03: "units on bridges move based on length of bridge while the speed at which units
## move should be consistent").
##   Godot --headless --path . --script res://tests/probe_bridge_speed.gd [-- maps=Y-06,Y-07,Z-03]
## 1. TABLE: per deck, the old crossing (0.31.0: its 0.30.6 nominal nomL at the deck speed) vs the new one (drawn metres / speed).
## 2. DYNAMIC: a real horde stepped by Sim.step over the SHORTEST and the LONGEST deck of each map; the head's metres on the
##    span / seconds on it = its speed. Exit 1 if the two speeds differ by more than 1 % or a span's time is off its edge_cost.

var failures := 0


func _arg(key: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return def


func _path_of(code: String) -> String:
	for p in MapPool.all():
		if p.get_file().begins_with(code):
			return p
	return ""


func _sim_for(m: Dictionary) -> Sim:
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "vex", "B": "ember"}, 1)
	return sim


func _initialize() -> void:
	var v := Rules.deck_speed()
	print("deck speed %.4f m/s (move_speed %.4f)" % [v, Rules.move_speed()])
	for code in _arg("maps", "Y-06,Y-07,Z-03").split(","):
		var p := _path_of(code)
		if p == "":
			print("MAP %s not found" % code)
			failures += 1
			continue
		var m := MapBuilder.load_map(p)
		var sim := _sim_for(m)
		var rows := []
		for k in range(sim.edges.size()):
			var e: Dictionary = sim.edges[k]
			if e["plaza"]:
				continue
			var g: Dictionary = e["geo"]
			var nom: float = float(g.get("nomL", g["L"]))
			var drawn: float = sim.travel_len(k)
			rows.append([k, e["a"], e["b"], nom, drawn, nom / v, sim.edge_cost(k)])
		rows.sort_custom(func(x, y): return x[4] < y[4])
		print("MAP %s  %d decks" % [code, rows.size()])
		print("  deck  a-b      old m  old s   new m  new s   x")
		var worst := 0.0
		for r in rows:
			var x: float = float(r[6]) / maxf(float(r[5]), 0.001)
			worst = maxf(worst, x)
			print("  %3d  %2d-%-2d  %6.2f  %5.2f  %6.2f  %5.2f  %4.2f  %s%s" % [r[0], r[1], r[2], r[3], r[5], r[4], r[6], x, _kind(sim, int(r[0])), "  >2x FLAG" if x > 2.0 else ""])
		var hi_all: Array = rows[-1]
		var plain := rows.filter(func(r): return _plain(sim, int(r[0])))   # DYNAMIC on plain decks (a conveyor / ferry / relay
		var lo: Array = plain[0]                                            # moves a line by its own rule)
		var hi: Array = plain[-1]
		if hi[0] != rows[-1][0]:
			print("  (longest deck %d is a %s deck: its own rule moves the line; dynamic uses the longest plain deck)" % [rows[-1][0], _kind(sim, int(rows[-1][0]))])
		var flagged := rows.filter(func(r): return float(r[6]) / maxf(float(r[5]), 0.001) > 2.0)
		print("SUMMARY %s decks %d | longest %.2f m %.2f s (was %.2f s) | worst x%.2f | over 2x: %d%s" % [code, rows.size(), hi_all[4], hi_all[6], hi_all[5], worst, flagged.size(),
				"" if flagged.is_empty() else " (" + ", ".join(flagged.map(func(r): return "%d-%d %.2f->%.2f s %s" % [r[1], r[2], r[5], r[6], _kind(sim, int(r[0]))])) + ")"])
		print("  LONGEST deck %d: %.2f m, %.2f s (was %.2f s); worst ratio x%.2f" % [hi[0], hi[4], hi[6], hi[5], worst])
		var sp_lo := _ride(m, int(lo[0]), int(lo[1]), int(lo[2]))
		var sp_hi := _ride(m, int(hi[0]), int(hi[1]), int(hi[2]))
		print("  DYNAMIC short deck %d: %.2f m in %.3f s = %.4f m/s (edge_cost %.3f s) | long deck %d: %.2f m in %.3f s = %.4f m/s (edge_cost %.3f s)"
				% [lo[0], sp_lo[0], sp_lo[1], sp_lo[0] / sp_lo[1], lo[6], hi[0], sp_hi[0], sp_hi[1], sp_hi[0] / sp_hi[1], hi[6]])
		var a: float = sp_lo[0] / sp_lo[1]
		var b: float = sp_hi[0] / sp_hi[1]
		if absf(a - b) / b > 0.01:
			print("FAIL  %s: short and long decks crossed at different speeds" % code)
			failures += 1
		for pair in [[sp_lo, lo], [sp_hi, hi]]:
			var want: float = float(pair[1][6])
			var got_base: float = float(pair[0][1]) * float(pair[0][2])   # seconds x the faction speed stat = base seconds
			if absf(got_base - want) > 0.06:
				print("FAIL  %s: deck %d took %.3f base s, edge_cost %.3f" % [code, pair[1][0], got_base, want])
				failures += 1
	print("PROBE " + ("PASSED" if failures == 0 else "FAILED (%d)" % failures))
	quit(0 if failures == 0 else 1)


func _ride(m: Dictionary, ei: int, a: int, b: int) -> Array:
	## A real horde of seat A's owner sent a -> b over deck ei (one hop); Sim.step at 1/60 s; returns
	## [metres of the span, seconds the head spent on it, the owner's speed stat].
	var sim := _sim_for(m)
	var owner := "A"
	for n in [a, b]:                                  # both ends A's: no fight / contact at the far end slows the head
		sim.nodes[n]["owner"] = owner
	for seat in ["A", "B"]:                           # each seat keeps a node elsewhere, so the match is not over
		if not sim.nodes.any(func(n): return n["owner"] == seat):
			for i in range(sim.nodes.size()):
				if i != a and i != b and sim.nodes[i]["node_kind"] != "junction" and sim.nodes[i]["owner"] == "":
					sim.nodes[i]["owner"] = seat
					break
	var h: Dictionary = sim._new_horde(owner, 400.0, [a, b])
	h["streaming"] = false                            # no door cap: the head walks at the line speed
	h["units"] = 400.0
	sim.hordes.append(h)
	var span: Dictionary = {}
	for sp in h["spans"]:
		if int(sp["edge"]) == ei:
			span = sp
	var s0: float = span["s0"]
	var s1: float = span["s1"]
	var dt := 1.0 / 60.0
	var t := 0.0
	var t0 := -1.0
	var t1 := -1.0
	for i in range(60 * 60):
		var was: float = h["s"]
		sim.step(dt)
		t += dt
		var now: float = h["s"]
		if t0 < 0.0 and now >= s0:
			t0 = t - (now - s0) / maxf(now - was, 1e-6) * dt
		if t1 < 0.0 and now >= s1:
			t1 = t - (now - s1) / maxf(now - was, 1e-6) * dt
			break
	return [s1 - s0, t1 - t0, sim.stat(owner, "speed")]



func _kind(sim: Sim, ei: int) -> String:
	if sim._conv_edges.has(ei):
		return "conveyor"
	if sim._belt_edges.has(ei):
		return "belt"
	if sim._ferry_edges.has(ei):
		return "ferry"
	if sim.edge_controller.get(ei, -1) >= 0:
		return "relay"
	return "plain"


func _plain(sim: Sim, ei: int) -> bool:
	return _kind(sim, ei) == "plain"
