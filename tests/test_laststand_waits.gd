extends Node
## 0.30.7 LAST STAND, the readout of a waiting launch (Daniele 2026-12-02 "A: a cutting launch waits"), in the real game scene:
##   Godot --headless --audio-driver Dummy --path . res://tests/test_laststand_waits.tscn -- --map=res://maps4/Y-07-ferry.json
## A platform the ring launches pass over because its launch would cut the map (Sim.launch_waits) shows, on its own vat screen,
## a grey frame and WAITS in the cycle the warned screens say "LAUNCH 6s", then its count; its inspector line says why; it is
## never warned while it waits, and once the Very Last Stand runs nothing waits any more. Exit code 0 = all passed.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _ready() -> void:
	Rules.quota = true
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(30)
	var sim: Sim = main.sim
	check(sim != null and sim.v3, "a 3.0 map loaded")
	main.paused = true
	var vc = main.vat_count
	sim.time = Rules.LAST_STAND_TIME
	sim._step_last_stand(0.0)
	check(sim.last_stand_active, "the Last Stand runs (quota)")
	var waiting := -1
	var both := false
	var guard := 0
	while sim.time < Rules.VERY_LAST_STAND_TIME - 0.1 and guard < 4000:
		sim._step_last_stand(0.05)
		sim.time += 0.05
		guard += 1
		for n in sim.nodes:
			if sim.launch_waits(n["id"]):
				both = both or sim.is_warned(n["id"])
				if waiting < 0 and vc.screens.has(n["id"]):
					waiting = n["id"]
		if waiting >= 0:
			break
	check(not both, "a waiting platform is never warned at the same time")
	check(waiting >= 0, "a platform with a screen waits (its launch would cut the map) at %.0f s" % sim.time)
	if waiting >= 0:
		vc._clock = 0.0                                   # the cycle's notice part
		vc.sync()
		check(str(vc.screens[waiting]["text"]) == "WAITS", "its screen says WAITS ('%s')" % vc.screens[waiting]["text"])
		vc._clock = 2.0                                   # past VatCount.NOTICE_S: the count again
		vc.sync()
		var said: String = vc.screens[waiting]["text"]
		check(said == vc.count_text(sim.nodes[waiting]), "then its count comes back ('%s')" % said)
		var line: String = main.hud._status_line(sim.nodes[waiting], false)
		check(line.begins_with("WAITS"), "its inspector line says why ('%s')" % line)
	sim.time = Rules.VERY_LAST_STAND_TIME
	sim._step_very_last_stand(0.0)
	check(sim.very_last_stand_active and not sim.nodes.any(func(n): return sim.launch_waits(n["id"])),
			"once the Very Last Stand runs nothing waits (everything launches in its turn)")
	print("laststand_waits: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)
