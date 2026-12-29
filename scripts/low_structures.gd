class_name LowStructures
## LOW STRUCTURES (2026-12-24, debug only: nothing changes without --low-structures). Astra's low VatT4 / Laser / Juicer (she models to
## 7.0 / 6.7 / 6.4 m so no structure hides a bridge) with stand-in paint, and the two things their shape needs. View only: the sim,
## its timing and the network know nothing of this.
##  - JUICER: a line still walks the ring to the front or back door; over its last JUMP metres each body leaps over the screen and
##    the rim and lands in the bowl at the very moment it used to vanish at the door (leaving lines leap out the same way back).
##    It bursts into its owner's goo there; the blade turns while the juicer is owned and races while bodies go in.
##  - LASER: the beam starts at the model's own `emitter` node and is drawn over the machine it comes from (beam.gdshader `over`).
## The game copies are made by tools/low_structures/ (screen UVs, paint layout); Astra's files are only read.

const DIR := "res://assets/low_structures/"
static var on := ArenaA.all() or "--low-structures" in OS.get_cmdline_user_args()
static var _mat := {}

# the leap (metres; tests/low_structures_probe.gd checks every drawn body against the real model)
const JUMP := 3.2                    # along the path: it takes off JUMP + Rules.EXIT_R = 5.4 m from the centre
const LAND_R := 1.3                  # it lands this far from the centre, between hub and rim
const LAND_Y := 4.1                  # among the blades, just over the goo (3.65); the rim is 4.15 m high
const TOP_T := 0.68                  # share of the leap at its highest point (5.6 m)
const SPREAD := 0.35                 # the outer lanes land this far aside
# the front door: the number screen stands there, so bodies part to its left and right, in turn, and leap in past its edges
const FAN := 6.8                     # they start parting this far before the path's end
const PART := 3.6                    # metres aside at take-off (the screen's edge is at 2.2)
const PART_LAND := 0.7               # and in the bowl
const PART_IN := 0.35                # share of the leap before they turn in
const RING_R := 5.75                 # nearest a body walks past the side tanks
const NONE := Vector3(INF, INF, INF)
# the blade
const SPIN_IDLE := 2.4               # rad/s while it is owned
const SPIN_FED := 15.0               # while bodies go in
const ENGINE_IDLE := 1.5             # the Dynamo juicer's jet engine: slow while it is owned,
const ENGINE_RUN := 1.3              # s an engine keeps racing after the last body: it does not cough between two rows of a column
const ENGINE_FED := 8.5              # this fast on screen while bodies go in (much faster and the blades seem to stand still); the soft disc shows the rest
const FED_T := 0.45                  # s it keeps racing after the last one
# the splash
const SPLASH_T := 0.42
const SPLASH_MAX := 24
const DROPS := 4
const EDGE_R := 2.35                 # just inside the rim
# the beam: drawn OVER metres nearer to the camera within OVER_R of the laser's centre: in front of its own machine, behind the next
const OVER := 9.5
const OVER_R := Vector2(6.0, 7.6)

static var _fed := {}                # node id -> time of the last body in
static var _rotor := {}              # node id -> {"vn", "r": Node3D, "v": rad/s}
static var _sp: Array = []           # splashes: [time, position, seat, seed, bowl centre]
static var _sp_next := 0
static var _now := 0.0


static func piece(name: String) -> String:
	var p := DIR + name + ".glb"
	return p if on and name in ["VatT4", "Laser", "Juicer"] else ""


static func apply(art: Node, name: String) -> void:
	if not _mat.has(name):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/repaint.gdshader")
		var hand := Repaint._hand if ResourceLoader.exists(DIR + name + "_paint_a.png") else ""   # Astra's paint (--rp-standin = the old stand-in)
		m.set_shader_parameter("paint", Repaint.machine(DIR, name, m) if hand != "" else load(DIR + name + "_paint.png"))
		if hand != "":
			m.set_shader_parameter("rim", PaintedTrial.knob("--rp-rim=", 0.75))
			m.set_shader_parameter("shine", PaintedTrial.knob("--rp-shine=", 0.45))
		ArenaA.tone(m)
		if hand != "":
			if name == "Juicer":                               # the blades stay dark on the goo
				_mat["Juicer_rotor"] = m.duplicate()
				Repaint.lighten(_mat["Juicer_rotor"], 0.3)
			Repaint.lighten(m)
		_mat[name] = m
	var rotor := Slots3._find(art, "rotor") if name == "Juicer" else null
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for s in range(mesh.get_surface_count()):
			var m := mesh.surface_get_material(s)
			if m and m.resource_name.begins_with("RP_BODY"):
				var blade: bool = name == "Juicer" and _mat.has("Juicer_rotor") and rotor != null and (mi == rotor or rotor.is_ancestor_of(mi))
				(mi as MeshInstance3D).set_surface_override_material(s, _mat["Juicer_rotor" if blade else name])
			elif m and m.resource_name.begins_with("VAT_Glass") and "vat" in Repaint.which:
				(mi as MeshInstance3D).set_surface_override_material(s, Repaint._smoke())


