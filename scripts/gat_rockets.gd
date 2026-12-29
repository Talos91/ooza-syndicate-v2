class_name GatRockets
extends Node3D
## GOO ROCKETS, the view (Rules.GAT_ROCKETS, on since 0.35; the rules are Sim._fire_battery / _step_rockets): a block of 1 / 2 / 4 tubes,
## goo rockets in the seat colour with a short trail, a circle on the ground where each one will land, a splash. Reads the Sim's
## state only (sim.rockets travels in the snapshots), so an online guest sees the same.
## - MODELS: Astra's Rocket_T1..T3 / Rocket_missile, made into game copies by tools/rocket_battery/make.py (DIR). Used by their node
##   names: turret_yaw turns, rack tilts, tube_N / floor_N = mouth and floor of each tube. No files, or a skin's own model: the
##   placeholder rack on the Googatling's model.
## - THE RELOAD: a rocket rises out of its tube's floor over the whole reload, dim; what is still below the floor is cut away in the
##   shader (custom data x = the floor's height in the rocket's own space). Up and bright = ready. A tube nobody can pay for is empty.
## - IN THE AIR (Daniele's check of 2026-12-26: it read as a goo ball): a metal nose cone and a finned tail grow on the goo head as it
##   leaves (_shells), and a burning trail follows its arc (_trails). Drawing only: the models and the tubes stay as they are.
## - WHERE IT LANDS: one outline round all the circles of a salvo (a ring is cut where a neighbour's circle covers it) and a dot per
##   rocket; after the hit a goo splat stays on the ground for MARK_T, and goo of the killed line's colour is thrown out.
## - Every rocket, in a tube or in the air, is one instance of one MultiMesh with a fixed cap; the landing circles are a second one.

const DIR := "res://assets/rocket_battery/"
const CAP := 128                     # rockets drawn at once, in tubes and in the air (a T3 battery: 4 + 4)
const THROW := 11.0                  # m: how hard the tube throws it out along its axis (the arc's first control point)
const FALL := 11.0                   # m over the target where the arc turns down
const REST := 75.0                   # degrees: the block's tilt as modelled; it moves between NEAR (steep) and FAR
const TILT_NEAR := 80.0
const TILT_FAR := 65.0
const AIM_AHEAD := 5.0               # m beyond the reach where it starts turning toward a line, so it looks there before the salvo
const TURN := 6.0                    # 1/s toward a target
const TURN_BACK := 0.9               # 1/s back to the front
const HOLD := 1.5                    # s it keeps looking after its last target
const RISE := 1.6                    # 1/s: the quickest a tube fills on screen (a price paid late in the reload)
const TUBE := {1: 0.80, 2: 0.66, 3: 0.52, 4: 0.46}      # tube radius by tier
const SEATS := {1: [Vector2.ZERO], 2: [Vector2(-0.74, 0), Vector2(0.74, 0)],
		3: [Vector2(-0.58, -0.58), Vector2(0.58, -0.58), Vector2(-0.58, 0.58), Vector2(0.58, 0.58)],
		4: [Vector2(-0.52, -1.02), Vector2(0.52, -1.02), Vector2(-0.52, 0), Vector2(0.52, 0), Vector2(-0.52, 1.02), Vector2(0.52, 1.02)]}
const COUNT_FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const SHELL := Color(0.80, 0.82, 0.84)
const FIN := Color(0.25, 0.27, 0.30)        # (not copper: beside a red line it read as the rival's)
const COPPER := Color(0.62, 0.33, 0.20)
const AIR_SIZE := 0.95               # x its size in the tube once it flies
const TRAIL := 12                    # pieces of the burning trail ...
const TRAIL_U := 0.018               # ... each this share of the flight long
const MARKS := 32
const MARK_T := 1.5                  # s the splat of a hit stays
const DARK := Color(0.09, 0.10, 0.12)
const GOLD := Color(0.85, 0.62, 0.25)

static var _models := {}             # piece -> path ("" = no file)

var cfx: CombatFx
var _mid := 0.0                      # the rocket's middle along its own axis: it flies round that point
var _top := 1.0                      # its nose
var _mm: MultiMesh
var _rings: MultiMesh
var _shells: MultiMesh
var _trails: MultiMesh
var _splats: MultiMesh
var _marks := []                     # [time, pos, seat]
var _shell_k := 1.0                  # the shell is drawn for a head of 0.6 m radius
var _count := 0                       # instances of _mm used this frame (tubes first, then the air)
var _air := {}                       # rocket id -> {from, at, seat, tier, t0, land, seen, done}
var _ring: MeshInstance3D            # the reach of the inspected battery
var _ring_mat: StandardMaterial3D
var _changed := {}                   # node id -> {"ring", "label"}: a vat turned into a battery (Pivot, Halo): its reach and the seconds left, for every player
var probe = null                     # tests: an Array here collects every placement [transform, floor_y] (headless has no MultiMesh data)
var shown_max := 0                   # probes: the most rockets drawn in one frame


