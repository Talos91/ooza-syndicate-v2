class_name Life44
## LIFE PASS (round 03, Daniele LOCKED 2026-12-03 "Yes, lock and build"; References/UI direction 2026-12 - 3.0 remake/
## round-03-life/BUILD-HANDOFF-LIFE.md): the pieces that give the 44 pt menu its pictures, on top of Kit45's KEY44 / GOLD44.
##   card(btn, tex, ...)       a picture card: the key face, the picture inset 3 pt (rounded 4.5 pt, centred cover crop, the
##                             bottom ~55 % darkened for the label), the S3 bronze
##                             ring again over the edge, and the key's own SELECTED lamp + glow back on top (rule 6).
##   inset(st, tex, ...)       a small value picture on a key (map shot, setting crop, army avatar), rounded, no shade.
##   avatar(st, f, ...)        a faction avatar with its ring in the faction colour (PROFILE's faction rows).
##   glow_dot / pips / dots    the COLOUR dot with its soft glow, the AI LEVEL pips, the rival's faction dots.
##   gold(btn)                 the gold primary's life: a soft diagonal shimmer sweep (1.2 s, every 4 s), press = 96 % in 80 ms.
##   vesk(m, st, ...)          Dr. Vesk's line in place of the hint (teal DR. VESK + one Rajdhani 14 line); copy in VESK.
## Art: tools/prep_life44.py (map shots -> assets/maps4/thumbs/<id>-shot.webp, heroes -> assets/ui/life44/).

const DIR := "res://assets/ui/life44/"
const RING_TOP := Color8(222, 170, 100, 235)       # the S3 bronze ring (lifepass.py ring())
const RING_BOT := Color8(140, 96, 52, 235)
const SHADE := Color8(6, 10, 12)
const PIPS_ON := Color("46d6e6")
const PIPS_OFF := Color8(52, 62, 66)

## Dr. Vesk's lines (placeholder copy, Daniele's call later): ONE table, keyed by page.
const VESK := {
	"setup": "\"Pick a map. Any map. They all end in goo.\"",
	"room": "\"Your rival is ready. Are you?\"",
	"room_wait": "\"Share the code. I'll keep the vats warm.\"",
	"home": "\"Quotas are up 4 %. Morale is optional.\"",
	"join": "\"Four letters. Even you can count to four.\"",
	"delete": "\"HR will be thrilled. Paperwork is eternal.\"",               # round 04 (OLD-05)
	"factions": "\"Choose wisely. Or quickly. Quickly is cheaper.\"",          # round 04 (OLD-06)
	"win": "\"Adequate. Barely. Do it again.\"",                               # round 04 (OLD-08)
	"loss": "\"A learning experience. Mostly for them.\"",                     # round 04 (OLD-09)
	"draw": "\"Nobody wins. The paperwork doubles.\"",
	"pause": "\"Take your time. The goo won't.\"",
}

## Part 2 (HOME + 9 screens, Daniele LOCKED 2026-12-03): the skill keys use the armies43 skill art (already in the pack).
const SKILL_FILE := {"fog": "FOG-OF-WAR"}


static func skill_tex(id: String) -> Texture2D:
	## ARMIES: a skill's armies43 icon (SKILL-<NAME>.png), the ultimate's ICON-OVERDRIVE.png; null when it has none.
	if id == "overdrive":
		return UiKit.tex("res://assets/ui/armies43/ICON-OVERDRIVE.png")
	var p := "res://assets/ui/armies43/SKILL-%s.png" % str(SKILL_FILE.get(id, id.to_upper().replace("_", "-")))
	return UiKit.tex(p) if ResourceLoader.exists(p) else null


static func campaign_tex() -> Texture2D:
	return UiKit.tex(DIR + "campaign_vex.webp")


static func hero_tex(f: String) -> Texture2D:
	return UiKit.tex(DIR + "hero_%s.webp" % (f if UiKit.ACCENTS.has(f) else "vex"))


static func avatar_tex(f: String) -> Texture2D:
	return UiKit.tex(DIR + "avatar_%s.webp" % (f if UiKit.ACCENTS.has(f) else "vex"))


static func army_tex(f: String, slot_pt: float) -> Texture2D:
	## Rule 3: slots <= 40 pt use the AVATAR, bigger cards the hero.
	return avatar_tex(f) if slot_pt <= 40.0 else hero_tex(f)


