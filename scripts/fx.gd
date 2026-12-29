class_name Fx
extends Node3D
## In-world animation and effects: construction (the new structure grows out of the socket under a
## turning build ring), capture pulses, relay warnings (blinking state lights + a ghost
## of the next deck), relay motion (rotation pivots the turntable and its decks, retract slides the
## deck into its gate, switch/remote dissolve and assemble), the Last Stand warning ring and the falls
## (platform, deck fragments, waterfall of goo, hordes tumbling into the void, lines flung off a
## turning rotation deck), the selection ring,
## Alpha 11's half-bridge neon trims and pier stripes (no platform rim since WP4b). The cannon laser, fights for a tower and tier-downs are combat_fx.gd. Monsters (0.19.0) are
## monster_view.gd; the bodies a monster kicks off its deck fly sideways into the void here (_kick_body).

var sim: Sim
var vis: Dictionary
var hordes: HordeView
var world: Node3D
var selected := -1
var _sel_last := -1        # J4: the node the ring last answered (a new pick = the ring snaps in)
var _sel_t := 1.0
var _sel_ring: MeshInstance3D
var _ring_mesh: TorusMesh
var _thin_ring: TorusMesh
var _build_rings := {}      # node id -> MeshInstance3D
var _warn_rings := {}       # node id -> MeshInstance3D (Last Stand)
var _cool_arcs := {}        # node id -> MeshInstance3D (relay cooldown / warning)
var _arc_built := {}        # node id -> [frac, colour] the arc was last built with
var _ghosts := {}           # edge -> [Node3D]
var _plat_angle := {}       # node id -> accumulated turntable angle
var _edge_light := {}       # edge -> owner key currently applied
var _state_color := {}      # node id -> state key applied
var _beacons := {}          # relay node id -> {label, mat, top}: the relay's big symbol and its own light material
var _collapsed := {}
var _conn_gone := {}                 # DEMOLISH-TAP: edge -> its connectors are hidden (the deck is down)
var _break_per := {}         # THE WAVE (0.22.3): edge -> fall pieces per module while its deck breaks (_deck_break)
var _lights_classic := false  # the deck lights were laid out for BRAWL (once, at the first sync)
var _pulses: Array = []     # transient rings: {mesh, t, dur, color}
var _frag_names := ["girder_l", "girder_r", "plate_a", "plate_b", "plate_c", "truss"]
var _body := {}             # faction -> [Mesh, scale to UnitView.UNIT_SIZE, albedo Texture2D]: BRAWL fling bodies
var _body_mat := {}         # "faction|seat" -> Material (UnitView's creature look)
var _fall_debt := {}        # seat -> shown units lost to BRAWL falls not yet drawn as a body
var depart: DepartFx         # LAST STAND DEPARTURE: lamps, clamps, engines, shake, wave (depart_fx.gd)
var _goo: GooTerritory      # TERRITORY: GOO (Rules.goo_territory) - replaces the BRAWL neon below


func setup(w: Node3D, s: Sim, v: Dictionary, hv: HordeView) -> void:
	world = w
	sim = s
	vis = v
	hordes = hv
	depart = DepartFx.new()
	add_child(depart)
	depart.setup(sim, vis)
	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.82
	_ring_mesh.outer_radius = 1.0
	_ring_mesh.rings = 56                                 # segments along the ring
	_ring_mesh.ring_segments = 6                          # segments around the tube
	_thin_ring = TorusMesh.new()
	_thin_ring.inner_radius = 0.93
	_thin_ring.outer_radius = 1.0
	_thin_ring.rings = 48
	_thin_ring.ring_segments = 4
	_sel_ring = MeshInstance3D.new()
	_sel_ring.mesh = _thin_ring
	_sel_ring.scale = Vector3.ONE * (Rules.R + 0.5)
	_sel_ring.visible = false
	add_child(_sel_ring)
	for i in sim.edge_controller:                        # ghost decks: the NEXT state's preview
		if vis.has("relay_view") and (vis["relay_view"] as RelayView).has_ghost(i):
			_ghosts[i] = []                               # RELAY V2: RelayView's violet ghost shows this one
			continue
		var arr := []
		var e: Dictionary = sim.edges[i]
		var col := Rules.state_color("retract" if e["retracts"] else e["state"])
		for deck in vis["edge_decks"][i]:
			var g: Node3D = (deck as Node3D).duplicate()
			world.add_child(g)
			g.transform = deck.transform
			for mi in g.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = Mats.ghost(col)
			g.visible = false
			arr.append(g)
		_ghosts[i] = arr
	_goo = GooTerritory.new()
	add_child(_goo)
	_goo.setup(sim, vis, _collapsed, bool(w.get("mobile")) or PerfProfile.level() == "low")   # Alpha 21: LOW RES goo as on phones


# ------------------------------------------------------------------ events
func handle(ev: Dictionary) -> void:
	match ev["type"]:
		"capture":
			pass                                      # (no ring flying out since 2026-12-28: Scenery.flip, Juice's rim sweep and thump say it)
		"build_done":
			var n: Dictionary = sim.nodes[ev["node"]]
			_pulse(n["pos"], Rules.state_color("build"), 4.0, 0.6)
		# "relay_done": nothing here - the motion ends when the relay's STATE leaves "moving" (_relay -> _relay_finish).
		# A guest gets this event up to a snapshot before that state (Net queues effects behind the last snapshot
		# shown), so ending the motion on it turned the turntable twice and parked the going deck mid-swing.
		"fall":
			_fall_horde(ev)
		"fling":
			_fling_horde(ev)
		"collapse":
			_collapse(ev["node"], str(ev.get("from", "")), bool(ev.get("launch", false)))
		"deck_break":
			_deck_break(int(ev["edge"]), int(ev["node"]), float(ev["to"]), bool(ev.get("done", false)))


