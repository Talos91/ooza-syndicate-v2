class_name ArenaA
## ARENA A "Blackglass Well", batch 1 geometry in the real game (2026-12-24; the default since 0.32.0, --old-look = without).
## Platform, road section and rock kit of the artist's grey step 1. Platforms go through Slots3 / slot_platform (owner rim + light
## blocks live), roads through BridgeKit.sweep / BridgeRoute with the new cross-section, rocks replace the pit walls (bed kept).
##   --aa-only=platform,road,rock   only some of the parts (cost split)

const DIR := "res://assets/arena_a/"
const APRON_Y := -17.4                   # pit m, just under the bed's lowest point (_apron)
const BASE_Y := -17.0                    # rock feet: under the dry lake (-15.9) and the bed
# THE NEW LOOK IS THE GAME SINCE 0.32.0: arena + cartoon rock + calm goo + repainted machines and units + low machines + hovering platforms with
# PLAIN goo currents. View only. --old-look = the 0.31.21 look (its art files are kept); the older switches still turn on one part each. Repaint and LowStructures read this one.
# (a function, not a variable: the classes start up in any order)
static func all() -> bool:
	return not "--old-look" in OS.get_cmdline_user_args()


static var on := all() or "--arena-a" in OS.get_cmdline_user_args()
static var _road: StandardMaterial3D
static var _deck: StandardMaterial3D
static var _goo: StandardMaterial3D
static var toon := all() or "--aa-toon" in OS.get_cmdline_user_args()    # the artist's cartoon rock and platform sheets (tools/arena_a/shrink_toon.py)
static var _parts := _read_parts()
static var paint := not "--aa-grey" in OS.get_cmdline_user_args()   # the artist's step 2 paint (--aa-grey = step 1 grey)


# HOW LIVELY THE GOO IS. The one place to change it: GOO is the look in use (--aa-calm=current|soft|softer tries another).
# line = how much of the brightness above the middle olive stays (lines and patches), thin = how much of their width goes, halo = soft light round them, deep = lines of the lower layer,
# speed = drift, sprites = bubbles and glints (26 = all), strength / sparkle = how visible they are, pool = goo light round the platform feet
const GOO := "soft"
const GOO_LOOKS := {
	"current": {"line": 1.0, "thin": -1.0, "halo": 0.85, "deep": 0.10, "speed": 1.0, "sprites": 26, "strength": 1.0, "sparkle": 1.0, "pool": 1.0},
	"soft": {"line": 0.55, "thin": 0.16, "halo": 0.70, "deep": 0.07, "speed": 0.6, "sprites": 16, "strength": 0.8, "sparkle": 0.6, "pool": 0.9},
	"broad": {"line": 0.55, "thin": 0.18, "halo": 0.62, "deep": 0.03, "speed": 0.5, "sprites": 12, "strength": 0.8, "sparkle": 0.5, "pool": 0.85, "tile": 52.0, "goo": 0.72},   # SOFT, one step to the target: fewer, wider bands, darker
	"crisp": {"line": 0.75, "thin": -1.0, "halo": 0.28, "deep": 0.12, "speed": 0.5, "sprites": 12, "strength": 0.8, "sparkle": 0.5, "pool": 0.7, "tile": 48.0, "goo": 0.80, "body": 1.5, "black": 0.20},   # BROAD with thin, crisp light lines on a blacker base
	"softer": {"line": 0.25, "thin": 0.24, "halo": 0.55, "deep": 0.04, "speed": 0.4, "sprites": 10, "strength": 0.65, "sparkle": 0.35, "pool": 0.8},
}


static func goo(key: String) -> float:
	var look := "crisp" if toon else GOO
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--aa-calm=") and GOO_LOOKS.has(a.substr(10)):
			look = a.substr(10)
	return PaintedTrial.knob("--aa-%s=" % key, float(GOO_LOOKS[look].get(key, {"tile": 34.0, "goo": 1.0, "body": 1.5}.get(key, 0.0))))


static func _goo_clock(m: ShaderMaterial) -> void:
	m.set_shader_parameter("speed", goo("speed"))
	m.set_shader_parameter("clock", PaintedTrial.knob("--aa-clock=", -1.0))


static func _read_parts() -> PackedStringArray:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--aa-only="):
			return a.substr(10).split(",")
	return ["platform", "road", "rock"] + (["relay", "roots", "shelves"] if toon or "--aa-b2" in OS.get_cmdline_user_args() else [])


