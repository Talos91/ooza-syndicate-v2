extends "res://tests/low_bridges.gd"
## FLOOR PORTALS stay free (Daniele, 2026-12-26). Headless. Every machine on every platform with portals: how much of each portal's opening the machine
## stands over (seen from straight above) and hides from the game camera.   -s res://tests/portal_sight.gd -- --pt-height=390 pw=844 maps=Y-06,Y-07 [--family-rockets]
func _run() -> void:
	root.size = Vector2i(int(float(_arg("pw", "844")) * 2), 780)
	await _frames(3)
	var kinds := [["vat", 1], ["vat", 2], ["vat", 3], ["vat", 4], ["machinegoon", 1], ["machinegoon", 2], ["machinegoon", 3], ["laser", 1], ["forge", 1]]
	var sum := {}
	for code in _arg("maps", "Y-07").split(","):
		for f in DirAccess.get_files_at("res://maps4/"):
			if f.begins_with(code + "-") and f.ends_with(".json"):
				load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": "res://maps4/" + f}
		change_scene_to_file("res://main.tscn")
		await _frames(100)
		var m: Node = current_scene
		for k in ["ais", "seat_ais", "bots"]:
			if m.get(k) != null: m.get(k).clear()
		var cam: Vector3 = (m.cam as Camera3D).global_position
		for kind in kinds:
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 1500:
				for n in m.sim.nodes:
					if UnitDoors.has_ports(n):
						n["structure"] = kind[0]
						n["tier"] = kind[1]
				await process_frame
			for n in m.sim.nodes:
				if not UnitDoors.has_ports(n): continue
				var o = _tm(_tris(m.vis[n["id"]]["vat_node"]))
				var key := "%s %d" % kind
				var s: Dictionary = sum.get_or_add(key, {"n": 0, "over": 0.0, "hid": 0.0, "worst": 0.0, "at": "", "reach": 0.0, "back": 0.0, "nb": 0})
				for f in _tris(m.vis[n["id"]]["vat_node"]):
					s["reach"] = maxf(s["reach"], Vector2(f.x - n["pos"].x, f.z - n["pos"].z).length())
				for p in UnitDoors.ports():
					var c: Vector3 = n["pos"] + p
					c.y = DECK_Y
					var over := 0
					var hid := 0
					var all := 0
					for i in range(-6, 7):
						for j in range(-6, 7):
							var q := Vector2(i, j) / 6.0
							if q.length() > 1.0: continue
							var x := c + Vector3(q.x, 0, q.y) * UnitDoors._port_r
							all += 1
							over += int(_hit(o, x + Vector3.UP * 20.0, x))
							hid += int(_hit(o, cam, x))
					s["n"] += 1
					s["over"] = maxf(s["over"], 100.0 * over / all)
					s["hid"] += 100.0 * hid / all
					if p.z < 0:
						s["back"] += 100.0 * hid / all
						s["nb"] += 1
					if 100.0 * hid / all > s["worst"]:
						s["worst"] = 100.0 * hid / all
						s["at"] = "%s node %d %s" % [code, n["id"], "back" if p.z < 0 else "front"]
	for k in sum:
		var s: Dictionary = sum[k]
		print("PORTALS %-14s stands over %3.0f %%   hidden from the camera: mean %4.1f %% (back pair %4.1f %%), worst %3.0f %% (%s)   reaches %.2f m of %.1f" % [k, s["over"], s["hid"] / s["n"], s["back"] / s["nb"], s["worst"], s["at"], s["reach"], Rules.R])
	print("DONE")
	quit()
