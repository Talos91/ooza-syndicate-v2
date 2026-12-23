extends SceneTree
## GOO SURGE, the lab trial ending (Rules.goo_surge, 2026-12-24), headless:
##   Godot --headless --path . --script res://tests/test_surge.gd [-- --quick]
## Off = nothing of it runs; on = no launch, no quota; the surge (a) per vat and (b) equal totals; 6:00 most platforms; tie -> next lead;
## 8:00 units, then a draw; knockout; towers only; the AI's weights; AI matches always end. Exit code 0 = all passed.

const MAP := "res://maps4/Y-06-strait-2.json"
const RELAY_MAP := "res://maps4/Y-12-hourglass.json"
var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _sim(surge := true, even := false, path := MAP, seed_value := 5) -> Sim:
	Rules.goo_surge = surge
	Rules.surge_even = even
	var m := MapBuilder.load_map(path)
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "null"}, seed_value)
	Rules.goo_surge = false
	Rules.surge_even = false
	return sim


func _give(sim: Sim, a: int, b: int, units := 100.0) -> Array:
	## A holds `a` platforms and B `b` (homes first), the rest neutral. Returns the neutral ids.
	var ids := []
	for seat in ["A", "B"]:
		ids.append(sim.homes[seat])
	var rest: Array = sim.nodes.filter(func(n): return n["node_kind"] != "junction" and not n["id"] in ids).map(func(n): return n["id"])
	for id in rest:
		sim.nodes[id]["owner"] = ""
	for id in ids + rest:
		sim.nodes[id]["units"] = units
	var k := {"A": a - 1, "B": b - 1}
	for seat in ["A", "B"]:
		for i in range(k[seat]):
			sim.nodes[rest.pop_front()]["owner"] = seat
	return rest


func _go(sim: Sim, to: float) -> void:
	while sim.time < to and not sim.over:
		sim.step(0.1)


func _count(sim: Sim, type: String) -> int:
	return sim.events.filter(func(e): return e["type"] == type).size()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	check(not Rules.goo_surge and not Rules.surge_even, "off by default")
	_off()
	_no_launch()
	_production()
	_end()
	_towers()
	_ai()
	if not "--quick" in OS.get_cmdline_user_args():
		_matches()
	print("ALL PASSED" if failures == 0 else "%d FAILURES" % failures)
	quit(1 if failures else 0)


func _off() -> void:
	var s := _sim(false)
	_give(s, 4, 3)
	s.time = 299.0
	_go(s, 302.0)
	check(not s.surge_on and s.last_stand_active and not s.surge_started and s._surge_k.is_empty(), "off: the Last Stand starts at 5:00, no surge")
	check(s.score_text("A") == "QUOTA 0" and Rules.lake_dry_at() == Rules.LAST_STAND_TIME, "off: QUOTA in the bar, the lake dry at the Last Stand")


func _no_launch() -> void:
	var s := _sim(true, false, RELAY_MAP)
	_give(s, 4, 4)
	_go(s, 470.0)
	check(not s.over and s.collapsed.values().count(true) == 0 and _count(s, "collapse") + _count(s, "collapse_warning") == 0,
			"on: tied to 7:50, no platform left or was warned (over %s, collapsed %s)" % [s.over, s.collapsed])
	check(not s.last_stand_active and not s.very_last_stand_active and s.quota.is_empty(), "on: no Last Stand, no Very Last Stand, no quota")
	s.start_last_stand_now()
	s.start_very_last_stand_now()
	check(not s.last_stand_active and not s.very_last_stand_active, "on: the debug Last Stand keys do nothing")
	var fired := false
	for n in s.nodes:
		if n["node_kind"] == "relay" and not fired:
			n["owner"] = "A"
			n["relay_cd"] = 0.0
			fired = s.fire_relay(n["id"])
	check(fired, "on: a relay still fires at 7:50")


func _total(s: Sim, seat: String) -> float:
	var t := 0.0
	for n in s.nodes:
		if n["owner"] == seat and Sim.has_vat(n):
			t += s.production(n)
	return t


