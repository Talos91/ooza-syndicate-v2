extends RefCounted
## KIT3 BRIDGE ENDS (0.30.5; Daniele 2026-12-01: "the game is not using the new deck attachment but still the old ones", and a
## black hole in the middle of the bridges). The painted r8 Bridge module (Models/2.0/export-r8/OOZE3_Bridge_r8_1k.glb, from
## reduction-r1/RB2_bridge.blend; game copy assets/kit3/Bridge.glb) was modelled as ONE bridge between two platforms: both of
## its ends are cut concave on the platform rim (a circle of 7.612 m round each platform centre, 0.338 m deep at the deck
## sides). That cut end IS the bridge's attachment to the platform. In 0.30.4 the decks laid these modules end to end, so two
## concave ends left a lens-shaped hole at every joint (the black hole), and the 2.0 kit's cream Pier_Angled_* connectors
## stood at the platform ends (the old white attachments).
## - flat_mesh(): the module with both ends squared off: Deck_Bridge3 modules now meet flush.
## - make_end(): the bridge's own attachment at a platform: the module's first metres (clipped, never stretched), its concave
##   end fitted onto the real rim of the platform it leaves (any lean), cut square where the decks start. It takes the pier's
##   place; Pier_Bridge3.tscn is named Pier_* so MapBatch merges every end of the map into one mesh per material.

const SRC := "res://assets/kit3/Bridge.glb"
const END_SCENE := "res://assets/kit3/Pier_Bridge3.tscn"
const SRC_X0 := -3.836        # Bridge.glb: the module's ends along x (deck sides; the deck centre ends 0.338 m further in)
const SRC_X1 := 3.84
const SRC_ARC_R := 7.612      # the rim circle both ends were cut on (its centre 7.612 m behind the deck-centre end)
const ARC_DEPTH := 0.338      # SRC_X0 -> the deck-centre end
const END_BAND := 0.4         # vertices this close to an end are its end face (the next loop is 0.713 m in)
const ART_Z := 0.7439         # Deck_Bridge3.tscn's Art z scale (x MapBuilder.widen = Rules.DECK_W across the side plates)
const MAX_LEN := 6.9          # longest clip of the module (its deck centre line is 7.0 m): longer ends stretch the rest

static var _flat := {}        # source Mesh -> its flat-ended copy
static var _src: Array = []   # [Mesh, Transform3D mesh -> GLB root] of the original module (materials renamed)
static var _end_scene: PackedScene = null


static func flat_mesh(mesh: Mesh, xf: Transform3D) -> Mesh:
	## The module mesh (placed by xf inside the GLB) with its concave end faces moved onto the planes x = SRC_X0 / SRC_X1.
	if _flat.has(mesh):
		return _flat[mesh]
	var out := ArrayMesh.new()
	var inv := xf.affine_inverse()
	for s in range(mesh.get_surface_count()):
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for k in range(v.size()):
			var g := xf * v[k]
			if g.x < SRC_X0 + END_BAND:
				g.x = SRC_X0
			elif g.x > SRC_X1 - END_BAND:
				g.x = SRC_X1
			else:
				continue
			v[k] = inv * g
		arr[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(s), arr)
		out.surface_set_material(s, mesh.surface_get_material(s))
	_flat[mesh] = out
	return out


static func flatten(art: Node3D) -> void:
	## Swap every mesh of a Deck_Bridge3 "Art" (the Bridge.glb instance) for its flat-ended copy.
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).mesh = flat_mesh((mi as MeshInstance3D).mesh, _to_root(mi as Node3D, art))


static func _to_root(n: Node3D, root: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var c: Node = n
	while c != root and c != null:
		xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf


static func _sources() -> Array:
	if _src.is_empty():
		var art: Node3D = (load(SRC) as PackedScene).instantiate()
		Slots3.kit3_mats(art, true)                   # the goo strip = OS_Light, as on the decks
		for mi in art.find_children("*", "MeshInstance3D", true, false):
			_src.append([(mi as MeshInstance3D).mesh, _to_root(mi as Node3D, art)])
		art.free()
	return _src


static func make_end(exit: Vector3, dir: Vector3, length: float, centre: Vector3) -> Node3D:
	## The bridge's end at a platform: placed at the rim point `exit` (y 0) heading `dir` along the bridge; the decks start
	## `length` m out (the pier's length, 0 = right at the rim); `centre` = the platform's centre. Local frame: x along the
	## bridge from exit, z across (the deck width already applied), y up.
	if _end_scene == null:
		_end_scene = load(END_SCENE)
	var root: Node3D = _end_scene.instantiate()
	root.position = Vector3(exit.x, 0.0, exit.z)
	root.rotation.y = Rules.heading(dir)
	var c := root.transform.affine_inverse() * Vector3(centre.x, 0.0, centre.z)
	var rr := SRC_ARC_R * Rules.R / Slots3.KIT3_PLATFORM_R   # the rim circle at the game's platform scale
	var zs := ART_Z * Rules.DECK_SCALE
	var q := maxf(length, 0.0)
	var clip := minf(q, MAX_LEN)
	var sx := q / clip if clip > 0.001 and q > MAX_LEN else 1.0
	var mesh := ArrayMesh.new()
	for pair in _sources():
		var src: Mesh = pair[0]
		var xf: Transform3D = pair[1]
		for s in range(src.get_surface_count()):
			var arrays := _end_surface(src.surface_get_arrays(s), xf, c, rr, zs, clip, sx)
			if arrays.is_empty():
				continue
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, src.surface_get_material(s))
	var mi := MeshInstance3D.new()
	mi.name = "Art"
	mi.mesh = mesh
	root.add_child(mi)
	return root


