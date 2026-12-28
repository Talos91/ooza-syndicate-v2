extends SceneTree
## Counts for the full turn (rotor) / away 5 s (switch) rule (Daniele 2026-12-28), a table per map of the pool with a switch or a rotor. Not a test.
##   Godot --headless --path . --script res://tests/relay_full_count.gd -- --no-telemetry --no-account seeds=6 matches=1 maps=Y-06
##  WHOLE  with every platform standing: relay positions (all combinations) in which a tap would split the map
##  LS     per Last Stand (both), relays taken and tapped at random: seconds a standing relay's next tap is a full turn / seconds it stands;
##         taps that turned fully / all taps
##  EMPTY  launches after which a standing relay's present position has no bridge left to a standing platform while the other has one
##         (join: the map was split at that moment and the other position joined it)
##  LOST   the other way round: a normal tap that left the relay without a bridge
const C := preload("res://tests/test_connectivity.gd")


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _initialize() -> void:
	_run.call_deferred()


func _load(path: String, seed: int, f := ["null", "ember"]) -> Sim:
	var m := MapBuilder.load_map(path)
	var seats := {}
	for s in m["seats"][m["modes"][0]]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": f[0], "B": f[1]}, seed)
	return sim


static func bridges(sim: Sim, r: int, index: int) -> int:
	return sim.controlled_edges(r).filter(func(i): return sim._edge_open_at(i, index) and not sim.collapsed.get(sim.edges[i]["a"], false) \
			and not sim.collapsed.get(sim.edges[i]["b"], false)).size()


func _look(sim: Sim, movers: Array, t: Dictionary, dt: float, known: Dictionary) -> void:
	var fresh: bool = sim.collapsed.size() != int(known.get("n", 0))
	known["n"] = sim.collapsed.size()
	for r in movers:
		if sim.collapsed.get(r, false):
			continue
		var n: Dictionary = sim.nodes[r]
		var full := sim.relay_cut(r)
		t["up"] += dt
		t["full_s"] += dt if full else 0.0
		if full:
			known["any"] = true
		var odd: bool = n["relay_phase"] != "" and sim.relay_sign(n) != ""
		if odd and not known.get("odd%d" % r, false):
			t["tf"] += 1
		known["odd%d" % r] = odd
		var here: bool = not sim.relay_is_away(n) and bridges(sim, r, n["relay_index"]) == 0 and bridges(sim, r, sim.relay_next_index(n)) > 0
		if here and not known.get(r, false):
			if fresh:
				t["empty"] += 1
				var rest := C.rest_of(sim)
				var cut := C.cut_off(sim, rest).size()
				rest[r] = sim.relay_next_index(n)
				if cut > C.cut_off(sim, rest).size():
					t["join"] += 1
			else:
				t["lost"] += 1
		known[r] = here


func _run() -> void:
	var seeds := int(_arg("seeds", "6"))
	var matches := int(_arg("matches", "1"))
	var only := _arg("maps", "")
	print("ROW map|relays|whole|ls n|full s %|matches with it|taps full|taps|empty|join|lost|| AI matches: full s %|taps full|taps|empty|join|lost")
	for path in MapPool.all():
		var code: String = path.get_file().substr(0, 4)
		if not code in MapPool.POOL3 or (only != "" and not code in only.split(",")):
			continue
		var s := _load(path, 1)
		var movers: Array = s._relay_movers().filter(func(r): return s.nodes[r]["relay"] in Rules.RELAY_FULL_TURN + Rules.RELAY_BRIEF)
		if movers.is_empty():
			continue
		var whole := []
		for bits in range(1 << movers.size()):
			for k in range(movers.size()):
				s.nodes[movers[k]]["relay_index"] = (bits >> k) & 1
			for r in movers:
				if s.relay_cut(r):
					whole.append("%d at %d" % [r, bits])
		var row := [code, movers.map(func(r): return "%d %s" % [r, s.nodes[r]["relay"]]), whole]
		for kind in ["random", "AI"]:
			var t := {"up": 0.0, "full_s": 0.0, "empty": 0, "join": 0, "lost": 0, "games": 0, "with": 0, "tf": 0, "taps": 0}
			for seed in range(1, (seeds if kind == "random" else matches) + 1):
				var known := {}
				var rng := RandomNumberGenerator.new()
				rng.seed = seed * 7919 + 13
				var fac := ["vex", "null", "bloom", "ember", "solar"]
				var sim := _load(path, seed, ["null", "ember"] if kind == "random" else [fac[seed % 5], fac[(seed + 2) % 5]])
				var ais := {}
				if kind == "random":
					for n in sim.nodes:
						var da: float = (n["pos"] as Vector3).distance_to(sim.nodes[sim.homes["A"]]["pos"])
						var db: float = (n["pos"] as Vector3).distance_to(sim.nodes[sim.homes["B"]]["pos"])
						n["owner"] = "A" if da < db - 0.01 or (absf(da - db) <= 0.01 and n["id"] % 2 == 0) else "B"
						n["units"] = 40.0
					sim.time = Rules.LAST_STAND_TIME - 1.0
				else:
					for x in ["A", "B"]:
						ais[x] = SeatAI.new(x, 2.5, "Expert")
				var dt := 0.25 if kind == "random" else 0.1
				while not sim.over and sim.time < Rules.MATCH_HARD_END + 5.0:
					if kind == "random":
						sim.quota.clear()
						if rng.randf() < 0.1:              # a tap about every 2.5 s
							var r: int = movers[rng.randi_range(0, movers.size() - 1)]
							if not sim.collapsed.get(r, false):
								if sim.nodes[r]["owner"] == "":
									sim.nodes[r]["owner"] = "A"
								sim.fire_relay(r)
					sim.step(dt)
					for x in ais:
						if not sim.is_out(x):
							ais[x].think(sim, dt)
					if sim.last_stand_active and not sim.over:
						_look(sim, movers, t, dt, known)
				for e in sim.events:
					if e["type"] == "relay_fired" and float(e["t"]) >= Rules.LAST_STAND_TIME:
						t["taps"] += 1
				t["games"] += 1
				t["with"] += 1 if known.get("any", false) else 0
			row.append_array([t["games"], snappedf(100.0 * t["full_s"] / maxf(t["up"], 0.01), 0.1), t["with"], t["tf"], t["taps"], t["empty"], t["join"], t["lost"]])
		print("ROW " + "|".join(row.map(func(x): return str(x))))
	quit()
