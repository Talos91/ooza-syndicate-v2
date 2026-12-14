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
			_skin_art(root, g, s0, s1)
		root.set_meta("deck_len", s1 - s0)
		root.set_meta("route_s0", s0)
		root.set_meta("route_s1", s1)
		out.append(root)
	return out


# CURVED MOTION (curved-bridges J1, 0.31.6; Daniele 2026-12-11 on 0.31.5: "maps with curves have the bridges crooked and the
# animations are broken when the bridge switch or else"). A relay piece is a CURVED slab (3.84 m on a 5.09 m radius turns 43 deg):
# moved rigid (the retract's slide onto a straight part, the switch's lift about ONE hinge at the port) it left its route by metres.
# SMOOTH BRIDGES (0.31.11; Daniele 2026-12-14 on 0.31.10: "crooked, not continuous, made of pieces that don't visually connect
# instead of being a nice curve ... one smooth curve"): 0.31.6 drew the moving piece as rigid 0.48 m chunks, each placed on the
# route at its own centre, so a lifted curved deck stepped at every cut (edges, rails and stripes broke into a staircase). Now the
# moving piece is ONE skinned mesh: a bone every CHUNK_LEN m along the route (the sweep has a vertex ring at each), every vertex
# weighted between the two bones around its route position s; each bone takes the route's pose at its s (pose_slide / pose_lift).
# The GPU blends between bones, so the deck bends as one continuous curve, gap-free, and two pieces meet on a shared bone pose.
# At rest the whole static piece draws (MapBatch keeps its one batch slot; it never batches a skinned mesh).
const CHUNK_LEN := 0.48              # TILE / 8: the bone spacing along the route (the sweep keeps a vertex ring at every bone)
const CAP_BONE := 1.0                # an extra bone this far past each end of a piece (its rim cap reaches ~0.4 m past)


static func route_s(g: Dictionary, p: Vector3, s: float) -> float:
	## The route arc length of point p (layout parent space), from a first guess s (Newton steps on the route's frame; beyond
	## either end the route carries straight on, so a rim cap gets an s past the end).
	for it in range(8):
		var d := (xf(g, s).affine_inverse() * p).x
		s += d
		if absf(d) < 0.0005:
			break
	return s


static func skin_arrays(a: Array, par: PackedFloat32Array, cuts: PackedFloat32Array) -> Array:
	## Surface arrays with bones / weights: a vertex of parameter par[i] is weighted between the two cuts around it (clamped to
	## the end bones past either end). Bone b = cuts[b].
	var n := par.size()
	var bones := PackedInt32Array()
	var wts := PackedFloat32Array()
	bones.resize(n * 4)
	wts.resize(n * 4)
	var last := cuts.size() - 1
	for i in range(n):
		var s := par[i]
		var b := clampi(cuts.bsearch(s) - 1, 0, maxi(last - 1, 0))
		var t := 0.0
		if last > 0:
			t = clampf((s - cuts[b]) / maxf(cuts[b + 1] - cuts[b], 1e-6), 0.0, 1.0)
		bones[i * 4] = b
		bones[i * 4 + 1] = mini(b + 1, last)
		wts[i * 4] = 1.0 - t
		wts[i * 4 + 1] = t
	var r := a.duplicate()
	r[Mesh.ARRAY_BONES] = bones
	r[Mesh.ARRAY_WEIGHTS] = wts
	return r


static func skin_node(holder: Node3D, mesh: ArrayMesh, nbones: int, name_: String) -> Skeleton3D:
	## A Skeleton3D (identity, child of holder) with nbones bones and the skinned mesh under it. Hidden; meta "mi" = the
	## MeshInstance3D. Bones stay at identity: set_pose puts the transform a bone's vertices take (holder space) in its BIND
	## pose, so any affine (the retract rams' stretch along a turning route: a sheared basis) is drawn exactly (a bone pose is
	## kept as position / rotation / scale and would drop the shear).
	var sk := Skeleton3D.new()
	sk.name = "Skin_" + name_
	for b in range(nbones):
		sk.add_bone("s%d" % b)
	var skin := Skin.new()
	for b in range(nbones):
		skin.add_bind(b, Transform3D())
	var mi := MeshInstance3D.new()
	mi.name = "Bent_" + name_
	mi.mesh = mesh
	mi.skin = skin
	sk.add_child(mi)
	holder.add_child(sk)
	mi.skeleton = NodePath("..")
	sk.visible = false
	sk.set_meta("mi", mi)
	return sk


static func skin_eval(sk: Skeleton3D, a: Array, i: int) -> Vector3:
	## Where the GPU draws vertex i of skinned arrays a (skeleton space): the weighted bone poses (tests).
	var v: Vector3 = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i]
	var bs: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var out := Vector3.ZERO
	for k in range(4):
		var w := ws[i * 4 + k]
		if w > 0.0:
			out += (sk.get_bone_global_pose(bs[i * 4 + k]) * ((sk.get_meta("mi") as MeshInstance3D).skin.get_bind_pose(bs[i * 4 + k]) * v)) * w
	return out


static func set_pose(sk: Skeleton3D, b: int, t: Transform3D) -> void:
	## Bone b's vertices drawn through transform t (holder space; see skin_node).
	var sn: Skin = (sk.get_meta("mi") as MeshInstance3D).skin
	if not sn.get_bind_pose(b).is_equal_approx(t):
		sn.set_bind_pose(b, t)


