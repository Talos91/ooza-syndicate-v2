extends SceneTree
## END RULES (Daniele 2026-12-11), headless:  Godot --headless --path . --script res://tests/test_end_rules.gd [-- --quick]
##   J2 KNOCKOUT: "a game disappearing is a hard loss" - a seat with no node and no unit left (lines, throws, monsters
##      included) loses at once; before 0.31.6 the quota Last Stand kept every seat in until the last launch.
##   J3 TOWERS ONLY: "if a player is still alive but only holds a laser tower that player cannot win, hence when the quota
##      of the adversary is 3 or more game should conclude" (Rules.TOWERS_ONLY_QUOTA).
## The end screen's reason line (Hud.end_reason_line) and the AI sweep (no stalled knockout in real AI matches) ride along.
## Exit code 0 = all passed. --quick skips the AI sweep.

const MAPS := ["res://maps4/Y-06-strait-2.json", "res://maps4/Y-07-ferry.json"]
var failures := 0
var TQ: int = int((Rules as Script).get_script_constant_map().get("TOWERS_ONLY_QUOTA", 3))   # (absent before 0.31.6)


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _rules3() -> void:
	Rules.quota = true
	Rules.JOINTS = true
	Rules.RELAY_SET = true
	Rules.GAT_REACH = Rules.R
	Rules.GAT_POWER = 1.0
	Rules.GAT_AMMO = 1.0 / 3.0
	Rules.UNIT_SPEED = 0.75
	Rules.VAT_UPGRADE_PAUSES = false


func _sim(path: String, seed_value := 5) -> Sim:
	var m := MapBuilder.load_map(path)
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember"}, seed_value)
	return sim


func _reason(sim: Sim) -> String:
	var r = sim.get("end_reason")                    # (absent before 0.31.6: null)
	return "" if r == null else str(r)


func _towers(sim: Sim, seat: String) -> bool:
	return sim.has_method("towers_only") and bool(sim.call("towers_only", seat))


func _line(sim: Sim) -> String:
	return str(sim.call("end_reason_line")) if sim.has_method("end_reason_line") else ""


func _steps(sim: Sim, secs: float) -> void:
	var t := 0.0
	while t < secs and not sim.over:
		sim.step(0.1)
		t += 0.1


func _wipe(sim: Sim, seat: String, keep: Array = []) -> void:
	## Takes everything from `seat` (its nodes go to the rival, except `keep`), its lines, throws and monsters.
	var rival := "A" if seat == "B" else "B"
	for n in sim.nodes:
		if n["owner"] == seat and not n["id"] in keep:
			n["owner"] = rival
			n["streaming"] = {}
	sim.hordes = sim.hordes.filter(func(h): return h["owner"] != seat)
	sim.flights = sim.flights.filter(func(f): return f["seat"] != seat)
	sim.monsters = sim.monsters.filter(func(m): return m["seat"] != seat)


func _home(sim: Sim, seat: String) -> int:
	for n in sim.nodes:
		if n["owner"] == seat:
			return n["id"]
	return -1


func _common_owned_by(sim: Sim, seat: String) -> int:
	for n in sim.nodes:
		if n["owner"] == seat and str(n["node_kind"]) not in ["relay", "special", "junction"]:
			return n["id"]
	return -1


func _init() -> void:
	_rules3()
	check((Rules as Script).get_script_constant_map().get("TOWERS_ONLY_QUOTA", -1) == 3, "rules.gd names the rule: TOWERS_ONLY_QUOTA = 3")
	for path in MAPS:
		_knockout(path)
		_towers_only(path)
	_hud_lines()
	if not "--quick" in OS.get_cmdline_user_args():
		_ai_sweep()
	print("test_end_rules: %d failure(s)" % failures)
	quit(1 if failures else 0)


