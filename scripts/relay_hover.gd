class_name RelayHover
extends Node3D
## THE HOVER BRIDGE (Daniele 2026-12-28: "i d drop the crane holding them just a hover platform ... needs to have leds to telegraph"): a moving bridge in the
## Dynamo style, in place of the barge, its long rails and its posts. VIEW ONLY: ProtoRelayView moves it exactly as it moved the barge and tells it its state.
## The game's own bridge deck on a bronze frame with a thruster under each corner; lamps along both sides: green = safe, red blinking = about to leave, red = away.
## Origin = the deck's start, +X along it, deck top y 0. One mesh for the body, one for the lamps, one for the thrusters' light.
const DECK_L := 7.68                 # the kit's bridge piece
const POD_IN := 2.1                  # a thruster's place from the end
static var _flame: ShaderMaterial
var lamp: ShaderMaterial
var flame: MeshInstance3D
var body := Node3D.new()


static func make(length: float) -> RelayHover:
	var h := RelayHover.new()
	h.name = "RelayHover"
	h.set_meta("len", length)
	h.add_child(h.body)
	var deck := Slots3.kit3_art("Bridge")
	preload("res://scripts/kit3_deck_ends.gd").flatten(deck)
	deck.scale = Vector3(length / DECK_L, 1.0, 1.0)
	deck.position.x = length * 0.5
	h.body.add_child(deck)
	RelayLook.road(deck)
	MapBuilder.set_lights(deck, Look.deck_light())
	var src: Node = (load(RelayLook.FILE) as PackedScene).instantiate()
	var solid := SurfaceTool.new()
	var lit := SurfaceTool.new()
	var turn := Basis(Vector3.UP, PI)
	var put := func(st: SurfaceTool, part: String, t: Transform3D) -> void:
		st.append_from((src.find_child(part, true, false) as MeshInstance3D).mesh, 0, t)
	put.call(solid, "hEnd", Transform3D())
	put.call(solid, "hEnd", Transform3D(turn, Vector3(length, 0, 0)))
	put.call(solid, "hRail", Transform3D(Basis.from_scale(Vector3(length - 2.0, 1, 1)), Vector3(1.0, 0, 0)))
	var pods := []
	for x: float in [minf(POD_IN, length * 0.3), length - minf(POD_IN, length * 0.3)]:
		for b: Basis in [Basis.IDENTITY, turn]:
			put.call(solid, "hPod", Transform3D(b, Vector3(x, 0, 0)))
			pods.append(Vector3(x, 0, 0) + b * Vector3(0, 0, 3.72))
	var n := maxi(3, int(round((length - 2.84) / 1.7)) + 1)
	for k in range(n):
		for b: Basis in [Basis.IDENTITY, turn]:
			put.call(lit, "hLamp_lamps", Transform3D(b, Vector3(lerpf(1.42, length - 1.42, float(k) / (n - 1)), 0, 0)))
			put.call(solid, "hLamp", Transform3D(b, Vector3(lerpf(1.42, length - 1.42, float(k) / (n - 1)), 0, 0)))
	src.free()
	h.lamp = ShaderMaterial.new()
	h.lamp.shader = load("res://shaders/relay_lamp.gdshader")
	ArenaA.tone(h.lamp)
	h._mesh(solid.commit(), RelayLook.paint())
	h._mesh(lit.commit(), h.lamp)
	if _flame == null:
		_flame = ShaderMaterial.new()
		_flame.shader = load("res://shaders/relay_flame.gdshader")
	h.flame = h._mesh(_flames(pods), _flame)
	return h


func _mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	return mi


func docks(length: float) -> Node3D:
	## A dock each side of the bridge's place on both platforms: they stay when it leaves, and their lamps say what its own say.
	var n := Node3D.new()
	n.name = "HoverDocks"
	var src: Node = (load(RelayLook.FILE) as PackedScene).instantiate()
	for nm: String in ["dock", "dock_lamps"]:
		var st := SurfaceTool.new()
		for t: Transform3D in RelayLook.docks_at(Vector3(-7.6, 0, 0), Vector3.RIGHT) + RelayLook.docks_at(Vector3(length + 7.6, 0, 0), Vector3.LEFT):
			st.append_from((src.find_child(nm, true, false) as MeshInstance3D).mesh, 0, t)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = RelayLook.paint() if nm == "dock" else lamp
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	src.free()
	return n


static func _flames(pods: Array) -> ArrayMesh:
	## Under every thruster a jet (UV.y 0 at the nozzle .. 1 at its end) and its light on the goo (UV.y 2 in the middle .. 3 at the edge).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in pods:
		for k in range(16):
			var a := [TAU * k / 16.0, TAU * (k + 1) / 16.0].map(func(x): return Vector3(cos(x), 0, sin(x)))
			var q := [[a[0] * 0.38 + Vector3.DOWN * 1.90, 0.0], [a[1] * 0.38 + Vector3.DOWN * 1.90, 0.0], [a[1] * 0.50 + Vector3.DOWN * 2.85, 1.0], [a[0] * 0.50 + Vector3.DOWN * 2.85, 1.0]]
			for i in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(0, q[i][1]))
				st.add_vertex(p + q[i][0])
			for c in [[Vector3.ZERO, 2.0], [a[0] * 1.55, 3.0], [a[1] * 1.55, 3.0]]:
				st.set_uv(Vector2(0, c[1]))
				st.add_vertex(p + (c[0] as Vector3) + Vector3.DOWN * 2.93)
	return st.commit()


func sync(open: bool, soon: bool, blink: bool, off: float, time: float) -> void:
	lamp.set_shader_parameter("mode", 1 if open and not soon else 2)
	lamp.set_shader_parameter("blink", 1.0 if not soon or blink else 0.0)
	var away := clampf(absf(off), 0.0, 1.0)              # only while nobody can stand on it: it floats a little
	body.position.y = 0.0 if Juice.reduced() else away * 0.16 * sin(time * 2.1)