static func switch_to(v: bool) -> void:
	## LAB BUILD: today / the whole new look; the match must restart after it (LabArena). Forgets what the other look cached.
	if v == on:
		return
	on = v
	toon = v
	_parts = _read_parts()
	Repaint.which = "vat,unit" if v else ""
	LowStructures.on = v
	Hover.on = v
	Slots3._kit3_points.clear()                      # muzzles and emitters are measured on the machine
	load("res://scripts/bridge_kit.gd").set("_strips", [])
	Look._deck_done = false
	_road = null
	_deck = null
	_relay = {}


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
		if paint:
			_deck.albedo_color = Color(0.95, 0.96, 1.08 - 0.13 * PaintedTrial.knob("--aa-deckgrey=", 0.5 if toon else 0.0)) * PaintedTrial.knob("--aa-plat=", 1.55 if toon else PaintedTrial.knob("--aa-deck=", 0.95))
			_deck.albedo_texture = load(DIR + ("platform-colour-c.png" if toon else "platform-colour-s.png"))
			_deck.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			_deck.roughness = PaintedTrial.knob("--aa-rough=", 0.75)
			_deck.metallic = PaintedTrial.knob("--aa-metal=", 0.6)
		_goo = grey(0.5, "VAT_Goo_A")
	var root := Node3D.new()
	var art: Node3D = (load(DIR + "platform-v2.glb") as PackedScene).instantiate()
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
		if paint:
			_road.albedo_color = _steel(ROAD_TOON) if toon else Color(0.95, 0.96, 1.08) * PaintedTrial.knob("--aa-deck=", 0.95)
			_road.albedo_texture = load(DIR + ("road-colour-c.png" if toon else "road-colour-s.png"))
			_road.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			_road.roughness = PaintedTrial.knob("--aa-roadrough=", 0.72)   # the mask's blue, averaged: no visible difference, one texture less
			_road.metallic = PaintedTrial.knob("--aa-metal=", 0.6)
			_road.emission_enabled = true                      # the goo's light on the lower side of a span
			_road.emission_texture = _road_glow()
			_road.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			_road.emission = Color("#8A9630")
			_road.emission_energy_multiplier = ROAD_GLOW
	return _road


const ROAD_GLOW := 0.9
const ROAD_TOON := 1.08                  # the platforms have 1.55: a road stays a little darker than the platform it leaves


static func _steel(k: float) -> Color:
	## The cartoon steel's tint (the platforms' own) at brightness k.
	return Color(0.95, 0.96, 1.08 - 0.13 * PaintedTrial.knob("--aa-deckgrey=", 0.5)) * PaintedTrial.knob("--aa-road=", ROAD_TOON) / ROAD_TOON * k


static func _road_glow() -> Texture2D:
	## Grey, 4 x 256: light only on the pixel rows of the span's lower side (road_strips: 150 px and less from the foot).
	var im := Image.create(4, 256, false, Image.FORMAT_L8)
	for r in range(256):
		var v := pow(clampf((150.0 - (2048.0 - (r + 0.5) * 8.0)) / 110.0, 0.0, 1.0), 1.5)
		for x in range(4):
			im.set_pixel(x, r, Color(v, v, v))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


