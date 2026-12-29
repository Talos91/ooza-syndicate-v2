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
## Slice 3 (world motion polish):
##   relay settle    a relay's moved decks overshoot and settle when the move ends (Fx._relay_settle; SETTLE_M at the deck tip)
##   relay press     the relay's 3D button squeezes on the owner's tap (relay_press) and pops when its cooldown ends (Fx)
##   ready tick      the cooldown arc round an owned relay pops and a ring goes out the moment it can fire again (Fx)
##   colour sweep    a capture wipes the new owner's seat colour round the platform rim (0.25 s), then fades (sweep)
##   clock pulse     the last 10 s before LAST STAND / VERY LAST STAND / the end: the clock digits pulse once a second
##                   (clock_pulse, drawn by HudP1.draw_bar)
##   (monster hub launch / kick crouch: not built - the monster hub is not buildable in 3.0 BRAWL, Rules.NODE_BUILDS)
## Slice 4 (menus):
##   enter_page()    a NEW menu page fades in and rises 6 pt (0.12 s); a redraw of the same page (a stepper tap, a tab) does not
##   enter_sheet()   a sheet / modal: the dim fades in (0.15 s) and the sheet rises 10 pt; a redraw of the same sheet does not
##   value_tick()    a stepper value or the picked option key that changed: +10 % and toward white, back in 0.25 s
##   (launch card slide: not built - the card has 2 frames before the scene reload freezes the screen, see OPEN-QUESTIONS)
## Slice 5 (idle life): owned vats breathe, a new line's head hops out of the door, a docking retract puffs dust at its gate,
##   a finished forge throws embers (section "slice 5" below).
##   Juice.reduced() reduced motion: the browser's prefers-reduced-motion, --reduce-motion, or display/reduce_motion in
##                   the settings file. The squashes, sparks, hit flashes and entrances stop (rings and counters stay, they
##                   carry information).

const PRESS_DOWN := 0.92
const PRESS_IN := 0.06
const PRESS_OUT := 0.16
const CAPTURE := {"amp": 0.16, "dur": 0.25}
const THUMP := {"amp": 0.2, "dur": 0.34}      # CAPTURE (2026-12-28): the new goo hits the lids
const THUMP_AT := 0.52                         # s after the capture (Scenery.FLIP: drained, then shot up)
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
# slice 3
const SETTLE_M := 1.0             # m: a moved deck's tip overshoots this far, then settles (INVENTORY said 2 % of the move: that is
                                  # 0.1-0.3 m, under 2 pt at phone zoom; 0.6 m (3-5 pt) did not read; 1.0 m = 6-8 pt - OPEN-QUESTIONS)
const SETTLE_DUR := 0.22          # s
const READY_POP := {"amp": 0.18, "dur": 0.28}       # the cooldown arc swells 18 % and settles when the relay is ready again
const BTN_PRESS := {"down": 0.84, "in": 0.06, "dur": 0.22}   # the relay button squeezes to 84 % in 60 ms, springs back
const BTN_POP := {"amp": 0.16, "dur": 0.26}         # the relay button pops when the relay is ready again
const SWEEP := {"dur": 0.25, "fade": 0.18, "r0": -0.15, "r1": 0.55, "y": 0.35}   # the capture colour wipe (rim radius + r0..r1)
const CLOCK_LAST := 10.0          # s before a stage change: the clock pulses once a second
const CLOCK_PULSE := {"amp": 0.14, "dur": 0.35}     # +14 % size and toward gold, falling off in 0.35 s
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
var _thumps := {}        # node id -> {"t": s left, "owner"}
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
	sweep(node_id, new_owner)
	_thumps[node_id] = {"t": THUMP_AT, "owner": new_owner}      # (taken again meanwhile: it starts over)


func _thumps_step(dt: float) -> void:
	## The heavy end of a capture: the machine squats, sparks in the new colour, dust all round the platform.
	for id in _thumps.keys():
		_thumps[id]["t"] -= dt
		if float(_thumps[id]["t"]) > 0.0:
			continue
		var who: String = _thumps[id]["owner"]
		_thumps.erase(id)
		if sim.collapsed.get(id, false) or str(sim.nodes[id]["owner"]) != who:
			continue
		_pop(id, THUMP, "thump")
		capture_sparks(id, who)
		if combat == null or reduced() or not _seen_by_viewer(id):
			continue
		var c: Vector3 = sim.nodes[id]["pos"]
		var n := 12 if Rules.low_detail else 22
		for k in range(n):
			var a := TAU * (k + randf() * 0.6) / n
			var o := Vector3(cos(a), 0.0, sin(a))
			combat._spark(c + o * (Rules.R - 0.6) + Vector3(0, 0.35, 0), (o + Vector3.UP * randf_range(0.15, 0.4)) * randf_range(2.2, 3.6),
					DUST["col"], randf_range(1.0, 1.5), randf_range(0.35, 0.5), DUST["grav"])