static func _skin_art(root: Node3D, g: Dictionary, s0: float, s1: float) -> void:
	## The piece's art with every vertex weighted on bones every CHUNK_LEN m of its route (root meta "skin_src" = [ArrayMesh,
	## PackedFloat32Array bone s]); Fx makes the node on the piece's first motion.
	var art := root.get_node_or_null("Art") as MeshInstance3D
	if art == null or art.mesh == null:
		return
	var nc := maxi(1, roundi((s1 - s0) / CHUNK_LEN))
	var cuts := PackedFloat32Array([s0 - CAP_BONE])   # (a rim cap past s0 / s1 follows the route carried straight on)
	for c in range(nc + 1):
		cuts.append(s0 + (s1 - s0) * c / nc)
	cuts.append(s1 + CAP_BONE)
	var base := xf(g, s0)
	var src: Mesh = art.mesh
	var am := ArrayMesh.new()
	for s in range(src.get_surface_count()):
		var a: Array = src.surface_get_arrays(s)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var par := PackedFloat32Array()
		par.resize(vs.size())
		for i in range(vs.size()):
			par[i] = route_s(g, base * vs[i], s0 + vs[i].x)
		am.add_surface_from_arrays(src.surface_get_primitive_type(s), skin_arrays(a, par, cuts))
		am.surface_set_material(s, src.surface_get_material(s))
	root.set_meta("skin_src", [am, cuts])


static func skin(root: Node3D) -> Skeleton3D:
	## The piece's skinned node (made on its first motion: never batched, drawn only while the relay moves); null = none.
	if root.has_meta("skin"):
		return root.get_meta("skin")
	var src: Array = root.get_meta("skin_src", [])
	if src.is_empty():
		return null
	var sk := skin_node(root, src[0], (src[1] as PackedFloat32Array).size(), root.name)
	var art := root.get_node_or_null("Art") as MeshInstance3D
	if art:
		(sk.get_meta("mi") as MeshInstance3D).cast_shadow = art.cast_shadow
	root.set_meta("skin", sk)
	return sk


static func _show_skin(root: Node3D, on: bool) -> Skeleton3D:
	var sk := skin(root)
	var art := root.get_node_or_null("Art") as MeshInstance3D
	if sk == null or art == null:
		return null
	if art.visible == on:
		art.visible = not on
	sk.visible = on
	if on:
		var mi: MeshInstance3D = sk.get_meta("mi")
		for k in range(mini(mi.mesh.get_surface_count(), art.mesh.get_surface_count())):   # the state colour (set_lights)
			var want := art.get_surface_override_material(k)
			if mi.get_surface_override_material(k) != want:
				mi.set_surface_override_material(k, want)
	return sk


static func rest(root: Node3D) -> void:
	## Back to the whole piece at its own place (Fx._relay_finish).
	if root.has_meta("skin"):
		_show_skin(root, false)


static func pose_slide(g: Dictionary, root: Node3D, base: Transform3D, shift: float, sink: float) -> void:
	## RETRACT: the piece slid `shift` m along the route (negative: toward A) and `sink` m down, every bone on the route's frame
	## at its own s (beyond an end the route carries straight on into the platform).
	root.transform = base
	var sk := _show_skin(root, true)
	if sk == null:
		root.transform = slide_xf(g, base, float(root.get_meta("route_s0", 0.0)), shift)
		root.position.y -= sink
		return
	var inv := base.affine_inverse()
	var cuts: PackedFloat32Array = root.get_meta("skin_src")[1]
	for b in range(cuts.size()):
		var t := xf(g, cuts[b] + shift) * xf(g, cuts[b]).affine_inverse() * base
		t.origin.y -= sink
		set_pose(sk, b, inv * t)


static func pose_lift(g: Dictionary, root: Node3D, base: Transform3D, at_b: bool, angle: float, tuck: float) -> void:
	## SWITCH: the drawbridge lifted by `angle` about its hinge at the relay's port and tucked `tuck` m back into it, unrolled
	## along the route: a bone u m out from the hinge rises u.sin(angle) and stands over the route u.cos(angle) - tuck m out,
	## pitched by angle (on a straight route this is the rigid drawbridge exactly; on a curve the deck rises over its own curve).
	root.transform = base
	var sk := _show_skin(root, true)
	if sk == null:
		return
	var L := length(g)
	var inv := base.affine_inverse()
	var cuts: PackedFloat32Array = root.get_meta("skin_src")[1]
	for b in range(cuts.size()):
		var sm := cuts[b]
		var u := L - sm if at_b else sm
		var u2 := u * cos(angle) - tuck
		var s2 := L - u2 if at_b else u2
		var t := xf(g, s2, at_b) * Transform3D(Basis(Vector3.BACK, angle), Vector3.ZERO) * xf(g, sm, at_b).affine_inverse() * base
		t.origin.y += u * sin(angle)
		set_pose(sk, b, inv * t)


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


static func tri_count(a: Array) -> int:
	return ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null \
			else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3


static func tri_centre(a: Array, t: int) -> Vector3:
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if a[Mesh.ARRAY_INDEX] != null:
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		return (vs[ix[t * 3]] + vs[ix[t * 3 + 1]] + vs[ix[t * 3 + 2]]) / 3.0
	return (vs[t * 3] + vs[t * 3 + 1] + vs[t * 3 + 2]) / 3.0


static func slide_xf(g: Dictionary, base: Transform3D, s0: float, shift: float) -> Transform3D:
	## A deck piece laid at s0 (base = its build transform) moved `shift` m along the path (negative: toward A): the same piece
	## re-placed on the path frame there (rigid; beyond an end it carries straight on into the platform).
	return xf(g, s0 + shift) * xf(g, s0).affine_inverse() * base