class Tick extends Node:
	## The spans' goo light fades with the lake, like the platforms' (arena_glow.gdshader `near`).
	var pit: Node3D
	var t := 0.0

	func _process(dt: float) -> void:
		t -= dt
		if t > 0.0 or pit == null or ArenaA._road == null or not ArenaA.paint:
			return
		t = 0.5
		var lake: Node3D = pit.get("lake")
		if lake != null:
			if OS.get_cmdline_user_args().has("--aa-holes"):       # hole test: no goo, everything behind the rock magenta
				lake.visible = false
				if pit.get_node_or_null("HoleShell") == null:
					var sh := MeshInstance3D.new()
					sh.name = "HoleShell"
					sh.mesh = SphereMesh.new()
					(sh.mesh as SphereMesh).radius = 260.0
					(sh.mesh as SphereMesh).height = 520.0
					var mm := StandardMaterial3D.new()
					mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mm.cull_mode = BaseMaterial3D.CULL_DISABLED
					mm.disable_fog = true
					mm.albedo_color = Color(1, 0, 1)
					sh.material_override = mm
					pit.add_child(sh)
			var z := (lake.global_position.y - pit.global_position.y) / float(pit.get("map_scale"))
			(pit.get("goo") as ShaderMaterial).set_shader_parameter("gain", ArenaA.goo("goo") * lerpf(0.75, 1.0, smoothstep(-13.0, -4.0, z)))   # dull last pools
			ArenaA._road.emission_energy_multiplier = ROAD_GLOW * clampf(1.0 - (float((pit.get("drain") as Dictionary).get("full_z", -2.9)) - z) / 14.0, 0.12, 1.0)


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
		if str(n["relay"]) != "":                     # and the relay's button: a tap target like the platform
			var pl := RelayView.place(sim, n["id"])
			var pad: Vector3 = n["pos"] + (pl["dir"] as Vector3) * float(pl["dist"])
			out.append([Vector2(pad.x, pad.z), Rules.RELAY_PAD_R])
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
	var kit: Node = (load(DIR + ("rock-kit-edges.glb" if toon else "rock-kit-painted.glb")) as PackedScene).instantiate()
	var mesh := {}
	for mi in kit.find_children("*", "MeshInstance3D", true, false):
		mesh[String(mi.name).substr(0, 2)] = (mi as MeshInstance3D).mesh
	kit.free()
	for mi in pit.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if nm.contains("wall"):
			mi.free()
		elif paint and nm.contains("pool"):
			(pit.get("pools") as Dictionary).erase(mi)
			mi.free()
		elif paint and nm.contains("FLOOR"):
			_bed(pit, mi, sim)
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
			if gp < PaintedTrial.knob("--aa-gap=", 44.0):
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
			var yaw: float = (0.0 if p.y < -38.0 else PI * 0.5) + (c[2] - 0.5) * 0.5 if kd[0] == "R1" else fposmod(c[2] * 977.0, TAU)
			var sink := -float(int(c[2] * 31.0) % 4) * 0.8
			if kd[0] in ["R1", "R2"] and p.y > -30.0:
				sink -= 6.0                               # the side walls lower than the back wall
			var base := BASE_Y + sink
			if p.y > 8.0:
				# in front: under the decks, except well clear of them (the front corners), where a few rise to frame the picture
				base = minf(base, (2.5 if gap > 12.0 else -3.0) - float(kd[3]) - float(int(c[2] * 13.0) % 4))
			var top := base + float(kd[3])
			if _covers(p, r, top, eye, decks):
				continue
			taken.append([p, r])
			if not put.has(kd[0]):
				put[kd[0]] = []
			(put[kd[0]] as Array).append(Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, base, p.y)))
			tris += (mesh[kd[0]] as Mesh).surface_get_array_index_len(0) / 3
			break
	var mat := _rock_mat(pit)
	var said := ""
	var drop: float = pit.call("floor_drop")
	var goo_y: float = pit.call("full_y")
	for k in put:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _longer(mesh[k], drop) if drop > 0.1 and paint else mesh[k]
		mm.instance_count = (put[k] as Array).size()
		for i in range(mm.instance_count):
			var x: Transform3D = put[k][i]
			if x.origin.y + (mesh[k] as Mesh).get_aabb().end.y < goo_y - 0.5:      # under the full lake: it stands on the floor and goes down with it
				x.origin.y -= drop
			mm.set_instance_transform(i, x)
		var node := MultiMeshInstance3D.new()
		node.name = "ArenaRock_" + str(k)
		node.multimesh = mm
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pit.get_parent().add_child(node)
		said += " %s x%d" % [k, mm.instance_count]
	_goo_live(pit, decks, sim)
	if paint:
		_glow_live(pit, sim)
		_drop_unused(pit)
	print("PTROCK %s: %d pieces, %d tris%s" % [pit.get("code"), taken.size(), tris, said])
	_check(put, mesh, decks)
	_batch2(pit, decks, mat)
	if toon:
		pit.get_tree().process_frame.connect(func(): ArenaA.buttons(pit.get_tree().root), CONNECT_ONE_SHOT)