static func _end_surface(arr: Array, xf: Transform3D, c: Vector3, rr: float, zs: float, clip: float, sx: float) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm = arr[Mesh.ARRAY_NORMAL]
	var tan = arr[Mesh.ARRAY_TANGENT]
	var uv = arr[Mesh.ARRAY_TEX_UV]
	var uv2 = arr[Mesh.ARRAY_TEX_UV2]
	var idx = arr[Mesh.ARRAY_INDEX]
	var has_n: bool = nrm is PackedVector3Array and (nrm as PackedVector3Array).size() == v.size()
	var has_t: bool = tan is PackedFloat32Array and (tan as PackedFloat32Array).size() == v.size() * 4
	var has_uv: bool = uv is PackedVector2Array and (uv as PackedVector2Array).size() == v.size()
	var has_uv2: bool = uv2 is PackedVector2Array and (uv2 as PackedVector2Array).size() == v.size()
	# every vertex into the end's frame; the concave end face re-fitted onto the rim
	var P := PackedVector3Array()
	var N := PackedVector3Array()
	var T: Array = []
	P.resize(v.size())
	N.resize(v.size())
	for k in range(v.size()):
		var g := xf * v[k]
		var p := Vector3(g.x - (SRC_X0 + ARC_DEPTH), g.y, g.z * zs)
		if g.x < SRC_X0 + END_BAND:
			var a_src := sqrt(maxf(SRC_ARC_R * SRC_ARC_R - g.z * g.z, 0.0)) - SRC_ARC_R   # the source end at this offset
			var dz := p.z - c.z
			var disc := rr * rr - dz * dz
			if disc > 0.0:
				p.x = maxf(c.x + sqrt(disc) + (p.x - a_src), -1.5)
		P[k] = p
		if has_n:
			var nb := xf.basis * (nrm as PackedVector3Array)[k]
			N[k] = Vector3(nb.x, nb.y, nb.z / zs).normalized()
		if has_t:
			var t: PackedFloat32Array = tan
			var tb := xf.basis * Vector3(t[k * 4], t[k * 4 + 1], t[k * 4 + 2])
			T.append(Plane(Vector3(tb.x, tb.y, tb.z * zs).normalized(), t[k * 4 + 3]))
	var tri: PackedInt32Array = idx if idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0 else PackedInt32Array(range(v.size()))
	var oP := PackedVector3Array()
	var oN := PackedVector3Array()
	var oT := PackedFloat32Array()
	var oU := PackedVector2Array()
	var oU2 := PackedVector2Array()
	for f in range(0, tri.size() - 2, 3):
		var poly: Array = []
		for j in range(3):
			var k: int = tri[f + j]
			poly.append([P[k], N[k] if has_n else Vector3.UP, T[k] if has_t else Plane(), (uv as PackedVector2Array)[k] if has_uv else Vector2.ZERO,
					(uv2 as PackedVector2Array)[k] if has_uv2 else Vector2.ZERO])
		poly = _clip(poly, clip)
		for j in range(1, poly.size() - 1):            # fan: (0, j, j + 1) keeps the winding
			for vv in [poly[0], poly[j], poly[j + 1]]:
				var pp: Vector3 = vv[0]
				oP.append(Vector3(pp.x * sx if pp.x > 0.0 else pp.x, pp.y, pp.z))
				oN.append(vv[1])
				var tp: Plane = vv[2]
				oT.append_array([tp.normal.x, tp.normal.y, tp.normal.z, tp.d if tp.d != 0.0 else 1.0])
				oU.append(vv[3])
				oU2.append(vv[4])
	if oP.is_empty():
		return []
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = oP
	if has_n:
		out[Mesh.ARRAY_NORMAL] = oN
	if has_t:
		out[Mesh.ARRAY_TANGENT] = oT
	if has_uv:
		out[Mesh.ARRAY_TEX_UV] = oU
	if has_uv2:
		out[Mesh.ARRAY_TEX_UV2] = oU2
	return out


static func _clip(poly: Array, x_max: float) -> Array:
	## Sutherland-Hodgman against the plane x = x_max (keeps x <= x_max), attributes interpolated.
	var out: Array = []
	for i in range(poly.size()):
		var a: Array = poly[i]
		var b: Array = poly[(i + 1) % poly.size()]
		var ain: bool = (a[0] as Vector3).x <= x_max
		var bin: bool = (b[0] as Vector3).x <= x_max
		if ain:
			out.append(a)
		if ain != bin:
			var t := (x_max - (a[0] as Vector3).x) / ((b[0] as Vector3).x - (a[0] as Vector3).x)
			var ta: Plane = a[2]
			var tb: Plane = b[2]
			out.append([(a[0] as Vector3).lerp(b[0], t), (a[1] as Vector3).lerp(b[1], t).normalized(),
					Plane(ta.normal.lerp(tb.normal, t).normalized(), ta.d), (a[3] as Vector2).lerp(b[3], t), (a[4] as Vector2).lerp(b[4], t)])
	return out
