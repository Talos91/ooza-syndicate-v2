extends "res://tests/bridge_skills_shots.gd"
## In-game strip of a Tunnel cast on a node under attack (2026-12-28). Windowed: only through Tools/Godot/hd.ps1.
##   -s tests/tunnel_shots.gd -- --mobile --pt-height=390 code=Y-04 to=mine|theirs out=<dir>


func _run() -> void:
	root.size = Vector2i(2026, 936)
	await _frames(3)
	var code := _arg("code", "Y-04")
	var map := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(code + "-") and f.ends_with(".json"):
			map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "ember", "mode": "1v1", "map": map,
			"loadout": {"active": "surge", "map": "portal"}}
	change_scene_to_file("res://main.tscn")
	await _frames(120)
	printerr("LOADED ", current_scene)
	m = current_scene
	m.ais.clear()
	sim = m.sim
	await _until(4.0)
	var from := -1
	var to := -1
	var ex := -1
	var best := 0.0
	for ei in range(sim.edges.size()):
		var e: Dictionary = sim.edges[ei]
		if not sim._deck_ok(ei) or sim.edge_controller.get(ei, -1) >= 0:
			continue
		for d in [[e["a"], e["b"]], [e["b"], e["a"]]]:
			if d[0] in sim.homes.values() or d[1] in sim.homes.values() or sim.find_route(d[0], d[1]) != d or sim.nodes[d[0]]["relay"] != "" or sim.nodes[d[1]]["relay"] != "":
				continue
			for x in sim.portal_exits(d[1]):
				if x in d or x in sim.homes.values() or sim.nodes[x]["relay"] != "" or not UnitDoors.has_ports(sim.nodes[x]):
					continue
				var far: float = (sim.nodes[x]["pos"] as Vector3).distance_to(sim.nodes[d[1]]["pos"])
				if far > best:
					best = far
					from = d[0]
					to = d[1]
					ex = x
	var theirs := _arg("to", "mine") == "theirs"
	if theirs:
		ex = from
	printerr("STAGE ", map.get_file(), " ", from, "->", to, " exit ", ex)
	_own(from, "B", 60.0)
	_own(to, "A", 40.0)
	if not theirs:
		_own(ex, "A", 45.0)
	await _frames(20)
	sim.skill_cd["A"]["map"] = 0.0
	var h := sim.send(from, to, 1.0)
	while h["state"] != "absorb" or float(h["units"]) > 48.0 * 5.0:
		await process_frame
	var t := sim.time
	await _shot("0-attack")
	printerr("AT 0 D %.1f X %.1f" % [sim.nodes[to]["units"] / 5.0, sim.nodes[ex]["units"] / 5.0])
	m.hud.dock.press_slot(1)
	m.hud.dock.aim_pointer = Vector2(-500, -500)
	await _until(t + 0.2)
	m.hud.dock.pick(to)
	await _until(t + 0.35)
	m.hud.dock.pick(ex)
	var c := sim.time
	printerr("CAST ", sim.effects.map(func(e): return [e["id"], e["target"], e.get("exit", -1)]), " left ", h["units"] / 5.0)
	for x in [[0.7, "1-in-and-out"], [1.6, "2-more"], [3.5, "3-after"]]:
		await _until(c + float(x[0]))
		await _shot(x[1])
		printerr("AT %.2f D %.1f %s X %.1f %s thru %.1f bodies %d of %d" % [sim.time - c, sim.nodes[to]["units"] / 5.0, sim.nodes[to]["owner"], sim.nodes[ex]["units"] / 5.0,
				sim.nodes[ex]["owner"], float(h.get("thru", 0.0)) / 5.0, TunnelOut.out_now, TunnelOut.started])
	for k in _kept:
		(k[1] as Image).save_png("%s/%s-tunnel-%s-%s.png" % [_arg("out", "."), code, "back" if theirs else "mine", k[0]])
	printerr("SAVED ", _kept.size())
	quit()
