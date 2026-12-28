class_name Pit3D
extends Node3D
## OOZE 3.0 DRAINING PIT (0.30.7, Daniele 2026-12-02 Desk dec-pit-r1-scope: "Y07 is already a large map hence the same background
## should fit all others"; "the background r1 was the base but we already did work to also paint it and paint the goo lake, make
## sure that's the one that is sent in"; variants 'Yes, go': 4 flips, no 90-degree turns, + a per-map lake colour clear of every
## faction goo colour). The MAP r1 pit (approved 11-27 "Yes, export it"): Models/2.0/map-r1/export-r1, rock C = the art director's
## painted rock baked into the GLB (v8), lake = the paint-over's near-black goo, now tinted per map. Replaces the B4 painted lake
## (PitBackdrop keeps the HUD mounts only). Built under the world layer, centred on the Board3 frame (world origin).
## - ROCK: the GLB's baked maps through pit_rock_r1.gdshader (tide rings / drips / wet sheen follow ONE uniform, lake_level).
## - LAKE + POOLS: pit_goo_r1.gdshader, the map's lake colour (pit_maps.json, tools/pit_maps.py).
## - DRAIN (set_time, from the match clock): the lake falls linearly from full (-2.9 pit m) to dry (-15.5) over
##   Rules.LAST_STAND_TIME, spill pools show from their appear_s (the GLB's drain table) - as the MAP r1 PLAY file.
## - VARIANT per map (pit_maps.json): flip none / X / Y / XY (X mirrors the whole pit left-right; Y mirrors the floor bed and its
##   pools front-back - the back wall stays at the back, a full Y mirror would put it behind the camera) and a uniform scale
##   (>= 1) at which no rock rises under any platform higher than under MAP r1's own platforms.
## VIEW ONLY: nothing in the Sim or the protocol.

const GLB := "res://assets/pit/OOZE3_MapR1_Pit_r1_1k.glb"
const DRAIN := "res://assets/pit/OOZE3_MapR1_Pit_r1_1k.drain.json"
const MAPS := "res://assets/pit/pit_maps.json"
const ROCK_SHADER := preload("res://shaders/pit_rock_r1.gdshader")
const GOO_SHADER := preload("res://shaders/pit_goo_r1.gdshader")
const GAME_M := 0.78927                # game metres per pit metre (the r1 export's Blender metres)
const GOO_DEPTH := 1.0                 # x the full lake's depth under the decks (1 = 2.9 pit m, about 3 m); it still drains to the same bed. Try: --goo-depth=1.3
const GOO_BEHIND := 2.0                # the sheet behind the lake over the lake's own size (_goo_behind)
const FLOOR_HALF := Vector2(60.0, 35.0)   # pit m: the floor bed's half size (GLB FLOOR bbox), for count_inside

var code := ""
var flip := "none"
var lake_name := ""
var lake_color := Color.BLACK
var scale_k := 1.0                      # the map's scale over the r1 size
var map_scale := GAME_M                 # world units per pit metre (shaders' map_scale)
var drain := {}
var rock_mats: Array[ShaderMaterial] = []
var goo: ShaderMaterial
var lake: Node3D
var pools := {}                         # Node3D -> appear_s
var _t := -1.0


static func exists() -> bool:
	return ResourceLoader.exists(GLB)


static func variant(map_code: String) -> Dictionary:
	## The map's {flip, lake, scale} from pit_maps.json; a map not in it: a deterministic pick from its code (scale 1.3).
	var all := _json(MAPS)
	var maps: Dictionary = all.get("maps", {})
	if maps.has(map_code):
		return maps[map_code]
	var h := absi(hash(map_code))
	var lakes: Array = (all.get("lakes", {"cobalt": "#224ce0"}) as Dictionary).keys()
	return {"flip": ["none", "X", "Y", "XY"][h % 4], "lake": lakes[(h / 4) % lakes.size()], "scale": 1.3}


static func _json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


