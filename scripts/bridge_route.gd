class_name BridgeRoute
## ROUTED BRIDGES (0.30.7, bridges-0307; Daniele 2026-12-02: mockup B for all maps, "Keep travel times"). A baked 3.0 map's deck
## may carry a route (References/Ooze Syndicate maps 3.0/generator/route3.py): it leaves its platform RADIALLY at a port, bends
## only on the bridge kit's radii and plugs radially into the other rim. Layout edge fields: route {start, h, segs, portA, portB},
## path [[x, y] ...] rim to rim (0.5 m samples; Sim walks it), L = the route's length, nomL / nomDeck = the link's NOMINAL metres
## (the 0.30.6 rim-to-rim / deck length, kept as data and for test_maps4 tier honesty). BRIDGE SPEED (Daniele 2026-12-03): Sim
## times a crossing by the DRAWN length at the one Rules.deck_speed(), so a longer route takes longer (no warp).
## Layout (x, y) = Godot (x, z); layout headings are degrees CCW in that (x, y) frame; segs ["line", m] / ["arc", r, deg].
## The bridge kit sweeps in its own frame: a layout point (x, y) is kit (x, -y), headings and turns change sign.

const BKit := preload("res://scripts/bridge_kit.gd")
const RELAY_PIECE := 3.84            # a relay deck is laid in pieces of about one kit tile (retract slides them, ghosts follow)


static func routed(g: Dictionary) -> bool:
	return g.has("route") and g.has("path")


static func frame(g: Dictionary, s: float) -> Array:
	## [Vector3 position (y 0), float layout heading deg] at arc length s from the route's start (A); beyond either end the
	## path carries on straight along its end heading (a retracting deck slides into the platform that way).
	var r: Dictionary = g["route"]
	var x: float = float(r["start"][0])
	var y: float = float(r["start"][1])
	var h: float = float(r["h"])
	if s <= 0.0:
		return [Vector3(x + cos(deg_to_rad(h)) * s, 0.0, y + sin(deg_to_rad(h)) * s), h]
	var left := s
	for sg in r["segs"]:
		if str(sg[0]) == "line":
			var L: float = float(sg[1])
			var t := minf(left, L)
			x += cos(deg_to_rad(h)) * t
			y += sin(deg_to_rad(h)) * t
			left -= t
		else:
			var rad: float = float(sg[1])
			var a: float = float(sg[2])
			var L2 := rad * deg_to_rad(absf(a))
			var t2 := minf(left, L2)
			var da := a * (t2 / maxf(L2, 1e-6))
			var sgn := 1.0 if a > 0.0 else -1.0
			var cx := x - sin(deg_to_rad(h)) * rad * sgn
			var cy := y + cos(deg_to_rad(h)) * rad * sgn
			h += da
			x = cx + sin(deg_to_rad(h)) * rad * sgn
			y = cy - cos(deg_to_rad(h)) * rad * sgn
			left -= t2
		if left <= 1e-6:
			return [Vector3(x, 0.0, y), h]
	return [Vector3(x + cos(deg_to_rad(h)) * left, 0.0, y + sin(deg_to_rad(h)) * left), h]


static func xf(g: Dictionary, s: float, reverse := false) -> Transform3D:
	## The deck frame at s: origin on the centre line, +X along the path (toward B, or toward A when reverse).
	var f := frame(g, s)
	var hd: float = float(f[1]) + (180.0 if reverse else 0.0)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(-hd)), f[0])


static func length(g: Dictionary) -> float:
	var t := 0.0
	for sg in g["route"]["segs"]:
		t += float(sg[1]) if str(sg[0]) == "line" else float(sg[1]) * deg_to_rad(absf(float(sg[2])))
	return t


static func split(segs: Array, s0: float, s1: float) -> Array:
	## The part of a seg list between arc lengths s0 and s1, as its own seg list (layout frame).
	var out := []
	var at := 0.0
	for sg in segs:
		var is_line := str(sg[0]) == "line"
		var L: float = float(sg[1]) if is_line else float(sg[1]) * deg_to_rad(absf(float(sg[2])))
		var lo := maxf(s0, at)
		var hi := minf(s1, at + L)
		if hi - lo > 1e-5:
			if is_line:
				out.append(["line", hi - lo])
			else:
				out.append(["arc", float(sg[1]), float(sg[2]) * (hi - lo) / L])
		at += L
	return out


