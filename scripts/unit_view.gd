class_name UnitView
extends Node3D
## BRAWL mode look (Daniele, Alpha 14: "for the non-bridge-fight mode remove the ooze goo and go
## back to actually sending models of units like we did in Alpha 11 - two distinct modes that look
## and feel different"). Every send is a column of the approved faction creature models
## (assets/units/<faction>.glb, Alpha 11's own meshes, unmodified), three across like Alpha 11's
## default formation, one model per unit as the player counts them (Rules.shown). The model's body
## takes its OWNER's colour (the creature shader's hue shift, as the goo hordes do) so three players
## on the same faction never look alike (Alpha 14 playtest), and stands on a disc in that colour.
## Garrisons don't loiter round the vat: the platform neon shows the owner. Drawn with one
## MultiMesh per faction x seat plus one for the discs, rebuilt every frame.
## Perf pass (2026-09-28, audit B1 - the #1 view cost): each MultiMesh's frame goes into preallocated typed arrays
## (Batch), nothing allocated per body; a column works out its key and colours once, and each body finds its path
## segment by a short walk for its three samples (Sim.sample's own sums).
## TERRITORY: GOO (Rules.goo_territory, 0.18.7 - the goo readability round 3, renders_r3 S1-S4, S9):
## the body keeps its RACE colour (the approved texture, no hue shift) and the player colour moves to a
## rim glow (the shader's rim with accent := seat colour, gain GOO_RIM_GAIN) - goo = player, body = race,
## and two seats on one faction still read apart. No discs: the goo under the column is the owner.

const UNIT_SIZE := 1.3               # metres across a creature (readable at full-map zoom)
const ACROSS := 3                    # Alpha 11's default formation
const LANE := 0.95                   # metres between the columns
const MAX_PER_HORDE := 200           # Alpha 11 drew every body
const MODEL_YAW := PI / 2.0          # the models face +Z; the path heading is kit +X
# ALPHA 11'S TROOP ANIMATION (game.gd draw loop + unit.gdshader, Daniele Alpha 16: "animations matching
# Alpha 11"): every body hops on an 8 rad/s wave with its own phase (j * 0.618 + order * 0.137), only
# upward, rolls +-0.07 rad on the same wave, squashes and stretches 11 % (40 % of that for Ember and
# Solar), and faces the camera three-quarters (0.65 rad) toward the side it is travelling - it never
# turns its back along the path.
const WAVE := 8.0
const HOP := 0.087 * UNIT_SIZE       # Alpha 11: 0.052 on a 0.6-unit body
const ROLL := 0.07
const SQUASH := 0.11
const TURN := 0.65
# FACE TRAVEL (Daniele 2026-11-06, Alpha 24 units: "units should face the direction they go"): a body looks along its
# path heading. The Alpha 11 camera three-quarter (TURN) stays only for a body with no heading.
const FACE_TRAVEL := true
const SOFTNESS := {"ember": 0.4, "solar": 0.4}
# Through the door (Daniele, Alpha 17: "units entering the building just clip"): over the last DOOR m
# of the route a body shrinks and dips into the doorway, and a body leaving grows out of it the same
# way, so a column pours in and out instead of popping.
const DOOR := 1.6
const GOO_RIM_GAIN := 4.0            # the experiment's S8/S9 player rim (race rim: the shader's 2.2)
const GOO_SELF_GLOW := 0.2           # emission = rim + body * 0.2 (NEON: 0.45)
const BEND := 1.0                    # metres either side a body reads its heading over (corners)

var _mesh := {}                      # faction -> Mesh
var _tex := {}                       # faction -> albedo Texture2D
var _scale := {}                     # faction -> uniform scale to UNIT_SIZE
var _mm := {}                        # "faction|seat" -> MultiMeshInstance3D
var _xf := {}                        # "faction|seat" -> Batch: this frame's bodies
var _ghost_seed := {}                # "faction|seat|g" -> its flicker seed (SkillFx.ghost_alpha)


class Batch:
	## One MultiMesh's instances this frame: transforms (and colours for the discs) kept in preallocated typed arrays,
	## handed over at flush. (Measured windowed, 1,200 bodies + discs: the old Array of Transform3D / [Transform3D,
	## Color] pairs 648 us, one packed buffer + multimesh_set_buffer 484 us - GDScript's twelve float stores cost more
	## than the calls they save - these arrays 335 us.)
	var xf: Array[Transform3D] = []
	var col := PackedColorArray()
	var colours := false
	var n := 0

	func _init(c: int, with_colours := false) -> void:
		colours = with_colours
		xf.resize(c)
		if colours:
			col.resize(c)

	func put(t: Transform3D) -> void:
		if n >= xf.size():
			xf.resize(nearest_po2(n + 1))
		xf[n] = t
		n += 1

	func put_col(t: Transform3D, c: Color) -> void:
		if n >= xf.size():
			xf.resize(nearest_po2(n + 1))
			col.resize(xf.size())
		xf[n] = t
		col[n] = c
		n += 1

	func flush(mm: MultiMesh) -> void:
		if n > mm.instance_count:                        # grow rather than drop (every slot is rewritten below)
			mm.instance_count = nearest_po2(n)
		for i in range(n):
			mm.set_instance_transform(i, xf[i])
		if colours:
			for i in range(n):
				mm.set_instance_color(i, col[i])
		mm.visible_instance_count = n


var _pour := {}                      # horde id -> {"L", "head", "t", "count"} while its column walks in
var _seen := {}                      # horde ids drawn this frame (the rest are dropped from _pour)
var _goo := false                    # the look the materials carry (Rules.goo_look)
var door_rate := 1.0                 # the next add_horde's door-rate multiplier (Sim.door_mult: Surge pours in faster)
var _ghost := false                  # add_horde is drawing its owner's Ghost Line (SkillFx.ghost_alpha, 0.18.7)
var juicer_in := LowStructures.NONE    # LOW STRUCTURES (debug only): HordeView sets them per line - the centre of the juicer it
var juicer_out := LowStructures.NONE   # goes into / comes out of
var juicers := PackedVector3Array()    # every juicer on the line's way
var plan_in := {}                      # UNITS IN / OUT (UnitDoors): HordeView sets them per line - its way round and into the machine,
var plan_out := {}                     # out of a juicer (the same way backwards),
var rings := []                        # the platforms it walks round,
var in_centre := Vector3.ZERO          # their machine's centre,
var way_out := {}                      # and the floor portals it comes up from
var out_early := Vector2.ZERO                # ... or, from a relay node (no portals), drawn clear of the machine from the start
var fog := PackedVector3Array()      # POWERS (0.22.2): HordeView sets it per line - Fog of War circles (x, z, r^2) it hides in


