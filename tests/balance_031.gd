extends SceneTree
## BALANCE 0.31 PROBE (balance prep 2026-12-03, measurement only: it changes no rule number in rules.gd).
## Headless AI-vs-AI (stock SeatAI, both seats, NULL mirror) on 3.0 maps with the game's own 3.0 rules (quota Last Stand,
## rule A, constant bridge speed). Per match: winner, length, how it ended, Last Stand / Very Last Stand reached, quota
## points, who held the SPECIAL T4 node and when, GooGat builds, the strength leader at 3:00 / 4:00 / 5:00.
##   Godot --headless --path . --script res://tests/balance_031.gd -- --maps=Y-06,Y-07 --seeds=20 [--level=Standard]
##        [--set=<JSON>] [--tag=label] [--out=user://b031.jsonl] [--shard=k/n]
## --set keys (applied before every match, reset after): any Rules.BALANCE_KEYS entry (through Rules.apply_balance) plus
##   SPECIAL_GARRISON, SPECIAL_CAP, SPECIAL_PROD, UNIT_SPEED, GAT_POWER, last_stand (bool), quota (bool), hard_end (s),
##   time0 (s: the sim clock starts there, so +60 plays Last Stand 3:00 / VLS 5:00 / end 6:00 in real match time; times are
##   reported in real match time; early-game timers shift with it - an approximation).
## BRAWL_TRIAL_15 is a const: ending the trial is played as {"PROD": PROD / 0.85, "UNIT_SPEED": 0.75 / 0.85} (the door
## rate follows UNIT_SPEED too, which the trial never touched; noted in the report).

