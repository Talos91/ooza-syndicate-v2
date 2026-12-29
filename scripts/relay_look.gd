class_name RelayLook
extends Node3D
## RELAYS IN THE DYNAMO STYLE (approved by Daniele 2026-12-29, on every map; the plan: PLAN-relay-bridges-look). VIEW ONLY: it reads the relay's
## state every frame and never drives it, so an online guest sees the same.
##  - BASE: a skirt in dark metal and bronze under the platform's edge, eleven lamps in its front half: green = ready, red blinking = the bridges
##    are about to move or moving, yellow one by one = recharging. A lamp beside every bridge it moves says the same.
##  - SWITCH: the going bridge breaks into hexagons from the relay outwards, the coming one is built the same way. The real deck stands until
##    the very moment its units fall (Fx calls hex() in place of the drawbridge).
##  - ROTOR: a bronze gear ring turns with the platform, clamps at the bridges' roots open in the warning and snap shut after, a few sparks.
##  - BUTTON: a bronze gauge on a tube; its ring fills with the recharge in the player's colour. The tap target stays Relay_Button's own.
const FILE := "res://assets/dynamo/Dynamo_Relay.glb"
const KINDS := ["switch", "rotation"]
const HEX_R := 0.62                  # a hexagon, middle to corner
const HEX_W := 1.0739                # and across its flats
const SPARKS := 26
const CLAMP_X := 8.34                # where a clamp's foot begins
const DOCK_Z := 2.98                 # a dock from its bridge's middle line
const POST_Z := 2.69                 # a switch's pylon from its bridge's middle line
const POST_GAP := 1.3                # nearer than this two pylons would touch
const DOCK_DOWN := 2.35              # and how far it sinks
const ARM_R := 7.77                  # and where its arms end, just outside the platform
static var on := not "--vats=today" in OS.get_cmdline_user_args()     # the same switch as Family.dynamo, read here: in an exported pack this line can run before Family's, and the relays kept their old look (0.36.1)
static var _paint: ShaderMaterial
static var _hexes := {}              # "tile" / "outline" -> ArrayMesh

var sim: Sim
var vis: Dictionary
var id := -1
var lamp: ShaderMaterial             # its lamps
var ring: ShaderMaterial             # its button's ring
var clamp_mat: ShaderMaterial
var gear: Node3D
var clamps: Array = []               # [Node3D]
var swings: Array = []               # rotor: [[decks, far_len]] (Kit3Relay's)
var sparks: MultiMeshInstance3D
var tiles := {}                      # switch: edge -> MultiMeshInstance3D
var ghosts := {}                     # edge -> MultiMeshInstance3D
var _open := 0.0
var _sunk := 0.0                     # rotor: its docks, 0 up .. 1 below the bridges' way
var marks: Array = []                # what stands at the bridges' ends: [MultiMesh, instance, Transform3D, platform]
var mark_nodes: Array = []           # [MultiMeshInstance3D]
var signs: Array = []                # their lamps: [ShaderMaterial, edge]


static func handles(relay_node: Dictionary) -> bool:
	return on and str(relay_node["relay"]) in KINDS


static func bare(sim_: Sim, ei: int) -> bool:
	## Bridge ei belongs to a relay in this style: when it is away, nothing of it is left but the outline.
	var c := int(sim_.edge_controller.get(ei, -1))
	return on and (c >= 0 and handles(sim_.nodes[c]) or str(sim_.edges[ei].get("proto", "")) == "ferry")


static func build(parent: Node3D, sim_: Sim, vis_: Dictionary, rotors: Dictionary) -> void:
	parent.set_meta("relay_posts", [])
	for n in sim_.nodes:
		if handles(n) and vis_[n["id"]].has("relay_button"):
			var r := RelayLook.new()
			r.name = "RelayLook"
			r.sim = sim_
			r.vis = vis_
			r.id = int(n["id"])
			r.swings = rotors.get(n["id"], [])
			parent.add_child(r)
			r._make(n)
			vis_[n["id"]]["relay_look"] = r


func _part(src: Node, nm: String, mat: Material, to: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nm
	m.mesh = (src.find_child(nm, true, false) as MeshInstance3D).mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)
	return m


