extends SceneTree
## A relay whose next position would split the standing map (Daniele 2026-12-28): a ROTOR makes one full turn and ends where it is, a
## SWITCH goes for 5 s and comes back by itself; both throw off who is on the bridge. Every map of the pool with such relays.
##   Godot --headless --path . --script res://tests/test_relay_full.gd -- --no-telemetry --no-account
var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
	print(("PASS  " if cond else "FAIL  ") + what)


func _initialize() -> void:
	_run.call_deferred()


static func board(path: String) -> Sim:
	var m := MapBuilder.load_map(path)
	var seats := {}
	for s in m["seats"][m["modes"][0]]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember"}, 1, {"A": {"map": "relay_hack"}, "B": {"map": "demolish"}})
	for n in sim.nodes:
		n["structure"] = ""
		n["units"] = 0.0
	return sim


static func find(sim: Sim, want: Callable) -> Dictionary:
	## The first way to lose up to three platforms and set the relays for which want.call(relay id) holds: {gone, relay}. The sim is left there.
	var movers := sim._relay_movers()
	var plats := sim.nodes.filter(func(n): return Sim.launchable(n)).map(func(n): return n["id"])
	var sets := [[]]
	for a in range(plats.size()):
		sets.append([plats[a]])
	for a in range(plats.size()):
		for b in range(a):
			sets.append([plats[a], plats[b]])
	for a in range(plats.size()):
		for b in range(a):
			for c in range(b):
				sets.append([plats[a], plats[b], plats[c]])
	for g in sets:
		sim.collapsed = {}
		for x in g:
			sim.collapsed[x] = true
		for bits in range(1 << movers.size()):
			for k in range(movers.size()):
				sim.nodes[movers[k]]["relay_index"] = (bits >> k) & 1
			for r in movers:
				if not sim.collapsed.get(r, false) and want.call(r):
					return {"gone": g, "relay": r}
	return {}


func _road(sim: Sim, r: int) -> int:
	for i in sim.controlled_edges(r):
		if sim.is_edge_open(i):
			return i
	return -1


