extends SceneTree
## TUNNEL catches a line that is already pouring into one of its ends (Daniele 2026-12-28).
##   Godot --headless --path . --script res://tests/test_tunnel.gd -- --no-telemetry --no-account
## Every case: nothing counted twice or lost (garrisons + lines + losses stay the same), what landed before the cast stays landed.

const U := 5.0                                     # sim units per shown unit (Rules.SCALE)
var failures := 0
var map := {}
var S := -1                                        # the attack comes from here ...
var D := -1                                        # ... to here
var X := -1                                        # another node the tunnel may open on


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _sim() -> Sim:
	var seats := {}
	for x in map["seats"]["1v1"]:
		seats[int(x["node"])] = x["seat"]
	var s := Sim.new()
	s.setup(map, MapBuilder.layout(map), seats, {"A": "null", "B": "null"}, 1, {"A": {"map": "portal"}, "B": {"map": "demolish"}})
	for n in s.nodes:                               # no machines: nothing grows, nobody shoots
		n["structure"] = ""
		n["units"] = 0.0
	return s


func _own(s: Sim, id: int, seat: String, shown: float) -> void:
	s.nodes[id]["owner"] = seat
	s.nodes[id]["units"] = shown * U


func _all(s: Sim) -> float:
	var t := 0.0
	for n in s.nodes:
		t += float(n["units"])
	for h in s.hordes:
		if not h.get("decoy", false):
			t += float(h["units"])
	for seat in ["A", "B"]:
		t += float(s.combat_losses.get(seat, 0.0)) + float(s.fall_losses.get(seat, 0.0))
	return t / U


func _attack(s: Sim, seat: String, shown: float, landed: float) -> Dictionary:
	## A column from S pours into D until `landed` of it are in.
	_own(s, S, seat, shown)
	var h := s.send(S, D, 1.0)
	for i in range(4000):
		s.step(0.02)
		if h["state"] == "absorb" and not h["streaming"] and shown - float(h["units"]) / U >= landed:
			break
	s.skill_cd["A"] = {"active": 0.0, "map": 0.0}
	s.skill_cd["B"] = {"active": 0.0, "map": 0.0}
	return h


func _finish(s: Sim, h: Dictionary) -> void:
	for i in range(3000):
		if not h in s.hordes and s.hordes.is_empty():
			return
		s.step(0.02)


func _garrison(s: Sim, id: int) -> float:
	return float(s.nodes[id]["units"]) / U