static func pieces(sim: Sim, ei: int, piece_len: float) -> Array:
	## The routed deck of edge ei as bridge-kit sweeps: one piece (piece_len <= 0) or pieces of about piece_len m. Each piece is a
	## Pier_Bridge3 root (MapBatch: merged while still, polled on a relay) with origin = its start on the centre line, +X along the
	## path there; meta deck_len (its length: RelayView's ghosts), route_s0 / route_s1 (where it lies on the path). The first and the
	## last piece are cut on their platform's rim.
	var e: Dictionary = sim.edges[ei]
	var g: Dictionary = e["geo"]
	var L := length(g)
	var n := 1 if piece_len <= 0.0 else maxi(1, roundi(L / piece_len))
	var out := []
	var ca: Vector3 = sim.nodes[e["a"]]["pos"]
	var cb: Vector3 = sim.nodes[e["b"]]["pos"]
	for k in range(n):
		var s0 := L * k / n
		var s1 := L * (k + 1) / n
		var root := BKit._root("route")
		root.name = "Pier_Route_%d_%d" % [ei, k]
		root.transform = xf(g, s0)
		var inv := root.transform.affine_inverse()
		var segs := []
		var cuts := [s0, s1]                          # CURVED MOTION: a relay piece's sweep has vertices at its chunk cuts (a
		if piece_len > 0.0:                           # straight run is otherwise ONE quad end to end, which no chunk can bend)
			var nc := maxi(1, roundi((s1 - s0) / CHUNK_LEN))
			cuts = []
			for c in range(nc + 1):
				cuts.append(s0 + (s1 - s0) * c / nc)
		for ci in range(cuts.size() - 1):
			for sg in split(g["route"]["segs"], cuts[ci], cuts[ci + 1]):     # layout -> kit: turns change sign
				segs.append(["line", float(sg[1])] if str(sg[0]) == "line" else ["arc", float(sg[1]), -float(sg[2])])
		var cap_a = null
		var cap_b = null
		if k == 0:
			var c := inv * Vector3(ca.x, 0.0, ca.z)
			cap_a = [Vector2(c.x, -c.z), BKit.rim_r()]
		if k == n - 1:
			var c2 := inv * Vector3(cb.x, 0.0, cb.z)
			cap_b = [Vector2(c2.x, -c2.z), BKit.rim_r()]
		BKit._art(root, BKit.sweep(Vector2.ZERO, 0.0, segs, cap_a, cap_b))
		if piece_len > 0.0:
			_chunk_art(root, g, s0, s1)
		root.set_meta("deck_len", s1 - s0)
		root.set_meta("route_s0", s0)
		root.set_meta("route_s1", s1)
		out.append(root)
	return out


# CURVED MOTION (curved-bridges J1, 0.31.6; Daniele 2026-12-11 on 0.31.5: "maps with curves have the bridges crooked and the
# animations are broken when the bridge switch or else"). A relay piece is a CURVED slab (3.84 m on a 5.09 m radius turns 43 deg):
# moved rigid (the retract's slide onto a straight part, the switch's lift about ONE hinge at the port) it left its route by metres.
# While its relay moves, the piece is drawn as CHUNKS of about CHUNK_LEN m cut square to the route, each placed on the route's
# frame at its own centre (pose_slide / pose_lift); at rest the whole piece draws (MapBatch keeps its one batch slot).
const CHUNK_LEN := 0.48              # TILE / 8: a chunk on the tightest kit radius (5.09 m) fans its 2.4 m deck edge 0.11 m at most