# ------------------------------------------------------------------ the juicer
static func juicer(n: Dictionary) -> Vector3:
	## The centre of a node that carries a juicer (NONE = any other).
	return n["pos"] if on and n.get("structure", "") == "forge" and n.get("build_kind", "") == "" else NONE


static func leap(centre: Vector3, door: Vector3, side: Vector3, lateral: float, lane: float, u: float) -> Array:
	## [feet position, size, stretch] at share u of the leap in (0 = take-off on the deck, 1 = in the bowl). `door` = the path's end,
	## `lateral` = metres beside the path at take-off, `lane` = -1..1 across the column.
	var out := door - centre
	out.y = 0.0
	out = out.normalized()
	var bowl := Family.bowl()                        # the family's juicer: its bowl stands higher and further back
	var b := (LAND_Y if bowl.is_empty() else float(bowl[1]) + 0.45) / (2.0 * TOP_T - 1.0)
	var y := 2.0 * b * TOP_T * u - b * u * u
	var p := centre + out * lerpf(JUMP + Rules.EXIT_R, LAND_R, u) + side * (lateral + lane * SPREAD * u)
	if not bowl.is_empty():
		p += Rules.front_dir() * float(bowl[2]) * smoothstep(0.0, 1.0, u)
	p.y = door.y + y
	if engine():                                     # the jet engine: past the lip a body is sucked in between the blades, small and down
		var pull := smoothstep(0.86, 1.0, u)
		p.y -= 0.75 * pull
		return [p, lerpf(1.0, 0.10, pull), 0.2 * absf(1.0 - u / TOP_T) * smoothstep(0.0, 0.15, u) + 0.5 * pull]
	return [p, lerpf(1.0, 0.3, smoothstep(0.88, 1.0, u)), 0.2 * absf(1.0 - u / TOP_T) * smoothstep(0.0, 0.15, u)]


static func engine() -> bool:
	return Family.on and Family.dynamo


static func fronts(centre: Vector3, door: Vector3) -> bool:
	return centre != NONE and (door - centre).dot(Rules.front_dir()) > 0.5


static func parted(centre: Vector3, door: Vector3, j: int, lane: float, left: float, walk: Vector3) -> Array:
	## As leap, for the front door: body j, `left` metres of path to go (FAN..JUMP: it parts on the deck from `walk`; under JUMP: the leap).
	var out := Rules.front_dir()
	var aside := Vector3.UP.cross(out) * (1.0 if j % 2 == 0 else -1.0)
	var wide := PART + lane * 0.25
	if left >= JUMP:
		var p := centre + out * (JUMP + Rules.EXIT_R) + aside * wide
		p.y = walk.y
		return [walk.lerp(p, smoothstep(FAN, JUMP, left)), 1.0, 0.0]
	var u := clampf(1.0 - left / JUMP, 0.0, 1.0)
	return leap(centre, door, aside, lerpf(wide, PART_LAND, smoothstep(PART_IN, 1.0, u)), 0.0, u)


static func fed(node: int, seat: String, centre: Vector3, at: Vector3, time: float, quiet := false) -> void:
	## A body has gone into the bowl.
	_fed[node] = time
	if quiet:
		return
	if _sp.size() <= _sp_next:
		_sp.append([])
	_sp[_sp_next] = [time, at, seat, _sp_next, centre]
	_sp_next = (_sp_next + 1) % SPLASH_MAX