func _pulse(pos: Vector3, color: Color, radius: float, dur: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _thin_ring
	mi.material_override = Mats.glow(color, 0.9)
	mi.position = pos + Vector3(0, 0.3, 0)
	mi.scale = Vector3.ONE * radius * 0.4
	add_child(mi)
	_pulses.append({"mesh": mi, "t": 0.0, "dur": dur, "r": radius})


# ------------------------------------------------------------------ per frame
func sync(dt: float) -> void:
	var _pt := Time.get_ticks_usec()                 # perf pass: PerfProfile.lap (off in play)
	if not _neon_built:
		_build_neon()
	if not _lights_classic:                           # the first frame: the kit deck lights dimmed under the trims
		_lights_classic = true
		_edge_light.clear()
		_pier_key.clear()                             # _neon re-colours the pier stripes
		for i in _trims:
			for d in vis["edge_decks"][i]:
				MapBuilder.set_lights(d, Mats.light_color(TRIM_OFF, "trim_off"))
		for i in vis["edge_piers"]:
			for p in vis["edge_piers"][i]:
				if p is Node3D and (p as Node).scene_file_path == MapBuilder.BKit.END_SCENE:
					MapBuilder.set_lights(p, Mats.light_color(TRIM_OFF, "trim_off"))   # BRIDGE KIT ends (0.30.5): dimmed like the decks
				else:
					MapBuilder.set_lights(p, null)      # piers as in a pure BRAWL match
	for n in sim.nodes:
		var entry: Dictionary = vis[n["id"]]
		_construction(n, entry, dt)
		_relay(n, entry)
		_last_stand_warning(n)
		# the cannon laser is CombatFx._cannons_step (combat_fx.gd), which replaced the old cylinder beam
	_decks()
	_half_trims()
	_neon()
	_neon_merge.sync()
	_goo.sync(dt)
	_sel_ring.visible = selected >= 0 and not sim.collapsed.get(selected, false)
	if _sel_ring.visible:
		var n: Dictionary = sim.nodes[selected]
		_sel_ring.position = n["pos"] + Vector3(0, 0.25, 0)
		# GMN-1 (Daniele: the arrow's origin "in the wrong colour"): your own node's ring in your faction accent, like the
		# stream, the reticle and the radial; another owner's in its seat colour
		var own := str(n["owner"]) != "" and str(n["owner"]) == str(world.get("HUMAN"))
		_sel_ring.material_override = Mats.glow(HudNoir.accent if own else (Rules.seat_color(n["owner"]) if n["owner"] != "" else Color.WHITE), 0.8)
		_sel_ring.rotation.y += dt * 0.6
		# J4 tap answer: a new pick's ring lands from 125 % in 0.16 s (ease-out), so the tap reads at once
		if selected != _sel_last:
			_sel_last = selected
			_sel_t = 0.0
		_sel_t += dt
		var land := 0.0 if Juice.reduced() else pow(1.0 - clampf(_sel_t / 0.16, 0.0, 1.0), 2.0)
		_sel_ring.scale = Vector3.ONE * (Rules.R + 0.5) * (1.0 + 0.25 * land)
	else:
		_sel_last = -1
	for p in _pulses.duplicate():
		p["t"] += dt
		var k: float = p["t"] / p["dur"]
		var mi: MeshInstance3D = p["mesh"]
		if k >= 1.0:
			mi.queue_free()
			_pulses.erase(p)
			continue
		mi.scale = Vector3.ONE * lerpf(p["r"] * 0.4, p["r"] * 1.6, sqrt(k))
		mi.transparency = k
	PerfProfile.lap("fx", _pt)


func _construction(n: Dictionary, entry: Dictionary, dt: float) -> void:
	var building: bool = n["build_kind"] != "" and n["owner"] != "" and not VatColumn.shows(n["id"])   # VAT COLUMN: the blueprint replaces the grow + ring
	var model: Node3D = entry["vat_node"]
	if building:
		var p := smoothstep(0.0, 1.0, Sim.build_progress(n))
		if model:
			model.scale = Vector3.ONE * lerpf(0.12, 1.0, p)
		if not _build_rings.has(n["id"]):
			var mi := MeshInstance3D.new()
			mi.mesh = _ring_mesh
			mi.material_override = Mats.construction()
			add_child(mi)
			_build_rings[n["id"]] = mi
		var ring: MeshInstance3D = _build_rings[n["id"]]
		ring.visible = true
		ring.position = n["pos"] + Vector3(0, 0.35 + 3.0 * p, 0)
		ring.scale = Vector3.ONE * (3.2 - 1.2 * p)
		ring.rotation.y += dt * 2.5
		ring.transparency = 0.15 + 0.25 * sin(sim.time * 8.0)
	else:
		if model and model.scale != Vector3.ONE:
			model.scale = Vector3.ONE
		if _build_rings.has(n["id"]):
			(_build_rings[n["id"]] as MeshInstance3D).visible = false


func _relay(n: Dictionary, entry: Dictionary) -> void:
	if n["relay"] == "":
		return
	var id: int = n["id"]
	var state_key := sim.relay_state_key(n, n["relay_index"])
	var col := Rules.state_color(state_key)
	var phase: String = n["relay_phase"]
	if phase == "warning":                                # blink between current and next state colour
		var next_key := sim.relay_state_key(n, n["relay_pending"])
		var blink := int(sim.time * 5.0) % 2 == 0
		col = Rules.state_color(next_key) if blink else Rules.state_color("warn")
		state_key = "warn%d" % int(blink)
	if _state_color.get(id, "") != state_key:
		_state_color[id] = state_key
		_relay_look(n, entry).get("mat").albedo_color = col   # (the tower's OS_State symbol: its own material)
	_relay_beacon(n, entry, col, phase)
	# cooldown / warning arc on the platform around the tower's ledge
	if not _cool_arcs.has(id):
		var mi := MeshInstance3D.new()
		mi.mesh = ImmediateMesh.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_cool_arcs[id] = mi
	var arc: MeshInstance3D = _cool_arcs[id]
	var frac := 1.0
	var arc_col := Rules.seat_color(n["owner"]) if n["owner"] != "" else Rules.NEUTRAL
	if phase == "warning":
		frac = 1.0 - n["relay_t"] / Rules.RELAY_WARNING
		arc_col = Rules.state_color("warn")
	elif phase == "moving":
		frac = 1.0
		arc_col = Rules.state_color(sim.relay_state_key(n, n["relay_index"]))
	elif phase == "away":                                 # a switch out for a moment: the time left until it is back
		frac = clampf(sim.relay_away_left(n) / Rules.RELAY_AWAY, 0.0, 1.0)
		arc_col = Rules.state_color("warn")
	elif n["relay_cd"] > 0.0:
		frac = 1.0 - n["relay_cd"] / Rules.relay_cooldown(str(n["relay"]))
	arc.visible = n["owner"] != "" and not sim.collapsed.get(id, false) and not RelayLook.handles(n)   # (its lamps tell)
	if arc.visible:
		arc.position = n["pos"] + Vector3(0, 0.3, 0)
		frac = roundf(frac * Rules.RELAY_ARC_STEPS) / Rules.RELAY_ARC_STEPS   # perf pass (audit B9): a rebuild per step, not per frame
		var built: Array = _arc_built.get(id, [])
		if built.is_empty() or built[0] != frac or built[1] != arc_col:   # idle relays keep their mesh
			if built.is_empty() or built[1] != arc_col:
				arc.material_override = Mats.glow(arc_col, 0.9)
			_arc_built[id] = [frac, arc_col]
			_build_arc(arc.mesh as ImmediateMesh, Rules.R - 1.0, Rules.R - 0.45, frac)
	# ghosts of the next state during the warning, motion of the decks during the tick
	for i in sim.controlled_edges(id):
		var ghost_on := false
		if phase == "warning":
			ghost_on = sim._edge_open_at(i, n["relay_pending"]) and not sim._edge_open_at(i, n["relay_index"])
		for g in _ghosts.get(i, []):
			(g as Node3D).visible = ghost_on and not _collapsed.has(i)
	_pad_sign(n, entry)
	_ready_tick(n, arc, phase)
	if phase == "moving":
		if _settles.has(id):
			_settle_end(id)                           # a new move before the last one settled
		_relay_motion(n, entry)
	elif _moves.has(id):
		_relay_finish(n)
	elif _settles.has(id):
		_relay_settle(n, entry)


# RELAY VISIBILITY (0.19.0, Daniele: "add some visibility to the buttons / models of the relays"; relays fire
# by double-tap): the kind's symbol (Rules.RELAY_GLYPH) floats large over the tower in the current state's
# colour, and the tower's own OS_State symbol gets a material of its own so it can breathe. An owned relay
# ready to fire pulses slowly and brightly; cooling down (or locked by Anchor / Relay Aegis) it is dim; during
# the warning the tower flashes with its deck. Emission and colour only - no lights, cheap on phones.
const SYMBOL_FONT := preload("res://assets/fonts/DejaVuSansMono.woff2")   # Hud.SYMBOL_FONT (not via Hud: the headless tests load Fx)
const BEACON_UP := 1.6               # m above the housing's top
const BEACON_H := 4.2                # m tall glyph


func _relay_look(n: Dictionary, entry: Dictionary) -> Dictionary:
	var id: int = n["id"]
	if _beacons.has(id):
		return _beacons[id]
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.albedo_color = Rules.state_color(sim.relay_state_key(n, n["relay_index"]))
	for pair in entry["state_parts"]:
		(pair[0] as MeshInstance3D).set_surface_override_material(pair[1], mat)
	var host: Node3D = entry.get("housing")
	var top := (n["pos"] as Vector3) + Vector3(0, 7.0, 0)
	if host:                                          # the housing's highest point (a retract gate is low)
		var hi := -INF
		for mi in host.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			hi = maxf(hi, box.end.y)
		top = Vector3(host.global_position.x, hi if hi > -INF else top.y, host.global_position.z)
	var label := Label3D.new()
	TopBand.tag(label)
	label.text = Rules.RELAY_GLYPH.get(n["relay"], "?")
	label.font = SYMBOL_FONT
	label.font_size = 128
	label.pixel_size = BEACON_H / 128.0
	label.outline_size = 26
	label.outline_modulate = Color(0.02, 0.02, 0.05, 0.9)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 2
	label.outline_render_priority = 1
	label.position = top + Vector3(0, BEACON_UP, 0)
	add_child(label)
	_beacons[id] = {"label": label, "mat": mat, "top": label.position}
	return _beacons[id]


func _relay_beacon(n: Dictionary, entry: Dictionary, col: Color, phase: String) -> void:
	var b := _relay_look(n, entry)
	var label: Label3D = b["label"]
	var mat: StandardMaterial3D = b["mat"]
	var id: int = n["id"]
	if sim.collapsed.get(id, false):
		label.visible = false
		return
	label.visible = not entry.has("relay_button") or entry["relay_button"].get("glyph_hidden", false)   # RELAY V2: the button's
	# own glyph is the symbol (it breathes: mat); RELAYS 3.0 prototypes on a stand-in button keep the label
	var owned: bool = n["owner"] != ""
	var ready: bool = owned and phase == "" and n["relay_cd"] <= 0.0 and not sim.is_relay_locked(id) and not sim.relay_held(id)
	var energy := 1.6
	var alpha := 0.55
	var size := 1.0
	var c := col
	var glyph := Vector2(-1.0, -1.0)                  # the glyph's energy / alpha when not the material's (a breath)
	if phase == "warning":                            # flashes with the deck (col already blinks in _relay)
		var blink := int(sim.time * 5.0) % 2 == 0
		energy = 7.0 if blink else 2.0
		alpha = 1.0
		size = 1.25 if blink else 1.1
	elif phase == "moving":
		energy = 5.0
		alpha = 1.0
		size = 1.15
	elif ready:                                       # ready to fire: a slow bright breath
		var k := 0.5 + 0.5 * sin(sim.time * 2.4 + float(id))
		energy = 2.6 + 3.2 * k
		alpha = 0.8 + 0.2 * k
		size = 1.0 + 0.1 * k
		k = roundf(k * 24.0) / 24.0                   # the glyph's colour in 24 steps (each step rebuilds its mesh)
		glyph = Vector2(2.6 + 3.2 * k, 0.8 + 0.2 * k)
	elif owned:                                       # cooling down / locked: dim
		energy = 0.9
		alpha = 0.7
		size = 0.9
		c = col.lerp(Color(0.35, 0.35, 0.4), 0.45)
	mat.albedo_color = c
	mat.emission = c
	mat.emission_energy_multiplier = minf(energy, Rules.RELAY_GLYPH_EMISSION_MAX)   # 0.22.4: keep the state colour,
	if glyph.x < 0.0:                                                              # never blow out to white at peak
		glyph = Vector2(energy, alpha)
	var ge := 0.6 + 0.12 * minf(glyph.x, Rules.RELAY_GLYPH_EMISSION_MAX)
	Mats.label_look(label, Color(c.r * ge, c.g * ge, c.b * ge, glyph.y), 0.9 * glyph.y)
	label.scale = Vector3.ONE * size
	label.position = (b["top"] as Vector3) + Vector3(0, 0.25 * sin(sim.time * 1.3 + float(id)) if ready else 0.0, 0)


# RELAY MOTION, state-driven (0.23.14, Daniele: "on rotation the animation always breaks"). A motion starts when Fx
# first sees the relay "moving" and ends when it sees it stop (or a new motion replace it) - never on the relay_done
# event, which a guest gets ahead of the state. Each motion keeps its own record (_moves): the exact turn (Sim.
# rotation_turn on the view's own geometry, not the snapshot's 1/64-rounded copy), the shown progress (a guest's
# 20 Hz snapshots are extrapolated on the view clock, at most RELAY_VIEW_LEAD s ahead, so the deck swings smoothly
# instead of in steps) and, for a rotation, each swinging module's landing fit: the turn alone lands a deck off its
# new bridge where the pivot is a mirror, not a rotation (leaned piers: ~1.1-1.4 m on T-06 / B-03), so each module
# eases into the matching module of the deck it becomes (Transform3D.interpolate_with, same 0..1 smoothstep).
const RELAY_VIEW_LEAD := 0.15        # s: how far a guest's shown motion may run ahead of its last snapshot (3 at 20 Hz)
const RELAY_FIT_MAX_M := 6.0         # a landing fit larger than this (m, or 0.7 rad) is not a fit: the deck just swaps
var _moves := {}                     # relay node id -> {key, kind, closing, opening, delta, p, sim_p, time, fit}


func _relay_move_of(n: Dictionary) -> Dictionary:
	var id: int = n["id"]
	var anim: Dictionary = n["relay_anim"]
	var closing: Array = anim.get("closing", [])
	var opening: Array = anim.get("opening", [])
	var key := "%s|%s" % [str(closing.map(func(x): return int(x))), str(opening.map(func(x): return int(x)))]
	if _moves.has(id) and str(_moves[id]["key"]) != key:
		_relay_finish(n)                                  # a new motion without a rest frame between (a guest's gap)
	if not _moves.has(id):
		var sp: float = anim.get("progress", 0.0)
		var mv := {"key": key, "kind": n["relay"], "closing": closing.map(func(x): return int(x)),
				"opening": opening.map(func(x): return int(x)), "delta": 0.0, "p": sp, "sim_p": sp, "time": sim.time, "fit": {}}
		mv["full"] = bool(anim.get("full", false))        # A FULL TURN (12-28): all the way round, home again
		if mv["full"]:
			mv["delta"] = TAU
		elif n["relay"] == "rotation":
			mv["delta"] = float(sim.rotation_turn(id, mv["closing"], mv["opening"])[0])
			mv["fit"] = _swing_fit(n["pos"], mv["closing"], mv["opening"], float(mv["delta"]))
		_moves[id] = mv
	var mv: Dictionary = _moves[id]
	var sp: float = anim.get("progress", 0.0)
	var dur: float = Rules.RELAY_FULL_MOVE if mv["full"] else Rules.RELAY_MOVE
	if sp != float(mv["sim_p"]):                          # fresh progress (every frame offline): show it, or stay a
		mv["sim_p"] = sp                                  # little ahead of it (a guest's extrapolation)
		mv["p"] = clampf(float(mv["p"]), sp, minf(sp + RELAY_VIEW_LEAD / dur, 1.0))
	elif sim.time > float(mv["time"]):                    # a guest between snapshots (its clock runs: Net.predict)
		mv["p"] = minf(float(mv["p"]) + (sim.time - float(mv["time"])) / dur,
				minf(sp + RELAY_VIEW_LEAD / dur, 1.0))
	mv["time"] = sim.time
	return mv


static func _swing(base: Transform3D, c: Vector3, angle: float) -> Transform3D:
	## A deck module turned by -angle about UP round the relay centre c (atan2(z, x) grows by angle).
	var t := base
	t.origin = c + (base.origin - c).rotated(Vector3.UP, -angle)
	t.basis = Basis(Vector3.UP, -angle) * base.basis
	return t


func _swing_fit(c: Vector3, closing: Array, opening: Array, delta: float) -> Dictionary:
	## closing edge -> [local Transform3D per module] that carries the module turned by delta onto the matching
	## module of the opening deck it lands on (the nearest heading; modules matched outward from the centre). An
	## edge whose decks differ in module count, or whose fit is not small, gets none (it swaps as before).
	var fit := {}
	for i in closing:
		var src: Array = _outward(int(i), c)
		if src.is_empty():
			continue
		var tip: Vector3 = _swing(vis["edge_base"][int(i)][src[-1]], c, delta).origin - c
		var best := -1
		var best_d := INF
		for o in opening:
			var dst: Array = _outward(int(o), c)
			if dst.size() != src.size():
				continue
			var q: Vector3 = (vis["edge_base"][int(o)][dst[-1]] as Transform3D).origin - c
			var d := absf(wrapf(atan2(q.z, q.x) - atan2(tip.z, tip.x), -PI, PI))
			if d < best_d:
				best_d = d
				best = int(o)
		if best < 0:
			continue
		var dst: Array = _outward(best, c)
		var locs := []
		for k in range(src.size()):
			var a := _swing(vis["edge_base"][int(i)][src[k]], c, delta)
			var b: Transform3D = vis["edge_base"][best][dst[k]]
			var l := a.affine_inverse() * b
			if (a.basis * l.origin).length() > RELAY_FIT_MAX_M or l.basis.orthonormalized().get_rotation_quaternion().get_angle() > 0.7:
				locs = []
				break
			locs.append(l)
		if not locs.is_empty():
			var by_k := {}
			for k in range(src.size()):
				by_k[src[k]] = locs[k]
			fit[int(i)] = by_k
	return fit


func _outward(i: int, c: Vector3) -> Array:
	## Edge i's deck module indices ordered by distance from c (its relay end first).
	var base: Array = vis["edge_base"].get(i, [])
	var ks := range(base.size())
	ks.sort_custom(func(x, y): return ((base[x] as Transform3D).origin - c).length() < ((base[y] as Transform3D).origin - c).length())
	return ks


func _relay_finish(n: Dictionary) -> void:
	## The motion is over (the state says so): commit the turntable's turn, put every moved deck back on its own
	## transform (_decks shows the open ones). A relay that fell mid-motion is left to its fall (Fx._collapse).
	var id: int = n["id"]
	var mv: Dictionary = _moves[id]
	_moves.erase(id)
	if vis[id].has("relay_look"):
		vis[id]["relay_look"].hex_done()
	if not sim.collapsed.get(id, false) and not Juice.reduced() and float(mv["p"]) > 0.5:   # J4 slice 3: the landing settle
		_settles[id] = {"t0": sim.time, "kind": str(mv["kind"]), "opening": (mv["closing"] if mv["full"] else mv["opening"] as Array).duplicate(),
				"delta": float(mv["delta"]), "hold": -1.0}
		if juice:
			juice.settles += 1
			if str(mv["kind"]) == "retract":          # J4 slice 5: a dust puff where each retracted deck docks in its gate
				juice.dock_puff(id, mv["closing"])
	if str(mv["kind"]) == "rotation" and not mv["full"]:
		_plat_angle[id] = _plat_angle.get(id, 0.0) + float(mv["delta"])
	if sim.collapsed.get(id, false):
		return
	if str(mv["kind"]) == "rotation" and vis[id]["platform"] != null:
		(vis[id]["platform"] as Node3D).rotation.y = -_plat_angle.get(id, 0.0)
	for i in mv["closing"] + mv["opening"]:
		if _collapsed.has(i):
			continue
		var decks: Array = vis["edge_decks"][i]
		for k in range(decks.size()):
			(decks[k] as Node3D).transform = vis["edge_base"][i][k]
			if (decks[k] as Node3D).has_meta("full"):
				(decks[k] as Node3D).remove_meta("full")
			if (decks[k] as Node3D).has_meta("route_s0"):      # CURVED MOTION: the whole piece again, at rest
				BridgeRoute.rest(decks[k])
				(decks[k] as Node3D).set_meta("slide", 0.0)
				(decks[k] as Node3D).set_meta("lift", 0.0)


func _full_turn(n: Dictionary, entry: Dictionary, mv: Dictionary, eased: float) -> void:
	## A FULL TURN (Daniele 2026-12-28), rotors and switches alike: the bridges go once round the relay, lifted over the
	## platforms and bridges they pass, and land in their own places.
	var angle := TAU * eased
	var up := Vector3(0, Rules.RELAY_FULL_RISE * smoothstep(0.0, 0.15, eased) * (1.0 - smoothstep(0.85, 1.0, eased)), 0)
	if n["relay"] == "rotation" and entry["platform"] != null:
		(entry["platform"] as Node3D).rotation.y = -(_plat_angle.get(n["id"], 0.0) + angle)
	for i in mv["closing"]:
		if _collapsed.has(i):
			continue
		var decks: Array = vis["edge_decks"][i]
		for k in range(decks.size()):
			var t := _swing(vis["edge_base"][i][k], n["pos"], angle)
			t.origin += up
			(decks[k] as Node3D).visible = true
			(decks[k] as Node3D).transform = t
			(decks[k] as Node3D).set_meta("full", smoothstep(0.0, 0.08, eased) * (1.0 - smoothstep(0.92, 1.0, eased)))   # (Kit3Relay: the honeycomb dissolves)


var _full_signs := {}                # relay id -> [its pad's own Glyph, the full-turn sign] (made the first time it is needed)


func _pad_sign(n: Dictionary, entry: Dictionary) -> void:
	## The relay's pad shows another sign while a tap would be a full turn or take its bridge only for a moment (RelaySign).
	var id: int = n["id"]
	if sim.relay_cut_kind(n) == "" or not entry.get("relay_button") is Dictionary or sim.collapsed.get(id, false):
		return
	var sign := sim.relay_sign(n)
	if not _full_signs.has(id):
		if sign == "":
			return
		var g := RelayView._child(entry["relay_button"]["node"], "Glyph")
		if g == null:
			return
		_full_signs[id] = [g, RelaySign.on_pad(g, sign)]
	(_full_signs[id][0] as Node3D).visible = sign == ""
	(_full_signs[id][1] as Node3D).visible = sign != ""


func _relay_motion(n: Dictionary, entry: Dictionary) -> void:
	var mv := _relay_move_of(n)
	var progress: float = mv["p"]
	var eased := smoothstep(0.0, 1.0, progress)
	var c: Vector3 = n["pos"]
	var anim := {"closing": mv["closing"], "opening": mv["opening"]}
	if mv["full"]:
		_full_turn(n, entry, mv, eased)
		return
	if n["relay"] == "switch" and entry.has("relay_look"):   # RELAYS IN THE DYNAMO STYLE: to pieces, and built up again
		for i in anim["closing"] + anim["opening"]:
			entry["relay_look"].hex(i, eased, i in anim["opening"])
		return
	match n["relay"]:
		"rotation":
			var delta: float = mv["delta"]
			var angle := delta * eased
			if entry["platform"] != null:                 # a plaza socket has no turntable
				(entry["platform"] as Node3D).rotation.y = -(_plat_angle.get(n["id"], 0.0) + angle)
			for i in anim["closing"]:
				var decks: Array = vis["edge_decks"][i]
				var fit: Dictionary = mv["fit"].get(i, {})
				for k in range(decks.size()):
					var base: Transform3D = vis["edge_base"][i][k]
					var d: Node3D = decks[k]
					d.visible = true
					var t := _swing(base, c, angle)
					if fit.has(k):
						t = t * Transform3D.IDENTITY.interpolate_with(fit[k], eased)
					d.transform = t
			for i in anim["opening"]:
				for d in vis["edge_decks"][i]:
					(d as Node3D).visible = false
		"retract":
			for i in anim["closing"] + anim["opening"]:
				var closing: bool = i in anim["closing"]
				var rg: Dictionary = sim.edges[i]["geo"]
				if BridgeRoute.routed(rg):                # ROUTED BRIDGES: the pieces slide along the route into the relay
					var Lr := BridgeRoute.length(rg)
					var to_a: bool = sim.edges[i]["a"] == n["id"]
					var rdecks: Array = vis["edge_decks"][i]
					for k in range(rdecks.size()):
						var rd: Node3D = rdecks[k]
						var sl := eased if closing else 1.0 - eased
						rd.visible = true                 # (CURVED MOTION: chunk by chunk on the route, BridgeRoute.pose_slide)
						BridgeRoute.pose_slide(rg, rd, vis["edge_base"][i][k], (-Lr if to_a else Lr) * sl, 0.9 * sl)
						rd.set_meta("slide", sl)
					continue
				var far: int = sim._other_end(i, n["id"])
				var dir: Vector3 = (c - sim.nodes[far]["pos"]).normalized()
				var len: float = sim.edges[i]["modules"] * Rules.S
				var decks: Array = vis["edge_decks"][i]
				for k in range(decks.size()):
					var base: Transform3D = vis["edge_base"][i][k]
					var d: Node3D = decks[k]
					d.visible = true
					var slide := eased if closing else 1.0 - eased
					d.position = base.origin + dir * len * slide - Vector3(0, 0.9 * slide, 0)
		"switch":                                         # RELAYS 3.0 (approved): two drawbridges on one hinge - the going
			for i in anim["closing"] + anim["opening"]:   # deck lifts into its pier, the coming one lowers out of its own
				var closing: bool = i in anim["closing"]
				var lift := eased if closing else 1.0 - eased
				var hinge := sim.exit_of(i, n["id"]) if sim.v3 else (c + ((sim.nodes[sim._other_end(i, n["id"])]["pos"] as Vector3) - c).normalized() * Rules.R)
				var out := ((sim.nodes[sim._other_end(i, n["id"])]["pos"] as Vector3) - c)
				out = Vector3(out.x, 0.0, out.z).normalized()
				var sg: Dictionary = sim.edges[i]["geo"]
				if BridgeRoute.routed(sg):                # ROUTED BRIDGES (CURVED MOTION, 0.31.6): the drawbridge unrolls along its
					var at_b: bool = sim.edges[i]["b"] == n["id"]   # route, chunk by chunk (BridgeRoute.pose_lift), not one
					var sdecks: Array = vis["edge_decks"][i]        # rigid slab on one hinge (it swung metres off a curve)
					for k in range(sdecks.size()):
						var sd: Node3D = sdecks[k]
						sd.visible = lift < 0.999
						BridgeRoute.pose_lift(sg, sd, vis["edge_base"][i][k], at_b, DRAWBRIDGE_UP * lift, SWITCH_TUCK * lift)
						sd.set_meta("lift", lift)
					continue
				var axis := out.cross(Vector3.UP).normalized()   # the far end rises
				var rot := Basis(axis, DRAWBRIDGE_UP * lift)
				var decks: Array = vis["edge_decks"][i]
				for k in range(decks.size()):
					var base: Transform3D = vis["edge_base"][i][k]
					var d: Node3D = decks[k]
					d.visible = lift < 0.999
					var t := Transform3D(rot * base.basis, hinge + rot * (base.origin - hinge))
					t.origin += out * -SWITCH_TUCK * lift  # and tucks back into the pier
					d.transform = t
		_:                                                # remote: dissolve and assemble
			for i in anim["closing"] + anim["opening"]:
				var closing: bool = i in anim["closing"]
				var k2 := eased if closing else 1.0 - eased
				var decks: Array = vis["edge_decks"][i]
				for k in range(decks.size()):
					var base: Transform3D = vis["edge_base"][i][k]
					var d: Node3D = decks[k]
					d.visible = true
					d.scale = Vector3(base.basis.get_scale().x, maxf(1.0 - k2, 0.02), 1.0 - 0.6 * k2)
					d.position = base.origin - Vector3(0, 6.0 * k2 * k2, 0)


# J4 SLICE 3: RELAY SETTLE. When a move ends (_relay_finish) the decks that just arrived overshoot by Juice.SETTLE_M at their
# tip and settle (Juice.settle_k, Juice.SETTLE_DUR): a rotation swings on a little past its stop with the turntable, a retract
# slides out a little past its socket, a switch's lowered drawbridge dips under level, a remote's assembled deck rises a
# little over. On the view clock of the replicated state (sim.time), so a guest sees it too. Reduced motion: none.
var _settles := {}                   # relay id -> {t0, kind, opening, delta, hold (>= 0: a strip frame's fixed u)}
var juice: Juice                     # main sets it (probe counters; the button pop)


func _settle_u(id: int) -> float:
	var st: Dictionary = _settles[id]
	if float(st["hold"]) >= 0.0:
		return float(st["hold"])
	return (sim.time - float(st["t0"])) / Juice.SETTLE_DUR


func _deck_tip(i: int, c: Vector3) -> float:
	## Edge i's deck: its farthest module origin from c (m, at least 2).
	var far := 2.0
	for t in vis["edge_base"].get(i, []):
		far = maxf(far, ((t as Transform3D).origin - c).length())
	return far


func _relay_settle(n: Dictionary, entry: Dictionary) -> void:
	var id: int = n["id"]
	var st: Dictionary = _settles[id]
	var u := _settle_u(id)
	if u >= 1.0 or sim.collapsed.get(id, false):
		_settle_end(id)
		return
	var k := Juice.settle_k(u)
	var c: Vector3 = n["pos"]
	match str(st["kind"]):
		"rotation":
			var delta: float = st["delta"]
			var tip := 2.0
			for i in st["opening"]:
				tip = maxf(tip, _deck_tip(int(i), c))
			var extra: float = signf(delta) * Juice.SETTLE_M / tip * k
			if entry["platform"] != null:
				(entry["platform"] as Node3D).rotation.y = -(_plat_angle.get(id, 0.0) + extra)
			for i in st["opening"]:
				if _collapsed.has(int(i)):
					continue
				var decks: Array = vis["edge_decks"][int(i)]
				for kk in range(decks.size()):
					(decks[kk] as Node3D).transform = _swing(vis["edge_base"][int(i)][kk], c, extra)
		"retract":
			for i in st["opening"]:
				i = int(i)
				if _collapsed.has(i):
					continue
				var rg: Dictionary = sim.edges[i]["geo"]
				var decks: Array = vis["edge_decks"][i]
				if BridgeRoute.routed(rg):
					var to_a: bool = sim.edges[i]["a"] == id
					for kk in range(decks.size()):   # past its socket: the way out of the relay (slide < 0)
						BridgeRoute.pose_slide(rg, decks[kk], vis["edge_base"][i][kk], (Juice.SETTLE_M if to_a else -Juice.SETTLE_M) * k, 0.0)
					continue
				var far: int = sim._other_end(i, id)
				var dir: Vector3 = (c - sim.nodes[far]["pos"]).normalized()
				for kk in range(decks.size()):
					var base: Transform3D = vis["edge_base"][i][kk]
					(decks[kk] as Node3D).position = base.origin - dir * Juice.SETTLE_M * k
		"switch":
			for i in st["opening"]:
				i = int(i)
				if _collapsed.has(i):
					continue
				var L := maxf(_deck_tip(i, c) - Rules.R, 2.0)
				var ang: float = -Juice.SETTLE_M / L * k   # under level, then home
				var sg: Dictionary = sim.edges[i]["geo"]
				var decks: Array = vis["edge_decks"][i]
				if BridgeRoute.routed(sg):
					var at_b: bool = sim.edges[i]["b"] == id
					for kk in range(decks.size()):
						BridgeRoute.pose_lift(sg, decks[kk], vis["edge_base"][i][kk], at_b, ang, 0.0)
					continue
				var hinge := sim.exit_of(i, id) if sim.v3 else (c + ((sim.nodes[sim._other_end(i, id)]["pos"] as Vector3) - c).normalized() * Rules.R)
				var out := ((sim.nodes[sim._other_end(i, id)]["pos"] as Vector3) - c)
				out = Vector3(out.x, 0.0, out.z).normalized()
				var rot := Basis(out.cross(Vector3.UP).normalized(), ang)
				for kk in range(decks.size()):
					var base: Transform3D = vis["edge_base"][i][kk]
					(decks[kk] as Node3D).transform = Transform3D(rot * base.basis, hinge + rot * (base.origin - hinge))
		_:
			for i in st["opening"]:
				i = int(i)
				if _collapsed.has(i):
					continue
				var decks: Array = vis["edge_decks"][i]
				for kk in range(decks.size()):
					var base: Transform3D = vis["edge_base"][i][kk]
					(decks[kk] as Node3D).position = base.origin + Vector3(0, Juice.SETTLE_M * 0.5 * k, 0)


func _settle_end(id: int) -> void:
	## Back on the rest transforms (as _relay_finish left them).
	var st: Dictionary = _settles[id]
	_settles.erase(id)
	if sim.collapsed.get(id, false):
		return
	if str(st["kind"]) == "rotation" and vis[id]["platform"] != null:
		(vis[id]["platform"] as Node3D).rotation.y = -_plat_angle.get(id, 0.0)
	for i in st["opening"]:
		i = int(i)
		if _collapsed.has(i):
			continue
		var decks: Array = vis["edge_decks"][i]
		for kk in range(decks.size()):
			(decks[kk] as Node3D).transform = vis["edge_base"][i][kk]
			if (decks[kk] as Node3D).has_meta("route_s0"):
				BridgeRoute.rest(decks[kk])


# J4 SLICE 3: READY TICK. An owned relay whose cooldown just ran out (not a capture, not the first frame): the cooldown arc
# swells and settles (Juice.READY_POP), a thin ring goes out in the seat colour, and the 3D button pops (Juice.ready_tick).
var _ready_was := {}                 # relay id -> [ready, owner] last frame
var _ready_pop := {}                 # relay id -> s since the tick (the arc's swell), or a strip frame's fixed u (key "hold")
var ready_hold := -1.0               # strip frames: the arc's swell held at this u


func _ready_tick(n: Dictionary, arc: MeshInstance3D, phase: String) -> void:
	var id: int = n["id"]
	var owner: String = n["owner"]
	var ready: bool = owner != "" and phase == "" and n["relay_cd"] <= 0.0 and not sim.is_relay_locked(id) and not sim.relay_held(id) and not sim.collapsed.get(id, false)
	var was: Array = _ready_was.get(id, [])
	_ready_was[id] = [ready, owner]
	if ready and not was.is_empty() and not bool(was[0]) and str(was[1]) == owner and not Juice.reduced():
		_ready_pop[id] = sim.time
		_pulse(n["pos"], Rules.seat_color(owner).lerp(Color.WHITE, 0.3), Rules.R + 0.6, 0.45)
		if juice:
			juice.ready_tick(id)
	if _ready_pop.has(id) or ready_hold >= 0.0:
		var u: float = ready_hold if ready_hold >= 0.0 else (sim.time - float(_ready_pop.get(id, sim.time))) / float(Juice.READY_POP["dur"])
		if u >= 1.0 or u < 0.0:
			_ready_pop.erase(id)
			arc.scale = Vector3.ONE
		else:
			arc.scale = Vector3(1, 0, 1) * (1.0 + float(Juice.READY_POP["amp"]) * Juice.pop_k(u)) + Vector3(0, 1, 0)


const DRAWBRIDGE_UP := deg_to_rad(82.0)   # the switch's deck pitch when fully raised into its pier
const SWITCH_TUCK := 1.2                    # m it slides back into the pier while it rises


func _build_arc(mesh: ImmediateMesh, r0: float, r1: float, frac: float) -> void:
	mesh.clear_surfaces()
	if frac <= 0.001:
		return
	var steps := maxi(3, int(48 * frac))
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in range(steps + 1):
		var a := -PI / 2.0 + TAU * frac * k / steps
		mesh.surface_add_vertex(Vector3(cos(a) * r0, 0.0, sin(a) * r0))
		mesh.surface_add_vertex(Vector3(cos(a) * r1, 0.0, sin(a) * r1))
	mesh.surface_end()


func _last_stand_warning(n: Dictionary) -> void:
	## Match feel (Daniele's phone test, 2026-09-28: "last stand ring is too in your face since we have already the
	## alert tag"): the alert tag (HudOverlay's danger symbol and its countdown) and the pulsing status line carry the
	## warning; the ring is only a thin, faint outline breathing slowly round the node that drops NEXT, and only that
	## node's decks blink, slowly. Rules.ls_ring_loud (debug) brings back the old ring - thick, bright, blinking faster
	## toward the drop on every warned node, every warned deck flashing.
	var id: int = n["id"]
	var warned: bool = sim.is_warned(id)
	# 2026-12-28 (Daniele: "make the platform neon blink, not adding new lights not on the model"): DepartFx blinks the platform's own
	# neon instead; the ring stays only for reduced motion, where nothing blinks
	var shown := warned and (Rules.ls_ring_loud or (ls_next(id) and Juice.reduced()))
	var loud := Rules.ls_ring_loud
	if not _warn_rings.has(id):
		if not shown:
			return
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_warn_rings[id] = mi
	var ring: MeshInstance3D = _warn_rings[id]
	ring.visible = shown
	if not warned:
		return
	var left: float = sim.drop_in(id) if sim.v3 else sim.last_stand_warn_t   # 0.18.4: each platform counts to its own drop
	var blink := 0.5 + 0.5 * sin(sim.time * (4.0 + 12.0 * (1.0 - clampf(left / Rules.LAST_STAND_WARNING, 0.0, 1.0))))
	if not loud:
		blink = 0.5 + 0.5 * sin(sim.time * Rules.LS_RING_BREATHE)
	if shown:
		ring.position = n["pos"] + Vector3(0, 0.3, 0)
		if loud:
			ring.mesh = _ring_mesh
			ring.material_override = Mats.glow(Rules.state_color("warn"), 0.9)
			ring.scale = Vector3.ONE * (Rules.R + 0.9)
			ring.transparency = 0.2 + 0.5 * blink
		else:
			ring.mesh = _thin_ring
			ring.material_override = Mats.glow(Rules.state_color("warn"), Rules.LS_RING_ALPHA)
			ring.scale = Vector3.ONE * (Rules.R + Rules.LS_RING_R)
			ring.transparency = 1.0 - (0.6 + 0.4 * blink)
	for link in sim.adj[id]:                        # threatened decks flash red (only the next drop's, unless loud)
		var edge_i: int = link[1]
		var flash := blink > 0.5 and (loud or ls_next(id) or ls_next(int(link[0])))   # (one answer per deck)
		var off: Material = Mats.light_color(TRIM_OFF, "trim_off")
		var mat: Material = Mats.light_color(Rules.state_color("warn")) if flash else off
		if _edge_light.get(edge_i, "") != "warn%d" % int(flash):
			_edge_light[edge_i] = "warn%d" % int(flash)
			for d in vis["edge_decks"][edge_i]:
				MapBuilder.set_lights(d, mat)


func ls_next(id: int) -> bool:
	## The Last Stand node(s) that actually drop next: the head of the ring's queue (the Very Last Stand reuses it),
	## or the one warned node of the legacy (v2) Last Stand.
	if not sim.is_warned(id) or sim.collapsed.get(id, false):
		return false
	if not sim.v3:
		return true
	return not sim.last_stand_queue.is_empty() and int(sim.last_stand_queue[0]) == id


func _decks() -> void:
	## Deck visibility: a deck exists while its state is current (or is in motion); _half_trims owns the lights.
	for i in range(sim.edges.size()):
		if _collapsed.has(i):
			continue
		var e: Dictionary = sim.edges[i]
		var ctrl: int = sim.edge_controller.get(i, -1)
		var moving := false
		if ctrl >= 0 and sim.nodes[ctrl]["relay_phase"] == "moving":
			moving = i in sim.nodes[ctrl]["moving_edges"]
		if moving:
			continue                                      # _relay_motion places and shows it
		var open := sim.is_edge_open(i)
		for d in vis["edge_decks"][i]:
			(d as Node3D).visible = open
		var gone := sim.demolished.has(i)                 # DEMOLISH-TAP: connectors A, B go (and come back) with deck X
		if gone != _conn_gone.get(i, false) and not sim.collapsed.get(e["a"], false) and not sim.collapsed.get(e["b"], false):
			_conn_gone[i] = gone
			for p in vis.get("edge_conn", {}).get(i, []):
				if is_instance_valid(p):
					(p as Node3D).visible = not gone
			for nid in [e["a"], e["b"]]:                  # a pass curve at an end is that end's connector: gone while
				if sim.pass_curve(nid):                   # either of its two decks is down
					var down := false
					for pair in sim.adj[nid]:
						down = down or sim.demolished.has(int(pair[1]))
					var piece = vis.get(nid, {}).get("platform")
					if piece is Node3D and is_instance_valid(piece):
						(piece as Node3D).visible = not down


# ------------------------------------------------------------------ falls
func _fall_horde(ev: Dictionary) -> void:
	## Units lost to a fall tumble into the void: Alpha 11 bodies, one per shown unit (a line pouring off a
	## lip loses fractions of a unit per step: they add up per seat until a whole body drops).
	if ev.get("pour", false):
		return                                            # walking off a lip: the line's own view drops them (0.18.7)
	var faction: String = ev["faction"]
	var seat: String = ev["seat"]
	var debt: float = _fall_debt.get(seat, 0.0) + Rules.shown_f(float(ev.get("units", 0.0)))
	var n := mini(int(debt), FLING_MAX_BODIES)
	_fall_debt[seat] = debt - int(debt)
	if ev.has("relay") and int(ev.get("edge", -1)) >= 0:
		for b in _spawn_bodies(faction, seat, ev["pts"], n):
			_relay_body(b[0], b[1], int(ev["relay"]), int(ev["edge"]))
		return
	if ev.has("monster"):                             # 0.19.0: a monster kicked them off the deck, sideways
		var pts: Array = ev["pts"]
		var along: Vector3 = ((pts[-1] as Vector3) - (pts[0] as Vector3)) * Vector3(1, 0, 1) if pts.size() >= 2 else Vector3.ZERO
		if along.length() < 0.01:
			along = _monster_dir(int(ev["monster"]))
		for b in _spawn_bodies(faction, seat, pts, n):
			_kick_body(b[0], b[1], along.normalized())
		return
	var wl := WorldLayer.active
	for b in _spawn_bodies(faction, seat, ev["pts"], n):
		var mi: MeshInstance3D = b[0]
		var tw := create_tween()
		tw.set_parallel(true)
		var spin := Vector3(randf_range(-2.5, 2.5), randf_range(-1.0, 1.0), randf_range(-2.5, 2.5))
		if wl != null:                                # WORLD PASS 2 (F1 / F2): a true 3D drop onto the floor, same
			var p0: Vector3 = b[1]                    # acceleration, no scaling, the splat where it hits
			var drop := wl.fall_depth(p0)
			var dur := 1.4 * sqrt(drop / FLING_DROP)
			var end := p0 + Vector3(randf_range(-1.5, 1.5), -drop, randf_range(-1.5, 1.5))
			tw.tween_property(mi, "position", end, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(mi, "rotation", mi.rotation + spin * dur / 1.4, dur)
			tw.chain().tween_callback(func():
				if is_instance_valid(wl):
					wl.land_body(end, seat)
				mi.queue_free())
			continue
		tw.tween_property(mi, "position", (b[1] as Vector3) + Vector3(randf_range(-1.5, 1.5), -FLING_DROP, randf_range(-1.5, 1.5)), 1.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(mi, "rotation", mi.rotation + spin, 1.4)
		tw.tween_property(mi, "scale", mi.scale * 0.7, 1.4)
		tw.chain().tween_callback(mi.queue_free)


# RELAYS TAKE THE GROUND AWAY (Daniele, 0.18.7: "it takes the ground away from under the feet, not pull
# the unit"): the sim drops every body on a going deck the moment its motion starts; the view lets each
# BRAWL body stand until the ground under it has gone - a retracting deck slides out from under it, far
# end first; a dissolving switch / remote deck sinks and thins, carrying it down a moment - then it drops
# straight down with a tumble. Nobody is pulled toward the relay. (A turning deck flings: _fling_horde.)
const RELAY_G := 30.0                # m/s2 once the ground is gone (the fall is as deep as FLING_DROP)


func _relay_body(mi: MeshInstance3D, p: Vector3, relay: int, edge: int) -> void:
	var n: Dictionary = sim.nodes[relay]
	var t0 := randf_range(0.08, 0.3)                  # a dissolving deck crumbles under them a beat apart
	if n["relay"] == "retract":                       # uncovered when the deck's far end has slid past it
		var line: Array = sim.deck_line(edge)
		var far: int = sim._other_end(edge, relay)
		var far_end: Vector3 = line[0] if sim.edges[edge]["a"] == far else line[-1]
		var dir: Vector3 = ((n["pos"] as Vector3) - (sim.nodes[far]["pos"] as Vector3)) * Vector3(1, 0, 1)
		dir = dir.normalized()
		var len: float = sim.edges[edge]["modules"] * Rules.S       # the slide _relay_motion plays
		var v := clampf(((p - far_end) * Vector3(1, 0, 1)).dot(dir) / maxf(len, 0.01), 0.0, 1.0)
		t0 = Rules.RELAY_MOVE * _unsmooth(v) + 0.04
	var sinks: bool = n["relay"] != "retract"
	var spin := Vector3(randf_range(-4.0, 4.0), randf_range(-1.5, 1.5), randf_range(-4.0, 4.0))
	var drift := Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))
	var start_rot := mi.rotation
	var start_scale := mi.scale
	var wl := WorldLayer.active
	var k_end := smoothstep(0.0, 1.0, t0 / Rules.RELAY_MOVE)
	var ride_end := -6.0 * k_end * k_end if sinks else 0.0
	var drop := wl.fall_depth(p + Vector3(0, ride_end, 0)) if wl != null else FLING_DROP   # F2: down to the floor
	var dur := t0 + sqrt(2.0 * drop / RELAY_G)
	var shrink := 0.0 if wl != null else 0.3          # with a floor: true 3D, the perspective shrinks it
	mi.position = p
	var tw := create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(mi):
			return
		var k := smoothstep(0.0, 1.0, minf(t, t0) / Rules.RELAY_MOVE)
		var ride := -6.0 * k * k if sinks else 0.0      # on the sinking deck (Fx._relay_motion's dissolve)
		var f := maxf(t - t0, 0.0)
		mi.position = p + drift * f + Vector3(0, ride - 0.5 * RELAY_G * f * f, 0)
		mi.rotation = start_rot + spin * f
		mi.scale = start_scale * (1.0 - shrink * clampf(f / 1.2, 0.0, 1.0)), 0.0, dur, dur)
	tw.tween_callback(func():
		if wl != null and is_instance_valid(wl) and is_instance_valid(mi):
			wl.land_body(mi.position, _seat_of(mi))
		mi.queue_free())