# ------------------------------------------------------------------ batch 2 (--aa-b2 until it is painted): roots, bed shelves, moving bridges
static func _batch2(pit: Node3D, decks: Array, rock: Material) -> void:
	## Where every piece lies is baked per map by tools/arena_a/place_b2.py (it looks at the real rock, the decks and the camera).
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pt-dump="):
			var o := []
			for d in decks:
				o.append([d[0].x, d[0].y, d[1]])
			FileAccess.open(a.substr(10) + "/decks.json", FileAccess.WRITE).store_string(JSON.stringify(o))
	if not (has("roots") or has("shelves")) or not paint:
		return
	var here: Dictionary = _places().get(str(pit.get("code")), {})
	var drop: float = pit.call("floor_drop")
	for part in [["roots", "root-kit-c.glb" if toon else "root-kit.glb"], ["shelves", "bed-shelves-c.glb" if toon else "bed-shelves.glb"]]:
		if not has(part[0]) or not here.has(part[0]):
			continue
		var kit: Node = (load(DIR + "b2/" + part[1]) as PackedScene).instantiate()
		var m := rock.duplicate() as ShaderMaterial
		if part[0] == "roots":
			m.set_shader_parameter("tile_tex", load(DIR + ("b2/root-bark-c.png" if toon else "b2/root-bark.png")))
			m.set_shader_parameter("v_scale", 1.0)
			m.set_shader_parameter("gain", PaintedTrial.knob("--aa-root=", 0.72 if toon else 1.35))
			m.set_shader_parameter("tint", Vector3(1.10, 1.0, 0.86) if toon else Vector3.ONE)      # wood stays warm beside the blue stone
			m.set_shader_parameter("edge_k", 0.0)
			m.set_shader_parameter("con", 1.0)
			m.set_shader_parameter("form", PaintedTrial.knob("--aa-rootform=", 1.5 if toon else 1.0))
		elif toon:                                             # stone like the rest of the kit: its tint, form light and edge lines
			m.set_shader_parameter("gain", PaintedTrial.knob("--aa-shelf=", 0.76))
			m.set_shader_parameter("edge_w", 0.18)             # the pieces are scaled up 1.2-1.9
		else:
			m.set_shader_parameter("bed", 1.0)
			m.set_shader_parameter("gain", PaintedTrial.knob("--aa-shelf=", 0.75))
		(pit.get("rock_mats") as Array).append(m)
		for key in here[part[0]]:
			var src := kit.find_child(String(key).trim_suffix("_M"), true, false) as MeshInstance3D
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = _piece(src.mesh, String(key).ends_with("_M"))
			mm.instance_count = (here[part[0]][key] as Array).size()
			for i in range(mm.instance_count):
				var t: Array = here[part[0]][key][i]
				mm.set_instance_transform(i, Transform3D(Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], t[5]), Vector3(t[6], t[7], t[8]), Vector3(t[9], t[10] - (0.0 if part[0] == "roots" else drop), t[11])))   # the shelves lie on the floor
			var node := MultiMeshInstance3D.new()
			node.name = "ArenaB2_" + key
			node.multimesh = mm
			node.material_override = m
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pit.get_parent().add_child(node)
			print("PTB2 %s x%d" % [key, mm.instance_count])
		kit.free()


static func _longer(src: Mesh, ext: float) -> ArrayMesh:
	## The piece with its columns carried on `ext` m below its foot (every piece is straight prisms, open at y = 0): new side faces under the
	## old ones, the paint running on at the same size, so nothing is stretched. Same draw calls.
	var a := src.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var count := idx.size()
	for t in range(0, count, 3):
		for k in range(3):
			var i := idx[t + k]
			var j := idx[t + (k + 1) % 3]
			var up := idx[t + (k + 2) % 3]
			if v[i].y > 0.02 or v[j].y > 0.02 or v[up].y < 0.02 or absf(n[i].y) > 0.5:
				continue
			var e := v[j] - v[i]                      # the paint's run per metre down this face
			var along := (v[up] - v[i]).dot(e) / maxf(e.length_squared(), 0.0001)
			var run := (uv[i] + (uv[j] - uv[i]) * along - uv[up]) / v[up].y
			var at := v.size()
			for q in [i, j]:
				v.append(v[q] + Vector3.DOWN * ext)
				n.append(n[q])
				uv.append(uv[q] + run * ext)
				c.append(c[q])
			idx.append_array([j, i, at, j, at, at + 1])
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = idx
	a[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _places() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DIR + "b2/places.json"))


