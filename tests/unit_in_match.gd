extends SceneTree
## UNITS IN, as seen in a match: the real match scene with its HUD, vats T1-T4 and lasers, your lines walking in. Windowed, only through hd.ps1:
##   --fixed-fps 30 -s res://tests/unit_in_match.gd -- --no-telemetry --no-account --mobile --pt-height=390 map=Y-17 pw=844 pxs=3 shots=<dir> from=<s> frames=<n>
var m: Node
func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="): return a.substr(name.length() + 1)
	return def
func _initialize() -> void:
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in range(n): await process_frame
func _run() -> void:
	var px := float(_arg("pxs", "3"))
	root.size = Vector2i(int(float(_arg("pw", "844")) * px), int(390.0 * px))
	await _frames(3)
	seed(7)
	var map := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(_arg("map", "Y-17") + "-") and f.ends_with(".json"): map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "ember", "mode": "1v1", "map": map}
	change_scene_to_file("res://main.tscn")
	await _frames(150)
	m = current_scene
	for k in ["ais", "seat_ais", "bots"]:                 # (the rival rests: it must not take the platforms filmed)
		if m.get(k) != null: m.get(k).clear()
	var sim: Sim = m.sim
	var foe: int = sim.homes["B"]
	var goals := []
	var t := 4
	for n in sim.nodes:
		if int(n["id"]) == foe or n["node_kind"] == "junction" or int(n["plaza"]) >= 0: continue
		if str(n["relay"]) != "":
			if str(n["relay"]) == "launcher": continue
			n["owner"] = "A"
			n["structure"] = "laser"
			n["units"] = 20.0
			goals.append(int(n["id"]))
			continue
		n["owner"] = "A"
		n["structure"] = "vat"
		n["tier"] = t if t > 0 else 1
		n["units"] = 100.0
		if t > 0: goals.append(int(n["id"]))
		t -= 1
		Sim._sync_legacy(n)
	await _frames(60)
	for g in goals:
		var sent := 0
		for l in sim.adj[g]:
			var a: Dictionary = sim.nodes[int(l[0])]
			if a["owner"] != "A" or a["node_kind"] == "junction" or not sim.is_edge_open(l[1]) or sent >= 2 or a["streaming"].get("hid", -1) != -1: continue
			a["units"] = 90.0
			sim.send(int(a["id"]), g, 1.0)
			sent += 1
		print("GOAL ", g, " ", sim.nodes[g]["structure"], " T", sim.nodes[g]["tier"], " lines ", sent, " at ", (m.cam as Camera3D).unproject_position(sim.nodes[g]["pos"]))
	await _frames(int(float(_arg("from", "2")) * 30.0))
	for i in range(int(_arg("frames", "180"))):
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_jpg("%s/c%03d.jpg" % [_arg("shots", ""), i], 0.94)
		await process_frame
	print("way in ", UnitDoors.way_in, ", out ", UnitDoors.way_out, ", gone in ", UnitDoors.landed)
	print("SHOTS DONE")
	quit()