func setup(c: CombatFx) -> void:
	cfx = c
	var mesh := missile()
	_mid = mesh.get_aabb().get_center().y
	_top = mesh.get_aabb().end.y
	_mm = _multi(mesh, null)
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flat.vertex_color_use_as_albedo = true
	flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rings = _multi(_ring_mesh(), _ring_shader())
	_shell_k = mesh.get_aabb().size.x * 0.5 / 0.61
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.roughness = 0.5
	metal.emission_enabled = true                        # (reads on the dark side too)
	metal.emission = Color(0.16, 0.16, 0.17)
	_shells = _multi(_shell_mesh(), metal)
	var burn := flat.duplicate() as StandardMaterial3D
	burn.cull_mode = BaseMaterial3D.CULL_BACK
	_trails = _multi(_trail_mesh(), burn, CAP * 4)
	_splats = _multi(_quad(), _splat_shader(), MARKS)
	_ring = MeshInstance3D.new()
	_ring.mesh = _circle(0.982, 96)
	_ring_mat = flat.duplicate()
	_ring_mat.vertex_color_use_as_albedo = false
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


static func piece(kit3: String) -> String:
	## The battery's model in place of a kit3 Googatling ("" = keep it).
	if not Rules.GAT_ROCKETS or not kit3.begins_with("GooGatling_T"):
		return ""
	return _file("Rocket_" + kit3.trim_prefix("GooGatling_"))


static func _file(name: String) -> String:
	if not _models.has(name):
		_models[name] = DIR + name + ".glb" if ResourceLoader.exists(DIR + name + ".glb") else ""
	return _models[name]


static func missile() -> ArrayMesh:
	## One rocket: Astra's parts (metal, goo, glass) as the surfaces of one mesh, or the placeholder.
	var out := ArrayMesh.new()
	var path := Family.missile() if Family.missile() != "" else _file("Rocket_missile")
	if path == "":
		out = rocket_mesh()
		out.surface_set_material(0, _missile_mat("placeholder"))
		return out
	var art: Node = (load(path) as PackedScene).instantiate()
	for part in ["missile_body", "missile_goo", "missile_glass"]:
		var mi := art.find_child(part, true, false) as MeshInstance3D
		if mi == null:
			continue
		var xf := Slots3._xf_to_root(mi)
		for s in range(mi.mesh.get_surface_count()):
			var st := SurfaceTool.new()
			st.append_from(mi.mesh, s, xf)
			st.commit(out)
			out.surface_set_material(out.get_surface_count() - 1, _missile_mat(part))
	art.free()
	return out


func _multi(mesh: Mesh, mat: Material, cap := CAP) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
	add_child(mi)
	return mm


static func _missile_mat(part: String) -> ShaderMaterial:
	## Instance colour = the goo; custom data = (floor height in the rocket's space, glow, -, -).
	var look: String = {"placeholder": "ALBEDO = COLOR.rgb; ROUGHNESS = 0.25; EMISSION = COLOR.rgb * glow;",
			"missile_goo": "ALBEDO = COLOR.rgb; ROUGHNESS = 0.25; EMISSION = COLOR.rgb * glow;",
			"missile_body": "ALBEDO = vec3(0.30, 0.31, 0.33); ROUGHNESS = 0.45; METALLIC = 0.35;",
			"missile_glass": "ALBEDO = vec3(0.85, 0.95, 1.0); ROUGHNESS = 0.08; ALPHA = 0.10 + 0.35 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);"}[part]
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvarying float up;\nvarying float floor_y;\nvarying float glow;\n" \
			+ "void vertex() { up = VERTEX.y; floor_y = INSTANCE_CUSTOM.x; glow = INSTANCE_CUSTOM.y; }\n" \
			+ "void fragment() { if (up < floor_y) { discard; } " + look + " }"
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


static func _turned(st: SurfaceTool, prof: Array, n := 12) -> void:
	## A turned body: prof = [Vector2(radius, y), colour of the piece above it].
	for i in range(prof.size() - 1):
		var p: Vector2 = prof[i][0]
		var q: Vector2 = prof[i + 1][0]
		var slope := (p.x - q.x) / maxf(absf(q.y - p.y), 0.01)
		for j in range(n):
			var a := TAU * j / n
			var b := TAU * (j + 1) / n
			var v := [Vector3(cos(a) * p.x, p.y, sin(a) * p.x), Vector3(cos(b) * p.x, p.y, sin(b) * p.x),
					Vector3(cos(b) * q.x, q.y, sin(b) * q.x), Vector3(cos(a) * q.x, q.y, sin(a) * q.x)]
			for k in [0, 1, 2, 0, 2, 3]:
				var g := (a if k in [0, 3] else b)
				st.set_color(prof[i][1])
				st.set_normal(Vector3(cos(g), slope, sin(g)).normalized())
				st.add_vertex(v[k])