static func _piece(src: Mesh, mirror: bool) -> ArrayMesh:
	## The artist's grey mesh with the vertex channels the rock shader reads (white, no pool light, no worn edge); `mirror` flips Z.
	var a := src.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c := PackedColorArray()
	c.resize(v.size())
	c.fill(Color(1, 0, 0, 0))
	if a[Mesh.ARRAY_COLOR] == null:
		a[Mesh.ARRAY_COLOR] = c
	if mirror:
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(v.size()):
			v[i].z = -v[i].z
			n[i].z = -n[i].z
		for i in range(0, idx.size(), 3):
			var q := idx[i]
			idx[i] = idx[i + 1]
			idx[i + 1] = q
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_INDEX] = idx
	a[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static var _relay := {}


static func relay(art: Node3D) -> void:
	## The moving bridges' steel (posts, rams, honeycomb, rotor ring): new paint on the same UVs. Neon and buttons stay the game's.
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		if String(mi.name).begins_with("SW_on_bed"):       # the light under the honeycomb shone through hair-thin gaps: white dots on a phone. Now it is the
			if not _relay.has("bed"):                      # tile rims' own steel; the edge lines and arrows still show the bridge's state
				_relay["bed"] = grey(1.0, "ARENA_A_bed")
				(_relay["bed"] as StandardMaterial3D).albedo_color = _steel(ROAD_TOON) * Color8(150, 160, 170) * PaintedTrial.knob("--aa-hexbed=", 0.7)
				(_relay["bed"] as StandardMaterial3D).roughness = 0.72
				(_relay["bed"] as StandardMaterial3D).metallic = 0.6
			mesh = mesh.duplicate()
			mesh.surface_set_material(0, _relay["bed"])
			(mi as MeshInstance3D).mesh = mesh
			continue
		for s in range(mesh.get_surface_count()):
			var nm := mesh.surface_get_material(s).resource_name if mesh.surface_get_material(s) != null else ""
			var k := nm.get_slice("_", 0).to_lower()
			if not k in ["rbpost", "rbram", "rbhex", "rbrot"]:
				continue
			if not _relay.has(k):
				var m := grey(1.0, "ARENA_A_" + k)
				m.albedo_texture = load(DIR + ("b2/%s-c.png" if toon else "b2/%s.png") % k)
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				m.albedo_color = _steel(PaintedTrial.knob("--aa-" + k + "=", {"rbpost": 2.1, "rbram": 1.7}.get(k, ROAD_TOON)))   # upright parts catch less light; the post sheet is also darker
				if not toon:
					m.albedo_color = Color(0.95, 0.96, 1.08) * PaintedTrial.knob("--aa-deck=", 0.95)
				m.roughness = 0.72
				m.metallic = PaintedTrial.knob("--aa-metal=", 0.6)
				if k == "rbhex":                                   # the tiles lie 1-2 mm over their light: at 100 m the depth buffer mixed the two into
					m.use_z_clip_scale = true                      # speckles. Drawn as if a few cm nearer to the camera (same place on screen).
					m.z_clip_scale = PaintedTrial.knob("--aa-hexz=", 0.9995)
				if "--aa-loud" in OS.get_cmdline_user_args():      # area check: the layout's flat colours, bright
					m.emission_enabled = true
					m.emission_texture = m.albedo_texture
					m.emission_energy_multiplier = 2.2
				_relay[k] = m
			(mi as MeshInstance3D).set_surface_override_material(s, _relay[k])


const OS_TOON := {"OS_Plate": ["#191F25", 0.63], "OS_Dark": ["#101419", 0.72], "OS_Steel": ["#343D46", 0.41], "OS_Recess": ["#090C10", 0.84], "OS_Shell": ["#151B21", 0.68]}


static func buttons(root: Node) -> void:
	## The artist's five flat colours on what still wears the kit's own steel (relay buttons, the turning platform and its gates).
	if not (toon and has("relay")):
		return
	var n := {}
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null)
		var at := str(g.get_path())
		if g is MultiMeshInstance3D and mesh != null and mesh.get_surface_count() > 0 and mesh.surface_get_material(0) != null and String(mesh.surface_get_material(0).resource_name).begins_with("OS_"):
			n["BATCHED %s" % g.name] = 1
		for s in range(mesh.get_surface_count() if mesh != null else 0):
			var old: Material = (g as MeshInstance3D).get_active_material(s) if g is MeshInstance3D else (g.material_override if g.material_override != null else mesh.surface_get_material(s))
			var k := String(old.resource_name).get_slice(".", 0) if old != null else ""
			if not OS_TOON.has(k) or not ("Relay" in at or "Platform_Rotation" in at):
				continue
			n["%s %s" % [g.name, k]] = 1
			if not _relay.has(k):
				var m := grey(1.0, k)
				m.albedo_color = Color(str(OS_TOON[k][0])) * PaintedTrial.knob("--aa-button=", 1.0)
				m.roughness = OS_TOON[k][1]
				m.metallic = 0.6
				_relay[k] = m
			if g is MeshInstance3D:
				(g as MeshInstance3D).set_surface_override_material(s, _relay[k])
	print("PTOS ", n.keys())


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


# ------------------------------------------------------------------ goo, sprites, rock light
# The arena shaders are unshaded and mix colours as they should look ON SCREEN (display values, like a painting program); `tone` turns
# the result into what the scene's screen curve needs. MEASURED in the Web build with --aa-calib=1: filmic x exposure 0.9 x contrast 1.06
# makes everything under 0.1 linear pure black. iPhones run without the contrast step (Scenery.ios_safe), so they have their own curve.
const TONE := Vector4(0.0956, 0.4531, 0.0052, 0.2863)
const TONE_IOS := Vector4(0.0252, 0.7853, -0.0517, 0.2904)


static func tone(m: ShaderMaterial) -> void:
	m.set_shader_parameter("tone", TONE_IOS if Scenery.ios_safe() else TONE)


static func screen(hex: String, gain := 1.0) -> Vector3:
	var c := Color(hex) * gain
	return Vector3(c.r, c.g, c.b)


