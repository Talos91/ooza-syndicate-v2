class_name Life44
## LIFE PASS (round 03, Daniele LOCKED 2026-12-03 "Yes, lock and build"; References/UI direction 2026-12 - 3.0 remake/
## round-03-life/BUILD-HANDOFF-LIFE.md): the pieces that give the 44 pt menu its pictures, on top of Kit45's KEY44 / GOLD44.
##   card(btn, tex, ...)       a picture card: the key face, the picture inset 3 pt (rounded 4.5 pt, centred cover crop, the
##                             bottom ~55 % darkened for the label), the faction goo pool (faction cards only), the S3 bronze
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


static func card(b: Kit45.Btn, t: Texture2D, shade := true, goo_col := Color(0, 0, 0, 0), focus := Vector2(0.5, 0.5)) -> TextureRect:
	## Rule 1 (+ 2 with goo_col): the picture card over a KEY44 key `b` (its label empty). Children of the key, so they
	## follow its press. The key's SELECTED lamp + glow are drawn again on top (rule 6: the selected state unchanged).
	var u := b.u
	var inner := Rect2(b.art.position + Vector2(3, 3) * u, b.art.size - Vector2(6, 6) * u)
	var tr := TextureRect.new()
	tr.position = inner.position
	tr.size = inner.size
	_cover(tr, t, inner.size, 4.5 * u, shade, focus)
	b.add_child(tr)
	if goo_col.a > 0.0:
		var g := Goo.new()
		g.col = goo_col
		g.u = u
		g.k = clampf(inner.size.y / u / 110.0, 0.75, 1.0)
		g.position = inner.position
		g.size = inner.size
		b.add_child(g)
	ring(b, b.art, u)
	var lamp := Lamp.new()
	lamp.b = b
	lamp.position = Vector2.ZERO
	lamp.size = b.size
	b.add_child(lamp)
	return tr


static func inset(st: Kit45.Stage, t: Texture2D, x: float, y: float, w: float, h: float, radius_pt := 4.5, focus := Vector2(0.5, 0.5)) -> TextureRect:
	## A small value picture (map shot, setting crop, avatar) on a key: rounded, cover-cropped, no shade.
	var r := st.R(x, y, w, h)
	var tr := TextureRect.new()
	tr.position = r.position
	tr.size = r.size
	_cover(tr, t, r.size, radius_pt * st.u, false, focus)
	st.add_child(tr)
	return tr


static func avatar(st: Kit45.Stage, f: String, x: float, y: float, d: float) -> void:
	## A faction avatar (d pt square) with its ring in the faction colour (lifepass.py life_profile()).
	var col: Color = UiKit.accent(f)
	inset(st, avatar_tex(f), x, y, d, d, 6.0)
	ring(st, st.R(x, y, d, d), st.u, Color(col, 0.92), Color(col.darkened(0.5), 0.92))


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
	mat.set_shader_parameter("radius_px", 6.0 * b.u)
	mat.set_shader_parameter("pt_px", b.u)
	mat.set_shader_parameter("phase_override", phase)
	c.material = mat
	c.name = "Shimmer"
	b.add_child(c)
	b.pivot_offset = b.size / 2.0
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


static func vesk(menu, st: Kit45.Stage, x: float, y: float, w: float, key: String) -> void:
	## Rule 7: Dr. Vesk's line in place of the hint - teal DR. VESK (Rajdhani 11) over one Rajdhani 14 line.
	menu._t44(st, x, y + 3.0, w, "DR. VESK", 11.0, Kit45.TEAL44)
	menu._t44(st, x, y + 18.0, w, str(VESK.get(key, "")), 14.0, Kit45.INK44)


# ------------------------------------------------------------------ nodes
class Goo extends Control:
	## Rule 2: the faction goo pooled along the bottom of a picture card (static), with a soft glow; its bottom corners
	## follow the picture's 4.5 pt radius.
	var col := Color.WHITE
	var u := 1.0
	var k := 1.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _shape(grow: float) -> PackedVector2Array:
		var W := size.x
		var H := size.y
		var base := H - 5.0 * k * u
		var rad := 4.5 * u
		var pts := PackedVector2Array()
		var n := maxi(8, int(W / (2.0 * u)))
		for i in range(n + 1):
			var x := W * i / float(n)
			var bump := 2.2 * k * u * (sin(x / (11.0 * u)) * 0.6 + sin(x / (4.3 * u) + 1.7) * 0.4)
			pts.append(Vector2(x, minf(base - bump - grow, H - rad - 0.5 * u)))   # (never below the corner arcs: a simple polygon)
		for i in range(9):                           # the bottom-right corner, then the bottom-left
			var a := PI * 0.5 * i / 8.0
			pts.append(Vector2(W - rad + rad * cos(a), H - rad + rad * sin(a)))
		for i in range(9):
			var a := PI * 0.5 + PI * 0.5 * i / 8.0
			pts.append(Vector2(rad + rad * cos(a), H - rad + rad * sin(a)))
		return pts

	func _draw() -> void:
		var base := size.y - 5.0 * k * u
		for g in [3.0, 2.0, 1.0]:                     # the glow: three soft layers over the pool
			draw_colored_polygon(_shape(g * 1.6 * u), Color(col, 0.10))
		draw_colored_polygon(_shape(0.0), Color(col, 0.92))
		var q := maxf(0.6, k)
		for fl in [[0.18, 7.0], [0.63, 11.0], [0.86, 5.0]]:   # the drips
			var cx: float = size.x * float(fl[0])
			var ln: float = float(fl[1]) * k * u
			draw_rect(Rect2(cx - 2.5 * q * u, base - ln, 5.0 * q * u, ln + 1.0), Color(col, 0.92))
			draw_circle(Vector2(cx, base - ln), 3.5 * q * u, Color(col, 0.92))
		draw_line(Vector2(rad_x(), base + 1.2 * u), Vector2(size.x - rad_x(), base + 1.2 * u), Color(1, 1, 1, 0.35), maxf(1.0, u))

	func rad_x() -> float:
		return 4.5 * u


class Lamp extends Control:
	## The key's SELECTED lamp + glow masks, drawn again over its picture (rule 6).
	var b: Kit45.Btn

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if b != null and b.state() == "SELECTED":
			Kit45.draw_part(self, b.fam, b.key, "SELECTED", b.art, b.u, {}, -1.0, b.a6, true)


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