func _light(ring_: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/relay_lamp.gdshader")
	m.set_shader_parameter("ring", 1.0 if ring_ else 0.0)
	ArenaA.tone(m)
	return m


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://shaders/relay_body.gdshader")
		_paint.set_shader_parameter("paint", load("res://assets/dynamo/dynamo_relay_paint.png"))
		ArenaA.tone(_paint)
	return _paint


func _make(n: Dictionary) -> void:
	position = n["pos"]
	var src: Node = (load(FILE) as PackedScene).instantiate()
	lamp = _light(false)
	ring = _light(true)
	_part(src, "base", paint(), self)
	_part(src, "base_lamps", lamp, self)
	# the button: the gauge in place of the pad's body and strut; its glyph and its tap target stay
	var pad: Node3D = vis[id]["relay_button"]["node"]
	var turn := 0.0
	for c in pad.find_children("*", "Node3D", true, false):
		var nm := RelayView._base(String(c.name))
		if nm == "Glyph":
			turn = (c as Node3D).rotation.y
		elif nm == "Strut":
			var tube := _part(src, "tube", paint(), pad)
			tube.position.x = (c as Node3D).position.x
			tube.scale.x = (c as Node3D).scale.x
			(c as Node3D).visible = false
		elif nm.begins_with("Relay_Button") and c is MeshInstance3D:
			(c as MeshInstance3D).layers = 0              # (its children stay)
	if pad is MeshInstance3D:
		(pad as MeshInstance3D).layers = 0
	var gauge := _part(src, "button", paint(), pad)
	gauge.rotation.y = turn
	_part(src, "button_ring", ring, gauge)
	var ctrl := []
	for ei in sim.edge_controller:
		if int(sim.edge_controller[ei]) == id:
			ctrl.append(int(ei))
	if n["relay"] == "rotation":
		clamp_mat = paint().duplicate()
		gear = _part(src, "gear", paint(), self)
		for k in range(2):
			var c := Node3D.new()
			add_child(c)
			_part(src, "clamp", clamp_mat, c)
			_part(src, "clamp_lamps", lamp, c)
			c.set_meta("arms", [_part(src, "armL", paint(), c), _part(src, "armR", paint(), c)])
			clamps.append(c)
		for sw in swings:                                # and so do the old posts at the bridges' roots
			for d in sw[0]:
				if (d as Node).has_meta("deck_len"): road(d)
				if String((d as Node).name).contains("Gate"): _hide(d, "")
				elif not (d as Node).has_meta("deck_len") and not (d as Node).has_meta("bridge_kit"): _hide(d, "")
		_make_sparks()
		_make_marks(src, ctrl, "dock")
	else:
		for m in get_parent().find_children("*", "Node3D", true, false).filter(func(x): return x is Kit3Relay and (x as Kit3Relay).kind == "switch"):      # the grey posts, their lights and the arrows on the deck
			if (m as Kit3Relay).decks.any(func(d): return ctrl.any(func(ei): return d in vis["edge_decks"][ei])):
				_hide(m, "RelaySwitch__")
		_make_marks(src, ctrl, "pod")
	for ei in ctrl:
		var line := _line(ei)
		if line["len"] > 1.0 and n["relay"] == "switch":   # hexagons are the switch's alone (Daniele 2026-12-28)
			ghosts[ei] = _grid(ei, line, "outline")
			tiles[ei] = _grid(ei, line, "tile")
	for g in vis["relay_view"].groups:                   # the solid coloured ghosts give way to the outlines
		if int(g["ctrl"]) == id:
			g["items"] = (g["items"] as Array).filter(func(it): return _drop(it))
	src.free()


static func _hide(root: Node, part: String) -> void:
	## Every mesh under root whose name holds `part` draws nothing (layer 0: whoever shows and hides them goes on doing so).
	for mi in root.find_children("*", "GeometryInstance3D", true, false) + ([root] if root is GeometryInstance3D else []):
		if part == "" or String((mi as Node).name).contains(part): (mi as GeometryInstance3D).layers = 0


func _drop(it: Array) -> bool:
	if str(it[0]) == "@route":
		(it[1] as Node3D).visible = false
	return false


# ------------------------------------------------------------------ bridges
func _line(ei: int) -> Dictionary:
	## Where relay bridge ei lies: {"len", "at": func(s) -> Transform3D in the map's space, s from the relay's end, +X along it, deck top y 0}.
	var e: Dictionary = sim.edges[ei]
	var from_a: bool = int(e["a"]) == id
	var g: Dictionary = e["geo"]
	if BridgeRoute.routed(g):
		var l := BridgeRoute.length(g)
		return {"len": l, "at": func(s: float) -> Transform3D: return BridgeRoute.xf(g, s if from_a else l - s, not from_a)}
	var lo := INF
	var hi := -INF
	var t0 := Transform3D()
	var decks: Array = vis["edge_decks"][ei]
	for k in range(decks.size()):
		if (decks[k] as Node).has_meta("deck_len"):
			var t: Transform3D = vis["edge_base"][ei][k]
			if lo == INF:
				t0 = t.orthonormalized()
			var x := (t0.affine_inverse() * t.origin).x
			lo = minf(lo, x)
			hi = maxf(hi, x + float((decks[k] as Node).get_meta("deck_len")))
	if lo == INF:
		return {"len": 0.0, "at": func(_s: float) -> Transform3D: return Transform3D()}
	var near_lo: bool = (t0 * Vector3(lo, 0, 0)).distance_to(position) < (t0 * Vector3(hi, 0, 0)).distance_to(position)
	var flip := Transform3D() if near_lo else Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	return {"len": hi - lo, "at": func(s: float) -> Transform3D: return t0 * Transform3D(Basis.IDENTITY, Vector3(lo + s if near_lo else hi - s, 0, 0)) * flip}


func _grid(ei: int, line: Dictionary, kind: String) -> MultiMeshInstance3D:
	var l: float = line["len"]
	var cols := maxi(2, int(floor((l - 2.0 * HEX_R) / (1.5 * HEX_R))) + 1)
	var step := (l - 2.0 * HEX_R) / (cols - 1)
	var xs := []
	for c in range(cols):
		var zs := [[-1.5, 1.0], [-0.5, 1.0], [0.5, 1.0], [1.5, 1.0]] if c % 2 == 0 else [[-1.0, 1.0], [0.0, 1.0], [1.0, 1.0]] + ([[-1.77, 0.5], [1.77, 0.5]] if kind == "tile" else [])
		for z in zs:
			var s: float = HEX_R + step * c
			xs.append([(line["at"].call(s) as Transform3D) * Transform3D(Basis.from_scale(Vector3(step / (1.5 * HEX_R), 1.0, float(z[1]))), Vector3(0, 0.0 if kind == "tile" else 0.03, float(z[0]) * HEX_W)), s / l])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = kind == "tile"
	mm.mesh = _hex(kind)
	mm.instance_count = xs.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + ei
	for k in range(xs.size()):
		mm.set_instance_transform(k, global_transform.affine_inverse() * (xs[k][0] as Transform3D))
		if kind == "tile":
			mm.set_instance_custom_data(k, Color(xs[k][1], rng.randf(), rng.randf(), 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/relay_hex.gdshader" if kind == "tile" else "res://shaders/relay_ghost.gdshader")
	if kind == "tile":
		ArenaA.tone(mat)
		mi.extra_cull_margin = 4.0
	mi.material_override = mat
	add_child(mi)
	return mi


static func docks_at(centre: Vector3, out: Vector3) -> Array:
	## The two docks of a platform for a bridge that leaves along `out` with its middle line through `centre` (+ any point of it): [Transform3D], in the map's space.
	var res := []
	for s: float in [-DOCK_Z, DOCK_Z]:
		res.append(Transform3D(Basis(Vector3.UP, Rules.heading(out) - asin(clampf(s / 7.6, -1.0, 1.0))), centre))
	return res


static func _hex(kind: String) -> ArrayMesh:
	## "tile": a plate 0.34 thick, its top at y 0; "outline": a flat ring.
	if not _hexes.has(kind):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var p := func(k: int, r: float, y: float) -> Vector3: return Vector3(cos(TAU * k / 6.0) * r, y, sin(TAU * k / 6.0) * r)
		var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3) -> void:
			var order := [a, b, c, a, c, d] if (b - a).cross(c - a).dot(nrm) < 0.0 else [a, c, b, a, d, c]
			for v in order:
				st.set_normal(nrm)
				st.add_vertex(v)
		for k in range(6):
			if kind == "outline":
				quad.call(p.call(k, HEX_R * 0.96, 0.0), p.call(k + 1, HEX_R * 0.96, 0.0), p.call(k + 1, HEX_R * 0.83, 0.0), p.call(k, HEX_R * 0.83, 0.0), Vector3.UP)
				continue
			var a: Vector3 = p.call(k, HEX_R * 0.985, 0.0)
			var b: Vector3 = p.call(k + 1, HEX_R * 0.985, 0.0)
			var low := Vector3(0, -0.34, 0)
			quad.call(Vector3.ZERO, a, a.lerp(b, 0.5), Vector3.ZERO, Vector3.UP)
			quad.call(Vector3.ZERO, a.lerp(b, 0.5), b, Vector3.ZERO, Vector3.UP)
			quad.call(low, a + low, b + low, low, Vector3.DOWN)
			quad.call(a, b, b + low, a + low, ((a + b) * 0.5).normalized())
		_hexes[kind] = st.commit()
	return _hexes[kind]


func hex(ei: int, share: float, coming: bool) -> void:
	## Fx: relay bridge ei is on its way out (or in), `share` of the move done. Its deck is hidden, its hexagons are shown.
	for d in vis["edge_decks"][ei]:
		(d as Node3D).visible = false
	if not tiles.has(ei):
		return
	var t: MultiMeshInstance3D = tiles[ei]
	t.visible = true
	(t.material_override as ShaderMaterial).set_shader_parameter("share", share)
	(t.material_override as ShaderMaterial).set_shader_parameter("coming", 1.0 if coming else 0.0)


func hex_done() -> void:
	for ei in tiles:
		(tiles[ei] as Node3D).visible = false


# ------------------------------------------------------------------ parts
func _make_marks(src: Node, ctrl: Array, part: String) -> void:
	## What says "a bridge arrives here". Switch: a pylon each side of both ends of every bridge. Rotor: a dock each side of the end on the other platform.
	## Their lamps speak for their own bridge: green = it stands, red = it is not here, blinking = about to move or moving.
	var inv := global_transform.affine_inverse()
	var all := {}                                          # side -> [[Transform3D, platform]]; side 0 = both pylons, else only the one on that side
	for ei in ctrl:
		var line := _line(ei)
		if line["len"] <= 1.0:
			continue
		var e: Dictionary = sim.edges[ei]
		var other: int = int(e["b"]) if int(e["a"]) == id else int(e["a"])
		var xs := []
		if part == "pod":
			for end: Array in [[0.0, 0.0, id], [line["len"], PI, other]]:       # each pylon's foot holds on to the platform's side
				var t := inv * (line["at"].call(end[0]) as Transform3D)
				xs.append([Transform3D(Basis(Vector3.UP, Rules.heading(Vector3(t.basis.x.x, 0, t.basis.x.z).normalized()) + float(end[1])), t.origin), end[2]])
				xs[-1].append(_free_side(global_transform * (xs[-1][0] as Transform3D)))
		else:
			var t: Transform3D = line["at"].call(line["len"])
			var c: Vector3 = sim.nodes[other]["pos"]
			var out := -Vector3(t.basis.x.x, 0, t.basis.x.z).normalized()
			var side := out.cross(Vector3.UP).normalized()
			var off := side.dot(Vector3(t.origin.x - c.x, 0, t.origin.z - c.z))   # the bridge may arrive beside the platform's middle
			for s: float in [-DOCK_Z, DOCK_Z]:
				var a := asin(clampf((off + s) / 7.6, -1.0, 1.0))
				var dir := out * cos(a) + side * sin(a)
				xs.append([inv * Transform3D(Basis(Vector3.UP, Rules.heading(dir)), c), other, 0])
		var mat := _light(false)
		signs.append([mat, ei])
		for side: int in [0, -1, 1]:
			var l := xs.filter(func(x): return x[2] == side)
			if not l.is_empty():
				all.get_or_add(side, []).append_array(l)
				_mark_mesh(src, part + "_lamps", mat, l, side)
	for side in all:
		_mark_mesh(src, part, paint(), all[side], side)


func _free_side(t: Transform3D) -> int:
	## Two bridges may leave a platform so close together that their pylons would stand in each other: the later one leaves out the pylon on that side.
	var res := 0
	var posts: Array = get_parent().get_meta("relay_posts", [])
	var mine := []
	for s: int in [-1, 1]:
		var p := t * Vector3(0.13, 0.0, s * POST_Z)
		if posts.any(func(q): return (q as Vector3).distance_to(p) < POST_GAP): res = -s
		else: mine.append(p)
	posts.append_array(mine)
	get_parent().set_meta("relay_posts", posts)
	return res


static func _half(mesh: Mesh, side: int) -> Mesh:
	## The part of a mark on one side of its bridge's middle line.
	if side == 0: return mesh
	var out := ArrayMesh.new()
	for k in range(mesh.get_surface_count()):
		var a := mesh.surface_get_arrays(k)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var keep := PackedInt32Array()
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for i in range(0, ix.size(), 3):
			if v[ix[i]].z * side > 0.0: keep.append_array([ix[i], ix[i + 1], ix[i + 2]])
		a[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


func _mark_mesh(src: Node, nm: String, mat: Material, xs: Array, side: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _half((src.find_child(nm, true, false) as MeshInstance3D).mesh, side)
	mm.instance_count = xs.size()
	for k in range(xs.size()):
		mm.set_instance_transform(k, xs[k][0])
		marks.append([mm, k, xs[k][1]])
	var mi := MultiMeshInstance3D.new()
	mi.name = nm
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mark_nodes.append(mi)


func _sync_marks(phase: String, t: float, blink: float, dt: float) -> void:
	for k in range(marks.size() - 1, -1, -1):              # a platform that fell takes its own along
		if sim.collapsed.get(marks[k][2], false):
			(marks[k][0] as MultiMesh).set_instance_transform(marks[k][1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.DOWN * 40.0))
			marks.remove_at(k)
	for sg in signs:
		var busy := phase in ["warning", "moving"]
		var m: ShaderMaterial = sg[0]
		m.set_shader_parameter("mode", 2 if busy or not sim.is_edge_open(sg[1]) else 1)
		m.set_shader_parameter("blink", blink if busy else 1.0)
	if gear != null:                                       # the docks sink just before the bridges swing, and rise beside them after
		var down := phase == "moving" or phase == "warning" and t < 0.22
		_sunk = move_toward(_sunk, 1.0 if down else 0.0, dt / (0.18 if down else 0.25))
		for mi in mark_nodes:
			(mi as Node3D).position.y = -DOCK_DOWN * _sunk


func _make_sparks() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.55)
	mm.mesh = q
	mm.instance_count = SPARKS
	sparks = MultiMeshInstance3D.new()
	sparks.multimesh = mm
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.80, 0.35)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sparks.material_override = mat
	sparks.visible = false
	sparks.extra_cull_margin = 6.0
	add_child(sparks)


func _fly_sparks(time: float) -> void:
	## Off the gear's teeth at four places round it; each lives 0.45 s.
	for k in range(SPARKS):
		var life := fposmod(time / 0.45 + k * 0.618, 1.0)
		var turn := floorf(time / 0.45 + k * 0.618)
		var h := fposmod(sin(k * 91.7 + turn * 37.3) * 4375.5, 1.0)
		var h2 := fposmod(sin(k * 17.1 + turn * 71.9) * 9631.2, 1.0)
		var a := PI * 0.25 + (k % 4) * PI * 0.5 + (h - 0.5) * 0.35
		var out := Vector3(cos(a), 0, sin(a))
		var v := out * (2.0 + 4.0 * h2) + out.cross(Vector3.UP) * (3.0 + 5.0 * h) + Vector3.UP * (3.0 + 4.0 * h2)
		var t := life * 0.45
		var vel := v + Vector3.DOWN * 14.0 * t
		var up := vel.normalized()
		var side := up.cross(Vector3(0, 0.64, 0.77)).normalized()
		var s := 1.0 - life * life
		sparks.multimesh.set_instance_transform(k, Transform3D(Basis(side * s, up * s, side.cross(up)), out * 9.75 + Vector3(0, -2.9, 0) + v * t + Vector3.DOWN * 7.0 * t * t))


# ------------------------------------------------------------------ every frame
func _process(dt: float) -> void:
	if sim == null or sim.collapsed.get(id, false):
		visible = sim != null and not sim.collapsed.get(id, false)
		return
	var n: Dictionary = sim.nodes[id]
	var phase: String = n["relay_phase"]
	var mode := 1
	var fill := 1.0
	var blink := 1.0
	if phase == "warning":                                # faster and faster until it moves
		var u := clampf(1.0 - float(n["relay_t"]) / Rules.RELAY_WARNING, 0.0, 1.0)
		mode = 2
		blink = 1.0 if fposmod(3.0 * u + 3.0 * u * u, 1.0) < 0.55 else 0.0
	elif phase == "moving":
		mode = 2
		blink = 1.0 if fposmod(sim.time * 7.0, 1.0) < 0.55 else 0.0
	elif phase == "away":                                 # out for a moment: the time until it is back
		mode = 3
		fill = 1.0 - clampf(sim.relay_away_left(n) / Rules.RELAY_AWAY, 0.0, 1.0)
	elif float(n["relay_cd"]) > 0.0:
		mode = 3
		fill = 1.0 - clampf(float(n["relay_cd"]) / Rules.relay_cooldown(str(n["relay"])), 0.0, 1.0)
	elif n["owner"] == "":
		mode = 0
	for m in [lamp, ring]:
		m.set_shader_parameter("mode", mode)
		m.set_shader_parameter("fill", fill)
		m.set_shader_parameter("blink", blink)
	if n["owner"] != "":
		var c := Rules.seat_color(n["owner"])
		ring.set_shader_parameter("seat", Vector3(c.r, c.g, c.b))
	else:
		ring.set_shader_parameter("seat", Vector3(0.55, 0.58, 0.62))
	for ei in ghosts:
		var g: MultiMeshInstance3D = ghosts[ei]
		g.visible = RelayView.ghost_wanted(sim, id, ei)
		if g.visible:
			var warm := phase == "warning" and RelayView.is_next(sim, id, ei)
			(g.material_override as ShaderMaterial).set_shader_parameter("strength", 0.75 if warm else 0.26)
	_sync_marks(phase, float(n["relay_t"]), blink, dt)
	if gear != null:
		_rotor(phase, dt)


func _rotor(phase: String, dt: float) -> void:
	var p = vis[id]["platform"]
	if p is Node3D:
		gear.rotation.y = (p as Node3D).rotation.y
		for c in (p as Node).get_children():              # the platform itself (portals, lids, lights) stays as it is
			if c is Node3D: (c as Node3D).rotation.y = -(p as Node3D).rotation.y
	var want := 1.0 if phase in ["warning", "moving"] else 0.0
	_open = move_toward(_open, want, dt / (0.45 if want > 0.0 else 0.12))      # they open in the warning, they snap shut after
	clamp_mat.set_shader_parameter("open", _open)
	var k := 0
	for sw in swings:
		for d in sw[0]:
			if is_instance_valid(d) and (d as Node3D).visible:
				if k < clamps.size():
					var b := (d as Node3D).global_transform.basis.x
					(clamps[k] as Node3D).rotation.y = Rules.heading(Vector3(b.x, 0, b.z).normalized())
					var mid: Vector3 = (d as Node3D).global_position - position      # the deck may be modelled towards the relay
					mid.y = 0.0
					var dir := Vector3(b.x, 0, b.z).normalized()
					if dir.dot(mid) < 0.0:
						(clamps[k] as Node3D).rotation.y += PI
					(clamps[k] as Node3D).position = mid - dir * mid.dot(dir)        # a bridge need not leave straight from the middle: beside it, wherever it lies
					var q := (clamps[k] as Node3D).transform.affine_inverse() * Vector3.ZERO
					for s in range(2):                       # each arm reaches back over the skirt's shoulder to the platform's edge
						var z0 := 2.50 * (-1.0 if s == 0 else 1.0) - q.z
						var z1 := 3.14 * (-1.0 if s == 0 else 1.0) - q.z
						var z := 0.0 if z0 * z1 < 0.0 else minf(absf(z0), absf(z1))
						var tip := q.x + sqrt(maxf(ARM_R * ARM_R - z * z, 0.0))
						var arm: Node3D = clamps[k].get_meta("arms")[s]
						arm.position.x = CLAMP_X
						arm.scale.x = maxf(CLAMP_X - tip, 0.05)
				k += 1
				break
	for j in range(clamps.size()):
		(clamps[j] as Node3D).visible = j < k
	sparks.visible = phase == "moving" and not Juice.reduced()
	if sparks.visible:
		_fly_sparks(sim.time)




static func road(deck: Node) -> void:
	## A moving deck is a piece of the painted road itself (BridgeKit.sweep: same section, material and dashes as the fixed bridges beside it).
	for mi: MeshInstance3D in deck.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var m := mi.mesh.surface_get_material(0)
		var nm := m.resource_name if m != null else ""
		if nm.begins_with("BRIDGE11_BODY"):
			if _road == null:
				_road = load("res://scripts/bridge_kit.gd").sweep(Vector2(-3.84, 0), 0.0, [["line", 7.68]])
			mi.mesh = _road
			mi.position = Vector3.ZERO                       # (the road's top is its zero, as the module's node stands)
		elif nm.begins_with("VAT_Goo") or String(mi.name).contains("vat_goo"):
			mi.visible = false                               # its windows: the road has its own


static var _road: Mesh