static func _bed(pit: Node3D, floor_mi: MeshInstance3D, sim: Sim) -> void:
	## The new lake bed (broken basalt, tools/arena_a/make_bed.py) and its last pools in the old floor's place: same frame, so the map's
	## flip, scale and view widening hold. A pool shows when the lake has fallen to its level.
	var drain: Dictionary = pit.get("drain")
	var full := float(drain.get("full_z", -2.9))
	var dry := float(drain.get("dry_z", -15.5))
	var level: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "lake-bed.json")).get("pools", {})
	(pit.get("rock_mats") as Array).erase(floor_mi.material_override)
	floor_mi.mesh = null
	floor_mi.material_override = null                     # it holds the old bed's 1k pictures
	var art: Node3D = (load(DIR + "lake-bed.glb") as PackedScene).instantiate()
	floor_mi.add_child(art)
	art.position = Vector3(-0.0019, 0, 4.4123)            # the old floor's own origin in the pit
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var nm := String(mi.name)
		if level.has(nm):
			(mi as MeshInstance3D).material_override = pit.get("goo")
			(pit.get("pools") as Dictionary)[mi] = (full - float(level[nm]) + float(drain.get("floor_drop", 0.0))) / (full - dry) * Rules.LAST_STAND_TIME
			mi.visible = false
		else:
			mi.name = "ArenaBed"
			_carve(mi, sim, pit)
	art.position.y -= float(drain.get("floor_drop", 0.0))         # carved where it was painted, then down (Pit3D.FLOOR_K)


static func _carve(mi: MeshInstance3D, sim: Sim, pit: Node3D) -> void:
	## Room for the machines under the decks: near a deck's middle the bed stays under -9.6 pit m. Height = a function of the place
	## only, so shared corners move together and no hole can open. Every pool lies lower (make_bed.py), so none is cut.
	var a := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var at := mi.global_transform
	var room := []                                        # [inverse, half x, half z, foot]: the bed meets a shelf at its foot
	if has("shelves"):
		var half := {"BD1": Vector2(9, 4.5), "BD2": Vector2(7, 4), "BD3": Vector2(4, 3)}
		var sh: Dictionary = (_places().get(str(pit.get("code")), {}) as Dictionary).get("shelves", {})
		for key in sh:
			for t in sh[key]:
				var b := Basis(Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], t[5]), Vector3(t[6], t[7], t[8]))
				var hv: Vector2 = half[String(key).substr(0, 3)]
				room.append([Transform3D(b.orthonormalized(), Vector3(t[9], t[10], t[11])).affine_inverse(), hv.x * b.x.length(), hv.y * b.z.length(), float(t[10]) + 0.15])
	for i in range(v.size()):
		var w := at * v[i]
		var near := 1e9
		for n in sim.nodes:
			near = minf(near, Vector2(w.x - n["pos"].x, w.z - n["pos"].z).length())
		v[i].y = minf(v[i].y, lerpf(-9.6, 4.0, smoothstep(6.0, 13.0, near)))
		for r in room:
			var q: Vector3 = r[0] * w
			var d := Vector2(maxf(absf(q.x) - r[1], 0.0), maxf(absf(q.z) - r[2], 0.0)).length()
			if d < 5.0:
				w.y = lerpf(r[3], (at * v[i]).y, smoothstep(1.0, 5.0, d))
				v[i].y = (at.affine_inverse() * w).y
	a[Mesh.ARRAY_VERTEX] = v
	if float((pit.get("drain") as Dictionary).get("floor_drop", 0.0)) > 0.1:
		_apron(a)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mi.mesh = m


static func _apron(a: Array) -> void:
	## The view reaches past a deep bed's far edge: dark ground runs on from under it, far out, in the same draw call.
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var at := v.size()
	for p in [Vector2(-500, -500), Vector2(500, -500), Vector2(500, 500), Vector2(-500, 500)]:
		v.append(Vector3(p.x, APRON_Y, p.y))
		n.append(Vector3.UP)
		uv.append(Vector2.ZERO)
		c.append(Color(0, 0, 0, 0))
	idx.append_array([at, at + 1, at + 2, at, at + 2, at + 3])
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = idx
	a[Mesh.ARRAY_TANGENT] = null


