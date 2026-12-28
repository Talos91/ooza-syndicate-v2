class_name Kit3Relay
extends Node3D
## KIT3 RELAY MECHANISMS (0.30.4, relays r1 by the designer, Models/2.0/export-relays-r1/CONTRACT_Relay*_r1.json): the painted
## retract / switch / rotation pieces on the game's relay bridges. VIEW ONLY: the game's own motions (Fx._relay_motion: the retract
## slides its decks home, the switch lifts its drawbridge, the rotation swings its deck) stay as they are; this node reads the decks
## every frame and moves the mechanism's pivots with them (contract: retract stages slide by dx and hide, rams shorten; the switch
## honeycomb dissolves; the rotor's ROTOR_turn turns with the swing deck, ROTOR_jaws at the far end). Their neon is OS_State: the
## relay's state colour (Fx._relay_look), as the old gates' symbols.
## Fit: the designer built them on the demo spans (retract decks from 7.66 m out, 13.95 m; switch collars 13.61..26.39 m); the art is
## stretched along the bridge so those spans cover this bridge's deck (Daniele's open question on lengths stays: report).

const RETRACT := {"x0": 7.66, "len": 13.95}
const SWITCH := {"x0": 13.61, "len": 12.78}
const RETRACT_MOVE := {             # contract extended_to_retracted: pivot -> [dx, hide, len_ext, len_ret]
	"RETRACT_stage0": [-3.402, true, 0.0, 0.0], "RETRACT_stage1": [-7.402, true, 0.0, 0.0],
	"RETRACT_stage2": [-11.402, true, 0.0, 0.0],
	"RETRACT_ram_s0": [0.0, false, 4.05, 0.167], "RETRACT_ram_s1": [-3.883, false, 4.05, 0.167],
	"RETRACT_ram_s2": [-7.767, false, 4.05, 0.167]}
const ROTOR_JAWS_X := 31.963

var kind := ""
var art: Node3D
var decks: Array = []               # retract / switch: this bridge's deck nodes; rotation: [[decks, far_len]] per controlled bridge
var bases: Array = []               # their build transforms (vis edge_base)
var slide_len := 1.0                # retract: the slide Fx plays (sim modules x S), metres
var toward := Vector3.ZERO          # retract: world direction of the slide (toward the relay)
var _piv := {}                      # pivot name -> [Node3D, base position, base scale]
var _last := -1.0
# ROUTED BRIDGES (0.30.7): on a routed (curved) relay bridge the designer's straight mechanism runs as before but draws nothing
# (its meshes on layer 0); a bent copy of every mesh sits on the route at its own distance from the relay end (rigid per mesh).
var path_g: Dictionary = {}         # the route's layout edge (BridgeRoute); empty = a straight bridge
var path_rev := false               # the relay is at the route's B end (the mechanism runs B -> A)
var _path_s0 := 0.0                 # the mechanism's origin on the route
var _bent := []                     # [[straight MeshInstance3D, bent MeshInstance3D, mesh centre, deform cache {} or null]]
# CROOKED FIX (0.31.3, maps-crooked; Daniele 12-06 on Y-12: "some maps are crooked ... see the platform?"): a mesh longer than
# BEND_MIN along the bridge (the switch honeycomb spans the whole route, ~17 m on Y-12) laid RIGID on a curved route stood up to
# ~2 m off the deck as a straight slab beside the curve; it is now bent vertex by vertex along the route, once at build (its moves,
# the honeycomb dissolve and the retract slide, carry the bent copy along the route). Short meshes (rams, collars) stay rigid.
const BEND_MIN := 1.0
const BEND_EDGE := 1.0              # a bent mesh's triangles are split until no edge is longer than this (m, in the straight frame)
const BEND_MAX_VERTS := 60000
var _bent_dirty := true
const MECH_CHUNK := 0.5             # SMOOTH BRIDGES: a bent mesh in motion is skinned with a bone about every this (m, straight)
var _chunks := []                   # [[straight MeshInstance3D, its Skeleton3D, its skinned arrays per surface]] (made on motion)