static func split_arrays(a: Array, tri_bin: PackedInt32Array, nbins: int) -> Array:
	## A triangle surface's arrays cut into nbins surfaces by triangle (tri_bin[t] = its bin); an empty bin is null.
	var idx := PackedInt32Array()
	var nv := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if a[Mesh.ARRAY_INDEX] != null:
		idx = a[Mesh.ARRAY_INDEX]
	else:
		idx.resize(nv)
		for i in range(nv):
			idx[i] = i
	var out := []
	for bn in range(nbins):
		var remap := {}
		var ix := PackedInt32Array()
		for t in range(tri_bin.size()):
			if tri_bin[t] != bn:
				continue
			for k in range(3):
				var v: int = idx[t * 3 + k]
				var m: int = remap.get(v, -1)
				if m < 0:
					m = remap.size()
					remap[v] = m
				ix.append(m)
		if ix.is_empty():
			out.append(null)
			continue
		var order := PackedInt32Array()
		order.resize(remap.size())
		for v in remap:
			order[remap[v]] = v
		var r := []
		r.resize(Mesh.ARRAY_MAX)
		for kind in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			if a[kind] == null:
				continue
			var src = a[kind]
			var dst = src.duplicate()
			dst.resize(order.size())
			for j in range(order.size()):
				dst[j] = src[order[j]]
			r[kind] = dst
		if a[Mesh.ARRAY_TANGENT] != null:
			var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
			var dt := PackedFloat32Array()
			dt.resize(order.size() * 4)
			for j in range(order.size()):
				for c in range(4):
					dt[j * 4 + c] = tg[order[j] * 4 + c]
			r[Mesh.ARRAY_TANGENT] = dt
		r[Mesh.ARRAY_INDEX] = ix
		out.append(r)
	return out