static func _shell_mesh() -> ArrayMesh:
	## The flying rocket's metal round the goo head (radius 0.6, middle y -0.1): nose cone, tail, nozzle, four fins. Nose along +Y.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_turned(st, [[Vector2(0.62, 0.16), COPPER], [Vector2(0.60, 0.32), SHELL], [Vector2(0.46, 0.82), SHELL], [Vector2(0.24, 1.26), SHELL], [Vector2(0.0, 1.55), SHELL]])
	_turned(st, [[Vector2(0.0, -2.25), DARK], [Vector2(0.50, -2.25), DARK], [Vector2(0.34, -1.95), SHELL], [Vector2(0.44, -1.5), SHELL], [Vector2(0.60, -0.55), COPPER], [Vector2(0.62, -0.36), COPPER]])
	for j in range(4):
		var u := Vector3(cos(TAU * j / 4.0 + 0.785), 0, sin(TAU * j / 4.0 + 0.785))
		var w := Vector3(-u.z, 0, u.x) * 0.07
		var f := [u * 0.42 + Vector3(0, -0.95, 0), u * 1.15 + Vector3(0, -1.75, 0), u * 1.15 + Vector3(0, -2.35, 0), u * 0.36 + Vector3(0, -1.95, 0)]
		for s in [1.0, -1.0]:
			for k in ([0, 1, 2, 0, 2, 3] if s > 0.0 else [0, 2, 1, 0, 3, 2]):
				st.set_color(FIN)
				st.set_normal(w.normalized() * s)
				st.add_vertex(f[k] + w * s)
	return st.commit()


static func _trail_mesh() -> ArrayMesh:
	## One piece of trail: 1 m along +Y, radius 1 to 0.9.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_turned(st, [[Vector2(1.0, 0.0), Color.WHITE], [Vector2(0.9, 1.0), Color.WHITE]], 7)
	return st.commit()


static func _quad() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		st.set_normal(Vector3.UP)
		st.set_color(Color.WHITE)
		st.add_vertex(p)
	return st.commit()


static func _ring_mesh() -> ArrayMesh:
	var m := _circle(0.88, 40)
	var dot := SurfaceTool.new()
	dot.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(10):
		for p in [Vector3.ZERO, Vector3(cos(TAU * i / 10), 0, sin(TAU * i / 10)), Vector3(cos(TAU * (i + 1) / 10), 0, sin(TAU * (i + 1) / 10))]:
			dot.set_normal(Vector3.UP)
			dot.set_color(Color.WHITE)
			dot.add_vertex(p * 0.13)
	var st := SurfaceTool.new()
	st.append_from(m, 0, Transform3D())
	st.append_from(dot.commit(), 0, Transform3D())
	return st.commit()


static func _shader_mat(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;\n" + code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


static func _ring_shader() -> ShaderMaterial:
	## Custom data = the middles of two neighbour circles, in radii from this one's (99 = none): inside them the ring is not drawn.
	return _shader_mat("varying vec2 p;\nvarying vec4 near;\nvoid vertex() { p = VERTEX.xz; near = INSTANCE_CUSTOM; }\n" \
			+ "void fragment() { if (length(p) > 0.5 && (length(p - near.xy) < 0.95 || length(p - near.zw) < 0.95)) { discard; } ALBEDO = COLOR.rgb; ALPHA = COLOR.a; }")


static func _splat_shader() -> ShaderMaterial:
	## Custom data = (age 0..1, seed): a ragged splat that shrinks from its rim and fades, a quick bright ring at the start.
	return _shader_mat("varying vec2 p;\nvarying vec4 c;\nvoid vertex() { p = VERTEX.xz; c = INSTANCE_CUSTOM; }\n" \
			+ "void fragment() { float r = length(p); float a = atan(p.y, p.x) + c.y;\n" \
			+ "float edge = (0.80 + 0.09 * sin(a * 5.0) + 0.07 * sin(a * 9.0 + 1.7) + 0.04 * sin(a * 17.0)) * (1.0 - 0.35 * c.x * c.x);\n" \
			+ "float goo = (1.0 - smoothstep(edge - 0.05, edge, r)) * (0.58 - 0.22 * (1.0 - smoothstep(edge - 0.3, edge - 0.1, r))) * (1.0 - smoothstep(0.55, 1.0, c.x));\n" \
			+ "float w = c.x * 6.0; float ring = (1.0 - smoothstep(0.0, 0.12, abs(r - w))) * step(w, 1.0);\n" \
			+ "ALBEDO = mix(COLOR.rgb, vec3(1.0), ring * 0.7); ALPHA = max(goo, ring * 0.9); }")


static func _circle(inner: float, n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(n):
		var a := Vector3(cos(TAU * i / n), 0, sin(TAU * i / n))
		var b := Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n))
		for p in [a, b, a * inner, b, b * inner, a * inner]:
			st.set_normal(Vector3.UP)
			st.set_color(Color.WHITE)
			st.add_vertex(p)
	return st.commit()