func capture_sparks(node_id: int, new_owner: String) -> int:
	## A burst of sparks in the new owner's seat colour over the vat (CombatFx's spark MultiMesh). Returns how many.
	if combat == null or new_owner == "" or reduced():
		return 0
	var col: Color = Rules.seat_color(new_owner).lerp(Color.WHITE, 0.5) * 1.6   # whiter than the vat, still its seat's hue
	var wave: bool = sim.nodes[node_id]["attachment"] == "forge"      # a juicer: its wave follows, so no white over it (Daniele 2026-12-29)
	if wave:
		col = Rules.seat_color(new_owner) * 0.8
	var top: Vector3 = _top_of(node_id)
	_burst_top = top
	var sk: Dictionary = spark_look
	var n: int = sk["low"] if Rules.low_detail else sk["n"]
	for i in range(n):
		var a := TAU * (float(i) + randf() * 0.5) / float(n)
		var dv := Vector3(cos(a), randf_range(sk["up"][0], sk["up"][1]), sin(a)).normalized()
		combat._spark(top + dv * float(sk["r0"]), dv * randf_range(sk["v"][0], sk["v"][1]), col, randf_range(sk["size"][0], sk["size"][1]),
				randf_range(sk["life"][0], sk["life"][1]), sk["grav"])
	if not wave:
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
	_thumps_step(dt)
	_btns_step(dt)
	_sweeps_step(dt)
	_embers_step(dt)
	var breath := _breathers()                        # slice 5: owned vats breathe (node id -> factor)
	var ids := {}
	for id in _pops:
		ids[id] = true
	for id in breath:
		ids[id] = true
	for id in _wrote:                                 # a node that stopped (a pop ended, a vat lost): one last write takes ours out
		ids[id] = true
	for id in ids:
		var f := Vector3.ONE
		var done := true
		if _pops.has(id):
			var p: Dictionary = _pops[id]
			if not p.get("hold", false):
				p["t"] += dt
			var u: float = float(p["t"]) / float(p["dur"])
			if u < 1.0 and not (combat != null and combat.tiering(id)) and not sim.collapsed.get(id, false):
				done = false
				if p.get("pop", false):                      # a pop: the whole model swells and settles
					f = Vector3.ONE * (1.0 + float(p["amp"]) * sin(PI * minf(1.0, u * 1.6)) * (1.0 - u * 0.4))
				else:
					var y: float = 1.0 - float(p["amp"]) * sin(TAU * 1.25 * u) * (1.0 - u) * (1.0 - u)   # squash, stretch, settle
					var xz: float = 1.0 + (1.0 - y) * 0.5          # about volume-keeping
					f = Vector3(xz, y, xz)
			if u >= 1.0:
				_pops.erase(id)
		if breath.has(id) and not (combat != null and combat.tiering(id)):
			f *= breath[id] as Vector3
			done = false
		var model = vis.get(id, {}).get("vat_node")
		if model is Node3D and is_instance_valid(model):
			var m := model as Node3D
			var w: Array = _wrote.get(id, [])
			var base: Vector3 = m.scale
			if not w.is_empty() and w[0] == m and m.scale.is_equal_approx(w[1]):
				base = m.scale / (w[2] as Vector3)      # nobody reset the scale since our last write: take ours out
			m.scale = base * f
			if done:
				_wrote.erase(id)
			else:
				_wrote[id] = [m, m.scale, f]
		else:
			_wrote.erase(id)
	for n in sim.nodes:                               # remembered for the next frame's build_done (upgrade or new)
		_tier[n["id"]] = int(n.get("tier", 0))
	if combat != null:
		for g in combat._guns.values():
			kick_max = maxf(kick_max, float(g.get("kick", 0.0)))
	if _probe_at >= 0.0 and (float(sim.time) >= _probe_at or sim.over):
		print("juice-probe t=%.1f pops=%d kinds=%s sparks=%d flashes=%d kick_max=%.3f guns=%d reduced=%s" % [float(sim.time),
				pops_started, str(kinds), sparks_made, flashes, kick_max, combat._guns.size() if combat else -1, str(reduced())])
		print("juice-probe-s3 sweeps=%d settles=%d ticks=%d btn_presses=%d btn_pops=%d" % [sweeps_made, settles, ticks, btn_presses, btn_pops])
		print("juice-probe-s5 breathing=%d breathe_max=%d hops=%d puffs=%d embers=%d reduced=%s" % [breathing, breathe_max, hops, puffs,
				embers_made, str(reduced())])
		_probe_at = -1.0
		get_tree().quit()


# ------------------------------------------------------------------ slice 5: idle life
# Subtle loops that never carry information and never block input. Owned vats breathe (BREATHE: a slow volume-keeping swell,
# desynced per node by its id; neutral vats and the other structures stay still); the first bodies of a new line hop out of
# the door (UnitView, HEAD_HOP, stateless from the replicated head); a retract that docks puffs dust at the gate (Fx ->
# dock_puff); a finished forge throws a few embers (forge top, EMBERS). All on the view of replicated state (owner,
# attachment, hordes, the relay's state), so a guest sees the same; fog hides the embers and puffs of a rival's hidden node.
# Reduced motion: all off (a breathing vat writes its scale back to rest).
const BREATHE := {"amp": 0.025, "period": 3.2}       # +-2.5 % height (xz the other way, half), one breath in 3.2 s
const HEAD_HOP := {"n": 3, "m": 0.7, "run": 1.8}     # the first 3 bodies hop 0.7 m (~4 pt at phone zoom) over their first 1.8 m out
const DUST := {"n": 10, "size": [1.0, 1.4], "v": [1.4, 2.4], "up": [0.25, 0.6], "life": [0.38, 0.52], "grav": -0.6,
		"col": Color(0.8, 0.66, 0.5) * 0.7}          # a tan dust puff (additive sparks: 0.55 grey vanished on the slate, 1.15 read as a white ball)
const EMBERS := {"every": 0.28, "size": [0.6, 0.8], "rise": [1.6, 2.6], "drift": 0.5, "life": [0.6, 0.9], "grav": 1.2,
		"col": Color(1.0, 0.5, 0.12) * 2.2}         # ForgePulse.FORGE_HOT, brighter