static func clip_planes(a: Array, planes: Array) -> Array:
	## A triangle surface (as arrays) with every triangle that crosses one of planes ([point, normal]) cut along it (attributes
	## interpolated): no triangle of the result lies on both sides of a plane. Returned unindexed.
	var kinds := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]
	var has := {}
	for k in kinds + [Mesh.ARRAY_TANGENT]:
		has[k] = a[k] != null
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null:
		idx = a[Mesh.ARRAY_INDEX]
	else:
		idx.resize(vs.size())
		for i in range(vs.size()):
			idx[i] = i
	var corner := func(i: int) -> Dictionary:       # one vertex's attributes
		var d := {}
		for k in kinds:
			if has[k]:
				d[k] = a[k][i]
		if has[Mesh.ARRAY_TANGENT]:
			var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
			d[Mesh.ARRAY_TANGENT] = Vector4(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2], tg[i * 4 + 3])
		return d
	var mix := func(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
		var d := {}
		for k in p:
			d[k] = p[k].lerp(q[k], t) if k != Mesh.ARRAY_NORMAL else (p[k] as Vector3).lerp(q[k], t).normalized()
		return d
	var tris := []
	for t in range(0, idx.size() - 2, 3):
		tris.append([corner.call(idx[t]), corner.call(idx[t + 1]), corner.call(idx[t + 2])])
	for pl in planes:
		var o: Vector3 = pl[0]
		var nrm: Vector3 = pl[1]
		var next := []
		for tri in tris:
			var d := [((tri[0][Mesh.ARRAY_VERTEX] as Vector3) - o).dot(nrm), ((tri[1][Mesh.ARRAY_VERTEX] as Vector3) - o).dot(nrm),
					((tri[2][Mesh.ARRAY_VERTEX] as Vector3) - o).dot(nrm)]
			var pos := 0
			for x in d:
				if x > 1e-6:
					pos += 1
			var neg := 0
			for x in d:
				if x < -1e-6:
					neg += 1
			if pos == 0 or neg == 0:
				next.append(tri)
				continue
			var lone := 0                             # the vertex alone on its side (the other two share one, or one is on the plane)
			for k in range(3):
				if (d[k] > 1e-6 and pos == 1) or (d[k] < -1e-6 and neg == 1):
					lone = k
					break
			var A: Dictionary = tri[lone]
			var B: Dictionary = tri[(lone + 1) % 3]
			var C: Dictionary = tri[(lone + 2) % 3]
			var da: float = d[lone]
			var db: float = d[(lone + 1) % 3]
			var dc: float = d[(lone + 2) % 3]
			if absf(db) <= 1e-6 or absf(dc) <= 1e-6:      # one corner on the plane: two triangles
				var other := C if absf(db) <= 1e-6 else B
				var od := dc if absf(db) <= 1e-6 else db
				var m: Dictionary = mix.call(A, other, da / (da - od))
				if absf(db) <= 1e-6:
					next.append([A, B, m])
					next.append([m, B, C])
				else:
					next.append([A, m, C])
					next.append([m, B, C])
				continue
			var ab: Dictionary = mix.call(A, B, da / (da - db))
			var ac: Dictionary = mix.call(A, C, da / (da - dc))
			next.append([A, ab, ac])
			next.append([ab, B, C])
			next.append([ab, C, ac])
		tris = next
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	for k in kinds:
		if not has[k]:
			continue
		var arr = a[k].duplicate()
		arr.resize(tris.size() * 3)
		var j := 0
		for tri in tris:
			for c in tri:
				arr[j] = c[k]
				j += 1
		r[k] = arr
	if has[Mesh.ARRAY_TANGENT]:
		var tg := PackedFloat32Array()
		tg.resize(tris.size() * 12)
		var j := 0
		for tri in tris:
			for c in tri:
				var v4: Vector4 = c[Mesh.ARRAY_TANGENT]
				tg[j] = v4.x
				tg[j + 1] = v4.y
				tg[j + 2] = v4.z
				tg[j + 3] = v4.w
				j += 4
		r[Mesh.ARRAY_TANGENT] = tg
	return r


static func tri_count(a: Array) -> int:
	return ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null \
			else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3


static func tri_centre(a: Array, t: int) -> Vector3:
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if a[Mesh.ARRAY_INDEX] != null:
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		return (vs[ix[t * 3]] + vs[ix[t * 3 + 1]] + vs[ix[t * 3 + 2]]) / 3.0
	return (vs[t * 3] + vs[t * 3 + 1] + vs[t * 3 + 2]) / 3.0


static func _chunk_art(root: Node3D, g: Dictionary, s0: float, s1: float) -> void:
	## The piece's art cut along the route into chunks (planes square to the route at the cuts); kept as meshes in root meta
	## "chunk_src" = [[ArrayMesh, s_mid (route), PackedInt32Array source surface of each chunk surface]]; Fx makes the nodes.
	var art := root.get_node_or_null("Art") as MeshInstance3D
	if art == null or art.mesh == null:
		return
	var nc := maxi(1, roundi((s1 - s0) / CHUNK_LEN))
	var cl := (s1 - s0) / nc
	var inv := xf(g, s0).affine_inverse()
	var planes := []                                  # [point, normal] in the piece's frame; the cuts at s0 / s1 too, so a
	for b in range(0, nc + 1):                        # rim cap (cut on the platform circle, past s0 / s1) is a chunk of its own
		var f := xf(g, s0 + cl * b)
		planes.append([inv * f.origin, inv.basis * f.basis.x])
	nc += 2                                           # bins: cap before s0, the nc chunks, cap after s1
	var src: Mesh = art.mesh
	var meshes := []
	var maps := []
	for c in range(nc):
		meshes.append(ArrayMesh.new())
		maps.append(PackedInt32Array())
	for s in range(src.get_surface_count()):
		if src.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var a: Array = clip_planes(src.surface_get_arrays(s), planes)   # (a neon dash across a cut is cut there)
		var bins := PackedInt32Array()
		bins.resize(tri_count(a))
		for t in range(bins.size()):
			var p := tri_centre(a, t)
			var k := 0
			for pl in planes:
				if (p - (pl[0] as Vector3)).dot(pl[1]) > 0.0:
					k += 1
			bins[t] = k
		var parts := split_arrays(a, bins, nc)
		for c in range(nc):
			if parts[c] == null:
				continue
			var am: ArrayMesh = meshes[c]
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts[c])
			am.surface_set_material(am.get_surface_count() - 1, src.surface_get_material(s))
			(maps[c] as PackedInt32Array).append(s)
	var out := []
	for c in range(nc):
		if (meshes[c] as ArrayMesh).get_surface_count() > 0:
			out.append([meshes[c], s0 + cl * (c - 0.5), maps[c]])
	root.set_meta("chunk_src", out)