var args := {}
var sets := {}
var level := "Standard"
var dt := 0.1
var _maps := {}
var _defaults := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			args[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
	if args.has("set"):
		var o = JSON.parse_string(str(args["set"]))
		if not (o is Dictionary):
			push_error("--set is not a JSON dictionary")
			quit(2)
			return
		sets = o
	level = str(args.get("level", "Standard"))
	_defaults = {"SPECIAL_GARRISON": Rules.SPECIAL_GARRISON, "SPECIAL_CAP": Rules.SPECIAL_CAP, "SPECIAL_PROD": Rules.SPECIAL_PROD,
			"UNIT_SPEED": Rules.UNIT_SPEED, "GAT_POWER": Rules.GAT_POWER, "last_stand": Rules.last_stand, "quota": Rules.quota}
	var seeds := int(args.get("seeds", "20"))
	var codes: Array = Array(str(args.get("maps", "Y-06,Y-07")).split(",", false))
	var jobs := []
	for code in codes:
		var path := _path(code)
		if path == "":
			push_error("no map " + code)
			continue
		for s in range(seeds):
			jobs.append([path, s])
	var shard := str(args.get("shard", "0/1")).split("/")
	var k := int(shard[0])
	var nsh := int(shard[1])
	var f := FileAccess.open(str(args.get("out", "user://b031.jsonl")), FileAccess.WRITE)
	var t0 := Time.get_ticks_msec()
	for j in range(jobs.size()):
		if j % nsh != k:
			continue
		var rec := _play(jobs[j][0], 7000 + int(jobs[j][1]) * 7919)
		rec["seed"] = jobs[j][1]
		rec["tag"] = str(args.get("tag", ""))
		rec["set"] = JSON.stringify(sets)
		f.store_line(JSON.stringify(rec))
	f.close()
	print("b031 %d jobs in %.0f s" % [jobs.size() / nsh, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(0)


func _path(code: String) -> String:
	for fn in DirAccess.get_files_at("res://maps4"):
		if fn.begins_with(code + "-") and fn.ends_with(".json"):
			return "res://maps4/" + fn
	return ""


func _apply() -> void:
	Rules.apply_balance("", {})
	Rules.SPECIAL_GARRISON = _defaults["SPECIAL_GARRISON"]
	Rules.SPECIAL_CAP = _defaults["SPECIAL_CAP"]
	Rules.SPECIAL_PROD = _defaults["SPECIAL_PROD"]
	Rules.UNIT_SPEED = _defaults["UNIT_SPEED"]
	Rules.GAT_POWER = _defaults["GAT_POWER"]
	Rules.last_stand = _defaults["last_stand"]
	Rules.quota = _defaults["quota"]
	var bal := {}
	for key in sets:
		match key:
			"SPECIAL_GARRISON": Rules.SPECIAL_GARRISON = int(sets[key])
			"SPECIAL_CAP": Rules.SPECIAL_CAP = int(sets[key])
			"SPECIAL_PROD": Rules.SPECIAL_PROD = float(sets[key])
			"UNIT_SPEED": Rules.UNIT_SPEED = float(sets[key])
			"GAT_POWER": Rules.GAT_POWER = float(sets[key])
			"last_stand": Rules.last_stand = bool(sets[key])
			"quota": Rules.quota = bool(sets[key])
			"hard_end", "time0": pass
			_:
				var v = sets[key]
				if v is Dictionary:                    # JSON keys are strings: tier dicts need int keys
					var d := {}
					for t in v:
						d[int(t)] = v[t]
					v = d
				bal[key] = v
	if not bal.is_empty():
		Rules.apply_balance("", bal)


func _yaw(m: Dictionary) -> void:
	var pos := MapBuilder.layout(m)
	var lo := Vector3(INF, 0, INF)
	var hi := Vector3(-INF, 0, -INF)
	for kk in pos:
		lo = lo.min(pos[kk])
		hi = hi.max(pos[kk])
	Rules.view_yaw = PI / 2.0 if (hi - lo).z > (hi - lo).x else 0.0


func _play(path: String, seed_value: int) -> Dictionary:
	_apply()
	seed(seed_value)
	if not _maps.has(path):
		_maps[path] = MapBuilder.load_map(path)
	var m: Dictionary = _maps[path].duplicate(true)
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	_yaw(m)
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "null"}, seed_value)
	if sets.has("hard_end"):
		sim.match_hard_end = float(sets["hard_end"])
	var t0 := float(sets.get("time0", 0.0))            # probe-only clock offset: +60 = every timed rule (Last Stand, VLS, hard end)
	sim.time = t0                                      # comes 60 s earlier in real match time; -60 = 60 s later
	var ais := [SeatAI.new("A", 2.5, level), SeatAI.new("B", 2.5, level)]
	for ai in ais:                                     # SeatAI seeds its rng with hash(seat + level) only, so every match
		ai.rng.seed = hash("%s%d" % [ai.seat, seed_value])  # plays the same; the probe reseeds per match (probe only, not the game)
		ai._t = ai.rng.randf() * ai.period
	var specials := []
	for n in sim.nodes:
		if Sim.is_special(n):
			specials.append(n["id"])
	var spec_first := {}                               # special id -> [t, seat] of its first capture
	var spec_hold := {"A": 0.0, "B": 0.0, "": 0.0}     # seconds a side held a special
	var lead := {}
	var ls_t := -1.0
	var vls_t := -1.0
	var checkpoints := [180.0, 240.0, 300.0]
	while not sim.over:
		for ai in ais:
			ai.think(sim, dt)
		sim.step(dt)
		for id in specials:
			var o: String = str(sim.nodes[id]["owner"])
			spec_hold[o] = float(spec_hold.get(o, 0.0)) + dt
			if o != "" and not spec_first.has(id):
				spec_first[id] = [snappedf(sim.time - t0, 0.1), o]
		if ls_t < 0.0 and sim.last_stand_active:
			ls_t = sim.time - t0
		if vls_t < 0.0 and sim.very_last_stand_active:
			vls_t = sim.time - t0
		if not checkpoints.is_empty() and sim.time - t0 >= checkpoints[0]:
			var a := sim.seat_strength("A")
			var b := sim.seat_strength("B")
			lead[str(int(checkpoints[0]))] = "A" if a > b * 1.1 else ("B" if b > a * 1.1 else "=")
			checkpoints.pop_front()
	var reason := "elimination"
	var gats := {"A": 0, "B": 0}
	var launches := 0
	for e in sim.events:
		if e["type"] == "end":
			if e.has("reason"):
				reason = str(e["reason"])
			elif e.get("forced", false):
				reason = "hard_end"
		elif e["type"] == "build_start" and str(e.get("kind", "")) == "machinegoon":
			gats[e["seat"]] = int(gats.get(e["seat"], 0)) + 1
		elif e["type"] == "collapse":
			launches += 1
	var spec_out := []
	for id in specials:
		spec_out.append(spec_first.get(id, [-1, ""]))
	return {"map": str(m.get("code", "")), "level": level, "winner": sim.winner, "t": snappedf(sim.time - t0, 0.1), "reason": reason,
			"ls": ls_t, "vls": vls_t, "qa": sim.quota_of("A"), "qb": sim.quota_of("B"), "specials": spec_out,
			"spec_hold": {"A": snappedf(spec_hold["A"], 1), "B": snappedf(spec_hold["B"], 1)}, "gats": gats, "lead": lead,
			"launches": launches}