static func step(units: UnitView, vis: Dictionary, sim: Sim, dt: float) -> void:
	## Once a frame (HordeView.sync): the blades, and the splashes into this frame's goo blobs.
	if not on:
		return
	if sim.time < _now - 1.0:                        # a new match: its clock starts again
		_fed.clear()
		_sp.clear()
		_sp_next = 0
	_now = sim.time
	for n in sim.nodes:
		var id: int = n["id"]
		if n.get("structure", "") != "forge":
			continue
		var vn = vis.get(id, {}).get("vat_node")
		if not is_instance_valid(vn):
			continue
		var c: Dictionary = _rotor.get(id, {})
		if c.is_empty() or c["vn"] != vn:
			c = {"vn": vn, "r": Slots3._find(vn, "rotor"), "v": 0.0, "b": Slots3._find(vn, "fan_blur")}
			_rotor[id] = c
		if c["r"] == null:
			continue
		var want := 0.0
		if n["owner"] != "" and n.get("build_kind", "") == "" and not sim.collapsed.get(id, false):
			var since: float = sim.time - float(_fed.get(id, -99.0))
			var fed_now := since >= 0.0 and since < (FED_T if c["b"] == null else ENGINE_RUN)
			if c["b"] != null:
				want = ENGINE_FED if fed_now else ENGINE_IDLE
			else:
				want = SPIN_FED if fed_now else SPIN_IDLE
		c["v"] = lerpf(float(c["v"]), want, minf(1.0, dt * ((9.0 if want > float(c["v"]) else 2.5) if c["b"] == null else 3.5 if want > float(c["v"]) else 1.6)))
		if c["b"] != null:
			Family.fan_state(c["r"], c["b"], n["owner"], smoothstep(3.0, 7.5, float(c["v"])))
		if float(c["v"]) > 0.01:
			(c["r"] as Node3D).rotate_y(float(c["v"]) * dt)
	for s in _sp:
		var age: float = sim.time - float(s[0])
		if age < 0.0 or age > SPLASH_T:
			continue
		var k := age / SPLASH_T
		var p: Vector3 = s[1]
		if engine():                                     # no goo stands on top any more: a small burst between the blades, gone at once
			units.add_blob(s[2], p + Vector3.UP * 0.15, Vector3(0.42, 0.20, 0.42) * (1.0 - k))
			continue
		units.add_blob(s[2], p + Vector3.DOWN * 0.25, Vector3(0.55 + 0.5 * k, 0.24 * (1.0 - k), 0.55 + 0.5 * k))   # the crown spreading on the goo
		var c: Vector3 = s[4] + (Rules.front_dir() * float(Family.bowl()[2]) if Family.on else Vector3.ZERO)                       # the ring: drops run round the bowl's edge from there, clear of the bodies
		var a0 := atan2(p.z - c.z, p.x - c.x)
		for d in range(DROPS):
			var a := a0 + (float(d) - (DROPS - 1) * 0.5) * (0.25 + 0.75 * k)
			units.add_blob(s[2], Vector3(c.x + cos(a) * EDGE_R, p.y + 0.15 + 2.2 * age - 5.5 * age * age, c.z + sin(a) * EDGE_R), Vector3.ONE * 0.34 * (1.0 - 0.7 * k))


static func on_way(sim: Sim, route: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for id in route:
		var c := juicer(sim.nodes[int(id)])
		if c != NONE: out.append(c)
	return out


static func clear_of(centres: PackedVector3Array, p: Vector3) -> Vector3:
	## The side tanks reach 5.18 m from the centre and the inner lane of the ring walk 4.9 m: beside the machine a body keeps RING_R.
	for c in centres:
		var dx := absf(p.x - c.x)
		if dx > RING_R or dx < 3.0 or absf(p.z - c.z) > RING_R: continue     # most bodies stop here
		var d := Vector2(p.x - c.x, p.z - c.z)
		var r := d.length()
		if r > RING_R: continue
		var least := RING_R * smoothstep(0.7, 0.92, absf(d.x) / r)
		if r < least: p += Vector3(d.x, 0.0, d.y) * (least / r - 1.0)
	return p


# ------------------------------------------------------------------ the laser
static func over(centre: Vector3, at: Vector3) -> float:
	## How far a point of the beam is brought toward the camera (the shader's own sum, for the hit flash).
	return OVER * (1.0 - smoothstep(OVER_R.x, OVER_R.y, Vector2(at.x - centre.x, at.z - centre.z).length()))