func _run() -> void:
	Rules.last_stand = false
	map = MapBuilder.load_map("res://maps4/Z-07-diamond.json")
	var p := _sim()
	for e in p.edges:                               # a plain bridge between two plain nodes, and a third node near
		for d in [[e["a"], e["b"]], [e["b"], e["a"]]]:
			if X >= 0 or e.get("joint", false) or e.get("plaza", false) or p.find_route(d[0], d[1]) != d or d[0] in p.homes.values() or d[1] in p.homes.values():
				continue
			for x in p.portal_exits(d[1]):
				if x != d[0] and not x in p.homes.values() and p.nodes[x]["relay"] == "" and p.nodes[d[0]]["relay"] == "" and p.nodes[d[1]]["relay"] == "" \
						and d[1] in p.portal_exits(x) and d[0] in p.portal_exits(d[1]):
					S = d[0]
					D = d[1]
					X = x
	check(X >= 0, "a stage: from %d to %d, exit %d" % [S, D, X])
	# ---- an enemy column pours into my node D: the rest goes to the exit
	for c in [["their own node", "S", "B", 0.0], ["another node of mine", "X", "A", 60.0], ["a neutral node", "X", "", 5.0], ["a node of theirs", "X", "B", 7.0]]:
		for flip in [false, true]:
			var s := _sim()
			_own(s, D, "A", 50.0)
			var h := _attack(s, "B", 40.0, 10.0)
			var ex: int = S if c[1] == "S" else X
			if c[1] == "X":
				_own(s, X, c[2], c[3])
			var sum := _all(s)
			var at_d := _garrison(s, D)
			var rest: float = float(h["units"]) / U
			check(s.cast("A", "map", [ex, D] if flip else [D, ex]), "cast on the node they pour into%s" % (" (as the exit)" if flip else ""))
			var before := _garrison(s, ex)
			_finish(s, h)
			var want: float = before + rest if s.allied(c[2], "B") else absf(before - rest)
			check(absf(_garrison(s, D) - at_d) < 0.01 and s.nodes[D]["owner"] == "A", "defence, to %s: D keeps its %.1f (%.1f)" % [c[0], at_d, _garrison(s, D)])
			check(absf(_garrison(s, ex) - want) < 0.05 and s.nodes[ex]["owner"] == ("A" if c[1] == "X" and c[2] == "A" else "B"),
					"   the other %.1f land there: %.1f -> %.1f, owner %s" % [rest, before, _garrison(s, ex), s.nodes[ex]["owner"]])
			var gone: float = 5.0 if c[2] == "" and c[1] == "X" else 0.0   # (a neutral garrison's dead are in no seat's losses)
			check(absf(_all(s) + gone - sum) < 0.01, "   nothing lost or doubled (%.2f / %.2f)" % [sum, _all(s) + gone])
	# ---- my own attack on D: another target, or home again
	for c in [["another enemy node", "X", "B", 10.0], ["my own node", "S", "A", 0.0]]:
		var s := _sim()
		_own(s, D, "B", 50.0)
		var h := _attack(s, "A", 40.0, 10.0)
		var ex: int = S if c[1] == "S" else X
		if c[1] == "X":
			_own(s, X, "B", c[3])
		var sum := _all(s)
		var at_d := _garrison(s, D)
		var rest: float = float(h["units"]) / U
		s.cast("A", "map", [D, ex])
		_finish(s, h)
		check(absf(_garrison(s, D) - at_d) < 0.01 and s.nodes[ex]["owner"] == "A" and absf(_garrison(s, ex) - absf(rest - c[3])) < 0.05,
				"my attack goes to %s: %.1f there, D stays at %.1f" % [c[0], _garrison(s, ex), at_d])
		check(absf(_all(s) - sum) < 0.01, "   nothing lost or doubled (%.2f / %.2f)" % [sum, _all(s)])
	# ---- my reinforcement still pouring into my D goes to the exit too
	var r := _sim()
	_own(r, D, "A", 5.0)
	var hr := _attack(r, "A", 40.0, 10.0)
	_own(r, X, "A", 1.0)
	var left: float = float(hr["units"]) / U
	r.cast("A", "map", [D, X])
	_finish(r, hr)
	check(absf(_garrison(r, X) - 1.0 - left) < 0.05 and absf(_garrison(r, D) - 45.0 + left) < 0.05, "my reinforcement: %.1f to the exit, %.1f stay" % [_garrison(r, X), _garrison(r, D)])
	# ---- a line still coming out of its door while its head pours in
	var q := _sim()
	_own(q, D, "A", 300.0)
	_own(q, S, "B", 200.0)
	var hq := q.send(S, D, 1.0)
	while hq["state"] != "absorb":
		q.step(0.02)
	q.step(0.5)
	_own(q, X, "A", 250.0)
	q.skill_cd["A"]["map"] = 0.0
	var qsum := _all(q)
	var qd := _garrison(q, D)
	var still: bool = hq["streaming"]
	q.cast("A", "map", [D, X])
	_finish(q, hq)
	check(still and absf(_garrison(q, D) - qd) < 0.01 and absf(_all(q) - qsum) < 0.01, "a line still leaving its vat: all the rest goes through (D %.1f, X %.1f)" % [_garrison(q, D), _garrison(q, X)])
	# ---- the tunnel closes in the middle of the pour: what is pouring finishes going through (as for a line sent into it)
	var e := _sim()
	_own(e, D, "A", 50.0)
	var he := _attack(e, "B", 40.0, 10.0)
	_own(e, X, "A", 60.0)
	var esum := _all(e)
	var ed := _garrison(e, D)
	e.cast("A", "map", [D, X])
	for i in range(10):
		e.step(0.02)
	for f in e.effects:
		if f["id"] == "portal":
			f["t"] = 0.01
	e.step(0.02)
	check(e.portal_of(D) < 0 and he in e.hordes, "the tunnel is closed with %.1f still outside" % (float(he["units"]) / U))
	_finish(e, he)
	check(absf(_garrison(e, D) - ed) < 0.01 and absf(_all(e) - esum) < 0.01, "closed in the middle: the line finishes going through (D %.1f)" % _garrison(e, D))
	# ---- the exit falls: the rest lands at D again
	var x := _sim()
	_own(x, D, "A", 50.0)
	var hx := _attack(x, "B", 40.0, 10.0)
	_own(x, X, "A", 60.0)
	var xd := _garrison(x, D)
	x.cast("A", "map", [D, X])
	for i in range(10):
		x.step(0.02)
	var xl: float = float(hx["units"]) / U
	x.collapsed[X] = true
	_finish(x, hx)
	check(absf(_garrison(x, D) - (xd - xl)) < 0.05, "the exit falls: the last %.1f land at D (%.1f -> %.1f)" % [xl, xd, _garrison(x, D)])
	# ---- the bridge behind them is cut: those on it fall, the others go through (the same sums as with no tunnel at all)
	var off := []
	for tunnel in [false, true]:
		var b := _sim()
		_own(b, D, "A", 100.0)
		_own(b, S, "B", 90.0)
		var hb := b.send(S, D, 1.0)
		while hb["state"] != "absorb":
			b.step(0.02)
		_own(b, X, "A", 100.0)
		b.skill_cd["A"]["map"] = 0.0
		b.skill_cd["B"]["map"] = 0.0
		var bsum := _all(b)
		var bd := _garrison(b, D)
		b.cast("B", "map", int(hb["spans"][0]["edge"]))
		if tunnel:
			b.cast("A", "map", [D, X])
		_finish(b, hb)
		off.append([_all(b) - bsum, float(b.fall_losses.get("B", 0.0)) / U, bd - _garrison(b, D), 100.0 - _garrison(b, X)])
	check(absf(off[0][0] - off[1][0]) < 0.01 and absf(off[0][1] - off[1][1]) < 0.01 and absf(off[1][2]) < 0.01 and absf(off[1][3] - off[0][2]) < 0.05,
			"bridge cut behind them: without a tunnel %.1f fell and %.1f landed at D, with it %.1f fell and %.1f landed at X (sum off by %.2f / %.2f)"
			% [off[0][1], off[0][2], off[1][1], off[1][3], off[0][0], off[1][0]])
	# ---- decoys, echoes, a retreating line
	for kind in ["decoy", "echo"]:
		var g := _sim()
		_own(g, D, "A", 50.0)
		_own(g, S, "B", 40.0)
		var hg := g.send(S, D, 1.0)
		hg["decoy"] = true
		if kind == "echo":
			hg["echo"] = true
		while hg["state"] != "absorb":
			g.step(0.02)
		for i in range(10):
			g.step(0.02)
		_own(g, X, "A", 30.0)
		g.skill_cd["A"]["map"] = 0.0
		g.cast("A", "map", [D, X])
		_finish(g, hg)
		var jams: int = g.events.filter(func(v): return v["type"] == "disrupt").size()
		check(absf(_garrison(g, D) - 50.0) < 0.01 and absf(_garrison(g, X) - 30.0) < 0.01 and jams == (1 if kind == "echo" else 0),
				"%s: harmless at both ends (%.1f, %.1f), jams %d" % [kind, _garrison(g, D), _garrison(g, X), jams])
	var t := _sim()
	_own(t, D, "A", 50.0)
	var ht := _attack(t, "B", 40.0, 10.0)
	ht["retreat"] = true
	t.cast("A", "map", [D, X])
	check(not ht.has("portal"), "a retreating line keeps its way")
	# ---- host and guest: the same lines, the same place they land, the same bodies let through
	var hs := _sim()
	var gs := _sim()
	_own(hs, D, "A", 50.0)
	var hh := _attack(hs, "B", 40.0, 10.0)
	_own(hs, X, "A", 60.0)
	var net: Node = load("res://scripts/net.gd").new()
	hs.cast("A", "map", [D, X])
	var ok := true
	var frames := 0
	var top := 0.0
	while hh in hs.hordes:
		hs.step(0.05)
		var wire: Dictionary = bytes_to_var(var_to_bytes(net._wire_state(net.snapshot(hs, frames % 20 == 0), frames % 20 == 0)))
		wire = net._unwire_state(wire)
		load("res://scripts/net.gd").apply_snapshot(gs, wire)
		frames += 1
		for a in hs.hordes:
			var o := gs._horde(a["id"])
			ok = ok and not o.is_empty() and gs.pours_at(o) == hs.pours_at(a) and absf(float(o.get("thru", -1.0)) - float(a.get("thru", -1.0))) < 0.05
			top = maxf(top, float(o.get("thru", 0.0)) / U)
		for i in [D, X]:
			ok = ok and gs.nodes[i]["owner"] == hs.nodes[i]["owner"] and absf(_garrison(gs, i) - _garrison(hs, i)) < 0.05
	check(ok and frames > 5 and top > 20.0, "host and guest agree on %d snapshots (%.1f let through)" % [frames, top])
	net.free()
	check("already landing" in str(Rules.SKILLS["portal"]["desc"]), "the card says it")
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
