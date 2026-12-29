extends SceneTree
## The result's line on what decided the match (TurningPoint): each fact from counted events, both sides the same fact, none = no line.
##   Godot --headless --path . --script res://tests/test_turning_point.gd

var bad := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	bad += 0 if ok else 1


func _initialize() -> void:
	_run.call_deferred()


func _sim(events: Array, winner := "A", lost := 1000.0) -> Sim:
	var map := MapBuilder.load_map("res://maps4/Y-06-strait-2.json")
	var seats := {}
	for q in map["seats"]["1v1"]:
		seats[int(q["node"])] = q["seat"]
	var s := Sim.new()
	s.setup(map, MapBuilder.layout(map), seats, {"A": "null", "B": "ember"}, 7, {})
	s.time = 300.0
	s.over = true
	s.winner = winner
	s.combat_losses = {"B": lost, "A": lost}
	s.events = events
	return s


func _said(s: Sim, a: String, b: String, what: String) -> void:
	var la := TurningPoint.line(s, "A")
	var lb := TurningPoint.line(s, "B")
	check(la == a and lb == b, "%s | A: %s | B: %s" % [what, la, lb])
	var e: Variant = JSON.parse_string(JSON.stringify(s.events))    # an online guest's copy: every number a float
	s.events = e
	check(TurningPoint.line(s, "A") == la and TurningPoint.line(s, "B") == lb, what + ": the same from an online guest's copy")


func _take(t: float, node: int, seat: String, from: String) -> Dictionary:
	return {"t": t, "type": "capture", "node": node, "seat": seat, "from": from}


func _run() -> void:
	var u := Rules.SCALE
	var probe := _sim([])
	var relay := -1
	for n in probe.nodes:
		if n["relay"] != "":
			relay = n["id"]
	var free := []
	for n in probe.nodes:
		if not n["id"] in probe.homes.values():
			free.append(n["id"])
	_said(probe, "", "", "nothing stands out: no line")
	var got := free.slice(0, 3).map(func(i): return _take(100.0, i, "B", ""))
	var minute := free.slice(0, 3).map(func(i): return _take(260.0, i, "A", "B"))
	_said(_sim(minute), "You took 3 platforms in the last minute.", "You lost 3 platforms in the last minute.", "last minute")
	_said(_sim(minute.slice(0, 2)), "", "", "two platforms are not enough")
	_said(_sim(minute + [_take(280.0, free[0], "B", "A")]), "", "", "one won back again: not lost")
	_said(_sim(minute.map(func(e): return e.merged({"t": 200.0}, true))), "", "", "earlier than the last minute")
	_said(_sim([{"t": 50.0, "type": "fall", "seat": "B", "units": 84.0 * u, "why": "relay", "by": "A", "relay": relay}]),
			"Your relay threw 84 rival units off.", "The rival's relay threw 84 of your units off.", "relay")
	_said(_sim([{"t": 50.0, "type": "fall", "seat": "B", "units": 84.0 * u, "why": "relay", "by": "A", "relay": relay}], "A", 1000.0 * u), "", "", "84 of 1000 lost units: too small a share")
	_said(_sim([{"t": 50.0, "type": "fall", "seat": "B", "units": 50.0 * u, "why": "relay", "by": "B", "relay": relay}]),
			"The rival's own relay threw off 50 of its units.", "Your own relay threw 50 of your units off.", "own relay")
	_said(_sim([{"t": 50.0, "type": "fall", "seat": "A", "units": 84.0 * u, "why": "relay", "by": "B", "relay": relay}]), "", "", "the winner's losses decide nothing")
	_said(_sim([{"t": 50.0, "type": "meltdown", "seat": "A", "killed": 60.0 * u}]), "Your %s killed 60 rival units." % Rules.SKILLS["core_meltdown"]["name"],
			"The rival's %s killed 60 of your units." % Rules.SKILLS["core_meltdown"]["name"], "skill")
	_said(_sim([{"t": 50.0, "type": "fall", "seat": "B", "units": 70.0 * u}]), "70 rival units fell off the bridges.", "70 of your units fell off the bridges.", "falls")
	_said(_sim(got), "You came back from 3 platforms behind.", "You were 3 platforms ahead at 1:40.", "comeback")
	_said(_sim([{"t": 90.0, "type": "last_stand"}] + got), "", "", "platforms after Collection Day started: no comeback")
	_said(_sim([_take(150.0, probe.homes["B"], "A", "B")]), "You took the rival's home at 2:30.", "You lost your home at 2:30.", "home")
	_said(_sim([_take(290.0, probe.homes["B"], "A", "B")]), "", "", "a home lost in the final rush is only the end")
	var q := _sim([{"t": 270.0, "type": "launch", "seat": "B", "points": 3}, {"t": 280.0, "type": "launch", "seat": "A", "points": 1}, {"t": 299.0, "type": "launch", "seat": "A", "points": 5}])
	q.last_stand_active = true
	q.end_reason = "quota"
	_said(q, "The last launch gave you the lead.", "The last launch cost you the lead.", "last launch")
	q.end_reason = "knockout"
	_said(q, "", "", "a knockout: the points did not decide")
	_said(_sim(minute + [{"t": 50.0, "type": "fall", "seat": "B", "units": 84.0 * u, "why": "relay", "by": "A", "relay": relay}]),
			"Your relay threw 84 rival units off.", "The rival's relay threw 84 of your units off.", "two facts: the heavier one (84 of 40 beats 3 of 3)")
	_said(_sim(minute, ""), "", "", "a draw has no line")
	print("test_turning_point: %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
	quit(1 if bad else 0)