func _run() -> void:
	Rules.last_stand = false
	var maps := 0
	for path in MapPool.all():
		var code: String = path.get_file().substr(0, 4)
		if not code in MapPool.POOL3:
			continue
		var s := board(path)
		if not s.nodes.any(func(n): return s.relay_cut_kind(n) != "" and n["relay"] != ""):
			continue
		maps += 1
		var f := find(s, func(r): return s.relay_cut(r) and s._loose(s.collapsed, s._rests(s.collapsed, true)[0]).is_empty() and _road(s, r) >= 0)
		if f.is_empty():
			print("NONE  %s: no loss of up to three platforms makes its relays turn fully" % code)
			continue
		var r: int = f["relay"]
		var n: Dictionary = s.nodes[r]
		var ei := _road(s, r)
		var at: int = n["relay_index"]
		var far := s._other_end(ei, r)
		n["owner"] = "A"
		s.nodes[far]["owner"] = "B"
		s.nodes[far]["units"] = 200.0
		s.nodes[r]["units"] = 500.0
		var h := s.send(far, r, 1.0)
		var guard := 0
		while guard < 1500 and not h.is_empty() and s._overlap(h, h["spans"][0]["s0"], h["spans"][0]["s1"]) < 0.6 * (h["spans"][0]["s1"] - h["spans"][0]["s0"]):
			s.step(0.02)
			guard += 1
		check(guard < 1500 and not h.is_empty(), "%s: a column of 200 from %d is on bridge %d (%s)" % [code, far, ei, str([h.get("route"), h.get("spans"), h.get("state"), s.nodes[far]["node_kind"]]) if guard >= 1500 or h.is_empty() else ""])
		var ok := s.fire_relay(r)
		var rotor: bool = n["relay"] == "rotation"
		check(ok and n["relay_phase"] == "warning" and (int(n["relay_pending"]) == at) == rotor and int(n["relay_home"]) == (-1 if rotor else at), "%s: relay %d (%s), %s fallen: the tap is taken" % [code, r, n["relay"], str(f["gone"])])
		var lost0: float = s.fall_losses.get("B", 0.0)
		var open_all := true
		while n["relay_phase"] == "warning" and not s.over:
			open_all = open_all and s.is_edge_open(ei)
			s.step(0.02)
		var lost: float = float(s.fall_losses.get("B", 0.0)) - lost0
		check(open_all and lost > 0.0 and not s.is_edge_open(ei) and bool(n["relay_anim"]["full"]) == rotor
				and (not rotor or absf(float(n["relay_anim"]["delta"]) - TAU) < 0.001),
				"%s:   walkable through the warning, then the bridge is gone and %.1f units with it" % [code, lost / 5.0])
		var t := s.time
		while n["relay_phase"] == "moving" and not s.over:
			s.step(0.02)
		var takes := Rules.RELAY_FULL_MOVE
		if not rotor:
			check(n["relay_phase"] == "away" and int(n["relay_index"]) != at and not s.fire_relay(r) and not s._loose(s.collapsed, [int(n["relay_index"])] if s._relay_movers().size() == 1
					else s._relay_movers().map(func(x): return int(s.nodes[x]["relay_index"]))).is_empty(), "%s:   away, the map is split for the moment, no other tap" % code)
			for o in s.nodes:                             # (both sides keep a platform: a finished match stands still)
				if o["id"] != r and o["id"] != far and not s.collapsed.get(o["id"], false) and o["node_kind"] != "junction":
					o["owner"] = "A"
			s._capture(n, "B", 100.0)                     # (whoever takes it: it still comes back)
			var t1 := s.time
			while n["relay_phase"] in ["away", "warning"] and not s.over:
				s.step(0.02)
			check(absf(s.time - t1 - Rules.RELAY_AWAY) < 0.05 and int(n["relay_index"]) == at, "%s:   back by itself after %.1f s, taken over meanwhile" % [code, s.time - t1])
			while n["relay_phase"] == "moving" and not s.over:
				s.step(0.02)
			takes = 2.0 * Rules.RELAY_MOVE + Rules.RELAY_AWAY
		check(int(n["relay_index"]) == at and s.is_edge_open(ei) and absf(s.time - t - takes) < 0.08
				and absf(float(n["relay_cd"]) - Rules.relay_cooldown(n["relay"])) < 0.05, "%s:   back in its place after %.1f s, the usual wait" % [code, s.time - t])
		s.collapsed = {}
		n["relay_cd"] = 0.0
		if not s.relay_cut(r):
			check(s.fire_relay(r) and int(n["relay_pending"]) != at, "%s:   the whole map standing: it turns as today" % code)
	check(maps > 0, "%d maps with a switch or a rotor" % maps)
	# ---- Y-06: the special cases
	var p := "res://maps4/Y-06-strait-2.json"
	var y := board(p)
	var f6 := find(y, func(r): return y.relay_cut(r) and _road(y, r) >= 0)
	var r6: int = f6["relay"]
	var road := _road(y, r6)
	y.nodes[r6]["owner"] = "B"
	y.demolished[road] = 5.0
	check(y.relay_brief(r6), "Y-06: its bridge down for a moment (Snip, Tremor, Wreck) still counts")
	y.demolished = {}
	for i in range(y.edges.size()):
		if not i in y.controlled_edges(r6):
			y.demolished[i] = 5.0
	check(y.relay_brief(r6), "Y-06: every other bridge down for a moment still counts too")
	y.demolished = {}
	check(y._target_check("A", "relay_hack", [r6, "fire"]) == "" and y._check_overdrive_fire("A", r6) == "", "Y-06: Hijack and Blitz may take it away for a moment as well")
	y.skill_cd["A"] = {"active": 0.0, "map": 0.0}
	check(y.cast("A", "map", [r6, "fire"]) and int(y.nodes[r6]["relay_home"]) == int(y.nodes[r6]["relay_index"]), "Y-06: Hijack takes it away for a moment")
	# host and guest: the same sign, the same turn
	var g := board(p)
	var net: Node = load("res://scripts/net.gd").new()
	var same := true
	var saw := false
	var k := 0
	while (y.nodes[r6]["relay_phase"] != "" or k < 5) and k < 400:
		y.step(0.05)
		var w: Dictionary = net._unwire_state(bytes_to_var(var_to_bytes(net._wire_state(net.snapshot(y, k % 20 == 0), k % 20 == 0))))
		load("res://scripts/net.gd").apply_snapshot(g, w)
		k += 1
		same = same and g.relay_sign(g.nodes[r6]) == y.relay_sign(y.nodes[r6]) and absf(g.relay_away_left(g.nodes[r6]) - y.relay_away_left(y.nodes[r6])) < 0.02 and g.is_edge_open(road) == y.is_edge_open(road) and g.relay_heading(g.nodes[r6]) == y.relay_heading(y.nodes[r6]) \
				and g.nodes[r6]["relay_phase"] == y.nodes[r6]["relay_phase"]
		saw = saw or g.nodes[r6]["relay_phase"] == "away"
	net.free()
	check(same and saw, "Y-06: host and guest agree on %d snapshots of a switch away and back" % k)
	# the present position is the split one and the other joins the map: as today
	var z := board(p)
	var fz := find(z, func(r): return not z._loose(z.collapsed, z._rests(z.collapsed, true)[0]).is_empty() and z._loose(z.collapsed, z._rests(z.collapsed, true, r)[0]).is_empty())
	check(not fz.is_empty() and not z.relay_cut(fz["relay"]) and z.relay_heading(z.nodes[fz["relay"]]) != int(z.nodes[fz["relay"]]["relay_index"]), "Y-06: split now, joined by the other position: it turns as today (%s)" % str(fz))
	# platforms fall while it is away: it ends on the position that joins more
	var v := board(p)
	var fv := find(v, func(r): return v._loose(v.collapsed, v._rests(v.collapsed, true)[0]).size() > v._loose(v.collapsed, v._rests(v.collapsed, true, r)[0]).size())
	var nv: Dictionary = v.nodes[fv["relay"]]
	nv["relay_home"] = int(nv["relay_index"])
	nv["relay_index"] = v.relay_next_index(nv)
	nv["relay_phase"] = "away"
	nv["relay_t"] = 0.5
	var kept := int(nv["relay_index"])
	for _i in range(30):
		v.step(0.05)
	check(nv["relay_phase"] == "" and int(nv["relay_index"]) == kept and int(nv["relay_home"]) == -1 and float(nv["relay_cd"]) > 0.0, "Y-06: its old place joins less by now: it stays, usual wait")
	# the AI: turns it for the bodies on it, never for the line behind them, never on its own
	for c in [["an enemy column on the bridge", "B", true, true], ["an enemy column that has yet to reach it", "B", false, false], ["its own column on the bridge", "A", true, false]]:
		var a := board(p)
		find(a, func(r): return a.relay_cut(r) and _road(a, r) >= 0)
		var e := _road(a, r6)
		var from := a._other_end(e, r6)
		a.nodes[r6]["owner"] = "A"
		a.nodes[from]["owner"] = c[1]
		a.nodes[from]["units"] = 300.0
		var h2 := a.send(from, r6, 1.0)
		var guard := 0
		while c[2] and guard < 1500 and a._overlap(h2, h2["spans"][0]["s0"], h2["spans"][0]["s1"]) < 0.6 * (h2["spans"][0]["s1"] - h2["spans"][0]["s0"]):
			a.step(0.02)
			guard += 1
		var ai := SeatAI.new("A", 2.5, "Expert")
		var before: float = h2["s"]
		if not c[2]:
			h2["blocked"] = true
		ai._relays(a)
		check((a.nodes[r6]["relay_phase"] == "warning") == c[3], "AI: %s: %s (head at %.1f)" % [c[0], "fired" if c[3] else "no turn", before])
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
