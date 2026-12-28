extends "res://tests/bridge_skills_shots.gd"
## In-game strip of a relay that would split the map in the Last Stand (a rotor's full turn, a switch away for 5 s) (2026-12-28). Windowed: only through Tools/Godot/hd.ps1.
##   -s tests/relay_full_shots.gd -- --mobile --pt-height=390 code=Y-06 out=<dir>


func _run() -> void:
	root.size = Vector2i(2026, 936)
	await _frames(3)
	var code := _arg("code", "Y-06")
	var map := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(code + "-") and f.ends_with(".json"):
			map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "ember", "mode": "1v1", "map": map}
	change_scene_to_file("res://main.tscn")
	await _frames(120)
	printerr("LOADED ", current_scene)
	m = current_scene
	m.ais.clear()
	sim = m.sim
	var movers := sim._relay_movers()
	for n in sim.nodes:                                   # every platform held: they all launch in their waves
		var da: float = (n["pos"] as Vector3).distance_to(sim.nodes[sim.homes["A"]]["pos"])
		var db: float = (n["pos"] as Vector3).distance_to(sim.nodes[sim.homes["B"]]["pos"])
		_own(n["id"], "A" if da < db or n["id"] in movers else "B", 30.0)
	await _until(3.0)
	var r: int = movers[0]
	m.hud.inspect(r, m.cam)
	await _frames(50)
	await _shot("sign-switch")
	m.hud.close_inspector()
	sim.time = Rules.LAST_STAND_TIME - 1.0
	Engine.time_scale = 4.0
	var tap_at := sim.time + float(_arg("tap", "999"))
	while true:                                           # the real Last Stand, until a tap would be a full turn
		await process_frame
		for x in range(int(_arg("skip", "0"))):               # (a rotor's case comes late: hurry the clock)
			sim.quota.clear()
			sim.step(0.05)
		sim.quota.clear()
		var hit := movers.filter(func(x): return not sim.collapsed.get(x, false) and sim.relay_cut(x) and sim.nodes[x]["relay_phase"] == "")
		if not hit.is_empty() and sim.collapsed.size() >= int(_arg("fallen", "1")):
			r = hit[0]
			break
		if sim.time > tap_at:                             # (a rotor may stand the other way: somebody taps now and then)
			tap_at = sim.time + 11.0
			for x in movers:
				if not sim.collapsed.get(x, false) and not sim.relay_cut(x):
					sim.fire_relay(x)
	sim.nodes[r]["relay_cd"] = 0.0
	await _until(sim.time + 2.5)                          # (the launch is over)
	Engine.time_scale = 1.0
	var road := -1
	for i in sim.controlled_edges(r):
		if sim.is_edge_open(i) and (road < 0 or sim.nodes[sim._other_end(i, r)]["owner"] == "B"):
			road = i
	var far := sim._other_end(road, r)
	printerr("STAGE t %.1f relay %d bridge %d from %d fallen %s warned %s" % [sim.time, r, road, far, sim.collapsed.keys(), sim.last_stand_queue])
	_own(r, "A", 40.0)
	_own(far, "B", 60.0)
	var h := sim.send(far, r, 1.0)
	var span: Dictionary = h["spans"][0]
	while sim._overlap(h, span["s0"], span["s1"]) < 0.5 * (span["s1"] - span["s0"]):
		await process_frame
		sim.quota.clear()
	await _shot("1-before")
	m.hud.inspect(r, m.cam)
	await _until(sim.time + 0.25)
	await _shot("sign-full")
	m.hud.close_inspector()
	sim.nodes[r]["relay_cd"] = 0.0
	printerr("CAST ", m.node_action("switch", r))
	while sim.nodes[r]["relay_phase"] == "warning":
		await process_frame
	var rotor: bool = sim.nodes[r]["relay"] == "rotation"
	for p in [0.3, 0.5, 0.7] if rotor else [0.3]:
		while sim.nodes[r]["relay_phase"] == "moving" and float(sim.nodes[r]["relay_anim"]["progress"]) < p:
			await process_frame
		await _shot("2-turn-%d" % int(p * 100) if rotor else "2-goes")
	if not rotor:
		for left in [3.6, 0.6]:
			while sim.relay_away_left(sim.nodes[r]) > left:
				await process_frame
			await _shot("3-away-%d" % ceili(left))
	while sim.nodes[r]["relay_phase"] != "":
		await process_frame
	await _until(sim.time + 0.6)
	await _shot("4-after")
	printerr("AT lost %.1f full %s index %d" % [sim.fall_losses.get("B", 0.0) / 5.0, sim.relay_cut(r), sim.nodes[r]["relay_index"]])
	for k in _kept:
		(k[1] as Image).save_png("%s/%s-relay-%s.png" % [_arg("out", "."), code, k[0]])
	printerr("SAVED ", _kept.size())
	quit()
