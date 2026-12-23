extends RefCounted
## BRIDGE KIT r2 in the game (0.30.5; Daniele 2026-12-01 "Yes, port it"). A 1:1 port of the designer's
## Models/2.0/bridge-kit-r1/bridgekit.py (the README's planned bridge_kit.gd): ONE cross-section (the painted v11 bridge: deck
## 4.488 m, side plates 1.25 m, two brass bars a side; the same section as the r8 Bridge module) swept along a path of
## ["line", m] / ["arc", radius, deg (+ left)] segments, textured by ONE 3.84 m trim tile (U along the path, V fixed strips).
## - end_piece(): a bridge's platform end, cut on the platform rim (R_CAP 7.612 at the kit's platform scale); any lean (the
##   rim circle is met round the platform's real centre; a radial end is exactly the kit's _cap_shift). Replaces the r8
##   module's clipped ends (kit3_deck_ends.gd keeps only the flush mid-deck joints).
## - junction_piece(): curves and S-bends swept on their own arcs (flat ends on the piece's ports), the L / T junctions as the
##   designer's LANDING pieces (assets/kit3/BK_Landing*.glb) with flat-ended arms out to the ports. Other junctions: null
##   (the caller keeps the old piece; no landing fits their port angles).
## Kit maths is Blender Z-up (x, y ground, heading CCW from +X); a kit point (x, y, z) is Godot (x, z, -y), and a kit heading
## is the Godot rotation.y angle. Godot front faces wind clockwise: every kit quad is emitted reversed.

const TILE := 3.84
const HALF_W := 2.244
const DEPTH := 1.25
const R_CAP := 7.612                # the platform rim the end wraps, on the kit's platform (7.66 m) -> scaled to Rules.R
const KIT_PLATFORM_R := 7.66
const VSC := 1.0 / 5.9
const V_DECK0 := 0.01
const V_WALL0 := 0.78
const V_BRASS := V_DECK0 + (2.12 + HALF_W) * VSC
const PHASE := 0.5
const BAR_R := 0.05
const BAR_Y := 2.29
const BAR_Z := [-0.15, -1.15]
const BAR_SIDES := 4
const DASH := {"len": 0.86, "w": 0.14, "z": 0.012, "fracs": [0.273, 0.729]}
const WIN := {"len": 1.80, "z0": -0.90, "z1": -0.40, "y": 2.30, "frac": 0.0}
const STEP_ARC := 1.0
const MAX_DEG := 7.5
# centre line: "dash" = neon dashes on the painted slots, like the r8 Bridge module's 0.14 m centre strip the swept pieces
# meet on every bridge ("goo" = the kit's glass goo tube, not ported: the r8 decks do not have it)
const CENTRE := "dash"
const END_SCENE := "res://assets/kit3/Pier_Bridge3.tscn"     # Pier_*: MapBatch merges every kit piece of a map per material
const LANDING := {"L": "res://assets/kit3/BK_LandingL.glb", "T": "res://assets/kit3/BK_LandingT.glb"}
# the landings' OPEN sides as exported (deg, kit frame): build_bridge_kit.py landing("BK landing L", h 90, closed "NW"),
# landing("BK landing T", h 0, closed "W")
const LANDING_OPEN := {"L": [0.0, 270.0], "T": [0.0, 180.0, 270.0]}
# the junction pieces' ports (Models/2.0/structures_2_1/junctions.json + connectors_exp.json): curves / S-bends start at the
# origin heading +X; junctions are centred, ports = [angle deg, distance of the open edge from the centre]
const CURVES := {"Curve_30": [7.64, 30.0], "Curve_45": [5.09, 45.0], "Curve_60": [7.64, 60.0], "Curve_90": [5.09, 90.0],
		"Curve_W45": [10.19, 45.0], "Curve_W90": [10.19, 90.0]}
