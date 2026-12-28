class_name RelaySign
extends RefCounted
## A RELAY'S OTHER SIGNS (Daniele 2026-12-28), instead of the kind's own symbol (Rules.RELAY_GLYPH) while its next position would split
## the map (Sim.relay_sign): "full" = a rotor turns all the way round (an arrow round a ring, 360 in it); "away" = a switch takes its
## bridge only for a moment (a stop watch, 5s in it).
const WORDS := {"full": "FULL TURN", "away": "FOR A MOMENT"}   # sign id (Sim.relay_sign, the slice's glyph id) -> its name
const FONT := preload("res://assets/fonts/DejaVuSansMono.woff2")
const A0 := -PI * 0.36               # the ring starts right of the top ...
const SWEEP := TAU * 0.86            # ... and runs clockwise to the arrow head


static func ring(ci: CanvasItem, c: Vector2, r: float, col: Color, w: float) -> void:
	var a1 := A0 + SWEEP
	ci.draw_arc(c, r, A0, a1, 40, col, w, true)
	var tip := c + Vector2(cos(a1 + 0.36), sin(a1 + 0.36)) * r
	var base := c + Vector2(cos(a1), sin(a1)) * r
	var out := Vector2(cos(a1), sin(a1)) * r * 0.24
	ci.draw_colored_polygon(PackedVector2Array([tip, base + out, base - out]), col)


static func text(sign: String) -> String:
	return "360" if sign == "full" else "%ds" % int(Rules.RELAY_AWAY)


static func draw(ci: CanvasItem, c: Vector2, r: float, col: Color, font: Font, sign := "full") -> void:
	var lw := maxf(r * 0.17, 1.5)
	if sign == "full":
		ring(ci, c, r * 0.9, col, lw)
	else:                                    # a stop watch: a closed ring, its knob on top
		ci.draw_arc(c, r * 0.86, 0.0, TAU, 40, col, lw, true)
		ci.draw_line(c + Vector2(0, -r * 0.9), c + Vector2(0, -r * 1.08), col, lw * 1.3, true)
		ci.draw_line(c + Vector2(-r * 0.28, -r * 1.1), c + Vector2(r * 0.28, -r * 1.1), col, lw, true)
	var fs := maxi(int(round(r * (0.68 if sign == "full" else 0.78))), 6)
	var w := font.get_string_size(text(sign), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string(font, c + Vector2(-w * 0.5, (font.get_ascent(fs) - font.get_descent(fs)) * 0.5), text(sign), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func on_pad(glyph: Node3D, sign := "full") -> Node3D:
	## The sign lying where the pad's own Glyph lies, the same way up and in its colour, a little larger. Hidden until shown.
	var box := AABB()
	var mat: Material = null
	for x in [glyph] + glyph.find_children("*", "MeshInstance3D", true, false):
		var g := x as MeshInstance3D
		if g == null or g.mesh == null:
			continue
		var b: AABB = g.get_aabb() if g == glyph else g.transform * g.get_aabb()
		box = b if mat == null else box.merge(b)
		mat = g.get_active_material(0)
	var root := Node3D.new()
	root.name = "FullTurnSign"
	root.transform = glyph.transform * Transform3D(Basis.IDENTITY, Vector3(box.get_center().x, box.end.y + 0.02, box.get_center().z))
	var r := maxf(box.size.x, box.size.z) * 0.56
	var ring_v := func(a: float, k: float) -> Vector3: return Vector3(cos(a), 0.0, sin(a)) * r * k
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var sweep := SWEEP if sign == "full" else TAU
	for i in range(40):
		var a: float = A0 + sweep * i / 40.0
		var b: float = A0 + sweep * (i + 1) / 40.0
		for v in [ring_v.call(a, 0.78), ring_v.call(a, 1.0), ring_v.call(b, 1.0), ring_v.call(a, 0.78), ring_v.call(b, 1.0), ring_v.call(b, 0.78)]:
			st.add_vertex(v)
	var a1 := A0 + SWEEP
	var head := [ring_v.call(a1, 0.62), ring_v.call(a1, 1.16), ring_v.call(a1 + 0.4, 0.89)]
	if sign != "full":                       # the stop watch's knob (up on the pad = -z)
		var q := [Vector3(-0.26, 0, -1.3) * r, Vector3(0.26, 0, -1.3) * r, Vector3(0.26, 0, -1.08) * r, Vector3(-0.26, 0, -1.08) * r]
		head = [q[0], q[1], q[2], q[0], q[2], q[3]]
	for v in head:
		st.add_vertex(v)
	var ink := (mat as BaseMaterial3D).albedo_color if mat is BaseMaterial3D else Color("14181a")
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = ink
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var t := Label3D.new()
	t.text = text(sign)
	t.font = FONT
	t.font_size = 96
	t.pixel_size = r * 0.66 / 96.0
	t.modulate = ink
	t.outline_size = 10
	t.outline_modulate = ink
	t.rotation.x = -PI / 2.0
	t.position.y = 0.01
	root.add_child(t)
	root.visible = false
	glyph.get_parent().add_child(root)
	return root