var breathing := 0       # probes: vats breathing this frame (and the most at once)
var breathe_max := 0
static var hops := 0     # probes: new lines whose head hopped (UnitView)
var puffs := 0           # probes: dock puffs
var embers_made := 0     # probes: forge embers thrown
var breathe_hold := -1.0 # strip: every breathing vat held at this phase of its breath (0..1), -1 = live
var _ember_t := {}       # forge node id -> s to its next ember


func _breathers() -> Dictionary:
	var out := {}
	breathing = 0
	if reduced():
		return out
	var period: float = BREATHE["period"]
	for n in sim.nodes:
		var id: int = n["id"]
		if str(n["owner"]) == "" or str(n["relay"]) != "" or str(n.get("structure", "vat")) != "vat" or str(n["build_kind"]) != "" \
				or sim.collapsed.get(id, false):
			continue
		var ph := fmod(float(id) * 0.618, 1.0)
		var u := breathe_hold if breathe_hold >= 0.0 else fmod(float(sim.time) / period + ph, 1.0)
		var y := 1.0 + float(BREATHE["amp"]) * sin(TAU * u)
		out[id] = Vector3(1.0 - (y - 1.0) * 0.5, y, 1.0 - (y - 1.0) * 0.5)
		breathing += 1
	breathe_max = maxi(breathe_max, breathing)
	return out


func _seen_by_viewer(id: int) -> bool:
	return combat != null and not sim.node_hidden(id, combat.viewer)


func dock_puff(relay_id: int, closing: Array) -> int:
	## Fx._relay_finish, a retract that docked its decks: a dust puff at each docked deck's gate. Returns the dust made.
	if combat == null or reduced() or relay_id < 0 or relay_id >= sim.nodes.size() or not _seen_by_viewer(relay_id):
		return 0
	var c: Vector3 = sim.nodes[relay_id]["pos"]
	var made := 0
	var n: int = int(DUST["n"]) >> (1 if Rules.low_detail else 0)
	for i in closing:
		i = int(i)
		var far: Vector3 = sim.nodes[sim._other_end(i, relay_id)]["pos"]
		var out := Vector3(far.x - c.x, 0.0, far.z - c.z).normalized()
		var gate: Vector3 = sim.exit_of(i, relay_id) if sim.v3 else c + out * Rules.R
		gate.y = c.y + 0.4
		var side := out.cross(Vector3.UP)
		for k in range(n):
			var a := lerpf(-1.2, 1.2, (float(k) + randf()) / float(n))     # a fan facing out of the gate
			var dv := (out * cos(a) + side * sin(a)) + Vector3.UP * randf_range(DUST["up"][0], DUST["up"][1])
			combat._spark(gate + side * randf_range(-0.6, 0.6), dv.normalized() * randf_range(DUST["v"][0], DUST["v"][1]),
					DUST["col"], randf_range(DUST["size"][0], DUST["size"][1]), randf_range(DUST["life"][0], DUST["life"][1]),
					DUST["grav"])
			made += 1
	if made > 0:
		puffs += 1
	return made


func _embers_step(dt: float) -> void:
	## A finished forge (attachment "forge", owned, not building) throws one ember every EMBERS.every s from its top.
	if combat == null or reduced():
		_ember_t.clear()
		return
	var every: float = float(EMBERS["every"]) * (2.0 if Rules.low_detail else 1.0)
	for n in sim.nodes:
		var id: int = n["id"]
		if str(n["attachment"]) != "forge" or str(n["owner"]) == "" or str(n["build_kind"]) != "" or sim.collapsed.get(id, false):
			_ember_t.erase(id)
			continue
		var t: float = float(_ember_t.get(id, randf() * every)) - dt
		if t <= 0.0:
			t += every
			if _seen_by_viewer(id):
				ember(id)
		_ember_t[id] = t


func ember(id: int) -> void:
	var top := _top_of(id) - Vector3(0, 0.5, 0)
	var bowl := Family.bowl()                        # the family's juicer: out of its bowl, which stands in front of the platform's middle
	var vn = vis.get(id, {}).get("vat_node")
	if not bowl.is_empty() and Family.is_juicer(vn):
		top = Slots3.art(vn).global_transform * Vector3(bowl[0], float(bowl[4]) - 0.3, bowl[2])
	var a := randf() * TAU
	var drift: float = EMBERS["drift"]
	var out := randf_range(0.1, 0.7) if not LowStructures.engine() else randf_range(1.0, 2.1)      # a jet engine: between the blades, not on its cone
	combat._spark(top + Vector3(cos(a), 0.0, sin(a)) * out,
			Vector3(randf_range(-drift, drift), randf_range(EMBERS["rise"][0], EMBERS["rise"][1]), randf_range(-drift, drift)),
			EMBERS["col"], randf_range(EMBERS["size"][0], EMBERS["size"][1]), randf_range(EMBERS["life"][0], EMBERS["life"][1]),
			EMBERS["grav"])
	embers_made += 1


# ------------------------------------------------------------------ slice 3: world motion polish
var _sweeps := {}        # node id -> {"t", "mi": MeshInstance3D, "mesh", "mat", "hold"}: the capture colour wipe
var _btns := {}          # relay id -> {"t", "kind" ("press" / "pop"), "base": Vector3, "node"}: the relay button's squeeze / pop
var sweeps_made := 0     # probes
var btn_presses := 0     # probes
var btn_pops := 0        # probes
var ticks := 0           # probes: relay ready ticks (counted by Fx through ready_tick)
var settles := 0         # probes: relay settles begun (Fx)


