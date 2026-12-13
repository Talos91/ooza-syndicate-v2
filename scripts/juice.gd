class_name Juice
extends Node
## J4 ANIMATION PASS, slice 1 (Daniele 2026-12-11: "we need to do a pass of animation enhancement for everything in game,
## small responsive animations for every part to make the game feel more alive"). Presentation only: it reads the Sim's
## replicated state (hordes, owners) and the `captured` signal (fired on the host by the Sim and on a guest by Net's
## snapshot diff), never writes the Sim, so a guest sees the same motion as the host. Every move is short (<= 250 ms) and
## never blocks input.
##   Juice.wire(b)   a key's press: down to 92 % in 60 ms, back with a small overshoot in 160 ms (about its centre)
##   Juice.punch(b)  the same squeeze in one go, for a tap answered by UiKit.acknowledge on a key that is not wired
##   capture(id)     the vat squashes and stretches as it changes hands (0.25 s), a burst of sparks in the new owner's colour
##   launch / arrive a line leaving a vat stretches it up (0.18 s); its head reaching a vat bumps it (0.2 s), then small gulps
##                   while the line pours in
##   Juice.reduced() reduced motion: the browser's prefers-reduced-motion, --reduce-motion, or display/reduce_motion in
##                   the settings file. The squashes stop (rings, flashes and counters stay, they carry information).

const PRESS_DOWN := 0.92
const PRESS_IN := 0.06
const PRESS_OUT := 0.16
const CAPTURE := {"amp": 0.16, "dur": 0.25}
const LAUNCH := {"amp": -0.07, "dur": 0.18}    # negative: stretch first (the vat pushes the line out)
const ARRIVE := {"amp": 0.10, "dur": 0.20}
const GULP := {"amp": 0.035, "dur": 0.16, "every": 0.45}
const LAUNCH_S := 3.0             # m: a line first seen this near its source is a launch (not a split or a rejoin)
const ARRIVE_S := 0.6             # m before its path's end: the head has reached the target

static var _reduced := -1


static func reduced() -> bool:
	if _reduced < 0:
		_reduced = 0
		if "--reduce-motion" in OS.get_cmdline_user_args():
			_reduced = 1
		else:
			var cf := ConfigFile.new()
			if cf.load("user://settings.cfg") == OK and bool(cf.get_value("display", "reduce_motion", false)):
				_reduced = 1
			elif OS.has_feature("web"):
				var v = JavaScriptBridge.eval("(window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches) ? 1 : 0", true)
				_reduced = 1 if int(v if v != null else 0) == 1 else 0
	return _reduced == 1


# ------------------------------------------------------------------ keys
static func wire(b: Control) -> void:
	## A key that answers its press with a squeeze. A key with its own press (meta "press_own", Life44.gold) is left alone.
	if b == null or b.has_meta("juice"):
		return
	b.set_meta("juice", true)
	if b is BaseButton:
		(b as BaseButton).button_down.connect(func(): _to(b, PRESS_DOWN, PRESS_IN, false))
		(b as BaseButton).button_up.connect(func(): _to(b, 1.0, PRESS_OUT, true))


static func punch(b: Control) -> void:
	## One squeeze (a tap answered by UiKit.acknowledge on a key that is not wired).
	if b == null or b.has_meta("juice") or b.has_meta("press_own") or reduced() or not b.is_inside_tree():
		return
	b.pivot_offset = b.size / 2.0
	b.scale = Vector2.ONE * PRESS_DOWN
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2.ONE, PRESS_OUT).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _to(b: Control, s: float, dur: float, spring: bool) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree() or b.has_meta("press_own"):
		return
	if reduced():
		b.scale = Vector2.ONE
		return
	if b is BaseButton and (b as BaseButton).disabled:
		return
	b.pivot_offset = b.size / 2.0
	if b.has_meta("juice_tw"):
		var old = b.get_meta("juice_tw")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	var tw := b.create_tween()
	var t := tw.tween_property(b, "scale", Vector2(s, s), dur)
	if spring:
		t.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		t.set_ease(Tween.EASE_OUT)
	b.set_meta("juice_tw", tw)


# ------------------------------------------------------------------ the world
var sim: Sim
var vis: Dictionary
var combat: CombatFx
var _pops := {}          # node id -> {"t", "amp", "dur"}: the running squash (a newer, bigger one replaces it)
var _wrote := {}         # node id -> [model, scale written, factor]: undo our factor if nobody reset the scale
var _lines := {}         # horde id -> {"arrived": bool, "gulp": s to the next gulp}
var pops_started := 0    # probes: squashes begun (capture / launch / arrive / gulp) since setup
var last_kind := ""


func setup(s: Sim, v: Dictionary, c: CombatFx) -> void:
	sim = s
	vis = v
	combat = c
	for h in sim.hordes:                              # lines already out (a reconnect, a shot): no launch for them
		_lines[h["id"]] = {"arrived": float(h.get("s", 0.0)) >= float(h.get("L", 0.0)) - ARRIVE_S, "gulp": GULP["every"]}