func _ready() -> void:
	for f in Rules.FACTIONS.keys():
		var root: Node = load("res://assets/units/%s.glb" % f).instantiate()
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			_mesh[f] = (mi as MeshInstance3D).mesh
			break
		root.free()
		if not _mesh.has(f):
			continue
		var aabb: AABB = (_mesh[f] as Mesh).get_aabb()
		_scale[f] = UNIT_SIZE * Rules.look_size(f) / maxf(maxf(aabb.size.x, aabb.size.z), 0.001)   # FACTION LOOK size
		var src := (_mesh[f] as Mesh).surface_get_material(0) as BaseMaterial3D
		_tex[f] = src.albedo_texture if src else null
		if PaintedTrial.unit_on(f):                      # PAINTED TRIAL (debug only, --painted=B|C): the trial mesh, same scale
			_mesh[f] = PaintedTrial.unit_mesh(f)


func _instance(faction: String, seat: String, ghost := false) -> MultiMeshInstance3D:
	var key := "%s|%s" % [faction, seat] + ("|g" if ghost else "")
	if not _mm.has(key):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mesh[faction]
		mm.instance_count = 1024
		mm.visible_instance_count = 0
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _tex[faction]:
			var m: ShaderMaterial
			if ghost:                                    # the creature look, see-through (SkillFx.ghost_shader)
				m = ShaderMaterial.new()
				m.shader = SkillFx.ghost_shader()
				m.set_shader_parameter("albedo_tex", _tex[faction])
			elif PaintedTrial.unit_on(faction):
				m = PaintedTrial.unit_material(faction)
			elif Repaint.unit_on(faction):                 # REPAINT TEST (debug only, --repaint)
				m = Repaint.unit_material(faction)
			else:
				m = (Mats.creature(faction, seat, _tex[faction]) as ShaderMaterial).duplicate()
			style(m, faction, seat, _goo)
			inst.material_override = m
			if not ghost:
				PaintedTrial.tune(inst, faction)           # PAINTED TRIAL (debug only)
		add_child(inst)
		_mm[key] = inst
		_xf[key] = Batch.new(mm.instance_count)
		if ghost:
			_ghost_seed[key] = key.hash() % 97
	return _mm[key]


static func face_yaw(fwd: Vector3, to_cam: Vector3, screen_right: Vector3) -> float:
	## The yaw add_unit takes: along the travel direction (FACE_TRAVEL), else Alpha 11's camera three-quarter turned
	## toward the side it travels.
	if FACE_TRAVEL and fwd.length() > 0.01:
		return Rules.heading(fwd)
	return Rules.heading(to_cam.rotated(Vector3.UP, TURN * clampf(fwd.dot(screen_right) * 2.0, -1.0, 1.0)))


static func style(m: ShaderMaterial, faction: String, seat: String, goo: bool) -> void:
	## The column look on a copy of Mats.creature: NEON = body in the seat colour (hue shift), race rim,
	## self glow 0.45 (today); GOO = body in the race colour, player-colour rim.
	## ALPHA 24 UNITS v4 (Mats.is_v4): the body is always the AI's colour; the seat colour is on the apparatus neon.
	## 0.30.7 ONE MAIN COLOUR (Daniele 2026-12-02): every look's body and rim take the seat colour (Mats.body_shift).
	var v4 := Mats.is_v4(m)
	m.set_shader_parameter("hue_shift", Mats.body_shift(faction, seat, v4))
	m.set_shader_parameter("accent", Rules.seat_color(seat))
	m.set_shader_parameter("rim_gain", GOO_RIM_GAIN if goo else (Mats.V4_RIM if v4 else 2.2))
	m.set_shader_parameter("self_glow", Mats.V4_SELF_GLOW if v4 else (GOO_SELF_GLOW if goo else 0.45))
	if v4:
		m.set_shader_parameter("tint_color", Rules.seat_color(seat))
		if Mats.v4_seat_rim > 0.0:
			m.set_shader_parameter("accent", Rules.seat_color(seat))
			m.set_shader_parameter("rim_gain", Mats.v4_seat_rim)


func begin(now := -1.0) -> void:
	if Rules.goo_look() != _goo:                  # TERRITORY switched (options, pause menu)
		_goo = Rules.goo_look()
		for k in _mm:
			var parts: PackedStringArray = str(k).split("|")
			var m := (_mm[k] as MultiMeshInstance3D).material_override as ShaderMaterial
			if m:
				style(m, parts[0], parts[1], _goo)
	for k in _xf:
		(_xf[k] as Batch).n = 0
	for k in _blob_xf:
		(_blob_xf[k] as Batch).n = 0
	_seen.clear()
	ahead.clear()
	if now >= 0.0:
		_now = now


static func fogged(circles: PackedVector3Array, pos: Vector3) -> bool:
	## POWERS: is pos inside one of these Fog of War circles (x, z, radius^2)?
	for c in circles:
		var dx := pos.x - c.x
		var dz := pos.z - c.y
		if dx * dx + dz * dz <= c.z:
			return true
	return false


func add_unit(faction: String, seat: String, pos: Vector3, heading: float, bob := 0.0, roll := 0.0, squeeze := 0.0, size := 1.0) -> void:
	if not _mesh.has(faction):
		return
	if not fog.is_empty() and fogged(fog, pos):       # POWERS: a rival's body inside a Fog of War this screen is blind to
		return
	_put_unit(_batch(faction, seat), _scale[faction], seat, pos, heading,
			bob, roll, squeeze, size)


func _batch(faction: String, seat: String) -> Batch:
	## This frame's bodies of faction x seat (the Ghost Line's own while _ghost), its MultiMesh made on first use.
	var key := "%s|%s" % [faction, seat]
	if _ghost:                                       # Skills 2.0: its owner sees a Ghost Line see-through
		key += "|g"
	if not _mm.has(key):
		_instance(faction, seat, _ghost)
	return _xf[key]


func _put_unit(batch: Batch, scale: float, seat: String, pos: Vector3, heading: float, bob: float, roll: float,
		squeeze: float, size: float) -> void:
	## One body (the seat disc is gone, Daniele 2026-11-14: the owner colour is on the tool neon / rim); `scale` is its faction's model scale.
	if ForgePulse.live:                              # a forge coming online: the body glows, hops and swells in its wave
		var b := ForgePulse.boost(seat, pos)
		bob += ForgePulse.HOP * b
		size *= 1.0 + ForgePulse.SWELL * b
	var s: float = scale * size
	var basis := Basis(Vector3.UP, heading + MODEL_YAW) * Basis(Vector3(0, 0, 1), roll) \
			* Basis.from_scale(Vector3(1.0 + squeeze * 0.6, 1.0 - squeeze, 1.0 + squeeze * 0.45) * s)
	batch.put(Transform3D(basis, pos + Vector3(0, 0.08 + bob, 0)))


