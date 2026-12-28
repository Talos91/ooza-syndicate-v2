class_name DepartFx
extends Node3D
## LAST STAND DEPARTURE (Daniele, 2026-12-28: "platform depart don't crash still agree on the effect to make it more apparent").
## View only: it reads Sim.is_warned / drop_in (a guest has both from the snapshot) and never drives anything. Per warned platform:
##  - the PLATFORM'S OWN NEON (the painted rim ring and the lights on its side, both the model's) blinks with its own countdown: once a second, twice under 5 s,
##    three times under 2.5 s (never faster: photosensitivity)
##  - ENGINES: their glow on the goo under it, growing over the whole warning (the seat's neon, as the flight)
## Nothing is added to the model (Daniele, 2026-12-28: "make the platform neon blink, not adding new lights not on the model").
##  - SHAKE of the platform and what stands on it over the last SHAKE_S s
## launched(): dust and drops, a thin ripple where there is goo; _tidy(): nothing of it stays behind. Reduced motion: no shake, no blinking (the neon stays lit).

const NEON := "Platform__vat_goo"          # the lights on the platform's side (Platform_slot); the ring is SlotPlatform.blink
const SHAKE_S := 3.0
const SHAKE_M := 0.09
const WAVE_S := 1.7
const WAVE_R := 3.2                       # the wave's last radius over Rules.R

var sim: Sim
var vis: Dictionary
var floor_y := -16.0                      # the goo's surface (WorldLayer), set by main
var _on := {}                             # node id -> its set (see _make)
var world_layer: Node3D                   # set by main: the lake's level now
var _tidied := {}
var _waves := []
static var _mesh := {}


func setup(s: Sim, v: Dictionary) -> void:
	sim = s
	vis = v


static func blink_hz(left: float) -> float:
	return 1.0 if left > 5.0 else (2.0 if left > 2.5 else 3.0)


static func lit(left: float) -> bool:
	## On for the first half of every beat; the beats sit on the whole seconds of the countdown.
	return fposmod(-left * blink_hz(left), 1.0) < 0.5


static func warm(left: float) -> float:
	return clampf(1.0 - left / Rules.LAST_STAND_WARNING, 0.0, 1.0)


func sync(dt: float) -> void:
	if sim == null:
		return
	for n in sim.nodes:
		var id: int = n["id"]
		var left: float = (sim.drop_in(id) if sim.v3 else sim.last_stand_warn_t) if sim.is_warned(id) else -1.0
		var show: bool = left >= 0.0 and left <= Rules.LAST_STAND_WARNING and not sim.collapsed.get(id, false) and not sim.over
		if show and not _on.has(id):
			_on[id] = _make(n)
		elif not show and _on.has(id):
			if left > Rules.LAST_STAND_WARNING + 0.5 or left < 0.0 or sim.over or sim.collapsed.get(id, false):
				_drop(id)
			continue
		if show:
			_step(_on[id], n, left)
	for id in sim.collapsed:
		if sim.collapsed[id] and not _tidied.has(id):
			_tidy(id)
	for w in _waves.duplicate():
		w["t"] += dt
		var u: float = float(w["t"]) / WAVE_S
		if u >= 1.0:
			(w["mi"] as Node).queue_free()
			_waves.erase(w)
			continue
		var r := Rules.R * lerpf(0.9, WAVE_R, 1.0 - (1.0 - u) * (1.0 - u))
		(w["mi"] as Node3D).scale = Vector3(r, 1.0, r)
		(w["mat"] as StandardMaterial3D).albedo_color.a = minf(1.0, (1.0 - u) * 1.6) * float(w["a"])


func _make(n: Dictionary) -> Dictionary:
	var id: int = n["id"]
	var pos: Vector3 = n["pos"]
	var col: Color = Rules.seat_color(n["owner"]) if n["owner"] != "" else Color(0.62, 0.65, 0.68)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	gm.vertex_color_use_as_albedo = true
	gm.albedo_color = col
	var glow := MeshInstance3D.new()                    # the light of the engines on the goo below
	glow.mesh = _shape("glow")
	glow.material_override = gm
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	glow.position = Vector3(pos.x, maxf(floor_y + 0.25, pos.y - 7.0), pos.z)
	return {"neon": _neon(id), "was": [], "lit": null, "plat": vis[id]["platform"], "glow": glow, "gm": gm, "base": [], "shaking": false}


func _neon(id: int) -> Array:
	var out := []
	for p in vis[id]["parts"]:
		if is_instance_valid(p):
			out.append_array((p as Node).find_children(NEON, "MeshInstance3D", true, false))
	return out