func capture(node_id: int, new_owner: String) -> void:
	## main._on_captured (host: the Sim; guest: Net's snapshot diff).
	if node_id < 0 or node_id >= sim.nodes.size() or sim.collapsed.get(node_id, false):
		return
	_pop(node_id, CAPTURE, "capture")
	if combat == null or new_owner == "":
		return
	var col: Color = Rules.seat_color(new_owner).lerp(Color.WHITE, 0.5) * 1.6   # whiter than the vat, still its seat's hue
	var top: Vector3 = _top_of(node_id)
	var n := 6 if Rules.low_detail else 12
	for i in range(n):
		var a := TAU * (float(i) + randf() * 0.5) / float(n)
		var dv := Vector3(cos(a), randf_range(0.7, 1.4), sin(a)).normalized()
		combat._spark(top, dv * randf_range(6.0, 10.0), col, randf_range(0.34, 0.48), randf_range(0.26, 0.38), 14.0)


func _top_of(id: int) -> Vector3:
	## The centre model's top (world AABB of its meshes), so the sparks fly out over the vat, not inside it.
	var pos: Vector3 = sim.nodes[id]["pos"]
	var model = vis.get(id, {}).get("vat_node")
	var y := pos.y + 2.4
	if model is Node3D and is_instance_valid(model):
		for mi in (model as Node3D).find_children("*", "MeshInstance3D", true, false):
			var g := mi as MeshInstance3D
			if g.visible and g.mesh != null:
				y = maxf(y, (g.global_transform * g.get_aabb()).end.y)
	return Vector3(pos.x, y + 0.3, pos.z)


func _pop(id: int, look: Dictionary, kind: String) -> void:
	if reduced():
		return
	var cur: Dictionary = _pops.get(id, {})
	if not cur.is_empty() and absf(float(cur["amp"])) * (1.0 - float(cur["t"]) / float(cur["dur"])) > absf(float(look["amp"])):
		return                                        # a bigger squash is still playing: keep it
	_pops[id] = {"t": 0.0, "amp": float(look["amp"]), "dur": float(look["dur"])}
	pops_started += 1
	last_kind = kind


func _lines_step(dt: float) -> void:
	var alive := {}
	for h in sim.hordes:
		var hid: int = h["id"]
		alive[hid] = true
		var s := float(h.get("s", 0.0))
		var L := float(h.get("L", 0.0))
		var route: Array = h.get("route", [])
		if not _lines.has(hid):
			_lines[hid] = {"arrived": false, "gulp": GULP["every"]}
			if s <= LAUNCH_S and not route.is_empty() and not h.get("decoy", false):
				_pop(int(route[0]), LAUNCH, "launch")
		var rec: Dictionary = _lines[hid]
		if L <= 0.0 or route.is_empty():
			continue
		var target := int(h.get("target", route[-1]))
		if not rec["arrived"] and s >= L - ARRIVE_S and float(h.get("units", 0.0)) > 0.0:
			rec["arrived"] = true
			rec["gulp"] = GULP["every"]
			_pop(target, ARRIVE, "arrive")
		elif rec["arrived"] and float(h.get("units", 0.0)) > 0.0:
			rec["gulp"] -= dt
			if rec["gulp"] <= 0.0:
				rec["gulp"] = GULP["every"]
				_pop(target, GULP, "gulp")
	for hid in _lines.keys():
		if not alive.has(hid):
			_lines.erase(hid)


func sync(dt: float) -> void:
	## main._process, after ForgePulse (Fx._construction, the tier-down and the forge pump set the centre model's scale
	## first each frame; this multiplies in).
	if sim == null:
		return
	_lines_step(dt)
	for id in _pops.keys():
		var p: Dictionary = _pops[id]
		if not p.get("hold", false):
			p["t"] += dt
		var entry: Dictionary = vis.get(id, {})
		var model = entry.get("vat_node")
		var u: float = float(p["t"]) / float(p["dur"])
		var f := Vector3.ONE
		if u < 1.0 and not (combat != null and combat.tiering(id)) and not sim.collapsed.get(id, false):
			var y: float = 1.0 - float(p["amp"]) * sin(TAU * 1.25 * u) * (1.0 - u) * (1.0 - u)   # squash, stretch, settle
			var xz: float = 1.0 + (1.0 - y) * 0.5          # about volume-keeping
			f = Vector3(xz, y, xz)
		if model is Node3D and is_instance_valid(model):
			var m := model as Node3D
			var w: Array = _wrote.get(id, [])
			var base: Vector3 = m.scale
			if not w.is_empty() and w[0] == m and m.scale.is_equal_approx(w[1]):
				base = m.scale / (w[2] as Vector3)      # nobody reset the scale since our last write: take ours out
			m.scale = base * f
			_wrote[id] = [m, m.scale, f]
		if u >= 1.0:
			_pops.erase(id)
			_wrote.erase(id)


