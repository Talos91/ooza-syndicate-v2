class_name Hover
extends Node
## HOVER TRIAL (Daniele 2026-12-25 "Yes, try it"; off by default, needs the arena look). --hover (PLAIN) or --hover=tint:
## the drill columns are hidden, the platforms hover, and the pit goo itself flows into every platform that is producing.
## VIEW ONLY: reads sim.nodes, sim.collapsed and Sim.production(). The pull is worked out per VERTEX of a grid that stands in for
## the lake's flat mesh (arena_goo.gdshader, HOVER), so no pixel loops over the platforms.

static var on := _read() != "" and ArenaA.all()
static var tint := _read() == "tint"
const MAX := 24                 # platforms the shader takes (= MAX_DECKS there)
const CELL := 2.0               # m: the grid near the platforms
const EASE := 1.6               # s: a current starts / stops
const GONE := 2.2               # s: the goo closes over after a departure

var sim: Sim
var mat: ShaderMaterial
var _ids: Array = []
var _s := PackedFloat32Array()   # pull now, 0..1
var _life := PackedFloat32Array()   # 1 = the platform is there
var _want := PackedFloat32Array()
var _col: Array = []
var _next := 0.0


static func _read() -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--hover" or a == "--hover=plain":
			return "plain"
		if a == "--hover=tint":
			return "tint"
	return ""


static func shader(base: Shader) -> Shader:
	## The pit goo's own shader with its HOVER part switched on.
	var s := Shader.new()
	s.code = "#define HOVER\n" + base.code
	return s


static func pull(sm: Sim, n: Dictionary) -> float:
	## 0 = neutral, gone, paused, jammed or full (it makes nothing); a T1 vat 0.55, T2 0.68, T3 0.83, T4 1.
	if str(n["owner"]) == "" or sm.collapsed.get(n["id"], false):
		return 0.0
	var p := sm.production(n)
	if p <= 0.001 or float(n["units"]) >= sm.node_cap(n) - 0.01:
		return 0.0
	return clampf(0.55 * pow(p / float(Rules.PROD[1]), 0.48), 0.35, 1.0)


static func start(pit: Node3D, sm: Sim, m: ShaderMaterial) -> void:
	var lake := pit.get("lake") as MeshInstance3D
	if lake == null:
		return
	var h := Hover.new()
	h.name = "HoverCurrents"
	h.sim = sm
	h.mat = m
	var lo := Vector2(INF, INF)
	var hi := -lo
	for n in sm.nodes:
		var p: Vector3 = n["pos"]
		if p.is_equal_approx(Vector3.INF) or h._ids.size() >= MAX:
			continue
		h._ids.append(int(n["id"]))
		var gone: bool = sm.collapsed.get(n["id"], false)
		h._life.append(0.0 if gone else 1.0)
		h._s.append(pull(sm, n))
		h._want.append(h._s[-1])
		h._col.append(_seat(str(n["owner"])))
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	var box := lake.global_transform * lake.mesh.get_aabb()
	var g := MeshInstance3D.new()
	g.name = "HoverLake"
	g.mesh = _grid(_lines(box.position.x, box.end.x, lo.x - 24.0, hi.x + 24.0), _lines(box.position.z, box.end.z, lo.y - 24.0, hi.y + 24.0))
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lake.add_child(g)                                     # it sinks with the lake
	g.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, box.end.y, 0))
	lake.layers = 0                                       # the flat mesh is not drawn; its children are
	pit.add_child(h)
	h._send()
	print("PTHOVER %s: %d platforms, %d tris (lake was %d)" % ["tint" if tint else "plain", h._ids.size(), (g.mesh as ArrayMesh).surface_get_array_index_len(0) / 3, lake.mesh.get_faces().size() / 3])


static func _lines(a: float, b: float, near_a: float, near_b: float) -> PackedFloat32Array:
	## Grid lines from a to b: CELL apart near the platforms, 12 m elsewhere.
	var out := PackedFloat32Array([a])
	var x := a
	while x < b - 0.01:
		x += CELL if x >= near_a and x < near_b else (minf(12.0, near_a - x) if x < near_a else 12.0)
		out.append(minf(x, b))
	return out


static func _grid(xs: PackedFloat32Array, zs: PackedFloat32Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var w := xs.size()
	for z in zs:
		for x in xs:
			v.append(Vector3(x, 0, z))
	for j in range(zs.size() - 1):
		for i in range(w - 1):
			var k := j * w + i
			ix.append_array([k, k + 1, k + w, k + 1, k + w + 1, k + w])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _seat(seat: String) -> Color:
	return Rules.seat_color(seat) if seat != "" else Color(0, 0, 0)


func _process(dt: float) -> void:
	_next -= dt
	if _next <= 0.0:                                      # the rules are read five times a second, the picture eases every frame
		_next = 0.2
		for i in range(_ids.size()):
			_want[i] = pull(sim, sim.nodes[_ids[i]])
	var moved := false
	for i in range(_ids.size()):
		var n: Dictionary = sim.nodes[_ids[i]]
		var gone: bool = sim.collapsed.get(_ids[i], false)
		var s := move_toward(_s[i], 0.0 if gone else _want[i], dt / EASE)
		var l := move_toward(_life[i], 0.0 if gone else 1.0, dt / GONE)
		var c: Color = _col[i]
		if tint and str(n["owner"]) != "":
			c = c.lerp(_seat(str(n["owner"])), clampf(dt * 2.5, 0.0, 1.0))
		moved = moved or s != _s[i] or l != _life[i] or not c.is_equal_approx(_col[i])
		_s[i] = s
		_life[i] = l
		_col[i] = c
	if moved:
		_send()


func _send() -> void:
	var d := PackedVector4Array()
	var c := PackedVector3Array()
	d.resize(MAX)
	c.resize(MAX)
	for i in range(_ids.size()):
		var p: Vector3 = sim.nodes[_ids[i]]["pos"]
		d[i] = Vector4(p.x, p.z, _s[i], _life[i])
		c[i] = Vector3(_col[i].r, _col[i].g, _col[i].b)
	mat.set_shader_parameter("decks", d)
	mat.set_shader_parameter("deck_col", c)
	mat.set_shader_parameter("deck_n", _ids.size())