static func _seg(cum: PackedFloat32Array, s: float, lo: int) -> int:
	## Sim.sample's segment for arc length s (already clamped to the path): the last point at or before s, never
	## the path's last one - walked from `lo` (the neighbouring body's segment) instead of searched from scratch.
	var last := cum.size() - 2
	lo = clampi(lo, 0, last)
	while lo > 0 and cum[lo] > s:
		lo -= 1
	while lo < last and cum[lo + 1] <= s:
		lo += 1
	return lo


static func _pos(cum: PackedFloat32Array, pts: PackedVector3Array, s: float, lo: int) -> Vector3:
	## Sim.sample's position on segment lo (the same sums).
	var seg := maxf(cum[lo + 1] - cum[lo], 0.0001)
	return pts[lo].lerp(pts[lo + 1], (s - cum[lo]) / seg)


const CLOSE_S := 0.9                 # s the bodies behind a rocket's hole take to close up (Rules.GAT_HIT_SEEN is longer)


func add_horde(h: Dictionary, shown_units: float, time: float, drop := {}, ghost := false) -> void:
	## Alpha 11's column (simulation.gd formation_sample): one body every 12 px (0.93 m); body j's lane is
	## j % 3; lanes open from single file over the first and last 85 px (6.6 m) of the route, so a
	## send files out of the door, spreads three across on the bridge and files back in at the target;
	## each body faces its own way along the route. Arriving bodies keep walking in at their spacing.
	## Every body keeps ONE identity for the whole trip (Daniele, Alpha 18: "on brawl units entering
	## the building still feels a bit strange as if the units were violently shaking toward the door
	## instead of orderly entering"): body i is the i-th out of the door and walks at head - i * gap
	## with its own lane and hop phase from start to finish. While the column pours in, the head walks
	## on past the door at the marching pace instead of being recounted from the units left - that
	## recount re-numbered every body each time one went in, so the whole column swapped lanes and hop
	## phase and lurched a gap forward about ten times a second.
	## 0.18.7: the column is anchored where its head would be without what was cut off its front
	## (h["fcut"]: cannon hits at the head, the line walking off a lip), so the bodies that go are the
	## front ones and nobody else moves: a cannon's kills pop under the beam, a line walking off a
	## missing deck keeps marching and each body tumbles off the lip in turn (_spawn). `drop` (HordeView,
	## a line leaving a vat): its next bodies are dropped out of the vat's tanks and run to the door.
	_ghost = ghost
	var n := clampi(int(ceil(shown_units)), 1, MAX_PER_HORDE)
	var gap := Rules.BRAWL_SPACING
	var L: float = h["L"]
	var id: int = h["id"]
	var fcut: float = h.get("fcut", 0.0)
	_seen[id] = true
	_now = time
	var tr: Dictionary = _front.get(id, {})
	if tr.is_empty() or tr["L"] != L or fcut < float(tr["fc"]) - 1.0:   # a new path (re-route, recall)
		tr = {"P": 0, "mask": 0, "L": L, "fc": fcut, "hit_t": time if not tr.is_empty() else -1.0}
		_front[id] = tr
	tr["fc"] = fcut
	var absorb: bool = h["state"] == "absorb"
	var head: float = h["s"] + fcut
	var front := int(fcut / gap + 0.5)            # bodies cut off the front
	var count := front + n                         # bodies out of the door so far (the front ones may be gone)
	if absorb:                                     # the front has reached the door: the column walks on in
		var w: Dictionary = _pour.get(id, {})
		if w.is_empty() or w["L"] != L or time < w["t"] - 1.0:
			w = {"L": L, "head": L + fcut, "t": time, "count": count, "fc": fcut, "fd": fcut / gap}
			_pour[id] = w
		w["head"] += Rules.move_speed() * door_rate * maxf(time - w["t"], 0.0)   # a guest's clock may step back to a snapshot:
		w["t"] = maxf(w["t"], time)                                   # hold still until it catches up
		head = w["head"]
		var inside := maxi(int(ceil((head - L) / gap)), 0)
		w["fd"] = maxf(w["fd"], float(inside)) + maxf(fcut - w["fc"], 0.0) / gap   # the door's cannon kills
		w["fc"] = fcut
		front = maxi(inside, int(w["fd"] + 0.5))
		if h["streaming"]:                         # the door still emits: new bodies file out behind
			w["count"] = maxi(w["count"], mini(int(head / gap) + 1, front + n))
		w["count"] = mini(w["count"], front + n + 1)   # losses on the way in thin the tail, not the front
		count = w["count"]
	else:
		_pour.erase(id)
	var holes := _holes(h, tr, head, front, count, time)
	var pour: bool = h.get("pour", false) and not absorb
	var lip: float = h.get("pour_lip", -1.0)
	var fall_from: float = float(h.get("pour_k", 0.0)) - 0.5 * gap
	var lost := int(fcut / gap + 0.001)            # whole bodies the sim has taken off the front (never ahead of it)
	var soft: float = SOFTNESS.get(h["faction"], 1.0)
	var to_cam := Rules.front_dir()
	var screen_right := Vector3(1, 0, 0).rotated(Vector3.UP, Rules.view_yaw)
	var dropping := not drop.is_empty()
	if dropping:
		tr["dropped"] = true                       # its bodies came out of the tanks: none shrinks into the door
	var from_tanks: bool = tr.get("dropped", false)
	var P: int = tr["P"]
	var mask: int = tr["mask"]
	var drawn := 0
	var early_in := 0                                 # in by a jump before the sim counts them
	var owner: String = h["owner"]
	var batch: Batch = _batch(h["faction"], owner) if _mesh.has(h["faction"]) else null   # the column's key, once
	var model_scale: float = _scale.get(h["faction"], 1.0)
	var lanes := Rules.look_across(h["faction"])         # FACTION LOOK: lanes and lane width per race
	var lane_w := LANE * Rules.look_size(h["faction"])
	var cum: PackedFloat32Array = h["cum"]
	var pts: PackedVector3Array = h["pts"]
	var walk := cum.size() >= 2                       # (a one-point path: Sim.sample itself)
	var end: float = cum[-1] if walk else 0.0
	var seg := cum.size()                             # the walk starts at the head end
	var hop_n: int = 0 if Juice.reduced() or absorb else int(Juice.HEAD_HOP["n"])   # J4 slice 5: the head of a new line hops out
	var hop_m: float = Juice.HEAD_HOP["m"]
	var hop_run: float = Juice.HEAD_HOP["run"]
	for j in range(P, count):
		var k := j - P
		if k < 31 and (mask >> k) & 1:
			continue                                  # already gone
		var dist := head - j * gap
		for o in holes:                               # ROCKET HIT: behind the hole they are still closing up
			if j >= int(o[0]):
				dist -= float(o[1])
		if dist < 0.0:
			break                                     # still in the vat
		var col := j % lanes
		var expansion := clampf(minf(dist, L - dist) / Rules.BRAWL_EXPAND, 0.0, 1.0)
		var travel := dist + col * gap * expansion
		# gone at the front? 0 = quietly (through the door, or fell with its deck - Fx drew it), 1 = a
		# cannon kill (pop), 2 = walked off the lip (it falls)
		var gone := -1
		if absorb:
			gone = 0 if travel > L else (1 if j < front else -1)
		elif pour and j < lost:                    # the sim has lost it off the lip: it goes over
			gone = 2 if j * gap >= fall_from and travel > lip else 0
		elif j < front and not pour:
			gone = 1
		if gone >= 0:
			if k < 31:
				mask |= 1 << k
				if gone == 0 and absorb and juicer_in != LowStructures.NONE and plan_in.is_empty() and travel - L < 1.0:
					_juiced(h, lanes, j, time)
				elif gone == 0 and absorb and not plan_in.is_empty() and travel - L < 1.0:
					_went_in(h, j, _lane(col, lanes), time)
				if gone > 0:
					_spawn(h, gone, j, travel if gone == 1 else lip, dist - lip, time, tr)
			continue
		if pour and travel > lip:
			travel = lip                              # a side lane a stride ahead of its row waits its turn at the edge
		if travel > L or drawn >= MAX_PER_HORDE:
			continue
		drawn += 1
		var door_d := (L - travel) if from_tanks or not way_out.is_empty() else minf(travel, L - travel)   # dropped bodies are already out
		var door := smoothstep(0.0, 1.0, clampf(door_d / DOOR, 0.0, 1.0))
		var early := travel < out_early.y                    # out of a relay node (no portals): seen at once
		var tread := lerpf(out_early.x, out_early.y, travel / out_early.y) if early else travel
		if early:
			door = lerpf(0.35, 1.0, smoothstep(0.0, UnitDoors.RISE_T * Rules.move_speed(), travel))
		if batch == null:
			continue                                  # (add_unit drew nothing for a faction without a model)
		# the heading over the metre either side, not the polyline segment's: where the bridge meets the
		# platform ring (and round the ring's segments) the side lanes swing round the corner instead of
		# stepping sideways, and a body turns from one three-quarter view to the other over a stride
		var at: Vector3
		var fwd: Vector3
		if walk:                                      # Sim.sample's three samples, one segment walk
			var s0 := clampf(tread, 0.0, end)
			seg = _seg(cum, s0, seg)
			at = _pos(cum, pts, s0, seg)
			var s1 := clampf(tread + BEND, 0.0, end)
			var s2 := clampf(tread - BEND, 0.0, end)
			fwd = _pos(cum, pts, s1, _seg(cum, s1, seg)) - _pos(cum, pts, s2, _seg(cum, s2, seg))
			fwd.y = 0.0
			fwd = fwd.normalized() if fwd.length() > 0.001 else (pts[seg + 1] - pts[seg]).normalized()
		else:
			var smp := Sim.sample(h, travel)
			at = smp[0]
			fwd = (Sim.sample(h, travel + BEND)[0] as Vector3) - (Sim.sample(h, travel - BEND)[0] as Vector3)
			fwd.y = 0.0
			fwd = fwd.normalized() if fwd.length() > 0.001 else (smp[1] as Vector3)
		var side := fwd.cross(Vector3.UP).normalized()
		var row_size := mini(lanes, count - int(j / lanes) * lanes)
		var lateral := (col - (row_size - 1) * 0.5) * lane_w * expansion
		var yaw := face_yaw(fwd, to_cam, screen_right)
		var spread := (lanes - 1) * 0.5 * lane_w * expansion
		var body := at + side * lateral
		if not rings.is_empty():                      # round the machines on the slabs, never inside the circle they stand in
			body = UnitDoors.on_slabs(rings, body, fwd, UnitDoors.half_width(h["faction"]), spread)
		var goes_in: bool = not plan_in.is_empty() and h["state"] != "fight" and L - travel < UnitDoors.far(plan_in, j)
		if goes_in or (not plan_out.is_empty() and travel < UnitDoors.far(plan_out, j)):   # UNITS IN: up into the machine's openings (or out of a juicer)
			var ip := UnitDoors.into(plan_in if goes_in else plan_out, owner, j, _lane(col, lanes), spread, L - travel if goes_in else travel, body, time)
			if goes_in and not ip.is_empty() and ip[1] <= 0.0:   # in already, a little before the sim counts it
				_went_in(h, j, _lane(col, lanes), time)
				early_in += 1
				continue
			if not ip.is_empty():
				var iw := 0.0 if ip[4] else maxf(0.0, sin(time * WAVE + fmod(j * 0.618 + float(id) * 0.137, 1.0) * TAU)) * HOP
				_put_unit(batch, model_scale, owner, ip[0], face_yaw(((ip[3] as Vector3) * Vector3(1, 0, 1)).normalized(), to_cam, screen_right), iw, 0.0, -float(ip[2]), ip[1])
				continue
		if (juicer_in != LowStructures.NONE and plan_in.is_empty()) or (juicer_out != LowStructures.NONE and plan_out.is_empty()):   # LOW STRUCTURES: over the rim, never through the machine
			var part_in := LowStructures.fronts(juicer_in, pts[-1])
			var part_out := LowStructures.fronts(juicer_out, pts[0])
			if (part_in and L - travel < LowStructures.FAN) or (part_out and travel < LowStructures.FAN):   # past the number screen
				var fi := part_in and L - travel < LowStructures.FAN
				var pp := LowStructures.parted(juicer_in if fi else juicer_out, pts[-1] if fi else pts[0], j, _lane(col, lanes),
						L - travel if fi else travel, at + side * lateral)
				_put_unit(batch, model_scale, owner, pp[0], yaw, 0.0, 0.0, -float(pp[2]), pp[1])
				continue
			var into := juicer_in != LowStructures.NONE and L - travel < LowStructures.JUMP
			if into or (juicer_out != LowStructures.NONE and travel < LowStructures.JUMP):
				var u := clampf(1.0 - (L - travel if into else travel) / LowStructures.JUMP, 0.0, 1.0)
				var lp := LowStructures.leap(juicer_in if into else juicer_out, pts[-1] if into else pts[0], side, lateral, _lane(col, lanes), u)
				_put_unit(batch, model_scale, owner, lp[0], yaw, 0.0, 0.0, -float(lp[2]), lp[1])
				continue
		if not way_out.is_empty() and travel < UnitDoors.join_of(way_out, j):          # UNITS OUT: up a floor portal and across to its place
			var js := UnitDoors.join_of(way_out, j)
			var jx := clampf(minf(js, L - js) / Rules.BRAWL_EXPAND, 0.0, 1.0)
			var jf := ((Sim.sample(h, js + BEND)[0] as Vector3) - (Sim.sample(h, js - BEND)[0] as Vector3)) * Vector3(1, 0, 1)
			var place := (Sim.sample(h, js)[0] as Vector3) + jf.normalized().cross(Vector3.UP) * (col - (row_size - 1) * 0.5) * lane_w * jx
			place = UnitDoors.on_slabs(rings, place, jf.normalized(), UnitDoors.half_width(h["faction"]), (lanes - 1) * 0.5 * lane_w * jx)
			var op := UnitDoors.out_of(way_out, owner, j, travel, place, time)
			if not op.is_empty():
				var ow := sin(time * WAVE + fmod(j * 0.618 + float(id) * 0.137, 1.0) * TAU)
				_put_unit(batch, model_scale, owner, op[0], face_yaw(((op[2] as Vector3) * Vector3(1, 0, 1)).normalized(), to_cam, screen_right),
						maxf(0.0, ow) * HOP, ow * ROLL, ow * SQUASH * soft, op[1])
			continue
		var phase := fmod(j * 0.618 + float(id) * 0.137, 1.0)
		var wave := sin(time * WAVE + phase * TAU)
		if j < hop_n and dist < hop_run:              # J4 slice 5: the first bodies out of the door jump once (stateless: from dist)
			var hu := dist / hop_run
			at.y += hop_m * sin(PI * hu)
			if j == 0 and not tr.get("hopped", false):
				tr["hopped"] = true
				Juice.hops += 1
		var spot := at + side * lateral * door + Vector3.DOWN * 0.35 * (1.0 - door)
		if not rings.is_empty():
			spot = UnitDoors.on_slabs(rings, spot, fwd, UnitDoors.half_width(h["faction"]), spread)
		_put_unit(batch, model_scale, owner, spot, yaw,
				maxf(0.0, wave) * HOP * door, wave * ROLL, wave * SQUASH * soft, lerpf(0.12, 1.0, door))
	while mask & 1:                                # the gone prefix is done with
		mask >>= 1
		P += 1
	tr["P"] = P
	tr["mask"] = mask
	if absorb or not plan_in.is_empty():              # THE NUMBER FOLLOWS THE UNITS: what has gone in, less what the sim has taken off the line
		var out := count - P - early_in
		var bits := mask
		while bits:
			out -= bits & 1
			bits >>= 1
		var own := Rules.shown_f(float(h["units"]))
		if not absorb:
			out -= maxi(0, n - int(ceil(own)))         # (losses the drawn count is still catching up with)
		out += maxi(0, int(ceil(own)) - MAX_PER_HORDE)    # (those not drawn at all)
		var blind := not fog.is_empty() and fogged(fog, in_centre)
		ahead[id] = 0.0 if blind else clampf((own - out) * Rules.SCALE, 0.0, float(h["units"]))
	if dropping and h["streaming"]:
		_drop_bodies(h, drop, head, count, time)
	_ghost = false