# MONSTER KICKS (Structures 2.1, 0.19.0): every body a monster meets on its deck is booted off the side -
# a hard sideways kick (either side), a little up and along, a fast tumble, then the drop into the void.
const KICK_SIDE := 9.0               # m/s off the deck's side
const KICK_UP := 5.0                 # m/s up: booted, not pushed


func _monster_dir(id: int) -> Vector3:
	for m in sim.monsters:
		if int(m["id"]) == id:
			return (m.get("dir", Vector3.FORWARD) as Vector3) * Vector3(1, 0, 1)
	return Vector3.FORWARD


func _kick_body(mi: MeshInstance3D, p: Vector3, along: Vector3) -> void:
	var side := along.cross(Vector3.UP).normalized() if along.length() > 0.01 else Vector3.RIGHT
	if randf() < 0.5:
		side = -side
	var vel := side * KICK_SIDE * randf_range(0.75, 1.3) + along * randf_range(1.0, 4.0)
	var up := KICK_UP * randf_range(0.8, 1.3)
	var g := 2.0 * (FLING_DROP + up * FLING_TIME) / (FLING_TIME * FLING_TIME)
	var start_rot := mi.rotation
	var spin := Vector3(randf_range(-9.0, 9.0), randf_range(-5.0, 5.0), randf_range(-9.0, 9.0))
	var start_scale := mi.scale
	var wl := WorldLayer.active
	var t_end := _hit_time(up, g, wl.fall_depth(p)) if wl != null else FLING_TIME   # F2: down to the floor
	var shrink := 0.0 if wl != null else 0.3
	mi.position = p
	var tw := create_tween()
	tw.tween_interval(randf_range(0.0, 0.08))
	tw.tween_method(func(t: float):
		if is_instance_valid(mi):
			mi.position = p + vel * t + Vector3(0, up * t - 0.5 * g * t * t, 0)
			mi.rotation = start_rot + spin * t
			mi.scale = start_scale * (1.0 - shrink * t / FLING_TIME), 0.0, t_end, t_end)
	tw.tween_callback(func():
		if wl != null and is_instance_valid(wl) and is_instance_valid(mi):
			wl.land_body(mi.position, _seat_of(mi))
		mi.queue_free())


