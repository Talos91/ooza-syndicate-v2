extends SceneTree
## GOO ROCKET BATTERY (trial, Rules.GAT_ROCKETS / --gat-rockets; Daniele 2026-12-25): on by default, --gat-rockets=0 = the stream; same kills per second
## as the stream against one line, tier by tier; reach, ammo, area, following, a lost target, no waste, empty garrison, Echo jam, Anchor,
## decoys, neutral batteries, capture in flight, no friendly damage, the snapshot, determinism.
##   Godot --headless --path . --script res://tests/test_gat_rockets.gd        Exit code 0 = all passed.
const MAP := "res://tests/fixtures/y17_before_0361.json"   # Y-17 as it was before 0.36.1: the distances below are measured on its straight bridges
const DT := 0.05
var failures := 0
var gun := -1
var ways := []                       # neighbours of the gun


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _sim(seed_value := 5) -> Sim:
	var m := MapBuilder.load_map(MAP)
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember"}, seed_value)
	return sim


func _gun(sim: Sim, tier: int, seat := "A") -> Dictionary:
	var n: Dictionary = sim.nodes[gun]
	n["owner"] = seat
	n["structure"] = "machinegoon"
	n["tier"] = tier
	n["units"] = Sim.gat_cap(n)
	n["cannon_cd"] = 0.0
	n["shot"] = {}
	return n


func _line(sim: Sim, seat: String, from: int, to: int, near: int, head_d: float, units: float) -> Dictionary:
	## A standing line from `from` to `to`, its head `head_d` m short of node `near`'s centre.
	var h := sim._new_horde(seat, units, [from, to])
	h["units"] = units
	h["ordered"] = units
	h["streaming"] = false
	h["speed"] = 0.0
	var c: Vector3 = sim.nodes[near]["pos"]
	var s := 0.0
	var best := INF
	while s <= float(h["cum"][-1]):
		var e := absf(c.distance_to(Sim.sample(h, s)[0]) - head_d)
		if e < best - 0.001:
			best = e
			h["s"] = s
		s += 0.05
	sim.hordes.append(h)
	return h


func _quiet(sim: Sim) -> void:
	for n in sim.nodes:                               # nobody else on the board
		n["structure"] = "vat" if n["structure"] in ["laser", "machinegoon"] else n["structure"]
	sim.hordes.clear()


func _steps(sim: Sim, s: float) -> void:
	for i in range(int(round(s / DT))):
		sim.step(DT)


func _hold(sim: Sim, hs: Array, s: float) -> void:
	## Steps `s` seconds with the lines held where they are at full strength (an endless column).
	var keep := hs.map(func(h): return [h["s"], h["units"]])
	for i in range(int(round(s / DT))):
		sim.step(DT)
		for k in range(hs.size()):
			hs[k]["s"] = keep[k][0]
			hs[k]["units"] = keep[k][1]


func _lost(sim: Sim, seat: String) -> float:
	return float(sim.combat_losses.get(seat, 0.0))


func _salvo(sim: Sim, what: String, want: int) -> void:
	## The aims of the salvo in the air: on the line, in reach, and as far apart as the part in reach allows (6 m = circles side by side).
	var c: Vector3 = sim.nodes[gun]["pos"]
	var by := {}
	for r in sim.rockets:
		by[r["hid"]] = by.get(r["hid"], []) + [r["at"]]
	check(sim.rockets.size() == want, "%s: %d rockets" % [what, sim.rockets.size()])
	for hid in by:
		var h: Dictionary = sim._horde(hid)
		var part := sim._near_stretch(h, 0.0, INF, c, Sim.gat_reach())
		var each: float = float(sim.rockets[0]["load"]) * Rules.metres_per_unit()
		var wide: float = maxf(part[1] - part[0], minf(each * by[hid].size(), Sim.chain_length(h)))
		var on := true
		for at in by[hid]:
			var d := INF
			for i in range(401):
				d = minf(d, (at as Vector3).distance_to(Sim.sample(h, lerpf(h["s"] - Sim.chain_length(h), h["s"], i / 400.0))[0]))
			on = on and d < 0.1 and (at as Vector3).distance_to(c) < Sim.gat_reach() + (0.05 if by[hid].size() == 1 else each * by[hid].size())
		var least := INF
		for i in range(1, by[hid].size()):
			least = minf(least, (by[hid][i] as Vector3).distance_to(by[hid][i - 1]))
		var share: float = (wide - minf(each, wide)) / maxf(1.0, by[hid].size() - 1.0)
		check(on and (by[hid].size() == 1 or least > minf(share * 0.8, 5.9)), "   %d over %.1f m of a line: on its bodies%s" % [by[hid].size(), wide,
				"" if by[hid].size() == 1 else ", at least %.1f m apart (straight across)" % least])