const SBENDS := {"Sbend_L2": [8.0, 2.0], "Sbend_R2": [8.0, -2.0], "Sbend_L4": [8.0, 4.0], "Sbend_R4": [8.0, -4.0]}
const LANDED := {"Junction_L": [[0.0, 2.4], [90.0, 2.4]], "Junction_T": [[0.0, 2.4], [90.0, 2.4], [180.0, 2.4]]}

# profile strips: [points [lateral, z, v], outward (lateral, up)]
static func _v_deck(y: float) -> float:
	return V_DECK0 + (y + HALF_W) * VSC


static func _v_wall(z: float) -> float:
	return V_WALL0 + (-z) * VSC


static var _strips: Array = []
static var _trim: Material = null
static var _neon: StandardMaterial3D = null
static var _end_scene: PackedScene = null
static var _landing_cache := {}      # "L" / "T" -> [PackedScene, Vector3 deck-square centre in the GLB]


static func strips() -> Array:
	if _strips.is_empty() and ArenaA.has("road"):       # ARENA A (debug only, --arena-a): the artist's section
		_strips = ArenaA.road_strips()
	if _strips.is_empty():
		var deck := [Vector3(-HALF_W, -0.02, _v_deck(-HALF_W))]
		for y in [-HALF_W + 0.02, -1.68, -1.12, -0.56, 0.0, 0.56, 1.12, 1.68, HALF_W - 0.02]:
			deck.append(Vector3(y, 0.0, _v_deck(y)))
		deck.append(Vector3(HALF_W, -0.02, _v_deck(HALF_W)))
		_strips = [
			[deck, Vector2(0, 1)],
			[[Vector3(HALF_W, -0.02, _v_wall(-0.02)), Vector3(HALF_W, -DEPTH, _v_wall(-DEPTH))], Vector2(1, 0)],
			[[Vector3(-HALF_W, -0.02, _v_wall(-0.02)), Vector3(-HALF_W, -DEPTH, _v_wall(-DEPTH))], Vector2(-1, 0)],
			[[Vector3(HALF_W, -DEPTH, _v_wall(-DEPTH)), Vector3(HALF_W - 0.10, -DEPTH, _v_wall(-DEPTH))], Vector2(0, -1)],
			[[Vector3(-HALF_W, -DEPTH, _v_wall(-DEPTH)), Vector3(-HALF_W + 0.10, -DEPTH, _v_wall(-DEPTH))], Vector2(0, -1)],
		]
	return _strips


static func sample_path(start: Vector2, heading_deg: float, segs: Array) -> Dictionary:
	## -> {"pts": [[x, y, tx, ty, s], ...], "L": total length}. Straights need no inner rings (UV is linear); arcs one ring per
	## STEP_ARC m or MAX_DEG.
	var x := start.x
	var y := start.y
	var th := deg_to_rad(heading_deg)
	var s := 0.0
	var out := [[x, y, cos(th), sin(th), 0.0]]
	for sg in segs:
		if str(sg[0]) == "line":
			var L: float = sg[1]
			out.append([x + cos(th) * L, y + sin(th) * L, cos(th), sin(th), s + L])
			x += cos(th) * L
			y += sin(th) * L
			s += L
		else:
			var r: float = sg[1]
			var a := deg_to_rad(float(sg[2]))
			var sgn := 1.0 if a > 0.0 else -1.0
			var L := r * absf(a)
			var n := maxi(2, maxi(ceili(L / STEP_ARC), ceili(absf(float(sg[2])) / MAX_DEG)))
			var cx := x - sin(th) * r * sgn
			var cy := y + cos(th) * r * sgn
			for i in range(1, n + 1):
				var t := th + a * i / n
				out.append([cx + sin(t) * r * sgn, cy - cos(t) * r * sgn, cos(t), sin(t), s + L * i / n])
			th += a
			x = out[-1][0]
			y = out[-1][1]
			s += L
	return {"pts": out, "L": s}