static func bridge(kind_: String, at: Vector3, dir: Vector3, gap: float, decks_: Array, bases_: Array) -> Kit3Relay:
	## A retract / switch mechanism on one relay bridge: origin = the deck start at the relay end, +X along the bridge to the far end.
	var r := Kit3Relay.new()
	r.kind = kind_
	r.name = "Kit3Relay_%s" % kind_
	r.position = at
	r.rotation.y = Rules.heading(dir)
	var fit: Dictionary = RETRACT if kind_ == "retract" else SWITCH
	r.art = Slots3.kit3_art("RelayRetract" if kind_ == "retract" else "RelaySwitch", true)
	var sx := maxf(gap, 1.0) / float(fit["len"])
	r.art.scale = Vector3(sx, 1.0, 1.0)
	r.art.position.x = -float(fit["x0"]) * sx
	r.add_child(r.art)
	r.decks = decks_
	r.bases = bases_
	r.toward = -dir
	r._grab()
	return r


static func bridge_on_path(kind_: String, g: Dictionary, from_b: bool, decks_: Array, bases_: Array) -> Kit3Relay:
	## ROUTED BRIDGES: the retract / switch mechanism of a routed relay bridge, from the relay's end along the route.
	var L := BridgeRoute.length(g)
	var r := Kit3Relay.bridge(kind_, Vector3.ZERO, Vector3.RIGHT, L, decks_, bases_)
	r.path_g = g
	r.path_rev = from_b
	r._path_s0 = L if from_b else 0.0
	r.transform = BridgeRoute.xf(g, r._path_s0, from_b)
	r.slide_len = L
	for mi in r.art.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var b := MeshInstance3D.new()
		b.name = "Bent_" + m.name
		b.mesh = m.mesh
		b.material_override = m.material_override
		b.cast_shadow = m.cast_shadow
		r.add_child(b)
		var cache = null
		if m.mesh and _x_extent(m, r) > BEND_MIN:
			cache = {"src": m.mesh, "ts": Transform3D(), "rest": _rel(r, m)}   # rest = the bridge down, whatever state it starts in
		r._bent.append([m, b, m.mesh.get_aabb().get_center() if m.mesh else Vector3.ZERO, cache])
		m.layers = 0                                  # (the straight one keeps moving and hiding; MapBatch skips layer 0)
	return r


func _bend() -> void:
	## Every straight mesh's pose relative to the mechanism's straight frame at its centre's distance x, re-placed on the
	## route's frame at that distance.
	_bent_dirty = false
	var inv := global_transform.affine_inverse()
	var here := BridgeRoute.xf(path_g, _path_s0, path_rev)
	for pr in _bent:
		var m: MeshInstance3D = pr[0]
		var b: MeshInstance3D = pr[1]
		b.visible = m.is_visible_in_tree()
		if not b.visible:
			if pr[3] != null and (pr[3] as Dictionary).has("skel"):
				((pr[3] as Dictionary)["skel"] as Node3D).visible = false
			continue
		var ts := inv * m.global_transform                # in the mechanism's (straight) frame
		if pr[3] != null:
			_deform(pr[3], b, ts, here, pr[2])
		else:
			var x := (ts * (pr[2] as Vector3)).x
			var at := BridgeRoute.xf(path_g, _path_s0 + (-x if path_rev else x), path_rev)
			b.transform = here.affine_inverse() * at * Transform3D(Basis.IDENTITY, Vector3(-x, 0, 0)) * ts
		for k in range(m.get_surface_override_material_count()):
			if b.get_surface_override_material(k) != m.get_surface_override_material(k):
				b.set_surface_override_material(k, m.get_surface_override_material(k))


static func _x_extent(m: MeshInstance3D, r: Node3D) -> float:
	## The mesh's length along the bridge (the mechanism's +X), in metres, at its build pose.
	var ts := _rel(r, m)
	var bb := m.mesh.get_aabb()
	var lo := INF
	var hi := -INF
	for k in range(8):
		var x := (ts * bb.get_endpoint(k)).x
		lo = minf(lo, x)
		hi = maxf(hi, x)
	return hi - lo


