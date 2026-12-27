extends SceneTree
## FILM of units going in, out and past, by the front and the back door. Windowed, only through hd.ps1:
##   --fixed-fps 30 -s res://tests/unit_paths_film.gd -- --no-telemetry --no-account --mobile --pt-height=390 mode=close kind=vat4 out=<dir> size=1688x780
## mode=game: Y-07 from the game's own camera, every machine in it, lines everywhere. mode=close: one platform of Y-17, the same view angle, near.
var m: Node
func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="): return a.substr(name.length() + 1)
	return def
func _initialize() -> void:
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in range(n): await process_frame
func _put(sim: Sim, n: Dictionary, kind: String, seat: String, units: float) -> void:
	n["owner"] = seat
	if n["relay"] == "" and n["node_kind"] != "junction":
		n["structure"] = kind.substr(0, kind.length() - 1)
		n["tier"] = int(kind.right(1))
		Sim._sync_legacy(n)
	n["units"] = units * Rules.SCALE
func _run() -> void:
	var game := _arg("mode", "close") == "game"
	var sz := _arg("size", "1688x780").split("x")
	root.size = Vector2i(int(sz[0]), int(sz[1]))
	await _frames(3)
	var map := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(("Y-07" if game else "Y-17") + "-") and f.ends_with(".json"): map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "ember", "mode": "1v1", "map": map}
	change_scene_to_file("res://main.tscn")
	await _frames(150)
	m = current_scene
	for k in ["ais", "seat_ais", "bots"]:
		if m.get(k) != null: m.get(k).clear()
	var sim: Sim = m.sim
	var sends := []                                      # [film second, from, to]
	var kinds := ["vat3", "vat4", "machinegoon3", "laser1", "forge1"]
	var hold := []
	if game:
		var i := 0
		for n in sim.nodes:
			var seat: String = "B" if n["owner"] == "B" or (n["pos"] as Vector3).x > 0.0 else "A"
			hold.append([n, kinds[i % 5] if i % 5 != 3 else "vat4", seat, 60.0])     # (no lasers: they would shoot the lines)
			i += 1
		for e in sim.edges:
			var a: int = e["a"]
			var b: int = e["b"]
			if hold[a][2] == hold[b][2]: sends.append_array([[0.2, a, b], [3.4, b, a]])
	else:
		for n in sim.nodes:
			if int(n["id"]) == int(sim.homes["B"]) and int(n["id"]) != 3: hold.append([n, "vat1", "B", 60.0])
			else: hold.append([n, _arg("kind", "vat3") if int(n["id"]) == 3 else "vat1", "A", 60.0])
		sends = [[0.0, 1, 3], [0.0, 5, 3], [11.0, 3, 1], [11.0, 3, 5]]
		if _arg("way", "") != "": sends = [[0.0, 1 if _arg("way", "") == "front" else 5, 3]]   # one column in, units=
		sends = sends.filter(func(s): return hold[s[1]][2] == "A" and hold[s[2]][2] == "A")
	for x in hold: _put(sim, x[0], x[1], x[2], x[3])
	await _frames(110)
	for x in hold: _put(sim, x[0], x[1], x[2], 26.0 if not game else 30.0)
	var cam: Camera3D = m.cam
	var own: Camera3D
	if not game:
		own = Camera3D.new()
		m.add_child(own)
		own.global_basis = cam.global_basis
		own.fov = 14.0
		own.near = 1.0
		own.far = 400.0
		own.global_position = (sim.nodes[3]["pos"] as Vector3) + Vector3(0, 2.3, 0) + cam.global_basis.z * 60.0
		own.make_current()
		for c in m.find_children("*", "CanvasLayer", true, false): c.visible = false
	var t0 := sim.time
	var i := 0
	var len := float(_arg("sec", "16"))
	print("FILM nodes ", sim.nodes.map(func(n): return [n["id"], n["owner"], n["structure"], n["relay"]]), " sends ", sends)
	while sim.time - t0 < len:
		for s in sends.duplicate():
			if sim.time - t0 >= s[0]:
				sim.nodes[s[1]]["units"] = (float(_arg("units", "18")) if not game else 26.0) * Rules.SCALE
				sim.send(s[1], s[2], 1.0)
				sends.erase(s)
		for x in hold: x[0]["owner"] = x[2]
		if own: own.make_current()
		if not game and sim.time - t0 < float(_arg("from", "4")):
			await process_frame
			continue
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/f%03d.jpg" % [_arg("out", "."), i], 0.93)
		i += 1
		await process_frame
	print("FILM DONE ", i)
	quit()