# ------------------------------------------------------------------ frame strips (screenshot helper, never in play)
## --juice-strip [--juice-at=<s>]: at match time s (default 20) the game freezes (Engine.time_scale 0) and holds each
## slice-1 animation at fixed phases, one console line per frame: "juice-shot <name> <x> <y>" (x, y = the subject's
## screen point in viewport px); a harness screenshots each line, then "juice-done". Each frame holds JUICE_HOLD_MS.
const STRIP_PHASES := [0.0, 0.12, 0.25, 0.4, 0.6, 0.85]
const JUICE_HOLD_MS := 2200
var strip_on := false
var _strip_at := 20.0
var _strip: Array = []           # [name, callable] still to show
var _strip_next_ms := 0
var _strip_id := -1


func strip_setup() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--juice-strip":
			strip_on = true
		elif arg.begins_with("--juice-at="):
			_strip_at = float(arg.substr(11))


func strip_step(main: Node) -> void:
	if not strip_on:
		return
	if _strip.is_empty() and _strip_id < 0:
		if float(sim.time) < _strip_at:
			return
		_strip_id = _strip_node(main)
		if _strip_id < 0:
			print("juice-done (no node of yours on screen)")
			strip_on = false
			return
		Engine.time_scale = 0.0
		_strip_build(main)
		_strip_next_ms = Time.get_ticks_msec() + 600
		return
	if Time.get_ticks_msec() < _strip_next_ms:
		return
	if _strip.is_empty():
		print("juice-done")
		strip_on = false
		return
	var step: Array = _strip.pop_front()
	_strip_next_ms = 1 << 62                          # one step at a time: the awaits below span frames
	await (step[1] as Callable).call()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var cam: Camera3D = main.get("cam")
	var p: Vector3 = (sim.nodes[_strip_id]["pos"] as Vector3) + Vector3(0, 1.5, 0)
	var sp := cam.unproject_position(p) if cam else Vector2.ZERO
	print("juice-shot %s %d %d" % [step[0], int(sp.x), int(sp.y)])
	_strip_next_ms = Time.get_ticks_msec() + JUICE_HOLD_MS


func _strip_node(main: Node) -> int:
	## The human's node nearest the screen centre (vats first).
	var cam: Camera3D = main.get("cam")
	var me := str(main.get("HUMAN"))
	var best := -1
	var bd := INF
	var c := main.get_viewport().get_visible_rect().size / 2.0
	for n in sim.nodes:
		if str(n["owner"]) != me or sim.collapsed.get(n["id"], false) or not (vis.get(n["id"], {}).get("vat_node") is Node3D):
			continue
		var d: float = (cam.unproject_position(n["pos"]) - c).length() if cam else 0.0
		if d < bd:
			bd = d
			best = n["id"]
	return best


func _hold(id: int, look: Dictionary, u: float) -> void:
	_pops[id] = {"t": u * float(look["dur"]), "amp": float(look["amp"]), "dur": float(look["dur"]), "hold": true}


func _strip_build(main: Node) -> void:
	var id := _strip_id
	var fx = main.get("fx")
	var hud = main.get("hud")
	for kind in [["capture", CAPTURE], ["launch", LAUNCH], ["arrive", ARRIVE]]:
		for u in STRIP_PHASES:
			_strip.append(["%s_%02d" % [kind[0], int(u * 100)], _hold.bind(id, kind[1], u)])
	_strip.append(["capture_sparks", func():
		_pops.erase(id)
		capture(id, str(sim.nodes[id]["owner"]))      # the real thing, ~60 ms in (sparks out, the squash on)
		Engine.time_scale = 1.0
		await main.get_tree().create_timer(0.06, true, false, true).timeout
		Engine.time_scale = 0.0])
	_strip.append(["rest", func(): _pops.erase(id)])
	for u in STRIP_PHASES:                            # the selection ring landing on a tap
		_strip.append(["select_%02d" % int(u * 100), func(): main.set("selected", id); fx.selected = id; fx._sel_last = id; fx._sel_t = u * 0.16])
	_strip.append(["select_rest", func(): fx._sel_t = 1.0])
	var nav = _find_nav(hud)
	var key: Control = _find_key(hud)
	for u in STRIP_PHASES:                            # the quota tick + a top key's press (squeeze, then the spring back)
		_strip.append(["hud_%02d" % int(u * 100), func():
			main.set("selected", -1)
			if nav:
				nav.qpop[0] = 1.0 - u
				nav.qpop[1] = 0.0
				nav.queue_redraw()
			if key:
				key.pivot_offset = key.size / 2.0
				var k: float = PRESS_DOWN if u < 0.4 else lerpf(PRESS_DOWN, 1.0, (u - 0.4) / 0.6) + 0.04 * sin(PI * (u - 0.4) / 0.6)
				key.scale = Vector2(k, k)])
	_strip.append(["hud_rest", func():
		if nav:
			nav.qpop[0] = 0.0
			nav.queue_redraw()
		if key:
			key.scale = Vector2.ONE])


static func _find_nav(hud) -> Control:
	if hud == null:
		return null
	for c in (hud as Node).find_children("*", "Control", true, false):
		if c.get("qpop") != null:
			return c
	return null


static func _find_key(hud) -> Control:
	if hud == null:
		return null
	for c in (hud as Node).find_children("*", "Button", true, false):
		if (c as Node).has_meta("juice") and (c as Control).is_visible_in_tree():
			return c
	return null