func build(map_code: String) -> void:
	## Call once the node is in the tree (world layer); places, flips, scales and paints the pit for this map.
	name = "Pit3D"
	code = map_code
	var v := variant(code)
	flip = str(v.get("flip", "none"))
	lake_name = str(v.get("lake", ""))
	lake_color = Color(str((_json(MAPS).get("lakes", {}) as Dictionary).get(lake_name, "#224ce0")))
	scale_k = maxf(float(v.get("scale", 1.0)), 0.5)
	map_scale = GAME_M * scale_k
	drain = _json(DRAIN).get("drain", {"full_z": -2.9, "dry_z": -15.5, "dry_at_s": 240, "pools": {}})
	drain["drop"] = -float(drain.get("full_z", -2.9)) * (PaintedTrial.knob("--goo-depth=", GOO_DEPTH) - 1.0) * map_scale   # m the goo lies lower than at depth 1
	drain["full_z"] = float(drain.get("full_z", -2.9)) * PaintedTrial.knob("--goo-depth=", GOO_DEPTH)   # everything on the goo reads full_y() / full_z
	var root: Node3D = (load(GLB) as PackedScene).instantiate()
	add_child(root)
	var fx := -1.0 if flip.contains("X") else 1.0
	root.scale = Vector3(fx * map_scale, map_scale, map_scale)
	goo = ShaderMaterial.new()
	goo.shader = GOO_SHADER
	goo.set_shader_parameter("map_scale", map_scale)
	goo.set_shader_parameter("lake_tint", lake_color)
	var bed: Array[Node3D] = []                 # (Y flip) the floor bed + pools, mirrored front-back inside the root
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var src := m.mesh.surface_get_material(0)
		var nm := String(src.resource_name) if src else ""
		var label := String(m.name).replace("_", " ") + " " + String(m.get_parent().name).replace("_", " ")
		if nm.begins_with("OOZE3_PIT_rock"):
			var std := src as BaseMaterial3D
			var sm := ShaderMaterial.new()
			sm.shader = ROCK_SHADER
			sm.set_shader_parameter("albedo_tex", std.albedo_texture)
			sm.set_shader_parameter("rough_tex", std.roughness_texture)
			sm.set_shader_parameter("normal_tex", std.normal_texture)
			sm.set_shader_parameter("full_level", float(drain["full_z"]))
			sm.set_shader_parameter("dry_level", float(drain["dry_z"]))
			sm.set_shader_parameter("map_scale", map_scale)
			m.material_override = sm
			rock_mats.append(sm)
			if nm.contains("FLOOR"):
				bed.append(m)
		elif nm.begins_with("OOZE3_PIT_goo"):
			m.material_override = goo
			if label.contains("lake"):
				lake = m
			else:
				for key in drain.get("pools", {}):
					var tail := String(key).replace("BG_pit3 ", "")
					if label.contains(tail + " ") or label.ends_with(tail):
						pools[m] = float(drain["pools"][key]["appear_s"]) * _drain_k()
						bed.append(m)
						break
	if flip.contains("Y"):
		var inv := root.global_transform.affine_inverse()
		for n in bed:
			var rel := inv * n.global_transform           # in the root's (pit) frame
			rel = Transform3D(Basis.from_scale(Vector3(1, 1, -1)), Vector3.ZERO) * rel
			n.global_transform = root.global_transform * rel
	set_time(0.0)
	print("PIT3D %s flip %s lake %s scale %.2f: %d rock parts, %d pools, lake %s" % [code, flip, lake_name, scale_k, rock_mats.size(), pools.size(), "ok" if lake else "MISSING"])


func _drain_k() -> float:
	## the drain table was authored for a 240 s drain; the pit runs on the rules' Last Stand time
	return Rules.LAST_STAND_TIME / maxf(float(drain.get("dry_at_s", 240.0)), 1.0)