static func _cap_shift(base: Vector2, t: Vector2, cap) -> float:
	## How far a vertex at `base` moves along -t (the caller passes -t for the end) to lie on its cut:
	## cap = [centre Vector2, radius] (a rim circle: for a radial end the kit's R - sqrt(R^2 - lat^2)), or
	## {"p": Vector2, "n": Vector2} (a flat end square to the adjoining deck's own direction n, through its port p).
	if cap == null:
		return 0.0
	if cap is Dictionary:
		var nn: Vector2 = cap["n"]
		var tn := t.dot(nn)
		if absf(tn) < 0.2:
			return 0.0
		return clampf((base - (cap["p"] as Vector2)).dot(nn) / tn, -1.5, 1.5)
	var d: Vector2 = base - (cap[0] as Vector2)
	var dt := d.dot(t)
	var disc := dt * dt - d.length_squared() + float(cap[1]) * float(cap[1])
	if disc < 0.0:
		return 0.0
	return clampf(dt - sqrt(disc), -1.5, 1.5)


class _Mesh:
	var v0 := PackedVector3Array()      # per material: trim 0, neon 1 (packed arrays are values: one member each)
	var n0 := PackedVector3Array()
	var uv0 := PackedVector2Array()
	var v1 := PackedVector3Array()
	var n1 := PackedVector3Array()
	var uv1 := PackedVector2Array()
	var t0 := PackedFloat32Array()      # tangents (+u): the imported landing GLB has them, and MapBatch merges the kit pieces of
	var t1 := PackedFloat32Array()      # one material with SurfaceTool.append_from, which takes the first surface's format

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, mat: int, want: Vector3) -> void:
		## kit quad (Blender, CCW front after the `want` flip) -> two Godot triangles (clockwise), flat normal
		var tg := Vector3(b.x - a.x, b.z - a.z, -(b.y - a.y)).normalized()   # +u, Godot axes
		var nn := (b - a).cross(d - a)
		if nn.dot(want) < 0.0:
			var t := b
			b = d
			d = t
			var tu := ub
			ub = ud
			ud = tu
			nn = -nn
		var g := func(p: Vector3) -> Vector3: return Vector3(p.x, p.z, -p.y)
		var gn: Vector3 = g.call(nn.normalized())
		for tri in [[a, c, b, ua, uc, ub], [a, d, c, ua, ud, uc]]:
			for k in range(3):
				var u: Vector2 = tri[k + 3]
				if mat == 0:
					v0.append(g.call(tri[k]))
					n0.append(gn)
					uv0.append(Vector2(u.x, 1.0 - u.y))
					t0.append_array([tg.x, tg.y, tg.z, 1.0])
				else:
					v1.append(g.call(tri[k]))
					n1.append(gn)
					uv1.append(Vector2(u.x, 1.0 - u.y))
					t1.append_array([tg.x, tg.y, tg.z, 1.0])

	func mesh(trim: Material, neon: Material) -> ArrayMesh:
		var m := ArrayMesh.new()
		for k in range(2):
			var vk := v0 if k == 0 else v1
			if vk.is_empty():
				continue
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = vk
			arr[Mesh.ARRAY_NORMAL] = n0 if k == 0 else n1
			arr[Mesh.ARRAY_TEX_UV] = uv0 if k == 0 else uv1
			arr[Mesh.ARRAY_TANGENT] = t0 if k == 0 else t1
			arr[Mesh.ARRAY_INDEX] = PackedInt32Array(range(vk.size()))   # indexed like the imported landing (MapBatch merge)
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(m.get_surface_count() - 1, trim if k == 0 else neon)
		return m