static func settle_k(u: float) -> float:
	## The settle's offset (1 = SETTLE_M past the rest place) at u in 0..1: out, back a little past, home.
	if u <= 0.0 or u >= 1.0:
		return 0.0
	return sin(TAU * 1.25 * u) * (1.0 - u) * (1.0 - u) / 0.66


static func pop_k(u: float) -> float:
	## A swell that settles (1 at its peak): the ready tick's arc and the relay button's pop.
	if u <= 0.0 or u >= 1.0:
		return 0.0
	return sin(PI * minf(1.0, u * 1.6)) * (1.0 - u * 0.4) / 0.95


static func clock_pulse(sim) -> float:
	## 0..1: the clock's pulse now. In the last CLOCK_LAST s before LAST STAND (when it runs), VERY LAST STAND and the end,
	## each new second starts a pulse that falls off over CLOCK_PULSE.dur. 0 under reduced motion and once the match is over.
	if sim == null or sim.over or reduced():
		return 0.0
	var t: float = float(sim.time)
	var stages: Array = [Rules.VERY_LAST_STAND_TIME, float(sim._hard_end())]
	if Rules.last_stand:
		stages.append(Rules.LAST_STAND_TIME)
	for T in stages:
		if t >= float(T) - CLOCK_LAST and t < float(T):
			var f: float = t - floorf(t)
			return maxf(0.0, 1.0 - f / float(CLOCK_PULSE["dur"]))
	return 0.0


func relay_press(id: int) -> void:
	## main: the owner's tap lands on a relay (its button disc or its platform): the 3D button squeezes and springs back.
	_btn(id, "press")
	btn_presses += 1


func ready_tick(id: int) -> void:
	## Fx: an owned relay's cooldown just ran out: the button pops (Fx pops the arc and sends the ring).
	_btn(id, "pop")
	btn_pops += 1
	ticks += 1


func _btn(id: int, kind: String) -> void:
	if reduced() or not vis.has(id):
		return
	var b = vis[id].get("relay_button")
	if not b is Dictionary or not (b.get("node") is Node3D) or not is_instance_valid(b["node"]):
		return
	var node: Node3D = b["node"]
	var base: Vector3 = _btns[id]["base"] if _btns.has(id) else node.scale
	_btns[id] = {"t": 0.0, "kind": kind, "base": base, "node": node}


func _btns_step(dt: float) -> void:
	for id in _btns.keys():
		var r: Dictionary = _btns[id]
		var node = r["node"]
		if not is_instance_valid(node) or sim.collapsed.get(id, false):
			_btns.erase(id)
			continue
		if not r.get("hold", false):
			r["t"] += dt
		var f := 1.0
		if r["kind"] == "press":
			var t: float = r["t"]
			var tin: float = BTN_PRESS["in"]
			var tout: float = float(BTN_PRESS["dur"]) - tin
			if t < tin:
				f = lerpf(1.0, BTN_PRESS["down"], t / tin)
			elif t < tin + tout:
				var u := (t - tin) / tout
				f = lerpf(BTN_PRESS["down"], 1.0, ease(u, 0.4)) + 0.05 * sin(PI * u)   # back with a small overshoot
			var done: bool = t >= tin + tout
			(node as Node3D).scale = (r["base"] as Vector3) * (1.0 if done else f)
			if done:
				_btns.erase(id)
		else:
			var u: float = float(r["t"]) / float(BTN_POP["dur"])
			f = 1.0 + float(BTN_POP["amp"]) * pop_k(u)
			(node as Node3D).scale = (r["base"] as Vector3) * (1.0 if u >= 1.0 else f)
			if u >= 1.0:
				_btns.erase(id)


func sweep(node_id: int, owner: String) -> void:
	## A capture: the new owner's seat colour wipes round the platform rim in SWEEP.dur, then fades in SWEEP.fade.
	if reduced() or owner == "" or node_id < 0 or node_id >= sim.nodes.size():
		return
	if _sweeps.has(node_id):
		(_sweeps[node_id]["mi"] as Node).queue_free()
	var mi := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	var col: Color = Rules.seat_color(owner).lerp(Color.WHITE, 0.25)
	mat.albedo_color = Color(col.r, col.g, col.b, 1.0)
	mi.material_override = mat
	mi.position = (sim.nodes[node_id]["pos"] as Vector3) + Vector3(0, float(SWEEP["y"]), 0)
	add_child(mi)
	_sweeps[node_id] = {"t": 0.0, "mi": mi, "mesh": mesh, "mat": mat, "col": col}
	sweeps_made += 1
	_sweep_draw(node_id)


