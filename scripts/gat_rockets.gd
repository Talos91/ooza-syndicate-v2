class_name GatRockets
extends Node3D
## GOO ROCKETS, the view (trial, only with --gat-rockets; the rules are Sim._fire_battery / _step_rockets). Placeholder looks until
## Astra's battery exists: a rack of 1 / 2 / 4 fat tubes in place of the Googatling's gun, goo rockets in the seat colour with a
## short trail, a circle on the ground where each one will land, a splash. Reads the Sim's state only (sim.rockets travels in the
## snapshots), so an online guest sees the same. Everything in the air is two MultiMeshes with a fixed cap.

const CAP := 64                      # rockets drawn at once (a T3 battery has at most 4 in the air)
const APEX := 9.0                    # m the arc rises over the straight line
const TILT := 1.22                   # rad: the tubes' lean from flat (70 degrees)
const TUBE := {1: 0.80, 2: 0.66, 3: 0.52}      # tube radius by tier
const SEATS := {1: [Vector2.ZERO], 2: [Vector2(-0.74, 0), Vector2(0.74, 0)],
		3: [Vector2(-0.58, -0.58), Vector2(0.58, -0.58), Vector2(-0.58, 0.58), Vector2(0.58, 0.58)]}
const DARK := Color(0.09, 0.10, 0.12)
const GOLD := Color(0.85, 0.62, 0.25)

var cfx: CombatFx
var _mm: MultiMesh
var _rings: MultiMesh
var _air := {}                       # rocket id -> {from, at, seat, tier, t0, land, seen, done}
var _ring: MeshInstance3D            # the reach of the inspected battery
var _ring_mat: StandardMaterial3D
var shown_max := 0                   # probes: the most rockets drawn in one frame


func setup(c: CombatFx) -> void:
	cfx = c
	_mm = _multi(rocket_mesh(), _goo_mat())
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flat.vertex_color_use_as_albedo = true
	flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rings = _multi(_circle(0.88, 32), flat)
	_ring = MeshInstance3D.new()
	_ring.mesh = _circle(0.982, 96)
	_ring_mat = flat.duplicate()
	_ring_mat.vertex_color_use_as_albedo = false
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


func _multi(mesh: Mesh, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
	add_child(mi)
	return mm


static func _goo_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvoid fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 0.25; EMISSION = COLOR.rgb * 0.55; }"
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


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
	## The placeholder launcher on the gun's own turning axis; the gun is hidden. {yaw: Node3D, tubes: [Node3D], noses: [MeshInstance3D]}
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
	tilt.rotation.x = PI * 0.5 - TILT                  # +Y leans toward +Z, where the rack looks
	var t: int = clampi(tier, 1, 3)
	var r: float = TUBE[t]
	var wide := r + (SEATS[t][-1] as Vector2).x
	for s in [-1.0, 1.0]:                               # the two side arms
		var arm := BoxMesh.new()
		arm.size = Vector3(0.24, 1.7, 0.7)
		_part(yaw, arm, dark, Vector3(s * (wide + 0.10), 1.55, 0))
	var tubes := []
	var noses := []
	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = r * 0.80
	nose_mesh.height = r * 1.9
	nose_mesh.radial_segments = 14
	nose_mesh.rings = 7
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
		var goo := StandardMaterial3D.new()
		goo.emission_enabled = true
		goo.roughness = 0.25
		noses.append(_part(tube, nose_mesh, goo, Vector3(0, 1.12, 0)))
		tubes.append(tube)
	return {"yaw": yaw, "tubes": tubes, "noses": noses}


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
	## One battery this frame: the rack turns to its target, each tube shows its rocket when it is loaded and paid for.
	var sim: Sim = cfx.sim
	var rk: Dictionary = g["rack"]
	var shot: Dictionary = n.get("shot", {})
	var want: float = g["yaw"]
	if not shot.is_empty() and sim.time - float(shot.get("t", -99.0)) < 2.5:
		var d: Vector3 = root.global_transform.basis.inverse() * ((shot["pos"] as Vector3) - root.global_position)
		if Vector2(d.x, d.z).length() > 0.3:
			want = atan2(d.x, d.z)
	else:
		want = 0.55 * sin(sim.time * 0.45 + float(n["id"]))   # nothing in range: a slow watchful sweep
	g["yaw"] = lerp_angle(float(g["yaw"]), want, minf(1.0, dt * 7.0))
	(rk["yaw"] as Node3D).rotation.y = g["yaw"]
	var price := maxf(0.001, Sim.rocket_load(n) * Sim.gat_ammo())
	var paid := int(floor((float(n["units"]) + 0.0001) / price))
	var ready := clampf(1.0 - float(n.get("cannon_cd", 0.0)) / 0.5, 0.0, 1.0)      # they rise in the last half second of the reload
	var col: Color = Rules.seat_color(n["owner"]) if n["owner"] != "" else CombatFx.GAT_PIP_DIM * 4.0
	var noses: Array = rk["noses"]
	for i in range(noses.size()):
		var nose: MeshInstance3D = noses[i]
		var k := ready if i < paid else 0.0
		nose.visible = k > 0.02
		nose.position.y = lerpf(0.4, 1.12, k)
		var mat: StandardMaterial3D = nose.material_override
		mat.albedo_color = col
		mat.emission = col * 0.6