static func sweep(start: Vector2, heading_deg: float, segs: Array, cap_start = null, cap_end = null, bars := [1, -1]) -> ArrayMesh:
	## bridgekit.sweep(): the bridge along one path (centre CENTRE); cap_* = null (flat end) or [rim centre, radius] (kit frame).
	var sp := sample_path(start, heading_deg, segs)
	var pts: Array = sp["pts"]
	var L: float = sp["L"]
	var T := L / maxf(1.0, roundf(L / TILE)) if L > TILE * 0.5 else TILE
	var M := _Mesh.new()
	var last := pts.size() - 1
	var frame := func(i: int, lat: float, z: float) -> Array:
		var p: Array = pts[i]
		var t := Vector2(p[2], p[3])
		var nv := Vector2(-t.y, t.x)
		var base := Vector2(p[0], p[1]) + nv * lat
		var sh := 0.0
		if i == 0:
			sh = _cap_shift(base, t, cap_start)
		elif i == last:
			sh = -_cap_shift(base, -t, cap_end)
		var q := base - t * sh
		return [Vector3(q.x, q.y, z), float(p[4]) - sh]
	var uf := func(s: float) -> float: return s / T + PHASE
	for st in strips():
		var prof: Array = st[0]
		var wo: Vector2 = st[1]
		for i in range(pts.size() - 1):
			var nv := Vector2(-float(pts[i][3]), float(pts[i][2]))
			var want := Vector3(nv.x * wo.x, nv.y * wo.x, wo.y)
			for j in range(prof.size() - 1):
				var a: Vector3 = prof[j]
				var b: Vector3 = prof[j + 1]
				var A0: Array = frame.call(i, a.x, a.y)
				var A1: Array = frame.call(i + 1, a.x, a.y)
				var B0: Array = frame.call(i, b.x, b.y)
				var B1: Array = frame.call(i + 1, b.x, b.y)
				M.quad(A0[0], A1[0], B1[0], B0[0], Vector2(uf.call(A0[1]), a.z), Vector2(uf.call(A1[1]), a.z),
						Vector2(uf.call(B1[1]), b.z), Vector2(uf.call(B0[1]), b.z), 0, want)
	# brass bars (4-sided tubes), 0.05 m short of a capped end's rim
	for side in ([] if ArenaA.has("road") else bars):  # (ARENA A: the section has its own ledges, no bars)
		for bz in BAR_Z:
			for i in range(pts.size() - 1):
				for k in range(BAR_SIDES):
					var a0 := TAU * (k + 0.5) / BAR_SIDES
					var a1 := TAU * (k + 1.5) / BAR_SIDES
					var ring := []
					var nv := Vector2()
					for ii in [i, i + 1]:
						var p: Array = pts[ii]
						var t := Vector2(p[2], p[3])
						nv = Vector2(-t.y, t.x)
						var cut := 0.0
						var bb: Vector2 = Vector2(p[0], p[1]) + nv * BAR_Y * side
						if ii == 0 and cap_start != null:      # (0.05 m short of a rim; to a flat cut)
							cut = _cap_shift(bb, t, cap_start) - (0.0 if cap_start is Dictionary else 0.05)
						if ii == last and cap_end != null:
							cut = -(_cap_shift(bb, -t, cap_end) - (0.0 if cap_end is Dictionary else 0.05))
						for an in [a0, a1]:
							var lat: float = side * BAR_Y + side * cos(an) * BAR_R
							var q := Vector2(p[0], p[1]) + nv * lat - t * cut
							ring.append([Vector3(q.x, q.y, bz + sin(an) * BAR_R), float(p[4]) / T + PHASE])
					var am := (a0 + a1) / 2.0
					var want := Vector3(nv.x * side * cos(am), nv.y * side * cos(am), sin(am))
					M.quad(ring[0][0], ring[2][0], ring[3][0], ring[1][0], Vector2(ring[0][1], V_BRASS), Vector2(ring[2][1], V_BRASS),
							Vector2(ring[2][1], V_BRASS + 0.004), Vector2(ring[0][1], V_BRASS + 0.004), 0, want)
	# neon: dashes on the painted slots, windows on both side plates (the live light material)
	var at := func(s: float) -> Array:
		for i in range(pts.size() - 1):
			if float(pts[i][4]) <= s and s <= float(pts[i + 1][4]):
				var f := (s - float(pts[i][4])) / maxf(float(pts[i + 1][4]) - float(pts[i][4]), 1e-9)
				var tv := Vector2(lerpf(pts[i][2], pts[i + 1][2], f), lerpf(pts[i][3], pts[i + 1][3], f)).normalized()
				return [Vector2(lerpf(pts[i][0], pts[i + 1][0], f), lerpf(pts[i][1], pts[i + 1][1], f)), tv]
		return [Vector2(pts[last][0], pts[last][1]), Vector2(pts[last][2], pts[last][3])]
	var margin := 0.05
	var s_lo: float = frame.call(0, 0.0, 0.0)[1] + margin       # the deck centre line between its cut ends (a rim cut may start it
	var s_hi: float = frame.call(last, 0.0, 0.0)[1] - margin    # ahead of the path's start on an old map's short pier)
	for k in range(-2, int(L / T) + 2):
		if CENTRE == "dash":
			for fr in DASH["fracs"]:
				var sc: float = (k + fr - PHASE) * T
				var d0 := maxf(sc - DASH["len"] / 2.0, s_lo)
				var d1 := minf(sc + DASH["len"] / 2.0, s_hi)
				if d1 - d0 < 0.08:
					continue
				var q := []
				for ss in [d0, d1]:
					var r: Array = at.call(ss)
					var nv := Vector2(-(r[1] as Vector2).y, (r[1] as Vector2).x)
					var row := []
					for l in [-DASH["w"] / 2.0, DASH["w"] / 2.0]:
						var p: Vector2 = (r[0] as Vector2) + nv * l
						row.append(Vector3(p.x, p.y, DASH["z"]))
					q.append(row)
				M.quad(q[0][0], q[1][0], q[1][1], q[0][1], Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), 1, Vector3(0, 0, 1))
		var sw: float = (k + WIN["frac"] - PHASE) * T
		var w_lo := s_lo + (0.4 if cap_start is Array else 0.0)   # (on a rim cut the side plates end 0.34 m behind the centre)
		var w_hi := s_hi - (0.4 if cap_end is Array else 0.0)
		if sw - WIN["len"] / 2.0 < w_lo or sw + WIN["len"] / 2.0 > w_hi:
			continue
		for side in bars:
			for j in range(4):
				var s0: float = sw - WIN["len"] / 2.0 + WIN["len"] * j / 4.0
				var s1: float = sw - WIN["len"] / 2.0 + WIN["len"] * (j + 1) / 4.0
				var c := []
				for ss in [s0, s1]:
					var r: Array = at.call(ss)
					var nv := Vector2(-(r[1] as Vector2).y, (r[1] as Vector2).x)
					var p: Vector2 = (r[0] as Vector2) + nv * side * (2.172 if ArenaA.has("road") else WIN["y"])
					c.append([Vector3(p.x, p.y, WIN["z0"]), Vector3(p.x, p.y, WIN["z1"])])
				var rm: Array = at.call((s0 + s1) / 2.0)
				var tm: Vector2 = rm[1]
				M.quad(c[0][0], c[1][0], c[1][1], c[0][1], Vector2(j / 4.0, 0), Vector2((j + 1) / 4.0, 0), Vector2((j + 1) / 4.0, 1),
						Vector2(j / 4.0, 1), 1, Vector3(-tm.y * side, tm.x * side, 0))
	return M.mesh(trim_mat(), neon_mat())


