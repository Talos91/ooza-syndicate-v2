extends Node
## CAPTURE and LAST STAND DEPARTURE (PLAN-NEXT-1228 2 and 3): looks only, and they clean up after themselves.
##   Godot --headless --fixed-fps 30 --path . res://tests/test_moments.tscn -- --map=res://maps4/Y-17-....json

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
	await _frames(40)
	var sim: Sim = main.sim
	main.ais.clear()
	var sc: Scenery = main.scenery
	var free := sim.nodes.filter(func(n): return str(n["relay"]) == "" and not n["id"] in sim.homes.values())
	var kinds := [["vat", 3], ["laser", 1], ["machinegoon", 2]]
	if free.size() < 3:
		check(false, "a 3.0 map is loaded (run it with -- --map=res://maps4/Y-17-....json)")
		get_tree().quit(1)
		return
	for i in range(3):
		free[i]["structure"] = kinds[i][0]
		free[i]["tier"] = kinds[i][1]
		Sim._sync_legacy(free[i])
		free[i]["owner"] = "B"
		free[i]["units"] = 100.0
		MapBuilder.apply_owner(main.vis[free[i]["id"]]["parts"], "B")
	await _frames(40)
	for i in range(3):
		var n: Dictionary = free[i]
		var id: int = n["id"]
		var what: String = kinds[i][0]
		sim._capture(n, "A", 60.0)
		sim.captured.emit(id, "A", "B")
		check(n["owner"] == "A", what + ": the new owner has it at once")
		await _frames(4)
		check(sc._flips.has(id) and sc._flips[id]["now"][1] == GooTone.liquid("B", Rules.seat_color("B")), what + ": the old goo drains first")
		await _frames(9)
		check(sc._flips[id]["now"][1] == GooTone.liquid("A", Rules.seat_color("A")), what + ": then the new one rises")
		sim._capture(n, "B", 60.0)
		sim.captured.emit(id, "B", "A")
		await _frames(2)
		check(float(sc._flips[id]["t"]) < 0.15 and sc._flips[id]["now"][1] == GooTone.liquid("A", Rules.seat_color("A")), what + ": taken again, it starts over from what is seen")
		await _frames(45)
		check(not sc._flips.has(id), what + ": over after about a second")
		if what == "vat":
			check(absf(float(sc._vats[id]["last_level"]) - lerpf(sc._vats[id]["info"]["y0"], sc._vats[id]["info"]["y1"], sc._vats[id]["fill"])) < 0.01, "vat: the goo stands at the garrison's level")
		else:
			var own := 0
			for mi in main.vis[id]["vat_node"].find_children("*", "MeshInstance3D", true, false):
				for s in range(mi.mesh.get_surface_count()):
					var m = mi.get_surface_override_material(s)
					own += 1 if m and m.has_meta("flip") else 0
			check(own == 0, what + ": no material of its own stays behind")
	# the departure
	for n in sim.nodes:
		if n["owner"] == "" and str(n["relay"]) == "":
			n["owner"] = "A" if n["pos"].x < 0.0 else "B"
			n["units"] = 200.0
	sim.time = Rules.LAST_STAND_TIME - 0.2
	while sim.last_stand_queue.is_empty(): await get_tree().process_frame
	var id: int = sim.last_stand_queue[0]
	var d: DepartFx = main.fx.depart
	var plat = main.vis[id]["platform"]
	var home: Vector3 = plat.position
	await _frames(3)
	check(d._on.has(id), "a warned platform is marked (%.1f s before)" % sim.drop_in(id))
	check(d._on.size() == sim.last_stand_queue.filter(func(i): return sim.drop_in(i) <= Rules.LAST_STAND_WARNING).size(), "only those within the warning time")
	var rim: MeshInstance3D = d._on[id]["neon"][0]
	var worn := {}
	var ring := {}
	for i in range(60):
		await get_tree().process_frame
		var on: bool = plat._rim_surfaces()[0][0].get_surface_override_material(plat._rim_surfaces()[0][1]) != null
		ring[on] = true
		if on != d._on[id]["lit"]: check(false, "ring and side lights together")
		worn[rim.get_surface_override_material(0)] = true
	check(ring.size() == 2, "the painted rim ring goes on and off")
	check(worn.size() == 2 and worn.has(Mats.light_color(Fx.TRIM_OFF, "trim_off")), "the platform's own neon goes on and off")
	while sim.drop_in(id) > 3.2: await get_tree().process_frame
	check(plat.position.is_equal_approx(home), "still until 3 s before")
	while sim.drop_in(id) > 0.6: await get_tree().process_frame
	check(plat.position != home and plat.position.distance_to(home) < 0.2, "then it shakes a little")
	for hz in [0.5, 2.0, 4.0, 8.0]:
		check(DepartFx.blink_hz(hz) <= 3.0, "the neon never blinks faster than 3 a second")
	var frames := 0
	while not sim.collapsed.get(id, false) and frames < 60:
		await get_tree().process_frame
		frames += 1
	await _frames(20)
	check(rim.get_surface_override_material(0) != Mats.light_color(Fx.TRIM_OFF, "trim_off"), "it leaves with its neon lit")
	check(not d._on.has(id) and plat.position.y > home.y + 0.2, "it leaves upwards")
	await _frames(110)
	check(d._waves.is_empty(), "the wave is gone")
	check(absf(plat.position.x - home.x) < 0.01 and absf(plat.position.z - home.z) < 0.01, "it left straight up")
	for link in sim.adj[id]:
		var gate := main.get_node_or_null("JointGate_%d" % int(link[1]))
		check(gate == null or not gate.visible, "no gate line hangs where it stood")
	for link in sim.adj[id]:
		var mech = main.vis["edge_mech"].get(int(link[1]))
		check(mech == null or not mech.visible, "no relay post hangs where it stood")
	check(main.contact_shade == null or main.contact_shade._of[id].all(func(q): return not q.visible), "no shadow of it stays")
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(1 if failures else 0)
