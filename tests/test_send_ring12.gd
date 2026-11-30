extends Node
## Round 12 send ring (scripts/send_ring12.gd) with THE LAB's gesture (hotfix 0.30.2: the ring opens on the TARGET, not the source).
## Headless, as a scene (main + its camera run):
##   Godot --headless --path . res://tests/test_send_ring12.tscn -- --no-telemetry --mobile      (exit 0 = all passed)
## A. geometry: sector hit-testing round the ring centre (circle / near-top / near-bottom), centre / gap = the default share,
##    past the rim + slack = out (cancel), shapes by place in the pit, every sector >= 44 pt;
## B. a real match (Y-05, mobile, the round-12 HUD): a drag from your node onto a reachable target, own -> neutral and
##    own -> own, opens the ring ON THE TARGET (ring centre = the target's screen point, never the source), the source vat
##    screen shows "-N", each sector's release sends exactly its share, the centre sends ALL at match start then the last pick,
##    a release far off the ring cancels, a cone drag (no node under the finger) cancels. 0.30.1 fails B (ring on the source).

const MAIN := "res://main.tscn"
const MAP := "res://maps4/Y-05-catapult-bay.json"
const TAKEOVER_PT := 28.0      # = SendRing12.TAKEOVER_PT (the lab's; a literal so 0.30.1 still parses and FAILS)
var SR: Script = load("res://scripts/send_ring12.gd")
var failures := 0
var m: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	get_tree().create_timer(240.0).timeout.connect(func():
		print("FAIL  watchdog: 240 s")
		get_tree().quit(1))
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func at(deg: float, r: float) -> Vector2:
	return Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * r