static func trim_mat() -> Material:
	if ArenaA.has("road"):                              # ARENA A (debug only)
		return ArenaA.road_mat()
	## The trim material of the designer's landing GLB (BRIDGEKIT_trim on the shared 512 px trim): one material for every kit piece.
	if _trim == null:
		var probe: Node3D = (load(LANDING["L"]) as PackedScene).instantiate()
		for mi in probe.find_children("*", "MeshInstance3D", true, false):
			_trim = (mi as MeshInstance3D).mesh.surface_get_material(0)
			break
		probe.free()
	return _trim


static func neon_mat() -> StandardMaterial3D:
	## The kit's live neon (dashes, windows): an OS_Light slot, coloured by MapBuilder.set_lights like the r8 decks' strip.
	if _neon == null:
		_neon = StandardMaterial3D.new()
		_neon.resource_name = "OS_Light_bk"
		_neon.albedo_color = Color(0.12, 0.14, 0.16)
	return _neon


static func _root(name: String) -> Node3D:
	if _end_scene == null:
		_end_scene = load(END_SCENE)
	var root: Node3D = _end_scene.instantiate()
	root.set_meta("bridge_kit", name)
	return root


static func _art(root: Node3D, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Art"
	mi.mesh = mesh
	root.add_child(mi)


static func rim_r() -> float:
	if ArenaA.has("road") and not "--aa-oldcut" in OS.get_cmdline_user_args():
		return 7.30                                      # ARENA A (debug only): the new deck is flat to 7.28, then a 0.21 m bevel
	return R_CAP * Rules.R / KIT_PLATFORM_R          # the rim circle at the game's platform scale


static func end_piece(exit: Vector3, dir: Vector3, length: float, centre: Vector3) -> Node3D:
	## A bridge's platform end: from the rim point `exit` (y 0) along `dir`, `length` m of bridge (the pier's length, 0 = only the
	## rim cut) to a flat end where the decks start; the start cut on the rim of the platform round `centre` (any lean).
	var root := _root("end")
	root.position = Vector3(exit.x, 0.0, exit.z)
	root.rotation.y = Rules.heading(dir)
	var c := root.transform.affine_inverse() * Vector3(centre.x, 0.0, centre.z)   # Godot local -> kit (x, -z)
	_art(root, sweep(Vector2.ZERO, 0.0, [["line", maxf(length, 0.0)]], [Vector2(c.x, -c.z), rim_r()], null))
	return root


static func supports(piece: String) -> bool:
	return CURVES.has(piece) or SBENDS.has(piece) or LANDED.has(piece)


static func junction_piece(piece: String, pos: Vector3, yaw_deg: float, decks := []) -> Node3D:
	## The junction `piece` in the bridge kit, placed like the old piece (origin, yaw); null when the kit has no fit.
	## decks = [[port point, direction away from the piece], ...] of the map's bridges at this junction (baked geometry): each
	## flat end is cut square to its own deck (the baked decks meet some ports a few degrees off the port's heading).
	var segs := []
	if CURVES.has(piece):
		segs = [["arc", CURVES[piece][0], CURVES[piece][1]]]
	elif SBENDS.has(piece):                          # two opposite arcs, no straight: tan(th / 2) = dy / dx
		var dx: float = SBENDS[piece][0]
		var dy: float = SBENDS[piece][1]
		var th := 2.0 * atan(absf(dy) / dx)
		var r := dx / (2.0 * sin(th))
		var deg := rad_to_deg(th) * signf(dy)
		segs = [["arc", r, deg], ["arc", r, -deg]]
	var root := _root(piece)
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	var cuts := []                                   # the decks in the kit frame: {"p", "n"}
	var inv := root.transform.affine_inverse()
	for dk in decks:
		var lp: Vector3 = inv * (dk[0] as Vector3)
		var ld: Vector3 = inv.basis * (dk[1] as Vector3)
		cuts.append({"p": Vector2(lp.x, -lp.z), "n": Vector2(ld.x, -ld.z).normalized()})
	if not segs.is_empty():
		var tip: Array = sample_path(Vector2.ZERO, 0.0, segs)["pts"][-1]
		var end := Vector2(tip[0], tip[1])
		_art(root, sweep(Vector2.ZERO, 0.0, segs, _cut_at(cuts, Vector2.ZERO), _cut_at(cuts, end)))
		return root
	if not LANDED.has(piece):
		root.free()
		return null
	var ports: Array = LANDED[piece]
	var want := ports.map(func(p): return fposmod(float(p[0]), 360.0))
	for kind in ["L", "T"]:
		var open: Array = LANDING_OPEN[kind]
		if open.size() != want.size():
			continue
		for rot in [0.0, 90.0, 180.0, 270.0]:
			var got := open.map(func(a): return fposmod(float(a) + rot, 360.0))
			if want.all(func(a): return got.any(func(b): return absf(a - b) < 0.5)):
				_add_landing(root, kind, rot)
				var arms := []                       # the flat-ended arms, landing side -> the piece's port (one mesh)
				for p in ports:
					var arm := float(p[1]) - HALF_W
					if arm > 0.005:
						var a := deg_to_rad(float(p[0]))
						var u := Vector2(cos(a), sin(a))
						arms.append(sweep(u * HALF_W, float(p[0]), [["line", arm]], null, _cut_at(cuts, u * float(p[1]))))
				if not arms.is_empty():
					_art(root, _merge(arms))
				return root
	root.free()
	return null


static func _merge(meshes: Array) -> ArrayMesh:
	## One mesh, one surface per material, from several kit meshes (every surface: vertex / normal / uv, unindexed).
	var by := {}
	var order := []
	for m in meshes:
		for si in range((m as ArrayMesh).get_surface_count()):
			var mat: Material = (m as ArrayMesh).surface_get_material(si)
			var a := (m as ArrayMesh).surface_get_arrays(si)
			if not by.has(mat):
				by[mat] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedFloat32Array()]
				order.append(mat)
			var acc: Array = by[mat]
			var pv: PackedVector3Array = acc[0]
			var pn: PackedVector3Array = acc[1]
			var pu: PackedVector2Array = acc[2]
			var pt: PackedFloat32Array = acc[3]
			pv.append_array(a[Mesh.ARRAY_VERTEX])
			pn.append_array(a[Mesh.ARRAY_NORMAL])
			pu.append_array(a[Mesh.ARRAY_TEX_UV])
			pt.append_array(a[Mesh.ARRAY_TANGENT])
			by[mat] = [pv, pn, pu, pt]
	var out := ArrayMesh.new()
	for mat in order:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = by[mat][0]
		arr[Mesh.ARRAY_NORMAL] = by[mat][1]
		arr[Mesh.ARRAY_TEX_UV] = by[mat][2]
		arr[Mesh.ARRAY_TANGENT] = by[mat][3]
		arr[Mesh.ARRAY_INDEX] = PackedInt32Array(range((by[mat][0] as PackedVector3Array).size()))
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


