extends "res://tests/bridge_skills_shots.gd"
## The Gooket's hits and its salvo on several lines (2026-12-28). Windowed: only through Tools/Godot/hd.ps1, --fixed-fps 30.
##   -s tests/gat_hit_shots.gd -- --mobile --pt-height=390 code=Y-17 lines=1|4 units=120 tier=3 pre=<name> out=<dir>
## Prints per picture where on screen each line's front is and where the rockets land: "PT <picture> front x y | aim x y ...".
var gun := -1
var lines := []


func _pt(p: Vector3) -> String:
	var q: Vector2 = m.cam.unproject_position(p + Vector3(0, 0.3, 0)) * (Vector2(root.size) / m.cam.get_viewport().get_visible_rect().size)
	return "%.0f %.0f" % [q.x, q.y]


func _snap(name: String) -> void:
	var o := []
	for h in lines:
		if h in sim.hordes:
			o.append("front " + _pt(Sim.sample(h, h["s"])[0]) + " s %.2f units %.0f" % [h["s"], h["units"] / 5.0])
	for h in sim.hordes:
		if not h in lines: o.append("other " + _pt(Sim.sample(h, h["s"])[0]) + " s %.2f units %.0f" % [h["s"], h["units"] / 5.0])
	for r in sim.rockets:
		o.append("aim " + _pt(r["at"]))
	printerr("AT %s t %.2f | %s" % [name, sim.time, " | ".join(o)])
	await _shot(name)


func _run() -> void:
	root.size = Vector2i(3039, 1404)
	await _frames(3)
	var code := _arg("code", "Y-17")
	var map := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(code + "-") and f.ends_with(".json"):
			map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "ember", "mode": "1v1", "map": map}
	change_scene_to_file("res://main.tscn")
	await _frames(100)
	printerr("LOADED ", current_scene)
	m = current_scene
	m.ais.clear()
	sim = m.sim
	var ways := []
	for n in sim.nodes:
		if n["node_kind"] == "common" and not n["id"] in sim.homes.values():
			var nb := []
			for l in sim.adj[n["id"]]:
				if sim.is_edge_open(l[1]): nb.append(int(l[0]))
			if nb.size() > ways.size():
				gun = n["id"]
				ways = nb
	for w in ways: _own(w, "B", 30.0)
	var g: Dictionary = sim.nodes[gun]
	_own(gun, "A", 60.0)
	g["structure"] = "machinegoon"
	g["tier"] = int(_arg("tier", "3"))
	g["units"] = Sim.gat_cap(g)
	Sim._sync_legacy(g)
	g["cannon_cd"] = 99.0
	await _frames(45)
	var units := float(_arg("units", "24")) * 5.0
	var from := int(_arg("way", "0"))
	for i in range(int(_arg("lines", "1"))):
		var h := sim._new_horde("B", units, [ways[(from + i) % ways.size()], gun])
		h["units"] = units
		h["ordered"] = units
		h["streaming"] = false
		while h["s"] < h["L"] and (Sim.sample(h, h["s"])[0] as Vector3).distance_to(g["pos"]) > float(_arg("dist", "15")): h["s"] += 0.05
		sim.hordes.append(h)
		lines.append(h)
	if lines.size() == 1:
		await _frames(20)
	while lines.any(func(h): return (Sim.sample(h, h["s"])[0] as Vector3).distance_to(g["pos"]) > Sim.gat_reach() - 0.8):   # all of them in reach
		await process_frame
	g["cannon_cd"] = 0.0
	while sim.rockets.is_empty(): await process_frame
	g["cannon_cd"] = 99.0
	var land: float = sim.rockets[0]["land"]
	var last: float = sim.rockets[-1]["land"]
	await _until(land - 0.12)
	await _snap("1-before")
	await _until(last + 0.04)
	await _snap("2-hit")
	await _until(last + 0.5)
	await _snap("3-after-05")
	await _until(last + 2.0)
	await _snap("4-after-2")
	for k in _kept:
		(k[1] as Image).save_png("%s/%s-%s.png" % [_arg("out", "."), _arg("pre", "gat"), k[0]])
	printerr("SAVED ", _kept.size())
	quit()
