extends SceneTree
## GOO ROCKETS: stills and clip frames of the batteries, windowed off-screen:
##   --fixed-fps 30 -s res://tests/gat_rockets_shots.gd -- --no-telemetry --no-account --mobile --pt-height=390 --gat-rockets
##     map=Y-17 pw=844 pxs=2 shots=<dir> name=<prefix> from=<s> frames=<n> every=<n> [card=1]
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
	var px := float(_arg("pxs", "2"))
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
	for k in ["ais", "seat_ais", "bots"]:
		if m.get(k) != null: m.get(k).clear()
	var sim: Sim = m.sim
	# three batteries T1-T3 of seat A, enemy columns sent at each from a neighbour
	var guns := []
	for n in sim.nodes:
		if n["node_kind"] == "common" and not n["id"] in sim.homes.values() and guns.size() < 3:
			n["owner"] = "A"
			n["structure"] = "machinegoon"
			n["tier"] = guns.size() + 1
			n["units"] = Sim.gat_cap(n)
			Sim._sync_legacy(n)
			guns.append(int(n["id"]))
	await _frames(60)
	var used := {}
	for g in guns:
		var k := 0
		for l in sim.adj[g]:
			var b := int(l[0])
			if b in guns or used.has(b) or not sim.is_edge_open(l[1]) or k >= 2: continue
			used[b] = true
			k += 1
			sim.nodes[b]["owner"] = "B"
			sim.nodes[b]["structure"] = "vat"
			sim.nodes[b]["units"] = 350.0
			sim.send(b, g, 1.0)
	print("guns ", guns, " columns from ", used.keys())
	if _arg("card", "0") != "0":
		m.hud.inspect(guns[int(_arg("card", "0")) - 1], m.cam)
	await _frames(int(float(_arg("from", "3")) * 30.0))
	for i in range(int(_arg("frames", "1"))):
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("%s/%s%03d.png" % [_arg("shots", ""), _arg("name", "r"), i])
		if i % 10 == 0:
			var v = m.get("combat") if m.get("combat") != null else null
			print("t %.2f rockets %d drawn %s" % [sim.time, sim.rockets.size(), v.rocket_view.shown_max if v != null and v.rocket_view else "-"])
		await _frames(int(_arg("every", "1")))
	print("SHOTS DONE")
	quit()
