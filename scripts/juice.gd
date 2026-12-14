class_name Juice
extends Node
## J4 ANIMATION PASS, slice 1 (Daniele 2026-12-11: "we need to do a pass of animation enhancement for everything in game,
## small responsive animations for every part to make the game feel more alive"). Presentation only: it reads the Sim's
## replicated state (hordes, owners) and the `captured` signal (fired on the host by the Sim and on a guest by Net's
## snapshot diff), never writes the Sim, so a guest sees the same motion as the host. Every move is short (<= 250 ms) and
## never blocks input.
##   Juice.wire(b)   a key's press: down to 92 % in 60 ms, back with a small overshoot in 160 ms (about its centre)
##   Juice.punch(b)  the same squeeze in one go, for a tap answered by UiKit.acknowledge on a key that is not wired
##   capture(id)     the vat squashes and stretches as it changes hands (0.25 s; Fx keeps its seat-colour ring)
##   launch / arrive a line leaving a vat stretches it up (0.18 s); its head reaching a vat bumps it (0.2 s), then small gulps
##                   while the line pours in
## Slice 2 (0.31.10):
##   capture sparks  a burst over the vat in the new owner's seat colour (CombatFx's spark MultiMesh: it draws on Web - the
##                   slice-1 probe frame was stale, see the anim-pass-s2 report)
##   on_fx(ev)       build_done: an upgrade pops the model (1 -> 1.08 -> 1, 0.22 s), a new structure lands with a thunk
##                   (0.2 s); cannon: the laser tower squats into its shot (0.2 s)
##   hit waves       a vat in a fight: a small knock and a short white flash on the vat and on the line's front, 4 a second
##   enter_result()  the VICTORY / DEFEAT screen: the title drops in (1.3 -> 1), the rest staggers in, the rewards count up
##   (and, outside this file: Googatling recoil in CombatFx, the skill plates' touch-down squeeze in SkillDock, the status
##   line's slide-in in Hud12 / HudP1, the hex chips' pick tween in HexChip)
##   Juice.reduced() reduced motion: the browser's prefers-reduced-motion, --reduce-motion, or display/reduce_motion in
##                   the settings file. The squashes, sparks, hit flashes and entrances stop (rings and counters stay, they
##                   carry information).

const PRESS_DOWN := 0.92
const PRESS_IN := 0.06
const PRESS_OUT := 0.16
const CAPTURE := {"amp": 0.16, "dur": 0.25}
const LAUNCH := {"amp": -0.07, "dur": 0.18}    # negative: stretch first (the vat pushes the line out)
const ARRIVE := {"amp": 0.10, "dur": 0.20}
const GULP := {"amp": 0.035, "dur": 0.16, "every": 0.45}
const TIERUP := {"amp": 0.08, "dur": 0.22, "pop": true}   # an upgrade done: the whole model pops 1 -> 1.08 -> 1
const THUNK := {"amp": 0.12, "dur": 0.20}      # a new structure lands in its socket
const LASER := {"amp": 0.06, "dur": 0.20}      # a laser tower fires: it squats into the shot
const HIT := {"amp": 0.035, "dur": 0.12}       # a vat under attack: a small knock per hit wave
const HIT_EVERY := 0.25                        # s: hit waves at most 4 a second (knock + flashes)
const SPARKS := {"n": 14, "low": 7, "v": [10.0, 14.0], "up": [0.35, 0.9], "size": [0.75, 0.95], "life": [0.45, 0.6], "grav": 10.0,
		"flash": 1.1, "flash_life": 0.08, "r0": 0.6}
## anim-polish (12-14): slice 2's burst read as one flash at phone zoom - its 2.6 m flash (~43 pt) covered sparks that were still
## inside it at 80 ms. Now a small short flash, and faster, flatter, longer-lived sparks that start at its rim and fan out
## 4-6 m (~35-50 pt) as separate streaks; still gone in 0.6 s. --juice-sparks=s2 brings slice 2's back (probe baseline only).
const SPARKS_S2 := {"n": 12, "low": 6, "v": [5.0, 8.5], "up": [0.7, 1.4], "size": [0.55, 0.75], "life": [0.30, 0.42], "grav": 12.0,
		"flash": 2.6, "flash_life": 0.12, "r0": 0.0}
