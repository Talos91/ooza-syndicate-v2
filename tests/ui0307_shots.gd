extends SceneTree
## 0.30.7 UI shots (windowed, hidden desktop): a real Y-07 match at phone zoom.
##   part=faces  colour=<A..F|faction> faction=<vex|...>: every screen of yours and the rival's shows its AI face (tinted)
##   part=ring: the send ring timeline - crossing two nodes (no ring), the CANCELLED cue, resting (charge -> ring), quick release
## Godot --path . --script res://tests/ui0307_shots.gd --audio-driver Dummy --position -6000,-6000 -- part=faces colour=A
##     out=<dir> --window=1688x780 --mobile --pt-height=390 --safe-insets=94,0,94,0 --orient=90
const MAP := "res://maps4/Y-07-ferry.json"
var m: Node
var out := ""


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _shot(name: String) -> void:
	await _frames(2)
	var img := root.get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	var r = m.get("send_ring12")
	print("SHOT ", name, " ", img.get_size(), " drag_from=", m.drag_from, " pending=", r.pending if r else -9, " target=", r.target if r else -9,
			" rest=", r.rest_t if r else -9, " cue=", r.cue_t if r else -9)


func _mouse(p: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = p
	m._unhandled_input(e)


func _move(p: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = p
	m._unhandled_input(mv)


func _scr(id: int) -> Vector2:
	return m.cam.unproject_position(m.sim.nodes[id]["pos"])


func _run() -> void:
	out = _arg("out", "user://")
	DirAccess.make_dir_recursive_absolute(out)
	var part := _arg("part", "faces")
	var map := MAP
	for f in DirAccess.get_files_at("res://maps4"):
		if f.begins_with("Y-07") and f.ends_with(".json"):
			map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": _arg("faction", "vex"), "rival": _arg("rival", "ember"), "mode": "1v1",
			"map": map, "colour": _arg("colour", "faction")}
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await _wait(4.0)
	m.ais.clear()
	m.paused = false
	var vp: Vector2 = root.get_visible_rect().size
	var on_screen := []
	for n in m.sim.nodes:
		var q := _scr(n["id"])
		if n.get("node_kind", "") != "junction" and n.get("relay", "") == "" and Rect2(Vector2.ZERO, vp).grow(-80.0).has_point(q) \
				and not m.hud.pointer_over_ui(q):
			on_screen.append(n)
	if part == "faces":
		await _faces(on_screen, vp)
	else:
		await _ring(on_screen, vp)
	quit(0)


func _faces(on_screen: Array, vp: Vector2) -> void:
	## Give each side a few nodes near its start, then a face on every owned screen (five states).
	var mine := []
	var theirs := []
	for n in m.sim.nodes:
		if n["owner"] == m.HUMAN:
			mine.append(n)
		elif n["owner"] != "":
			theirs.append(n)
	var free := on_screen.filter(func(n): return n["owner"] == "")
	var start: Vector2 = _scr(mine[0]["id"]) if not mine.is_empty() else vp * 0.5
	free.sort_custom(func(a, b): return _scr(a["id"]).distance_to(start) < _scr(b["id"]).distance_to(start))
	for i in range(mini(3, free.size())):
		free[i]["owner"] = m.HUMAN
	if m.has_method("_refresh_owners"):
		m._refresh_owners()
	await _frames(10)
	var states := ["happy", "angry", "neutral", "shocked", "worried", "sleepy"]
	var k := 0
	for n in m.sim.nodes:
		if n["owner"] != "":
			m.vat_count.react(n["id"], "WIN", {"state": states[k % states.size()], "anim": "bob", "dur": 999.0})
			k += 1
	await _wait(1.2)
	await _shot("faces-" + _arg("colour", "faction") + "-" + _arg("faction", "vex"))


func _ring(on_screen: Array, vp: Vector2) -> void:
	var ring = m.send_ring12
	var src := -1
	for n in m.sim.nodes:
		if n["owner"] == m.HUMAN and Rect2(Vector2.ZERO, vp).grow(-80.0).has_point(_scr(n["id"])):
			src = n["id"]
	if src < 0:
		print("no source on screen")
		return
	m.sim.nodes[src]["units"] = 300.0
	var o := _scr(src)
	var cands := on_screen.filter(func(n): return n["id"] != src and not m.sim.find_route(src, n["id"]).is_empty() \
			and m._node_at(m._ground(_scr(n["id"])), _scr(n["id"])) == n["id"])
	cands.sort_custom(func(a, b): return _scr(a["id"]).distance_to(o) < _scr(b["id"]).distance_to(o))
	if cands.size() < 2:
		print("need two targets")
		return
	var two := [cands[0], cands[1]]
	two.sort_custom(func(a, b): return absf(_scr(a["id"]).x - o.x) < absf(_scr(b["id"]).x - o.x))
	var p1 := _scr(two[0]["id"])
	var p2 := _scr(two[1]["id"])
	var away := p2 + (p2 - p1).normalized() * 120.0
	away = away.clamp(Vector2(140, 120), vp - Vector2(140, 80))
	for r: float in [120.0, 160.0, 200.0, 90.0]:              # an empty spot near the second node (no node, no HUD under it)
		var found := false
		for k in range(24):
			var q: Vector2 = p2 + Vector2.RIGHT.rotated(TAU * k / 24.0) * r
			if Rect2(Vector2(140, 120), vp - Vector2(280, 200)).has_point(q) and m._node_at(m._ground(q), q) < 0 					and not m.hud.pointer_over_ui(q):
				away = q
				found = true
				break
		if found:
			break
	print("source %d at %s, cross %d %s then %d %s, release at %s" % [src, o, two[0]["id"], p1, two[1]["id"], p2, away])
	# 1. a drag across two nodes: no ring (frames as the finger passes over each), released on nothing -> CANCELLED
	m._tap_node = -1
	_mouse(o, true)
	var path := [o, p1, p2, away]
	for i in range(path.size() - 1):
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var steps := maxi(1, int(a.distance_to(b) / 9.0))
		for s in range(1, steps + 1):
			_move(a.lerp(b, float(s) / steps))
			await _frames(1)
			if i == 0 and s == steps:
				await _shot("ring-1-crossing-node-1-no-ring")
			if i == 1 and s == steps:
				await _shot("ring-2-crossing-node-2-no-ring")
	print("release aim ", m._send_aim(src, away), " ring ", ring.filter_aim(m._send_aim(src, away), src, away), " under ", m._node_at(m._ground(away), away),
			" ui ", m.hud.pointer_over_ui(away), " moved ", (away - m._press_pos).length())
	_mouse(away, false)
	await _wait(0.08)
	await _shot("ring-3-released-on-nothing-cancelled")
	await _wait(0.8)
	# 2. rest on a node: the charge arc, then the ring
	m._tap_node = -1
	_mouse(o, true)
	for s in range(1, 21):
		_move(o.lerp(p1, s / 20.0))
		await _frames(1)
	await _wait(0.15)
	await _shot("ring-4-resting-charging")
	await _wait(0.4)
	await _shot("ring-5-rested-ring-open")
	_mouse(p1, false)
	await _wait(1.0)
	# 3. quick: arrive and let go before the ring opens -> the last share
	ring.set("last_fraction", 0.5)
	m._tap_node = -1
	_mouse(o, true)
	for s in range(1, 13):
		_move(o.lerp(p1, s / 12.0))
		await _frames(1)
	await _shot("ring-6-quick-arrival-before-open")
	_mouse(p1, false)
	await _wait(0.15)
	await _shot("ring-7-quick-release-sent-last-share")
