class_name Board3
## OOZE 3.0 BOARD: the one fixed start camera and the ZOOM BOX every 3.0 map (MapPool.POOL3, group Z) is built into
## (plan 05 Handoff/handoffs/3.0-ARCHITECTURE-PLAN 2026-11-27.md section 2.3; owner: the map worker, WP2).
## Kept out of rules.gd so the map worker and the rules worker never share a file.
##
## CAMERA: yaw 0, pitch CAM_PITCH, distance CAM_DIST, aimed CAM_AIM_Z m (+z, towards the viewer) off the map frame's centre
## (layout 0, 0 = the generator's frame point (80, 40)). Start values = lab4's locked camera (the lab4 locked camera, Daniele's
## phone test of lab3: "the maps need to be buildt at zoom in target").
## BOX: the ground a platform RIM (BOX_RIM = the owner band's outer edge, Rules.R + 0.14) may reach at that camera and still show
## inside main.pit_rect() (HUD columns, top band, bottom strip and side safe areas out) on BOTH reference phones (844 x 390 pt with
## 47 pt notch insets; 812 x 375 pt with 44 pt): a trapezoid in metres from the frame centre, +z towards the viewer (the map's +y):
## far edge z = BOX_FAR_Z (half-width BOX_FAR_HALF_W), near edge z = BOX_NEAR_Z (half-width BOX_NEAR_HALF_W), linear between;
## the far edge also keeps a 7.5 m tower on its platform in view.
##
## THE BOX IS A HARD CHECK IN THREE PLACES:
##   1. the generator (References/Ooze Syndicate maps 3.0/generator/maps3.py) reads these lines and refuses a map outside (exit 2);
##   2. the bake stamps frame.box = BOX_ID; tests/test_maps4.gd fails a pooled map whose stamp differs or whose rim leaves the box;
##   3. tests/box_probe.gd re-measures the box on both phones and fails when it is smaller than these constants.
## Change any number below -> change BOX_ID -> re-run box_probe, re-bake every Z map (maps3.py --game=<clone>), run test_maps4.
## Measured 2026-11-27 by tests/box_probe.gd at R 7.6 (BOX_R), numbers in the WP2 report (worker-reports 2026-11/wp2-maps-report.md).
## Re-measured 2026-11-30 (0.30.1) in the NO-LEFT-HUD pit (pit_pt below; style round 12: no left column, notch left, map 692 / 715 pt
## wide): tests/box_probe.gd ... pit=board3 on 812 x 375 and 852 x 393; report worker-reports 2026-11/maps12-report.md.

const BOX_ID := "b3-r76-p45-d745-nl1"   # changes whenever any constant below changes
const BOX_R := 7.6                    # the platform radius the box was measured for (test_maps4: must equal Rules.R)
const CAM_PITCH := 45.0
const CAM_DIST := 74.5
const CAM_AIM_Z := 0.4                # lab4's aim kept (probe at R 7.6: each phone's own centring aim 1.37 / 0.98); the box below = the overlap
const BOX_RIM := 7.74                 # BOX_R + 0.14 (Look.RIM_OUT at R 7.6)
const BOX_FAR_Z := -29.7            # probe 2026-11-30 (no-left-HUD pit, pit=board3) from aim 0.4: -29.76 (812 x 375) / -30.76 (852 x 393); the far edge is set by the tower top
const BOX_NEAR_Z := 29.6            # probe: 29.63 / 29.63 (was 27.6 with the 16 pt bottom strip)
const BOX_FAR_HALF_W := 65.3       # probe: 65.33 / 66.24 at the far edge (was 52.6 with the left column)
const BOX_NEAR_HALF_W := 36.6      # probe: 36.70 / 36.94 at the near edge (was 30.5)
const TOWER := 7.5                    # the tallest tower the far edge keeps in view (main._fit_nodes)


static func half_w(z: float) -> float:
	## The box's half-width at depth z (linear from the far edge to the near edge).
	return BOX_FAR_HALF_W + (BOX_NEAR_HALF_W - BOX_FAR_HALF_W) * (z - BOX_FAR_Z) / (BOX_NEAR_Z - BOX_FAR_Z)


static func rim_margin(x: float, z: float, rim: float = BOX_RIM) -> float:
	## The worst margin in metres of a platform rim (radius `rim`, centre x, z from the frame centre) against the box:
	## >= 0 = inside. 24 points round the rim, as the generator checks.
	var worst := INF
	for k in range(24):
		var a := TAU * k / 24.0
		var px := x + rim * cos(a)
		var pz := z + rim * sin(a)
		worst = minf(worst, minf(minf(pz - BOX_FAR_Z, BOX_NEAR_Z - pz), half_w(pz) - absf(px)))
	return worst


static func pit_pt(screen_w_pt: float) -> Rect2:
	## The 0.30.1 pit (no left HUD column, style round 12 measurements.json map_rect_pt, notch left), in pt; the box below was
	## measured in it (tests/box_probe.gd pit=board3). Other widths: the nearer of the two measured phones, scaled by width.
	if screen_w_pt >= 832.0:
		return Rect2(62, 66, 715, 327)            # 852 x 393 cut-out left
	return Rect2(47, 66, 692, 309)                # 812 x 375 cut-out left


# VIEWPORT CENTRE (Daniele 2026-11-30: "the node should be aligned at the center of the blue square"; replaces the 11-27 screen
# centre for the MAP only, the top bar stays screen-centred): main._centre_on_pit() lens-shifts the Board3 camera (a frustum
# offset = the whole picture moved on screen, nothing re-projected) so view_rect() - the bounding box of every platform rim, tower
# top and shown count screen - is centred in main.pit_rect(). tests/box_probe.gd prints the offset and the four margins per map.
static var test_pit := Rect2()        # px; a probe's pit (box_probe pit=) instead of main.pit_rect(); empty = the game's


static func view_rect(m: Node) -> Rect2:
	## px: every node's rim (24 points at BOX_RIM, ground level), its tower top (TOWER) and every shown count screen (4 corners).
	var cam: Camera3D = m.cam
	var pts := PackedVector2Array()
	for n in m.sim.nodes:
		var p: Vector3 = n["pos"]
		for k in range(24):
			var a := TAU * k / 24.0
			pts.append(cam.unproject_position(p + Vector3(cos(a), 0.0, sin(a)) * BOX_RIM))
		pts.append(cam.unproject_position(p + Vector3(0.0, TOWER, 0.0)))
	var vc = m.get("vat_count")
	if vc != null:                                      # 0.30.5: the AI screens are the models' own glass (VatCount.screen_xform)
		for id in vc.screens:
			if not vc.screen_shown(id):
				continue
			var xf: Transform3D = vc.screen_xform(id)
			var sz: Vector2 = vc.screen_size(id)
			for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				pts.append(cam.unproject_position(xf * Vector3(k.x * sz.x * 0.5, k.y * sz.y * 0.5, 0.0)))
	var r := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		r = r.expand(q)
	return r


static func apply_shift(cam: Camera3D, shift_px: Vector2, vp_h: float) -> void:
	## Moves the whole picture by shift_px (x right, y down) with a frustum offset; Vector2.ZERO = the plain perspective camera.
	if shift_px == Vector2.ZERO:
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		return
	var size := 2.0 * cam.near * tan(deg_to_rad(cam.fov * 0.5))    # the perspective frustum's height at the near plane
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.size = size
	cam.frustum_offset = Vector2(-shift_px.x, shift_px.y) / vp_h * size