func _production() -> void:
	for even in [false, true]:
		var s := _sim(true, even)
		s.catchup_on = false
		_give(s, 5, 2, 0.0)
		s.time = 298.0
		_go(s, 299.5)
		var a0 := _total(s, "A")
		var b0 := _total(s, "B")
		check(s.surge_warning() > 0.0 and s.surge_status().begins_with("GOO SURGE in"), "warned before 5:00: '%s'" % s.surge_status())
		_go(s, 300.5)
		var a1 := _total(s, "A") - a0
		var b1 := _total(s, "B") - b0
		if even:
			check(absf(a1 - b1) < 0.01 and absf(a1 + b1 - (a0 + b0) * (Rules.SURGE_MULT - 1.0)) < 0.01,
					"(b) the same total bonus: A +%.2f, B +%.2f on %.2f / %.2f" % [a1, b1, a0, b0])
		else:
			check(absf(a1 - a0 * (Rules.SURGE_MULT - 1.0)) < 0.01 and absf(b1 - b0 * (Rules.SURGE_MULT - 1.0)) < 0.01,
					"(a) every vat x%.1f: A +%.2f on %.2f, B +%.2f on %.2f" % [Rules.SURGE_MULT, a1, a0, b1, b0])
		var vat: Dictionary = s.nodes[s.homes["B"]]
		vat["units"] = 0.0
		var rate := s.production(vat)
		s.step(0.1)
		check(absf(vat["units"] - rate * 0.1) < 0.02, "the vat really makes what the readout says (%.3f, %.3f)" % [vat["units"], rate * 0.1])
		vat["units"] = Rules.CAPS[vat["tier"]]
		s.step(0.1)
		check(vat["units"] <= Rules.CAPS[vat["tier"]], "never over the cap")


func _end() -> void:
	var s := _sim()
	_give(s, 4, 3)
	_go(s, 359.8)
	check(not s.over, "ahead, but it plays to 6:00")
	_go(s, 361.0)
	check(s.over and s.winner == "A" and s.end_reason == "platforms" and absf(s.time - 360.0) < 0.2, "6:00: most platforms wins (%s, %s, %.1f)" % [s.winner, s.end_reason, s.time])
	check(s.end_reason_line().begins_with("MOST PLATFORMS"), "end line '%s'" % s.end_reason_line())
	s = _sim()                                          # tie, then a lead
	var rest := _give(s, 3, 3)
	s.nodes[s.homes["A"]]["units"] = 100.0
	_go(s, 380.0)
	check(not s.over and s.surge_overtime and s.surge_status() == "TIED: NEXT LEAD WINS", "a tie at 6:00 plays on ('%s')" % s.surge_status())
	check(s.surge_running() and not s._surge_k.is_empty(), "the surge keeps running in the tie")
	s.nodes[rest[0]]["owner"] = "B"
	s.step(0.1)
	check(s.over and s.winner == "B" and s.end_reason == "platforms" and s.end_reason_line().begins_with("FIRST TO LEAD"), "the next lead wins (%s)" % s.winner)
	s = _sim()                                          # a loss is a change in who holds more too
	_give(s, 3, 3)
	_go(s, 370.0)
	for n in s.nodes:
		if n["owner"] == "B" and n["id"] != s.homes["B"]:
			n["owner"] = ""
			break
	s.step(0.1)
	check(s.over and s.winner == "A", "losing a platform in the tie loses")
	for units in [[400.0, 100.0, "A"], [100.0, 400.0, "B"], [100.0, 100.0, ""]]:   # 8:00
		s = _sim()
		_give(s, 3, 3)
		_go(s, 479.8)
		var open := not s.over
		for n in s.nodes:
			if n["owner"] != "":
				n["units"] = units[0] if n["owner"] == "A" else units[1]
		for n in s.nodes:
			n["build_kind"] = ""
		s._surge_k = {}
		s.step(0.3)
		check(open and s.over and s.winner == units[2] and s.end_reason == "units" and s.time < 480.5,
				"8:00 still tied, units %s: winner '%s' (%s) '%s'" % [units, s.winner, s.end_reason, s.end_reason_line()])
		check((s.draw_line != "") == (units[2] == ""), "a call-out line only for the draw")
	s = _sim()                                          # knockout
	_give(s, 3, 3)
	s.time = 310.0
	for n in s.nodes:
		if n["owner"] == "B":
			n["owner"] = "A"
	s.step(0.1)
	check(s.over and s.winner == "A" and s.end_reason == "knockout", "knockout still ends it at once")