func _run() -> void:
	_geometry()
	await _match()
	print("\n%s (%d failed)" % ["ALL PASSED" if failures == 0 else "FAILURES", failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ A
func _geometry() -> void:
	print("-- A geometry")
	var k := 2.0                                       # px per pt
	check(SendRing12.hit("circle", at(-135, 84) * k, k) == "25", "circle: upper-left at r 84 = 25%")
	check(SendRing12.hit("circle", at(-45, 84) * k, k) == "50", "circle: upper-right = 50%")
	check(SendRing12.hit("circle", at(45, 84) * k, k) == "75", "circle: lower-right = 75%")
	check(SendRing12.hit("circle", at(135, 84) * k, k) == "all", "circle: lower-left = ALL")
	check(SendRing12.hit("circle", at(0, 84) * k, k) == "centre", "circle: a gap inside the reach = the default share")
	check(SendRing12.hit("circle", at(-135, 40) * k, k) == "centre", "circle: the centre (r 40, the target's disc) = the default share")
	check(SendRing12.hit("circle", at(-135, 120) * k, k) == "25", "circle: 14 pt past the rim still picks (slack 18 pt)")
	check(SendRing12.hit("circle", at(-135, 130) * k, k) == "out", "circle: far outside = out (a release cancels)")
	check(SendRing12.hit("near-top", at(161.5, 84) * k, k) == "25", "near-top: 25% down-left")
	check(SendRing12.hit("near-top", at(18.5, 84) * k, k) == "all", "near-top: ALL down-right")
	check(SendRing12.hit("near-top", at(-90, 84) * k, k) == "centre", "near-top: the open side inside the reach = the default")
	check(SendRing12.hit("near-bottom", at(-161.5, 94) * k, k) == "25", "near-bottom: 25% up-left (r 72..116)")
	check(SendRing12.hit("near-bottom", at(-18.5, 94) * k, k) == "all", "near-bottom: ALL up-right")
	var pit := Rect2(47, 66, 692, 309)
	check(SendRing12.layout_for(Vector2(400, 220), pit, 1.0) == "circle", "a target mid-pit opens the full circle")
	check(SendRing12.layout_for(Vector2(400, 120), pit, 1.0) == "near-top", "a target near the pit's top opens down")
	check(SendRing12.layout_for(Vector2(400, 330), pit, 1.0) == "near-bottom", "a target near the bottom opens up")
	check(SendRing12.key_of(1.0) == "all" and SendRing12.key_of(0.75) == "75" and SendRing12.key_of(0.5) == "50" \
			and SendRing12.key_of(0.25) == "25", "fractions map to their sector keys")
	for kind in SendRing12.LAYOUTS:
		var L: Dictionary = SendRing12.LAYOUTS[kind]
		var rr: Vector2 = L["r"]
		var s0: Array = L["sectors"][0]
		var chord := 2.0 * (rr.x + rr.y) / 2.0 * sin(deg_to_rad(float(s0[1]) - float(s0[0])) / 2.0)
		check(rr.y - rr.x >= 44.0 and chord >= 44.0, "%s sectors >= 44 pt (depth %.1f, chord %.1f)" % [kind, rr.y - rr.x, chord])


# ------------------------------------------------------------------ B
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


func _sends() -> Array:
	return m.sim.events.filter(func(e): return e.get("type", "") == "send")


func _clear_order(from: int) -> void:
	var st: Dictionary = m.sim.nodes[from]["streaming"]
	if not st.is_empty():
		m.sim.hordes.erase(m.sim._horde(int(st["hid"])))
		m.sim.nodes[from]["streaming"] = {}


func _open_spot(p: Vector2, r: float) -> Vector2:
	var vp: Vector2 = m.get_viewport().get_visible_rect().size
	for kk in range(24):
		var q := p + Vector2.RIGHT.rotated(TAU * kk / 24.0) * r
		if Rect2(Vector2.ZERO, vp).has_point(q) and m._node_at(m._ground(q), q) < 0 and not m.hud.pointer_over_ui(q):
			return q
	return p


func _pair(want_owner: String, ppx: float) -> Array:
	## [source, target]: a node of ours and a reachable target (owner want_owner: "" neutral / "own"), both clear on screen.
	var vp: Vector2 = m.get_viewport().get_visible_rect().size
	var cam: Camera3D = m.cam
	var scr := Rect2(Vector2.ZERO, vp).grow(-60.0)
	for n in m.sim.nodes:
		if n["owner"] != m.HUMAN or n.get("node_kind", "") == "junction":
			continue
		var o := cam.unproject_position(n["pos"])
		if not scr.has_point(o) or m.hud.pointer_over_ui(o) or m._node_at(m._ground(o), o) != n["id"]:
			continue
		for t in m.sim.nodes:
			var ok_owner: bool = (t["owner"] == m.HUMAN) if want_owner == "own" else (t["owner"] == "")
			if t["id"] == n["id"] or not ok_owner or t.get("node_kind", "") == "junction" or m.sim.find_route(n["id"], t["id"]).is_empty():
				continue
			var p := cam.unproject_position(t["pos"])
			if not scr.has_point(p) or m.hud.pointer_over_ui(p) or m._node_at(m._ground(p), p) != t["id"] or p.distance_to(o) < 50.0 * ppx:
				continue
			return [n["id"], t["id"]]
	return [-1, -1]


func _match() -> void:
	print("-- B match (Y-05, mobile)")
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "mode": "1v1", "map": MAP}
	m = (load(MAIN) as PackedScene).instantiate()
	m.mobile = true
	get_tree().root.add_child(m)
	await _frames(12)
	m.ais.clear()
	m.paused = false
	var vp: Vector2 = m.get_viewport().get_visible_rect().size
	var ppx := 1.0 / UiKit.pt_per_px(vp)
	print("viewport %s px, %.3f px/pt" % [str(vp), ppx])
	var ring = m.get("send_ring12")
	check(ring != null, "the round-12 send ring is made (Hud12 on)")
	if ring == null:
		return
	# own -> own needs a second node of ours: make the first neutral next to the start ours (a copy of the neutral case)
	var cam: Camera3D = m.cam
	for case in ["neutral", "own"]:
		# the start nodes sit off a square headless screen: make on-screen nodes ours (as the lab's test does), one source,
		# and for own -> own the target too
		var pr := _pair("" if case == "neutral" else "own", ppx)
		if pr[0] < 0:
			for n in m.sim.nodes:
				var q := cam.unproject_position(n["pos"])
				if n["owner"] == "" and n.get("node_kind", "") == "common" and Rect2(Vector2.ZERO, vp).grow(-60.0).has_point(q):
					n["owner"] = m.HUMAN
					pr = _pair("" if case == "neutral" else "own", ppx)
					if pr[0] >= 0:
						break
		var from: int = pr[0]
		var to: int = pr[1]
		check(from >= 0, "%s: a source %d and a reachable target %d on screen" % [case, from, to])
		if from < 0:
			continue
		m.sim.nodes[from]["units"] = 400.0               # 80 shown: every share sends something
		var o := cam.unproject_position(m.sim.nodes[from]["pos"])
		var p := cam.unproject_position(m.sim.nodes[to]["pos"])
		SR.set("last_fraction", 1.0)
		m.fraction = 0.5
		m._tap_node = -1
		_mouse(o, true)
		_move(o.lerp(p, 0.5))
		var open_midway: bool = ring.is_open()
		_move(p)
		var c: Vector2 = ring.get("centre")
		check(ring.is_open() and ring.get("target") == to, "%s: the drag onto node %d opens the ring ON it (target %s)" % [case, to, str(ring.get("target"))])
		check(c.distance_to(p) <= 1.0 and c.distance_to(o) > 100.0,
				"%s: ring centre %s = the TARGET's screen point %s (source at %s)" % [case, str(c), str(p), str(o)])
		var mid := o.lerp(p, 0.5)
		if m._node_at(m._ground(mid), mid) < 0:
			check(not open_midway, "%s: no ring halfway, off any node (it opens on reaching the target)" % case)
		else:
			print("SKIP  %s: halfway lies on a node (the ring may open there, as in the lab)" % case)
		check(str(ring.get("pick")) == "centre", "%s: finger on the target = the centre (the default share)" % case)
		var vc = m.vat_count
		check(vc != null and str(vc.override.get(from, "")) == "-80", "%s: source vat screen shows %s (want -80)" % [case, str(vc.override.get(from, "")) if vc else "-"])
		var before := _sends().size()
		_mouse(p, false)
		var s := _sends()
		check(s.size() == before + 1 and int(s[-1]["to"]) == to and is_equal_approx(float(s[-1]["units"]), 400.0),
				"%s: centre release at match start sends ALL (400) to the target" % case)
		check(not ring.is_open() and not vc.override.has(from), "%s: ring closed, vat count back" % case)
		_clear_order(from)
		# each sector: the share sent = the pick
		for key in ["25", "50", "75", "all"]:
			m._tap_node = -1
			_mouse(o, true)
			_move(o.lerp(p, 0.5))
			_move(p)
			var L: Dictionary = SendRing12.LAYOUTS[ring.kind]
			var sp := p
			for sec in L["sectors"]:
				if str(sec[2]) != key:
					continue
				for t in [0.5, 0.3, 0.7, 0.15, 0.85]:
					var ang := deg_to_rad(lerpf(float(sec[0]), float(sec[1]), t))
					var q: Vector2 = p + Vector2(cos(ang), sin(ang)) * ((L["r"] as Vector2).x + (L["r"] as Vector2).y) / 2.0 * ppx
					var clear := true
					for nn in m.sim.nodes:
						if nn["id"] != to and cam.unproject_position(nn["pos"]).distance_to(q) <= (TAKEOVER_PT + 2.0) * ppx:
							clear = false
					if clear and sp == p:
						sp = q
			_move(sp)
			var f: float = SendRing12.FRACTIONS[key]
			check(str(ring.get("pick")) == key and ring.get("target") == to, "%s sector %s: picked on the target's ring" % [case, key])
			var n0 := _sends().size()
			_mouse(sp, false)
			s = _sends()
			check(s.size() == n0 + 1 and int(s[-1]["to"]) == to and is_equal_approx(float(s[-1]["units"]), floorf(400.0 * f)),
					"%s sector %s release sends %.0f (= 400 x %.2f)" % [case, key, float(s[-1]["units"]) if s.size() > n0 else -1.0, f])
			_clear_order(from)
		# the centre now sends the last pick (ALL), then after a 50% pick, 50%
		SR.set("last_fraction", 0.5)
		m._tap_node = -1
		_mouse(o, true)
		_move(o.lerp(p, 0.5))
		_move(p)
		var n1 := _sends().size()
		_mouse(p, false)
		s = _sends()
		check(s.size() == n1 + 1 and is_equal_approx(float(s[-1]["units"]), 200.0), "%s: centre after a 50%% pick sends the last used (200)" % case)
		_clear_order(from)
		# release far off the ring = cancel
		m._tap_node = -1
		_mouse(o, true)
		_move(o.lerp(p, 0.5))
		_move(p)
		var away := _open_spot(p, ((SendRing12.LAYOUTS[ring.kind]["r"] as Vector2).y + SendRing12.SLACK_PT + 30.0) * ppx)
		_move(away)
		var n2 := _sends().size()
		_mouse(away, false)
		check(_sends().size() == n2 and not ring.is_open(), "%s: release off the ring at %s cancels" % [case, str(away)])
		# a cone drag (toward the target, never onto a node): cancelled with the ring (the lab's rule)
		var cone := o
		for kk in range(13):
			for t in [0.3, 0.4, 0.5]:
				var q: Vector2 = o + (p - o).rotated(deg_to_rad(float(kk - 6) * 4.0)) * t
				if cone == o and m._node_at(m._ground(q), q) < 0 and not m.hud.pointer_over_ui(q) and (q - o).length() > 40.0 * ppx:
					cone = q
		m._tap_node = -1
		var n3 := _sends().size()
		_mouse(o, true)
		_move(cone)
		_mouse(cone, false)
		if cone != o:
			check(_sends().size() == n3, "%s: cone drag (no node under the finger) cancels" % case)
		_clear_order(from)
	m.queue_free()
	await _frames(3)