static func _lane(col: int, lanes: int) -> float:
	return (float(col) - (lanes - 1) * 0.5) / maxf((lanes - 1) * 0.5, 1.0)


func _juiced(h: Dictionary, lanes: int, j: int, time: float) -> void:
	## LOW STRUCTURES: a body has landed in the juicer's bowl (the moment it used to vanish at the door).
	var pts: PackedVector3Array = h["pts"]
	var out := (pts[-1] - juicer_in).normalized()
	var lane := _lane(j % lanes, lanes)
	var at: Vector3 = (LowStructures.parted(juicer_in, pts[-1], j, lane, 0.0, pts[-1]) if LowStructures.fronts(juicer_in, pts[-1])
			else LowStructures.leap(juicer_in, pts[-1], Vector3.UP.cross(out), 0.0, lane, 1.0))[0]
	if fog.is_empty() or not fogged(fog, at):
		LowStructures.fed(int(h["route"][-1]), h["owner"], juicer_in, at, time, Juice.reduced())


# ------------------------------------------------------------------ out of the vat's tanks
# Daniele, 0.18.7: "while is fine for armies to start at the door, i want the animation to make it look
# like they drop down from the vats and then join the horde... you know like goo monsters being dropped
# from the vats". The sim is unchanged (a line starts at the door); only the view: each body still to
# come out of the door is shown DROP_T s ahead - a goo blob squeezes out of one of the vat's tanks (the
# tanks take turns), falls with a stretch, splats on the platform, forms into the creature and runs to
# the door, reaching it exactly when the line's own stream puts it there. Stateless: a body's phase is
# how far it still is from the door.
const DROP_T := 1.0                  # seconds from the tank to the door
const BLOB_R := 0.46                 # a dropped blob's radius (m)
const DROP_UP := 1.4                 # m/s up as it squeezes out over the tank's rim
const DROP_OUT := 0.6                # m further out than the rim it fell off (HordeView.vat_drop)