static func _hit_time(up: float, g: float, drop: float) -> float:
	## when a body thrown up at `up` m/s under g m/s2 is `drop` m below its start (the floor: F1 / F2)
	return (up + sqrt(up * up + 2.0 * g * drop)) / g


func _seat_of(mi: MeshInstance3D) -> String:
	return str(mi.get_meta("seat", ""))


static func _unsmooth(v: float) -> float:
	## The u with smoothstep(0, 1, u) == v (the deck's eased slide), by bisection.
	var lo := 0.0
	var hi := 1.0
	for i in range(14):
		var m := (lo + hi) * 0.5
		if m * m * (3.0 - 2.0 * m) < v:
			lo = m
		else:
			hi = m
	return (lo + hi) * 0.5


# Rotation relays (Daniele, 0.18.3: "when a rotating bridge turns all units that are on it are shaken
# down into the void as if the fall due to centrifugal power"): every body is thrown off the deck -
# outward, away from the pivot along the deck, plus a sideways kick the way the deck turns - arcs up a
# little, tumbles and drops FLING_DROP m into the void over FLING_TIME s.
const FLING_TIME := 1.3
const FLING_DROP := 26.0             # as deep as a fall (_fall_horde)
const FLING_OUT := 8.0               # m/s outward; grows with the distance from the pivot (centrifugal)
const FLING_SIDE := 6.5              # m/s sideways, the way the deck turns
const FLING_UP := 3.5                # m/s up: the shake throws them before they drop
const FLING_MAX_BODIES := 120        # BRAWL: one Alpha 11 body per shown unit, up to this


