extends SceneTree
## THE TOUCH POINT (Daniele 2027-01-02, real phones: "the touch point to drag units from a vat was not where the vat appeared on
## screen"). The board is drawn through an off-centre lens (Board3.apply_shift); Camera3D.project_ray_* ignores that lens, so every press
## was read beside the place it was drawn at. Here: one match per map, and in it the screen changes the way phones change it; after each
## change, for every node, how far is the picked ground from the drawn ground (pt), and does a press on the drawn platform take it?
##   Godot --headless --path . --script res://tests/test_touch_point.gd [-- maps=Y-06,Y-07 | maps=all] [steps=cover;upright;...] [table=1]
## Needs only main._ground, main._node_at and the camera, so the same file measures an older tree.
const LIMIT_PT := 2.0
const MAPS := ["Y-06", "Y-07", "X-02"]
## [name, width pt, height pt, [inset left, top, right, bottom] pt]; "scale:F" = the 3D moves to / changes its scaled path in mid-match
const STEPS := [
	["cover", 840, 360, [0, 0, 0, 0]], ["cover, browser bar in", 840, 304, [0, 0, 0, 0]], ["cover, browser bar out", 840, 360, [0, 0, 0, 0]],
	["cover, full screen, cut-out left", 840, 360, [32, 0, 0, 0]], ["cover, cut-out right", 840, 360, [0, 0, 32, 0]],
	["unfolded", 1092, 984, [0, 0, 0, 0]], ["scale:0.75"], ["unfolded, bar in", 1092, 900, [0, 0, 0, 0]], ["folded again", 840, 360, [0, 0, 0, 0]], ["scale:0.6"],
	["cover 916", 916, 393, [0, 0, 0, 0]], ["cover 916, cut-out left", 916, 393, [18, 0, 0, 0]], ["cover 916, cut-out right", 916, 393, [0, 0, 18, 0]], ["sends"],
	["the other phone", 891, 673, [0, 0, 0, 0]],
	["notch left", 844, 390, [47, 0, 0, 21]], ["notch right", 844, 390, [0, 0, 47, 21]], ["upright", 390, 844, [0, 47, 0, 34]], ["back", 844, 390, [47, 0, 0, 21]],
	["big phone", 932, 430, [59, 0, 0, 21]], ["last stand"],
]
var fails := 0
var worst_all := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _path(code: String) -> String:
	for p in MapPool.all():
		if p.get_file().begins_with(code):
			return p
	return ""


func _screen(s: Array) -> void:
	UiKit.test_pt_h = float(s[2])
	root.size = Vector2i(int(s[1]) * 2, int(s[2]) * 2)
	await process_frame
	var k := 1.0 / UiKit.pt_per_px(root.get_visible_rect().size)
	UiKit.test_insets = Vector4(s[3][0], s[3][1], s[3][2], s[3][3]) * k


func _measure(m: Node, code: String, name: String) -> void:
	var vp: Vector2 = m.get_viewport().get_visible_rect().size
	var ppt := UiKit.pt_per_px(vp)
	var cam: Camera3D = m.cam
	var ids: Array = m.sim.nodes.filter(func(n): return n.get("node_kind", "") != "junction" and not m.sim.collapsed.get(n["id"], false))
	ids.sort_custom(func(a, b): return cam.unproject_position(a["pos"]).y < cam.unproject_position(b["pos"]).y)
	var top := maxi(1, ids.size() / 3)
	var e_top := 0.0
	var e_all := 0.0
	var tries := 0
	var wrong := 0
	var wrong_top := 0
	var body := 0                                      # presses on the drawn machine, 2 / 4 / 6 m above its platform's middle, that take another node
	for i in range(ids.size()):
		var n: Dictionary = ids[i]
		var pts := [n["pos"]]
		for k in range(8):                             # on the platform, near its rim (0.85 R): inside its own disc, nobody else's
			pts.append((n["pos"] as Vector3) + Vector3(cos(TAU * k / 8.0), 0.0, sin(TAU * k / 8.0)) * Rules.R * 0.85)
		for h in [2.0, 4.0, 6.0]:
			var b := cam.unproject_position((n["pos"] as Vector3) + Vector3(0, h, 0))
			body += 1 if m._node_at(m._ground(b), b) != n["id"] else 0
		for w in pts:
			var p := cam.unproject_position(w)          # where it is DRAWN
			var g: Vector3 = m._ground(p)               # what a press there is taken for
			var e := 999.0 if g == Vector3.INF else cam.unproject_position(g).distance_to(p) * ppt
			e_all = maxf(e_all, e)
			if i < top:
				e_top = maxf(e_top, e)
			if TapPick.nearest(m.sim, w, true) == n["id"]:
				tries += 1
				if TapPick.nearest(m.sim, g, true) != n["id"]:
					wrong += 1
					wrong_top += 1 if i < top else 0
	worst_all = maxf(worst_all, e_all)
	var ok := e_all <= LIMIT_PT and wrong == 0
	fails += 0 if ok else 1
	var line := "%s %s, %s: worst %.1f pt (top nodes %.1f), wrong picks %d of %d (top nodes %d), on the machine %d of %d, lens shift %.1f, %.1f pt, camera %.2f m %s %.2f" % ["PASS" if ok else "FAIL", code, name,
			e_all, e_top, wrong, tries, wrong_top, body, ids.size() * 3, m.pit_shift.x * ppt, m.pit_shift.y * ppt, m.cam_dist, m.cam_target, m.cam_pitch]
	if not ok or _arg("table", "") != "":
		print(line)


