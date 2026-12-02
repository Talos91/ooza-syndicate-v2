extends Node
## Round 12 send ring = the LAB's send ring (scripts/send_ring12.gd, copied from lab6-sendring scripts/send_ring.gd; hotfix 0.30.2).
## Headless, as a scene (main + its camera run):
##   Godot --headless --path . res://tests/test_send_ring12.tscn -- --no-telemetry --mobile      (exit 0 = all passed)
## A. geometry (the lab's): segment hit-testing round the ring centre, full ring vs fans, the centre = the last pick, every
##    segment >= 44 pt even at the smallest centre in a 135 deg fan, the four segments make ONE closed ring (only the seam between);
## B. a real match (Y-05, mobile, the round-12 HUD), own -> neutral and own -> own: the drag onto a reachable target opens the ring
##    ON THE TARGET (ring centre = the target's screen point, never the source), the source vat screen shows "-N", each segment's
##    release sends exactly its share, the centre sends ALL at match start, then the LAST pick (75% picked once -> the centre
##    shows and sends 75%), a release far off the ring cancels, a cone drag cancels. 0.30.1 fails B (ring on the source).
##    0.30.7: every ring here opens after the finger RESTS on the target (ring.rest(OPEN_DELAY_S)).
## C. 0.30.7 hold to open (Daniele 12-02 dec-send-ring): a left-to-right drag across 2 reachable nodes opens no ring; resting on
##    a node opens it; a quick release on a node before its ring opens sends the LAST share; a release on nothing = the
##    CANCELLED cue, no send. 0.30.6 fails C (the ring opens on every node crossed).

