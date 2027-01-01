extends "res://tests/test_gat_rockets.gd"
## PIVOT (a vat becomes a Gooket of its level for 15 s), HALO's vats, AEGIS's reach, the T4 Gooket (Daniele 2026-12-28).
##   Godot --headless --path . --script res://tests/test_pivot.gd        Exit code 0 = all passed.  -- table: kills by tier and lines
func _aeg(fac := "solar", skill := "pivot") -> Sim:
	var m := MapBuilder.load_map(MAP)
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": fac, "B": "ember"}, 5, {"A": {"active": skill}})
	_quiet(sim)
	sim.skill_cd["A"] = {}
	return sim


func _vat(sim: Sim, id: int, tier: int, seat := "A", units := 60.0) -> Dictionary:
	var n: Dictionary = sim.nodes[id]
	n["owner"] = seat
	n["structure"] = "vat"
	n["tier"] = tier
	n["units"] = units
	n["armour"] = float(Rules.ARMOUR_TIER[tier])
	n["armour_from"] = n["armour"]
	n["armour_cap"] = n["armour"]
	Sim._sync_legacy(n)
	return n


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
	if "table" in OS.get_cmdline_user_args():
		_table()
		quit()
		return
	# the pools
	check("pivot" in Rules.ACTIVE_SKILLS and not "fortify" in Rules.ACTIVE_SKILLS, "Pivot stands in Brace's place")
	check(Rules.active_id("fortify") == "pivot" and load("res://scripts/net.gd")._clean_loadout({"active": "fortify"}).get("active", "") == "pivot", "a saved or sent Brace becomes Pivot")
	# each tier: there and back
	for t in [1, 2, 3, 4]:
		var sim := _aeg("null")
		var n := _vat(sim, gun, t)
		var arm := float(n["armour"])
		check(sim.can_turn(n) == "" and sim.cast("A", "active", gun), "T%d: cast on an own vat" % t)
		check(n["structure"] == "machinegoon" and n["tier"] == t and n["units"] == 60.0 and n["owner"] == "A", "T%d: a Gooket of its level at once, garrison and owner kept" % t)
		check(Sim.rocket_count(n) == [1, 2, 4, 6][t - 1], "T%d: %d rockets" % [t, Sim.rocket_count(n)])
		var rate: float = Rules.PROD[t] * Rules.stat("null", "production")
		check(is_equal_approx(sim.production(n), rate) and is_equal_approx(sim.gat_rate(n), rate), "T%d: it keeps the vat's normal rate, no bonus (%.2f)" % [t, rate])
		check(sim.can_build(gun, "A", "vat") != "" and sim.can_upgrade(gun, "A") != "", "T%d: no build, no upgrade meanwhile" % t)
		check(is_equal_approx(sim.reach_of(n), Sim.gat_reach()), "T%d: another faction's reach is the normal one" % t)
		_steps(sim, 14.8)
		check(n["structure"] == "machinegoon" and sim.turned_left(n) == 1, "T%d: still a Gooket at 14.8 s" % t)
		check(absf(float(n["units"]) - minf(Rules.CAPS[t], 60.0 + rate * 14.8)) < rate * 0.2, "T%d: the units made meanwhile are in its count (60 -> %.1f)" % [t, n["units"]])
		_steps(sim, 0.3)
		check(n["structure"] == "vat" and n["tier"] == t and not Sim.turned(n) and n["owner"] == "A", "T%d: a vat of its level again after 15 s" % t)
		check(float(n["armour"]) >= arm - 0.001, "T%d: armour not lost (%.2f, %.2f)" % [t, arm, n["armour"]])
		check(not sim.effects.any(func(e): return e["id"] == "pivot"), "T%d: its effect ended" % t)
	# refused
	var r := _aeg("null")
	var rn := _vat(r, gun, 2, "B")
	check(not r.cast("A", "active", gun), "refused on a rival's vat")
	_vat(r, gun, 2)["structure"] = "laser"
	check(not r.cast("A", "active", gun), "refused on a tower")
	rn["structure"] = "vat"
	rn["build_kind"] = "machinegoon"
	check(not r.cast("A", "active", gun), "refused while it builds")
	# captured and fallen
	for t in [2, 4]:
		var c := _aeg("null")
		var cn := _vat(c, gun, t)
		c.cast("A", "active", gun)
		c._capture(cn, "B", 20.0)
		check(cn["structure"] == "vat" and cn["owner"] == "B" and not Sim.turned(cn) and cn["tier"] <= t, "T%d captured: a vat at once (T%d)" % [t, cn["tier"]])
		check(not c.effects.any(func(e): return e["id"] == "pivot"), "T%d captured: its effect is gone" % t)
	# AEGIS
	for t in [1, 2, 3, 4]:
		var a := _aeg("solar")
		var an := _vat(a, gun, t)
		a.cast("A", "active", gun)
		check(is_equal_approx(a.reach_of(an), Sim.gat_reach() * [1.17, 1.24, 1.31, 1.38][t - 1]), "AEGIS T%d: reach %.1f m" % [t, a.reach_of(an)])
		var far := _line(a, "B", ways[0], gun, gun, a.reach_of(an) - 0.4, 60.0)
		a.step(DT)
		check(not a.rockets.is_empty(), "AEGIS T%d: it fires at %.1f m" % [t, a.reach_of(an) - 0.4])
		var b := _aeg("null")
		_vat(b, gun, t)
		b.cast("A", "active", gun)
		_line(b, "B", ways[0], gun, gun, a.reach_of(an) - 0.4, 60.0)
		b.step(DT)
		check(b.rockets.is_empty(), "NULL T%d: it does not at that distance" % t)
	# HALO
	var h := _aeg("solar")
	_vat(h, gun, 2)
	var mine: Dictionary = _vat(h, ways[0], 1)
	var his: Dictionary = _vat(h, ways[1], 1, "B")
	h.ult_charge["A"] = 1.0e6
	check(h.cast("A", "ultimate", gun), "Halo cast: %s" % h.cast_check("A", "ultimate", gun))
	check(h.nodes[gun]["structure"] == "machinegoon" and mine["structure"] == "machinegoon" and his["structure"] == "vat", "Halo: the own vats in it are Gookets, the rival's is not")
	check(is_equal_approx(h.skill_div(h.nodes[gun]), 2.5), "Halo: 2.5x less damage stays")
	var rate: float = Rules.PROD[2] * Rules.stat("solar", "production")
	var had: float = h.nodes[gun]["units"]
	check(is_equal_approx(h.production(h.nodes[gun]), rate) and is_equal_approx(h.gat_rate(h.nodes[gun]), rate), "Halo: its vats keep the normal rate, no bonus (%.2f)" % rate)
	h.skill_cd["A"] = {}
	_steps(h, 5.0)
	check(absf(h.nodes[gun]["units"] - had - rate * 5.0) < rate * 0.2 and h.nodes[gun]["structure"] == "machinegoon", "Halo: the units are in its count (%.0f + %.0f)" % [had, h.nodes[gun]["units"] - had])
	var lines: int = h.hordes.size()
	var kept: float = h.nodes[ways[0]]["units"]
	check(h.send(ways[0], gun, 1.0) and h.hordes.size() == lines + 1 and kept > 0.0, "Halo: they can be sent from a turned vat")
	_steps(h, 5.0)                                         # Halo 20 s (0.36.4): Pivot at 10 s ends at 25 s
	h.cast("A", "active", gun)
	_steps(h, 10.2)
	check(h.nodes[gun]["structure"] == "machinegoon" and mine["structure"] == "vat", "Halo then Pivot: the longer time counts")
	check(is_equal_approx(h.production(h.nodes[gun]), rate), "Pivot alone after the Halo: the same rate")
	_steps(h, 5.0)
	check(h.nodes[gun]["structure"] == "vat", "... then a vat again")
	# the snapshot carries it
	var g := _aeg("null")
	_vat(g, gun, 4)
	g.cast("A", "active", gun)
	check(g.nodes[gun].has("gat_until") and not "gat_until" in load("res://scripts/net.gd").NODE_SKIP, "a guest gets the time it ends")
	# never built
	var b4 := _aeg("null")
	var bn := _vat(b4, gun, 3)
	bn["structure"] = "machinegoon"
	bn["units"] = 400.0
	check(b4.upgrade_cost(bn) == 0 and b4.can_upgrade(gun, "A") != "", "a T3 Gooket has no T4 upgrade")
	print("%s (%d)" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


func _table() -> void:
	## shown units killed by rockets on so many lines of 60 (or one of 240) that walk in at game speed from 20 m: the best salvo, and all in 15 s
	for fac in ["null", "solar"]:
		for t in [1, 2, 3, 4]:
			var row := []
			for c in [[1, 60], [2, 60], [4, 60], [6, 60], [1, 240]]:
				var sim := _aeg(fac)
				var n := _gun(sim, t)
				n["units"] = 5000.0
				for i in range(c[0]):
					var h := _line(sim, "B", ways[i % ways.size()], gun, gun, 20.0 - (i / ways.size()) * 1.5, c[1] * 5.0)
					h["speed"] = 1.0
				var salvo := {}
				var first := -9.0
				for k in range(int(15.0 / DT)):
					n["units"] = 5000.0
					sim.step(DT)
				var sum := 0.0
				for e in sim.events:
					if e["type"] == "rocket_hit":
						sum += e["kills"] / 5.0
						if float(e["t"]) - first > 0.8:      # one salvo lands within 0.6 s, the next one 3 s later
							first = float(e["t"])
						salvo[first] = float(salvo.get(first, 0.0)) + e["kills"] / 5.0
				row.append("%dx%d: %.0f / %.0f" % [c[0], c[1], salvo.values().max() if not salvo.is_empty() else 0.0, sum])
			print("TABLE %s T%d | %s" % [fac, t, " | ".join(row)])