func _knockout(path: String) -> void:
	var tag := path.get_file().substr(0, 4)
	# K1: before the Last Stand - everything gone: out at once, the rival wins, reason KNOCKOUT
	var s := _sim(path)
	_steps(s, 2.0)
	_wipe(s, "B")
	s.step(0.1)
	check(s.over and s.winner == "A" and _reason(s) == "knockout",
			"%s K1 wiped before the Last Stand: over at once, A wins, KNOCKOUT (over %s, winner '%s', reason '%s')" % [tag, s.over, s.winner, _reason(s)])
	# K2 (THE BUG): during the quota Last Stand - wiped out, the match still ran to the last launch
	s = _sim(path)
	_steps(s, 2.0)
	s.start_last_stand_now()
	check(s.last_stand_active, "%s K2 the Last Stand (quota) runs" % tag)
	_wipe(s, "B")
	s.step(0.1)
	check(s.over and s.winner == "A" and _reason(s) == "knockout",
			"%s K2 wiped during the Last Stand: over at once, A wins, KNOCKOUT (over %s, winner '%s', reason '%s')" % [tag, s.over, s.winner, _reason(s)])
	check(s.is_out("B") and not s.is_out("A"), "%s K2 B is out, A is not" % tag)
	# K3: during the Last Stand B's last platform launches (it banks its points) and B has nothing left: out at once
	s = _sim(path)
	_steps(s, 2.0)
	s.start_last_stand_now()
	var last := _common_owned_by(s, "B")
	_wipe(s, "B", [last])
	s.step(0.1)
	check(not s.over, "%s K3 B still holds one platform: the match goes on" % tag)
	s._drop_node(last)
	s.step(0.1)
	check(s.over and s.winner == "A", "%s K3 B's last platform launched, nothing left: over, A wins (over %s, winner '%s', reason '%s', quota %s)" % [tag, s.over, s.winner, _reason(s), str(s.quota)])
	# K4: a line on a bridge keeps B in; when it is gone B is out
	s = _sim(path)
	_steps(s, 2.0)
	s.start_last_stand_now()
	var hb := _home(s, "B")
	var ha := _home(s, "A")
	s.nodes[hb]["units"] = 40.0
	var h := s.send(hb, ha, 1.0)
	check(not h.is_empty(), "%s K4 B sends a line from its home" % tag)
	_steps(s, 1.0)                                   # the door emits: units on the bridge
	_wipe_nodes_only(s, "B")
	s.step(0.1)
	check(not s.over and not s.is_out("B"), "%s K4 B with only a line on a bridge is still in (over %s)" % [tag, s.over])
	s.hordes = s.hordes.filter(func(x): return x["owner"] != "B")
	s.step(0.1)
	check(s.over and s.winner == "A" and _reason(s) == "knockout", "%s K4 the line gone: KNOCKOUT, A wins (reason '%s')" % [tag, _reason(s)])
	# K5: a Ghost Line (decoy) never keeps a seat in, Last Stand included
	s = _sim(path)
	_steps(s, 2.0)
	s.start_last_stand_now()
	hb = _home(s, "B")
	ha = _home(s, "A")
	var droute := s.find_route(hb, ha)
	_wipe(s, "B")
	var dec := s._new_horde("B", 5.0, droute)
	dec["decoy"] = true
	s.hordes.append(dec)
	s.step(0.1)
	check(s.over and s.winner == "A", "%s K5 only a Ghost Line left: out, A wins" % tag)
	# K6: both wiped in the same step during the Last Stand: the quota decides (most points wins)
	s = _sim(path)
	_steps(s, 2.0)
	s.start_last_stand_now()
	s.quota = {"A": 2, "B": 5}
	for n in s.nodes:
		if n["owner"] != "":
			n["owner"] = ""
	s.hordes = []
	s.flights = []
	s.monsters = []
	s.step(0.1)
	check(s.over and s.winner == "B" and _reason(s) == "quota", "%s K6 both wiped at once: the quota decides, B (5) wins (winner '%s', reason '%s')" % [tag, s.winner, _reason(s)])


func _wipe_nodes_only(s: Sim, seat: String) -> void:
	var rival := "A" if seat == "B" else "B"
	for n in s.nodes:
		if n["owner"] == seat:
			n["owner"] = rival
			n["streaming"] = {}