func _sweep_draw(id: int) -> void:
	var r: Dictionary = _sweeps[id]
	var t: float = r["t"]
	var frac := clampf(t / float(SWEEP["dur"]), 0.0, 1.0)
	var a := 1.0 if t <= float(SWEEP["dur"]) else maxf(0.0, 1.0 - (t - float(SWEEP["dur"])) / float(SWEEP["fade"]))
	var col: Color = r["col"]
	(r["mat"] as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, a)
	var mesh: ImmediateMesh = r["mesh"]
	mesh.clear_surfaces()
	if frac <= 0.001 or a <= 0.0:
		return
	var r0: float = Rules.R + float(SWEEP["r0"])
	var r1: float = Rules.R + float(SWEEP["r1"])
	var a0: float = Rules.view_yaw + PI / 2.0         # starts at the side nearest the camera, wipes round
	var steps := maxi(3, int(56 * frac))
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in range(steps + 1):
		var ang := a0 + TAU * frac * float(k) / float(steps)
		var head: float = clampf((float(k) / float(steps)) * 1.0, 0.0, 1.0)      # the head of the wipe brightest
		mesh.surface_set_color(Color(1, 1, 1, 0.55 + 0.45 * head))
		mesh.surface_add_vertex(Vector3(cos(ang) * r0, 0.0, sin(ang) * r0))
		mesh.surface_set_color(Color(1, 1, 1, 0.55 + 0.45 * head))
		mesh.surface_add_vertex(Vector3(cos(ang) * r1, 0.0, sin(ang) * r1))
	mesh.surface_end()


func _sweeps_step(dt: float) -> void:
	for id in _sweeps.keys():
		var r: Dictionary = _sweeps[id]
		if sim.collapsed.get(id, false):
			(r["mi"] as Node).queue_free()
			_sweeps.erase(id)
			continue
		if not r.get("hold", false):
			r["t"] += dt
		if float(r["t"]) >= float(SWEEP["dur"]) + float(SWEEP["fade"]):
			(r["mi"] as Node).queue_free()
			_sweeps.erase(id)
			continue
		_sweep_draw(id)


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
	var at: int = int(step[2]) if step.size() > 2 else _strip_id   # slice 3: a relay frame names its relay
	if at == -2:                                      # slice 5: the hop frames name the line's source, found while they run
		at = _strip_id_s5 if _strip_id_s5 >= 0 else _strip_id
	var p: Vector3 = (sim.nodes[at]["pos"] as Vector3) + Vector3(0, 1.5, 0)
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
	_strip_s3(main, id)
	_strip_s5(main, id)


func _pt_m(main: Node, pos: Vector3, dir: Vector3) -> float:
	## pt on screen per metre along dir at pos (the phone's pt: UiKit.pt_per_px).
	var cam: Camera3D = main.get("cam")
	if cam == null:
		return 0.0
	var px_m := (cam.unproject_position(pos + dir) - cam.unproject_position(pos)).length()
	return px_m * UiKit.pt_per_px(main.get_viewport().get_visible_rect().size)


func _strip_s5(main: Node, id: int) -> void:
	## Slice 5 frames (names start "s5_"): the strip vat's breath held at its top (25 %) and bottom (75 %) and at rest; a new
	## line's head hop (real time runs until a line's head is 0.8-1.1 m out of its door) and the same frame with reduced motion;
	## a dock puff at the relay nearest the centre (120 ms in) and without; forge embers on a forge of the map, or on the strip
	## vat as a stand-in (4 embers over 1.1 s) and without. Prints juice-s5 lines with the sizes in pt.
	var top := _top_of(id)
	var pos: Vector3 = sim.nodes[id]["pos"]
	var b25 := func():
		breathe_hold = 0.25
		var h := top.y - pos.y
		print("juice-s5 breathe vat=%d height_m=%.2f top_swing_pt=%.2f (peak to peak, +-%.1f %%)" % [id, h,
				2.0 * float(BREATHE["amp"]) * h * _pt_m(main, Vector3(pos.x, top.y, pos.z), Vector3.UP), 100.0 * float(BREATHE["amp"])])
	_strip.append(["s5_breathe_25", b25])
	_strip.append(["s5_breathe_75", func(): breathe_hold = 0.75])
	_strip.append(["s5_breathe_rest", func(): breathe_hold = 0.0])   # phase 0 = rest size (sin 0)
	var hop := func():
		breathe_hold = -1.0
		var src := -1
		Engine.time_scale = 1.0
		var until := Time.get_ticks_msec() + 25000
		while src < 0 and Time.get_ticks_msec() < until:
			await main.get_tree().process_frame
			for hh in sim.hordes:
				var s0 := float(hh.get("s", 0.0)) + float(hh.get("fcut", 0.0))
				if s0 >= 0.8 and s0 <= 1.1 and str(hh.get("state", "")) != "absorb" and not (hh.get("route", []) as Array).is_empty():
					src = int(hh["route"][0])
					var at: Vector3 = Sim.sample(hh, s0)[0]
					print("juice-s5 hop horde=%d head_m=%.2f hop_now_m=%.2f hop_peak_pt=%.1f" % [int(hh["id"]), s0,
							float(HEAD_HOP["m"]) * sin(PI * s0 / float(HEAD_HOP["run"])), float(HEAD_HOP["m"]) * _pt_m(main, at, Vector3.UP)])
					break
		Engine.time_scale = 0.0
		if src < 0:
			print("juice-s5 hop none (no new line in 25 s)")
		_strip_id_s5 = src if src >= 0 else id
	_strip.append(["s5_hop", hop, -2])
	var red0 := 1 if reduced() else 0
	var hop_off := func(): _reduced = 1
	var hop_on := func(): _reduced = red0         # back to the run's own setting (--reduce-motion keeps it on)
	_strip.append(["s5_hop_off", hop_off, -2])
	_strip.append(["s5_hop_on", hop_on, -2])
	var r := _strip_relay(main)
	if r >= 0:
		var dust := func():
			combat._sp_n = 0
			var edges: Array = []
			for i in range(sim.edges.size()):
				if int(sim.edges[i]["a"]) == r or int(sim.edges[i]["b"]) == r:
					edges.append(i)
			var made := dock_puff(r, edges.slice(0, 1))
			Engine.time_scale = 1.0
			await main.get_tree().create_timer(0.12, true, false, true).timeout
			Engine.time_scale = 0.0
			var k := _pt_m(main, sim.nodes[r]["pos"], Vector3.UP)
			print("juice-s5 dust relay=%d made=%d alive=%d size_pt=%.1f-%.1f" % [r, made, combat._sp_n,
					float(DUST["size"][0]) * k, float(DUST["size"][1]) * k])
		var clear := func():
			combat._sp_n = 0
			combat._update_sparks(0.0)
		_strip.append(["s5_dust", dust, r])
		_strip.append(["s5_dust_off", clear, r])
	var forge := -1
	for n in sim.nodes:
		if str(n["attachment"]) == "forge" and str(n["owner"]) != "" and not sim.collapsed.get(n["id"], false):
			forge = n["id"]
	var fid := forge if forge >= 0 else id
	var emb := func():
		combat._sp_n = 0
		Engine.time_scale = 1.0
		for k in range(4):
			if forge < 0 and not reduced():
				ember(fid)                            # a stand-in: a real forge's own stream runs by itself (_embers_step)
			await main.get_tree().create_timer(float(EMBERS["every"]), true, false, true).timeout
		Engine.time_scale = 0.0
		var k := _pt_m(main, _top_of(fid), Vector3.UP)
		print("juice-s5 embers node=%d forge=%s alive=%d size_pt=%.1f-%.1f rise_pt=%.0f-%.0f" % [fid, str(forge >= 0), combat._sp_n,
				float(EMBERS["size"][0]) * k, float(EMBERS["size"][1]) * k, float(EMBERS["rise"][0]) * 0.6 * k, float(EMBERS["rise"][1]) * 0.6 * k])
	var clear2 := func():
		combat._sp_n = 0
		combat._update_sparks(0.0)
	_strip.append(["s5_embers", emb, fid])
	_strip.append(["s5_embers_off", clear2, fid])


