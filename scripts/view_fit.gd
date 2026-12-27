class_name ViewFit
## THE VIEWPORT RULE (📱 foldables 2026-12-14; the numbers and the why: rules.gd "VIEWPORT RULE"; doc docs/VIEWPORT-RULE.md).
## One rule for every screen, from its size in CSS px (= pt) only: is it playable (state), how big the HUD is (hud_k), and how far the
## map's start camera stands (board_dist). Used by UiKit.hud_k (every HUD piece), Hud12.px / zones (HUD P1), main._fit_camera (the
## map) and mirrored by web/fullscreen-gate.js (the TURN / OPEN overlays). tests/test_viewports.gd sweeps it.

const PLAY := "play"
const ROTATE := "rotate"                          # an upright phone: TURN YOUR PHONE SIDEWAYS
const SMALL := "small"                            # a cover screen too small to play: SCREEN TOO SMALL (unfold)
const BAR_GAP_PT := 10.0                          # pt kept between the top bar and the keys


static func state(css: Vector2) -> String:
	## css = the screen's width x height in CSS px as held (portrait or landscape).
	if css.x <= 0.0 or css.y <= 0.0:
		return PLAY
	if css.y / css.x > Rules.VIEW_PORTRAIT_MAX:
		return ROTATE
	if css.x < Rules.VIEW_MIN_W_PT or css.y < Rules.VIEW_MIN_H_PT:
		return SMALL
	return PLAY


static func top_half_need_pt() -> float:
	## Half the width (pt, at k = 1) the HUD's top row needs: the centred bar + the gap + the two keys (SOUND, PAUSE) at the right edge.
	if HudI5.on():
		return (HudI5.PORTRAIT[1].end.x - HudI5.SCREEN.x / 2.0) / 3.0 + BAR_GAP_PT + HudI5.KEY_EDGE + 2.0 * HudI5.KEY + HudI5.KEY_GAP
	if HudP1.on():
		return HudP1.BAR.x / 2.0 + BAR_GAP_PT + HudP1.KEY_EDGE + 2.0 * HudP1.KEY + HudP1.KEY_GAP
	return Hud12.NAV.x / 2.0 + BAR_GAP_PT + Hud12.EDGE + 2.0 * Hud12.KEY + Hud12.KEY_GAP


static func rail_need_pt() -> float:
	## The height (pt, at k = 1) the skill rail needs: its top + three plates + two gaps + a 4 pt foot.
	if HudI5.on():
		return HudI5.RAIL_END
	if HudP1.on():
		return HudP1.RAIL_Y + 3.0 * HudP1.PLATE.y + 2.0 * HudP1.RAIL_GAP + 4.0
	return Hud12.TOP + 3.0 * Hud12.PLATE.y + 2.0 * Hud12.RAIL_GAP + 4.0


static func face_half_need_pt() -> float:
	## Half the width (pt, at k = 1) where a growing HUD stops on big screens: 302 pt was the AI screens' outer edge (gone 2026-12-25);
	## kept, so no foldable's HUD changes size. The unit portraits (240 pt) always have their full width there.
	return 302.0 + HudP1.FACE_GAP + HudP1.KEY_EDGE + 2.0 * HudP1.KEY + HudP1.KEY_GAP


static func hud_k(css: Vector2, ins_pt: Vector4 = Vector4.ZERO) -> float:
	## The HUD's ONE factor: from the short side (UiKit.hud_k_for), never more than the room - the top row across the width (centred
	## on the screen, so the wider side inset counts twice) and the skill rail down the height - and never under VIEW_HUD_K_MIN.
	## Where the unit portraits have their full width at phone size or bigger (k >= 1), the HUD stops growing where they still do;
	## narrower screens make the portraits narrower (HudP1.face_over) instead of shrinking the whole HUD for them.
	var k := UiKit.hud_k_for(minf(css.x, css.y))
	var half_w := css.x / 2.0 - maxf(ins_pt.x, ins_pt.z)
	var h := css.y - ins_pt.y - ins_pt.w
	k = minf(k, minf(half_w / top_half_need_pt(), h / rail_need_pt()))
	var k_face := half_w / face_half_need_pt()
	if HudP1.on() and k > 1.0 and k_face >= 1.0:
		k = minf(k, k_face)
	return maxf(k, Rules.VIEW_HUD_K_MIN)


static func fit_k(view: Rect2, pit: Rect2) -> float:
	## How many times too big the start view is for the pit (<= 1 = it fits with VIEW_FIT_MARGIN to spare).
	if pit.size.x <= 0.0 or pit.size.y <= 0.0:
		return 1.0
	return maxf(view.size.x / (pit.size.x * Rules.VIEW_FIT_MARGIN), view.size.y / (pit.size.y * Rules.VIEW_FIT_MARGIN))


static func board_dist(place: Callable, measure: Callable, pit: Rect2, base: float) -> float:
	## The Board3 start camera's distance: the locked `base` (lab4's CAM_DIST) unless the start view (`measure` = Board3.view_rect at
	## the distance `place(d)` set) overflows the pit - then backed off until it fits. Never closer than `base`: a phone that fits
	## today keeps exactly today's picture.
	var d := base
	for i in range(6):
		place.call(d)
		var k := fit_k(measure.call(), pit)
		if k <= 1.0005:
			break
		d *= k * 1.002
	place.call(d)
	return d