func _split_checks() -> void:
	# several lines: one each, nearest first, the rest where the most units stand in reach
	var f := _fresh(3)
	var sim: Sim = f[0]
	var big := _line(sim, "B", ways[0], gun, gun, 7.6, 200.0)
	var small := _line(sim, "B", ways[1], gun, gun, 7.0, 16.0)
	sim.step(DT)
	_salvo(sim, "T3, a long and a short line", 4)
	var to := sim.rockets.map(func(r): return r["hid"])
	check(to[0] == small["id"] and to[1] == big["id"] and to.count(big["id"]) == 3, "   the nearest line first, those left over to the bigger one")
	f = _fresh(3)                                     # four lines
	sim = f[0]
	for k in range(4):
		_line(sim, "B", ways[k % ways.size()], gun, gun, 6.0 + k * 0.7, 60.0)
	sim.step(DT)
	_salvo(sim, "T3, four lines", 4)
	var ids := {}
	for r in sim.rockets: ids[r["hid"]] = true
	check(ids.size() == 4, "   one rocket each")
	f = _fresh(3)                                     # a long line passing the platform: far more of it in reach
	sim = f[0]
	var thru := sim._new_horde("B", 300.0, [ways[0], gun, ways[1]])
	thru["units"] = 300.0
	thru["streaming"] = false
	thru["speed"] = 0.0
	thru["s"] = thru["L"]
	thru["state"] = "move"
	sim.hordes.append(thru)
	sim._bodies.clear()
	sim._fire_battery(f[1], DT)
	_salvo(sim, "T3, a long line right across the platform", 4)
	f = _fresh(2)
	sim = f[0]
	_line(sim, "B", ways[0], gun, gun, 7.0, 30.0)
	sim.step(DT)
	_salvo(sim, "T2 on a short line", 2)


