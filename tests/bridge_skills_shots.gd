extends SceneTree
## In-game pictures of Snip and Tremor (THREE MOMENTS, 2026-12-27), cast through the skill dock. Windowed: only through Tools/Godot/hd.ps1.
##   -s tests/bridge_skills_shots.gd -- --mobile --pt-height=390 code=Y-06 scene=snip|own|home|refuse zoom=0 out=<dir>

var m: Node
var sim: Sim
var _kept := []


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _initialize() -> void:
	_run.call_deferred()


func _process(_dt: float) -> bool:
	if Time.get_ticks_msec() > 80000 + int(_arg("wait", "0")):                  # never hang: say where it stands and stop
		printerr("STUCK sim %s hordes %s" % [sim.time if sim else -1.0, sim.hordes.map(func(h): return [h["owner"], h["s"], h["L"], h["state"], h["spans"]]) if sim else []])
		return true
	return false


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _until(t: float) -> void:
	while sim.time < t:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	_kept.append([name, root.get_texture().get_image(), sim.time])


func _own(id: int, seat: String, shown: float) -> void:
	sim.nodes[id]["owner"] = seat
	sim.nodes[id]["units"] = shown * 5.0
	load("res://scripts/map_builder.gd").apply_owner(m.vis[id]["parts"], seat)


func _run() -> void:
	root.size = Vector2i(2026, 936)
	await _frames(3)
	var code := _arg("code", "Y-06")
	var map := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(code + "-") and f.ends_with(".json"):
			map = "res://maps4/" + f
	var scene := _arg("scene", "snip")
	var skill := "sever" if scene == "snip" else "quake"
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "ember", "mode": "1v1", "map": map,
			"loadout": {"active": "surge", "map": skill}}
	change_scene_to_file("res://main.tscn")
	await _frames(120)
	printerr("LOADED ", current_scene)
	m = current_scene
	m.ais.clear()
	sim = m.sim
	await _until(4.0)
	# the stage: `road` = the fixed bridge an enemy column comes over, from -> to
	var home: int = sim.homes["A"]
	var road := -1
	var from := -1
	var to := -1
	var best := 0.0
	for ei in range(sim.edges.size()):
		var e: Dictionary = sim.edges[ei]
		if not sim._deck_ok(ei) or sim.edge_controller.get(ei, -1) >= 0 or sim.homes["B"] in [e["a"], e["b"]]:
			continue
		for d in [[e["a"], e["b"]], [e["b"], e["a"]]]:
			if (scene == "home") != (d[1] == home) or d[0] == home or sim.find_route(d[0], d[1]) != d or sim.nodes[d[1]]["relay"] != "" or sim.nodes[d[0]]["relay"] != "":
				continue
			var s: float = sim.deck_length(ei) + (0.0 if scene == "snip" else 3.0 * sim._quake_decks(d[1]).size())
			if s > best:
				best = s
				road = ei
				from = d[0]
				to = d[1]
	printerr("STAGE ", map.get_file(), " ", scene, " road ", road, " ", from, "->", to, " len ", sim.deck_length(road) if road >= 0 else 0.0, " bridges of ", to, ": ", sim._quake_decks(to))
	_own(from, "B", 45.0)
	_own(to, "A", 20.0)
	var zoom := float(_arg("zoom", "0"))
	if zoom > 0.0:
		var at: Vector3 = sim._target_pos("deck", road, "A") if scene == "snip" else sim.nodes[to]["pos"]
		m.scenario_focus = at
		m.scenario_zoom = zoom
		m.cam_target = at
		m.cam_dist = zoom
		m._place_camera()
	printerr("STAGED")
	await _frames(20)
	sim.skill_cd["A"]["map"] = 0.0
	var h := sim.send(from, to, 1.0)
	var sp: Dictionary = h["spans"].filter(func(x): return x["edge"] == road)[0]
	var share := 0.5 if scene == "snip" else 0.1
	while float(h["s"]) < lerpf(float(sp["s0"]), float(sp["s1"]), share - 0.12):
		await process_frame
	m.hud.dock.press_slot(1)
	m.hud.dock.aim_pointer = Vector2(-500, -500)
	while float(h["s"]) < lerpf(float(sp["s0"]), float(sp["s1"]), share):
		await process_frame
	await _shot("0-targets")
	if scene == "refuse":
		m.hud.dock._last_tap = m.cam.unproject_position(sim.nodes[from]["pos"])
		m.hud.dock.pick(from)
		await _until(sim.time + 0.15)
		await _shot("1-refused")
	else:
		m.hud.dock.pick(road if scene == "snip" else to)
		var t := sim.time
		printerr("CAST ", sim.effects.map(func(e): return [e["id"], e["on"], e["target"], e["t"]]), " cd ", sim.cooldown("A", "map"))
		for x in ([[0.25, "1-warning"], [0.7, "2-gone"], [1.0, "3-gone-late"], [1.35, "4-coming-back"], [1.8, "5-back"]] if scene == "snip"
				else [[0.9, "1-warning"], [1.9, "2-falls"], [4.5, "3-gone"], [9.0, "4-coming-back"], [10.0, "5-back"]]):
			await _until(t + float(x[0]))
			await _shot(x[1])
			printerr("AT %.2f (asked %.2f) down %s fell %.1f" % [sim.time - t, x[0], str(sim.demolished.keys()), sim.fall_losses.get("A", 0.0) / 5.0 + sim.fall_losses.get("B", 0.0) / 5.0])
	for k in _kept:
		(k[1] as Image).save_png("%s/%s-%s%s-%s.png" % [_arg("out", "."), code, scene, "-near" if zoom > 0.0 else "", k[0]])
	printerr("SAVED ", _kept.size(), " ", (_kept[0][1] as Image).get_size())
	quit()
