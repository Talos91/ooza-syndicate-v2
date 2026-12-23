class_name ArenaA
## ARENA A "Blackglass Well", batch 1 geometry in the real game (2026-12-24, debug only: nothing changes without --arena-a).
## Platform, road section and rock kit of the artist's grey step 1. Platforms go through Slots3 / slot_platform (owner rim + light
## blocks live), roads through BridgeKit.sweep / BridgeRoute with the new cross-section, rocks replace the pit walls (bed kept).
##   --aa-only=platform,road,rock   only some of the parts (cost split)

const DIR := "res://assets/arena_a/"
const BASE_Y := -17.0                    # rock feet: under the dry lake (-15.9) and the bed
static var on := "--arena-a" in OS.get_cmdline_user_args()
static var _parts := _read_parts()
static var _road: StandardMaterial3D
static var _deck: StandardMaterial3D
static var _goo: StandardMaterial3D


static func _read_parts() -> PackedStringArray:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--aa-only="):
			return a.substr(10).split(",")
	return ["platform", "road", "rock"]


static func has(part: String) -> bool:
	return on and part in _parts


static func grey(v: float, name: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = Color(v, v, v)
	m.roughness = 0.85
	return m


static func platform() -> Node3D:
	## The new platform, modelled at 7.60 m; slot_platform scales kit3 art by Rules.R / 7.66, so it is wrapped to cancel that.
	if _deck == null:
		_deck = grey(0.12, "PLATFORM_ATLAS_A")
		_goo = grey(0.5, "VAT_Goo_A")
	var root := Node3D.new()
	var art: Node3D = (load(DIR + "platform.glb") as PackedScene).instantiate()
	art.scale = Vector3.ONE * (Slots3.KIT3_PLATFORM_R / 7.6)
	root.add_child(art)
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for s in range(mesh.get_surface_count()):
			mesh.surface_set_material(s, _goo if String(mi.name).contains("vat_goo") else _deck)
	return root


static func road_mat() -> StandardMaterial3D:
	if _road == null:
		_road = grey(0.15, "ARENA_A_road")
	return _road


static func road_strips() -> Array:
	## The span's constant section (bridge-span-v2.glb, V = its own pixel rows / 2048): [points [lateral, up, v], outward]
	var v := func(px: float) -> float: return 1.0 - px / 2048.0
	var deck := []
	for p in [[-2.244, -0.02, 469], [-2.224, 0, 476], [-1.68, 0, 665], [-1.12, 0, 859], [-0.56, 0, 1054], [0, 0, 1248], [0.56, 0, 1442],
			[1.12, 0, 1637], [1.68, 0, 1831], [2.224, 0, 2020], [2.244, -0.02, 2027]]:
		deck.append(Vector3(p[0], p[1], v.call(p[2])))
	var out := [[deck, Vector2(0, 1)]]
	for side in [1.0, -1.0]:
		var pl := []
		for p in [[2.244, -0.02, 443], [2.244, -0.235, 368], [2.162, -0.35, 329], [2.162, -0.945, 122], [2.244, -1.039, 89], [2.244, -1.12, 61], [2.108, -1.25, 16]]:
			pl.append(Vector3(p[0] * side, p[1], v.call(p[2])))
		out.append([pl, Vector2(side, 0)])
	out.append([[Vector3(2.108, -1.25, v.call(25)), Vector3(-2.108, -1.25, v.call(380))], Vector2(0, -1)])
	return out


# ------------------------------------------------------------------ rocks
static func _decks(sim: Sim) -> Array:
	## [[Vector2, radius], ...]: every platform, every road sampled each metre, a turning relay's whole circle
	var out := []
	for n in sim.nodes:
		out.append([Vector2(n["pos"].x, n["pos"].z), Rules.R])
	for i in range(sim.edges.size()):
		var g: Dictionary = sim.edges[i]["geo"]
		if g.has("route"):
			var L := BridgeRoute.length(g)
			for k in range(int(L) + 1):
				var o := BridgeRoute.xf(g, minf(k, L)).origin
				out.append([Vector2(o.x, o.z), 2.3])
		elif g.has("A"):
			var a := Vector2(g["A"][0], g["A"][1])
			var b := Vector2(g["B"][0], g["B"][1])
			var c := maxi(1, int(a.distance_to(b)))
			for k in range(c + 1):
				out.append([a.lerp(b, float(k) / c), 2.3])
			for n in sim.nodes:                       # the rotation relay's decks sweep a circle round it
				if str(n["relay"]) == "rotation":
					var p := Vector2(n["pos"].x, n["pos"].z)
					if minf(p.distance_to(a), p.distance_to(b)) < Rules.R + 1.0:
						out.append([p, maxf(p.distance_to(a), p.distance_to(b)) + 0.5])
	return out


static func _gap(p: Vector2, decks: Array) -> float:
	var d := 1e9
	for e in decks:
		d = minf(d, p.distance_to(e[0]) - float(e[1]))
	return d


static func place(pit: Node3D, sim: Sim) -> void:
	## Rule-based ring round the lake: the nearer a deck, the lower the piece; deterministic per map. The pit's painted walls go.
	var kit: Node = (load(DIR + "rock-kit.glb") as PackedScene).instantiate()
	var mesh := {}
	for mi in kit.find_children("*", "MeshInstance3D", true, false):
		mesh[String(mi.name).substr(0, 2)] = (mi as MeshInstance3D).mesh
	kit.free()
	for mi in pit.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if nm.contains("wall"):
			mi.free()
		elif nm.contains("pool"):
			var c: Vector3 = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb().get_center()
			if not pit.call("inside", c):
				(pit.get("pools") as Dictionary).erase(mi)
				mi.free()
	var decks := _decks(sim)
	var eye := Vector3(0, 52.972, 53.372)               # the play camera (occlusion test only)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	var cands := []
	var step := 2.5
	for ix in range(-48, 49):
		for iz in range(-30, 15):
			var p := Vector2(ix * step + rng.randf_range(-1, 1), iz * step + rng.randf_range(-1, 1))
			if absf(p.x) > 62.0 + (24.0 - p.y) * 0.5 or p.y > 35.0:
				continue
			var gp := _gap(p, decks)
			var rr := rng.randf()
			if gp < PaintedTrial.knob("--aa-gap=", 40.0):
				cands.append([gp, p, rr])
	cands.sort_custom(func(a, b): return a[0] > b[0])
	# piece: [mesh key, half width, half depth, height, least gap from a deck's edge to the piece's centre]
	var kinds := [["R1", 15.0, 4.5, 42.0, 26.0], ["R2", 7.0, 5.0, 34.0, 19.0], ["R4", 2.5, 2.5, 26.0, 17.0], ["R3", 6.0, 5.0, 22.0, 13.0],
			["R5", 8.0, 4.5, 14.0, 9.0], ["R6", 5.0, 4.0, 5.0, 5.0]]
	var put := {}
	var taken := []
	var tris := 0
	for c in cands:
		var gap: float = c[0]
		var p: Vector2 = c[1]
		for kd in kinds:
			if gap < float(kd[4]) or not mesh.has(kd[0]):
				continue
			if kd[0] == "R6" and (gap > 11.0 or c[2] > 0.45):
				continue
			if kd[0] == "R4" and c[2] > 0.04:
				continue
			if kd[0] == "R1" and p.y > -38.0 and absf(p.x) < 60.0:
				continue                                  # curtains only at the back and the far sides
			var r := (float(kd[1]) + float(kd[2])) * 0.5
			var free := true
			for t in taken:
				if p.distance_to(t[0]) < (r + float(t[1])) * PaintedTrial.knob("--aa-space=", 0.8):
					free = false
					break
			if not free:
				continue
			# sideways to the lake's centre line, with a turn of its own; the curtains stand along the edge
			var yaw: float = (0.0 if p.y < -38.0 else PI * 0.5) + (c[2] - 0.5) * 0.5 if kd[0] == "R1" else float(int(c[2] * 97.0) % 12) * PI / 6.0
			var sink := -float(int(c[2] * 31.0) % 4) * 0.8
			if kd[0] in ["R1", "R2"] and p.y > -30.0:
				sink -= 6.0                               # the side walls lower than the back wall
			var base := BASE_Y + sink
			if p.y > 8.0:
				base = minf(base, -3.0 - float(kd[3]) - float(int(c[2] * 13.0) % 4))   # in front: always under the decks
			var top := base + float(kd[3])
			if _covers(p, r, top, eye, decks):
				continue
			taken.append([p, r])
			if not put.has(kd[0]):
				put[kd[0]] = []
			(put[kd[0]] as Array).append(Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, base, p.y)))
			tris += (mesh[kd[0]] as Mesh).surface_get_array_index_len(0) / 3
			break
	var mat := grey(0.085, "ARENA_A_rock")
	var said := ""
	for k in put:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh[k]
		mm.instance_count = (put[k] as Array).size()
		for i in range(mm.instance_count):
			mm.set_instance_transform(i, put[k][i])
		var node := MultiMeshInstance3D.new()
		node.name = "ArenaRock_" + str(k)
		node.multimesh = mm
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pit.get_parent().add_child(node)
		said += " %s x%d" % [k, mm.instance_count]
	print("PTROCK %s: %d pieces, %d tris%s" % [pit.get("code"), taken.size(), tris, said])
	_check(put, mesh, decks)