func _hit_checks() -> void:
	## A walking line hit at its first, middle and last columns, in a fight and at a platform's edge: never back, never slower, never two.
	for c in [["first", 0.0], ["middle", 0.5], ["last", 1.0]]:
		var runs := []
		for hit in [false, true]:
			var f := _fresh(1)
			var sim: Sim = f[0]
			f[1]["owner"] = "B"                           # (no salvo of its own)
			var h := _line(sim, "B", ways[0], gun, gun, 9.0, 100.0)
			h["speed"] = 1.0
			if hit:
				var at: Vector3 = Sim.sample(h, h["s"] - Sim.chain_length(h) * c[1])[0]
				sim._rocket_land({"id": 1, "node": gun, "seat": "A", "tier": 1, "hid": h["id"], "slot": 0, "tube": 0, "load": 20.0, "t0": 0.0, "land": 0.0, "at": at})
			var back := false
			var path := []
			for i in range(16):
				var s0: float = h["s"]
				sim.step(DT)
				back = back or h["s"] < s0 - 0.0001
				path.append(h["s"])
			runs.append([path, h["units"], sim.hordes.size(), back])
		check(runs[0][0] == runs[1][0] and not runs[1][3] and runs[1][2] == 1 and absf(runs[0][1] - runs[1][1] - 20.0) < 0.01,
				"hit on the %s columns: the head walks as if nothing happened, %.0f units fewer, one line" % [c[0], runs[0][1] - runs[1][1]])
	# in a clash: lines do not fight on the way (Alpha 11), they fight where they pour into an enemy platform - hit while it storms one
	var left := []
	for hit in [false, true]:
		var ff := _fresh(1)
		var fs: Sim = ff[0]
		ff[1]["structure"] = "vat"
		ff[1]["units"] = 60.0
		var e := _line(fs, "B", ways[0], gun, gun, 1.0, 100.0)
		var o := _line(fs, "A", ways[1], gun, gun, 6.0, 40.0)   # the other side's help on its way
		e["speed"] = 1.0
		e["s"] = e["L"] - 0.01
		_steps(fs, 0.5)
		var was: float = e["units"]
		var storm: bool = e["state"] == "absorb"
		var s1: float = e["s"]
		if hit:
			fs._rocket_land({"id": 1, "node": gun, "seat": "A", "tier": 1, "hid": e["id"], "slot": 0, "tube": 0, "load": 20.0, "t0": 0.0, "land": 0.0, "at": Sim.sample(e, s1 - 0.5)[0]})
			check(storm and absf(was - e["units"] - 20.0) < 0.01 and e["s"] == s1 and e["state"] == "absorb" and o["units"] == 40.0,
					"hit while it storms a platform: 20 fewer, still at the door, the other line untouched")
		_steps(fs, 0.5)
		left.append([was - float(e["units"]) - (20.0 if hit else 0.0), ff[1]["units"]])
	check(left[1][0] > 1.0 and absf(left[0][0] - left[1][0]) < 0.8, "...and the clash goes on with those left (%.1f went in, %.1f without the hit)" % [left[1][0], left[0][0]])
	# at a platform's edge: half of the circle on the deck, half on the slab
	var pf := _fresh(1)
	var ps: Sim = pf[0]
	pf[1]["owner"] = "B"
	var p := _line(ps, "B", ways[0], gun, gun, 5.0, 100.0)
	var rim: float = p["spans"][-1]["s1"]
	ps._rocket_land({"id": 1, "node": gun, "seat": "A", "tier": 1, "hid": p["id"], "slot": 0, "tube": 0, "load": 20.0, "t0": 0.0, "land": 0.0, "at": Sim.sample(p, rim)[0]})
	check(p["s"] > rim and absf(p["units"] - 80.0) < 0.01 and ps.hordes.size() == 1, "hit at the platform's edge: 20 fewer, one line, its head still on the platform")
	# the whole line dies
	p["units"] = 12.0
	ps._bodies.clear()
	ps._rocket_land({"id": 1, "node": gun, "seat": "A", "tier": 1, "hid": p["id"], "slot": 0, "tube": 0, "load": 20.0, "t0": 0.0, "land": 0.0, "at": Sim.sample(p, p["s"])[0]})
	check(ps.hordes.is_empty(), "a line of 12 hit by 20 is gone")


func _fresh(tier: int, seat := "A") -> Array:
	var sim := _sim()
	_quiet(sim)
	return [sim, _gun(sim, tier, seat)]


