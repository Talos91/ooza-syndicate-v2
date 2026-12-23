extends SceneTree
## ENDING STUDY (lab trial 2026-12-24, measurement only): stock SeatAI against itself (NULL mirror) on 3.0 maps, seats swapped, for the
## three endings: "ls" (Last Stand / quota, today), "a" (GOO SURGE per vat), "b" (GOO SURGE, equal total bonus). One process, many threads.
##   Godot --headless --path . --script res://tests/ending_study.gd -- --maps=Y-06,Y-14 --seeds=10 [--from=0] [--modes=ls,a,b] [--hit]
##        [--level=Standard] [--threads=8] --out=C:/x.jsonl
## --hit: at 2:00 the seat "A" loses one vat that is not its home (its fullest) to the rival, held by 10 shown units: what an early loss
## costs in each ending (compare with the same seeds without it).
## One JSON line per match: per second the platforms held (h), units (s) and quota (q) of A and B; tests/ending_report.py reads it.

const DT := 0.1
const HIT_AT := 120.0
var args := {}
var level := "Standard"
var jobs: Array = []
var recs: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=")
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	level = str(args.get("level", "Standard"))
	for code in str(args.get("maps", "Y-06")).split(","):
		var path := ""
		for fn in DirAccess.get_files_at("res://maps4"):
			if fn.begins_with(code + "-") and fn.ends_with(".json"):
				path = "res://maps4/" + fn
		var m := MapBuilder.load_map(path)
		var lay := MapBuilder.layout(m)
		for i in range(int(args.get("from", "0")), int(args.get("from", "0")) + int(args.get("seeds", "10"))):
			for swap in [false, true]:
				for mode in str(args.get("modes", "ls,a,b")).split(","):
					jobs.append(_make(m, lay, code, i, swap, mode))
	var t0 := Time.get_ticks_msec()
	recs.resize(jobs.size())
	var g := WorkerThreadPool.add_group_task(_play, jobs.size(), int(args.get("threads", "8")), true)
	WorkerThreadPool.wait_for_group_task_completion(g)
	var f := FileAccess.open(str(args["out"]), FileAccess.WRITE)
	for r in recs:
		f.store_line(JSON.stringify(r))
	f.close()
	print("ending_study %d matches in %.0f s" % [jobs.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	quit(0)


func _make(m0: Dictionary, lay: Dictionary, code: String, i: int, swap: bool, mode: String) -> Dictionary:
	## (on the main thread: the map helpers cache)
	var m: Dictionary = m0.duplicate(true)
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = ("B" if s["seat"] == "A" else "A") if swap else s["seat"]
	var seed_value := 7000 + i * 7919
	Rules.goo_surge = mode != "ls"
	Rules.surge_even = mode == "b"
	var sim := Sim.new()
	sim.setup(m, lay.duplicate(true), seats, {"A": "null", "B": "null"}, seed_value)
	Rules.goo_surge = false
	var ais := []
	for seat in ["A", "B"]:
		var ai := SeatAI.new(seat, 2.5, level)
		ai.rng.seed = hash("%s%d" % [seat, seed_value])
		ai._t = ai.rng.randf() * ai.period
		ais.append(ai)
	return {"sim": sim, "ais": ais, "map": code, "seed": i, "swap": swap, "mode": mode}


func _play(k: int) -> void:
	var j: Dictionary = jobs[k]
	var sim: Sim = j["sim"]
	var h := []
	var s := []
	var q := []
	var hit := {}
	var next := 1.0
	while not sim.over and sim.time < 600.0:
		for ai in j["ais"]:
			ai.think(sim, DT)
		sim.step(DT)
		if args.has("hit") and hit.is_empty() and sim.time >= HIT_AT:
			hit = _hit(sim, "A", "B")
		if sim.time >= next - 0.0001:
			next += 1.0
			h.append([sim.platforms_held("A"), sim.platforms_held("B")])
			s.append([Rules.shown(sim.seat_strength("A")), Rules.shown(sim.seat_strength("B"))])
			q.append([sim.quota_of("A"), sim.quota_of("B")])
	recs[k] = {"map": j["map"], "seed": j["seed"], "swap": j["swap"], "mode": j["mode"], "level": level, "winner": sim.winner,
			"over": sim.over, "t": snappedf(sim.time, 0.1), "reason": sim.end_reason, "quota_reason": sim.quota_reason, "tie": sim.surge_overtime,
			"hit": hit, "h": h, "s": s, "q": q}
	jobs[k] = {}                                       # frees the match


func _hit(sim: Sim, from: String, to: String) -> Dictionary:
	var best := {}
	for n in sim.nodes:
		if n["owner"] == from and Sim.has_vat(n) and n["id"] != sim.homes.get(from, -1) and (best.is_empty() or n["units"] > best["units"]):
			best = n
	if best.is_empty():
		return {"none": true} if sim.time > 180.0 else {}
	best["owner"] = to
	best["units"] = 10.0 * Rules.SCALE
	best["streaming"] = {}
	return {"node": best["id"], "tier": best["tier"], "t": snappedf(sim.time, 0.1)}
