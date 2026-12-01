extends RefCounted
## KIT3 BRIDGE ENDS (0.30.5; Daniele 2026-12-01: "the game is not using the new deck attachment but still the old ones", and a
## black hole in the middle of the bridges). The painted r8 Bridge module (Models/2.0/export-r8/OOZE3_Bridge_r8_1k.glb, from
## reduction-r1/RB2_bridge.blend; game copy assets/kit3/Bridge.glb) was modelled as ONE bridge between two platforms: both of
## its ends are cut concave on the platform rim (a circle of 7.612 m round each platform centre, 0.338 m deep at the deck
## sides). That cut end IS the bridge's attachment to the platform. In 0.30.4 the decks laid these modules end to end, so two
## concave ends left a lens-shaped hole at every joint (the black hole), and the 2.0 kit's cream Pier_Angled_* connectors
## stood at the platform ends (the old white attachments).
## - flat_mesh(): the module with both ends squared off: Deck_Bridge3 modules now meet flush.
## The bridge's platform ends are the designer's bridge kit (scripts/bridge_kit.gd end_piece(), 0.30.5 bridge kit port): this
## file keeps only the flush mid-deck joints.

const SRC_X0 := -3.836        # Bridge.glb: the module's ends along x (deck sides; the deck centre ends 0.338 m further in)
const SRC_X1 := 3.84
const END_BAND := 0.4         # vertices this close to an end are its end face (the next loop is 0.713 m in)

static var _flat := {}        # source Mesh -> its flat-ended copy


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