var _strip_id_s5 := -1


func _strip_relay(main: Node) -> int:
	## The relay nearest the screen centre (slice 3 frames).
	var cam: Camera3D = main.get("cam")
	var best := -1
	var bd := INF
	var c := main.get_viewport().get_visible_rect().size / 2.0
	for n in sim.nodes:
		if str(n["relay"]) == "" or sim.collapsed.get(n["id"], false):
			continue
		var d: float = (cam.unproject_position(n["pos"]) - c).length() if cam else 0.0
		if d < bd:
			bd = d
			best = n["id"]
	return best


func _strip_s3(main: Node, id: int) -> void:
	## Slice 3 frames (names start "s3_"): the capture colour sweep on the vat; on the relay nearest the centre (made yours,
	## cooldown done, for the shot only) the settle held at phases, the button's press and pop, the ready tick's arc swell
	## and ring; the clock pulse. Each relay frame prints the relay's screen point.
	var fx = main.get("fx")
	var nav = _find_nav(main.get("hud"))
	var me := str(main.get("HUMAN"))
	for u in [0.0, 0.3, 0.6, 1.0, 1.25]:              # the wipe at 0 / 30 / 60 / 100 % of its sweep, then fading
		_strip.append(["s3_sweep_%03d" % int(u * 100), func():
			if not _sweeps.has(id):
				sweep(id, me)
			_sweeps[id]["hold"] = true
			_sweeps[id]["t"] = u * float(SWEEP["dur"])
			_sweep_draw(id)])
	_strip.append(["s3_sweep_rest", func():
		if _sweeps.has(id):
			(_sweeps[id]["mi"] as Node).queue_free()
			_sweeps.erase(id)])
	var r := _strip_relay(main)
	if r < 0 or fx == null:
		print("juice-note no relay on this map: slice 3 relay frames skipped")
	else:
		var opening: Array = []
		for i in sim.controlled_edges(r):
			if sim.is_edge_open(i):
				opening.append(i)
		_strip.append(["s3_relay_rest", _s3_relay_own.bind(main, fx, r, me), r])
		for u in [0.08, 0.17, 0.35, 0.6]:            # the settle: out (peak near 0.17), back past, home
			_strip.append(["s3_settle_%02d" % int(u * 100), _s3_settle.bind(fx, r, opening, u), r])
		_strip.append(["s3_settle_rest", _s3_settle.bind(fx, r, opening, 1.0), r])
		for t in [0.06, 0.12]:                        # the button pressed (bottom of the squeeze, springing back)
			_strip.append(["s3_press_%03d" % int(t * 1000), _s3_btn.bind(r, "press", t), r])
		for u in [0.15, 0.3, 0.6]:                    # the ready tick: arc swell + ring + button pop
			_strip.append(["s3_tick_%02d" % int(u * 100), _s3_tick.bind(fx, r, me, u), r])
		_strip.append(["s3_tick_rest", _s3_tick.bind(fx, r, me, -1.0), r])
	for cp in [1.0, 0.5]:                             # the clock pulse (forced; in play the last 10 s before a stage)
		_strip.append(["s3_clock_%03d" % int(cp * 100), func():
			if nav:
				nav.cpop_force = cp])
	_strip.append(["s3_clock_rest", func():
		if nav:
			nav.cpop_force = 0.0])