static func _rel(r: Node3D, n: Node3D) -> Transform3D:
	## n's transform in r's space (works before either is in the tree).
	var t := Transform3D()
	var p: Node = n
	while p != null and p != r:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func _f(here_inv: Transform3D, x: float) -> Transform3D:
	## The route's frame at straight distance x, in this mechanism's space.
	return here_inv * BridgeRoute.xf(path_g, _path_s0 + (-x if path_rev else x), path_rev)


func _deform(c: Dictionary, b: MeshInstance3D, ts: Transform3D, here: Transform3D, centre: Vector3) -> void:
	## Bends straight mesh c.src along the route ONCE, at its rest pose ts0 (a vertex at straight x stands at the route's frame
	## at x, its lateral / height offset kept; normals and tangents turn with the frame). Later poses (the retract slide, the
	## honeycomb dissolve) move that bent copy along the route like a car on a track: b = F(x1) . T(-x1) . ts . ts0^-1 . T(x0) .
	## F(x0)^-1, x0 / x1 = the mesh centre's straight distance then / now (exact at rest; no per-frame vertex work on phones).
	var inv_here := here.affine_inverse()
	if not c.has("mesh"):
		var ts_now := ts
		ts = c.get("rest", ts)                       # a bridge that STARTS away is first seen with its honeycomb at 2 % size: bent from
		c["ts0"] = ts                                # that pose it grew back flat, straight across the curve (every switch's second way)
		var src: Mesh = c["src"]
		var nb := ts.basis.inverse().transposed()
		var out := ArrayMesh.new()
		for s in range(src.get_surface_count()):
			var a: Array = src.surface_get_arrays(s)
			if src.surface_get_primitive_type(s) == Mesh.PRIMITIVE_TRIANGLES:
				a = _tessellate(a, ts, BEND_EDGE)   # long triangles split so the bend has vertices to bend
			c.get_or_add("arrays", []).append(a)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns = a[Mesh.ARRAY_NORMAL]
			var tg = a[Mesh.ARRAY_TANGENT]
			var nv := PackedVector3Array()
			nv.resize(vs.size())
			var has_n: bool = ns is PackedVector3Array and (ns as PackedVector3Array).size() == vs.size()
			var has_t: bool = tg is PackedFloat32Array and (tg as PackedFloat32Array).size() == vs.size() * 4
			var nn := PackedVector3Array()
			var nt := PackedFloat32Array()
			if has_n:
				nn.resize(vs.size())
			if has_t:
				nt = (tg as PackedFloat32Array).duplicate()
			for i in range(vs.size()):
				var p := ts * vs[i]
				var f := _f(inv_here, p.x)
				nv[i] = f * Vector3(0.0, p.y, p.z)
				if has_n:
					nn[i] = (f.basis * (nb * (ns as PackedVector3Array)[i])).normalized()
				if has_t:
					var t3 := (f.basis * (ts.basis * Vector3(nt[i * 4], nt[i * 4 + 1], nt[i * 4 + 2]))).normalized()
					nt[i * 4] = t3.x
					nt[i * 4 + 1] = t3.y
					nt[i * 4 + 2] = t3.z
			var o := a.duplicate()
			o[Mesh.ARRAY_VERTEX] = nv
			if has_n:
				o[Mesh.ARRAY_NORMAL] = nn
			if has_t:
				o[Mesh.ARRAY_TANGENT] = nt
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), o)
			out.surface_set_material(s, src.surface_get_material(s))
		b.mesh = out
		c["mesh"] = out
		_skin_bent(c, out, ts)
		ts = ts_now
	var ts0: Transform3D = c["ts0"]
	var moved := not ts.is_equal_approx(ts0)
	if moved and c.has("skin_src"):                   # SMOOTH BRIDGES (0.31.11): in motion, ONE skinned mesh on the route
		b.visible = false
		var cuts: PackedFloat32Array = c["skin_src"][1]
		if not c.has("skel"):
			var sk0 := BridgeRoute.skin_node(self, c["skin_src"][0], cuts.size(), b.name)
			(sk0.get_meta("mi") as MeshInstance3D).cast_shadow = b.cast_shadow
			c["skel"] = sk0
			_chunks.append([pr_of(b)[0], sk0, c["skin_par"]])
		var sk: Skeleton3D = c["skel"]
		sk.visible = true
		var mi: MeshInstance3D = sk.get_meta("mi")
		mi.material_override = b.material_override
		for k in range(mini(mi.mesh.get_surface_count(), b.mesh.get_surface_count())):
			var want := b.get_surface_override_material(k)
			if mi.get_surface_override_material(k) != want:
				mi.set_surface_override_material(k, want)
		var back := ts * ts0.affine_inverse()
		for j in range(cuts.size()):                  # bone j = the straight section at x cuts[j], re-placed on the route
			var xa := cuts[j]
			var xb := (back * Vector3(xa, 0, 0)).x
			BridgeRoute.set_pose(sk, j, _f(inv_here, xb) * Transform3D(Basis.IDENTITY, Vector3(-xb, 0, 0)) * back \
					* Transform3D(Basis.IDENTITY, Vector3(xa, 0, 0)) * _f(inv_here, xa).affine_inverse())
		return
	if c.has("skel"):
		(c["skel"] as Node3D).visible = false
	var x0 := (ts0 * centre).x
	var x1 := (ts * centre).x
	b.transform = _f(inv_here, x1) * Transform3D(Basis.IDENTITY, Vector3(-x1, 0, 0)) * ts * ts0.affine_inverse() 			* Transform3D(Basis.IDENTITY, Vector3(x0, 0, 0)) * _f(inv_here, x0).affine_inverse()