# ------------------------------------------------------------------ in the air
func sync(dt: float) -> void:
	var sim: Sim = cfx.sim
	var now := {}
	for r in sim.rockets:
		var id := int(r["id"])
		now[id] = true
		var a: Dictionary = _air.get(id, {})
		if a.is_empty():
			a = {"from": _mouth(r), "at": r["at"], "seat": r["seat"], "tier": int(r["tier"]), "t0": float(r["t0"]), "land": float(r["land"]), "pos": Vector3.ZERO}
			_air[id] = a
		a["want"] = r["at"]
	var k := 0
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
		a["at"] = (a["at"] as Vector3).lerp(a["want"], minf(1.0, dt * 14.0))
		var col := _seat_col(str(a["seat"]))
		var p := arc(a["from"], a["at"], minf(u, 1.0))
		var q := arc(a["from"], a["at"], minf(u, 1.0) + 0.02)
		if k < CAP:
			var y := (q - p).normalized()
			var x := y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
			var s: float = {1: 1.15, 2: 1.0, 3: 0.85}[a["tier"]]
			_mm.set_instance_transform(k, Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * s), p))
			_mm.set_instance_color(k, col)
			var rad: float = Rules.GAT_ROCKET_RADIUS * lerpf(1.35, 1.0, minf(u, 1.0))
			_rings.set_instance_transform(k, Transform3D(Basis().scaled(Vector3(rad, 1, rad)), (a["at"] as Vector3) + Vector3(0, 0.28, 0)))
			_rings.set_instance_color(k, Color(col.r, col.g, col.b, 0.85 * smoothstep(0.1, 0.6, u)))
			k += 1
		if not Juice.reduced():
			for i in range(cfx._count(46.0 * detail * dt)):   # the short trail
				cfx._spark(p - (q - p).normalized() * 1.1, Vector3(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6), randf_range(-0.6, 0.6)), col * 1.2, randf_range(0.35, 0.6), randf_range(0.18, 0.32), 0.0)
	_mm.visible_instance_count = k
	_rings.visible_instance_count = k
	shown_max = maxi(shown_max, k)
	_reach(sim)


static func arc(from: Vector3, to: Vector3, u: float) -> Vector3:
	## Straight up out of the tube first, then over and down on the column.
	var h := smoothstep(0.12, 1.0, u)
	var p := from.lerp(to, h)
	p.y = lerpf(from.y, to.y + 0.6, u * u) + 4.0 * APEX * u * (1.0 - u)
	return p


func _mouth(r: Dictionary) -> Vector3:
	var g: Dictionary = cfx._guns.get(int(r["node"]), {})
	if g.has("rack") and is_instance_valid(g["rack"]["yaw"]):
		var tubes: Array = g["rack"]["tubes"]
		var tube: Node3D = tubes[mini(int(r["tube"]), tubes.size() - 1)]
		return tube.global_transform * Vector3(0, 1.1, 0)
	return (cfx.sim.nodes[int(r["node"])]["pos"] as Vector3) + Vector3(0, 5.0, 0)


static func _seat_col(seat: String) -> Color:
	return Rules.seat_color(seat) if seat != "" else Color(0.62, 0.66, 0.70)


func _land(a: Dictionary, detail: float) -> void:
	var at: Vector3 = (a["at"] as Vector3) + Vector3(0, 0.5, 0)
	var col := _seat_col(str(a["seat"]))
	cfx._spark(at, Vector3.ZERO, col.lerp(Color.WHITE, 0.45) * 1.6, 4.2, 0.16, 0.0)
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
	_ring.global_transform = Transform3D(Basis().scaled(Vector3(Sim.gat_reach(), 1, Sim.gat_reach())), (sim.nodes[id]["pos"] as Vector3) + Vector3(0, 0.35, 0))