static func rocket_mesh() -> ArrayMesh:
	## 1.2 m across, 2.0 m long, nose along +Y: a turned goo body (white = the seat colour) with a dark nozzle and four stub fins.
	var prof := [[Vector2(0.30, -1.0), DARK], [Vector2(0.42, -0.72), DARK], [Vector2(0.60, -0.42), Color.WHITE], [Vector2(0.60, 0.30), Color.WHITE],
			[Vector2(0.46, 0.72), Color.WHITE], [Vector2(0.24, 0.93), Color.WHITE], [Vector2(0.0, 1.0), Color.WHITE]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	for i in range(prof.size() - 1):
		var p: Vector2 = prof[i][0]
		var q: Vector2 = prof[i + 1][0]
		for j in range(n):
			var a := TAU * j / n
			var b := TAU * (j + 1) / n
			var v := [Vector3(cos(a) * p.x, p.y, sin(a) * p.x), Vector3(cos(b) * p.x, p.y, sin(b) * p.x),
					Vector3(cos(b) * q.x, q.y, sin(b) * q.x), Vector3(cos(a) * q.x, q.y, sin(a) * q.x)]
			for k in ([0, 3, 2, 0, 2, 1] if q.x > 0.0 else [0, 3, 1]):
				st.set_color(prof[i][1])
				st.set_normal(Vector3(v[k].x, (p.x - q.x) * 0.8, v[k].z).normalized() if Vector2(v[k].x, v[k].z).length() > 0.01 else Vector3.UP)
				st.add_vertex(v[k])
	for j in range(4):
		var u := Vector3(cos(TAU * j / 4.0 + 0.785), 0, sin(TAU * j / 4.0 + 0.785))
		var w := Vector3(-u.z, 0, u.x) * 0.09
		var tri := [u * 0.45 + Vector3(0, -0.25, 0), u * 0.98 + Vector3(0, -1.05, 0), u * 0.35 + Vector3(0, -0.9, 0)]
		for s in [1.0, -1.0]:
			for k in ([0, 1, 2] if s > 0.0 else [0, 2, 1]):
				st.set_color(DARK)
				st.set_normal(w.normalized() * s)
				st.add_vertex(tri[k] + w * s)
	return st.commit()


# ------------------------------------------------------------------ the rack
static func rack(vn: Node3D, tier: int) -> Dictionary:
	## {yaw, tilt: Node3D, rest: Transform3D of tilt at REST degrees, tubes: [Node3D] (mouths, +Y out), floors: [their depth, m], fill: [0..1 shown]}
	var real := vn.find_child("rack", true, false) as Node3D
	if real != null and vn.find_child("tube_1", true, false) != null:
		var d := {"yaw": vn.find_child("turret_yaw", true, false), "tilt": real, "rest": real.transform, "tubes": [], "floors": [], "fill": [], "size": 1.0}
		for i in range(1, maxi(Rules.GAT_ROCKET_COUNT[clampi(tier, 1, 4)], 6 if Family.six and tier >= 3 else 0) + 1):
			var mouth := vn.find_child("tube_%d" % i, true, false) as Node3D
			var bed := vn.find_child("floor_%d" % i, true, false) as Node3D
			if mouth == null:
				break
			d["tubes"].append(mouth)
			d["floors"].append((mouth.global_transform.affine_inverse() * bed.global_position).y if bed else -1.4)
			d["fill"].append(1.0)
		return d
	return _placeholder(vn, tier)


static func _placeholder(vn: Node3D, tier: int) -> Dictionary:
	## The stand-in launcher on the gun's own turning axis; the gun is hidden.
	for part in ["turret_yaw", "*_Turret"]:
		for c in vn.find_children("*" + part.trim_prefix("*") + "*", "Node3D", true, false):
			(c as Node3D).visible = false
	var yaw := Node3D.new()
	yaw.name = "RocketRack"
	vn.add_child(yaw)
	yaw.position = Vector3(0, 2.2, 0.35)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = DARK
	dark.metallic = 0.3
	dark.roughness = 0.5
	var gold := StandardMaterial3D.new()
	gold.albedo_color = GOLD
	gold.metallic = 0.4
	gold.roughness = 0.4
	_part(yaw, _cyl(0.85, 1.05, 0.9), dark, Vector3(0, 0.45, 0))
	_part(yaw, _cyl(1.0, 1.0, 0.18), dark, Vector3(0, 0.95, 0))
	var tilt := Node3D.new()
	yaw.add_child(tilt)
	tilt.position = Vector3(0, 1.9, 0)
	tilt.rotation.x = deg_to_rad(90.0 - REST)          # +Y leans toward +Z, where the rack looks
	var t: int = clampi(tier, 1, 4)
	var r: float = TUBE[t]
	var wide := r + (SEATS[t][-1] as Vector2).x
	for s in [-1.0, 1.0]:                               # the two side arms
		var arm := BoxMesh.new()
		arm.size = Vector3(0.24, 1.7, 0.7)
		_part(yaw, arm, dark, Vector3(s * (wide + 0.10), 1.55, 0))
	var tubes := []
	var floors := []
	var fill := []
	for p in SEATS[t]:
		var tube := Node3D.new()
		tilt.add_child(tube)
		tube.position = Vector3(p.x, 0, p.y)
		_part(tube, _cyl(r * 0.96, r * 0.96, 2.0), dark, Vector3.ZERO)
		_part(tube, _cyl(r * 1.08, r * 1.08, 0.26), gold, Vector3(0, 0.95, 0))
		var hole := StandardMaterial3D.new()
		hole.albedo_color = Color(0.01, 0.01, 0.015)
		hole.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_part(tube, _cyl(r * 0.86, r * 0.86, 0.02), hole, Vector3(0, 1.09, 0))
		var mouth := Node3D.new()
		tube.add_child(mouth)
		mouth.position.y = 1.1
		tubes.append(mouth)
		floors.append(0.0)                              # (its tubes are solid: the rocket comes out of the dark disc)
		fill.append(1.0)
	return {"yaw": yaw, "tilt": tilt, "rest": tilt.transform, "tubes": tubes, "floors": floors, "fill": fill, "size": r * 1.2}


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 18
	c.rings = 1
	return c


static func _part(to: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	to.add_child(mi)
	return mi


func battery(g: Dictionary, n: Dictionary, root: Node3D, dt: float) -> void:
	## One battery this frame: the block turns and tilts toward its target, its tubes show how far the reload is.
	var sim: Sim = cfx.sim
	var rk: Dictionary = g["rack"]
	var at := _looks_at(n)
	var want := 0.0
	var tilt := REST
	if at != Vector3.INF:
		rk["seen"] = sim.time
		var d: Vector3 = root.global_transform.basis.inverse() * (at - root.global_position)
		var far := Vector2(d.x, d.z).length()
		if far > 0.3:
			rk["yaw_to"] = atan2(d.x, d.z)
		rk["tilt_to"] = lerpf(TILT_NEAR, TILT_FAR, clampf(far / Rules.GAT_ROCKET_REACH, 0.0, 1.0))
	var held: bool = sim.time >= float(rk.get("seen", -99.0)) and sim.time - float(rk.get("seen", -99.0)) < HOLD
	if held:
		want = rk["yaw_to"]
		tilt = rk["tilt_to"]
	var k := minf(1.0, dt * (TURN if held else TURN_BACK))
	g["yaw"] = lerp_angle(float(g["yaw"]), want, k)
	rk["deg"] = lerpf(float(rk.get("deg", REST)), tilt, k)
	(rk["yaw"] as Node3D).rotation.y = g["yaw"]
	var rest: Transform3D = rk["rest"]
	(rk["tilt"] as Node3D).transform = Transform3D(rest.basis * Basis(Vector3.RIGHT, deg_to_rad(REST - float(rk["deg"]))), rest.origin)
	# the tubes
	var price := maxf(0.001, Sim.rocket_load(n) * Sim.gat_ammo())
	var paid := int(floor((float(n["units"]) + 0.0001) / price))
	var cd := float(n.get("cannon_cd", 0.0))
	var load_k := clampf(1.0 - cd / maxf(Rules.GAT_SALVO_S, 0.1), 0.0, 1.0)
	var waiting := {}                                    # the salvo's later rockets: still in their tubes
	for r in sim.rockets:
		if int(r["node"]) == int(n["id"]) and sim.time < float(r["t0"]):
			waiting[int(r["tube"])] = true
	var col := _seat_col(str(n["owner"]))
	var fill: Array = rk["fill"]
	for i in range(fill.size()):
		var to := 1.0 if waiting.has(i) else (load_k if i < paid else 0.0)
		fill[i] = to if to < float(fill[i]) else minf(to, float(fill[i]) + RISE * dt)
		var f: float = fill[i]
		if f <= 0.01:
			continue
		var low: float = rk["floors"][i]
		var sz: float = rk["size"]
		var y := lerpf(low - _top * sz, 0.0, f)              # from wholly under the floor to its place in the mouth
		var mouth := (rk["tubes"][i] as Node3D).global_transform
		var bright := f >= 0.999
		_put(Transform3D(mouth.basis.orthonormalized().scaled(Vector3.ONE * sz), mouth * Vector3(0, y, 0)),
				col * (1.0 if bright else 0.42), (low - y) / sz, 0.6 if bright else 0.05)


func _looks_at(n: Dictionary) -> Vector3:
	## Where the battery looks: the nearest body of a rival line within its reach or about to enter it, else its last rocket's target
	## (Vector3.INF: nothing). Looks only; the Sim picks the real targets.
	var sim: Sim = cfx.sim
	var c: Vector3 = n["pos"]
	var best := Vector3.INF
	var best_d := Rules.GAT_ROCKET_REACH + AIM_AHEAD
	for h in sim.hordes:
		if sim.allied(h["owner"], n["owner"]) or float(h["units"]) <= 0.0:
			continue
		var s: float = h["s"]
		var back: float = s - Sim.chain_length(h)
		while true:
			var p: Vector3 = Sim.sample(h, s)[0]
			var d := Vector2(p.x - c.x, p.z - c.z).length()
			if d < best_d:
				best_d = d
				best = p
			if s <= back:
				break
			s = maxf(back, s - 2.0)
	if best == Vector3.INF:
		for r in sim.rockets:
			if int(r["node"]) == int(n["id"]):
				best = r["at"]
	return best


func _put(xf: Transform3D, col: Color, floor_y: float, glow: float) -> void:
	if _count >= CAP:
		return
	if probe != null:
		probe.append([xf, floor_y])
	_mm.set_instance_transform(_count, xf)
	_mm.set_instance_color(_count, col)
	_mm.set_instance_custom_data(_count, Color(floor_y, glow, 0, 0))
	_count += 1


# ------------------------------------------------------------------ in the air
func sync(dt: float) -> void:
	var sim: Sim = cfx.sim
	var now := {}
	var r_of := {}
	for r in sim.rockets:
		var id := int(r["id"])
		now[id] = true
		r_of[id] = r
		var a: Dictionary = _air.get(id, {})
		if a.is_empty():
			a = {"from": Vector3.INF, "axis": Vector3.UP, "at": r["at"], "seat": r["seat"], "tier": int(r["tier"]), "t0": float(r["t0"]), "land": float(r["land"]), "pos": Vector3.ZERO}
			_air[id] = a
		a["want"] = r["at"]
		a["node"] = int(r["node"])
		var h := sim._horde(int(r["hid"]))
		if not h.is_empty():
			a["foe"] = str(h["owner"])
	var k := 0
	var tr := 0
	var circles := []                                    # [k, id, node, where] of the circles shown, cut against each other below
	var detail := 0.5 if Rules.low_detail else 1.0
	for id in _air.keys():
		var a: Dictionary = _air[id]
		var u := (sim.time - float(a["t0"])) / maxf(0.01, float(a["land"]) - float(a["t0"]))
		if not now.has(id) or u > 1.3:                    # landed (u > 1.3: a guest whose snapshots stopped)
			if a.get("done", false) or u < 0.5:              # (gone early: a rejoin or a new state, no splash)
				if not now.has(id):
					_air.erase(id)
				continue
			_land(a, detail)
			a["done"] = true
			continue
		if u < 0.0 or a.get("done", false):                # the salvo's next tube: still in the rack
			continue
		if a["from"] == Vector3.INF:                        # it leaves now: from its tube as the block stands
			var m := _mouth(r_of.get(id, {}), a)
			a["from"] = m.origin
			a["axis"] = m.basis.y.normalized()
			cfx._spark(m.origin, Vector3.ZERO, _seat_col(str(a["seat"])).lerp(Color.WHITE, 0.5) * 1.5, 2.6, 0.12, 0.0)
		a["at"] = (a["at"] as Vector3).lerp(a["want"], minf(1.0, dt * 14.0))
		var col := _seat_col(str(a["seat"]))
		var p := arc(a["from"], a["axis"], a["at"], minf(u, 1.0))
		var q := arc(a["from"], a["axis"], a["at"], minf(u, 1.0) + 0.02)
		if k < CAP:
			var y := (q - p).normalized()
			var x := y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
			var out_k := smoothstep(0.0, 0.12, u)            # out of the tube: it grows to its flying size, its shell with it
			var s: float = float(a["size"]) * lerpf(1.0, AIR_SIZE, out_k)
			_put(Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * s), p - y * _mid * s), col, -99.0, 0.6)
			var ks := s * _shell_k
			_shells.set_instance_transform(k, Transform3D(Basis(x * ks, y * ks * maxf(out_k, 0.02), x.cross(y) * ks), p - y * _mid * s))
			_shells.set_instance_color(k, Color.WHITE)
			var last := p - y * 2.0 * ks * out_k
			var step_u := TRAIL_U * (1.6 if Rules.low_detail else 1.0)
			for i in range(TRAIL if not Rules.low_detail else TRAIL / 2):
				var back := minf(u, 1.0) - step_u * (i + 1) - 0.05
				if back < 0.0 or tr >= _trails.instance_count:
					break
				var e := arc(a["from"], a["axis"], a["at"], back)
				var d := e - last
				var share := float(i) / TRAIL * (2.0 if Rules.low_detail else 1.0)
				if d.length() > 0.02 and d.dot(y) < 0.0:
					var tx := d.normalized().cross(x).normalized()
					var w := 0.36 * ks * pow(0.9, i)
					_trails.set_instance_transform(tr, Transform3D(Basis(tx * w, d, tx.cross(d.normalized()) * w), last))
					var hot := col.lerp(Color.WHITE, 0.85 * pow(1.0 - share, 3.0))
					_trails.set_instance_color(tr, Color(hot.r, hot.g, hot.b, 0.9 * (1.0 - share)))
					tr += 1
				last = e
			var rad: float = Rules.GAT_ROCKET_RADIUS
			_rings.set_instance_transform(k, Transform3D(Basis().scaled(Vector3(rad, 1, rad)), (a["at"] as Vector3) + Vector3(0, 0.28, 0)))
			_rings.set_instance_color(k, Color(col.r, col.g, col.b, 0.95 * smoothstep(0.03, 0.2, u)))
			circles.append([k, id, int(a.get("node", -1)), a["at"]])
			k += 1
		if not Juice.reduced():
			for i in range(cfx._count(20.0 * detail * dt)):   # the short trail
				cfx._spark(p - (q - p).normalized() * 1.1, Vector3(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6), randf_range(-0.6, 0.6)), col * 1.2, randf_range(0.35, 0.6), randf_range(0.18, 0.32), 0.0)
	_mm.visible_instance_count = _count
	_count = 0
	_cut_rings(circles)
	_rings.visible_instance_count = k
	_shells.visible_instance_count = k
	_trails.visible_instance_count = tr
	_draw_marks(sim)
	shown_max = maxi(shown_max, k)
	_reach(sim)
	_show_turned(sim)