static func chunks(root: Node3D) -> Array:
	## The piece's chunk nodes (made on its first motion: never batched, drawn only while the relay moves).
	if root.has_meta("chunks"):
		return root.get_meta("chunks")
	var list := []
	var art := root.get_node_or_null("Art") as MeshInstance3D
	for cs in root.get_meta("chunk_src", []):
		var mi := MeshInstance3D.new()
		mi.name = "Chunk_%d" % list.size()
		mi.mesh = cs[0]
		mi.visible = false
		mi.set_meta("route_mid", cs[1])
		mi.set_meta("src_surf", cs[2])
		mi.set_meta("rest_local", Transform3D())
		if art:
			mi.cast_shadow = art.cast_shadow
		root.add_child(mi)
		list.append(mi)
	root.set_meta("chunks", list)
	return list


static func _show_chunks(root: Node3D, on: bool) -> Array:
	var list := chunks(root)
	var art := root.get_node_or_null("Art") as MeshInstance3D
	if list.is_empty() or art == null:
		return []
	if art.visible == on:
		art.visible = not on
	for mi in list:
		var m := mi as MeshInstance3D
		m.visible = on
		if on:
			var ss: PackedInt32Array = m.get_meta("src_surf")
			for k in range(ss.size()):                  # the state colour (MapBuilder.set_lights) on the art's light surfaces
				var want := art.get_surface_override_material(ss[k])
				if m.get_surface_override_material(k) != want:
					m.set_surface_override_material(k, want)
	return list


static func rest(root: Node3D) -> void:
	## Back to the whole piece at its own place (Fx._relay_finish).
	if root.has_meta("chunks"):
		for mi in _show_chunks(root, false):
			(mi as Node3D).transform = Transform3D()


static func pose_slide(g: Dictionary, root: Node3D, base: Transform3D, shift: float, sink: float) -> void:
	## RETRACT: the piece slid `shift` m along the route (negative: toward A) and `sink` m down, every chunk on the route's frame
	## at its own centre (beyond an end the route carries straight on into the platform).
	root.transform = base
	var list := _show_chunks(root, true)
	if list.is_empty():
		root.transform = slide_xf(g, base, float(root.get_meta("route_s0", 0.0)), shift)
		root.position.y -= sink
		return
	var inv := base.affine_inverse()
	for mi in list:
		var sm: float = (mi as Node3D).get_meta("route_mid")
		var t := xf(g, sm + shift) * xf(g, sm).affine_inverse() * base
		t.origin.y -= sink
		(mi as Node3D).transform = inv * t


static func pose_lift(g: Dictionary, root: Node3D, base: Transform3D, at_b: bool, angle: float, tuck: float) -> void:
	## SWITCH: the drawbridge lifted by `angle` about its hinge at the relay's port and tucked `tuck` m back into it, unrolled
	## along the route: a chunk u m out from the hinge rises u.sin(angle) and stands over the route u.cos(angle) - tuck m out,
	## pitched by angle (on a straight route this is the rigid drawbridge exactly; on a curve the deck rises over its own curve).
	root.transform = base
	var list := _show_chunks(root, true)
	var L := length(g)
	var inv := base.affine_inverse()
	for mi in list:
		var sm: float = (mi as Node3D).get_meta("route_mid")
		var u := L - sm if at_b else sm
		var u2 := u * cos(angle) - tuck
		var s2 := L - u2 if at_b else u2
		var t := xf(g, s2, at_b) * Transform3D(Basis(Vector3.BACK, angle), Vector3.ZERO) * xf(g, sm, at_b).affine_inverse() * base
		t.origin.y += u * sin(angle)
		(mi as Node3D).transform = inv * t


static func slide_xf(g: Dictionary, base: Transform3D, s0: float, shift: float) -> Transform3D:
	## A deck piece laid at s0 (base = its build transform) moved `shift` m along the path (negative: toward A): the same piece
	## re-placed on the path frame there (rigid; beyond an end it carries straight on into the platform).
	return xf(g, s0 + shift) * xf(g, s0).affine_inverse() * base
