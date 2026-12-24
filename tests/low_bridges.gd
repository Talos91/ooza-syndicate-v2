extends SceneTree
## STRUCTURE HEIGHT study (2026-12-24; measurement only). Headless. As occl_probe (same camera, samples, states), plus: every structure
## squashed in height about the deck (footprint unchanged), and WHAT hides each sample: body | screen (the number screen) | other
## (platforms, relay buttons, gates, mechanisms, decks). A squash by s = the same ray with its heights divided by s.
##   -s res://tests/low_bridges.gd -- --pt-height=390 pw=844 maps=.. scales=1,0.85 out=<json> [dump=<dir>]
const STEP := 0.25
const DECK_Y := 0.2
const MIX := {"Vat_T4": 0.55, "Laser": 0.6, "Forge": 0.75, "*": 0.85}   # the height recommended per structure type
func _sc(v, key: String) -> float:
	return float(v.get(key, v["*"])) if v is Dictionary else float(v)
func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="): return a.substr(name.length() + 1)
	return def
func _initialize() -> void:
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in range(n): await process_frame
func _meshes(top: Node) -> Array:
	var out := []
	var st: Array = [top]
	while not st.is_empty():
		var n: Node = st.pop_back()
		for c in n.get_children(true): st.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).is_visible_in_tree(): out.append(n)
	return out
func _screen(mi: Node) -> bool:
	return String(mi.name).to_lower().contains("screen")
func _tris(top: Node, want := -1) -> PackedVector3Array:   # want: -1 all, 0 body, 1 screen
	var f := PackedVector3Array()
	for mi in _meshes(top):
		if want < 0 or int(_screen(mi)) == want: f.append_array((mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).mesh.get_faces())
	return f
func _kind(n: Dictionary) -> String:
	return "relay" if str(n["relay"]) != "" else "special" if str(n.get("node_kind", "")) == "special" else "common"
func _state(m: Node, choice: Dictionary) -> void:
	for n in m.sim.nodes:
		var c = choice.get(_kind(n))
		if c != null:
			n["structure"] = c[0]
			n["tier"] = c[1]
func _tm(f: PackedVector3Array):
	if f.is_empty(): return null
	var tm := TriangleMesh.new()
	tm.create_from_faces(f)
	var bb := AABB(f[0], Vector3.ZERO)
	for v in f: bb = bb.expand(v)
	return [tm, bb.grow(0.01), bb.end.y]
func _hit(o, a: Vector3, b: Vector3) -> bool:
	return o != null and (o[1] as AABB).intersects_segment(a, b) and not (o[0] as TriangleMesh).intersect_segment(a, b).is_empty()
func _others(m: Node) -> Array:   # everything that is not a structure nor scenery, 0.25 m or more over the deck plane somewhere
	var vats := {}
	for n in m.sim.nodes:
		for mi in _meshes(m.vis[n["id"]]["vat_node"]): vats[mi] = true
	var out := []
	for mi in _meshes(m):
		if vats.has(mi) or not mi is MeshInstance3D: continue
		var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		if bb.end.y < 0.25 or bb.size.x > 40.0 or bb.size.z > 40.0: continue
		var p := str(m.get_path_to(mi))
		var o = _tm((mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).mesh.get_faces())
		if o != null: out.append([p, o])
	return out
func _measure(m: Node, label: String, scales: Array, with_other: bool) -> Dictionary:
	var cam: Vector3 = (m.cam as Camera3D).global_position
	var occ := []
	for n in m.sim.nodes:
		var vn: Node = m.vis[n["id"]]["vat_node"]
		occ.append([n["id"], _tm(_tris(vn, 0)), _tm(_tris(vn, 1)), m.vis[n["id"]]["model_key"]])
	var oth := _others(m) if with_other else []
	var tall := {}
	for o in oth: tall[o[0]] = snappedf(o[1][2], 0.01)
	var bridges := []
	for ei in range(m.sim.edges.size()):
		var e: Dictionary = m.sim.edges[ei]
		var g: Dictionary = m.map["layout"]["edges"][ei]
		if g.get("joint", false): continue
		var line: Array = g.get("path", [g["A"], g["B"]])
		var half: float = Rules.W / 2.0
		var na := int(round(Rules.W / STEP))
		var all := 0.0
		var r := []
		for s in scales: r.append({"hid": 0.0, "screen_only": 0.0, "by": {}, "other": 0.0, "other_only": 0.0})
		var who := {}
		for i in range(1, line.size()):
			var a := Vector2(line[i - 1][0], line[i - 1][1])
			var b := Vector2(line[i][0], line[i][1])
			var d := a.distance_to(b)
			var k := maxi(1, int(ceil(d / STEP)))
			var u := (b - a).normalized()
			var w := d / k / na
			for j in range(k):
				var c := a.lerp(b, (j + 0.5) / k)
				all += d / k
				for q0 in range(na):
					var q := c + Vector2(-u.y, u.x) * (-half + (q0 + 0.5) * Rules.W / na)
					var P := Vector3(q.x, DECK_Y, q.y)
					var ot := false
					for o in oth:
						if _hit(o[1], cam, P.move_toward(cam, 0.02)):
							ot = true
							who[o[0]] = float(who.get(o[0], 0.0)) + w
							break
					for si in range(scales.size()):
						var body := false
						var scr := false
						for o in occ:
							var s := _sc(scales[si], o[3])
							var A2 := Vector3(cam.x, cam.y / s, cam.z)
							var B2 := Vector3(P.x, DECK_Y / s, P.z)
							if _hit(o[1], A2, B2):
								body = true
								r[si]["by"][o[0]] = float(r[si]["by"].get(o[0], 0.0)) + w
								break
						if not body:
							for o in occ:
								var s := _sc(scales[si], o[3])
								if _hit(o[2], Vector3(cam.x, cam.y / s, cam.z), Vector3(P.x, DECK_Y / s, P.z)):
									scr = true
									r[si]["by"][o[0]] = float(r[si]["by"].get(o[0], 0.0)) + w
									break
						if body or scr: r[si]["hid"] += w
						if scr: r[si]["screen_only"] += w
						if ot: r[si]["other"] += w
						if ot and not (body or scr): r[si]["other_only"] += w
		for x in r:
			for key in ["hid", "screen_only", "other", "other_only"]: x[key] = snappedf(100.0 * x[key] / all, 0.1)
			for key in x["by"]: x["by"][key] = snappedf(100.0 * x["by"][key] / all, 0.1)
		for key in who: who[key] = snappedf(100.0 * who[key] / all, 0.1)
		bridges.append({"a": e["a"], "b": e["b"], "len": snappedf(all, 0.01), "r": r, "who": who})
	var keys := {}
	for o in occ: keys[o[0]] = o[3]
	return {"bridges": bridges, "keys": keys, "others": tall, "cam": [cam.x, cam.y, cam.z]}
