extends "res://tests/test_gat_rockets.gd"
## GOOKET old (tests/gat_old_sim.gd, 9c9160d1) against new: sim units killed by one T1-T3 salvo on 1, 2 and 4 walking lines, short and long.
##   --headless --script res://tests/gat_salvo_study.gd
var old := false
func _sim(seed_value := 5) -> Sim:
	var m := MapBuilder.load_map(MAP)
	var seats := {}
	for s in m["seats"]["1v1"]: seats[int(s["node"])] = s["seat"]
	var sim: Sim = load("res://tests/gat_old_sim.gd").new() if old else Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember"}, seed_value)
	return sim
func _run() -> void:
	var s0 := _sim()
	for n in s0.nodes:
		if n["node_kind"] == "common" and not n["id"] in s0.homes.values():
			var nb := []
			for l in s0.adj[n["id"]]:
				if s0.is_edge_open(l[1]): nb.append(int(l[0]))
			if nb.size() > ways.size():
				gun = n["id"]
				ways = nb
	print("gun %d, ways %s" % [gun, ways])
	for tier in [1, 2, 3]:
		for lines in [1, 2, 4]:
			for units in [25.0, 50.0, 200.0]:
				var out := []
				for o in [true, false]:
					old = o
					var sum := 0.0
					var shot := 0
					for k in range(8):                    # the head at 8 distances when the salvo leaves
						var f := _fresh(tier)
						var sim: Sim = f[0]
						for i in range(lines):
							var h := _line(sim, "B", ways[i % ways.size()], gun, gun, 11.0 - k * 0.5 - (i / ways.size()) * 0.5, units)
							h["speed"] = 1.0
						sim.step(DT)
						shot += sim.rockets.size()
						f[1]["cannon_cd"] = 99.0
						_steps(sim, 1.7)
						for e in sim.events:
							if e["type"] == "rocket_hit": sum += e["kills"]
					out.append([sum / 8.0, shot / 8.0])
				print("ROW T%d | %d x %d units | old %.1f (%.1f rockets) | new %.1f (%.1f rockets)" % [tier, lines, units / 5.0, out[0][0] / 5.0, out[0][1], out[1][0] / 5.0, out[1][1]])
	quit()