func lake_z_at(t: float) -> float:
	## pit metres: full -> dry, linear over Rules.LAST_STAND_TIME (the drain table's dry_at_s is just its authoring clock)
	var f := clampf(t / maxf(Rules.LAST_STAND_TIME, 1.0), 0.0, 1.0)
	return lerpf(float(drain.get("full_z", -2.9)), float(drain.get("dry_z", -15.5)), f)


func full_y() -> float:
	## world y of the full lake (the 0:00 goo surface)
	return global_position.y + float(drain.get("full_z", -2.9)) * map_scale


func set_time(t: float) -> void:
	if absf(t - _t) < 0.05:
		return
	_t = t
	var z := lake_z_at(t)
	if lake:
		lake.global_position.y = global_position.y + z * map_scale
	for sm in rock_mats:
		sm.set_shader_parameter("lake_level", z)
	for p in pools:
		(p as Node3D).visible = t >= float(pools[p])


var _ext := AABB()                     # the built pit's extent round its centre, world units at view scale 1 (cover_scale)


func extent() -> AABB:
	if not _ext.has_volume():
		var keep := scale
		scale = Vector3.ONE
		var inv := global_transform.affine_inverse()
		var first := true
		for mi in find_children("*", "MeshInstance3D", true, false):
			var b: AABB = inv * (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			_ext = b if first else _ext.merge(b)
			first = false
		scale = keep
	return _ext


func cover_scale(cam: Camera3D, vp: Vector2) -> float:
	## VIEWPORT RULE (📱 foldables 2026-12-14): the smallest widening (x, z) at which the pit still reaches every screen edge's ground
	## point (the view backed off on a near-square inner screen: ViewFit.board_dist); 1.0 when the pit already covers the screen.
	var e := extent()
	if not e.has_volume():
		return 1.0
	var y := full_y()
	var f := 1.0
	for k in range(9):
		var s := Vector2([0.0, 0.5, 1.0][k % 3], [0.0, 0.5, 1.0][k / 3]) * vp
		var o := cam.project_ray_origin(s)
		var d := cam.project_ray_normal(s)
		if d.y >= -0.02:                              # a ray over the horizon: the sky / back wall, not the floor
			continue
		var g := o + d * ((y - o.y) / d.y) - global_position
		f = maxf(f, maxf(g.x / maxf(e.end.x, 0.1), g.x / minf(e.position.x, -0.1)))
		f = maxf(f, maxf(g.z / maxf(e.end.z, 0.1), g.z / minf(e.position.z, -0.1)))
	return minf(f * 1.03, 4.0)


func set_view_scale(f: float) -> void:
	## Widens the pit by f across the ground (x, z; heights, the lake level and the floor y stay) so a backed-off view never runs past
	## the floor bed into black. 1.0 = as built (every phone that fits today).
	f = maxf(f, 1.0)
	if absf(f - scale.x) < 0.005:
		return
	scale = Vector3(f, 1.0, f)
	_goo_behind(f > 1.0)


var _behind: MeshInstance3D


func _goo_behind(on: bool) -> void:
	## A backed-off view (a Fold, open) looks over the back rocks, past the lake's far edge: a black strip along the top, wider as the
	## lake sinks. There a larger sheet of the same goo lies just under the lake (a child: it sinks with it); other screens never get it.
	if on and _behind == null and lake is MeshInstance3D:
		_behind = MeshInstance3D.new()
		_behind.name = "GooBehind"
		_behind.mesh = (lake as MeshInstance3D).mesh
		_behind.material_override = goo
		_behind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lake.add_child(_behind)
		_behind.transform = Transform3D(Basis.from_scale(Vector3(GOO_BEHIND, 1.0, GOO_BEHIND)), Vector3(0, -0.08, 0))
	if _behind != null:
		_behind.visible = on


func inside(p: Vector3) -> bool:
	## a world point over the floor bed (the open pit between the walls)
	var q := (p - global_position) / map_scale
	q.x /= maxf(scale.x, 0.01)
	q.z /= maxf(scale.z, 0.01)
	return absf(q.x) <= FLOOR_HALF.x and absf(q.z) <= FLOOR_HALF.y