func pr_of(b: MeshInstance3D) -> Array:
	for pr in _bent:
		if pr[1] == b:
			return pr
	return [null]


static func _skin_bent(c: Dictionary, bent: ArrayMesh, ts: Transform3D) -> void:
	## SMOOTH BRIDGES (0.31.11): the bent copy as a skinned mesh, a bone every ~MECH_CHUNK m of its straight length, every vertex
	## weighted between the two bones around its straight x: c["skin_src"] = [ArrayMesh, PackedFloat32Array bone x], c["skin_par"]
	## = the skinned arrays (test_crooked). A moving piece (the retract stages' slide, the honeycomb's dissolve) is drawn by it,
	## each bone re-placed on the route at its own x, so it bends as one continuous curve (0.31.6's rigid chunks stepped).
	var src: Array = c["arrays"]
	var lo := INF
	var hi := -INF
	for a in src:
		for v in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var x := (ts * v).x
			lo = minf(lo, x)
			hi = maxf(hi, x)
	var nb := maxi(1, ceili((hi - lo) / MECH_CHUNK - 0.01))
	if nb < 2:
		return
	var cuts := PackedFloat32Array()
	for j in range(nb + 1):
		cuts.append(lo + (hi - lo) * j / nb)
	var am := ArrayMesh.new()
	var keep := []
	for s in range(bent.get_surface_count()):
		var vs: PackedVector3Array = (src[s] as Array)[Mesh.ARRAY_VERTEX]
		var par := PackedFloat32Array()
		par.resize(vs.size())
		for i in range(vs.size()):
			par[i] = (ts * vs[i]).x
		var sa := BridgeRoute.skin_arrays(bent.surface_get_arrays(s), par, cuts)
		am.add_surface_from_arrays(bent.surface_get_primitive_type(s), sa)
		am.surface_set_material(s, bent.surface_get_material(s))
		keep.append(sa)
	c["skin_src"] = [am, cuts]
	c["skin_par"] = keep