const MAIN := "res://main.tscn"
const MAP := "res://maps4/Y-05-catapult-bay.json"
const TAKEOVER_PT := 28.0      # = the ring's TAKEOVER_PT (a literal so 0.30.1 still parses, and FAILS)
var SR: Script = load("res://scripts/send_ring12.gd")
var failures := 0
var lab_api := false            # the ring has the lab's API (0.30.1's round-12 ring has not: B fails on its centre, A is skipped)
var m: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	get_tree().create_timer(300.0).timeout.connect(func():
		print("FAIL  watchdog: 300 s")
		get_tree().quit(1))
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _run() -> void:
	await _match()
	if lab_api:
		_geometry()
	else:
		check(false, "A geometry: the ring is not the lab's (no radii / layout / seg_angles)")
	print("\n%s (%d failed)" % ["ALL PASSED" if failures == 0 else "FAILURES", failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ A
func _geometry() -> void:
	print("-- A geometry")
	var rr: Vector2 = SR.radii(0.0, 1.0)
	check(rr.x >= 50.0 and rr.y - rr.x >= 44.0, "smallest ring: centre %.0f pt, band %.0f pt" % [rr.x, rr.y - rr.x])
	var b := Rect2(0, 0, 2000, 2000)
	var full: Dictionary = SR.layout(Vector2(1000, 1000), rr.x, rr.y, b, 0.0)
	check(is_equal_approx(float(full["span"]), TAU), "room all round: ONE full ring")
	var seam := 0.0
	for i in range(4):
		var a: Vector2 = SR.seg_angles(full, i)
		var a_next: Vector2 = SR.seg_angles(full, (i + 1) % 4)
		seam = maxf(seam, absf(angle_difference(a.y, a_next.x)))
	check(seam < 0.001, "the four segments close the circle (no gap between them, only the drawn seam)")
	var fan: Dictionary = {"c": Vector2.ZERO, "r_in": rr.x, "r_out": rr.y, "a0": 0.0, "span": PI * 0.75}
	var sz: Dictionary = SR.seg_size_pt(fan, 1.0)
	check(float(sz["min"]) >= 44.0, "135 deg fan at the smallest centre: segment %.1f x %.1f pt (>= 44)" % [sz["depth"], sz["chord"]])
	var mid := (rr.x + rr.y) / 2.0
	for i in range(4):
		var a: Vector2 = SR.seg_angles(full, i)
		var p: Vector2 = Vector2(1000, 1000) + Vector2.RIGHT.rotated((a.x + a.y) / 2.0) * mid
		check(SR.hit(full, p, SR.SLACK_PT) == i + 1, "full ring: segment %d's middle picks it" % (i + 1))
	check(SR.hit(full, Vector2(1000, 1000) + Vector2(rr.x * 0.5, 0), SR.SLACK_PT) == 0, "the centre picks the default")
	check(SR.hit(full, Vector2(1000, 1000) + Vector2(rr.y + SR.SLACK_PT + 5.0, 0), SR.SLACK_PT) == -1, "far outside = cancel")
	SR.set("last_fraction", 0.75)
	check(is_equal_approx(SR.fraction_for(0), 0.75), "the centre's share = the last pick (75%)")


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
	## [source, target]: a node of ours and a reachable target (owner "" neutral / "own"), both clear on screen.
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


func _drag_to(o: Vector2, p: Vector2) -> void:
	m._tap_node = -1
	_mouse(o, true)
	_move(o.lerp(p, 0.5))
	_move(p)
	var ring = m.get("send_ring12")
	if ring != null and ring.has_method("rest"):        # 0.30.7: the finger rests on the target -> the ring opens
		ring.rest(float(SR.get("OPEN_DELAY_S")) + 0.01)


func _swipe(pts: Array, step_px: float, ring) -> Dictionary:
	## A drag through the points in steps of step_px, one frame per step (a moving finger): what the ring did on the way.
	var seen := {}
	var opened := false
	_mouse(pts[0], true)
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := maxi(1, int(ceil(a.distance_to(b) / step_px)))
		for k in range(1, n + 1):
			_move(a.lerp(b, float(k) / n))
			await get_tree().process_frame
			if int(ring.get("pending")) >= 0:
				seen[int(ring.get("pending"))] = true
			opened = opened or ring.is_open()
	return {"seen": seen, "opened": opened}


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
	var cam: Camera3D = m.cam
	lab_api = ring.has_method("filter_aim") and "lay" in ring and "pick" in ring and "target" in ring
	check(lab_api, "the ring is the lab's send ring (filter_aim, lay, pick, target)")
	check(lab_api and is_equal_approx(float(SR.get("last_fraction")), 1.0), "match start: the centre's share = ALL (the lab's start value)")
	for case in ["neutral", "own"]:
		# the start nodes sit off a square headless screen: make on-screen nodes ours (as the lab's test does)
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
		_drag_to(o, p)
		var lay = ring.get("lay")
		var c: Vector2 = lay["c"] if lay is Dictionary and lay.has("c") else Vector2(-1, -1)
		if not lab_api and ring.get("centre") is Vector2:   # 0.30.1's ring: its own centre (the source)
			c = ring.get("centre")
		check(c.distance_to(p) <= 1.0 and c.distance_to(o) > 50.0,
				"%s: ring centre %s = the TARGET's screen point %s (source at %s)" % [case, str(c), str(p), str(o)])
		if not lab_api:
			_mouse(p, false)
			_clear_order(from)
			continue
		check(ring.is_open() and ring.get("target") == to, "%s: the drag onto node %d opens the ring ON it (target %s)" % [case, to, str(ring.get("target"))])
		if lay is Dictionary and lay.has("span"):
			var sz: Dictionary = SR.seg_size_pt(lay, 1.0 / ppx)
			print("%s: ring span %.0f deg, segment %.1f x %.1f pt" % [case, rad_to_deg(float(lay["span"])), sz["depth"], sz["chord"]])
			check(float(sz["min"]) >= 44.0, "%s: live segments >= 44 pt (%.1f)" % [case, sz["min"]])
		check(ring.get("pick") == 0, "%s: finger on the target = the centre" % case)
		var vc = m.vat_count
		check(vc != null and str(vc.override.get(from, "")) == "-80", "%s: source vat screen shows %s (want -80)" % [case, str(vc.override.get(from, "")) if vc else "-"])
		var before := _sends().size()
		_mouse(p, false)
		var s := _sends()
		check(s.size() == before + 1 and int(s[-1]["to"]) == to and is_equal_approx(float(s[-1]["units"]), 400.0),
				"%s: centre release at match start sends ALL (400) to the target" % case)
		check(not ring.is_open() and not vc.override.has(from), "%s: ring closed, vat count back" % case)
		_clear_order(from)
		# each segment: the share sent = the pick; 75% last
		for i in [0, 1, 3, 2]:
			_drag_to(o, p)
			var l: Dictionary = ring.get("lay")
			var a: Vector2 = SR.seg_angles(l, i)
			var sp: Vector2 = l["c"]
			for t in [0.5, 0.3, 0.7, 0.15, 0.85]:
				var ang := lerpf(a.x, a.y, t)
				var q: Vector2 = (l["c"] as Vector2) + Vector2(cos(ang), sin(ang)) * (float(l["r_in"]) + float(l["r_out"])) / 2.0
				var clear := true
				for nn in m.sim.nodes:
					if nn["id"] != to and cam.unproject_position(nn["pos"]).distance_to(q) <= (TAKEOVER_PT + 2.0) * ppx:
						clear = false
				if clear and sp == (l["c"] as Vector2):
					sp = q
			_move(sp)
			var f: float = [0.25, 0.5, 0.75, 1.0][i]
			check(ring.get("pick") == i + 1 and ring.get("target") == to and str(vc.override.get(from, "")) == "-%d" % Rules.shown(floorf(400.0 * f)),
					"%s segment %d: picked on the target's ring, vat shows %s" % [case, i + 1, str(vc.override.get(from, ""))])
			var n0 := _sends().size()
			_mouse(sp, false)
			s = _sends()
			check(s.size() == n0 + 1 and int(s[-1]["to"]) == to and is_equal_approx(float(s[-1]["units"]), floorf(400.0 * f)),
					"%s segment %d release sends %.0f (= 400 x %.2f)" % [case, i + 1, float(s[-1]["units"]) if s.size() > n0 else -1.0, f])
			_clear_order(from)
		# the centre = the LAST pick (75%): it shows 75 units-to-leave and sends 300
		check(is_equal_approx(float(SR.get("last_fraction")), 0.75), "%s: after picking 75%% the centre's share = 75%%" % case)
		_drag_to(o, p)
		check(ring.get("pick") == 0 and is_equal_approx(float(ring.fraction_now()), 0.75) and ring.leaving() == Rules.shown(300),
				"%s: the centre shows the last pick (75%%, -%d)" % [case, ring.leaving() if ring.has_method("leaving") else -1])
		var n1 := _sends().size()
		_mouse(p, false)
		s = _sends()
		check(s.size() == n1 + 1 and is_equal_approx(float(s[-1]["units"]), 300.0), "%s: centre release sends the last pick (300)" % case)
		_clear_order(from)
		# release far off the ring = cancel
		_drag_to(o, p)
		var away := _open_spot(p, float(ring.get("lay")["r_out"]) + (SR.SLACK_PT + 30.0) * ppx)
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
		if case == "neutral":
			await _hold_to_open(from, to, ppx)
	m.queue_free()
	await _frames(3)


# ------------------------------------------------------------------ C
func _hold_to_open(from: int, to: int, ppx: float) -> void:
	print("-- C hold to open (0.30.7)")
	var ring = m.get("send_ring12")
	var cam: Camera3D = m.cam
	var vp: Vector2 = m.get_viewport().get_visible_rect().size
	var has_rest: bool = ring.has_method("rest") and "pending" in ring
	check(has_rest, "C: the ring has the 0.30.7 rest (OPEN_DELAY_S, pending, rest())")
	if not has_rest:
		return
	check(absf(float(SR.get("OPEN_DELAY_S")) - 0.3) < 0.051, "C: OPEN_DELAY_S = %.2f s (~0.3)" % float(SR.get("OPEN_DELAY_S")))
	# two reachable nodes on screen besides the source, crossed left to right
	var o := cam.unproject_position(m.sim.nodes[from]["pos"])
	var others := []
	for t in m.sim.nodes:
		var q := cam.unproject_position(t["pos"])
		if t["id"] == from or t.get("node_kind", "") == "junction" or m.sim.find_route(from, t["id"]).is_empty():
			continue
		if Rect2(Vector2.ZERO, vp).grow(-60.0).has_point(q) and not m.hud.pointer_over_ui(q) and m._node_at(m._ground(q), q) == t["id"] 				and q.distance_to(o) > 60.0 * ppx:
			others.append({"id": t["id"], "q": q})
	others.sort_custom(func(a, b): return a["q"].distance_to(o) < b["q"].distance_to(o))
	check(others.size() >= 2, "C: two reachable nodes on screen to cross (%d)" % others.size())
	if others.size() < 2:
		return
	var two := [others[0], others[1]]
	two.sort_custom(func(a, b): return a["q"].x < b["q"].x)
	m.sim.nodes[from]["units"] = 400.0
	var end := _open_spot(two[1]["q"], 90.0 * ppx)
	m._tap_node = -1
	var n0 := _sends().size()
	var r: Dictionary = await _swipe([o, two[0]["q"], two[1]["q"], end], 14.0 * ppx, ring)
	var crossed: bool = r["seen"].has(two[0]["id"]) and r["seen"].has(two[1]["id"])
	print("C: crossed nodes %s, candidates seen %s" % [str([two[0]["id"], two[1]["id"]]), str(r["seen"].keys())])
	check(crossed, "C: the drag passed over both nodes (each was the candidate on the way)")
	check(not r["opened"], "C: crossing 2 nodes left to right opens NO ring")
	check(not ring.is_open(), "C: no ring at the end of the drag")
	ring.set("cue_t", -1.0)
	_mouse(end, false)
	check(_sends().size() == n0, "C: release on nothing after the crossing sends nothing")
	check(float(ring.get("cue_t")) >= 0.0, "C: release on nothing shows the CANCELLED cue (cue_t %.2f)" % float(ring.get("cue_t")))
	await _frames(2)
	_clear_order(from)
	# rest on a node: the ring opens on it
	var p: Vector2 = two[0]["q"]
	var tid: int = two[0]["id"]
	m._tap_node = -1
	_mouse(o, true)
	_move(o.lerp(p, 0.5))
	_move(p)
	check(not ring.is_open() and int(ring.get("pending")) == tid, "C: finger arrives on node %d: candidate, ring still closed" % tid)
	ring.rest(0.15)
	check(not ring.is_open(), "C: after 0.15 s at rest: still closed (charging %.0f%%)" % (100.0 * float(ring.get("rest_t")) / float(SR.get("OPEN_DELAY_S"))))
	ring.rest(0.16)
	check(ring.is_open() and int(ring.get("target")) == tid, "C: after 0.31 s at rest: the ring opens ON node %d" % tid)
	_mouse(p, false)
	_clear_order(from)
	# quick release on a node before its ring opens = the last share
	SR.set("last_fraction", 0.5)
	m._tap_node = -1
	_mouse(o, true)
	_move(o.lerp(p, 0.5))
	_move(p)
	check(not ring.is_open(), "C: quick: ring not open yet")
	check(str(m.vat_count.override.get(from, "")) == "-%d" % Rules.shown(200), "C: quick: the source shows the quick send %s (want -%d)" % [str(m.vat_count.override.get(from, "")), Rules.shown(200)])
	var n1 := _sends().size()
	_mouse(p, false)
	var s := _sends()
	check(s.size() == n1 + 1 and int(s[-1]["to"]) == tid and is_equal_approx(float(s[-1]["units"]), 200.0),
			"C: quick release before the ring opens sends the LAST share (50%% = 200) to node %d" % tid)
	check(is_equal_approx(float(SR.get("last_fraction")), 0.5), "C: the quick send keeps the last share (50%)")
	_clear_order(from)
	SR.set("last_fraction", 1.0)
	n1 = _sends().size()
	m._tap_node = -1
	_mouse(o, true)
	_move(o.lerp(p, 0.5))
	_move(p)
	_mouse(p, false)
	s = _sends()
	check(s.size() == n1 + 1 and is_equal_approx(float(s[-1]["units"]), 400.0), "C: quick release at the start value sends ALL (400)")
	_clear_order(from)
