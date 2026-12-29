extends "res://tests/bridge_skills_shots.gd"
## Pictures and clips (film=1) of the capture and of the Last Stand departure (PLAN-NEXT-1228 2 and 3). Windowed: only through Tools/Godot/hd.ps1, --fixed-fps 30.
##   -s tests/moment_shots.gd -- --mobile --pt-height=390 --hud-i5 scene=capture|depart code=Y-17 pre=<name> out=<dir>


func _run() -> void:
	root.size = Vector2i(3039, 1404)
	await _frames(3)
	var map := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(_arg("code", "Y-17") + "-") and f.ends_with(".json"):
			map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": "null", "rival": "ember", "mode": "1v1", "map": map}
	change_scene_to_file("res://main.tscn")
	await _frames(100)
	m = current_scene
	printerr("LOADED ", m)
	m.ais.clear()
	sim = m.sim
	if _arg("scene", "capture") == "capture":
		await _capture()
	else:
		await _depart()
	for k in _kept:
		(k[1] as Image).save_png("%s/%s-%s.png" % [_arg("out", "."), _arg("pre", "m"), k[0]])
	printerr("SAVED ", _kept.size())
	quit()


func _film(secs: float, out: String) -> void:
	## film=1: small frames for a clip, 30 a second of match time
	for i in range(int(secs * 30.0)):
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.resize(1624, 750, Image.INTERPOLATE_BILINEAR)
		im.save_jpg("%s/film/%s-%04d.jpg" % [_arg("out", "."), out, i], 0.92)


func _capture() -> void:
	var kinds := [["vat", 4], ["machinegoon", 3], ["laser", 1], ["vat", 3], ["vat", 2]]
	if _arg("set", "") == "2":
		kinds = [["vat", 1], ["machinegoon", 1], ["machinegoon", 3]]
	var ids := []
	for n in sim.nodes:
		if n["node_kind"] == "common" and str(n["relay"]) == "" and not n["id"] in sim.homes.values() and ids.size() < kinds.size():
			n["structure"] = kinds[ids.size()][0]
			n["tier"] = kinds[ids.size()][1]
			Sim._sync_legacy(n)
			_own(n["id"], "B", 45.0)
			ids.append(n["id"])
	for n in sim.nodes:
		if str(n["relay"]) != "":
			_own(n["id"], "B", 20.0)
			ids.append(n["id"])
	await _frames(60)
	await _shot("0-before")
	var t0 := sim.time
	for id in ids:
		sim._capture(sim.nodes[id], "A", 60.0)
		sim.captured.emit(id, "A", "B")
	if _arg("film", "") != "":
		await _film(2.5, "capture")
		return
	printerr("CAST captured ", ids.size(), " owners ", ids.map(func(i): return sim.nodes[i]["owner"]))
	for x in [[0.2, "1-drains"], [0.3, "2-empty"], [0.4, "3-shoots-up"], [0.56, "4-thump"], [1.6, "5-settled"]]:
		await _until(t0 + x[0])
		await _shot(x[1])


func _depart() -> void:
	for n in sim.nodes:
		if n["owner"] == "" and str(n["relay"]) == "":
			_own(n["id"], "A" if n["pos"].x < 0.0 else "B", 40.0)
	sim.time = Rules.LAST_STAND_TIME - 0.5
	while sim.last_stand_queue.is_empty(): await process_frame
	if _arg("side", "") == "right" and sim.nodes[sim.last_stand_queue[0]]["pos"].x < 0.0 and sim.last_stand_queue.size() > 1:   # which one leaves first is drawn: ask for the side
		sim.last_stand_queue.reverse()
		sim.last_stand_warn_node = sim.last_stand_queue[0]
	var id: int = sim.last_stand_queue[0]
	printerr("CAST warned ", sim.last_stand_queue, " drop in ", sim.last_stand_queue.map(func(i): return sim.drop_in(i)), " gap ", sim._queue_gap())
	if _arg("film", "") != "":
		await _film(13.0, "depart")
		return
	for x in [[8.75, "1-neon-on"], [8.25, "1-neon-off"], [4.8, "2-five-seconds"], [2.9, "3-engines-warm"], [0.3, "4-shakes"]]:
		while sim.drop_in(id) > x[0]: await process_frame
		await _shot(x[1])
	while not sim.collapsed.get(id, false): await process_frame
	var t0 := sim.time
	for x in [[0.35, "5-lift-off"], [0.75, "6-climbs"], [1.2, "7-wave"], [2.2, "8-gone"], [5.0, "9-clean"]]:
		await _until(t0 + x[0])
		await _shot(x[1])
