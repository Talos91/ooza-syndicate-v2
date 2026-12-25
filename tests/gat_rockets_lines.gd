extends SceneTree
## GOO ROCKETS: AI matches (Expert, the pool maps given): how many enemy lines each landing rocket hit.  -- --gat-rockets [maps=Z-04,Y-06]
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var want := "Z-04,Y-01,Y-06,Y-12,Y-17,Y-19"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("maps="): want = a.substr(5)
	var by := {}
	var kills := 0.0
	var tot := 0
	var sent := []
	for p in MapPool.battlefield():
		if not p.get_file().substr(0, 4) in want: continue
		var m := MapBuilder.load_map(p)
		var seats := {}
		for s in m["seats"]["1v1"]: seats[int(s["node"])] = s["seat"]
		for k in range(8):
			var sim := Sim.new()
			sim.ai_builds = true
			sim.setup(m, MapBuilder.layout(m), seats, {"A": ["vex", "null", "bloom", "ember"][k % 4], "B": ["ember", "solar", "vex", "bloom"][k % 4]}, 900 + k)
			var ais := [SeatAI.new("A", 2.5, "Expert"), SeatAI.new("B", 2.5, "Expert")]
			while not sim.over and sim.time < 600.0:
				for x in ais: x.think(sim, 0.1)
				sim.step(0.1)
				sim.fx_events.clear()
			for e in sim.events:
				if e["type"] == "send":
					sent.append(Rules.shown_f(float(e["units"])))
				if e["type"] == "rocket_hit":
					by[e["lines"]] = int(by.get(e["lines"], 0)) + 1
					kills += float(e["kills"])
					tot += 1
	print("rockets %d, by enemy lines hit %s, %.1f kills (sim) each" % [tot, by, kills / maxf(1.0, tot)])
	sent.sort()
	print("lines sent %d: quarter %.0f, median %.0f, three quarters %.0f units shown" % [sent.size(), sent[sent.size() / 4], sent[sent.size() / 2], sent[sent.size() * 3 / 4]])
	quit()