func _fling_horde(ev: Dictionary) -> void:
	## Flings Alpha 11 creature bodies - one per shown unit, three across like UnitView's column - never goo.
	var pts: Array = ev.get("pts", [])
	if pts.is_empty():
		return
	var faction: String = ev["faction"]
	var seat: String = ev["seat"]
	var centre: Vector3 = ev["centre"]
	var turn: float = ev.get("turn", 1.0)
	for b in _spawn_bodies(faction, seat, pts, clampi(int(ev.get("units", 1)), 1, FLING_MAX_BODIES)):
		_fling_body(b[0], b[1], centre, turn, (b[0] as MeshInstance3D).scale * 0.7)


func _spawn_bodies(faction: String, seat: String, pts: Array, n: int) -> Array:
	## BRAWL: n Alpha 11 bodies laid along the lost stretch three across, as UnitView draws a column
	## (owner-coloured creature, UnitView's glow). Returns [[MeshInstance3D, start position]].
	var out := []
	var body := _body_for(faction)
	if body.is_empty() or pts.is_empty() or n <= 0:
		return out
	var mat := _body_mat_for(faction, seat, body[2])
	var line := _polyline(pts)
	var across := Rules.look_across(faction)                # FACTION LOOK, as UnitView lays the column
	var lane_w := UnitView.LANE * Rules.look_size(faction)
	var rows := int(ceil(n / float(across)))
	for j in range(n):
		var row := int(j / float(across))
		var col := j % across
		var at := _along(line, 0.0 if rows <= 1 else float(row) / float(rows - 1))
		var side: Vector3 = (at[1] as Vector3).cross(Vector3.UP).normalized()
		var row_size := mini(across, n - row * across)
		var p: Vector3 = (at[0] as Vector3) + side * (col - (row_size - 1) * 0.5) * lane_w + Vector3(0, 0.08, 0)
		var mi := MeshInstance3D.new()
		mi.mesh = body[0]
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * float(body[1])
		mi.rotation.y = Rules.heading(Rules.front_dir()) + UnitView.MODEL_YAW + randf_range(-0.5, 0.5)
		mi.position = p
		mi.set_meta("seat", seat)                     # the floor splat's colour when it lands (WorldLayer.land_body)
		add_child(mi)
		out.append([mi, p])
	return out