func _cut_rings(circles: Array) -> void:
	## Each ring gets the two neighbours (same battery) that cover most of it: the nearest, and the nearest on its other side.
	for c in circles:
		var one := Vector2(99, 99)
		var two := Vector2(99, 99)
		var hide := false
		var list := []
		for q in circles:
			if q[1] == c[1] or q[2] != c[2]:
				continue
			var d := Vector2(q[3].x - c[3].x, q[3].z - c[3].z) / Rules.GAT_ROCKET_RADIUS
			if d.length() < 0.12:                         # the same spot: one ring for both
				hide = hide or int(q[1]) < int(c[1])
			elif d.length() < 2.0:
				list.append(d)
		if hide:
			list.clear()
		if not list.is_empty():
			list.sort_custom(func(m, n): return m.length_squared() < n.length_squared())
			one = list[0]
			var other := list.filter(func(m): return (m as Vector2).dot(one) < 0.0)
			if not other.is_empty():
				two = other[0]
			elif list.size() > 1:
				two = list[1]
		_rings.set_instance_custom_data(c[0], Color(one.x, one.y, two.x, two.y))
		if hide:
			_rings.set_instance_color(c[0], Color(0, 0, 0, 0))


func _draw_marks(sim: Sim) -> void:
	var i := 0
	for m in _marks.duplicate():
		var age: float = (sim.time - float(m[0])) / MARK_T
		if age < 0.0 or age >= 1.0:
			_marks.erase(m)
			continue
		var rad: float = Rules.GAT_ROCKET_RADIUS
		_splats.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(rad, 1, rad)), (m[1] as Vector3) + Vector3(0, 0.2 + 0.004 * i, 0)))
		_splats.set_instance_color(i, _seat_col(str(m[2])).darkened(0.15))
		_splats.set_instance_custom_data(i, Color(age, fposmod(float(m[0]) * 7.3, TAU), 0, 0))
		i += 1
	_splats.visible_instance_count = i


