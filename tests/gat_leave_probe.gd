extends SceneTree
## GOO ROCKETS, spawn kill: on every pool map where a battery's reach touches a neighbour platform, a line leaves that platform and we
## count what survives. Both ways out: AT the battery, and AWAY to another neighbour. Averaged over where the reload stands when the line starts.
##   Godot --headless --path . --script res://tests/gat_leave_probe.gd -- --gat-rockets [units=20 (shown)] [reloads=3,4.5,6] [pairs=2] [stream=1]
## Per case: left = units alive when the tail steps off its own platform / sent; home = the share killed by rockets landing on that platform;
## first = the share the first salvo kills; walk = seconds from the order to the tail's step off; exposed = seconds a body of it stands in reach on it.
const DT := 0.05
func _initialize() -> void:
	_run.call_deferred()
func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="): return a.substr(name.length() + 1)
	return def
func _run() -> void:
	var units := float(_arg("units", "20")) * Rules.SCALE
	var cases := []                                   # [label, rockets on, reload, load]
	if _arg("stream", "0") != "0":
		cases.append(["today", false, 3.0, 3.0])
	for r in _arg("reloads", "3,4.5,6").split(","):
		cases.append(["a %s" % r, true, float(r), float(r)])
		if float(r) > 3.0: cases.append(["b %s" % r, true, float(r), 3.0])
	var out := {}
	var n_pairs := 0
	for p in MapPool.battlefield():
		var m := MapBuilder.load_map(p)
		var pos := MapBuilder.layout(m)
		var lo := Vector3(INF, 0, INF)
		var hi := Vector3(-INF, 0, -INF)
		for k in pos:
			lo = lo.min(pos[k])
			hi = hi.max(pos[k])
		Rules.view_yaw = PI / 2.0 if (hi - lo).z > (hi - lo).x else 0.0
		var seats := {}
		for s in m["seats"]["1v1"]: seats[int(s["node"])] = s["seat"]
		var sim := Sim.new()
		sim.setup(m, pos, seats, {"A": "null", "B": "null"}, 1)
		var pairs := []
		for a in sim.nodes:
			if not "machinegoon" in a["buildable"]: continue
			for l in sim.adj[a["id"]]:
				var b: Dictionary = sim.nodes[int(l[0])]
				if b["node_kind"] == "junction" or not sim.is_edge_open(l[1]): continue
				if (a["pos"] as Vector3).distance_to(b["pos"]) - Rules.BRAWL_RING < Rules.GAT_ROCKET_REACH:
					var away := -1
					for q in sim.adj[b["id"]]:
						if int(q[0]) != int(a["id"]) and sim.is_edge_open(q[1]) and sim.nodes[int(q[0])]["node_kind"] != "junction" and away < 0:
							away = int(q[0])
					pairs.append([int(a["id"]), int(b["id"]), away])
		var step: int = maxi(1, int(ceil(pairs.size() / float(int(_arg("pairs", "2"))))))
		for i in range(0, pairs.size(), step):
			n_pairs += 1
			for way in ["at", "away"]:
				var to: int = pairs[i][0] if way == "at" else pairs[i][2]
				if to < 0: continue
				for tier in [1, 2, 3]:
					for c in cases:
						Rules.GAT_ROCKETS = c[1]
						Rules.GAT_SALVO_S = c[2]
						Rules.GAT_LOAD_S = c[3]
						for ph in ([0.0, 0.25, 0.5, 0.75] if c[1] else [0.0]):
							var key := "%s|%s|T%d" % [c[0], way, tier]
							if not out.has(key): out[key] = []
							out[key].append(_leave(sim, pairs[i][0], pairs[i][1], to, tier, units, ph * float(c[2])))
	print("pairs %d, line of %.0f shown" % [n_pairs, Rules.shown_f(units)])
	for key in out:
		var a: Array = out[key]
		var sum := [0.0, 0.0, 0.0, 0.0, 0.0]
		var low := 1.0
		var dead := 0
		for x in a:
			for k in range(5): sum[k] += float(x[k])
			low = minf(low, float(x[0]))
			if float(x[0]) < 0.01: dead += 1
		print("%s | left %.0f%% (worst %.0f%%, wiped out %d of %d) | home %.0f%% | first %.0f%% | walk %.1f s | exposed %.1f s" % [key, 100.0 * sum[0] / a.size(), 100.0 * low, dead, a.size(),
				100.0 * sum[1] / a.size(), 100.0 * sum[2] / a.size(), sum[3] / a.size(), sum[4] / a.size()])
	quit()
func _leave(sim: Sim, gun: int, from: int, to: int, tier: int, units: float, cd: float) -> Array:
	sim.hordes.clear()
	sim.rockets.clear()
	sim.fights.clear()
	sim.events.clear()
	sim.fx_events.clear()
	sim.combat_losses.clear()
	sim.time = 0.0
	for n in sim.nodes:
		n["owner"] = ""
		n["streaming"] = {}
		n["transit"] = {}
		n["build_kind"] = ""
		n["units"] = 5000.0                             # nobody falls
		if n["structure"] in ["laser", "machinegoon"]: n["structure"] = "vat"
	var g: Dictionary = sim.nodes[gun]
	g["owner"] = "A"
	g["structure"] = "machinegoon"
	g["tier"] = tier
	g["cannon_cd"] = cd
	g["shot"] = {}
	var b: Dictionary = sim.nodes[from]
	b["owner"] = "B"
	b["units"] = units
	var h := sim.send(from, to, 1.0)
	if h.is_empty(): return [1.0, 0.0, 0.0, 0.0, 0.0]
	var c: Vector3 = b["pos"]
	var gp: Vector3 = g["pos"]
	var home := 0.0
	var first := -1.0
	var exposed := 0.0
	var ev := 0
	while sim.time < 25.0:
		var before: float = sim.combat_losses.get("B", 0.0)
		var air := sim.rockets.duplicate()
		sim.step(DT)
		var lost: float = float(sim.combat_losses.get("B", 0.0)) - before
		if lost > 0.0:
			var at: Vector3 = gp
			for r in air:
				if not r in sim.rockets: at = r["at"]
			if Rules.GAT_ROCKETS and at.distance_to(c) <= Rules.R: home += lost
		if Rules.GAT_ROCKETS and first < 0.0:
			var hits := sim.events.filter(func(e): return e["type"] == "rocket_hit")
			if hits.size() > 0 and sim.time > float(hits[0]["t"]) + 0.45: first = float(sim.combat_losses.get("B", 0.0))
		var alive: bool = h in sim.hordes
		var v: PackedVector3Array = [] if not alive else [Sim.sample(h, h["s"])[0]]
		var on := false
		if alive:
			var s: float = h["s"]
			while s >= h["s"] - Sim.chain_length(h):
				var q: Vector3 = Sim.sample(h, s)[0]
				if q.distance_to(c) <= Rules.R and q.distance_to(gp) <= Rules.GAT_ROCKET_REACH: on = true
				s -= 0.5
			if on: exposed += DT
		if not alive and (b["streaming"] as Dictionary).is_empty(): break
		if alive and not h["streaming"] and (Sim.sample(h, h["s"] - Sim.chain_length(h))[0] as Vector3).distance_to(c) > Rules.R: break
		if alive and v[0].distance_to(sim.nodes[to]["pos"]) < Rules.EXIT_R + 0.5 and h["state"] == "absorb": break
	var gone: float = float(sim.combat_losses.get("B", 0.0))
	return [maxf(0.0, 1.0 - gone / units), home / units, maxf(0.0, first if first >= 0.0 else gone) / units, sim.time, exposed]