func _fling_body(mi: MeshInstance3D, p: Vector3, centre: Vector3, turn: float, end_scale: Vector3) -> void:
	## One flung body: a ballistic arc (outward + sideways + a little up, then gravity to FLING_DROP m
	## below at FLING_TIME) with a tumble. The deck turns by -angle about UP (_relay_motion), so a
	## point on it moves along -turn * (UP x r).
	var r := (p - centre) * Vector3(1, 0, 1)
	var radius := r.length()
	var out := r / radius if radius > 0.01 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	var kick := Vector3.UP.cross(out) * -turn
	var reach := clampf(radius / 12.0, 0.6, 2.0)        # farther from the pivot = thrown harder
	var vel := out * FLING_OUT * reach * randf_range(0.8, 1.2) + kick * FLING_SIDE * reach * randf_range(0.7, 1.3) \
			+ Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
	var up := FLING_UP * randf_range(0.7, 1.3)
	var g := 2.0 * (FLING_DROP + up * FLING_TIME) / (FLING_TIME * FLING_TIME)
	var start_rot := mi.rotation
	var spin := Vector3(randf_range(-7.0, 7.0), randf_range(-4.0, 4.0), randf_range(-7.0, 7.0))
	var start_scale := mi.scale
	var wl := WorldLayer.active
	var t_end := _hit_time(up, g, wl.fall_depth(p)) if wl != null else FLING_TIME   # F2: down to the floor
	var to_scale := start_scale if wl != null else end_scale                         # true 3D: no scaling
	mi.position = p
	var tw := create_tween()
	tw.tween_interval(randf_range(0.0, 0.18))           # shaken off, not launched as one block
	tw.tween_method(func(t: float):
		if is_instance_valid(mi):
			mi.position = p + vel * t + Vector3(0, up * t - 0.5 * g * t * t, 0)
			mi.rotation = start_rot + spin * t
			mi.scale = start_scale.lerp(to_scale, t / FLING_TIME), 0.0, t_end, t_end)
	tw.tween_callback(func():
		if wl != null and is_instance_valid(wl) and is_instance_valid(mi):
			wl.land_body(mi.position, _seat_of(mi))
		mi.queue_free())


func _body_for(faction: String) -> Array:
	## The approved Alpha 11 unit model (assets/units/<faction>.glb, loaded as UnitView loads it).
	if not _body.has(faction):
		_body[faction] = []
		var scene: PackedScene = load("res://assets/units/%s.glb" % faction) if Rules.FACTIONS.has(faction) else null
		if scene:
			var root: Node = scene.instantiate()
			for mi in root.find_children("*", "MeshInstance3D", true, false):
				var mesh: Mesh = (mi as MeshInstance3D).mesh
				var aabb := mesh.get_aabb()
				var src := mesh.surface_get_material(0) as BaseMaterial3D
				_body[faction] = [mesh, UnitView.UNIT_SIZE * Rules.look_size(faction) / maxf(maxf(aabb.size.x, aabb.size.z), 0.001),
						src.albedo_texture if src else null]
				break
			root.free()
	return _body[faction]


func _body_mat_for(faction: String, seat: String, tex: Texture2D) -> Material:
	var goo := Rules.goo_look()
	var key := "%s|%s%s" % [faction, seat, "|goo" if goo else ""]
	if not _body_mat.has(key):
		if tex:
			var m: ShaderMaterial = (Mats.creature(faction, seat, tex) as ShaderMaterial).duplicate()
			UnitView.style(m, faction, seat, goo)          # UnitView's column look (GOO: race colour, player rim)
			_body_mat[key] = m
		else:
			_body_mat[key] = Mats.goo(seat)
	return _body_mat[key]