static func arc(from: Vector3, axis: Vector3, to: Vector3, u: float) -> Vector3:
	## Thrown out along its tube, climbing, turning, falling on the column from above (a cubic curve).
	var end := to + Vector3(0, 0.6, 0)
	return from.bezier_interpolate(from + axis * THROW, end + Vector3(0, FALL, 0), end, u)


func _mouth(r: Dictionary, a: Dictionary) -> Transform3D:
	## The tube a rocket leaves: the middle of the rocket as it stands there, +Y along the tube.
	a["size"] = 1.0
	var g: Dictionary = cfx._guns.get(int(r.get("node", -1)), {})
	if g.has("rack") and is_instance_valid(g["rack"]["yaw"]):
		var tubes: Array = g["rack"]["tubes"]
		var xf := (tubes[mini(int(r["tube"]), tubes.size() - 1)] as Node3D).global_transform.orthonormalized()
		a["size"] = g["rack"]["size"]
		return Transform3D(xf.basis, xf * Vector3(0, _mid * float(a["size"]), 0))
	return Transform3D(Basis(), (cfx.sim.nodes[int(r["node"])]["pos"] as Vector3) + Vector3(0, 5.0, 0))


static func _seat_col(seat: String) -> Color:
	return Rules.seat_color(seat) if seat != "" else Color(0.62, 0.66, 0.70)