static func _rock_mat(pit: Node3D) -> Material:
	if not paint:
		return grey(0.085, "ARENA_A_rock")
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/arena_rock.gdshader")
	m.set_shader_parameter("tile_tex", load(DIR + ("rock-tile-c.png" if toon else "rock-tile-s.png")))
	m.set_shader_parameter("gain", PaintedTrial.knob("--aa-rock=", 0.76 if toon else 0.95))
	m.set_shader_parameter("con", PaintedTrial.knob("--aa-rockcon=", 1.35 if toon else 1.0))
	m.set_shader_parameter("form", PaintedTrial.knob("--aa-rockform=", 1.8 if toon else 1.0))
	var blue := PaintedTrial.knob("--aa-rockblue=", 0.6 if toon else 0.0)      # 0 = the sheet's grey, 1 = the target's blue slate
	m.set_shader_parameter("tint", Vector3(1.0 - 0.30 * blue, 1.0 + 0.05 * blue, 1.0 + 0.18 * blue))
	m.set_shader_parameter("glow", screen("#3F4A0C", PaintedTrial.knob("--aa-glow=", 1.8 if toon else 2.4)))   # the goo's own light
	m.set_shader_parameter("shore", screen("#A8AC46"))
	m.set_shader_parameter("map_scale", pit.get("map_scale"))
	m.set_shader_parameter("map_origin_y", pit.global_position.y)
	m.set_shader_parameter("full_y", pit.call("full_y"))
	m.set_shader_parameter("deep", float((pit.get("drain") as Dictionary).get("deep", 1.0)))
	m.set_shader_parameter("haze_m", Pit3D.HAZE_M)
	m.set_shader_parameter("haze_k", PaintedTrial.knob("--floor-haze=", 0.62) if float(pit.call("floor_drop")) > 0.1 else 0.0)
	m.set_shader_parameter("haze", screen("#1C302F"))
	m.set_shader_parameter("edge_dir", PaintedTrial.knob("--aa-edgedir=", 1.0 if toon else 0.0))
	m.set_shader_parameter("cap", PaintedTrial.knob("--aa-rockcap=", 0.16))
	tone(m)
	var mats: Array = pit.get("rock_mats")
	var bed := pit.find_child("ArenaBed", true, false) as MeshInstance3D
	if bed != null:
		var b := m.duplicate() as ShaderMaterial
		b.set_shader_parameter("bed", 1.0)
		b.set_shader_parameter("gain", PaintedTrial.knob("--aa-bed=", 0.44 if toon else 0.50))
		b.set_shader_parameter("rim_k", PaintedTrial.knob("--aa-bedrim=", 3.0 if toon else 1.0))
		b.set_shader_parameter("top_px", PaintedTrial.knob("--aa-toppx=", 48.0 if toon else 0.0))
		bed.material_override = b
		mats.append(b)
		if Hover.on:
			pit.set_meta("bed_mat", b)                     # the platforms' shadows far below (Hover)
	m.set_shader_parameter("edge_k", PaintedTrial.knob("--aa-rockedge=", 1.4) if toon else 0.0)      # the kit only: the bed has no edge data
	m.set_shader_parameter("edge_w", PaintedTrial.knob("--aa-rockedgew=", 0.30))
	mats.append(m)
	for x in mats:                                        # Pit3D.set_time writes the lake level into every rock material
		(x as ShaderMaterial).set_shader_parameter("lake_level", pit.call("lake_z_at", 0.0))
	return m


static func _goo_live(pit: Node3D, decks: Array, sim: Sim = null) -> void:
	if not paint:
		return
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/arena_goo.gdshader")
	if Hover.on and Hover.currents != "":                 # (--no-currents = off): the goo flows into the producing platforms
		m.shader = Hover.shader(m.shader)
		m.set_shader_parameter("tint_k", PaintedTrial.knob("--hv-tint=", 0.4) if Hover.tint else 0.0)
		for k in [["flow_mps", "--hv-speed=", 2.2], ["flow_gain", "--hv-gain=", 0.7], ["stretch", "--hv-stretch=", 0.83], ["flow_tile", "--hv-tile=", 13.0], ["flow_line", "--hv-line=", 2.4], ["lift", "--hv-lift=", 0.6], ["shade_k", "--hv-shade=", 0.45]]:
			m.set_shader_parameter(k[0], PaintedTrial.knob(k[1], k[2]))
	m.set_shader_parameter("mask_tex", load(DIR + "goo-mask-s.png"))
	m.set_shader_parameter("gain", goo("goo"))
	tone(m)
	m.set_shader_parameter("calib", PaintedTrial.knob("--aa-calib=", 0.0))
	for k in [["swell", "--aa-swell=", 0.9]]:
		m.set_shader_parameter(k[0], PaintedTrial.knob(k[1], k[2]))
	for k in [["deep_ridge", "deep"], ["halo", "halo"], ["line", "line"], ["thin", "thin"], ["tile_m", "tile"], ["body", "body"], ["black", "black"]]:
		m.set_shader_parameter(k[0], goo(k[1]))
	_goo_clock(m)
	for mi in pit.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_override == pit.get("goo"):
			(mi as MeshInstance3D).material_override = m
	pit.set("goo", m)
	if Hover.on and sim != null:
		Hover.start(pit, sim, m if Hover.currents != "" else null)
	var lake: Node3D = pit.get("lake")
	if lake == null:
		return
	# the sprites: open goo only, 3 m clear of every deck, 9 m from each other
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var at := []
	for i in range(4000):
		var p := Vector2(rng.randf_range(-58, 58), rng.randf_range(-32, 30))
		if at.size() >= 26:
			break
		if _gap(p, decks) < 3.0 or not pit.call("inside", Vector3(p.x, 0, p.y)):
			continue
		if at.all(func(q): return p.distance_to(q) > 9.0):
			at.append(p)
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = at.size()
	mm.visible_instance_count = mini(int(goo("sprites")), at.size())
	for i in range(at.size()):
		var bubble := rng.randf() < 0.65
		var w := rng.randf_range(4.2, 6.4) if bubble else rng.randf_range(3.0, 4.5)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(w, 1.0, w * 1.42)), Vector3(at[i].x, 0.06, at[i].y)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(7.0, 12.0), 0.0 if bubble else 1.0, rng.randf()))
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/arena_sprite.gdshader")
	sm.set_shader_parameter("sheet", load(DIR + "goo-sprites-s.png"))
	tone(sm)
	_goo_clock(sm)
	sm.set_shader_parameter("strength", goo("strength"))
	sm.set_shader_parameter("sparkle", goo("sparkle"))
	sm.set_shader_parameter("dark", screen("#1A2807"))
	sm.set_shader_parameter("mid", screen("#56640F"))
	sm.set_shader_parameter("light", screen("#D6D88A"))
	var node := MultiMeshInstance3D.new()
	node.name = "ArenaGooSprites"
	node.multimesh = mm
	node.material_override = sm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lake.add_child(node)                                  # it sinks with the lake
	node.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, pit.call("full_y"), 0))
	print("PTGOO %d sprites" % mm.visible_instance_count)


