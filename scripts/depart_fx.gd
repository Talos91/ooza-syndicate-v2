class_name DepartFx
extends Node3D
## LAST STAND DEPARTURE (Daniele, 2026-12-28: "platform depart don't crash still agree on the effect to make it more apparent").
## View only: it reads Sim.is_warned / drop_in (a guest has both from the snapshot) and never drives anything. Per warned platform:
##  - the PLATFORM'S OWN NEON (the painted rim ring and the lights on its side, both the model's) blinks with its own countdown: once a second, twice under 5 s,
##    three times under 2.5 s (never faster: photosensitivity)
##  - ENGINES: their glow on the goo under it, growing over the whole warning (the seat's neon, as the flight)
## Nothing is added to the model (Daniele, 2026-12-28: "make the platform neon blink, not adding new lights not on the model").
##  - SHAKE of the platform and what stands on it over the last SHAKE_S s
## launched(): a wave runs over the goo where it stood. Reduced motion: no shake, no blinking (the neon stays lit).

const NEON := "Platform__vat_goo"          # the lights on the platform's side (Platform_slot); the ring is SlotPlatform.blink
const SHAKE_S := 3.0
const SHAKE_M := 0.09
const WAVE_S := 1.7
const WAVE_R := 3.2                       # the wave's last radius over Rules.R

var sim: Sim
var vis: Dictionary
var floor_y := -16.0                      # the goo's surface (WorldLayer), set by main
var _on := {}                             # node id -> its set (see _make)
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
	for w in _waves.duplicate():
		w["t"] += dt
		var u: float = float(w["t"]) / WAVE_S
		if u >= 1.0:
			(w["mi"] as Node).queue_free()
			_waves.erase(w)
			continue
		var r := Rules.R * lerpf(0.9, WAVE_R, 1.0 - (1.0 - u) * (1.0 - u))
		(w["mi"] as Node3D).scale = Vector3(r, 1.6 * (1.0 - u) + 0.05, r)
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
	var low := Vector3(pos.x, maxf(floor_y + 0.3, pos.y - 7.0), pos.z)
	var mi := MeshInstance3D.new()
	mi.mesh = _shape("wave")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = goo.lerp(col, 0.12)
	mi.material_override = m
	add_child(mi)
	mi.position = low
	mi.scale = Vector3(Rules.R * 0.9, 1.6, Rules.R * 0.9)
	_waves.append({"mi": mi, "mat": m, "t": 0.0, "a": 0.7})
	if not Juice.reduced():                             # drops thrown up all round where it stood
		var sp := CPUParticles3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.32
		ball.height = 0.64
		ball.radial_segments = 10
		ball.rings = 5
		ball.material = Mats.glow(goo * 1.25, 1.0)
		sp.mesh = ball
		sp.amount = 18 if Rules.low_detail else 36
		sp.one_shot = true
		sp.explosiveness = 0.95
		sp.lifetime = 1.3
		sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		sp.emission_ring_axis = Vector3.UP
		sp.emission_ring_radius = Rules.R * 0.95
		sp.emission_ring_inner_radius = Rules.R * 0.7
		sp.emission_ring_height = 0.2
		sp.direction = Vector3.UP
		sp.spread = 38.0
		sp.initial_velocity_min = 7.0
		sp.initial_velocity_max = 13.0
		sp.gravity = Vector3(0, -18, 0)
		sp.scale_amount_min = 0.5
		sp.scale_amount_max = 1.5
		add_child(sp)
		sp.position = low
		sp.emitting = true
		get_tree().create_timer(2.0).timeout.connect(sp.queue_free)


static func _shape(what: String) -> Resource:
	if _mesh.has(what):
		return _mesh[what]
	var r: Resource = null
	match what:
		"glow":
			r = _fan([[0.0, 0.0, 0.75], [0.55, 0.0, 0.75], [0.8, 0.0, 0.32], [1.0, 0.0, 0.0]], 36)
		"wave":
			r = _fan([[0.45, 0.0, 0.0], [0.8, 0.35, 0.35], [0.93, 1.0, 0.8], [0.955, 1.0, 1.0], [0.97, 0.8, 0.55], [1.0, 0.0, 0.0]], 56)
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
	return st.commit()
