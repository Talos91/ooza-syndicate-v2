extends "res://tests/bridge_skills_shots.gd"
## Pictures of the vat that becomes a Gooket (PLAN-skill-vat-to-gooket). Windowed: only through Tools/Godot/hd.ps1, --fixed-fps 30.
##   -s tests/pivot_shots.gd -- --mobile --pt-height=390 --hud-i5 scene=turn|aegis|halo fac=solar tier=4 lines=3 pre=<name> out=<dir>
## turn: before, just turned, rockets out, the last seconds, a vat again. aegis: the reach circle. halo: the area.


func _vat(id: int, seat: String, tier: int, shown: float) -> void:
	var n: Dictionary = sim.nodes[id]
	n["structure"] = "vat"
	n["tier"] = tier
	Sim._sync_legacy(n)
	_own(id, seat, shown)


func _run() -> void:
	root.size = Vector2i(3039, 1404)
	await _frames(3)
	var code := _arg("code", "Y-17")
	var map := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(code + "-") and f.ends_with(".json"):
			map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": _arg("fac", "solar"), "rival": "ember", "mode": "1v1", "map": map, "loadout": {"active": "pivot", "map": "quake"}}
	change_scene_to_file("res://main.tscn")
	await _frames(100)
	m = current_scene
	printerr("LOADED ", m)
	m.ais.clear()
	sim = m.sim
	sim.skill_cd["A"] = {}
	var gun := -1
	var ways := []
	for n in sim.nodes:
		if n["node_kind"] == "common" and not n["id"] in sim.homes.values():
			var nb := []
			for l in sim.adj[n["id"]]:
				if sim.is_edge_open(l[1]): nb.append(int(l[0]))
			if nb.size() > ways.size():
				gun = n["id"]
				ways = nb
	var scene := _arg("scene", "turn")
	var tier := int(_arg("tier", "2"))
	_vat(gun, "A", tier, 30.0)
	if scene == "halo":
		for w in ways: _vat(w, "A", 1 + ways.find(w) % 3, 20.0)
	else:
		for w in ways: _own(w, "B", 30.0)
	await _frames(45)
	if scene == "halo":
		await _shot("1-before")
		sim.ult_charge["A"] = 1.0
		sim.ult_since["A"] = 9999.0
		printerr("CAST halo ", sim.cast("A", "ultimate", gun), " ", sim.cast_check("A", "ultimate", gun))
		await _frames(30)
		await _shot("2-halo")
	else:
		for i in range(int(_arg("lines", "2"))):
			var h := sim._new_horde("B", 200.0, [ways[i % ways.size()], gun])
			h["units"] = 200.0
			h["ordered"] = 200.0
			h["streaming"] = false
			while h["s"] < h["L"] and (Sim.sample(h, h["s"])[0] as Vector3).distance_to(sim.nodes[gun]["pos"]) > float(_arg("dist", "17")): h["s"] += 0.05
			sim.hordes.append(h)
		await _frames(2)
		await _shot("1-before")
		var t0 := sim.time
		printerr("CAST pivot ", sim.cast_check("A", "active", gun), sim.cast("A", "active", gun))
		await _until(t0 + 0.7)
		await _shot("2-turned")
		while sim.rockets.is_empty() and sim.time < t0 + 12.0: await process_frame
		await _until(sim.time + 0.55)
		await _shot("3-rockets")
		for h in sim.hordes.duplicate(): sim.hordes.erase(h)
		await _until(t0 + 12.3)
		await _shot("4-last-seconds")
		await _until(t0 + 15.8)
		await _shot("5-vat-again")
		printerr("AT end ", sim.nodes[gun]["structure"], " T", sim.nodes[gun]["tier"])
	for k in _kept:
		(k[1] as Image).save_png("%s/%s-%s.png" % [_arg("out", "."), _arg("pre", "pivot"), k[0]])
	printerr("SAVED ", _kept.size())
	quit()