static func _glow_live(pit: Node3D, sim: Sim) -> void:
	## The goo's light on and round the platforms: one MultiMesh for the light pools (sinks with the lake), one for the skirts.
	var lake: Node3D = pit.get("lake")
	if lake == null:
		return
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/arena_glow.gdshader")
	tone(m)
	m.set_shader_parameter("full_level", float((pit.get("drain") as Dictionary).get("full_z", -2.9)))
	m.set_shader_parameter("mask_tex", load(DIR + "goo-mask-s.png"))
	m.set_shader_parameter("pool_k", goo("pool"))
	_goo_clock(m)
	m.set_shader_parameter("skirt_k", PaintedTrial.knob("--aa-skirt=", 1.4))
	(pit.get("rock_mats") as Array).append(m)             # Pit3D.set_time writes lake_level
	var tick := Tick.new()
	tick.pit = pit
	pit.add_child(tick)
	var at := []
	for n in sim.nodes:
		if not (n["pos"] as Vector3).is_equal_approx(Vector3.INF):
			at.append(n["pos"])
	var R := 11.0
	var q := SurfaceTool.new()
	q.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
		q.set_uv(Vector2(v[0], v[1]))
		q.set_uv2(Vector2.ZERO)
		q.add_vertex(Vector3(v[0] * R, 0, v[1] * R))
	var k := SurfaceTool.new()                             # [height, radius, strength]: the deck's lower edge, just proud of it (the bevel under it faces away from the camera)
	k.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [[-0.66, 7.64, 0.0], [-1.0, 7.66, 0.45], [-1.55, 7.60, 1.0]]
	for s in range(40):
		for j in range(prof.size() - 1):
			for c in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var a: float = TAU * float(s + c[0]) / 40.0
				var p: Array = prof[j + c[1]]
				k.set_uv(Vector2(0, p[2]))
				k.set_uv2(Vector2.ONE)
				k.add_vertex(Vector3(cos(a) * p[1], p[0], sin(a) * p[1]))
	for e in [["ArenaGlowPool", q.commit(), lake, float(pit.call("full_y")) + 0.04], ["ArenaGlowSkirt", k.commit(), pit.get_parent(), 0.0]]:
		if Hover.on and e[0] == "ArenaGlowPool":            # no column foot: the platform's shadow lies there instead
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = e[1]
		mm.instance_count = at.size()
		for i in range(at.size()):
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at[i].x, 0.0, at[i].z)))
		var node := MultiMeshInstance3D.new()
		node.name = e[0]
		node.multimesh = mm
		node.material_override = m
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(e[2] as Node).add_child(node)
		node.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, e[3], 0))


static func _drop_unused(pit: Node3D) -> void:
	## The pit's own rock maps the arena never reads (normal, roughness): out of memory while this match is on. The GLB is loaded
	## again, whole, by the next match (nothing keeps the scene).
	for mi in pit.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for i in range(mesh.get_surface_count() if mesh != null else 0):
			var b := mesh.surface_get_material(i) as BaseMaterial3D
			if b != null and String(b.resource_name).begins_with("OOZE3_PIT_rock"):
				b.normal_texture = null
				b.roughness_texture = null
				b.metallic_texture = null
				b.ao_texture = null