func _tower_seat(s: Sim, seat: String) -> void:
	for n in s.nodes:
		if n["owner"] == seat:
			n["node_kind"] = "vat"
			n["structure"] = "machinegoon"
			n["relay"] = ""


func _towers() -> void:
	var s := _sim()
	_give(s, 2, 2)
	_tower_seat(s, "B")
	s.time = 200.0
	s.step(0.1)
	check(s.towers_only("B") and not s.over, "towers only against 2 platforms: plays on")
	for n in s.nodes:
		if n["owner"] == "" and n["node_kind"] != "junction":
			n["owner"] = "A"
			break
	s.step(0.1)
	check(s.over and s.winner == "A" and s.end_reason == "towers_only", "the rival holds 3: towers only loses (%s)" % s.end_reason)
	s = _sim()
	_give(s, 2, 1)
	_tower_seat(s, "A")
	_go(s, 361.0)
	check(s.over and s.winner == "B" and s.end_reason == "towers_only", "6:00: a towers-only leader cannot win (%s, %s)" % [s.winner, s.end_reason])
	s = _sim()
	_give(s, 2, 2)
	_tower_seat(s, "A")
	_tower_seat(s, "B")
	_go(s, 490.0)
	check(s.over and s.time < 480.5, "both towers only: it still ends at 8:00 (%.1f)" % s.time)


func _ai() -> void:
	var s := _sim()
	var rest := _give(s, 4, 3)
	var ai := SeatAI.new("A", 2.5, "Standard")
	var rival: Dictionary = s.nodes[s.homes["B"]]
	var neutral: Dictionary = s.nodes[rest[0]]
	s.time = 200.0
	check(ai._surge_score(s, rival, 5.0, 8.0) == 0.0 and ai._surge_guard(s) == 0.0, "AI: nothing changes before 4:00")
	s.time = 310.0
	check(ai._surge_score(s, rival, 5.0, 8.0) > ai._surge_score(s, neutral, 5.0, 8.0) and ai._surge_score(s, neutral, 5.0, 8.0) > 0.0,
			"AI: a rival's platform is worth more than a neutral one, both more than nothing")
	s.time = 350.0
	check(ai._surge_score(s, rival, 15.0, 8.0) < 0.0, "AI: no line that lands after the lake is dry")
	check(ai._surge_guard(s) > 0.0, "AI: a guard stays on every platform near the end")
	var off := _sim(false)
	off.time = 350.0
	check(ai._surge_score(off, off.nodes[0], 5.0, 8.0) == 0.0 and ai._surge_guard(off) == 0.0, "AI: Last Stand play untouched")


func _matches() -> void:
	for path in [MAP, RELAY_MAP]:
		for even in [false, true]:
			var s := _sim(true, even, path, 11)
			var ais := [SeatAI.new("A", 2.5, "Standard"), SeatAI.new("B", 2.5, "Standard")]
			while not s.over and s.time < 500.0:
				for ai in ais:
					ai.think(s, 0.1)
				s.step(0.1)
			check(s.over and s.time < 480.5 and s.collapsed.values().count(true) == 0,
					"AI match %s even %s: ends %.0f s, '%s' by %s, held %d-%d" % [path.get_file(), even, s.time, s.winner, s.end_reason, s.platforms_held("A"), s.platforms_held("B")])