func _sends(m: Node, code: String) -> void:
	## The whole gesture, to the order itself: press a platform's rim where it is DRAWN, drag to another platform's drawn rim, let go.
	var owners := {}
	for n in m.sim.nodes:
		owners[n["id"]] = n["owner"]
		if n.get("node_kind", "") != "junction":
			n["owner"] = m.HUMAN
	var sent := 0
	var bad: Array = []
	for n in m.sim.nodes:
		var mine := 0
		for to in m.sim.nodes:
			if mine >= 3 or to["id"] == n["id"] or n.get("node_kind", "") == "junction" or to.get("node_kind", "") == "junction" or m.sim.find_route(n["id"], to["id"]).is_empty():
				continue
			mine += 1
			var side := Vector3(cos(TAU * (sent + mine) / 8.0), 0.0, sin(TAU * (sent + mine) / 8.0)) * Rules.R * 0.85
			var a: Vector2 = m.cam.unproject_position(n["pos"] + side)
			var b: Vector2 = m.cam.unproject_position(to["pos"] + side)
			if TapPick.nearest(m.sim, n["pos"] + side, true) != n["id"] or TapPick.nearest(m.sim, to["pos"] + side, true) != to["id"] or m.hud.pointer_over_ui(a) or m.hud.pointer_over_ui(b):
				continue
			n["units"] = 40.0
			n["streaming"] = {}
			m._end_drag()
			m._tap_node = -1
			m._swallow_release = false
			_click(m, a, true)
			var mv := InputEventMouseMotion.new()
			mv.position = b
			m._unhandled_input(mv)
			_click(m, b, false)
			var st: Dictionary = n["streaming"]
			var h: Dictionary = m.sim._horde(int(st["hid"])) if not st.is_empty() else {}
			var got := int(h["route"][-1]) if not h.is_empty() else -1
			m.sim.hordes.erase(h)
			n["streaming"] = {}
			sent += 1
			if got != to["id"]:
				bad.append("%d>%d=%d" % [n["id"], to["id"], got])
	for n in m.sim.nodes:
		n["owner"] = owners[n["id"]]
	_check(bad.is_empty() and sent >= 10, "%s: press a vat's rim, drag, let go: %d of %d orders went elsewhere or nowhere %s" % [code, bad.size(), sent, bad.slice(0, 6)])


func _click(m: Node, p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = p
	m._unhandled_input(e)


func _check(ok: bool, what: String) -> void:
	fails += 0 if ok else 1
	print("%s %s" % ["PASS" if ok else "FAIL", what])


func _guard(m: Node) -> void:
	## The guard (TouchPoint.watch): silent through everything above; each forced mismatch is cured in the next frame, with one line.
	var g: GDScript = load("res://scripts/touch_point.gd")
	_check(int(g.get("fixes")) == 0, "guard: silent in all the normal changes (fixes %d, last: %s)" % [g.get("fixes"), g.get("last_line")])
	var rs := RenderScale.current
	var force := {"old 3D size": func() -> void: rs.sub.size = Vector2i(900, 700), "old picking size": func() -> void: rs.sub.size_2d_override = Vector2i(1280, 1100),
			"picture shifted": func() -> void: rs.rect.position = Vector2(0, -60)}
	for what in force:
		var was := int(g.get("fixes"))
		g.set("last_line", "")
		(force[what] as Callable).call()
		await _frames(3)
		_check(int(g.get("fixes")) == was + 1 and rs.mismatch() == "", "guard: %s put right once (%d): %s" % [what, int(g.get("fixes")) - was, g.get("last_line")])
		_measure(m, "after", what)


func _run() -> void:
	var want := _arg("maps", "")
	var codes: Array = MAPS if want == "" else (Array(MapPool.POOL3) if want == "all" else Array(want.split(",")))
	for code in codes:
		await _screen(STEPS[0])
		load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": _path(code)}
		change_scene_to_file("res://main.tscn")
		await _frames(30)
		var m := current_scene
		m.mobile = true
		for s in STEPS:
			if _arg("steps", "") != "" and not str(s[0]) in _arg("steps", "").split(";"):
				continue
			if s[0] == "sends":
				_sends(m, code)
				continue
			if str(s[0]).begins_with("scale:"):
				var f := float(str(s[0]).substr(6))
				if RenderScale.current == null:
					RenderScale.attach(m, f)
				else:
					RenderScale.current.scale = f
					RenderScale.current._resize()
			elif s[0] == "last stand":                 # the outer nodes fall, the camera closes in on the others
				var far: Array = m.sim.nodes.duplicate()
				far.sort_custom(func(a, b): return absf(a["pos"].x) > absf(b["pos"].x))
				for i in range(far.size() / 3):
					m.sim.collapsed[far[i]["id"]] = true
				await _frames(20)
				_measure(m, code, "last stand, closing in")
				for i in range(400):
					await process_frame
					if m._fit_gone > 0 and m._zoom_t < 0.0:
						break
			else:
				await _screen(s)
			await _frames(4)
			await create_timer(0.85).timeout            # (the cut-out is read twice a second; the board is centred once more 0.25 s after a change)
			_measure(m, code, str(s[0]))
	if ResourceLoader.exists("res://scripts/touch_point.gd"):
		await _guard(current_scene)
	print("test_touch_point: %s, worst %.2f pt" % ["ALL PASSED" if fails == 0 else "%d FAILED" % fails, worst_all])
	quit(1 if fails > 0 else 0)
