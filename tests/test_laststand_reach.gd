extends SceneTree
## LAST STAND NEVER CUTS THE MAP (Daniele 2026-12-02, after 0.30.5 staging: "in last stand again happened that the map ended up
## with nodes remaining impossible to cross or relay blocking permanently access to parts of the map, this should never happen").
## Sweeps every MapPool.POOL3 map x SEEDS seeds through the 3.0 Last Stand (Rules.quota: the ring launches from 4:00, then the
## Very Last Stand from 6:00 to the end) and, after every launch, checks that every platform still standing that can launch
## (relays and junctions never launch in a quota match) is still joined to every other one, both ways. A deck joins its two
## platforms when it is a fixed deck or joint, or when it is a relay's deck and that relay can never be left a dead end: in every
## state it can rest in (a retract: out - only its owner retracts it and he can put it back; a switch / rotation: each state, as a
## neutral relay stays where it was left) one of its decks open in that state, or a fixed deck, leads to a standing platform, so
## a line can always walk onto it, take it and fire it. A relay resting on a state whose platforms all launched holds its other
## decks closed for good ("relay blocking permanently access to parts of the map"): its decks join nothing. Independent of
## Sim's own check (it reads only the map's decks and states, and Sim.relay_cut: a held relay rests nowhere else).
## The stricter rule of 2026-12-17 (every node, whatever state the relays rest in) is tests/test_connectivity.
##   Godot --headless --path . --script res://tests/test_laststand_reach.gd [-- seeds=N]     Exit code 0 = all passed.

var failures := 0
var checks := 0
var SEEDS := 40


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		if failures <= 400:
			print("FAIL  " + what)


func _initialize() -> void:
	_run.call_deferred()


static func _is_fixed(e: Dictionary) -> bool:
	return not e["retracts"] and str(e["state"]) == "" and str(e.get("proto", "")) == ""


static func relay_alive(sim: Sim, c: int) -> bool:
	## Can relay c never be left a dead end? (see the header)
	var n: Dictionary = sim.nodes[c]
	var states: Array = sim.relay_states(n)
	var rest: Array = [0] if (n["relay"] == "retract" or states.is_empty()) else range(states.size())
	if sim.relay_cut(c):                                # 12-17 (no node is ever cut off): a held relay stays in the state it is in
		rest = [int(n["relay_index"])]
	for idx in rest:
		var ok := false
		for i in range(sim.edges.size()):
			var e: Dictionary = sim.edges[i]
			if e["a"] != c and e["b"] != c:
				continue
			var far: int = e["b"] if e["a"] == c else e["a"]
			if sim.collapsed.get(far, false):
				continue
			if _is_fixed(e) or (sim.edge_controller.get(i, -1) == c and sim._edge_open_at(i, idx)):
				ok = true
		if not ok:
			return false
	return true


static func joined(sim: Sim) -> Dictionary:
	## node id -> part number over the standing map.
	var alive := {}
	var part := {}
	for start in range(sim.nodes.size()):
		if sim.collapsed.get(start, false) or part.has(start):
			continue
		part[start] = start
		var grew := true
		while grew:
			grew = false
			for i in range(sim.edges.size()):
				var e: Dictionary = sim.edges[i]
				var a: int = e["a"]
				var b: int = e["b"]
				if sim.collapsed.get(a, false) or sim.collapsed.get(b, false) or part.has(a) == part.has(b):
					continue
				if (part.has(a) and part[a] != start) or (part.has(b) and part[b] != start):
					continue
				if not _is_fixed(e):
					var c: int = sim.edge_controller.get(i, -1)
					if c < 0 and not sim._edge_open_at(i, 0):
						continue
					if c >= 0:
						if sim.collapsed.get(c, false):
							continue
						if not alive.has(c):
							alive[c] = relay_alive(sim, c)
						if not alive[c]:
							continue
				part[a] = start
				part[b] = start
				grew = true
	return part


