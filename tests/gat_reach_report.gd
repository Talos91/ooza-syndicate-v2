extends SceneTree
## GOO ROCKETS: on every pool map, which neighbours the Googatling reaches at 7.6 m (today) and 11.4 m (rockets), for every node that can hold
## one: the neighbour's platform (rim, R 7.6), its route ring (6.08 m: lines walk it from the door to the bridge) and its doors (2.2 m).
##   Godot --headless --path . --script res://tests/gat_reach_report.gd
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var worst := {}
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
		var res := {}
		for reach in [7.6, 11.4]:
			var rim := 0
			var ring := 0
			var door := 0
			var home := 0
			var cover := 0.0
			var guns := {}
			for a in sim.nodes:
				if not "machinegoon" in a["buildable"] and a["structure"] != "machinegoon": continue
				for b in sim.nodes:
					if a["id"] == b["id"]: continue
					var d: float = (a["pos"] as Vector3).distance_to(b["pos"])
					if d - Rules.R < reach:
						rim += 1
						guns[a["id"]] = true
						if b["id"] in sim.homes.values(): home += 1
					var c := 0
					for i in range(72):
						if (a["pos"] as Vector3).distance_to(b["pos"] + Vector3(cos(TAU * i / 72.0), 0, sin(TAU * i / 72.0)) * Rules.BRAWL_RING) <= reach: c += 1
					if c > 0: ring += 1
					cover = maxf(cover, c / 72.0)
					for s in [1.0, -1.0]:
						if (a["pos"] as Vector3).distance_to(b["pos"] + Rules.front_dir() * Rules.EXIT_R * s) <= reach:
							door += 1
							break
			res[reach] = [rim, ring, door, home, cover, guns.size()]
		var dmin := INF
		var able := 0
		for a in sim.nodes:
			if "machinegoon" in a["buildable"] or a["structure"] == "machinegoon": able += 1
			for b in sim.nodes:
				if a["id"] < b["id"]: dmin = minf(dmin, (a["pos"] as Vector3).distance_to(b["pos"]))
		print("%s nodes %d can %d closest %.1f | 7.6: rim %d ring %d door %d | 11.4: guns %d rim %d (home %d) ring %d door %d cover %.0f%%" % [p.get_file().substr(0, 4), sim.nodes.size(), able, dmin,
				res[7.6][0], res[7.6][1], res[7.6][2], res[11.4][5], res[11.4][0], res[11.4][3], res[11.4][1], res[11.4][2], res[11.4][4] * 100.0])
	quit()
