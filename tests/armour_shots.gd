extends SceneTree
## ARMOUR SHIELDS on the machines' screens and the node card, the real match scene. Windowed, only through hd.ps1:
##   -s res://tests/armour_shots.gd -- --no-telemetry --no-account --mobile --pt-height=390 map=Y-17 pw=844 pxs=2 shots=<dir>
## full / half: vat T2, T3, T4 and Gooket T3 (yours), a rival T3, at full and half armour; states: upgrading, full, under attack; card_*: the cards.
var m: Node
func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="): return a.substr(name.length() + 1)
	return def
func _initialize() -> void:
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in range(n): await process_frame
func _shot(name: String) -> void:
	await _frames(8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_arg("shots", ""), name])
func _run() -> void:
	var px := float(_arg("pxs", "2"))
	root.size = Vector2i(int(float(_arg("pw", "844")) * px), int(390.0 * px))
	await _frames(3)
	var map := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(_arg("map", "Y-17") + "-") and f.ends_with(".json"): map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "ember", "mode": "1v1", "map": map}
	change_scene_to_file("res://main.tscn")
	await _frames(150)
	m = current_scene
	for k in ["ais", "seat_ais", "bots"]:
		if m.get(k) != null: m.get(k).clear()
	var sim: Sim = m.sim
	var plain := sim.nodes.filter(func(n): return n["relay"] == "" and n["node_kind"] != "junction" and int(n["plaza"]) < 0)
	var kinds := [["vat", 2, 12.0], ["vat", 3, 47.0], ["machinegoon", 3, 24.0], ["vat", 4, 128.0], ["machinegoon", 1, 9.0], ["machinegoon", 2, 15.0]]
	var mine := []
	for n in plain:
		if int(n["id"]) == int(sim.homes["B"]):
			n["tier"] = 3
			n["units"] = 38.0 * Rules.SCALE
			continue
		if mine.size() >= kinds.size(): break
		var k: Array = kinds[mine.size()]
		n["owner"] = "A"
		n["structure"] = k[0]
		n["tier"] = k[1]
		n["units"] = k[2] * Rules.SCALE
		mine.append(n)
	await _frames(260)                                   # the models change, the faces go
	for pass_i in ["full", "half"]:
		for n in plain:
			var cap := sim.armour_cap(n)
			n["armour_cap"] = cap
			n["armour_from"] = cap if pass_i == "full" else 1.0 + (cap - 1.0) * 0.5
			n["armour_t0"] = sim.time
			for i in range(mine.size()):
				if mine[i] == n: n["units"] = float(kinds[i][2]) * Rules.SCALE
		await _shot(pass_i)
	var i := 0
	for n in mine:
		m.hud.inspect(int(n["id"]), m.cam)
		await _frames(30)
		await _shot("card_%s_T%d" % [n["structure"], n["tier"]])
		m.hud.close_inspector()
		await _frames(20)
		i += 1
	mine[0]["units"] = 60.0 * Rules.SCALE
	sim.upgrade(int(mine[0]["id"]), "A")
	mine[1]["units"] = sim.node_cap(mine[1])
	await _frames(40)
	await _shot("states")
	print("SHOTS DONE ", (m.cam as Camera3D).unproject_position(mine[0]["pos"]))
	quit()