# ------------------------------------------------------------------ shaders (built once)
static var _pic_sh: Shader
static var _ring_sh: Shader
static var _shim_sh: Shader


static func _pic_shader() -> Shader:
	if _pic_sh == null:
		_pic_sh = Shader.new()
		_pic_sh.code = """shader_type canvas_item;
uniform vec2 box_px = vec2(100.0);
uniform float radius_px = 8.0;
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_off = vec2(0.0);
uniform float shade = 0.0;
uniform vec4 shade_col : source_color = vec4(0.024, 0.039, 0.047, 1.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV * uv_scale + uv_off);
	if (shade > 0.5) {
		float t = max(0.0, (UV.y - 0.45) / 0.55);
		c.rgb = mix(c.rgb, shade_col.rgb, 0.92 * pow(t, 1.3));
	}
	vec2 p = (UV - 0.5) * box_px;
	vec2 q = abs(p) - (box_px * 0.5 - vec2(radius_px));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius_px;
	c.a *= clamp(0.5 - d, 0.0, 1.0);
	COLOR = c;                                     // (COLOR in fragment() already holds the texture: never multiply twice)
}"""
	return _pic_sh


static func _ring_shader() -> Shader:
	if _ring_sh == null:
		_ring_sh = Shader.new()
		_ring_sh.code = """shader_type canvas_item;
uniform vec2 box_px = vec2(100.0);
uniform float radius_px = 12.0;
uniform float width_px = 2.0;
uniform vec4 top : source_color = vec4(0.87, 0.67, 0.39, 0.92);
uniform vec4 bot : source_color = vec4(0.55, 0.38, 0.2, 0.92);
void fragment() {
	vec2 p = (UV - 0.5) * box_px;
	vec2 q = abs(p) - (box_px * 0.5 - vec2(radius_px));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius_px;
	float a = clamp(0.5 - d, 0.0, 1.0) * clamp(0.5 + d + width_px, 0.0, 1.0);
	vec4 c = mix(top, bot, clamp((UV.y - 0.15) / 0.7, 0.0, 1.0));
	COLOR = vec4(c.rgb, c.a * a);
}"""
	return _ring_sh


static func _shim_shader() -> Shader:
	if _shim_sh == null:
		_shim_sh = Shader.new()
		_shim_sh.code = """shader_type canvas_item;
uniform vec2 box_px = vec2(100.0);
uniform float radius_px = 12.0;
uniform float pt_px = 2.0;
uniform float period = 4.0;
uniform float sweep = 1.2;
uniform float phase_override = -1.0;
void fragment() {
	float ph = phase_override >= 0.0 ? phase_override : mod(TIME, period) / sweep;
	float a = 0.0;
	if (ph <= 1.0) {
		vec2 p = UV * box_px;
		float bx = (ph * 1.6 - 0.3) * box_px.x;
		float o = p.x - (bx + box_px.y * 0.5 - p.y);
		a = 0.29 * max(0.0, 1.0 - abs(o) / (30.0 * pt_px));
	}
	vec2 p2 = (UV - 0.5) * box_px;
	vec2 q = abs(p2) - (box_px * 0.5 - vec2(radius_px));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius_px;
	COLOR = vec4(1.0, 0.98, 0.88, a * clamp(0.5 - d, 0.0, 1.0));
}"""
	return _shim_sh


# ------------------------------------------------------------------ pictures
static func _cover(tr: TextureRect, t: Texture2D, box: Vector2, radius_px: float, shade: bool, focus := Vector2(0.5, 0.5)) -> void:
	## The centred cover crop + rounded mask (+ the label shade) of a picture in a box (px).
	tr.texture = t
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = _pic_shader()
	var sc := Vector2.ONE
	if t != null and box.x > 0.0 and box.y > 0.0:
		var ta := float(t.get_width()) / maxf(1.0, float(t.get_height()))
		var ba := box.x / box.y
		if ta > ba:
			sc.x = ba / ta
		else:
			sc.y = ta / ba
	mat.set_shader_parameter("box_px", box)
	mat.set_shader_parameter("radius_px", radius_px)
	mat.set_shader_parameter("uv_scale", sc)
	mat.set_shader_parameter("uv_off", (Vector2.ONE - sc) * focus)
	mat.set_shader_parameter("shade", 1.0 if shade else 0.0)
	tr.material = mat


