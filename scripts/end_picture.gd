class_name EndPicture
extends Node
## The map as it stood when the match ended, for the monitor of VICTORY / DEFEAT / DRAW (Daniele 2026-12-28: "in the victory/lost screen there
## should be an image of the status of the map at victory/lost time").
## Hud.show_end calls take() the moment the result opens. One small SubViewport shares the match's World3D and looks at the whole map with its own
## camera, so there is no HUD, menu or result page in it; it draws two frames and never again. Its texture stays on the graphics card (nothing
## is read back: no stop, and the same path on the web). It is a child of main: a restart, a rematch or leaving frees it with the match.
## The count screens turn from faces and notices to their numbers first (VatCount.hold_counts), then the picture; once more SETTLE later, when the
## white flash of a last-second capture is gone and a platform launched in that second has left (the Sim stands still by then).

const SHAPE := 306.0 / 640.0                          # the monitor's glass, height by width
const GLASS := 0.262                                  # its width, a share of the screen's; the picture is twice as wide: halved cleanly when drawn
const EDGE := 0.025                                   # free border round the map, a share of the picture

const SETTLE := 1.5                                   # s
const LARGE := 1920                                   # px: the enlarged picture's widest

var main: Node
var sub: SubViewport
var cam: Camera3D
var settled := false                                  # both pictures are drawn
var cost_ms := 0.0                                    # script time of the set-up (tests)


static func of(m: Node) -> EndPicture:
	return m.get_node_or_null("EndPicture") as EndPicture


static func texture(m: Node) -> Texture2D:
	## The picture of this match's end, or null (then the caller shows the map's stock picture).
	var e := of(m)
	return e.sub.get_texture() if e != null and e.sub != null else null


static func take(m: Node) -> void:
	if of(m) != null or DisplayServer.get_name() == "headless" or m.get("sim") == null or (m.sim.nodes as Array).is_empty() or not (m.get("cam") is Camera3D):
		return
	var t := Time.get_ticks_usec()
	var e := EndPicture.new()
	e.name = "EndPicture"
	e.main = m
	m.add_child(e)
	e._build()
	e.cost_ms = (Time.get_ticks_usec() - t) / 1000.0
	e._shoot()


func _build() -> void:
	var from := RenderScale.viewport_3d(main)
	sub = SubViewport.new()
	var wide := clampi(roundi(get_window().size.x * GLASS / 2.0) * 2, 320, 960)
	sub.size = Vector2i(wide, roundi(wide * SHAPE))
	sub.own_world_3d = false
	sub.world_3d = main.get_viewport().world_3d
	sub.gui_disable_input = true
	sub.transparent_bg = false
	sub.msaa_3d = Viewport.MSAA_DISABLED if Scenery.ios_safe() else Viewport.MSAA_4X   # (two frames only)
	sub.positional_shadow_atlas_size = from.positional_shadow_atlas_size
	sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sub)
	var mc: Camera3D = main.cam
	cam = Camera3D.new()
	cam.fov = mc.fov
	cam.near = mc.near
	cam.far = mc.far
	cam.cull_mask = mc.cull_mask
	var env: Environment = mc.environment if mc.environment != null else main.get_viewport().world_3d.environment
	if env == null:
		for w in main.get_children():
			if w is WorldEnvironment:
				env = (w as WorldEnvironment).environment
	if env != null:                                    # the match's light and tone; its background is a canvas layer this view does not have
		env = env.duplicate() as Environment
		env.background_mode = Environment.BG_COLOR
		env.background_color = PitBackdrop.BACK_COLOUR
		cam.environment = env
	sub.add_child(cam)
	cam.current = true
	frame()


func large(parent: Node, wide: int) -> SubViewport:
	## The same view once more, sharp, for the enlarged map (EndMapView): its own small-lived viewport under `parent`, two frames, freed with it.
	while not settled:                                 # (the monitor's own second picture first: both hold the count screens)
		await get_tree().process_frame
		if not is_instance_valid(parent):
			return null
	var v := SubViewport.new()
	wide = clampi(wide, sub.size.x, LARGE)
	v.size = Vector2i(wide, roundi(wide * SHAPE))
	v.world_3d = sub.world_3d
	v.gui_disable_input = true
	v.msaa_3d = Viewport.MSAA_DISABLED if Scenery.ios_safe() else Viewport.MSAA_2X
	v.positional_shadow_atlas_size = sub.positional_shadow_atlas_size
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var c := cam.duplicate() as Camera3D
	v.add_child(c)
	parent.add_child(v)
	c.current = true
	var vc = main.get("vat_count")
	if vc != null:
		vc.hold_counts(true)
	for i in range(4):
		if i == 2 and is_instance_valid(v):
			v.render_target_update_mode = SubViewport.UPDATE_ONCE
		await get_tree().process_frame
	if vc != null and is_instance_valid(vc):
		vc.hold_counts(false)
	return v if is_instance_valid(v) else null


func frame() -> void:
	## The whole map - every platform's rim and tower top, the fallen ones' places too - fills the picture from the start view's angle.
	var pts := PackedVector3Array()
	for n in main.sim.nodes:
		var p: Vector3 = n["pos"]
		for k in range(16):
			var a := TAU * k / 16.0
			pts.append(p + Vector3(cos(a), 0.0, sin(a)) * Board3.BOX_RIM)
		pts.append(p + Vector3(0.0, Board3.TOWER, 0.0))
	var pitch := deg_to_rad(float(main._base_pitch))
	var back := Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, main.cam_yaw)
	var basis := Basis.looking_at(-back, Vector3.UP)
	var half := tan(deg_to_rad(cam.fov * 0.5)) * (1.0 - 2.0 * EDGE)
	var aspect := 1.0 / SHAPE
	# exact: a point is inside when |x| <= half * depth, for each of the four sides; the sides meet at the nearest camera that fits
	var inv := basis.inverse()
	var hi := Vector2(-INF, -INF)
	var lo := Vector2(-INF, -INF)
	var h := Vector2(half * aspect, half)
	for q in pts:
		var v: Vector3 = inv * q
		hi = hi.max(Vector2(v.x, v.y) + h * v.z)
		lo = lo.max(-Vector2(v.x, v.y) + h * v.z)
	var z := maxf((hi.x + lo.x) / (2.0 * h.x), (hi.y + lo.y) / (2.0 * h.y))
	cam.transform = Transform3D(basis, basis * Vector3((hi.x - lo.x) / 2.0, (hi.y - lo.y) / 2.0, z))


func _shoot() -> void:
	var vc = main.get("vat_count")
	if vc != null:
		vc.hold_counts(true)
	var tree := get_tree()
	await tree.process_frame
	await tree.process_frame
	sub.render_target_update_mode = SubViewport.UPDATE_ONCE
	await tree.create_timer(SETTLE).timeout
	sub.render_target_update_mode = SubViewport.UPDATE_ONCE
	await tree.process_frame
	await tree.process_frame
	settled = true
	if vc != null and is_instance_valid(vc):
		vc.hold_counts(false)