func _run() -> void:
	var pw := float(_arg("pw", "844"))
	var ph := UiKit.test_pt_h if UiKit.test_pt_h > 0.0 else 390.0
	root.size = Vector2i(int(pw * float(_arg("pxs", "2"))), int(ph * float(_arg("pxs", "2"))))
	await _frames(3)
	var scales := []
	for s in _arg("scales", "1,0.85,0.7,0.6").split(","): scales.append(MIX if s == "mix" else float(s))
	var res := {}
	var first := true
	for code in _arg("maps", "").split(","):
		var path := ""
		for f in DirAccess.get_files_at("res://maps4/"):
			if f.begins_with(code + "-") and f.ends_with(".json"): path = "res://maps4/" + f
		load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": path}
		change_scene_to_file("res://main.tscn")
		await _frames(40)
		var m: Node = current_scene
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 800: await process_frame
		if first and _arg("dump", "") != "":
			for b in [["vat", 1], ["vat", 2], ["vat", 3], ["vat", 4], ["machinegoon", 1], ["machinegoon", 2], ["machinegoon", 3], ["laser", 3], ["forge", 3]]:
				var holder := Node3D.new()
				root.add_child(holder)
				var key := Cosmetics.key_for(b[0], "", b[1])
				var nd := MapBuilder.put(holder, key, MapBuilder.centre_lift(key), 0.0)
				for part in [0, 1]:
					var f := _tris(nd, part)
					var fa := FileAccess.open("%s/%s.%s.f32" % [_arg("dump", ""), key, ["body", "screen"][part]], FileAccess.WRITE)
					fa.store_buffer(f.to_byte_array())
					fa.close()
				for mi in _meshes(nd):
					var bb: AABB = mi.global_transform * mi.get_aabb()
					print("PART %s %s y %.2f..%.2f  x %.2f..%.2f  z %.2f..%.2f" % [key, mi.name, bb.position.y, bb.end.y, bb.position.x, bb.end.x, bb.position.z, bb.end.z])
				holder.queue_free()
		first = false
		if _arg("shots", "") != "":
			for cl in m.find_children("*", "CanvasLayer", true, false):
				if (cl as CanvasLayer).layer >= 0: (cl as CanvasLayer).visible = false
			for si in range(scales.size()):
				var t0 := Time.get_ticks_msec()
				while Time.get_ticks_msec() - t0 < 2500:
					_state(m, {"common": ["vat", 3], "relay": ["laser", 3], "special": ["vat", 4]})
					await process_frame
					for n in m.sim.nodes:
						var art = (m.vis[n["id"]]["vat_node"] as Node).get_node_or_null("Art")
						if art != null: (art as Node3D).scale.y = _sc(scales[si], m.vis[n["id"]]["model_key"])
				for n in m.sim.nodes: print("NODE ", n["id"], " ", m.vis[n["id"]]["model_key"], " top %.2f" % _tm(_tris(m.vis[n["id"]]["vat_node"]))[2])
				RenderingServer.force_draw(false)
				RenderingServer.force_draw(false)
				var fn := "%s/%s-h%d.png" % [_arg("shots", ""), code, si]
				root.get_texture().get_image().save_png(fn)
				print("SHOT ", fn, " ", root.get_texture().get_image().get_size())
			continue
		var r := {"start": _measure(m, "start", scales, true)}
		for st in [["tall", {"common": ["vat", 3], "relay": ["laser", 3], "special": ["vat", 4]}], ["wide", {"common": ["machinegoon", 3], "relay": ["forge", 3], "special": ["vat", 4]}]]:
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 1000:
				_state(m, st[1])
				await process_frame
			r[st[0]] = _measure(m, st[0], scales, false)
		res[code] = r
		var line := "H %s " % code
		for si in range(scales.size()):
			var w := 0.0
			for st in r:
				for b in r[st]["bridges"]: w = maxf(w, b["r"][si]["hid"])
			line += " %s:%.0f" % [str(scales[si]) if scales[si] is float else "mix", w]
		print(line)
	if _arg("out", "") == "":
		quit()
		return
	var fo := FileAccess.open(_arg("out", ""), FileAccess.WRITE)
	fo.store_string(JSON.stringify(res))
	fo.close()
	print("HEIGHT DONE ", res.size())
	quit()