static func retex(tr: TextureRect, t: Texture2D) -> void:
	## A picture that arrives later (the menu's thumbnail queue): the same crop, mask and shade, recomputed for `t`.
	var mat := tr.material as ShaderMaterial
	if mat == null:
		tr.texture = t
		return
	_cover(tr, t, mat.get_shader_parameter("box_px"), float(mat.get_shader_parameter("radius_px")), float(mat.get_shader_parameter("shade")) > 0.5)


static func ring(parent: Control, r: Rect2, u: float, top := RING_TOP, bot := RING_BOT, radius_pt := 6.0) -> Control:
	## The bronze (or faction) ring over a rect (px, in `parent`), 1 pt wide, radius 6 pt.
	var c := ColorRect.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = r.position
	c.size = r.size
	var mat := ShaderMaterial.new()
	mat.shader = _ring_shader()
	mat.set_shader_parameter("box_px", r.size)
	mat.set_shader_parameter("radius_px", radius_pt * u)
	mat.set_shader_parameter("width_px", maxf(1.0, 1.0 * u))
	mat.set_shader_parameter("top", top)
	mat.set_shader_parameter("bot", bot)
	c.material = mat
	parent.add_child(c)
	return c


static func card(b: Kit45.Btn, t: Texture2D, shade := true, focus := Vector2(0.5, 0.5), lift := false) -> TextureRect:
	## Rule 1: the picture card (no goo pool: rule 2 struck, Daniele 2026-12-03 "doesn't look good") over a KEY44 key `b` (its label empty). Children of the key, so they
	## follow its press. The key's SELECTED lamp + glow are drawn again on top (rule 6: the selected state unchanged).
	var u := b.u
	var inner := Rect2(b.art.position + Vector2(3, 3) * u, b.art.size - Vector2(6, 6) * u)
	var kc := PageI5.card_k(b.art.size, u) if HudI5.on() else 0.0   # TEST (--hud-i5): one copper rim, the picture cut to its inside
	if kc > 0.0:
		inner = b.art.grow(-(PageI5.CARD_RIM - 1.0) * kc)
	elif lift:                                          # round 04: a selected card leaves its bottom 7 pt so the lamp shows
		inner.size.y -= 7.0 * u
	var tr := TextureRect.new()
	tr.position = inner.position
	tr.size = inner.size
	_cover(tr, t, inner.size, (PageI5.CARD_R - PageI5.CARD_RIM + 1.0) * kc if kc > 0.0 else 4.5 * u, shade, focus)
	b.add_child(tr)
	if kc <= 0.0:
		ring(b, Rect2(b.art.position, b.art.size - Vector2(0, 7.0 * u if lift else 0.0)), u)
	var lamp := Lamp.new()
	lamp.b = b
	lamp.position = Vector2.ZERO
	lamp.size = b.size
	b.add_child(lamp)
	return tr


static func unit_card(b: Kit45.Btn, f: String, k: float, at := Vector2(0.5, 0.70), jump := false, lift := false) -> HomeUnit:
	## A picture card with the living unit in it (2026-12-26): the pages' cavern, the unit in its own colour at `k` pt per art px (the same k for
	## every army: some are small, some tall), standing at `at` (shares of the picture). jump: it was picked just now.
	var tr := card(b, UiKit.tex(UiKit.PAGES_ROOM), true, Vector2(0.5, 0.8), lift)
	tr.self_modulate = Color(0.75, 0.75, 0.75)
	var u := HomeUnit.boxed(b, Rect2(tr.position, tr.size), f, at, k * b.u)
	b.move_child(u.get_parent(), tr.get_index() + 1)     # under the ring and the lamp
	if jump:
		u.chosen()
	return u


static func inset(st: Kit45.Stage, t: Texture2D, x: float, y: float, w: float, h: float, radius_pt := 4.5, focus := Vector2(0.5, 0.5)) -> TextureRect:
	## A small value picture (map shot, setting crop, avatar) on a key: rounded, cover-cropped, no shade.
	var r := st.R(x, y, w, h)
	var tr := TextureRect.new()
	tr.position = r.position
	tr.size = r.size
	_cover(tr, t, r.size, radius_pt * st.u, false, focus)
	st.add_child(tr)
	return tr