func _land(a: Dictionary, detail: float) -> void:
	var at: Vector3 = (a["at"] as Vector3) + Vector3(0, 0.5, 0)
	var col := _seat_col(str(a["seat"]))
	if _marks.size() >= MARKS:
		_marks.pop_front()
	_marks.append([cfx.sim.time, a["at"], a["seat"]])
	cfx._spark(at, Vector3.ZERO, col.lerp(Color.WHITE, 0.45) * 1.6, 4.2, 0.16, 0.0)
	if str(a.get("foe", "")) != "" and not Juice.reduced():   # the killed line's own goo, thrown high and wide
		var red := _seat_col(str(a["foe"]))
		for i in range(int(14 * detail) + 4):
			var g := randf() * TAU
			cfx._spark(at, Vector3(cos(g) * randf_range(2.0, 6.0), randf_range(6.0, 11.0), sin(g) * randf_range(2.0, 6.0)), red * 1.1, randf_range(0.6, 1.0), randf_range(0.6, 0.95), 18.0)
	for i in range(int(26 * detail) + 6):               # a crown of goo thrown out to the circle's edge
		var ang := randf() * TAU
		var v := Vector3(cos(ang) * randf_range(3.0, 7.0), randf_range(3.5, 8.0), sin(ang) * randf_range(3.0, 7.0))
		cfx._spark(at, v, col * 1.2, randf_range(0.35, 0.75), randf_range(0.4, 0.65), 18.0)