func _s3_relay_own(main: Node, fx, r: int, me: String) -> void:
	sim.nodes[r]["owner"] = me                        # (a strip frame only: the shot needs an owned relay's arc and button)
	sim.nodes[r]["relay_cd"] = 0.0
	fx.ready_hold = -1.0
	var cam: Camera3D = main.get("cam")              # the settle's peak on screen: SETTLE_M at the relay's distance, in pt
	if cam:
		var pos: Vector3 = sim.nodes[r]["pos"]
		var px_m := (cam.unproject_position(pos + cam.global_transform.basis.x) - cam.unproject_position(pos)).length()
		print("juice-settle-pt relay=%d kind=%s peak_m=%.2f peak_pt=%.1f pt_per_m=%.2f" % [r, str(sim.nodes[r]["relay"]), SETTLE_M,
				SETTLE_M * px_m * UiKit.pt_per_px(main.get_viewport().get_visible_rect().size), px_m * UiKit.pt_per_px(main.get_viewport().get_visible_rect().size)])


func _s3_settle(fx, r: int, opening: Array, u: float) -> void:
	if u >= 1.0:
		if fx._settles.has(r):
			fx._settles[r]["hold"] = 1.0
		return
	fx._settles[r] = {"t0": sim.time, "kind": str(sim.nodes[r]["relay"]), "opening": opening, "delta": 1.0, "hold": u}


func _s3_btn(r: int, kind: String, t: float) -> void:
	_btn(r, kind)
	if _btns.has(r):
		_btns[r]["t"] = t
		_btns[r]["hold"] = true


func _s3_tick(fx, r: int, me: String, u: float) -> void:
	if u < 0.0:
		fx.ready_hold = -1.0
		if _btns.has(r):
			_btns[r]["t"] = 99.0
			_btns[r]["hold"] = false
		return
	fx.ready_hold = u
	if u == 0.15:
		fx._pulse(sim.nodes[r]["pos"], Rules.seat_color(me).lerp(Color.WHITE, 0.3), Rules.R + 0.6, 0.45)
	_s3_btn(r, "pop", u * float(BTN_POP["dur"]))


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


# ------------------------------------------------------------------ menus (slice 4)
const PAGE := {"dur": 0.12, "slide_pt": 6.0}               # a new page: fades in and rises 6 pt
const SHEET := {"dur": 0.15, "rise_pt": 10.0}              # a sheet / modal: the dim fades in, the sheet rises 10 pt
const TICK := {"amp": 0.10, "dur": 0.25, "white": 0.5}     # a value that changed: +10 %, toward white (like the quota tick)
static var pages := 0            # probes: page entrances played
static var sheets := 0           # probes: sheet entrances played
static var vticks := 0           # probes: value ticks played
static var _page_key := ""       # the page on screen: a rebuild with the same key is a redraw (no entrance)
static var _sheet_now := ""      # the sheet drawn on the page being built, and the one on the page before
static var _sheet_prev := ""
static var _vals := {}           # value key -> the value shown last time (a tick when it changes)
static var strip_rec := false    # --menu-strip: every slice-4 tween starts paused and is stepped by the strip
static var _rec: Array = []
static var last_tick: Control = null


static func _keep(tw: Tween) -> void:
	if strip_rec:
		tw.pause()
		_rec.append(tw)


static func _px(n: Node, pt: float) -> float:
	## pt -> viewport px (the page's CSS size on the web; desktop: 1 pt = 1 px).
	var k := UiKit.pt_per_px(n.get_viewport().get_visible_rect().size)
	return pt / k if k > 0.0 else pt


static func _parent_k(c: Control) -> float:
	## Viewport px per unit of c's parent (the Menu is a CanvasLayer: 1; a sheet's stage sits in the scaled page).
	var p := c.get_parent()
	if p is CanvasItem:
		return maxf((p as CanvasItem).get_global_transform_with_canvas().get_scale().y, 0.001)
	return 1.0


static func page_cleared() -> void:
	## Menu.clear_page: the sheet the old page showed (a rebuild that draws the same sheet is a redraw).
	_sheet_prev = _sheet_now
	_sheet_now = ""


static func enter_page(content: Control, key: String) -> void:
	## Called deferred after a menu page is built (the build is synchronous). A new key = a new page: it starts hidden
	## 6 pt low, then (2 frames later, so the long Web build frame does not eat the move) fades in and rises in 0.12 s.
	## Only modulate and the page's position move: every key stays live.
	if key == _page_key:
		return
	_page_key = key
	if content == null or not content.is_inside_tree() or reduced():
		return
	pages += 1
	var d := _px(content, PAGE["slide_pt"]) / _parent_k(content)
	content.modulate.a = 0.0
	var tree := content.get_tree()
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(content) or not content.is_inside_tree():
		return
	var base := content.position.y
	content.position.y = base + d
	var tw := content.create_tween().set_parallel(true)
	tw.tween_property(content, "modulate:a", 1.0, PAGE["dur"])
	tw.tween_property(content, "position:y", base, PAGE["dur"]).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_keep(tw)


static func enter_sheet(dim: CanvasItem, st: Control, key: String) -> void:
	## A sheet (Menu._s44) or a modal (Life44.overlay with a dim): the dim fades in, the sheet fades in rising 10 pt (0.15 s).
	## key "" = always; else a rebuild that draws the same sheet again (a pick inside it) is a redraw (no entrance).
	if key != "":
		_sheet_now = key
		if key == _sheet_prev:
			return
	if st == null or not st.is_inside_tree() or reduced():
		return
	sheets += 1
	var d := _px(st, SHEET["rise_pt"]) / _parent_k(st)
	if dim != null:
		dim.modulate.a = 0.0
	st.modulate.a = 0.0
	var tree := st.get_tree()
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(st) or not st.is_inside_tree():
		return
	var base := st.position.y
	st.position.y = base + d
	var tw := st.create_tween().set_parallel(true)
	if dim != null and is_instance_valid(dim):
		tw.tween_property(dim, "modulate:a", 1.0, SHEET["dur"])
	tw.tween_property(st, "modulate:a", 1.0, SHEET["dur"] * 0.8)
	tw.tween_property(st, "position:y", base, SHEET["dur"]).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_keep(tw)