static func chosen_frame(st: Kit45.Stage, x: float, y: float, w: float, h: float, f: String) -> void:
	## THE SELECTED ARMY (Daniele's round, 2026-12-26: it must be obvious): a thick bright frame in the army's colour, with a glow.
	var col: Color = Rules.FACTIONS[f][1]
	var p := Panel.new()
	p.name = "ChosenFrame"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.draw_center = false                          # (else the glow would lie over the unit)
	s.border_color = col.lightened(0.35)
	s.set_border_width_all(roundi(3.0 * st.u))
	s.set_corner_radius_all(roundi(7.0 * st.u))
	s.shadow_color = Color(col, 0.55)
	s.shadow_size = roundi(7.0 * st.u)
	p.add_theme_stylebox_override("panel", s)
	var r := st.R(x, y, w, h)
	p.position = r.position
	p.size = r.size
	st.add_child(p)


static func avatar(st: Kit45.Stage, f: String, x: float, y: float, d: float) -> void:
	## A faction avatar (d pt square) with its ring in the faction colour (lifepass.py life_profile()).
	var col: Color = UiKit.accent(f)
	var rad := d / 2.0 if HudI5.on() else 6.0            # TEST (--hud-i5): round, as in ARMIES
	inset(st, avatar_tex(f), x, y, d, d, rad)
	ring(st, st.R(x, y, d, d), st.u, Color(col, 0.92), Color(col.darkened(0.5), 0.92), rad)


static func glow_dot(st: Kit45.Stage, cx: float, cy: float, r: float, col: Color) -> void:
	## The COLOUR value: the seat dot with a soft glow and a cream rim.
	var d := GlowDot.new()
	d.col = col
	d.u = st.u
	d.r = r
	var rr := st.R(cx - r * 3.0, cy - r * 3.0, r * 6.0, r * 6.0)
	d.position = rr.position
	d.size = rr.size
	st.add_child(d)


static func dots(st: Kit45.Stage, x: float, cy: float, cols: Array, r := 4.0, step := 13.0) -> void:
	## A row of plain dots (AI LEVEL pips, the rival's faction colours), the first centred at x.
	var d := Dots.new()
	d.cols = cols
	d.u = st.u
	d.r = r
	d.step = step
	var rr := st.R(x - r, cy - r, step * maxf(0.0, cols.size() - 1.0) + r * 2.0, r * 2.0)
	d.position = rr.position
	d.size = rr.size
	st.add_child(d)


static func pips(st: Kit45.Stage, x: float, cy: float, level: int) -> void:
	## Rule 4: AI LEVEL = 5 pips, teal filled up to the level (1..5).
	var cols := []
	for i in range(5):
		cols.append(PIPS_ON if i < level else PIPS_OFF)
	dots(st, x, cy, cols)


static func gold(b: Kit45.Btn, phase := -1.0) -> void:
	## Rule 5: the gold primary's shimmer (a soft diagonal sweep, 1.2 s, every 4 s; `phase` >= 0 freezes it for shots) and
	## its press (scale 96 %, 80 ms, about its centre). No goo on gold.
	if phase < 0.0:
		for arg in OS.get_cmdline_user_args():          # shots: --life-phase=<0..1> freezes the sweep there
			if arg.begins_with("--life-phase="):
				phase = float(arg.substr(13))
	var c := ColorRect.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = b.art.position
	c.size = b.art.size
	var mat := ShaderMaterial.new()
	mat.shader = _shim_shader()
	mat.set_shader_parameter("box_px", b.art.size)
	mat.set_shader_parameter("radius_px", 80.0 * minf(b.u / 3.0, b.art.size.y / 204.0) if HudI5.on() else 6.0 * b.u)   # (the painted key is rounder)
	mat.set_shader_parameter("pt_px", b.u)
	mat.set_shader_parameter("phase_override", phase)
	c.material = mat
	c.name = "Shimmer"
	b.add_child(c)
	b.pivot_offset = b.size / 2.0
	b.set_meta("press_own", true)                      # J4: its own press below, not Juice's
	b.button_down.connect(func(): _press(b, 0.96))
	b.button_up.connect(func(): _press(b, 1.0))
	if "--life-press" in OS.get_cmdline_user_args():      # shots: the pressed frame (PRESSED face at 96 %)
		b.lock_state = "PRESSED"
		b.scale = Vector2(0.96, 0.96)