static func drop_phase(u: float, spout: Vector3, rim: Vector3, land: Vector3, door_pt: Vector3) -> Array:
	## [position, blob scale (Vector3, zero = none), body size (0..1, 0 = none), heading dir] of a dropped
	## unit at phase u (0 at the tank, 1 at the door): out of the spout (over the rim of a tank's cap
	## when the spout is its top), down in an arc, a splat, and the run to the door.
	if u < 0.16:                                   # squeezes out of the tank, swelling and stretching
		var a := u / 0.16
		var p0 := spout.lerp(rim, smoothstep(0.0, 1.0, a)) + Vector3.UP * 0.18 * sin(a * PI)
		return [p0, Vector3(0.4 + 0.35 * a, 0.55 + 0.7 * a, 0.4 + 0.35 * a), 0.0, land - spout]
	if u < 0.5:                                    # falls in an arc, stretched along the drop
		var b := (u - 0.16) / 0.34
		var tf := 0.34 * DROP_T
		var t := tf * b
		var g := 2.0 * (rim.y - land.y + DROP_UP * tf) / (tf * tf)
		var p := rim.lerp(land, b)
		p.y = rim.y + DROP_UP * t - 0.5 * g * t * t
		var st := 1.0 + 0.45 * b
		return [p, Vector3(0.78, st, 0.78), 0.0, land - spout]
	if u < 0.64:                                   # splat, then it forms into the creature
		var c := (u - 0.5) / 0.14
		var blob := 1.0 - smoothstep(0.35, 1.0, c)
		return [land, Vector3(lerpf(1.75, 1.0, c), lerpf(0.3, 0.8, c), lerpf(1.75, 1.0, c)) * blob,
				smoothstep(0.25, 1.0, c), door_pt - land]
	var d := (u - 0.64) / 0.36                     # runs to its place in the line at the door
	return [land.lerp(door_pt, d), Vector3.ZERO, 1.0, door_pt - land]


