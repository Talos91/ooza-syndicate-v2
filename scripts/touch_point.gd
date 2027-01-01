class_name TouchPoint
extends RefCounted
## THE ONE PLACE WHERE A PRESS BECOMES A POINT ON THE BOARD (touch-offset, Daniele 2027-01-02, real phones: "the touch point to drag
## units from a vat was not where the vat appeared on screen").
## The board is drawn through an off-centre lens: Board3.apply_shift moves the whole picture by main.pit_shift to centre it between the
## HUD parts. Camera3D.unproject_position knows that lens; Camera3D.project_ray_normal does not (Godot 4.6.1, Projection.
## get_viewport_half_extents: "assumes a symmetrical frustum ... no offset / skew"), so a press was read beside the spot it was drawn
## at, by exactly the shift - another one on every map and screen. ground() goes back through the same matrix the picture goes out with.
## watch() runs during a match: the sizes the 3D is drawn at, the sizes picking counts in and the window must agree; if not they are set
## right in the same frame and one line says what was wrong (sizes only, nothing about the player).

const CHECK_S := 0.5                  # s between two looks at the page's own canvas (the engine's sizes are looked at every frame)
const MAX_LINES := 8                  # lines per match, so a phone that keeps flipping cannot flood the log

static var fixes := 0                 # mismatches put right since the match began (tests)
static var last_line := ""
static var _t := 0.0
static var _hold := 0.0
static var _page := ""                # the page's last reported fault


static func ground(cam: Camera3D, screen: Vector2) -> Vector3:
	## The ground point (y = 0) DRAWN at screen point `screen`; Vector3.INF when that line never meets the ground.
	if cam == null or not cam.is_inside_tree():
		return Vector3.INF
	var vp := cam.get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return Vector3.INF
	var m := cam.get_camera_projection()
	var ndc := Vector2(screen.x / vp.x * 2.0 - 1.0, 1.0 - screen.y / vp.y * 2.0)
	var xf := cam.get_camera_transform()
	var d := xf.basis * Vector3((ndc.x + m.z.x) / m.x.x, (ndc.y + m.z.y) / m.y.y, -1.0)   # (m.z.xy = the lens shift)
	if absf(d.y) < 0.0001 * d.length():
		return Vector3.INF
	return xf.origin + d * (-xf.origin.y / d.y)


static func reset() -> void:
	fixes = 0
	last_line = ""
	_t = 0.0
	_hold = 0.0
	_page = ""


static func watch(main: Node, dt: float) -> bool:
	## Every frame of a match, before anything is picked. True when something was wrong (and has been put right).
	var root: Viewport = main.get_viewport()
	_t -= dt
	_hold -= dt
	if _t <= 0.0:
		_t = CHECK_S
		_page_check(root)
	var rs := RenderScale.current
	if rs == null or not is_instance_valid(rs) or rs.sub == null:
		return false                                  # no second picture: the engine draws and picks in the window itself
	var wrong := rs.mismatch()
	if wrong == "" or _hold > 0.0:
		return false
	_say(wrong, root)
	rs._resize()
	_hold = 1.0 if rs.mismatch() != "" else 0.0       # (something no new size cures: looked at once a second, not every frame)
	fixes += 1
	main._on_resized()                                # the camera and the HUD are fitted to the right size again
	return true


static func _page_check(root: Viewport) -> void:
	## The page: the canvas the browser shows against the window the game believes in. The engine follows the canvas by itself every
	## frame, so there is nothing to set here; a difference that stays is only reported.
	if not OS.has_feature("web") or not Engine.has_singleton("JavaScriptBridge"):
		return
	var f := str(JavaScriptBridge.eval("(()=>{const c=document.getElementById('canvas');if(!c)return'';const g=c.getContext('webgl2');return [c.width,c.height,g?g.drawingBufferWidth:c.width,g?g.drawingBufferHeight:c.height].join(',')})()", true)).split(",")
	if f.size() != 4:
		return
	var win := Vector2i(root.get_window().size)
	var bad := ""
	if Vector2i(int(f[0]), int(f[1])) != win:
		bad = "page canvas %sx%s" % [f[0], f[1]]
	elif f[2] != f[0] or f[3] != f[1]:                # (a phone short of memory may give a smaller picture than the canvas asks for)
		bad = "page picture %sx%s of %sx%s" % [f[2], f[3], f[0], f[1]]
	if bad != _page:
		_page = bad
		if bad != "":
			_say(bad, root)


static func _say(what: String, root: Viewport) -> void:
	var rs := RenderScale.current
	last_line = "TOUCHGUARD %s | window %s view %s 3D %s" % [what, root.get_window().size, Vector2i(root.get_visible_rect().size),
			"%s as %s" % [rs.sub.size, rs.sub.size_2d_override] if rs != null and is_instance_valid(rs) and rs.sub != null else "direct"]
	if fixes <= MAX_LINES:
		print(last_line)