func _run() -> void:
	check(Rules.GAT_ROCKETS == not "--gat-rockets=0" in OS.get_cmdline_user_args(), "rockets are on unless --gat-rockets=0 is given (%s)" % Rules.GAT_ROCKETS)
	Rules.GAT_ROCKETS = false
	check(is_equal_approx(Sim.gat_reach(), 7.6), "off: reach 7.6 m")
	var s0 := _sim()
	for n in s0.nodes:                                 # a common node with two open neighbours
		if n["node_kind"] == "common" and not n["id"] in s0.homes.values():
			var nb := []
			for l in s0.adj[n["id"]]:
				if s0.is_edge_open(l[1]): nb.append(int(l[0]))
			if nb.size() >= 2 and gun < 0:
				gun = n["id"]
				ways = nb
	print("      gun on node %d, neighbours %s" % [gun, ways])
	var stream := {}
	for t in [1, 2, 3]:                                # the stream's kills, 20 s against one endless line
		var f := _fresh(t)
		var l := _line(f[0], "B", ways[0], gun, gun, 7.0, 200.0)
		f[1]["units"] = 5000.0
		_hold(f[0], [l], 20.0)
		stream[t] = [_lost(f[0], "B"), 5000.0 - float(f[1]["units"])]
	check((s0.rockets as Array).is_empty(), "off: no rockets")
	Rules.GAT_ROCKETS = true
	check(is_equal_approx(Sim.gat_reach(), 11.4), "on: reach 11.4 m = 1.5 platforms")
	for t in [1, 2, 3]:
		var f := _fresh(t)
		var sim: Sim = f[0]
		var l := _line(sim, "B", ways[0], gun, gun, 7.0, 200.0)
		f[1]["units"] = 5000.0
		sim.step(DT)
		check(sim.rockets.size() == Rules.GAT_ROCKET_COUNT[t], "T%d: a salvo is %d rocket(s)" % [t, Rules.GAT_ROCKET_COUNT[t]])
		_steps(sim, 1.1)
		check(_lost(sim, "B") == 0.0, "T%d: nothing dies before the landing" % t)
		l["units"] = 200.0
		var f2 := _fresh(t)
		var l2 := _line(f2[0], "B", ways[0], gun, gun, 7.0, 200.0)
		f2[1]["units"] = 5000.0
		var salvos := 7
		_hold(f2[0], [l2], 6.0 * Rules.GAT_SALVO_S + 1.8)   # six reloads and the last salvo's flight
		var kills := _lost(f2[0], "B")
		var spent := 5000.0 - float(f2[1]["units"])
		check(absf(kills / salvos / Rules.GAT_LOAD_S - stream[t][0] / 20.0) < 0.05, "T%d: a salvo kills %.1f on one line, the stream %.1f in %.1f s" % [t, kills / salvos, stream[t][0] / 20.0 * Rules.GAT_LOAD_S, Rules.GAT_LOAD_S])
		check(absf(spent * 3.0 - kills) < 0.5, "T%d: 1 unit per 3 kills (%.1f spent, %.1f killed)" % [t, spent, kills])
	# the reload as the lever: equal kills a second whatever the reload; a fixed load = fewer kills in total
	for c in [[4.5, 4.5, 1.0], [6.0, 4.5, 0.75], [6.0, 3.0, 0.5]]:
		Rules.GAT_SALVO_S = c[0]
		Rules.GAT_LOAD_S = c[1]
		var fr := _fresh(1)
		var lr := _line(fr[0], "B", ways[0], gun, gun, 7.0, 200.0)
		fr[1]["units"] = 5000.0
		_hold(fr[0], [lr], 4.0 * c[0] + 1.8)
		var rate: float = _lost(fr[0], "B") / 5.0 / c[0]
		check(absf(rate - c[2] * Rules.MACHINEGOON_RATE[1]) < 0.05, "reload %.1f s, load of %.1f s: %.2f kills/s at T1" % [c[0], c[1], rate])
	Rules.GAT_SALVO_S = Rules.GAT_RELOAD
	Rules.GAT_LOAD_S = Rules.GAT_LOAD
	# it cannot be skipped: the target leaves and returns, the battery is upgraded, it changes hands
	var fl := _fresh(1)
	var ls: Sim = fl[0]
	var lv := _line(ls, "B", ways[0], gun, gun, 7.0, 200.0)
	ls.step(DT)
	ls.hordes.clear()
	_steps(ls, 1.0)
	fl[1]["build_kind"] = "machinegoon"
	fl[1]["build_target"] = {"kind": "machinegoon", "tier": 2}
	ls._finish_build(fl[1])
	check(int(fl[1]["tier"]) == 2 and absf(float(fl[1]["cannon_cd"]) - 2.0) < 0.06, "an upgrade does not reload it (%.2f s left)" % fl[1]["cannon_cd"])
	fl[1]["owner"] = "B"
	fl[1]["owner"] = "A"
	ls.hordes.append(lv)
	_steps(ls, 1.8)
	check(ls.rockets.is_empty(), "the target back before the reload is over: no launch")
	_steps(ls, 0.3)
	check(ls.rockets.size() == 2, "...and the next salvo when it is over (%d)" % ls.rockets.size())
	# a salvo is laid along the column
	fl = _fresh(3)
	ls = fl[0]
	_line(ls, "B", ways[0], gun, gun, 7.0, 200.0)
	ls.step(DT)
	ls.step(DT)
	_salvo(ls, "T3 on one long line", 4)
	_split_checks()
	_hit_checks()
	# reach
	for c in [[11.0, true], [11.9, false]]:
		var f := _fresh(1)
		_line(f[0], "B", ways[0], gun, gun, c[0], 5.0)
		f[0].step(DT)
		check((f[0].rockets.size() > 0) == c[1], "head at %.1f m: %s" % [c[0], "fires" if c[1] else "holds fire"])
	# a line passing by: head and tail out of reach, only its middle inside (hit there, the count falls)
	var fp := _fresh(1)
	var ps: Sim = fp[0]
	var pl := ps._new_horde("B", 300.0, [ways[0], gun, ways[1]])
	pl["units"] = 300.0
	pl["ordered"] = 300.0
	pl["streaming"] = false
	pl["speed"] = 0.0
	ps.hordes.append(pl)
	var gp: Vector3 = ps.nodes[gun]["pos"]
	var far_ends := false
	for i in range(5, int(float(pl["cum"][-1]) * 10.0)):   # the first place where both ends stand out of reach and its body does not
		pl["s"] = float(pl["cum"][-1]) - i * 0.1
		ps._bodies.clear()
		far_ends = gp.distance_to(Sim.sample(pl, pl["s"])[0]) > 11.5 and gp.distance_to(Sim.sample(pl, pl["s"] - Sim.chain_length(pl))[0]) > 11.5 \
				and ps._body_dist2(pl, gp) < 100.0
		if far_ends: break
	print("      passing line: path %.1f m, length %.1f, head %.1f and tail %.1f m from the gun, body %.1f" % [float(pl["cum"][-1]), Sim.chain_length(pl), gp.distance_to(Sim.sample(pl, pl["s"])[0]),
			gp.distance_to(Sim.sample(pl, pl["s"] - Sim.chain_length(pl))[0]), sqrt(ps._body_dist2(pl, gp))])
	ps.step(DT)
	_steps(ps, 1.3)
	check(far_ends and absf(_lost(ps, "B") - Rules.MACHINEGOON_RATE[1] * Rules.GAT_LOAD_S) < 0.01, "a line passing by with both ends out of reach is hit in its middle (%.1f killed)" % _lost(ps, "B"))
	# area: two enemy lines in one circle, an own line beside them
	var f := _fresh(1)
	var sim: Sim = f[0]
	var a := _line(sim, "B", ways[0], gun, gun, 7.0, 80.0)
	var b := _line(sim, "B", ways[0], gun, gun, 7.4, 80.0)
	var own := _line(sim, "A", ways[0], gun, gun, 7.2, 80.0)
	sim.fights = []
	var r := {"id": 1, "node": gun, "seat": "A", "tier": 1, "hid": a["id"], "slot": 0, "tube": 0, "load": 16.0, "t0": 0.0, "land": 0.0, "at": Sim.sample(a, a["s"])[0]}
	sim._bodies.clear()
	sim._rocket_land(r)
	check(absf(a["units"] - 64.0) < 0.01 and absf(b["units"] - 64.0) < 0.01, "one rocket hits both enemy lines in its circle, 16 each (%.1f, %.1f)" % [a["units"], b["units"]])
	check(own["units"] == 80.0, "no friendly damage")
	# only the bodies inside the circle die
	sim.hordes.clear()
	var g := _line(sim, "B", ways[0], gun, gun, 7.0, 80.0)
	sim._bodies.clear()
	r["at"] = (Sim.sample(g, g["s"])[0] as Vector3) + ((Sim.sample(g, g["s"])[0] as Vector3) - (Sim.sample(g, g["s"] - 0.5)[0] as Vector3)).normalized() * 2.5
	sim._rocket_land(r)
	check(g["units"] > 70.0 and g["units"] < 79.9, "a line only half a metre inside loses those bodies only (%.1f of 80 left)" % g["units"])
	# a hit in the middle of a long line: nothing outside the circle dies, not at the far end either (Daniele, 2026-12-26)
	for tail_side in [false, true]:
		var mid := _fresh(3)
		var ms: Sim = mid[0]
		var lg := _line(ms, "B", ways[0], gun, gun, 0.0, 170.0)
		var ln := Sim.chain_length(lg)
		var hs: float = lg["s"]
		var hit_s: float = hs - ln * (0.7 if tail_side else 0.3)
		var hit: Vector3 = Sim.sample(lg, hit_s)[0]
		r["at"] = hit
		r["load"] = 20.0
		ms._bodies.clear()
		var lost0 := _lost(ms, "B")
		ms._rocket_land(r)
		check(ln > 14.0 and absf(_lost(ms, "B") - lost0 - 20.0) < 0.01, "a hit in a %.1f m line's middle kills its 20 (%.1f)" % [ln, _lost(ms, "B") - lost0])
		check(ms.hordes.size() == 1 and lg["s"] == hs and absf(lg["units"] - 150.0) < 0.01, "...the line stays one line, its head where it was, %.0f units left" % lg["units"])
	r["load"] = 16.0
	# follows a walking line
	f = _fresh(1)
	sim = f[0]
	var w := _line(sim, "B", ways[0], gun, gun, 10.5, 60.0)
	w["speed"] = 1.0
	sim.step(DT)
	var at0: Vector3 = sim.rockets[0]["at"]
	_steps(sim, 1.1)
	var at1: Vector3 = sim.rockets[0]["at"]
	check(at1.distance_to(at0) > 3.0 and at1.distance_to(Sim.sample(w, w["s"])[0]) < 2.2, "the rocket follows: its aim walked %.1f m with the head, %.2f m behind it" % [at1.distance_to(at0), at1.distance_to(Sim.sample(w, w["s"])[0])])
	var before: float = w["units"]
	_steps(sim, 0.15)
	check(absf(before - w["units"] - Rules.MACHINEGOON_RATE[1] * Rules.GAT_LOAD_S) < 0.01, "...and it hits (%.1f killed)" % (before - w["units"]))
	# target gone in flight: it falls where the line was, on whoever is there
	f = _fresh(1)
	sim = f[0]
	var gone := _line(sim, "B", ways[0], gun, gun, 7.0, 40.0)
	sim.step(DT)
	sim._kill_horde(gone, "test")
	f[1]["units"] = 0.0
	var near := _line(sim, "B", ways[0], gun, gun, 7.5, 40.0)
	_steps(sim, 1.3)
	check(absf(near["units"] - (40.0 - Rules.MACHINEGOON_RATE[1] * Rules.GAT_LOAD_S)) < 0.01 and sim.rockets.is_empty(), "target gone: the rocket lands on the spot and hits the line standing there (%.1f left)" % near["units"])
	# no waste
	f = _fresh(3)
	sim = f[0]
	_line(sim, "B", ways[0], gun, gun, 7.0, 25.0)
	sim.step(DT)
	check(sim.rockets.size() == 2, "T3 on a line of 25: two rockets of 15, two stay loaded (%d)" % sim.rockets.size())
	_line(sim, "B", ways[1], gun, gun, 7.0, 200.0)
	f[1]["cannon_cd"] = 0.0
	sim.step(DT)
	check(sim.rockets.size() == 6 and int(sim.rockets[-1]["hid"]) == int(sim.hordes[1]["id"]), "...a covered line gets no more: the next salvo goes to the next line")
	# empty garrison
	f = _fresh(1)
	sim = f[0]
	_line(sim, "B", ways[0], gun, gun, 7.0, 200.0)
	f[1]["units"] = 1.0
	sim.step(DT)
	check(sim.rockets.is_empty(), "a garrison below one rocket's price (10) fires nothing")
	_steps(sim, 4.0)
	check(sim.rockets.size() + (1 if _lost(sim, "B") > 0.0 else 0) >= 1 and f[1]["units"] >= 0.0, "...and fires once it has regrown it")
	# Echo jam
	f = _fresh(1)
	sim = f[0]
	_line(sim, "B", ways[0], gun, gun, 7.0, 200.0)
	sim.step(DT)
	sim._fx_node = {gun: [{"id": "echo_split"}]}
	var cd: float = f[1]["cannon_cd"]
	sim._fire_battery(f[1], DT)
	check(sim.rockets.size() == 1 and f[1]["cannon_cd"] == cd, "jammed: no launch, no reload, the rocket in the air stays")
	sim._fx_node = {}
	# Anchor
	f = _fresh(1)
	sim = f[0]
	var an := _line(sim, "B", ways[0], gun, gun, 10.5, 60.0)
	var sp := sim._current_span(an)
	if sp.is_empty():
		check(false, "anchor fixture: the head is on a deck")
	else:
		sim._fx_edge = {int(sp["edge"]): [{"seat": "B", "open": true}]}
		r["at"] = Sim.sample(an, an["s"])[0]
		sim._bodies.clear()
		sim._rocket_land(r)
		check(absf(an["units"] - 52.0) < 0.01, "Anchor halves the hit (%.1f of 60 left)" % an["units"])
	# decoy
	f = _fresh(1)
	sim = f[0]
	var d := _line(sim, "B", ways[0], gun, gun, 7.0, 40.0)
	d["decoy"] = true
	sim.step(DT)
	_steps(sim, 1.3)
	check(d["units"] < 40.0 and _lost(sim, "B") == 0.0, "a decoy draws the rockets, no real losses")
	# neutral, and captured in flight
	f = _fresh(1, "")
	sim = f[0]
	var na := _line(sim, "A", ways[0], gun, gun, 7.0, 40.0)
	sim.step(DT)
	check(sim.rockets.size() == 1 and sim.rockets[0]["seat"] == "", "a neutral battery fires at every seat")
	sim.nodes[gun]["owner"] = "A"
	_steps(sim, 1.3)
	check(na["units"] < 40.0, "captured in flight: the rocket still counts for the side that fired it")
	# snapshot
	f = _fresh(3)
	sim = f[0]
	_line(sim, "B", ways[0], gun, gun, 7.0, 200.0)
	sim.step(DT)
	var net = root.get_node_or_null("Net")
	if net == null:
		net = load("res://scripts/net.gd").new()
	var wire: PackedByteArray = var_to_bytes(net.snapshot(sim, true)).compress(FileAccess.COMPRESSION_DEFLATE)
	Rules.GAT_ROCKETS = false
	var plain: PackedByteArray = var_to_bytes(net.snapshot(sim, true)).compress(FileAccess.COMPRESSION_DEFLATE)
	check(not net.snapshot(sim, true).has("rockets"), "off: the snapshot is unchanged")
	Rules.GAT_ROCKETS = true
	var guest := _sim()
	net.apply_snapshot(guest, bytes_to_var(wire.decompress(1 << 22, FileAccess.COMPRESSION_DEFLATE)))
	check(guest.rockets.size() == 4 and guest.rockets[3]["land"] == sim.rockets[3]["land"] and guest.rockets[0]["at"] == sim.rockets[0]["at"], "a guest gets the four rockets as they are (+%d bytes)" % (wire.size() - plain.size()))
	_steps(sim, 1.7)
	net.apply_snapshot(guest, bytes_to_var(var_to_bytes(net.snapshot(sim, true))))
	check(guest.hordes[0]["units"] == sim.hordes[0]["units"] and guest.hordes[0]["s"] == sim.hordes[0]["s"] and (guest.hordes[0]["hits"] as Array).size() == 4 \
			and guest.hordes[0]["hits"] == sim.hordes[0]["hits"], "...and the line after the four hits: same head, same units, same holes")
	# determinism
	var hashes := []
	var hits := 0
	for i in range(2):
		var g2 := _sim(11)
		var ai := [SeatAI.new("A", 2.0, "Expert"), SeatAI.new("B", 2.3, "Expert")]
		_gun(g2, 3)
		while not g2.over and g2.time < 300.0:
			for x in ai: x.think(g2, 0.1)
			g2.step(0.1)
			g2.fx_events.clear()
		hits = g2.events.filter(func(e): return e["type"] == "rocket_hit").size()
		hashes.append(hash(str(g2.events) + str(g2.nodes.map(func(n): return [n["owner"], n["units"]]))))
	check(hashes[0] == hashes[1] and hits > 0, "the same match twice is the same to the last unit (%d rockets landed)" % hits)
	print("ALL PASSED" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