func _drop_bodies(h: Dictionary, drop: Dictionary, head: float, count: int, time: float) -> void:
	## BRAWL: bodies count.. (not out yet) whose turn at the door comes within DROP_T s.
	var spouts: PackedVector3Array = drop["spouts"]
	if spouts.is_empty():
		return
	var gap := Rules.BRAWL_SPACING
	var reach: float = Rules.move_speed() * DROP_T
	var door_pt: Vector3 = Sim.sample(h, 0.0)[0]
	var to_cam := Rules.front_dir()
	var screen_right := Vector3(1, 0, 0).rotated(Vector3.UP, Rules.view_yaw)
	var soft: float = SOFTNESS.get(h["faction"], 1.0)
	var last := count + int(drop.get("pending", 0))
	for j in range(count, mini(last, count + 40)):
		var dist := head - j * gap
		if dist < -reach:
			break
		var u := clampf(1.0 + dist / reach, 0.0, 1.0)
		var spout: Vector3 = spouts[j % spouts.size()]
		var rim: Vector3 = (drop["rims"] as PackedVector3Array)[j % spouts.size()]
		var ph := drop_phase(u, spout, rim, (drop["lands"] as PackedVector3Array)[j % spouts.size()], door_pt)
		var blob: Vector3 = ph[1]
		if blob.x > 0.01:
			add_blob(h["owner"], ph[0], blob * BLOB_R)
		var size: float = ph[2]
		if size > 0.01:
			var dir: Vector3 = ph[3]
			dir.y = 0.0
			var wave := sin(time * WAVE + fmod(j * 0.618 + float(h["id"]) * 0.137, 1.0) * TAU)
			add_unit(h["faction"], h["owner"], ph[0], face_yaw(dir.normalized() if dir.length() > 0.01 else Vector3.ZERO, to_cam, screen_right),
					maxf(0.0, wave) * HOP * size, wave * ROLL, wave * SQUASH * soft + (1.0 - size) * 0.3, lerpf(0.25, 1.0, size))


# ------------------------------------------------------------------ falls and pops (pooled)
# THE WATERFALL IS ONE MOTION (Daniele, 0.18.7: "when units reach a collapsing bridge now they stop near
# it before jumping in the void while the animation should be seamless and exaggerates so it looks cooler
# (exaggeration still should be kept in the ratio of the actual units lets say a +20%)"): a body walks off
# the lip at marching pace and keeps its momentum - a little leap, gravity, a tumble, a spread - from
# the very frame it passes the lip; POUR_EXTRA of a spray body per real one, never more than +20 %.
# A cannon kill at the head pops its body under the beam.
const FALL_MAX := 512                # pooled falling / popping bodies (ring buffer)
const FALL_T := 1.7                  # seconds a falling body is drawn (it is ~25 m down by then)
const POUR_G := 19.0                 # m/s2: a heavier, snappier fall than real gravity
const POUR_HOP := 2.4                # m/s up as it leaps off the lip
const POUR_SPREAD := 1.3             # m/s sideways scatter
const POUR_TUMBLE := 6.5             # rad/s at most
const POUR_EXTRA := 0.2              # extra spray bodies per real one (Daniele's +20 % cap)
const POP_T := 0.24                  # a popped body: swells, then is gone
const POP_DROPS := 5                 # goo droplets a popped body bursts into

var _now := 0.0
var ahead := {}                      # line id -> units of it that are in their goal's machine and not counted by the sim yet (VatForecast)
var foe := {}                        # HordeView, per line: {"seat", "faction", "ratio", "left"} of a garrison its bodies still trade with, {} = none
var _owed := {}                      # line id -> defenders taken, not yet seen to go (fractions)
var _front := {}                     # horde id -> {"P", "mask", "L", "fc"}: which front bodies are gone
var _fl_key := PackedStringArray()   # "faction|seat" per slot
var _fl_p := PackedVector3Array()    # start position
var _fl_v := PackedVector3Array()    # start velocity
var _fl_spin := PackedVector3Array() # tumble rates (x pitch, y yaw, z roll)
var _fl_t := PackedFloat32Array()    # start time
var _fl_yaw := PackedFloat32Array()
var _fl_mode := PackedByteArray()    # 0 free, 1 pop, 2 fall
var _fl_scale := PackedFloat32Array() # the body's model scale
var _fl_seat := PackedStringArray()   # its owner (a pop's goo splash)
var _fl_land := PackedFloat32Array()  # WORLD PASS 2 (F1 / F2): the age it hits the world floor (FALL_T without one)
var _fl_next := 0
var falls_drawn := 0                 # bodies sent off a lip so far, spray included (probes read these)
var falls_real := 0
var pops := 0


func _went_in(h: Dictionary, j: int, lane: float, time: float) -> void:
	## Body j has gone into an opening (UnitDoors): its splash, once.
	if plan_in["done"].has(j):
		return
	plan_in["done"][j] = true
	if not fog.is_empty() and fogged(fog, in_centre):
		return
	if not foe.is_empty():
		_trade(h, j, lane, time)
	if juicer_in != LowStructures.NONE:
		LowStructures.fed(int(h["route"][-1]), h["owner"], juicer_in, UnitDoors.landing(plan_in, j, lane), time, Juice.reduced())
		UnitDoors.landed += 1
	else:
		UnitDoors.in_now(h["owner"], plan_in, j, lane, time)


func _trade(h: Dictionary, j: int, lane: float, time: float) -> void:
	## A body went into a garrison that still stands: it dies there, and the defenders it takes with it - the cannon's pop, at the opening.
	var at := UnitDoors.landing(plan_in, j, lane) + Vector3.UP * 0.5
	var yaw := TAU * _rnd(int(h["id"]), j)
	_pop_at(h["faction"], h["owner"], at, yaw, time)
	if str(foe["seat"]) == "":
		return
	var owed := minf(float(_owed.get(h["id"], 0.0)) + float(foe["ratio"]), 3.0)
	while owed >= 1.0:
		owed -= 1.0
		var a := yaw + 2.0 + owed
		_pop_at(foe["faction"], foe["seat"], at + Vector3(cos(a), 0.5, sin(a)) * 0.9, a, time)
	_owed[h["id"]] = owed


