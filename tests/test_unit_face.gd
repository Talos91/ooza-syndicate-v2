extends SceneTree
## LIVING UNIT PORTRAITS (UnitFace, headless): what the portraits feel, on a real Sim. Priorities, least times, cooldowns, no flicker;
## the rival's portrait gives nothing away (fog, decoys, private casts); every pose and rig is complete.
##   Godot --headless --path . --script res://tests/test_unit_face.gd
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	fails += 0 if ok else 1


func _sim() -> Sim:
	var path := ""
	for f in DirAccess.get_files_at("res://maps4"):
		if f.begins_with("Y-06") and f.ends_with(".json"):
			path = "res://maps4/" + f
	var mp: Dictionary = MapBuilder.load_map(path)
	var seats := {}
	for s in mp["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(mp, MapBuilder.layout(mp), seats, {"A": "vex", "B": "null"}, 1)
	return sim


func _home(sim: Sim, seat: String) -> int:
	for n in sim.nodes:
		if n["owner"] == seat:
			return n["id"]
	return -1


func _ids(m: UnitFace.Mind) -> Array:
	return m.log_.map(func(e): return e[1])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id in UnitFace.REACT:
		check(UnitFace.POSE.has(id), "pose for " + id)
	for f in Rules.FACTIONS:
		check(UnitFace.RIG.has(f) and UnitFace.atlas(f) != null and UnitFace.atlas(f).get_size() == Vector2(512, 256), "rig + atlas for " + f)
	# --- priorities and times
	var m := UnitFace.Mind.new("A", "A")
	m.react("ATTACK", 0.0)
	m.react("LOST", 0.2)
	m.tick(0.3)
	check(m.cur == "ATTACK", "a stronger one waits the least time (%.1f s)" % UnitFace.MIN_S)
	m.tick(0.75)
	check(m.cur == "LOST", "then it cuts in")
	m.react("ATTACK", 0.9)
	m.tick(1.6)
	check(m.cur == "LOST", "a weaker one never cuts in")
	m.tick(2.7)
	check(m.cur == "IDLE", "and is dropped when it waited too long; back to rest")
	m.react("ATTACK", 3.0)
	check(m.cur == "IDLE", "cooldown: no second ATTACK at once")
	m.react("LOST", 3.0)
	m.react("VICTORY", 3.1)
	m.react("LOST", 9.0)
	m.tick(60.0)
	check(m.cur == "VICTORY", "the end cuts in at once and stays")
	# --- a storm of requests never flickers
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	m = UnitFace.Mind.new("A", "A")
	var keys := UnitFace.REACT.keys().filter(func(k): return UnitFace.REACT[k]["prio"] in range(1, 9))
	var t := 0.0
	while t < 300.0:
		m.react(keys[rng.randi() % keys.size()], t)
		m.tick(t)
		t += 0.1
	var least := INF
	for i in range(1, m.log_.size()):
		if UnitFace.REACT[m.log_[i - 1][1]]["prio"] > 0:
			least = minf(least, m.log_[i][0] - m.log_[i - 1][0])
	check(least >= UnitFace.MIN_S - 0.001, "300 s of requests every 0.1 s: %d changes, the shortest %.2f s" % [m.log_.size(), least])
	# --- a real attack
	var sim := _sim()
	var a := _home(sim, "A")
	var b := _home(sim, "B")
	var you := UnitFace.Mind.new("A", "A")
	var foe := UnitFace.Mind.new("B", "A")
	sim.nodes[a]["units"] = 40.0
	sim.nodes[b]["units"] = 40.0
	for k in range(5):
		sim.step(0.1)
		you.feed(sim, 0.5)
		foe.feed(sim, 0.5)
	check(you.cur == "IDLE" and foe.cur == "IDLE", "at rest while nothing happens")
	# a rival decoy and a rival real line look the same to its portrait and to yours
	var got := []
	for decoy in [false, true]:
		var s2 := _sim()
		s2.nodes[_home(s2, "B")]["units"] = 40.0
		var y := UnitFace.Mind.new("A", "A")
		var r := UnitFace.Mind.new("B", "A")
		y.feed(s2, 0.5)
		r.feed(s2, 0.5)
		if decoy:
			s2._spawn_decoy("B", _home(s2, "B"), _home(s2, "A"), 10.0, false)
		else:
			s2.send_units(_home(s2, "B"), _home(s2, "A"), 0.5) if s2.has_method("send_units") else s2.send(_home(s2, "B"), _home(s2, "A"), 0.5)
		for k in range(8):
			s2.step(0.1)
			y.feed(s2, 0.5)
			r.feed(s2, 0.5)
		got.append([_ids(y), _ids(r)])
	check(got[0] == got[1] and "ATTACKED" in got[0][0] and "ATTACK" in got[0][1], "a decoy reads exactly like a real line: %s" % str(got))
	# the rival's fog: its line inside it is not told, and is told when it comes out / the fog ends
	var s3 := _sim()
	var hb := _home(s3, "B")
	s3.nodes[hb]["units"] = 40.0
	s3._add_effect("fog", "B", "node", hb, 100.0, {"radius": 500.0})
	var r3 := UnitFace.Mind.new("B", "A")
	var y3 := UnitFace.Mind.new("A", "A")
	r3.feed(s3, 0.5)
	y3.feed(s3, 0.5)
	s3._spawn_decoy("B", hb, _home(s3, "A"), 10.0, false)
	var spare := -1
	for n in s3.nodes:
		if n["owner"] == "" and str(n.get("relay", "")) == "" and str(n.get("node_kind", "")) != "junction":
			spare = n["id"]
	s3.nodes[spare]["owner"] = "B"
	for k in range(8):
		s3.step(0.1)
		r3.feed(s3, 0.5)
		y3.feed(s3, 0.5)
	check(r3.log_.is_empty() and y3.log_.is_empty(), "inside the rival's fog nothing is told (%s %s)" % [_ids(r3), _ids(y3)])
	s3.effects.clear()
	s3._index_effects()
	r3.feed(s3, 0.5)
	check(not r3.log_.is_empty(), "told once the fog is gone (%s)" % [_ids(r3)])
	# casts: private ones and ones that do not touch you stay unseen on the rival's portrait
	var r4 := UnitFace.Mind.new("B", "A")
	r4.on_fx({"type": "skill", "id": "ghost_line", "seat": "B", "private": "B", "affects": []}, sim)
	r4.on_fx({"type": "skill", "id": "fortify", "seat": "B", "affects": []}, sim)
	check(r4.cur == "IDLE", "the rival's decoy / unseen cast: no reaction")
	r4.on_fx({"type": "skill", "id": "scorch", "seat": "B", "affects": ["A"]}, sim)
	check(r4.cur == "SKILL", "a cast that touches you: it gloats")
	var y4 := UnitFace.Mind.new("A", "A")
	y4.on_fx({"type": "skill", "id": "scorch", "seat": "B", "affects": ["A"]}, sim)
	check(y4.cur == "HIT", "and yours is hit")
	# platforms, lead, Last Stand, the end
	var y5 := UnitFace.Mind.new("A", "A")
	var r5 := UnitFace.Mind.new("B", "A")
	for x in [y5, r5]:
		x.feed(sim, 0.5)
	sim.nodes[b]["owner"] = "A"
	for x in [y5, r5]:
		x.feed(sim, 0.5)
	check(y5.cur == "CAPTURE" and r5.cur == "LOST", "a platform changes hands: CAPTURE / LOST")
	sim.time = 60.0
	for k in range(4):
		y5.feed(sim, 0.8)
		r5.feed(sim, 0.2)
		sim.time += 3.0
	check(y5.cur == "WINNING" and r5.cur == "LOSING", "clearly ahead / behind (%s / %s)" % [y5.cur, r5.cur])
	y5.feed(sim, 0.62)
	sim.time += 5.0
	y5.feed(sim, 0.62)
	check(y5.cur == "WINNING", "it holds until %.0f %%" % (UnitFace.LEAD[1] * 100.0))
	y5.feed(sim, 0.55)
	check(y5.cur == "IDLE", "then rests")
	sim.last_stand_active = true
	y5.feed(sim, 0.5)
	check(y5.cur == "LAST_STAND" and y5.tense, "Last Stand")
	sim.over = true
	sim.winner = "A"
	for x in [y5, r5]:
		x.feed(sim, 0.5)
	check(y5.cur == "VICTORY" and r5.cur == "DEFEAT", "victory / defeat")
	print("ALL PASSED" if fails == 0 else "%d FAILURES" % fails)
	quit(mini(fails, 1))
