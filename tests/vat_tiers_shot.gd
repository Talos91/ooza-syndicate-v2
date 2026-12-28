extends SceneTree
## VATS T1-T4 one after the other on the same platforms, at the match's own camera and size. Windowed, only through hd.ps1:
##   --fixed-fps 30 -s res://tests/vat_tiers_shot.gd -- --no-telemetry --no-account --mobile --pt-height=390 map=Y-07 shots=<dir> tag=<name> tiers=1,2,3 [factions=1] [asis=1]
## <tag>-n<tier>.png = all neutral but the homes, <tag>-o<tier>.png = yours and the rival's, <tag>-mix.png = a whole match with every tier, <tag>-f-<faction>.png = T3 per faction
var m: Node
func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="): return a.substr(name.length() + 1)
	return def
func _initialize() -> void:
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in range(n): await process_frame
func _match(faction: String, rival: String) -> void:
	seed(7)
	var map := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(_arg("map", "Y-07") + "-") and f.ends_with(".json"): map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": faction, "rival": rival, "mode": "1v1", "map": map}
	change_scene_to_file("res://main.tscn")
	await _frames(120)
	m = current_scene
	for k in ["ais", "seat_ais", "bots"]:
		if m.get(k) != null: m.get(k).clear()
func _vats() -> Array:
	return m.sim.nodes.filter(func(n): return n["node_kind"] != "junction" and int(n["plaza"]) < 0 and str(n["relay"]) == "")
func _shoot(name: String, tier_of: Callable, owned: bool) -> void:
	var a: Vector3 = m.sim.nodes[m.sim.homes["A"]]["pos"]
	var b: Vector3 = m.sim.nodes[m.sim.homes["B"]]["pos"]
	var l := _vats()
	for i in range(l.size()):
		var n: Dictionary = l[i]
		n["structure"] = "vat"
		n["tier"] = tier_of.call(i)
		n["owner"] = ("A" if (n["pos"] as Vector3).distance_to(a) < (n["pos"] as Vector3).distance_to(b) else "B") if owned or int(n["id"]) in [m.sim.homes["A"], m.sim.homes["B"]] else ""
		n["units"] = float(Rules.CAPS[n["tier"]]) * 0.5
		Sim._sync_legacy(n)
	await _frames(75)
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("%s/%s-%s.png" % [_arg("shots", ""), _arg("tag", "x"), name])
	print("SHOT ", name, " ", l.map(func(n): return [n["id"], n["tier"], n["owner"], (m.cam as Camera3D).unproject_position(n["pos"]).round()]))
func _run() -> void:
	root.size = Vector2i(2532, 1170)
	await _frames(3)
	await _match("ember", "vex")
	if _arg("asis", "") != "":                                # the map as it starts, nothing changed
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("%s/%s-asis.png" % [_arg("shots", ""), _arg("tag", "x")])
		print("ASIS ", _vats().map(func(n): return [n["id"], n["tier"], n["owner"], (m.cam as Camera3D).unproject_position(n["pos"]).round()]))
		quit()
		return
	for t in _arg("tiers", "1,2,3").split(","):
		await _shoot("n" + t, func(_i): return int(t), false)
		await _shoot("o" + t, func(_i): return int(t), true)
	await _shoot("mix", func(i): return [1, 3, 2, 3, 4][i % 5], true)
	if _arg("factions", "") != "":
		for f in Rules.FACTION_LOOK:
			await _match(f, "ember" if f != "ember" else "vex")
			await _shoot("f-" + str(f), func(_i): return 3, true)
	print("SHOTS DONE")
	quit()