func _pop_at(faction: String, seat: String, at: Vector3, yaw: float, time: float) -> void:
	if not _mesh.has(faction):
		return
	var key := "%s|%s" % [faction, seat]
	if not _mm.has(key):
		_instance(faction, seat)
	pops += 1
	_put_faller(key, at, Vector3.ZERO, Vector3.ZERO, time, yaw, 1)


func _holes(h: Dictionary, tr: Dictionary, head: float, front: int, count: int, time: float) -> Array:
	## ROCKET HITS (Daniele 2026-12-28: "the line should continue just with diminished power"): the bodies hit pop where they stand, the
	## front row marches on and those behind run up to close the gap over CLOSE_S. Whole rows go, so nobody changes lane; what is over a
	## row waits for the next hit (the count itself thins from the tail). Returns [[first body behind the hole, metres still open], ...].
	var hits: Array = h.get("hits", [])
	if hits.is_empty() and not tr.has("holes"):
		return []
	var gap := Rules.BRAWL_SPACING
	var lanes := Rules.look_across(h["faction"])
	var open: Array = tr.get("holes", [])                     # [first body behind it, bodies gone, when]
	var seen: float = tr.get("hit_t", -1.0)
	var newest := seen
	for i in range(hits.size() - 1, -1, -1):                  # oldest first
		var x: Array = hits[i]
		if float(x[0]) <= seen + 0.0001:
			continue
		newest = maxf(newest, float(x[0]))
		var due: float = Rules.shown_f(float(x[2])) + float(tr.get("hit_rest", 0.0))
		var at := maxi(int((head - float(h["s"]) + float(x[1])) / gap / lanes + 0.5) * lanes, (int(ceil(float(front) / lanes)) + 1) * lanes)
		var k := mini(int(due / lanes + 0.34), maxi(0, int(ceil(float(count - at) / lanes)))) * lanes
		tr["hit_rest"] = clampf(due - k, -float(lanes), float(lanes))
		if k <= 0:
			continue
		if time - float(x[0]) < 0.5:
			for j in range(at, at + k):
				var travel := head - j * gap + (j % lanes) * gap
				if travel > 0.0 and travel < float(h["L"]):
					_spawn(h, 1, j, travel, 0.0, time, tr)
		for o in open:
			if int(o[0]) > at:
				o[0] = maxi(at, int(o[0]) - k)
		open.append([at, k, float(x[0])])
	tr["hit_t"] = newest
	var out := []
	var still := []
	for o in open:
		var u := clampf((time - float(o[2])) / CLOSE_S, 0.0, 1.0)
		if u < 1.0:
			still.append(o)
			out.append([o[0], float(o[1]) * gap * (1.0 - smoothstep(0.0, 1.0, u))])
	tr["holes"] = still
	return out


func _spawn(h: Dictionary, mode: int, j: int, at: float, over: float, time: float, tr: Dictionary) -> void:
	## Body j of this line is gone: mode 1 pops where it stands (at = its travel), mode 2 walks off the lip
	## (at = the lip; `over` = how far past it the column already is).
	var faction: String = h["faction"]
	if not _mesh.has(faction):
		return
	var key := "%s|%s" % [faction, h["owner"]]
	if not _mm.has(key):
		_instance(faction, h["owner"])
	var smp := Sim.sample(h, at)
	var fwd: Vector3 = smp[1]
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.001 else Vector3(1, 0, 0)
	var side := fwd.cross(Vector3.UP)
	var across := Rules.look_across(faction)                # FACTION LOOK (3 lanes: col - 1, as before)
	var col := j % across
	var p: Vector3 = (smp[0] as Vector3) + side * (col - (across - 1) * 0.5) * LANE * Rules.look_size(faction) + Vector3(0, 0.08, 0)
	if mode == 1 and not plan_in.is_empty() and float(h["L"]) - at < UnitDoors.far(plan_in, j):
		p = UnitDoors.into(plan_in, h["owner"], j, _lane(col, across), 0.0, float(h["L"]) - at, p, time)[0]
	elif mode == 1 and juicer_in != LowStructures.NONE and float(h["L"]) - at < LowStructures.JUMP:   # shot in mid-leap: it pops up there
		var pts: PackedVector3Array = h["pts"]
		p = (LowStructures.parted(juicer_in, pts[-1], j, _lane(col, across), float(h["L"]) - at, p) if LowStructures.fronts(juicer_in, pts[-1])
				else LowStructures.leap(juicer_in, pts[-1], side, 0.0, _lane(col, across), clampf(1.0 - (float(h["L"]) - at) / LowStructures.JUMP, 0.0, 1.0)))[0]
	var screen_right := Vector3(1, 0, 0).rotated(Vector3.UP, Rules.view_yaw)
	var yaw := face_yaw(fwd, Rules.front_dir(), screen_right)
	if mode == 1:
		pops += 1
		_put_faller(key, p, Vector3.ZERO, Vector3.ZERO, time, yaw, 1)
		return
	var v := Rules.move_speed()
	var r1 := _rnd(h["id"], j)
	var r2 := _rnd(j, h["id"] + 7)
	var vel := fwd * v * lerpf(0.95, 1.2, r1) + side * POUR_SPREAD * (r2 - 0.5) * 2.0
	var spin := Vector3((r1 - 0.3) * POUR_TUMBLE, (r2 - 0.5) * POUR_TUMBLE * 0.5, (r2 - 0.5) * POUR_TUMBLE)
	var t0 := time - clampf(over, 0.0, 2.0) / v      # it passed the lip this long ago
	_put_faller(key, p, vel + Vector3.UP * POUR_HOP, spin, t0, yaw, 2)
	falls_real += 1
	falls_drawn += 1
	tr["fr"] = int(tr.get("fr", 0)) + 1
	if float(tr.get("fs", 0) + 1) <= POUR_EXTRA * float(tr["fr"]) + 0.0001:   # the +20 % spray: one per five real
		tr["fs"] = int(tr.get("fs", 0)) + 1                                    # bodies of this line, never more
		falls_drawn += 1
		var r3 := _rnd(h["id"] + 3, j + 11)
		_put_faller(key, p + side * (r3 - 0.5) * LANE * 2.0, vel * 0.85 + side * POUR_SPREAD * (r3 - 0.5) * 3.0 + Vector3.UP * POUR_HOP * 1.3,
				-spin * 1.2, t0 - 0.06, yaw + PI * r3, 2)