func _towers_only(path: String) -> void:
	var tag := path.get_file().substr(0, 4)
	# T1: B holds only a Googatling, no unit out: the match goes on while A's quota < 3, ends at 3 for A
	var s := _sim(path)
	_steps(s, 2.0)
	s.start_last_stand_now()
	var t := _common_owned_by(s, "B")
	_wipe(s, "B", [t])
	s.nodes[t]["structure"] = "machinegoon"
	s.nodes[t]["build_kind"] = ""
	s.quota = {"A": 2, "B": 4}
	s.step(0.1)
	check(not s.over, "%s T1 B only a Googatling, A quota 2: the match goes on" % tag)
	check(s.has_method("towers_only") and _towers(s, "B") and not _towers(s, "A"), "%s T1 towers_only(B) true, towers_only(A) false" % tag)
	s.quota = {"A": 3, "B": 4}
	s.step(0.1)
	check(s.over and s.winner == "A" and _reason(s) == "towers_only",
			"%s T1 A quota 3: over, A wins, ONLY TOWERS (over %s, winner '%s', reason '%s')" % [tag, s.over, s.winner, _reason(s)])
	# T2: a Laser tower counts as a tower too
	s = _sim(path)
	_steps(s, 2.0)
	s.start_last_stand_now()
	t = _common_owned_by(s, "B")
	_wipe(s, "B", [t])
	s.nodes[t]["structure"] = "laser"
	s.quota = {"A": 3}
	s.step(0.1)
	check(s.over and s.winner == "A" and _reason(s) == "towers_only", "%s T2 only a Laser tower, A quota 3: A wins (reason '%s')" % [tag, _reason(s)])
	# T3 (no false end): a vat next to the tower, a line out, or a vat being restored keeps B in
	for variant in ["vat", "line", "restore"]:
		s = _sim(path)
		_steps(s, 2.0)
		s.start_last_stand_now()
		var hb := _home(s, "B")
		var ha := _home(s, "A")
		t = _common_owned_by(s, "B")
		if variant == "line":
			s.nodes[hb]["units"] = 40.0
			s.send(hb, ha, 1.0)
			_steps(s, 1.0)
		if variant == "line":                         # (the line stays out: only the nodes go)
			for n in s.nodes:
				if n["owner"] == "B" and n["id"] != t:
					n["owner"] = "A"
					n["streaming"] = {}
		else:
			_wipe(s, "B", [t, hb] if variant == "vat" else [t])
		s.nodes[t]["structure"] = "machinegoon"
		s.nodes[t]["build_kind"] = "vat_restore" if variant == "restore" else ""
		if variant == "vat":
			s.nodes[hb]["structure"] = "vat"
		s.quota = {"A": 6}
		s.step(0.1)
		check(not s.over, "%s T3 B tower + %s: the match goes on at A quota 6 (over %s, reason '%s')" % [tag, variant, s.over, _reason(s)])
	# T4: before any launch (quota 0) towers only is not yet an end
	s = _sim(path)
	_steps(s, 2.0)
	t = _common_owned_by(s, "B")
	_wipe(s, "B", [t])
	s.nodes[t]["structure"] = "machinegoon"
	s.step(0.1)
	check(not s.over, "%s T4 towers only, rival quota 0: the match goes on" % tag)


func _hud_lines() -> void:
	var s := _sim(MAPS[0])
	_steps(s, 2.0)
	_wipe(s, "B")
	s.step(0.1)
	var line := _line(s)
	check(line.begins_with("KNOCKOUT"), "end screen: knockout line '%s'" % line)
	s = _sim(MAPS[0])
	_steps(s, 2.0)
	s.start_last_stand_now()
	var t := _common_owned_by(s, "B")
	_wipe(s, "B", [t])
	s.nodes[t]["structure"] = "machinegoon"
	s.quota = {"A": 3}
	s.step(0.1)
	line = _line(s)
	check(line.begins_with("ONLY TOWERS LEFT"), "end screen: towers-only line '%s'" % line)


func _ai_sweep() -> void:
	## Real AI matches (Training vs Expert, so one side gets wiped): no step where a seat has nothing left and the match
	## goes on; tower-only seats end at the rival's quota 3. Counts how the matches ended.
	var ends := {}
	var stalls := 0
	var tower_stalls := 0
	for path in MAPS:
		for seed_value in [3, 11]:
			var s := _sim(path, seed_value)
			var sa := SeatAI.new("A", 2.0, "Expert")
			var sb := SeatAI.new("B", 2.0, "Training")
			var n := 0
			while not s.over and n < 5200:
				sa.think(s, 0.1)
				sb.think(s, 0.1)
				s.step(0.1)
				n += 1
				if s.over:
					break
				var alive := s._alive_seats()
				for seat in ["A", "B"]:
					if not alive.has(seat):
						stalls += 1
					var rival := "A" if seat == "B" else "B"
					if _towers(s, seat) and s.quota_of(rival) >= TQ and not _towers(s, rival):
						tower_stalls += 1
			var why := _reason(s) + ("/" + s.quota_reason if s.quota_reason != "" else "")
			ends[why] = int(ends.get(why, 0)) + 1
			print("  sweep %s seed %d: over %s at %.0f s, winner '%s', reason %s, quota %s" % [path.get_file().substr(0, 4), seed_value, s.over, s.time, s.winner, why, str(s.quota)])
	check(stalls == 0, "AI sweep: no step with a wiped-out seat and the match still on (%d steps)" % stalls)
	check(tower_stalls == 0, "AI sweep: no step with a towers-only seat at rival quota >= 3 and the match still on (%d)" % tower_stalls)
	print("  sweep ends: %s" % str(ends))