static func _tessellate(a: Array, ts: Transform3D, max_edge: float) -> Array:
	## Longest-edge bisection of a triangle surface until every edge is <= max_edge in the straight frame (ts): a long flat
	## triangle bent only at its corners would cut a straight chord across the curve. Midpoints are shared per edge, so the
	## result stays watertight; normals / tangents / colours / UVs are interpolated (normals and tangents renormalised).
	var v: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var idx := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null:
		idx = a[Mesh.ARRAY_INDEX]
	else:
		idx.resize(v.size())
		for i in range(v.size()):
			idx[i] = i
	var has_n: bool = a[Mesh.ARRAY_NORMAL] != null
	var has_t: bool = a[Mesh.ARRAY_TANGENT] != null
	var has_c: bool = a[Mesh.ARRAY_COLOR] != null
	var has_u: bool = a[Mesh.ARRAY_TEX_UV] != null
	var has_u2: bool = a[Mesh.ARRAY_TEX_UV2] != null
	var nrm := PackedVector3Array(a[Mesh.ARRAY_NORMAL]) if has_n else PackedVector3Array()
	var tan := PackedFloat32Array(a[Mesh.ARRAY_TANGENT]) if has_t else PackedFloat32Array()
	var col := PackedColorArray(a[Mesh.ARRAY_COLOR]) if has_c else PackedColorArray()
	var uv := PackedVector2Array(a[Mesh.ARRAY_TEX_UV]) if has_u else PackedVector2Array()
	var uv2 := PackedVector2Array(a[Mesh.ARRAY_TEX_UV2]) if has_u2 else PackedVector2Array()
	var mids := {}
	var out := PackedInt32Array()
	var todo: Array = []
	for t in range(0, idx.size() - 2, 3):
		todo.append([idx[t], idx[t + 1], idx[t + 2]])
	while not todo.is_empty():
		var tri: Array = todo.pop_back()
		var best := -1
		var bl := max_edge
		for e in range(3):
			var l := (ts * v[tri[e]]).distance_to(ts * v[tri[(e + 1) % 3]])
			if l > bl:
				bl = l
				best = e
		if best < 0 or v.size() >= BEND_MAX_VERTS:
			out.append(tri[0])
			out.append(tri[1])
			out.append(tri[2])
			continue
		var i0: int = tri[best]
		var i1: int = tri[(best + 1) % 3]
		var i2: int = tri[(best + 2) % 3]
		var key := Vector2i(mini(i0, i1), maxi(i0, i1))
		var m: int = mids.get(key, -1)
		if m < 0:
			m = v.size()
			mids[key] = m
			v.append((v[i0] + v[i1]) * 0.5)
			if has_n:
				nrm.append((nrm[i0] + nrm[i1]).normalized())
			if has_t:
				var t3 := (Vector3(tan[i0 * 4], tan[i0 * 4 + 1], tan[i0 * 4 + 2]) + Vector3(tan[i1 * 4], tan[i1 * 4 + 1], tan[i1 * 4 + 2])).normalized()
				tan.append(t3.x)
				tan.append(t3.y)
				tan.append(t3.z)
				tan.append(tan[i0 * 4 + 3])
			if has_c:
				col.append(col[i0].lerp(col[i1], 0.5))
			if has_u:
				uv.append((uv[i0] + uv[i1]) * 0.5)
			if has_u2:
				uv2.append((uv2[i0] + uv2[i1]) * 0.5)
		todo.append([i0, m, i2])
		todo.append([m, i1, i2])
	var r := a.duplicate()
	r[Mesh.ARRAY_VERTEX] = v
	r[Mesh.ARRAY_INDEX] = out
	if has_n:
		r[Mesh.ARRAY_NORMAL] = nrm
	if has_t:
		r[Mesh.ARRAY_TANGENT] = tan
	if has_c:
		r[Mesh.ARRAY_COLOR] = col
	if has_u:
		r[Mesh.ARRAY_TEX_UV] = uv
	if has_u2:
		r[Mesh.ARRAY_TEX_UV2] = uv2
	for k in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
		r[k] = null
	return r


static func rotor(at: Vector3, swings: Array) -> Kit3Relay:
	## The rotation relay's rotor at its node centre; swings = [[decks, far_len]] of the bridges it turns.
	var r := Kit3Relay.new()
	r.kind = "rotation"
	r.name = "Kit3Relay_rotation"
	r.position = at
	r.art = Slots3.kit3_art("RelayRotor", true)
	r.art.scale = Vector3.ONE * Slots3.k(true)
	r.add_child(r.art)
	r.decks = swings
	r._grab()
	return r


func _grab() -> void:
	for nm in RETRACT_MOVE.keys() + ["SWITCH_honeycomb", "ROTOR_turn", "ROTOR_jaws"]:
		var nd := Slots3._find(art, nm)
		if nd:
			_piv[nm] = [nd, nd.position, nd.scale]


