extends "res://tests/test_gat_rockets.gd"
## GOOKET LOAD old (8 / 14 / 20) against now (Rules.MACHINEGOON_RATE), same code otherwise (Daniele 2026-12-28: "push all number up a bit").
##   --headless --script res://tests/gat_rate_study.gd -- what=salvo | what=storm | maps=Y-06 seeds=6
const OLD := {1: 8.0, 2: 14.0, 3: 20.0}
var now: Dictionary


func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="): return a.substr(k.length() + 1)
	return d


func _run() -> void:
	now = Rules.MACHINEGOON_RATE.duplicate()
	if _arg("what", "") == "":
		_matches()
	else:
		_pick_gun()
		if _arg("what", "") == "salvo": _salvos()
		else: _storm()
	quit()


func _pick_gun() -> void:
	var s0 := _sim()
	for n in s0.nodes:
		if n["node_kind"] == "common" and not n["id"] in s0.homes.values():
			var nb := []
			for l in s0.adj[n["id"]]:
				if s0.is_edge_open(l[1]): nb.append(int(l[0]))
			if nb.size() > ways.size():
				gun = n["id"]
				ways = nb


func _salvos() -> void:                                       # shown units one salvo kills on one long line
	for tier in now:
		var out := []
		for r in [OLD, now]:
			Rules.MACHINEGOON_RATE = r
			var sim := _sim()
			_quiet(sim)
			var g := _gun(sim, tier)
			if not r.has(tier): continue
			var h := _line(sim, "B", ways[0], gun, gun, 8.0, 300.0)
			h["speed"] = 1.0
			sim.step(DT)
			g["cannon_cd"] = 99.0
			_steps(sim, 1.7)
			out.append((300.0 - float(h["units"])) / 5.0)
		print("SALVO T%d %s" % [tier, out])


func _storm() -> void:                                        # the smallest order (shown) that takes a Gooket with its garrison full or half
	for tier in ([3] if _arg("tiers", "") == "3" else [1, 2, 3]):
		for fill in [0.5, 1.0]:
			for from_n in [1, 2, 3]:                      # over one bridge, or shared over so many
				var out := []
				for r in [OLD, now]:
					Rules.MACHINEGOON_RATE = r
					var need := -1
					for size in range(20, 801, 20) if tier == 3 else range(10, 401, 10):
						var sim := _sim()
						_quiet(sim)
						var g := _gun(sim, tier)
						g["units"] = Sim.gat_cap(g) * fill
						g["armour"] = float(Rules.ARMOUR_GAT[tier])
						g["armour_from"] = g["armour"]
						g["armour_cap"] = g["armour"]
						for i in range(from_n):
							var src: Dictionary = sim.nodes[ways[i]]
							src["owner"] = "B"
							src["structure"] = "vat"
							src["tier"] = 4
							src["units"] = size * 5.0 / from_n
							if not sim.send(ways[i], gun, 1.0): print("NO SEND")
							src["units"] = 0.0 if src["streaming"].is_empty() else src["units"]
						for i in range(int(180.0 / DT)):
							sim.step(DT)
							sim.fx_events.clear()
							if g["owner"] == "B" or (sim.hordes.is_empty() and i > 100): break
						if g["owner"] == "B":
							need = size
							break
					out.append(need)
				print("STORM T%d garrison %d shown, %d way(s): old %d, now %d" % [tier, Rules.CAPS[tier] * fill / 5.0, from_n, out[0], out[1]])


func _matches() -> void:
	for code in _arg("maps", "Y-06").split(","):
		var path := ""
		for p in MapPool.all():
			if p.get_file().begins_with(code): path = p
		var m := MapBuilder.load_map(path)
		var seats := {}
		for s in m["seats"]["1v1"]: seats[int(s["node"])] = s["seat"]
		for k in range(int(_arg("seeds", "6"))):
			for v in ["old", "new"]:
				Rules.MACHINEGOON_RATE = OLD if v == "old" else now
				var sim := Sim.new()
				sim.ai_builds = true
				sim.setup(m, MapBuilder.layout(m), seats, {"A": ["vex", "null", "bloom", "ember"][k % 4], "B": ["ember", "solar", "vex", "bloom"][k % 4]}, 900 + k)
				var ais := [SeatAI.new("A", 2.5, "Expert"), SeatAI.new("B", 2.5, "Expert")]
				var gat := {"A": 0.0, "B": 0.0}
				var taken := 0
				var was := {}
				while not sim.over and sim.time < 600.0:
					for x in ais: x.think(sim, 0.1)
					sim.step(0.1)
					sim.fx_events.clear()
					for n in sim.nodes:
						var g: bool = n["structure"] == "machinegoon" and n["owner"] != ""
						if g: gat[n["owner"]] += 0.1
						if was.has(n["id"]) and was[n["id"]] != n["owner"]: taken += 1
						if g: was[n["id"]] = n["owner"]
						else: was.erase(n["id"])
				var kills := 0.0
				var hits := 0
				for e in sim.events:
					if e["type"] == "rocket_hit":
						kills += e["kills"]
						hits += 1
				print("ROW|%s|%d|%s|%s|%.0f|%.1f|%.1f|%d|%.0f|%d" % [code, k, v, sim.winner, sim.time, gat["A"], gat["B"], hits, kills / 5.0, taken])
