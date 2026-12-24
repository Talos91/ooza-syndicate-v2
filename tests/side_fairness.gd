extends SceneTree
## SIDE FAIRNESS probe (map-y06-diagonal 2026-12-24; a dev tool, not a suite). AI vs AI, the same AI and faction in both seats (the
## five factions in turn), every seed played TWICE with the seats on swapped homes: a map side that wins more shows as `home` wins,
## a seat-letter bias (A thinks first) as `seat` wins. Also how long the retracting decks were away, and whether any home was ever cut
## off from the SPECIAL T4 over the decks that were open.
##   Godot --headless --path . --script res://tests/side_fairness.gd -- files=res://maps4/a.json,.. seeds=20 [seed0=0] [level=Expert] [out=<jsonl>]
const FACS := ["vex", "null", "bloom", "ember", "solar"]
const DT := 0.1


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _initialize() -> void:
	_run.call_deferred()


func _linked(sim: Sim, from: int, to: int) -> bool:
	var seen := {from: true}
	var q := [from]
	while not q.is_empty():
		var x: int = q.pop_back()
		if x == to:
			return true
		for ei in range(sim.edges.size()):
			var e: Dictionary = sim.edges[ei]
			if (e["a"] == x or e["b"] == x) and sim.is_edge_open(ei):
				var y: int = e["b"] if e["a"] == x else e["a"]
				if not seen.has(y) and not sim.collapsed.get(y, false):
					seen[y] = true
					q.append(y)
	return false


func _play(path: String, s: int, swap: bool, level: String) -> Dictionary:
	var sv := 7000 + s * 7919
	seed(sv)
	var m: Dictionary = MapBuilder.load_map(path)
	var homes := []
	var seats := {}
	for x in m["seats"]["1v1"]:
		var st: String = str(x["seat"])
		homes.append(int(x["node"]))                    # homes[0] = the baked seat A's home
		if swap:
			st = "B" if st == "A" else "A"
		x["seat"] = st
		seats[int(x["node"])] = st
	var fac: String = FACS[s % FACS.size()]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": fac, "B": fac}, sv)
	var ais := [SeatAI.new("A", 2.5, level), SeatAI.new("B", 2.5, level)]
	for ai in ais:                                       # the AI's own stream follows the HOME, so the swapped match mirrors it
		var at_home0: bool = (ai.seat == "A") != swap
		ai.rng.seed = hash("%d-%d" % [0 if at_home0 else 1, sv])
		ai._t = ai.rng.randf() * ai.period
	var t4 := -1
	for n in sim.nodes:
		if Sim.is_special(n):
			t4 = n["id"]
	var ret := []
	for ei in range(sim.edges.size()):
		if sim.edges[ei]["retracts"]:
			ret.append(ei)
	var run := {}
	var top := {}
	var tot := {}
	var ls := -1.0
	var k := 0
	while not sim.over:
		for ai in ais:
			ai.think(sim, DT)
		sim.step(DT)
		k += 1
		if ls < 0.0 and sim.last_stand_active:
			ls = sim.time
		if k % 5 != 0 or ls >= 0.0:                       # twice a second, before platforms start to fall
			continue
		var now := {}
		var shut := 0
		for ei in ret:
			if not sim.is_edge_open(ei):
				now["deck %d-%d" % [sim.edges[ei]["a"], sim.edges[ei]["b"]]] = true
				shut += 1
		if shut == ret.size():
			now["all"] = true
		for h in homes:
			if not _linked(sim, h, t4):
				now["home %d cut from T4" % h] = true
		for key in now:
			tot[key] = float(tot.get(key, 0.0)) + 0.5
			run[key] = float(run.get(key, 0.0)) + 0.5
			top[key] = maxf(float(top.get(key, 0.0)), run[key])
		for key in run:
			if not now.has(key):
				run[key] = 0.0
	var w := str(sim.winner)
	var home := ""
	for h in seats:
		if seats[h] == w:
			home = "home0" if h == homes[0] else "home1"
	return {"map": path.get_file().get_basename(), "seed": s, "swap": swap, "fac": fac, "winner": w, "home": home, "t": snappedf(sim.time, 0.1),
			"ls": ls, "away": tot, "longest": top}


func _run() -> void:
	Rules.quota = true                                   # the 3.0 defaults (test_rules3._rules3)
	Rules.JOINTS = true
	Rules.RELAY_SET = true
	var t0 := Time.get_ticks_msec()
	var f: FileAccess = null
	if _arg("out", "") != "":
		f = FileAccess.open(_arg("out", ""), FileAccess.WRITE)
	var n := 0
	for path in _arg("files", "res://maps4/Y-06-strait-2.json").split(","):
		for s in range(int(_arg("seed0", "0")), int(_arg("seed0", "0")) + int(_arg("seeds", "20"))):
			for swap in [false, true]:
				var r := _play(path, s, swap, _arg("level", "Expert"))
				n += 1
				if f != null:
					f.store_line(JSON.stringify(r))
					f.flush()
	print("SIDE DONE %d matches in %.0f s" % [n, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()
