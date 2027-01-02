extends SceneTree
## TEST pictures of the flat match interface (--hud-i5) in a real Y-07 FERRY match, NULL vs EMBER, and its fit check:
## every piece on the screen, no machine number under a piece, tap areas >= 44 pt, real presses on X and on a key.
## Godot --path . --script res://tests/hud_i5_shots.gd --resolution 2532x1170 -- --hud-i5 --mobile --no-notice --no-telemetry --no-account
##     --pt-height=390 out=<dir> tag=844 [scenes=match,armed,...]
var m: Node
var out := ""
var tag := ""
var bad := 0


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _initialize() -> void:
	TextProbe.on = "--text-gaps" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _hold() -> void:
	var h: String = m.hud.human
	m.sim.time = 139.0
	(m.sim.loadouts[h] as Dictionary).merge({"active": "ghost_line", "map": "fog"}, true)   # B5-1: READY / 29 s / READY
	m.sim.skill_cd[h] = {"active": 0.0, "map": 29.0}
	m.sim.ult_charge[h] = 1.0
	m.sim.ult_since[h] = 200.0
	m.hud.p1_force_status = "catchup"


func _say(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
	print("I5 %s %s: %s" % [tag, "ok  " if ok else "FAIL", what])


func _pieces() -> Dictionary:
	var hud = m.hud
	var d := {}
	var z: Dictionary = Hud12.zones(root.get_visible_rect().size)
	for n in ["nav", "face_l", "face_r"]:
		d[n] = z[n]
	for b in [hud.pause_button, hud.music_button, hud.debug_button, hud.chat_button]:
		if b != null and b.visible:
			d["key " + str(b.get_meta("h40", "?"))] = b.get_global_rect()
	for sl in hud.dock.slots:
		d["skill %d" % sl.index] = sl.get_global_rect()
	if hud.dock.hint_panel.visible:
		d["hint"] = hud.dock.hint_panel.get_global_rect()
	if is_instance_valid(hud.inspector):
		d["card"] = (hud.inspector.get_meta("card") as Control).get_global_rect()
		d["X"] = (hud.inspector.get_meta("close") as Control).get_global_rect()
		for a in hud.inspector_actions:
			d["act " + str((a["button"]).kind)] = (a["button"]).bbox_global()
		var c: Vector2 = hud.inspector.position
		var r := 196.0 * Hud12.px(root.get_visible_rect().size) / 3.0 * float((hud.get_meta("i5_menu", {}) as Dictionary).get("ring", 1.0))
		d["ring"] = Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	return d


func _shot(name: String) -> void:
	for i in range(3):
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png(out.path_join("%s-%s.png" % [name, tag]))
	if TextProbe.on:
		TextProbe.dump(root, out.path_join("%s-%s.json" % [name, tag]))
	var vp: Vector2 = root.get_visible_rect().size
	var ppt := UiKit.pt_per_px(vp)
	var f: float = root.get_screen_transform().get_scale().x      # every connector's place, for tests/collar_check.py
	var cl := []
	for c in (HudI5.collars(vp, m.hud.i5_pipes.keys) if m.hud.i5_pipes else []):   # (today's look has no tube)
		cl.append([c[0].x * f, c[0].y * f, 90.0 if c[1] else 0.0])
	if is_instance_valid(m.hud.inspector):
		for c in (m.hud.get_meta("i5_menu", {}) as Dictionary).get("collars", []):
			cl.append([c[0].x * f, c[0].y * f, rad_to_deg(c[1])])
	var cf := FileAccess.open(out.path_join("%s-%s.collars.json" % [name, tag]), FileAccess.WRITE)
	cf.store_string(JSON.stringify(cl))
	cf.close()
	var d := _pieces()
	var scr := Rect2(Vector2.ZERO, vp).grow(0.6)
	for n in d:
		var r: Rect2 = d[n]
		_say(scr.encloses(r), "%s: %s inside the screen (%.0f,%.0f %.0fx%.0f pt)" % [name, n, r.position.x * ppt, r.position.y * ppt, r.size.x * ppt, r.size.y * ppt])
		if n.begins_with("key") or n.begins_with("skill") or n.begins_with("act") or n == "X":
			if minf(r.size.x, r.size.y) * ppt < 43.95:
				_say(false, "%s: %s tap %.1f pt" % [name, n, minf(r.size.x, r.size.y) * ppt])
		if n.begins_with("act") or n == "card" or n == "hint":
			for o in d:
				if o != n and o != "X" and o != "ring" and r.grow(-1.0).intersects(d[o]):
					_say(false, "%s: %s lies on %s" % [name, n, o])
		if n != "ring":
			for nd in m.sim.nodes:
				var sr: Rect2 = m.vat_count.screen_rect(nd["id"], m.cam)
				if sr.has_area() and r.intersection(sr).get_area() > 0.02 * sr.get_area():
					_say(false, "%s: %s covers %d %% of machine %d's number" % [name, n, int(100.0 * r.intersection(sr).get_area() / sr.get_area()), nd["id"]])


func _press(p: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = root.get_final_transform() * p
		e.global_position = e.position
		Input.parse_input_event(e)
		await process_frame
		await process_frame
	await _wait(0.1)


func _at(id: int) -> Vector2:
	return m.cam.unproject_position(m.sim.nodes[id]["pos"])


var _was := {}


func _close() -> void:
	m.hud.close_inspector()
	for id in _was:
		for f in _was[id]:
			m.sim.nodes[id][f] = _was[id][f]
	_was.clear()


func _open(id: int, name: String, empty := false) -> void:
	_was[id] = {}
	for f in ["owner", "units", "structure"]:
		_was[id][f] = m.sim.nodes[id][f]
	if empty:
		m.sim.nodes[id]["structure"] = ""
	m.sim.nodes[id]["owner"] = m.HUMAN
	m.sim.nodes[id]["units"] = maxf(float(m.sim.nodes[id]["units"]), 90.0)
	await _wait(1.6)
	m.hud.inspect(id, m.cam)
	await _wait(0.6)
	_hold()
	print("I5 %s menu on node %d (%s, relay %s): %d actions" % [name, id, m.sim.nodes[id]["structure"], m.sim.nodes[id]["relay"], m.hud.inspector_actions.size()])
	await _shot(name)


func _run() -> void:
	out = _arg("out", "user://")
	tag = _arg("tag", "844")
	var want := _arg("scenes", "").split(",", false)
	DirAccess.make_dir_recursive_absolute(out)
	var map := ""
	for f in DirAccess.get_files_at("res://maps4"):
		if f.begins_with("Y-07") and f.ends_with(".json"):
			map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": "null", "rival": "ember", "mode": "1v1", "map": map, "colour": "faction"}
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await _wait(5.0)
	m.ais.clear()
	m.paused = false
	var hud = m.hud
	var vp: Vector2 = root.get_visible_rect().size
	print("I5 on=%s vp %s = %.0f x %.0f pt, hud_k %.3f" % [HudI5.on(), vp, vp.x * UiKit.pt_per_px(vp), vp.y * UiKit.pt_per_px(vp), UiKit.hud_k(vp)])
	_hold()
	var nodes := []
	for n in m.sim.nodes:
		if n.get("node_kind", "") != "junction":
			nodes.append(int(n["id"]))
	m.paused = true
	if want.is_empty() or "match" in want:
		await _wait(0.4)
		_hold()
		await _shot("1-match")
	if want.is_empty() or "armed" in want:
		var sl: Control = hud.dock.slots[0]
		m.paused = false
		await _wait(1.0)
		await _press(sl.get_global_rect().get_center())
		_say(hud.dock.armed == 0, "a press on the first skill arms it")
		_hold()
		await _wait(0.3)
		await _shot("2-armed")
		hud.dock.cancel()
		m.paused = true
	var plain := []
	var relays := []
	for id in nodes:
		if str(m.sim.nodes[id]["relay"]) != "":
			relays.append(id)
		elif Sim.node_category(m.sim.nodes[id]) != "special":
			plain.append(id)
	plain.sort_custom(func(a, b): return _at(a).distance_to(vp * Vector2(0.45, 0.55)) < _at(b).distance_to(vp * Vector2(0.45, 0.55)))
	if want.is_empty() or "two" in want:
		await _open(plain[0], "3-two-keys")
		await _press((hud.inspector.get_meta("close") as Control).get_global_rect().get_center())
		_say(hud.inspector_id < 0, "a press on X closes the menu")
		_close()
	if want.is_empty() or "relay" in want:
		await _open(relays[0], "4-relay", true)
		_close()
	for s in [["gooket", "machinegoon", plain], ["juicer", "forge", relays]]:    # the card of the structure itself
		if s[0] in want:
			var id: int = s[2][0]
			m.sim.nodes[id]["structure"] = s[1]
			await _open(id, "4-" + str(s[0]))
			_close()
	if want.is_empty() or "edges" in want:
		for e in [["left", Vector2(-1, 0)], ["right", Vector2(1, 0)], ["top", Vector2(0, -1)], ["bottom", Vector2(0, 1)]]:
			var pool := plain + relays
			pool.sort_custom(func(a, b): return _at(a).dot(e[1]) > _at(b).dot(e[1]))
			await _open(pool[0], "5-edge-" + str(e[0]))
			_close()
	if want.is_empty() or "send" in want:
		var f: int = plain[0]
		m.paused = false                                # (a pause drops the drag)
		m.sim.nodes[f]["owner"] = m.HUMAN
		m.sim.nodes[f]["units"] = 80.0
		var k := 0
		var ids: Array = nodes.filter(func(i): return i != f and not m.sim.find_route(f, i).is_empty())
		ids.sort_custom(func(a, b): return _at(a).distance_to(vp * 0.5) < _at(b).distance_to(vp * 0.5))
		for id in [ids[0], ids[-1]]:                    # the middle, and the farthest out (an edge)
			m.send_ring12._demo = "50:%d:%d" % [id, f]
			var t0 := Time.get_ticks_msec()
			var last := []
			var seen := []                               # target, pending, pick as they change
			while Time.get_ticks_msec() - t0 < 9000:
				await process_frame
				var st := [m.send_ring12.target, m.send_ring12.pending, m.send_ring12.pick]
				if st != last:
					if seen.size() < 12:
						seen.append(st)
					last = st
				if m.send_ring12.target >= 0 and m.send_ring12.pick == 2:
					break
			print("I5 send ring on node %d, span %.0f deg" % [id, rad_to_deg(float(m.send_ring12.lay.get("span", 0.0)))], seen)
			if m.send_ring12.pick != 2:                   # the neighbour's middle lies under the 50 % field and takes the finger
				print("I5 NOTE 50 %% on node %d cannot be held, another field shown" % id)
				for w: String in ["25", "all", "75"]:
					m.send_ring12._demo = "%s:%d:%d" % [w, id, f]
					var t1 := Time.get_ticks_msec()
					while Time.get_ticks_msec() - t1 < 3000 and m.send_ring12.pick < 1:
						await process_frame
					if m.send_ring12.pick >= 1:
						break
			await _shot("6-send-" + ["middle", "edge"][k])
			m.send_ring12._demo = ""
			m.send_ring12.end()
			m.drag_from = -1
			m._drag_out = false
			k += 1
	if want.is_empty() or "sendedges" in want:        # the open ring on the outermost machine of every side: its number, its neighbours' numbers
		m.paused = false
		for e in [["left", Vector2(-1, 0)], ["right", Vector2(1, 0)], ["top", Vector2(0, -1)], ["bottom", Vector2(0, 1)]]:
			var ids: Array = nodes.duplicate()
			ids.sort_custom(func(a, b): return _at(a).dot(e[1]) > _at(b).dot(e[1]))
			var id: int = ids[0]
			var from := -1
			for q in plain:
				if q != id and str(m.sim.nodes[q]["owner"]) in ["", m.HUMAN] and not m.sim.find_route(q, id).is_empty() and (from < 0 or _at(q).distance_to(_at(id)) > _at(from).distance_to(_at(id))):
					from = q
			var was := [m.sim.nodes[from]["owner"], m.sim.nodes[from]["units"]]
			m.sim.nodes[from]["owner"] = m.HUMAN
			m.sim.nodes[from]["units"] = 80.0
			for w: String in ["50", "25", "75", "all"]:
				m.send_ring12._demo = "%s:%d:%d" % [w, id, from]
				var t2 := Time.get_ticks_msec()
				while Time.get_ticks_msec() - t2 < 3000 and not (m.send_ring12.target == id and m.send_ring12.pick >= 1):
					await process_frame
				if m.send_ring12.target == id and m.send_ring12.pick >= 1:
					break
			await _shot("7-send-" + str(e[0]))
			var sr = m.send_ring12
			_say(sr.target == id and sr.pick >= 1, "7-send-%s: the ring is open on %d" % [e[0], id])
			if sr.target == id:
				var u: float = sr.ppx / 3.0
				var c: Vector2 = sr.lay["c"]
				var d: Vector2 = HudI5.centre_at(sr, c, u)
				var num: Rect2 = m.vat_count.screen_rect(id, m.cam)
				print("I5 ring %s: machine %d from %d, span %.0f, disc moved %.0f pt" % [e[0], id, from, rad_to_deg(float(sr.lay["span"])), c.distance_to(d) / sr.ppx])
				_say(d.distance_to(d.clamp(num.position, num.end)) >= 81.0 * u, "7-send-%s: the disc leaves the number free" % e[0])
				_say(str(m.hud.overlay.route.get("label", "")) == "", "7-send-%s: no tag under the ring" % e[0])
			m.send_ring12._demo = ""
			m.send_ring12.end()
			m.drag_from = -1
			m._drag_out = false
			_say(not m.sim.over, "7-send-%s: the match still runs" % e[0])
			m.sim.nodes[from]["owner"] = was[0]
			m.sim.nodes[from]["units"] = was[1]
	if "states" in want:                               # every skill symbol on the rail: charging / ready, the last column with the skills off
		m.paused = true
		var sheet: Image = null
		var h: String = hud.human
		for i in range(8):
			_hold()
			(m.sim.loadouts[h] as Dictionary).merge({"active": Rules.ACTIVE_SKILLS[i % 7], "map": Rules.MAP_SKILLS[i % 7]}, true)
			m.sim.skill_cd[h] = {"active": 2.0 + i * 3.0, "map": 0.0} if i % 2 == 0 else {"active": 0.0, "map": 4.0 + i * 5.0}
			m.sim.ult_charge[h] = i / 7.0
			m.sim.abilities_on = i < 7
			for sl in hud.dock.slots:
				sl.queue_redraw()
			await _wait(0.3)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			var rail := Rect2i(int(img.get_width() * 0.898), int(img.get_height() * 0.15), int(img.get_width() * 0.092), int(img.get_height() * 0.76))
			if sheet == null:
				sheet = Image.create(rail.size.x * 8, rail.size.y, false, Image.FORMAT_RGBA8)
			sheet.blit_rect(img, rail, Vector2i(rail.size.x * i, 0))
		sheet.save_png(out.path_join("9-states-%s.png" % tag))
		m.sim.abilities_on = true
	if want.is_empty() or "chat" in want:             # the third key of an online match (shown by hand: no room here)
		m._end_drag()
		hud.chat_button.visible = true
		hud._h12_layout(vp)
		hud._chat_dot.visible = true
		(hud._chat_dot.get_child(0) as Label).text = "2"
		await _wait(0.3)
		await _shot("8-chat-key")
		var skin := FileAccess.open(out.path_join("chat-skin-%s.json" % tag), FileAccess.WRITE)   # the window itself is the page's: tests/chat_i5_check.py
		skin.store_string(HudI5.chat_skin(vp, m.sim, {1: {"faction": m.sim.factions["A"], "slot": 0}, 2: {"faction": m.sim.factions["B"], "slot": 1}}, 1))
		skin.close()
		hud.chat_button.visible = false
		hud._h12_layout(vp)
	if want.is_empty() or "act" in want:                # last: a real press on an action key builds
		m._end_drag() if m.has_method("_end_drag") else null
		m.paused = false
		m.sim.nodes[plain[0]]["units"] = 400.0
		await _open(plain[0], "7-press")
		var b = hud.inspector_actions[0]["button"]
		await _press(b.bbox_global().get_center())
		await _wait(0.3)
		_say(str(m.sim.nodes[plain[0]]["build_kind"]) != "", "a press on %s starts it (%s)" % [b.kind if is_instance_valid(b) else "the key", m.sim.nodes[plain[0]]["build_kind"]])
	print("I5 %s DONE, %d faults" % [tag, bad])
	quit()