static func _cut_at(cuts: Array, port: Vector2):
	## The deck cut at this port (within 0.3 m), or null (a flat end square to the piece's own port).
	for c in cuts:
		if ((c as Dictionary)["p"] as Vector2).distance_to(port) < 0.3:
			return c
	return null


static func _add_landing(root: Node3D, kind: String, rot_deg: float) -> void:
	## The designer's landing GLB (exported centred on its vertex centroid): its deck square re-centred on the junction centre,
	## turned by rot_deg (kit CCW = Godot rotation.y).
	if not _landing_cache.has(kind):
		var ps: PackedScene = load(LANDING[kind])
		var probe: Node3D = ps.instantiate()
		var lo := Vector3(INF, 0, INF)
		var hi := Vector3(-INF, 0, -INF)
		for mi in probe.find_children("*", "MeshInstance3D", true, false):
			var xf := (mi as MeshInstance3D).transform
			for s in range((mi as MeshInstance3D).mesh.get_surface_count()):
				for v in (mi as MeshInstance3D).mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var g: Vector3 = xf * v
					if absf(g.y) < 0.001:            # the deck square (rails sit 3 mm up, walls and bars below)
						lo = Vector3(minf(lo.x, g.x), 0, minf(lo.z, g.z))
						hi = Vector3(maxf(hi.x, g.x), 0, maxf(hi.z, g.z))
		probe.free()
		_landing_cache[kind] = [ps, (lo + hi) * 0.5]
	var inst: Node3D = (_landing_cache[kind][0] as PackedScene).instantiate()
	var holder := Node3D.new()
	holder.name = "Landing" + kind
	holder.rotation.y = deg_to_rad(rot_deg)
	inst.position = -(_landing_cache[kind][1] as Vector3)
	holder.add_child(inst)
	root.add_child(holder)