func _light(d: Dictionary, on: bool) -> void:
	## Dark: each surface keeps what it wore and shows the kit's unlit trim. Lit: it gets that back, unless a capture has recoloured it.
	if on == d["lit"]:
		return
	d["lit"] = on
	_rim(d, 1 if on else 0)
	var off := Mats.light_color(Fx.TRIM_OFF, "trim_off")
	if on:
		for x in d["was"]:
			if is_instance_valid(x[0]) and (x[0] as MeshInstance3D).get_surface_override_material(x[1]) == off:
				(x[0] as MeshInstance3D).set_surface_override_material(x[1], x[2])
		d["was"] = []
	else:
		for mi in d["neon"]:
			if is_instance_valid(mi):
				for s in range((mi as MeshInstance3D).mesh.get_surface_count()):
					d["was"].append([mi, s, (mi as MeshInstance3D).get_surface_override_material(s)])
					(mi as MeshInstance3D).set_surface_override_material(s, off)
	MapBatch.refresh_meshes((d["neon"] as Array).filter(func(m): return is_instance_valid(m)))


func _rim(d: Dictionary, state: int) -> void:
	if is_instance_valid(d["plat"]) and (d["plat"] as Node).has_method("blink"):
		d["plat"].call("blink", state)


func _step(d: Dictionary, n: Dictionary, left: float) -> void:
	var calm := Juice.reduced()
	_light(d, calm or lit(left))
	var w := warm(left)
	var flick := 1.0 if calm else 1.0 + 0.12 * sin(sim.time * 31.0) + 0.08 * sin(sim.time * 47.0 + 1.0)
	(d["gm"] as StandardMaterial3D).albedo_color.a = clampf(0.08 + 0.75 * w * w, 0.0, 1.0) * flick
	(d["glow"] as Node3D).scale = Vector3.ONE * Rules.R * lerpf(1.15, 1.75, w)
	if left < SHAKE_S and not calm:
		if not d["shaking"]:
			d["shaking"] = true
			var parts: Array = vis[n["id"]]["parts"]
			MapBatch.release(parts)
			for p in parts:
				if is_instance_valid(p) and p is Node3D:
					d["base"].append([p, (p as Node3D).position])
		var a := SHAKE_M * (1.0 - left / SHAKE_S)
		var off := Vector3(sin(sim.time * 53.0), 0.5 * sin(sim.time * 61.0 + 2.0), sin(sim.time * 43.0 + 1.0)) * a
		for x in d["base"]:
			if is_instance_valid(x[0]):
				(x[0] as Node3D).position = (x[1] as Vector3) + off


func _still(d: Dictionary) -> void:
	for x in d["base"]:
		if is_instance_valid(x[0]):
			(x[0] as Node3D).position = x[1]
	d["base"] = []


func _drop(id: int) -> void:
	var d: Dictionary = _on[id]
	_still(d)
	_light(d, true)
	_rim(d, 2)
	(d["glow"] as Node).queue_free()
	_on.erase(id)


func launched(id: int, seat: String) -> void:
	## Fx._collapse, before it lifts the platform: everything back in its place, the wave starts.
	var pos: Vector3 = sim.nodes[id]["pos"]
	var col: Color = Rules.seat_color(seat) if seat != "" else Color(0.62, 0.65, 0.68)
	if _on.has(id):
		var d: Dictionary = _on[id]
		_still(d)
		_light(d, true)
		var tw := create_tween()
		tw.tween_property(d["gm"], "albedo_color:a", 0.0, 0.7)
		tw.tween_callback((d["glow"] as Node).queue_free)
		_on.erase(id)
	var goo := Color(0.40, 0.50, 0.05)                  # the arena's goo
	var goo_y := _goo_y(pos)
	if not is_nan(goo_y):                                    # a thin ripple ON the goo's surface: the rock hides it wherever the arena is dry
		var mi := MeshInstance3D.new()
		mi.mesh = _shape("wave")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.albedo_color = goo.lerp(Color.WHITE, 0.15)
		mi.material_override = m
		add_child(mi)
		mi.position = Vector3(pos.x, goo_y + 0.12, pos.z)
		mi.scale = Vector3(Rules.R * 0.9, 1.0, Rules.R * 0.9)
		_waves.append({"mi": mi, "mat": m, "t": 0.0, "a": 0.55})
	if Juice.reduced():
		return
	var at := pos + Vector3(0, -2.6, 0)
	var dust := puffs(34, 1.3, Color(0.50, 0.52, 0.54), 0.22)   # blown out all round from under it
	_burst(dust, at, Vector3.ZERO)
	dust.radial_accel_min = 22.0
	dust.radial_accel_max = 34.0
	dust.damping_min = 9.0
	dust.damping_max = 12.0
	dust.emitting = true
	var sp := CPUParticles3D.new()                      # and a few drops of goo
	var ball := SphereMesh.new()
	ball.radius = 0.2
	ball.height = 0.4
	ball.radial_segments = 10
	ball.rings = 5
	ball.material = Mats.glow(goo * 1.1, 1.0)
	sp.mesh = ball
	sp.amount = 10 if Rules.low_detail else 20
	sp.lifetime = 1.1
	_burst(sp, at, Vector3(0, -18, 0))
	sp.direction = Vector3.UP
	sp.spread = 38.0
	sp.initial_velocity_min = 5.0
	sp.initial_velocity_max = 10.0
	sp.scale_amount_min = 0.5
	sp.scale_amount_max = 1.4
	sp.emitting = true