static func _polyline(pts: Array) -> Array:
	## [points, cumulative lengths] of the flung stretch.
	var cum := [0.0]
	for i in range(1, pts.size()):
		cum.append(float(cum[-1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	return [pts, cum]


static func _along(line: Array, u: float) -> Array:
	## [position, unit direction] at fraction u of the polyline.
	var pts: Array = line[0]
	var cum: Array = line[1]
	if pts.size() < 2 or float(cum[-1]) <= 0.001:
		return [pts[0], Vector3.RIGHT]
	var d: float = u * float(cum[-1])
	for i in range(1, pts.size()):
		if d <= float(cum[i]) or i == pts.size() - 1:
			var a: Vector3 = pts[i - 1]
			var b: Vector3 = pts[i]
			var seg: float = maxf(float(cum[i]) - float(cum[i - 1]), 0.001)
			return [a.lerp(b, clampf((d - float(cum[i - 1])) / seg, 0.0, 1.0)), (b - a).normalized()]
	return [pts[-1], Vector3.RIGHT]


func _waterfall(seat: String, radius: float, seconds: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.22
	m.height = 0.44
	m.radial_segments = 6
	m.rings = 3
	m.material = Mats.goo(seat)                       # "" = neutral goo, like a neutral river
	p.mesh = m
	p.amount = 90
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.15
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = radius
	p.emission_ring_inner_radius = radius * 0.85
	p.emission_ring_height = 0.2
	p.direction = Vector3(0, -1, 0)
	p.spread = 25.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -14.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	p.emitting = true
	var timer := get_tree().create_timer(seconds + 2.0)
	timer.timeout.connect(p.queue_free)
	return p


func _collapse(node_id: int, from := "", launch := false) -> void:
	## Last Stand destruction: the platform and every deck it still has fall away; decks break into
	## the kit's fragment pieces, goo pours over the rim all the way round (waterfall board E).
	## `from` is the owner before the drop (the sim has already cleared it): the goo's colour.
	var n: Dictionary = sim.nodes[node_id]
	if launch:
		depart.launched(node_id, from)
	var falling: Array = vis[node_id]["parts"].duplicate()
	var rising := []                                   # LAST STAND = QUOTA: the platform flies to orbit instead
	if launch:
		rising = falling
		falling = []
	for i in _pier_neon:
		for end in range(2):
			if _pier_neon[i][end] != null and sim.edges[i]["b" if end == 1 else "a"] == node_id:
				falling.append(_pier_neon[i][end])
	for key in ["build_rings", "warn_rings", "cool_arcs"]:
		var dict: Dictionary = get(("_" + key))
		if dict.has(node_id):
			(dict[node_id] as Node3D).visible = false
	var frags := []                                    # the fall pieces made here: freed once they have fallen
	var decks := 0                                      # visible deck modules going down (the fragment budget)
	for i in range(sim.edges.size()):
		if (sim.edges[i]["a"] == node_id or sim.edges[i]["b"] == node_id) and not _collapsed.has(i):
			for d in vis["edge_decks"][i]:
				decks += 1 if (d as Node3D).visible else 0
	# match feel (view audit): a drop used to instance 6 fragment GLBs per module (~48 in one frame) and keep them
	# all, hidden; at most Rules.LS_FRAGMENTS now, spread over the modules
	var per := clampi(floori(float(Rules.LS_FRAGMENTS) / maxf(decks, 1.0)), 1, _frag_names.size())
	for i in range(sim.edges.size()):
		if sim.edges[i]["a"] == node_id or sim.edges[i]["b"] == node_id:
			if _collapsed.has(i):
				continue
			_collapsed[i] = true
			var mech = vis.get("edge_mech", {}).get(i)     # the relay bridge's posts and signs go with the bridge, whichever end left
			if is_instance_valid(mech):
				rising.erase(mech)
				falling.erase(mech)
				_drop_mech(mech)
			for g in _ghosts.get(i, []):
				(g as Node3D).visible = false
			if vis["conduits"].has(i):
				(vis["conduits"][i] as Node3D).visible = false
			if sim.breaking.has(i):                        # THE WAVE (0.22.3): the deck breaks outward from this
				_break_per[i] = per                        # end, module by module (_deck_break events follow)
				continue
			for d in vis["edge_decks"][i]:                 # (a deck already gone with its other end, or a late
				var deck := d as Node3D                    # join's catch-up: it falls whole, as before)
				if not deck.visible:
					continue
				deck.visible = false
				_deck_frags(deck, per, falling, frags)
	(rising if launch else falling).append_array(_goo.falling(node_id))   # TERRITORY: GOO - the goo goes with its platform
	for pid in vis.get("plazas", {}):                  # maps 3.0: a plaza goes when its last socket goes
		var pz: Dictionary = vis["plazas"][pid]
		if node_id in pz["members"] and pz["node"] and (pz["members"] as Array).all(func(m): return sim.collapsed.get(m, false)):
			(rising if launch else falling).append(pz["node"])
	if launch:
		_fall_pieces(falling, frags)                   # the piers and decks still fall: only the platform launches
		_launch(n["pos"], rising, from)
		return
	var wf := _waterfall(from, Rules.R, 1.8)
	wf.amount = 220
	wf.position = n["pos"] + Vector3(0, 0.2, 0)
	add_child(wf)
	_fall_pieces(falling, frags)


func _launch(pos: Vector3, rising: Array, seat: String) -> void:
	## LAST STAND = QUOTA (demo bd016a0d; Daniele 2026-11-15: "straight up and leaves the screen past the top edge"): the
	## platform climbs Rules.QUOTA_LAUNCH_RISE m in Rules.QUOTA_LAUNCH_TIME s, easing in like a lift-off, on a thruster flame and
	## a smoke trail in the owner's SEAT neon (neutral grey; COLOUR RULE: neon = seat). No river-world assets.
	var col: Color = Rules.seat_color(seat) if seat != "" else Color(0.62, 0.65, 0.68)
	MapBatch.release(rising)
	_neon_merge.release(rising)
	var dur := Rules.QUOTA_LAUNCH_TIME
	var rise := Rules.QUOTA_LAUNCH_RISE
	var tw := create_tween()
	tw.set_parallel(true)
	for p in rising:
		var node3d := p as Node3D
		if not is_instance_valid(node3d):
			continue
		tw.tween_property(node3d, "position:y", node3d.position.y + rise, dur).set_delay(0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	var rocket := Node3D.new()                         # the thruster rides under the platform
	rocket.position = pos + Vector3(0, -0.6, 0)
	add_child(rocket)
	var flame := DepartFx.flame(col)
	flame.scale = Vector3(1, 0.2, 1)
	rocket.add_child(flame)
	var trail := DepartFx.puffs(130, 1.3, col.lerp(Color(0.66, 0.68, 0.72), 0.88), 0.24)   # world-space smoke: it stays behind
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = Rules.R * 0.22
	trail.direction = Vector3.DOWN
	trail.spread = 14.0
	trail.initial_velocity_min = 2.0
	trail.initial_velocity_max = 5.0
	trail.position = Vector3(0, -11.0, 0)
	trail.emitting = true
	rocket.add_child(trail)
	tw.tween_property(flame, "scale", Vector3(1, 1, 1), 0.15)
	tw.tween_property(rocket, "position:y", rocket.position.y + rise, dur).set_delay(0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.chain().tween_callback(func():
		for p in rising:
			if is_instance_valid(p):
				(p as Node3D).visible = false
		trail.emitting = false
		flame.visible = false)
	get_tree().create_timer(dur + 1.4).timeout.connect(rocket.queue_free)


func _deck_frags(deck: Node3D, per: int, falling: Array, frags: Array) -> void:
	## A deck module breaks into `per` of the kit's fall pieces, laid where it was.
	for k in range(per):
		var frag: String = _frag_names[floori(float(k * _frag_names.size()) / per)]
		var piece := MapBuilder.put(world, "Deck_S_Frag_" + frag, deck.position, deck.rotation.y, deck.scale.x)
		falling.append(piece)
		frags.append(piece)
		if ArenaA.has("road"):                         # the old kit's cream pieces in the new roads' steel (2026-12-28)
			for mi in piece.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = _frag_steel()


static var _steel_mat: StandardMaterial3D


static func _frag_steel() -> StandardMaterial3D:
	if _steel_mat == null:
		_steel_mat = ArenaA.grey(0.2, "frag_steel")
		_steel_mat.albedo_color = Color(0.17, 0.19, 0.22)
	return _steel_mat


func _drop_mech(mech: Node3D) -> void:
	MapBatch.release([mech])
	var tw := create_tween()
	tw.tween_property(mech, "position:y", mech.position.y - 26.0, 1.5).set_delay(0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(mech.hide)


func _fall_pieces(falling: Array, frags: Array) -> void:
	## The Last Stand fall: every piece tumbles 26 m down over 1.5 s (a little staggered), then hides; the
	## fragments made for it are freed (the map's own pieces stay, hidden: vis still holds them).
	MapBatch.release(falling)                          # Alpha 21: batched pieces and merged neon draw themselves to fall
	_neon_merge.release(falling)
	var tw := create_tween()
	tw.set_parallel(true)
	for p in falling:
		var node3d := p as Node3D
		if not is_instance_valid(node3d):
			continue
		var spin := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 1.4
		var delay := randf_range(0.0, 0.35)
		tw.tween_property(node3d, "position:y", node3d.position.y - 26.0, 1.5).set_delay(delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(node3d, "rotation", node3d.rotation + spin, 1.5).set_delay(delay).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		for p in falling:
			if is_instance_valid(p):
				(p as Node3D).visible = false
		for p in frags:
			if is_instance_valid(p):
				(p as Node).queue_free())


func _deck_break(ei: int, node_id: int, to: float, done: bool) -> void:
	## THE WAVE (0.22.3, Daniele: "they break as if in a wave starting from the node every 1/2 sec"): the sim's
	## break on deck ei has reached `to` m from node_id's rim exit - every module whose middle it passed drops
	## now, breaking into fall pieces like the whole deck used to (bodies on it fell with the sim's segment).
	## `done`: the ends met - whatever is left of the deck goes too.
	if ei < 0 or ei >= sim.edges.size() or not vis["edge_decks"].has(ei):
		return
	var line := sim.deck_line(ei)
	if line.is_empty():
		return                                        # a plaza link has no deck to break
	var e: Dictionary = sim.edges[ei]
	var end_pt: Vector3 = line[0] if e["a"] == node_id else line[-1]
	var far_pt: Vector3 = line[-1] if e["a"] == node_id else line[0]
	var axis := (far_pt - end_pt)
	axis.y = 0.0
	axis = axis.normalized()
	var falling := []
	var frags := []
	var per: int = _break_per.get(ei, 1)
	for d in vis["edge_decks"][ei]:
		var deck := d as Node3D
		if not deck.visible:
			continue
		var centre: Vector3 = deck.position + deck.transform.basis.x * (float(deck.get_meta("deck_len", Rules.S)) * 0.5)   # local +X runs along the deck (basis.x carries the stretch)
		var dist := (centre - end_pt).dot(axis)
		if not done and dist > to:
			continue
		deck.visible = false
		_deck_frags(deck, per, falling, frags)
	if done:
		_break_per.erase(ei)
	if not falling.is_empty():
		_fall_pieces(falling, frags)


# ------------------------------------------------------------------ neon: half-bridge trims, pier stripes
# BRAWL (Daniele: "bridges need to follow Alpha 11's idea of neon lighting up half the bridge connected
# to a node"): every deck carries two neon strips along its edges; the half nearest each node glows in
# that node's owner colour (neutral amber), like Alpha 11's bridge_trims, and the kit's own deck lights
# are dimmed. Daniele (0.18.5): "sockets miss the neon stripe on top like normal bridge (please add),
# same neon stripe should be added at the edge of nodes for consistent look" - the strips continue over
# every pier to the platform edge (RIM_R). The rim stripe that ran round the platform in the owner's colour went
# in WP4b (Daniele 2026-11-27: "remove the painted halo around a conquered vat"; a subtler effect comes later).
# Geometry is static and built once: one mesh per deck half (both strips, ramps included), per pier
# (both strips); only materials (shared, per colour) and visibility change.
var _trims := {}             # edge -> [deck half a, deck half b] MeshInstance3D (null: no deck)
var _trim_state := {}        # edge -> [show, owner_a, owner_b] last applied
var _pier_neon := {}         # edge -> [pier a, pier b] MeshInstance3D (null: no pier stripe there)
var _pier_key := {}          # edge * 2 + end -> colour key last applied
var _neon_built := false
var _neon_merge := MapBatch.Merge.new()   # Alpha 21: trims and stripes drawn merged per colour (map_batch.gd)
const NEUTRAL_TRIM := Color("ffad51")   # Alpha 11's neutral bridge trim
const TRIM_OFF := Color(0.12, 0.14, 0.16)   # the kit's deck lights, dimmed under the trims
const TRIM_Y := 0.1                  # strip centre above the deck plate
const TRIM_HW := 0.07                # half width (0.14 m strip)
const TRIM_HH := 0.035               # half height (0.07 m)
const TRIM_MID_GAP := 0.15           # each half stops this short of the middle (Alpha 11's split)
const RIM_R := Rules.R - 0.25        # where a pier stripe starts: the dark band between the plate ring and the edge (5.75 at R 6; follows R)


func _trim_off() -> float:
	return Rules.W * 0.42            # strip offset from the deck centre line


func _build_neon() -> void:
	_neon_built = true
	var off := _trim_off()
	for i in range(sim.edges.size()):
		var e: Dictionary = sim.edges[i]
		var line: Array = sim.deck_line(i)
		if line.size() < 4:
			continue
		# deck halves: split the deck (pier end to pier end, ramps included) at half its length
		var deck: Array = line.slice(1, line.size() - 1)
		var total := 0.0
		for k in range(1, deck.size()):
			total += (deck[k] as Vector3).distance_to(deck[k - 1])
		var plan: Vector3 = ((line[-1] as Vector3) - (line[0] as Vector3)) * Vector3(1, 0, 1)
		var side := plan.normalized().cross(Vector3.UP).normalized()
		var routed := BridgeRoute.routed(e["geo"])
		var halves := [null, null]
		if total > 2.0 * TRIM_MID_GAP + 0.1:
			for h in range(2):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				var a0 := 0.0 if h == 0 else total / 2.0 + TRIM_MID_GAP
				var a1 := total / 2.0 - TRIM_MID_GAP if h == 0 else total
				var run := 0.0
				for k in range(1, deck.size()):
					var p: Vector3 = deck[k - 1]
					var q: Vector3 = deck[k]
					var seg := p.distance_to(q)
					var lo := maxf(a0, run)
					var hi := minf(a1, run + seg)
					if hi - lo > 0.01:
						var u0 := p.lerp(q, (lo - run) / seg)
						var u1 := p.lerp(q, (hi - run) / seg)
						var sd0 := side                   # ROUTED BRIDGES: square to this segment (a curved deck)
						if routed:
							sd0 = ((q - p) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP).normalized()
						for sgn in [1.0, -1.0]:
							var o: Vector3 = sd0 * off * sgn + Vector3(0, TRIM_Y, 0)
							_bar(st, u0 + o, u1 + o, sd0)
					run += seg
				halves[h] = _neon_mesh(st, Vector3.ZERO)
		_trims[i] = halves
		# pier stripes: from the platform edge (RIM_R) along the pier to the deck, at the same offsets
		var piers := [null, null]
		for end in range(0 if routed else 2):        # (ROUTED BRIDGES: no piers, the trims run rim to rim)
			var nid: int = e["a"] if end == 0 else e["b"]
			var n: Dictionary = sim.nodes[nid]
			if n["plaza"] >= 0 or vis[nid]["platform"] == null or n.get("node_kind", "") == "junction":   # JUNCTION: no rim
				continue
			var c: Vector3 = n["pos"]
			var x: Vector3 = line[0] if end == 0 else line[-1]
			var d_end: Vector3 = line[1] if end == 0 else line[-2]
			var u := (d_end - x) * Vector3(1, 0, 1)
			var reach := u.length()
			u = u.normalized() if reach > 0.001 else (plan.normalized() * (1.0 if end == 0 else -1.0))
			var sd := u.cross(Vector3.UP).normalized()
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var any := false
			for sgn in [1.0, -1.0]:
				var t0 := _rim_cross(c, x, u, off * sgn)
				var q0: Vector3 = x + sd * off * sgn + u * t0
				if reach - (t0 - TRIM_HW) > 0.05:
					var y := Vector3(0, TRIM_Y, 0)
					_bar(st, q0 - u * TRIM_HW + y - c, x + sd * off * sgn + u * reach + y - c, sd)
					any = true
			if any:
				piers[end] = _neon_mesh(st, c)
		_pier_neon[i] = piers
	# (no platform rim stripe: WP4b, Daniele 2026-11-27 "remove the painted halo around a conquered vat")


func _neon_mesh(st: SurfaceTool, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.visible = false
	add_child(mi)
	_neon_merge.host = self
	_neon_merge.add(mi)
	return mi


static func _rim_cross(c: Vector3, origin: Vector3, axis: Vector3, off: float) -> float:
	## Along the line origin + side * off + axis * t (plan), the t where it leaves the RIM_R
	## circle (the far root); 0 when it misses.
	var w := (origin + axis.cross(Vector3.UP).normalized() * off - c) * Vector3(1, 0, 1)
	var b := w.dot(axis)
	var disc := b * b - (w.dot(w) - RIM_R * RIM_R)
	return -b + sqrt(disc) if disc >= 0.0 else 0.0


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	## One face; Godot's front faces wind clockwise seen from outside, whatever order a-d come in.
	st.set_normal(n)
	var flip := (b - a).cross(c - a).dot(n) > 0.0
	st.add_vertex(a)
	st.add_vertex(c if flip else b)
	st.add_vertex(b if flip else c)
	st.add_vertex(a)
	st.add_vertex(d if flip else c)
	st.add_vertex(c if flip else d)


static func _bar(st: SurfaceTool, p0: Vector3, p1: Vector3, side: Vector3) -> void:
	## A neon strip from p0 to p1 (centre line), TRIM_HW wide along `side`, TRIM_HH high; no bottom.
	var x := (p1 - p0).normalized()
	var up := side.cross(x).normalized()
	var s := side * TRIM_HW
	var u := up * TRIM_HH
	_quad(st, p0 - s + u, p0 + s + u, p1 + s + u, p1 - s + u, up)
	_quad(st, p0 + s - u, p1 + s - u, p1 + s + u, p0 + s + u, side)
	_quad(st, p0 - s - u, p0 - s + u, p1 - s + u, p1 - s - u, -side)
	_quad(st, p0 - s - u, p0 + s - u, p0 + s + u, p0 - s + u, -x)
	_quad(st, p1 - s - u, p1 - s + u, p1 + s + u, p1 + s - u, x)


func _brawl_color(owner: String) -> Color:
	if owner == "":
		return Rules.NEUTRAL * 0.8 if Look.v2 else NEUTRAL_TRIM   # vat-neon round 2: unowned = neutral grey-blue (the orange Alpha 11 trim read as a colour on the cream decks)
	return Rules.seat_color(owner)


func _deck_color(owner: String) -> Color:
	## calm-pass C: deck halves and pier stripes neutral (WP4b: no platform rim either)
	return NEUTRAL_TRIM if Calm.colour() else _brawl_color(owner)


func _half_trims() -> void:
	## BRAWL deck halves: shown while the deck is open, each half in its end's owner colour.
	var on := not Rules.goo_look()                    # GOO: GooTerritory covers the halves
	for i in _trims:
		var e: Dictionary = sim.edges[i]
		var show: bool = on and not _collapsed.has(i) and sim.is_edge_open(i)
		if show and str(e.get("proto", "")) == "ferry" and sim.ferry_edge_out(i):   # the moving bridge took its lights along
			show = false
		var oa: String = sim.nodes[e["a"]]["owner"]
		var ob: String = sim.nodes[e["b"]]["owner"]
		var last: Array = _trim_state.get(i, [])
		if not last.is_empty() and last[0] == show and last[1] == oa and last[2] == ob:
			continue                                      # geometry is static: only show/owners change it
		_trim_state[i] = [show, oa, ob]
		_neon_merge.dirty = true
		for h in range(2):
			var mi = _trims[i][h]
			if mi == null:
				continue
			(mi as MeshInstance3D).visible = show
			if show:
				(mi as MeshInstance3D).material_override = Mats.light_color(_deck_color(oa if h == 0 else ob))


func _neon() -> void:
	## Pier stripes (see the section note): in the end node's owner colour. A dropped
	## node's stripes fall with it (_collapse): they are left alone from then on.
	var goo := Rules.goo_look()                       # TERRITORY: GOO - no stripes, GooTerritory instead
	for i in _pier_neon:
		var e: Dictionary = sim.edges[i]
		for end in range(2):
			var mi = _pier_neon[i][end]
			var nid: int = e["a"] if end == 0 else e["b"]
			if mi == null or sim.collapsed.get(nid, false):
				continue
			var key: String = sim.nodes[nid]["owner"]
			var bare: bool = RelayLook.bare(sim, i) and not bool((_trim_state.get(i, [true]) as Array)[0])   # (Dynamo relays: no stripes where no bridge lies)
			var mark := key + ("|goo" if goo else "") + ("|bare" if bare else "")
			if _pier_key.get(i * 2 + end, "?") == mark:
				continue
			_pier_key[i * 2 + end] = mark
			_neon_merge.dirty = true
			(mi as MeshInstance3D).visible = not goo and not bare
			(mi as MeshInstance3D).material_override = Mats.light_color(_deck_color(key))