static func value_tick(c: Control, key: String, shown: String) -> void:
	## Menu._step44 / _opt44: the value (or the picked key) of a row whose value changed since it was last drawn ticks: +10 %
	## and toward white, back in 0.25 s. The first drawing of a row never ticks.
	var was = _vals.get(key)
	_vals[key] = shown
	if was == null or str(was) == shown or c == null or reduced():
		return
	vticks += 1
	last_tick = c
	c.pivot_offset = c.size / 2.0
	var k := 1.0 + TICK["white"]
	c.scale = Vector2.ONE * (1.0 + TICK["amp"])
	c.modulate = Color(k, k, k, c.modulate.a)
	if not c.is_inside_tree():
		return
	var tree := c.get_tree()
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(c) or not c.is_inside_tree():
		return
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, TICK["dur"]).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(c, "modulate", Color(1, 1, 1, c.modulate.a), TICK["dur"]).set_ease(Tween.EASE_OUT)
	_keep(tw)


# --menu-strip (Web proof): HOME -> SETTINGS (page), Count size + (stepper tick), Detail LOW (option tick), the AI sheet (rise);
# each held paused at phases 0 / 25 / 50 / 75 / 100 % with a "juice-shot <name> x y" line for the CDP screenshot.
const MSTRIP_PHASES := [0.0, 0.25, 0.5, 0.75, 1.0]


static func menu_strip(menu) -> void:
	var tree: SceneTree = menu.get_tree()
	for i in range(150):
		await tree.process_frame
	var vc = menu.find_child("HomeVersion", true, false)   # HOME's version chip (Daniele 2026-12-15): its size on the phone
	if vc is Control:
		var r: Rect2 = (vc as Control).get_global_rect()
		var ppt := UiKit.pt_per_px(menu.get_viewport().get_visible_rect().size)
		var vt = menu.find_child("HomeVersionText", true, false)
		var k: float = (vc as Control).get_global_transform().get_scale().x
		var fs: float = maxf(float(vt.size_cu), Kit45.floor_px(menu)) * k * ppt if vt else 0.0
		print("juice-home-version text=%s font_pt=%.1f chip_pt=%.0fx%.0f at_pt=%.0f,%.0f" % [Rules.version_label(), fs, r.size.x * ppt,
				r.size.y * ppt, r.position.x * ppt, r.position.y * ppt])
		print("juice-shot home_version %d %d" % [int(r.get_center().x), int(r.get_center().y)])
	else:
		print("juice-home-version none")
	for i in range(120):
		await tree.process_frame
	strip_rec = true
	await _mshot(menu, "s4_page", func(): menu.show_options(), PAGE["dur"], func(): return menu.content)
	var cs := Rules.count_size()
	var up := cs < Rules.COUNT_SIZES.size() - 1
	await _mshot(menu, "s4_step", func():
		Rules.set_count_size(cs + 1 if up else cs - 1)
		menu.show_options(), TICK["dur"], func(): return last_tick)
	var ld: bool = Rules.low_detail
	await _mshot(menu, "s4_opt", func():
		Rules.low_detail = not ld
		menu.show_options(), TICK["dur"], func(): return last_tick)
	Rules.set_count_size(cs)
	Rules.low_detail = ld
	await _mshot(menu, "s4_sheet", func(): menu.show_sheet_ai(), SHEET["dur"], func(): return menu._stage)
	strip_rec = false
	print("juice-probe-s4 pages=%d sheets=%d vticks=%d reduced=%s" % [pages, sheets, vticks, str(reduced())])
	print("juice-done")


static func _mshot(menu, name: String, trigger: Callable, dur: float, target: Callable) -> void:
	var tree: SceneTree = menu.get_tree()
	_rec.clear()
	trigger.call()
	for i in range(4):
		await tree.process_frame
	var tws := _rec.duplicate()
	var t = target.call()
	var at := Vector2.ZERO
	if t is Control and is_instance_valid(t):
		at = (t as Control).get_global_transform_with_canvas() * ((t as Control).size / 2.0)
	var done := 0.0
	for ph in MSTRIP_PHASES:
		var step: float = float(ph) * dur - done
		done = float(ph) * dur
		for tw in tws:
			if (tw as Tween).is_valid():
				(tw as Tween).custom_step(step)
		await tree.process_frame
		await tree.process_frame
		var tc = target.call()
		if tc is Control and is_instance_valid(tc):
			print("juice-s4 %s ph=%.2f a=%.2f y=%.1f scale=%s gscale=%s ppp=%.3f tws=%d" % [name, float(ph), (tc as Control).modulate.a,
					(tc as Control).position.y, str((tc as Control).scale), str((tc as Control).get_global_transform_with_canvas().get_scale()),
					UiKit.pt_per_px(menu.get_viewport().get_visible_rect().size), tws.size()])
		print("juice-shot %s_%03d %d %d" % [name, int(round(float(ph) * 100.0)), int(at.x), int(at.y)])
		await tree.create_timer(2.2).timeout
	for tw in tws:
		if (tw as Tween).is_valid():
			(tw as Tween).custom_step(1.0)
