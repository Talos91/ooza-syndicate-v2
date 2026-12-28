class_name DepartFx
extends Node3D
## LAST STAND DEPARTURE (Daniele, 2026-12-28: "platform depart don't crash still agree on the effect to make it more apparent").
## View only: it reads Sim.is_warned / drop_in (a guest has both from the snapshot) and never drives anything. Per warned platform:
##  - LAMPS on the rim blink with its own countdown: once a second, twice under 5 s, three times under 2.5 s (never faster: photosensitivity)
##  - ENGINES: a glow on the goo under it and four jets under its edge, growing over the whole warning (the seat's neon, as the flight)
##  - CLAMPS hold every standing bridge and swing open one after the other between CLAMP_FROM and CLAMP_TO s
##  - SHAKE of the platform and what stands on it over the last SHAKE_S s
## launched(): a wave runs over the goo where it stood. Reduced motion: no shake, no blinking (the lamps stay lit).

const LAMPS := 12
const CLAMP_FROM := 4.0
const CLAMP_TO := 2.0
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
	var top := Node3D.new()                             # what stands on the platform: shakes and flies with it
	add_child(top)
	top.position = pos
	var on := Mats.glow(Rules.state_color("warn").lerp(Color(1.0, 0.85, 0.5), 0.45), 1.0)
	var off := StandardMaterial3D.new()
	off.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	off.albedo_color = Color(0.16, 0.10, 0.07)
	var lamps := MultiMesh.new()
	lamps.transform_format = MultiMesh.TRANSFORM_3D
	lamps.mesh = _shape("lamp")
	lamps.instance_count = LAMPS
	for i in range(LAMPS):
		var a := TAU * (i + 0.5) / LAMPS
		lamps.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cos(a) * (Rules.R - 0.5), 0.25, sin(a) * (Rules.R - 0.5))))
	var lm := MultiMeshInstance3D.new()
	lm.multimesh = lamps
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top.add_child(lm)
	var clamps := []
	for i in range(sim.edges.size()):                   # a clamp on each bridge that stands now
		var e: Dictionary = sim.edges[i]
		if e["a"] != id and e["b"] != id or not sim.is_edge_open(i) or e.get("plaza", false):
			continue
		var line := sim.deck_line(i)
		if line.size() < 2:
			continue
		var at: Vector3 = line[0] if e["a"] == id else line[-1]
		var out := Vector3(at.x - pos.x, 0.0, at.z - pos.z).normalized()
		var side := out.cross(Vector3.UP)
		for s in [-1.0, 1.0]:
			var arm := MeshInstance3D.new()
			arm.mesh = _shape("arm")
			arm.material_override = _shape("bronze")
			top.add_child(arm)
			arm.position = at - pos + side * s * 1.9 - out * 0.9 + Vector3(0, 0.3, 0)
			clamps.append({"n": arm, "out": out, "k": clamps.size() / 2})
	var jets := Node3D.new()
	add_child(jets)
	jets.position = pos + Vector3(0, -0.5, 0)
	var jm := StandardMaterial3D.new()
	jm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	jm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	jm.cull_mode = BaseMaterial3D.CULL_DISABLED
	jm.vertex_color_use_as_albedo = true
	jm.albedo_color = col.lerp(Color.WHITE, 0.25)
	for i in range(5):                                  # under the half of the edge the camera sees
		var a := Rules.view_yaw * -1.0 + PI * 0.5 + (i - 2) * 0.62
		var j := MeshInstance3D.new()
		j.mesh = _shape("jet")
		j.material_override = jm
		j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jets.add_child(j)
		j.position = Vector3(cos(a), 0, sin(a)) * (Rules.R - 1.0)
	var gm := jm.duplicate() as StandardMaterial3D
	gm.albedo_color = col
	var glow := MeshInstance3D.new()                    # the light of the engines on the goo below
	glow.mesh = _shape("glow")
	glow.material_override = gm
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	glow.position = Vector3(pos.x, maxf(floor_y + 0.25, pos.y - 7.0), pos.z)
	return {"top": top, "lm": lm, "on": on, "off": off, "clamps": clamps, "jets": jets, "jm": jm, "glow": glow, "gm": gm, "col": col, "base": [], "shaking": false}


func _step(d: Dictionary, n: Dictionary, left: float) -> void:
	var calm := Juice.reduced()
	(d["lm"] as MultiMeshInstance3D).material_override = d["on"] if calm or lit(left) else d["off"]
	var w := warm(left)
	var flick := 1.0 if calm else 1.0 + 0.12 * sin(sim.time * 31.0) + 0.08 * sin(sim.time * 47.0 + 1.0)
	(d["jets"] as Node3D).scale = Vector3(1.0, maxf(0.02, (0.25 + 1.0 * w * w) * flick), 1.0)
	(d["jm"] as StandardMaterial3D).albedo_color.a = clampf(0.25 + 0.9 * w, 0.0, 1.0)
	(d["gm"] as StandardMaterial3D).albedo_color.a = clampf(0.08 + 0.75 * w * w, 0.0, 1.0) * flick
	(d["glow"] as Node3D).scale = Vector3.ONE * Rules.R * lerpf(1.15, 1.75, w)
	var clamps: Array = d["clamps"]
	var many := maxi(1, clamps.size() / 2)
	for c in clamps:                                    # shut: a latch lying over the joint; open: thrown up and back
		var from := lerpf(CLAMP_FROM, CLAMP_TO + 0.35, float(c["k"]) / many)
		var u := ease(clampf((from - left) / 0.35, 0.0, 1.0), 0.4)
		var o: Vector3 = c["out"]
		(c["n"] as Node3D).basis = Basis(o, Vector3.UP, o.cross(Vector3.UP)) * Basis(Vector3(0, 0, 1), 1.9 * u)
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
		(d["top"] as Node3D).position = (n["pos"] as Vector3) + off