func _burst(p: CPUParticles3D, at: Vector3, fall: Vector3) -> void:
	p.one_shot = true
	p.explosiveness = 0.92
	p.gravity = fall
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = Rules.R * 0.95
	p.emission_ring_inner_radius = Rules.R * 0.6
	p.emission_ring_height = 0.3
	add_child(p)
	p.position = at
	get_tree().create_timer(p.lifetime + 0.8).timeout.connect(p.queue_free)


func _goo_y(pos: Vector3) -> float:
	## The goo's surface under `pos` now: the lake while it stands over them, then the last pools in its bed. NAN = dry.
	var pit = world_layer.pit3d if is_instance_valid(world_layer) else null
	if not is_instance_valid(pit):
		return NAN
	var best := 0.0                                       # the pool with the most open goo inside the ripple's reach
	var y := NAN
	for p in pit.pools:
		var mi := p as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var at := mi.global_transform
		var f := mi.mesh.get_faces()
		var area := 0.0
		for k in range(0, f.size(), 3):
			var a := at * f[k]
			var b := at * f[k + 1]
			var c := at * f[k + 2]
			var m := (a + b + c) / 3.0
			if Vector2(m.x - pos.x, m.z - pos.z).length() < WAVE_R * Rules.R:
				area += (b - a).cross(c - a).length()
		if area > best:
			best = area
			y = (at * mi.get_aabb()).end.y
	if is_instance_valid(pit.lake) and pit.lake.visible:
		y = pit.lake.global_position.y if is_nan(y) else maxf(y, pit.lake.global_position.y)
	return y


func _tidy(id: int) -> void:
	## What belongs to a platform but not to its model, gone with it: the lit line to a touching platform, its contact shadows.
	_tidied[id] = true
	var main := get_parent().get_parent() if get_parent() != null else null
	if main == null:
		return
	for link in sim.adj.get(id, []):
		var gate := main.get_node_or_null("JointGate_%d" % int(link[1]))
		if gate != null:
			(gate as Node3D).visible = false
	var shade = main.get("contact_shade")
	if is_instance_valid(shade):
		shade.gone(id)


static func puffs(n: int, life: float, c: Color, a: float) -> CPUParticles3D:
	## Soft round smoke: billboards with a feathered edge that swell and thin out.
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 4.2
	q.material = _shape("puff")
	p.mesh = q
	p.local_coords = false
	p.amount = n / 2 if Rules.low_detail else n
	p.lifetime = life
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.45))
	grow.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = grow
	var g := Gradient.new()
	g.set_color(0, Color(c, a))
	g.set_color(1, Color(c, 0.0))
	p.color_ramp = g
	return p


static func flame(col: Color) -> MeshInstance3D:
	## The thrust under a climbing platform: white-hot core, soft edge, flicker (shaders/depart_flame.gdshader).
	var mi := MeshInstance3D.new()
	mi.mesh = _shape("flame")
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/depart_flame.gdshader")
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("calm", 1.0 if Juice.reduced() else 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = Rules.R
	return mi


static func _shape(what: String) -> Resource:
	if _mesh.has(what):
		return _mesh[what]
	var r: Resource = null
	match what:
		"glow":
			r = _fan([[0.0, 0.0, 0.75], [0.55, 0.0, 0.75], [0.8, 0.0, 0.32], [1.0, 0.0, 0.0]], 36)
		"wave":
			r = _fan([[0.80, 0.0, 0.0], [0.84, 0.0, 0.35], [0.88, 0.0, 0.0], [0.93, 0.0, 0.0], [0.97, 0.0, 1.0], [1.0, 0.0, 0.0]], 64)
		"flame":                                        # a card that turns to the camera round its own height (the shader): UV.y 0 = platform
			var q := QuadMesh.new()
			q.size = Vector2(Rules.R * 1.5, 19.0)
			q.center_offset = Vector3(0, -9.5, 0)
			r = q
		"puff":
			var g := Gradient.new()
			g.set_color(0, Color(1, 1, 1, 1))
			g.set_color(1, Color(1, 1, 1, 0))
			g.add_point(0.45, Color(1, 1, 1, 0.6))
			var t := GradientTexture2D.new()
			t.gradient = g
			t.fill = GradientTexture2D.FILL_RADIAL
			t.fill_from = Vector2(0.5, 0.5)
			t.fill_to = Vector2(1.0, 0.5)
			var pm := StandardMaterial3D.new()
			pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			pm.billboard_keep_scale = true
			pm.vertex_color_use_as_albedo = true
			pm.albedo_texture = t
			r = pm
	_mesh[what] = r
	return r


static func _fan(prof: Array, seg: int) -> ArrayMesh:
	## A turned shape: [radius, height, opacity] from ring to ring.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(prof.size() - 1):
		for k in range(seg):
			for c in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				var p: Array = prof[c[0]]
				var ang: float = TAU * float(c[1]) / seg
				st.set_color(Color(1, 1, 1, p[2]))
				st.add_vertex(Vector3(cos(ang) * float(p[0]), float(p[1]), sin(ang) * float(p[0])))
	st.generate_normals()
	return st.commit()
