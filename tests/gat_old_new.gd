extends SceneTree
## GOOKET old against new, same maps, seats and seeds, Expert AIs:  --script res://tests/gat_old_new.gd -- maps=Y-06,Y-17 seeds=4
func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="): return a.substr(k.length() + 1)
	return d
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	for code in _arg("maps", "Y-06").split(","):
		var path := ""
		for p in MapPool.all():
			if p.get_file().begins_with(code): path = p
		var m := MapBuilder.load_map(path)
		var seats := {}
		for s in m["seats"]["1v1"]: seats[int(s["node"])] = s["seat"]
		for k in range(int(_arg("seeds", "4"))):
			for o in [true, false]:
				var sim: Sim = load("res://tests/gat_old_sim.gd").new() if o else Sim.new()
				sim.ai_builds = true
				sim.setup(m, MapBuilder.layout(m), seats, {"A": ["vex", "null", "bloom", "ember"][k % 4], "B": ["ember", "solar", "vex", "bloom"][k % 4]}, 900 + k)
				var ais := [SeatAI.new("A", 2.5, "Expert"), SeatAI.new("B", 2.5, "Expert")]
				var gat_s := 0.0
				var taken := 0
				var was := {}
				while not sim.over and sim.time < 600.0:
					for x in ais: x.think(sim, 0.1)
					sim.step(0.1)
					sim.fx_events.clear()
					for n in sim.nodes:
						var g: bool = n["structure"] == "machinegoon" and n["owner"] != ""
						if g: gat_s += 0.1
						if was.has(n["id"]) and was[n["id"]] != n["owner"]: taken += 1
						if g: was[n["id"]] = n["owner"]
						else: was.erase(n["id"])
				var kills := 0.0
				var salvos := {}
				var hits := 0
				for e in sim.events:
					if e["type"] == "rocket_hit":
						kills += e["kills"]
						hits += 1
				print("ROW|%s|%d|%s|%s|%.0f|%.0f|%d|%.0f|%d" % [code, k, "old" if o else "new", sim.winner, sim.time, gat_s, hits, kills / 5.0, taken])
	quit()