func _still(d: Dictionary) -> void:
	for x in d["base"]:
		if is_instance_valid(x[0]):
			(x[0] as Node3D).position = x[1]
	d["base"] = []


func _drop(id: int) -> void:
	var d: Dictionary = _on[id]
	_still(d)
	for k in ["top", "jets", "glow"]:
		(d[k] as Node).queue_free()
	_on.erase(id)


func launched(id: int, seat: String) -> Array:
	## Fx._collapse, before it lifts the platform: everything back in its place, the wave starts. Returns the pieces that fly along.
	var pos: Vector3 = sim.nodes[id]["pos"]
	var col: Color = Rules.seat_color(seat) if seat != "" else Color(0.62, 0.65, 0.68)
	var out := []
	if _on.has(id):
		var d: Dictionary = _on[id]
		_still(d)
		(d["lm"] as MultiMeshInstance3D).material_override = d["on"]
		var top: Node3D = d["top"]
		top.position = pos
		out.append(top)
		var jets: Node3D = d["jets"]                       # the engines at full power fly along, their light on the goo goes out
		jets.position = pos + Vector3(0, -0.5, 0)
		jets.scale = Vector3(1.25, 1.9, 1.25)
		(d["jm"] as StandardMaterial3D).albedo_color.a = 1.0
		out.append(jets)
		var tw := create_tween()
		tw.tween_property(d["gm"], "albedo_color:a", 0.0, 0.7)
		tw.tween_callback((d["glow"] as Node).queue_free)
		get_tree().create_timer(Rules.QUOTA_LAUNCH_TIME + 1.0).timeout.connect(jets.queue_free)
		_on.erase(id)
		get_tree().create_timer(Rules.QUOTA_LAUNCH_TIME + 1.0).timeout.connect(top.queue_free)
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
		ball.radial_segments = 6
		ball.rings = 3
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
	return out


static func _shape(what: String) -> Resource:
	if _mesh.has(what):
		return _mesh[what]
	var r: Resource = null
	match what:
		"lamp":
			var s := SphereMesh.new()
			s.radius = 0.44
			s.height = 0.7
			s.radial_segments = 8
			s.rings = 4
			r = s
		"bronze":
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			r = m
		"arm":                                          # x = out along the bridge: a drum on the platform, a bar over the joint, a claw on the deck
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_block(st, Vector3(0.0, 0.1, 0.0), Vector3(0.9, 0.9, 1.0), Color(0.33, 0.19, 0.11))
			_block(st, Vector3(1.1, 0.3, 0.0), Vector3(2.0, 0.4, 0.62), Color(0.86, 0.52, 0.22))
			_block(st, Vector3(2.15, 0.12, 0.0), Vector3(0.45, 0.75, 0.95), Color(0.95, 0.66, 0.32))
			r = st.commit()
		"jet":
			r = _fan([[0.75, 0.0, 0.95], [0.5, -1.6, 0.5], [0.05, -3.4, 0.0]], 8)
		"glow":
			r = _fan([[0.0, 0.0, 0.75], [0.55, 0.0, 0.75], [0.8, 0.0, 0.32], [1.0, 0.0, 0.0]], 36)
		"wave":
			r = _fan([[0.45, 0.0, 0.0], [0.8, 0.35, 0.35], [0.93, 1.0, 0.8], [0.955, 1.0, 1.0], [0.97, 0.8, 0.55], [1.0, 0.0, 0.0]], 56)
	_mesh[what] = r
	return r


static func _block(st: SurfaceTool, at: Vector3, size: Vector3, c: Color) -> void:
	## A box with its light painted on: bright on top, dark towards the back and below.
	for f: Array in [[Vector3.UP, 1.0], [Vector3.DOWN, 0.4], [Vector3.LEFT, 0.62], [Vector3.RIGHT, 0.7], [Vector3.BACK, 0.75], [Vector3.FORWARD, 0.55]]:
		var n: Vector3 = f[0]
		var u := Vector3(n.y, n.z, n.x).abs()
		var w := n.cross(u)
		st.set_color(Color(c.r * float(f[1]), c.g * float(f[1]), c.b * float(f[1])))
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.add_vertex(at + (n + u * q.x + w * q.y) * size * 0.5)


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