static func _covers(p: Vector2, r: float, top: float, eye: Vector3, decks: Array) -> bool:
	## Does the part of the rock above the decks stand between the camera and a deck (or the 9 m of machine on it)?
	var y := 0.0
	while y < top:
		for o in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, -r)]:
			var q := Vector3(p.x + o.x, y, p.y + o.y)
			var d := (q - eye)
			for h in [0.0, 5.0, 9.0]:
				if h > y or d.y >= -0.01:
					continue
				var hit: Vector3 = eye + d * ((h - eye.y) / d.y)
				if _gap(Vector2(hit.x, hit.z), decks) < 1.0:
					return true
		y += 3.0
	return false


static func _check(put: Dictionary, mesh: Dictionary, decks: Array) -> void:
	## Every placed vertex against every deck: how near (sideways) rock higher than -2.5 m comes, and rock right under a deck.
	var near := 1e9
	var under := 0
	for k in put:
		var vs: PackedVector3Array = (mesh[k] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for x in put[k]:
			for v in vs:
				var w: Vector3 = x * v
				if w.y > -2.5:
					near = minf(near, _gap(Vector2(w.x, w.z), decks))
				elif w.y > -3.7 and _gap(Vector2(w.x, w.z), decks) < 0.0:
					under += 1
	print("PTROCKCHECK nearest rock above -2.5 m to a deck edge %.2f m; rock corners inside a platform's body %d" % [near, under])