func _put_faller(key: String, p: Vector3, v: Vector3, spin: Vector3, t0: float, yaw: float, mode: int) -> void:
	if _fl_key.is_empty():                            # the pool, made once
		_fl_key.resize(FALL_MAX)
		_fl_p.resize(FALL_MAX)
		_fl_v.resize(FALL_MAX)
		_fl_spin.resize(FALL_MAX)
		_fl_t.resize(FALL_MAX)
		_fl_yaw.resize(FALL_MAX)
		_fl_mode.resize(FALL_MAX)
		_fl_scale.resize(FALL_MAX)
		_fl_seat.resize(FALL_MAX)
		_fl_land.resize(FALL_MAX)
	var i := _fl_next
	_fl_next = (_fl_next + 1) % FALL_MAX
	_fl_key[i] = key
	_fl_p[i] = p
	_fl_v[i] = v
	_fl_spin[i] = spin
	_fl_t[i] = t0
	_fl_yaw[i] = yaw
	_fl_mode[i] = mode
	_fl_scale[i] = _scale[key.get_slice("|", 0)]
	_fl_seat[i] = key.get_slice("|", 1)
	_fl_land[i] = FALL_T
	var wl := WorldLayer.active
	if mode == 2 and wl != null:                      # true 3D down to the floor, where its splat appears
		var drop := wl.fall_depth(p)
		_fl_land[i] = (v.y + sqrt(v.y * v.y + 2.0 * POUR_G * drop)) / POUR_G


func _draw_fallers() -> void:
	for i in range(_fl_mode.size()):
		var mode := _fl_mode[i]
		if mode == 0:
			continue
		var age := _now - _fl_t[i]
		var key: String = _fl_key[i]
		if age > (POP_T if mode == 1 else _fl_land[i]) or not _xf.has(key):
			var wl := WorldLayer.active
			if mode == 2 and wl != null and _xf.has(key):  # it hit the floor: the splat exactly there (F1)
				var tl := _fl_land[i]
				var vl: Vector3 = _fl_v[i]
				wl.land_body(_fl_p[i] + Vector3(vl.x, 0.0, vl.z) * tl + Vector3.UP * (vl.y * tl - 0.5 * POUR_G * tl * tl), _fl_seat[i])
			_fl_mode[i] = 0
			continue
		if age < 0.0:
			continue
		var s: float = _fl_scale[i]
		var basis: Basis
		var pos: Vector3
		if mode == 1:                                 # pop: swells and squashes, then shrinks to nothing
			var k := age / POP_T
			var sw := (1.0 + 0.55 * sin(minf(k * 2.2, 1.0) * PI * 0.5)) * (1.0 - smoothstep(0.45, 1.0, k))
			basis = Basis(Vector3.UP, _fl_yaw[i] + MODEL_YAW) * Basis.from_scale(Vector3(1.2, 0.75, 1.2) * s * maxf(sw, 0.01))
			pos = _fl_p[i] + Vector3.UP * 0.35 * k
			for d in range(POP_DROPS):                # and it bursts: goo droplets fly off it
				var a := _fl_yaw[i] + TAU * d / POP_DROPS
				var t := age * 1.6
				var dp: Vector3 = _fl_p[i] + Vector3(cos(a) * 3.2 * t, 0.5 + 3.0 * t - 7.0 * t * t, sin(a) * 3.2 * t)
				add_blob(_fl_seat[i], dp, Vector3.ONE * 0.16 * (1.0 - 0.6 * k))
		else:
			var sp: Vector3 = _fl_spin[i]
			var v: Vector3 = _fl_v[i]
			var shrink := 1.0 - 0.35 * smoothstep(FALL_T * 0.6, FALL_T, age) if WorldLayer.active == null else 1.0
			var stretch := 1.0 + 0.18 * clampf(age / 0.5, 0.0, 1.0)            # stretched by the fall
			var sq := 1.0 / sqrt(stretch)
			basis = Basis(Vector3.UP, _fl_yaw[i] + MODEL_YAW + sp.y * age) * Basis(Vector3(1, 0, 0), sp.x * age) \
					* Basis(Vector3(0, 0, 1), sp.z * age) * Basis.from_scale(Vector3(sq, stretch, sq) * s * shrink)
			pos = _fl_p[i] + Vector3(v.x, 0.0, v.z) * age + Vector3.UP * (v.y * age - 0.5 * POUR_G * age * age)
		(_xf[key] as Batch).put(Transform3D(basis, pos))


var _sent := {}                      # MultiMesh -> instances it was last handed (0: nothing to send again)


func _send(b: Batch, mm: MultiMesh) -> void:
	## A Batch to its MultiMesh - nothing while it stays empty.
	if b.n == 0 and int(_sent.get(mm, 0)) == 0:
		return
	_sent[mm] = b.n
	b.flush(mm)


static func _rnd(a: int, b: int) -> float:
	return fposmod(sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453, 1.0)


# ------------------------------------------------------------------ goo blobs (vat drops)
var _blob := {}                      # seat -> MultiMeshInstance3D of goo spheres
var _blob_xf := {}                   # seat -> Batch: this frame's blobs
var _blob_mesh: SphereMesh


func add_blob(seat: String, pos: Vector3, scale3: Vector3) -> void:
	if not fog.is_empty() and fogged(fog, pos):       # POWERS: fogged bodies stay hidden at every level of detail
		return
	if not _blob.has(seat):
		if _blob_mesh == null:
			_blob_mesh = SphereMesh.new()
			_blob_mesh.radius = 1.0
			_blob_mesh.height = 2.0
			_blob_mesh.radial_segments = 12
			_blob_mesh.rings = 6
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _blob_mesh
		mm.instance_count = 64
		mm.visible_instance_count = 0
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.material_override = Mats.goo(seat)
		add_child(inst)
		_blob[seat] = inst
		_blob_xf[seat] = Batch.new(mm.instance_count)
	(_blob_xf[seat] as Batch).put(Transform3D(Basis.from_scale(scale3), pos))


func flush() -> void:
	if Repaint.which != "":                          # REPAINT TEST (debug only): --rp-parade
		Repaint.parade(self)
		Family.row(self)
	var _pt := Time.get_ticks_usec()                 # perf pass: PerfProfile.lap (off in play)
	for id in _pour.keys():
		if not _seen.has(id):
			_pour.erase(id)
	for id in _front.keys():
		if not _seen.has(id):
			_front.erase(id)
			_owed.erase(id)
	_draw_fallers()
	for seat in _blob:
		_send(_blob_xf[seat], (_blob[seat] as MultiMeshInstance3D).multimesh)
	for k in _mm:
		_send(_xf[k], (_mm[k] as MultiMeshInstance3D).multimesh)
		if _ghost_seed.has(k):                        # a Ghost Line column breathes and flickers
			var gm := (_mm[k] as MultiMeshInstance3D).material_override as ShaderMaterial
			if gm:
				gm.set_shader_parameter("ghost_alpha", 1.0 - SkillFx.ghost_alpha(_now, _ghost_seed[k]))
	PerfProfile.lap("units_flush", _pt)