static var spark_look := SPARKS
const SPARK_READ_PT := 10.0       # anim-polish probe: a spark reads as one at phone zoom when its streak is >= 10 pt (and 5 pt wide)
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


# ------------------------------------------------------------------ screens
const ENTER_STAGGER := 0.04       # s between the result screen's pieces
const ENTER_MAX := 12             # pieces after this one come in together (the whole entrance <= ~0.65 s)
const COUNT_UP := 0.6             # s: a reward counts up from 0


static func enter_result(st: Control, title: Control, counters: Array) -> void:
	## VICTORY / DEFEAT (MatchScreens.result): the title drops in (scale 1.3 -> 1, 0.2 s), the other pieces fade in 40 ms
	## apart, each counter ([Kit45.Txt, format, value]) counts up in 0.6 s. Keys stay live throughout (only modulate moves).
	## The start state is set at once; the motion starts two frames later, so the long frame that builds the screen (Web)
	## does not swallow the 0.2 s drop.
	if st == null or not st.is_inside_tree() or reduced():
		return
	var pieces: Array = []
	for c in st.get_children():
		if not (c is CanvasItem) or c == title:
			continue
		pieces.append([c, (c as CanvasItem).modulate.a])
		(c as CanvasItem).modulate.a = 0.0
	if title:
		title.pivot_offset = Vector2.ZERO               # a left-set word grows from its top-left corner: the enlarged word never
		                                                # rises over the panel's top, so it stays off the HUD bar (anim-polish)
		title.scale = Vector2.ONE * 1.3
		title.modulate.a = 0.0
	for c in counters:
		var tx: Control = c[0]
		if tx != null and int(c[2]) > 0:
			tx.set("text", str(c[1]) % 0)
			tx.queue_redraw()
	entered += 1
	var tree := st.get_tree()
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(st) or not st.is_inside_tree():
		return
	var i := 0
	for pc in pieces:
		var ci = pc[0]
		if not is_instance_valid(ci):
			continue
		var tw := (ci as CanvasItem).create_tween()
		tw.tween_interval(ENTER_STAGGER * float(mini(i, ENTER_MAX)))
		tw.tween_property(ci, "modulate:a", float(pc[1]), 0.15)
		i += 1
	if title and is_instance_valid(title):
		var tt := title.create_tween().set_parallel(true)
		tt.tween_property(title, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tt.tween_property(title, "modulate:a", 1.0, 0.1)
	for c in counters:
		var tx: Control = c[0]
		var fmt: String = c[1]
		var to := int(c[2])
		if tx == null or not is_instance_valid(tx) or to <= 0:
			continue
		var tc := tx.create_tween()
		tc.tween_interval(ENTER_STAGGER * float(ENTER_MAX) * 0.5)
		tc.tween_method(func(v: float):
			if is_instance_valid(tx):
				tx.set("text", fmt % int(round(v)))
				tx.queue_redraw(), 0.0, float(to), COUNT_UP).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


static var entered := 0           # probes: result entrances played


# ------------------------------------------------------------------ the world
var sim: Sim
var vis: Dictionary
var combat: CombatFx
var _pops := {}          # node id -> {"t", "amp", "dur"}: the running squash (a newer, bigger one replaces it)
var _wrote := {}         # node id -> [model, scale written, factor]: undo our factor if nobody reset the scale
var _lines := {}         # horde id -> {"arrived": bool, "gulp": s to the next gulp}
var pops_started := 0    # probes: squashes begun (capture / launch / arrive / gulp) since setup
var sparks_made := 0     # probes: capture sparks spawned since setup
var flashes := 0         # probes: hit flashes since setup
var kinds := {}          # probes: squashes begun, by kind
var kick_max := 0.0      # probes: the biggest Googatling recoil seen (m)
var _probe_at := -1.0    # --juice-probe=<s>: print the counters at that match time, then quit (headless checks)
var _tier := {}          # node id -> tier last frame (a build_done that raised it is an upgrade: the pop)
var _hit_t := {}         # node id -> s to the next hit wave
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
	capture_sparks(node_id, new_owner)


func capture_sparks(node_id: int, new_owner: String) -> int:
	## A burst of sparks in the new owner's seat colour over the vat (CombatFx's spark MultiMesh). Returns how many.
	if combat == null or new_owner == "" or reduced():
		return 0
	var col: Color = Rules.seat_color(new_owner).lerp(Color.WHITE, 0.5) * 1.6   # whiter than the vat, still its seat's hue
	var top: Vector3 = _top_of(node_id)
	_burst_top = top
	var sk: Dictionary = spark_look
	var n: int = sk["low"] if Rules.low_detail else sk["n"]
	for i in range(n):
		var a := TAU * (float(i) + randf() * 0.5) / float(n)
		var dv := Vector3(cos(a), randf_range(sk["up"][0], sk["up"][1]), sin(a)).normalized()
		combat._spark(top + dv * float(sk["r0"]), dv * randf_range(sk["v"][0], sk["v"][1]), col, randf_range(sk["size"][0], sk["size"][1]),
				randf_range(sk["life"][0], sk["life"][1]), sk["grav"])
	combat._spark(top, Vector3.ZERO, Rules.seat_color(new_owner).lerp(Color.WHITE, 0.35) * 1.4, sk["flash"], sk["flash_life"], 0.0)
	sparks_made += n
	return n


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


func on_fx(ev: Dictionary) -> void:
	## main's sim.fx_events loop (the host's events; a guest gets the same list through Net.push_effects).
	var id := int(ev.get("node", -1))
	if id < 0 or id >= sim.nodes.size() or sim.collapsed.get(id, false):
		return
	match str(ev.get("type", "")):
		"build_done":
			var up: bool = _tier.has(id) and int(sim.nodes[id].get("tier", 0)) > int(_tier[id])
			_pop(id, TIERUP if up else THUNK, "tierup" if up else "thunk")
		"cannon":
			_pop(id, LASER, "laser")


func _hits_step(dt: float) -> void:
	## A vat in a fight (CombatFx's contest, only drawn where the viewer can see it): every HIT_EVERY s a small knock, a short
	## white flash on the vat and one on the front of the line at its door.
	if combat == null or reduced():
		return
	for id in combat._fights:
		var f: Dictionary = combat._fights[id]
		if int(f["frame"]) != combat._frame or sim.collapsed.get(id, false):
			_hit_t.erase(id)
			continue
		var t: float = float(_hit_t.get(id, 0.0)) - dt
		if t <= 0.0:
			t = HIT_EVERY
			_pop(id, HIT, "hit")
			var pos: Vector3 = sim.nodes[id]["pos"]
			var mid := Vector3(pos.x, lerpf(pos.y, _top_of(id).y, 0.55), pos.z)
			combat._spark(mid, Vector3.ZERO, Color(1.0, 1.0, 1.0) * 0.5, 2.2, 0.07, 0.0)     # the vat body lifts to white
			combat._spark(f["spot"], Vector3.ZERO, Color(1.0, 1.0, 1.0) * 0.9, 1.1, 0.06, 0.0)   # the front body
			flashes += 1
		_hit_t[id] = t


func _pop(id: int, look: Dictionary, kind: String) -> void:
	if reduced():
		return
	var cur: Dictionary = _pops.get(id, {})
	if not cur.is_empty() and absf(float(cur["amp"])) * (1.0 - float(cur["t"]) / float(cur["dur"])) > absf(float(look["amp"])):
		return                                        # a bigger squash is still playing: keep it
	_pops[id] = {"t": 0.0, "amp": float(look["amp"]), "dur": float(look["dur"]), "pop": bool(look.get("pop", false))}
	pops_started += 1
	last_kind = kind
	kinds[kind] = int(kinds.get(kind, 0)) + 1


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
	_hits_step(dt)
	for id in _pops.keys():
		var p: Dictionary = _pops[id]
		if not p.get("hold", false):
			p["t"] += dt
		var entry: Dictionary = vis.get(id, {})
		var model = entry.get("vat_node")
		var u: float = float(p["t"]) / float(p["dur"])
		var f := Vector3.ONE
		if u < 1.0 and not (combat != null and combat.tiering(id)) and not sim.collapsed.get(id, false):
			if p.get("pop", false):                      # a pop: the whole model swells and settles
				f = Vector3.ONE * (1.0 + float(p["amp"]) * sin(PI * minf(1.0, u * 1.6)) * (1.0 - u * 0.4))
			else:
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
	for n in sim.nodes:                               # remembered for the next frame's build_done (upgrade or new)
		_tier[n["id"]] = int(n.get("tier", 0))
	if combat != null:
		for g in combat._guns.values():
			kick_max = maxf(kick_max, float(g.get("kick", 0.0)))
	if _probe_at >= 0.0 and (float(sim.time) >= _probe_at or sim.over):
		print("juice-probe t=%.1f pops=%d kinds=%s sparks=%d flashes=%d kick_max=%.3f guns=%d reduced=%s" % [float(sim.time),
				pops_started, str(kinds), sparks_made, flashes, kick_max, combat._guns.size() if combat else -1, str(reduced())])
		_probe_at = -1.0
		get_tree().quit()


# ------------------------------------------------------------------ frame strips (screenshot helper, never in play)
## --juice-strip [--juice-at=<s>]: at match time s (default 20) the game freezes (Engine.time_scale 0) and holds each
## slice-1 animation at fixed phases, one console line per frame: "juice-shot <name> <x> <y>" (x, y = the subject's
## screen point in viewport px); a harness screenshots each line, then "juice-done". Each frame holds JUICE_HOLD_MS.
## Slice 2 adds the spark probe, its squashes, the status slide and a held skill plate. --juice-probe=<s>: the effect
## counters printed at that match time, then quit (headless checks).
const STRIP_PHASES := [0.0, 0.12, 0.25, 0.4, 0.6, 0.85]
const JUICE_HOLD_MS := 2200
var strip_on := false
var _strip_at := 20.0
var _strip: Array = []           # [name, callable] still to show
var _strip_next_ms := 0
var _strip_id := -1
var _burst_top := Vector3.ZERO  # the last capture burst's centre (spark_report)
var _strip_only: Array = []      # --juice-only=a,b: only the strip frames whose names start with one of these (shorter runs)


func strip_setup() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--juice-strip":
			strip_on = true
		elif arg == "--juice-sparks=s2":
			spark_look = SPARKS_S2
		elif arg.begins_with("--juice-only="):
			_strip_only = Array(arg.substr(13).split(",", false))
		elif arg.begins_with("--juice-at="):
			_strip_at = float(arg.substr(11))
		elif arg.begins_with("--juice-probe="):
			_probe_at = float(arg.substr(14))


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
		if not _strip_only.is_empty():
			_strip = _strip.filter(func(stp): return _strip_only.any(func(pf): return str(stp[0]).begins_with(str(pf))))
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
	_pops[id] = {"t": u * float(look["dur"]), "amp": float(look["amp"]), "dur": float(look["dur"]), "hold": true,
			"pop": bool(look.get("pop", false))}


func _strip_build(main: Node) -> void:
	var id := _strip_id
	var fx = main.get("fx")
	var hud = main.get("hud")
	for kind in [["capture", CAPTURE], ["launch", LAUNCH], ["arrive", ARRIVE]]:
		for u in STRIP_PHASES:
			_strip.append(["%s_%02d" % [kind[0], int(u * 100)], _hold.bind(id, kind[1], u)])
	_strip.append(["rest", func(): _pops.erase(id)])
	# SPARK PROBE (slice 2): do CombatFx's MultiMesh sparks draw on Web? A held set of big still glows (against "rest"),
	# then the real capture burst run 80 ms of real time and frozen (against the same frame with its sparks taken out).
	_strip.append(["spark_mm", func():
		combat._sp_n = 0
		var top := _top_of(id)
		for i in range(8):
			var a := TAU * float(i) / 8.0
			combat._spark(top + Vector3(cos(a), 0.0, sin(a)) * 1.6, Vector3.ZERO, Color(1.0, 0.85, 0.4) * 1.6, 1.2, 1e6, 0.0)
		combat._update_sparks(0.0)])
	_strip.append(["spark_off", func():
		combat._sp_n = 0
		combat._update_sparks(0.0)])
	_strip.append(["spark_burst", func():
		capture_sparks(id, str(sim.nodes[id]["owner"]))
		Engine.time_scale = 1.0
		await main.get_tree().create_timer(0.08, true, false, true).timeout
		Engine.time_scale = 0.0
		print("juice-sparks alive=%d visible=%d" % [combat._sp_n, combat._mm.visible_instance_count])
		spark_report(main, "t080")])
	_strip.append(["spark_burst_off", func():      # the same frozen world, the burst's sparks taken out: its baseline
		combat._sp_n = 0
		combat._update_sparks(0.0)])
	for ms in [150, 300, 450]:                        # anim-polish: the burst later in its life (is it still sparks, not a glow?)
		_strip.append(["spark_t%03d" % ms, func():
			combat._sp_n = 0
			capture_sparks(id, str(sim.nodes[id]["owner"]))
			Engine.time_scale = 1.0
			await main.get_tree().create_timer(ms / 1000.0, true, false, true).timeout
			Engine.time_scale = 0.0
			spark_report(main, "t%03d" % ms)])
		_strip.append(["spark_t%03d_off" % ms, func():
			combat._sp_n = 0
			combat._update_sparks(0.0)])
	for k in [["tierup", TIERUP], ["thunk", THUNK], ["laser", LASER], ["hit", HIT]]:   # slice 2's squashes, held
		for u in [0.25, 0.5]:
			_strip.append(["%s_%02d" % [k[0], int(u * 100)], _hold.bind(id, k[1], u)])
	_strip.append(["rest2", func(): _pops.erase(id)])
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
	for u in [0.25, 0.5, 0.75]:                       # slice 2: the status line sliding in (CATCH-UP forced), a skill plate held down
		_strip.append(["status_%02d" % int(u * 100), func():
			hud.set("p1_force_status", "catchup")
			if nav:
				nav._st_kind = "E21_upgrade"
				nav.spop = 1.0 - u
				nav.queue_redraw()])
	_strip.append(["plate_down", func():
		if nav:
			nav.spop = 0.0
			nav.queue_redraw()
		var dock = hud.get("dock") if hud else null
		if dock and not dock.slots.is_empty():
			dock.slots[0].squeeze = 1.0])
	_strip.append(["status_rest", func():
		var dock = hud.get("dock") if hud else null
		if dock and not dock.slots.is_empty():
			dock.slots[0].squeeze = 0.0])


func spark_report(main: Node, tag: String) -> Dictionary:
	## anim-polish probe: each live spark's drawn size on screen in pt (spark.gdshader: a quad 2 x len long, 2 x size wide,
	## len = size + speed across the view x its stretch; size shrinks to 45 % and alpha fades over its life), and how many
	## read as sparks: >= SPARK_READ_PT long, >= SPARK_READ_PT / 2 wide, alpha >= 0.5, out past the flash's radius. One line.
	var cam: Camera3D = main.get("cam")
	if cam == null or combat == null:
		return {}
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	var ppt := UiKit.pt_per_px(vp)
	var right := cam.global_transform.basis.x
	var to_cam := cam.global_transform.basis.z
	var lens: Array = []
	var wides: Array = []
	var read := 0
	var still := 0
	for i in range(combat._sp_n):
		var k: float = combat._sp_life[i] / maxf(combat._sp_max[i], 0.001)
		var v: Vector3 = combat._sp_vel[i]
		var across := (v - v.dot(to_cam) * to_cam).length()
		if across < 0.05:
			still += 1                                    # the flash
			continue
		var size: float = combat._sp_size[i] * (0.45 + 0.55 * k)
		var a := minf(1.0, k * 3.0) * (0.35 + 0.65 * k)
		var p: Vector3 = combat._sp_pos[i]
		var c := cam.unproject_position(p)
		var px_m := (cam.unproject_position(p + right) - c).length()   # screen px per metre at the spark
		var ln := 2.0 * (size + across * 0.05) * px_m * ppt
		var wd := 2.0 * size * px_m * ppt
		var out := (c - cam.unproject_position(_burst_top)).length() * ppt > float(spark_look["flash"]) * px_m * ppt
		lens.append(ln)
		wides.append(wd)
		if ln >= SPARK_READ_PT and wd >= SPARK_READ_PT / 2.0 and a >= 0.5 and out:
			read += 1
	lens.sort()
	wides.sort()
	var med := func(a: Array) -> float: return float(a[a.size() / 2]) if not a.is_empty() else 0.0
	var r := {"tag": tag, "sparks": lens.size(), "read": read, "flash": still, "len_med": med.call(lens), "wide_med": med.call(wides)}
	print("juice-spark-pt %s sparks=%d read=%d flash=%d len_med=%.1f len_min=%.1f wide_med=%.1f" % [tag, lens.size(), read, still,
			r["len_med"], lens[0] if not lens.is_empty() else 0.0, r["wide_med"]])
	return r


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
