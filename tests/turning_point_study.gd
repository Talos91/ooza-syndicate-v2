extends SceneTree
## What the result's line says over real AI matches (TurningPoint), from both sides. Headless:
##   Godot --headless --path . --script res://tests/turning_point_study.gd -- --maps=Y-02,Y-06,Z-01 --seeds=2 --level=expert


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var maps := ["Y-02", "Y-06", "Y-07", "Z-01", "Z-03"]
	var seeds := 2
	var level := "standard"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--maps="):
			maps = Array(a.substr(7).split(","))
		elif a.begins_with("--seeds="):
			seeds = int(a.substr(8))
		elif a.begins_with("--level="):
			level = a.substr(8)
	Rules.quota = true
	var none := 0
	var all := 0
	for f in DirAccess.get_files_at("res://maps4"):
		if not f.ends_with(".json") or not f.substr(0, 4) in maps:
			continue
		for s in range(seeds):
			var map := MapBuilder.load_map("res://maps4/" + f)
			var seats := {}
			for q in map["seats"]["1v1"]:
				seats[int(q["node"])] = q["seat"]
			var sim := Sim.new()
			var fs := ["null", "ember", "vex", "bloom", "solar"]
			sim.setup(map, MapBuilder.layout(map), seats, {"A": fs[s % 5], "B": fs[(s + 1 + s / 5) % 5]}, 100 + s, {})
			var ais := [SeatAI.new("A", 2.5, level), SeatAI.new("B", 2.5, level)]
			while not sim.over and sim.time < 600.0:
				for ai in ais:
					ai.think(sim, 0.05)
				sim.step(0.05)
			all += 1
			var a := TurningPoint.facts(sim, "A")
			var b := TurningPoint.facts(sim, "B")
			none += 1 if a.is_empty() else 0
			var same := a.map(func(x): return x["kind"]) == b.map(func(x): return x["kind"])
			print("LINE %s seed %d %.0fs win %s %s | A: %s | B: %s | %s%s" % [f.substr(0, 4), s, sim.time, sim.winner, sim.end_reason, TurningPoint.line(sim, "A"),
					TurningPoint.line(sim, "B"), a.map(func(x): return "%s %.1f" % [x["kind"], x["weight"]]), "" if same else "  DIFFERENT"])
	print("STUDY %d matches, %d without a line" % [all, none])
	quit()