static func _press(b: Control, s: float) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(s, s), 0.08)


static func overlay(parent: Control, area: Vector2, m = null, dim_a := 0.65) -> Kit45.Stage:
	## Round 04: a full-screen dim (black ~65 %, swallows taps) + a wide 44 stage over `parent`, for the screens drawn
	## without the Menu (the privacy notice, the fullscreen gate, the match cards). `m` = the font-floor host (or null).
	if dim_a > 0.0:
		var dim := ColorRect.new()
		dim.color = Color(0.016, 0.024, 0.031, dim_a)
		dim.position = Vector2(-200, -200)
		dim.size = area + Vector2(400, 400)
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		dim.set_meta("modal", true)                    # (menu_key_probe: what is under it is not measured)
		parent.add_child(dim)
	var st := Kit45.Stage.new()
	st.setup(m, area, true)
	parent.add_child(st)
	if dim_a > 0.0:                                    # J4 slice 4: a modal (privacy notice, fullscreen gate) fades in and rises
		Juice.enter_sheet(parent.get_child(parent.get_child_count() - 2), st, "")
	return st


static func t44(st: Kit45.Stage, x: float, y: float, w: float, t: String, pt: float, col: Color, head := false, align := 0,
		mid := false, lines := 1) -> Kit45.Txt:
	## Menu._t44 for the screens without a Menu: (x, y) = the top of the line (mid: its middle); align 0 / 1 centre / 2 right.
	var h := pt * 1.45 * lines
	var y0 := y - h / 2.0 if mid else y - pt * 0.2
	var x0 := x - w / 2.0 if align == 1 else (x - w if align == 2 else x)
	return st.txt(t, x0, y0, w, h, pt, col, head, align, lines)


static func panel(st: Kit45.Stage, x: float, y: float, w: float, h: float, title: String, sub := "") -> void:
	## Pattern A's PANEL44 (it swallows its own taps) with the title (Russo 17) and the teal sub-line.
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	var r := st.R(x, y, w, h)
	box.position = r.position
	box.size = r.size
	st.add_child(box)
	st.piece("PANEL44", x, y, w, h)
	if title != "":
		t44(st, x + 16.0, y + 12.0, w - 32.0, title, 17.0, Kit45.INK44, true)
	if sub != "":
		t44(st, x + 16.0, y + 34.0, w - 32.0, sub, 12.0, Kit45.TEAL44)


static func vesk(menu, st: Kit45.Stage, x: float, y: float, w: float, key: String) -> void:
	## Rule 7: Dr. Vesk's line in place of the hint - teal DR. VESK (Rajdhani 11) over one Rajdhani 14 line.
	menu._t44(st, x, y + 3.0, w, "DR. VESK", 11.0, Kit45.TEAL44)
	menu._t44(st, x, y + 18.0, w, str(VESK.get(key, "")), 14.0, Kit45.INK44)


# ------------------------------------------------------------------ nodes
class Lamp extends Control:
	## The key's SELECTED lamp + glow masks, drawn again over its picture (rule 6).
	var b: Kit45.Btn

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if b != null:
			b.draw.connect(queue_redraw)                 # pressed / let go

	func _draw() -> void:
		if b != null and (b.state() == "SELECTED" or (HudI5.on() and PageI5.card_k(b.art.size, b.u) > 0.0)):   # (a card's one rim, lit or not)
			Kit45.draw_part(self, b.fam, b.key, b.state(), b.art, b.u, {}, -1.0, b.a6, true)


class GlowDot extends Control:
	var col := Color.WHITE
	var u := 1.0
	var r := 7.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		for i in range(6):                            # the soft glow (2.2 r, fading out)
			var rr := r * u * (2.2 - i * 0.2)
			draw_circle(c, rr, Color(col, 0.07))
		draw_circle(c, r * u, Color("f2e6d0"))
		draw_circle(c, r * u - maxf(1.0, u), col)


class Dots extends Control:
	var cols := []
	var u := 1.0
	var r := 4.0
	var step := 13.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in range(cols.size()):
			draw_circle(Vector2((r + step * i) * u, r * u), r * u, cols[i])