static func cut_report(sim: Sim) -> String:
	## "" when every standing launchable platform reaches every other; otherwise the first cut found.
	var targets := []
	for n in sim.nodes:
		if not sim.collapsed.get(n["id"], false) and Sim.launchable(n):
			targets.append(n["id"])
	var part := joined(sim)
	for b in targets:
		if part[b] != part[targets[0]]:
			return "%d cannot reach %d (standing %s)" % [targets[0], b, str(targets)]
	return ""


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			SEEDS = int(a.substr(6))
	Rules.quota = true                                  # the 3.0 defaults (test_rules3._rules3)
	Rules.JOINTS = true
	Rules.RELAY_SET = true
	var maps := 0
	var runs := 0
	var bad_runs := 0
	var bad_maps := {}
	var launches := 0
	var homes_early := {}                               # (information) runs where a home launched before another platform
	var waits := 0
	for path in MapPool.all():
		var code: String = str(path).get_file().substr(0, 4)
		if not code in MapPool.POOL3:
			continue
		var m := MapBuilder.load_map(path)
		if not m.has("layout"):
			continue
		maps += 1
		var md: String = m["modes"][0]
		var seats := {}
		for s in m["seats"][md]:
			seats[int(s["node"])] = s["seat"]
		for seed in range(1, SEEDS + 1):
			var sim := Sim.new()
			sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember"}, seed)
			runs += 1
			var first := cut_report(sim)
			check(first == "", "%s seed %d: the map is whole before the Last Stand (%s)" % [code, seed, first])
			sim.time = Rules.LAST_STAND_TIME - 0.25
			var seen := 0
			var bad := ""
			var guard := 0
			var waited := {}
			while not sim.over and guard < 2000:
				sim.step(0.5)
				guard += 1
				for n in sim.nodes:
					if sim.launch_waits(n["id"]):
						waited[n["id"]] = true
				if sim.collapsed.size() != seen:
					launches += sim.collapsed.size() - seen
					seen = sim.collapsed.size()
					var why := cut_report(sim)
					if why != "" and bad == "":
						bad = "t %.1f after %d launches: %s" % [sim.time, seen, why]
			check(sim.last_stand_active, "%s seed %d: the Last Stand ran" % [code, seed])
			waits += waited.size()
			var stuck: Array = waited.keys().filter(func(id): return not sim.collapsed.get(id, false))
			check(stuck.is_empty() or sim.quota_reason == "unreachable" or sim.end_reason == "knockout",   # (END RULES 12-11: a seat
					# whose last platform launched is out at once - a KNOCKOUT ends the match before the rest launch)
					"%s seed %d: every platform that WAITED launched later (still standing %s, end '%s')" % [code, seed, str(stuck), sim.quota_reason])
			check(bad == "", "%s seed %d (%s): every standing platform stays reachable - %s" % [code, seed, sim.last_stand_method, bad])
			var home_seen := false
			for e in sim.events:
				if e["type"] != "launch":
					continue
				var home: bool = int(e["node"]) in sim.homes.values()
				if home_seen and not home:
					homes_early[code] = int(homes_early.get(code, 0)) + 1
					break
				home_seen = home_seen or home
			if bad != "":
				bad_runs += 1
				bad_maps[code] = int(bad_maps.get(code, 0)) + 1

	check(maps == MapPool.POOL3.size(), "every POOL3 map swept (%d of %d)" % [maps, MapPool.POOL3.size()])
	print("SWEEP %d maps x %d seeds = %d runs, %d launches checked, %d platforms waited; %d runs cut the map%s" % [maps, SEEDS, runs, launches, waits, bad_runs,
			(": " + str(bad_maps)) if not bad_maps.is_empty() else ""])
	print("INFO  runs where a home launched before another platform (held: its launch would have cut the map): %s" % str(homes_early))
	print("%d checks, %d failed" % [checks, failures])
	print("ALL PASSED" if failures == 0 else "FAILURES")
	quit(0 if failures == 0 else 1)
