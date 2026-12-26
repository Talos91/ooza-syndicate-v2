extends SceneTree
## VAT ARMOUR check (2026-11-03):  Godot --headless --path . --script res://tests/armour_check.gd
## A captured T4 keeps its tier and climbs 1.0 -> 1.3 in 30 s; a captured T3 -> T2 climbs 1.0 -> 1.1 in 10 s; homes start
## at their tier's armour; garrison_div carries it. Uneven step sizes on purpose (the closed form must not drift).

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _init() -> void:
	var map := MapBuilder.load_map("res://maps/004-two-piers.json")
	var sim := Sim.new()
	sim.setup(map, MapBuilder.layout(map), {3: "A", 4: "B"}, {"A": "null", "B": "ember"}, 1)
	var home: Dictionary = sim.nodes[3]
	check(is_equal_approx(float(home["armour"]), float(Rules.ARMOUR_TIER[int(home["tier"])])),
			"home T%d starts at armour %.2f" % [home["tier"], home["armour"]])
	var t4: Dictionary = sim.nodes[1]
	var t2: Dictionary = sim.nodes[2]
	for pair in [[t4, 4], [t2, 3]]:
		var n: Dictionary = pair[0]
		n["owner"] = "A"
		n["structure"] = "vat"
		n["tier"] = pair[1]
	sim.step(0.05)
	sim._capture(t4, "B", 10.0)
	sim._capture(t2, "B", 10.0)
	check(int(t4["tier"]) == 4 and int(t2["tier"]) == 2, "capture: T4 stays T4, T3 drops to T2")
	check(float(t4["armour"]) == 1.0 and float(t2["armour"]) == 1.0, "capture: armour 1.0")
	var t0 := sim.time
	var marks := [5.0, 9.9, 10.05, 20.0, 29.9, 30.05, 40.0]
	var steps := [0.05, 0.016, 0.033, 0.05, 0.1]
	var k := 0
	for m in marks:
		while sim.time - t0 < m:
			sim.step(steps[k % steps.size()])
			k += 1
		print("t+%5.2f s  T4 armour %.4f  T2 armour %.4f  T4 garrison_div %.3f" % [sim.time - t0, t4["armour"], t2["armour"], sim.garrison_div(t4)])
		if m == 9.9:
			check(float(t2["armour"]) < 1.1, "T2 still below 1.1 just before 10 s")
		if m == 10.05:
			check(is_equal_approx(float(t2["armour"]), 1.1), "T2 at 1.1 after 10 s")
		if m == 29.9:
			check(float(t4["armour"]) < 1.3, "T4 still below 1.3 just before 30 s")
		if m == 30.05:
			check(is_equal_approx(float(t4["armour"]), 1.3), "T4 at 1.3 after 30 s")
	check(is_equal_approx(float(t4["armour"]), 1.3) and is_equal_approx(float(t2["armour"]), 1.1), "capped at the tier value")
	check(sim.garrison_div(t4) >= 1.3 - 0.0001, "garrison_div includes the armour")
	# 0.35.0 (Daniele 2026-12-26): the numbers, the Gooket's own table, who has none, and the swap
	var caps := func(n: Dictionary, st: String, tiers: Array) -> Array:
		n["structure"] = st
		return tiers.map(func(t):
			n["tier"] = t
			return sim.armour_cap(n))
	check(caps.call(t2, "vat", [1, 2, 3, 4]) == [1.0, 1.1, 1.2, 1.3], "vat T1-T4: 1.0 / 1.1 / 1.2 / 1.3")
	check(caps.call(t2, "machinegoon", [1, 2, 3]) == [1.1, 1.2, 1.3], "Gooket Launcher T1-T3: 1.1 / 1.2 / 1.3")
	check(caps.call(t2, "laser", [1, 3]) == [1.0, 1.0] and caps.call(t2, "forge", [1, 3]) == [1.0, 1.0], "laser and juicer: none")
	for st in ["vat", "machinegoon", "laser", "forge"]:
		var was: String = t2["relay"]
		t2["relay"] = "lift"
		check(caps.call(t2, st, [1, 2, 3]) == [1.0, 1.0, 1.0], "a relay node has no armour (%s)" % st)
		t2["relay"] = was
	t2["owner"] = ""
	check(caps.call(t2, "vat", [3]) == [1.0] and caps.call(t2, "machinegoon", [3]) == [1.0], "neutral: none")
	t2["owner"] = "B"
	var kept := func(st: String, tier: int, secs: float) -> float:
		t2["structure"] = st
		t2["tier"] = tier
		var until := sim.time + secs
		while sim.time < until: sim.step(0.05)
		return snappedf(float(t2["armour"]), 0.001)
	check(kept.call("vat", 2, 15.0) == 1.1, "vat T2 full: 1.1")
	var a: float = kept.call("machinegoon", 2, 5.0)
	check(a > 1.14 and a < 1.16, "swapped to a Gooket T2 it climbs on from 1.1 (%.3f after 5 s)" % a)
	check(kept.call("machinegoon", 2, 6.0) == 1.2, "... to 1.2")
	check(kept.call("vat", 2, 0.05) == 1.1, "swapped back to a vat T2 it is cut to 1.1")
	var gat: Dictionary = t2
	gat["structure"] = "machinegoon"
	gat["tier"] = 3
	while float(gat["armour"]) < 1.2999: sim.step(0.05)
	check(is_equal_approx(sim.garrison_div(gat) / (sim.skill_div(gat) * sim.forge_defence(gat["owner"])), 1.3), "a full Gooket T3 takes 1.3 times less")
	sim._capture(gat, "A", 10.0)
	check(float(gat["armour"]) == 1.0 and int(gat["tier"]) == 2 and is_equal_approx(float(gat["armour_cap"]), sim.armour_cap(gat)), "a captured Gooket starts again at 1.0")
	var net: Node = load("res://scripts/net.gd").new()
	var snap: Dictionary = net.snapshot(sim, true)
	net.free()
	check((snap["nodes"] as Array).all(func(n): return n.has("armour") and n.has("armour_cap")), "online: the snapshot carries armour and its cap (as before 0.35.0)")
	print("armour_check: %d failure(s)" % failures)
	quit(1 if failures else 0)