func _reach(sim: Sim) -> void:
	## The reach, drawn while the battery's card is open.
	var hud = cfx.world.get("hud")
	var id: int = int(hud.get("inspector_id")) if hud != null and hud.get("inspector_id") != null else -1
	var on: bool = id >= 0 and id < sim.nodes.size() and sim.nodes[id]["structure"] == "machinegoon" and sim.nodes[id]["build_kind"] == ""
	_ring.visible = on
	if not on:
		return
	var col := _seat_col(str(sim.nodes[id]["owner"]))
	_ring_mat.albedo_color = Color(col.r, col.g, col.b, 0.75)
	_lay_ring(_ring, sim, sim.nodes[id])


static func _lay_ring(ring: MeshInstance3D, sim: Sim, n: Dictionary) -> void:
	var r := sim.reach_of(n)
	ring.global_transform = Transform3D(Basis().scaled(Vector3(r, 1, r)), (n["pos"] as Vector3) + Vector3(0, 0.35, 0))


func _show_turned(sim: Sim) -> void:
	## Every vat that is a battery for now: its real reach on the ground and when it is a vat again, before the machine.
	for n in sim.nodes:
		var id: int = n["id"]
		var left := sim.turned_left(n)
		if left <= 0:
			if _changed.has(id):
				(_changed[id]["ring"] as Node).queue_free()
				(_changed[id]["label"] as Node).queue_free()
				_changed.erase(id)
			continue
		if not _changed.has(id):
			var ring := _ring.duplicate() as MeshInstance3D
			ring.material_override = _ring_mat.duplicate()
			add_child(ring)
			var l := Label3D.new()
			TopBand.tag(l)
			l.font = COUNT_FONT
			l.font_size = 96
			l.pixel_size = 1.7 / 96.0
			l.outline_size = 30
			l.outline_modulate = Color(0.02, 0.02, 0.05, 0.95)
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.render_priority = 2
			l.outline_render_priority = 1
			add_child(l)
			_changed[id] = {"ring": ring, "label": l}
		var col := _seat_col(str(n["owner"]))
		var r: MeshInstance3D = _changed[id]["ring"]
		r.visible = true
		(r.material_override as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, 0.75)
		_lay_ring(r, sim, n)
		var label: Label3D = _changed[id]["label"]
		var text := "VAT IN %d" % left
		if label.text != text:
			label.text = text
		label.position = (n["pos"] as Vector3) + Rules.front_dir() * 5.6 + Vector3(0, 0.6, 0)   # the free floor before it: the rockets need the air