func _process(_dt: float) -> void:
	var was := _last
	match kind:
		"retract":
			_retract()
		"switch":
			_switch()
		"rotation":
			_rotation()
	if not path_g.is_empty() and (_bent_dirty or _last != was or Engine.get_process_frames() % 30 == 0):
		_bend()


func _first_deck() -> Node3D:
	for d in decks:
		if is_instance_valid(d):
			return d
	return null


func _retract() -> void:
	## s: 0 = extended (decks home), 1 = retracted (slid in, or hidden at rest)
	var d := _first_deck()
	var s := 1.0
	if d != null and d.visible and not path_g.is_empty():   # ROUTED: Fx tells how far the pieces slid along the route
		s = clampf(float(d.get_meta("slide", 0.0)), 0.0, 1.0)
	elif d != null and d.visible and not bases.is_empty():
		s = clampf((d.position - (bases[0] as Transform3D).origin).dot(toward) / maxf(slide_len, 0.01), 0.0, 1.0)
	if s < 0.002:                                     # (at rest exactly: the bent copy draws whole again, not its chunks)
		s = 0.0
	if s == _last or (absf(s - _last) < 0.002 and s != 0.0):
		return
	_last = s
	for nm in RETRACT_MOVE:
		if not _piv.has(nm):
			continue
		var p: Array = _piv[nm]
		var nd: Node3D = p[0]
		var mv: Array = RETRACT_MOVE[nm]
		nd.position = (p[1] as Vector3) + Vector3(float(mv[0]) * s, 0, 0)
		if bool(mv[1]):
			nd.visible = s < 0.97
		elif float(mv[2]) > 0.0:
			nd.scale = Vector3((p[2] as Vector3).x * lerpf(1.0, float(mv[3]) / float(mv[2]), s), (p[2] as Vector3).y, (p[2] as Vector3).z)


func _switch() -> void:
	## lift: 0 = the bridge is down (honeycomb assembled), 1 = raised / gone (honeycomb dissolved)
	var d := _first_deck()
	var lift := 1.0
	if d != null and d.visible and d.has_meta("full"):      # A FULL TURN: Fx tells (straight or routed): gone while the deck is away
		lift = clampf(float(d.get_meta("full")), 0.0, 1.0)
	elif d != null and d.visible and not path_g.is_empty():   # ROUTED (CURVED MOTION): Fx tells how far the deck lifted (a far
		lift = clampf(float(d.get_meta("lift", 0.0)), 0.0, 1.0)   # piece of a curve points another way: its angle said nothing)
	elif d != null and d.visible and not bases.is_empty():
		var a := (bases[0] as Transform3D).basis.x.normalized()
		var b := d.transform.basis.x.normalized()
		lift = clampf(a.angle_to(b) / deg_to_rad(40.0), 0.0, 1.0)
	if lift < 0.002:
		lift = 0.0
	if lift == _last or (absf(lift - _last) < 0.002 and lift != 0.0) or not _piv.has("SWITCH_honeycomb"):
		return
	_last = lift
	var p: Array = _piv["SWITCH_honeycomb"]
	var nd: Node3D = p[0]
	var k := 1.0 - lift
	nd.visible = k > 0.02
	nd.scale = (p[2] as Vector3) * Vector3(maxf(k, 0.02), maxf(k, 0.02), maxf(k, 0.02))


func _rotation() -> void:
	## ROTOR_turn points where the swing deck points now; ROTOR_jaws sit at that bridge's far end.
	if not _piv.has("ROTOR_turn"):
		return
	for sw in decks:
		var list: Array = sw[0]
		for d in list:
			if is_instance_valid(d) and (d as Node3D).visible:
				var bx: Vector3 = (d as Node3D).global_transform.basis.x
				var yaw := Rules.heading(Vector3(bx.x, 0, bx.z).normalized())
				var turn: Node3D = _piv["ROTOR_turn"][0]
				turn.global_rotation.y = yaw
				if _piv.has("ROTOR_jaws"):
					var jw: Node3D = _piv["ROTOR_jaws"][0]
					jw.position.x = float(sw[1]) / Slots3.k(true)
				return
