class_name UiKit
extends RefCounted
## Alpha 21 UI pass - ONE visual language for every menu page (Daniele's screen system, 2026-09-28: "Alpha 20 UI
## Expansion", used as direction, in our neon cyber style; SCREEN-SYSTEM.md's tokens below). Sizes are 1280x720
## CANVAS units - what the shell pages lay out in - not Alpha 11's raw units (menu.gd's P() / K); the phone minimums
## (44 pt taps, 12.5 pt text) come from Menu's live viewport fit, so every piece keeps the same rules on phones.
##
## The building blocks (each adds itself to the menu's page, `m.content`, and returns the node):
##   btn(m, text, pos, dims, call, kind, f)    kind "primary" (solid accent, dark text - one per area) | "secondary"
##                                             (dark, quiet frame) | "selected" (tinted fill, accent frame) | "tertiary"
##   panel(m, pos, dims, f, selected)          an opaque clipped-corner surface under text
##   title(m, x, y, kicker, headline, f)       the page's kicker ("03 / SETUP") + headline ("READY TO DEPLOY.")
##   back_link(m, right_x, y, call)            "<- BACK", top right of a page (phones' subflows put it in the bar)
##   row(m, pos, dims, num, title, sub, call, f, selected)   a numbered row with a chevron ("01  SCORCH / Active skill")
##   chip(m, text, pos, call, f, selected)     a filter / tab chip, auto width
##   stat(m, pos, value, caption)              "100%" over "Speed · Baseline"
##   tag(m, text, pos, f)                      "EMBER / MAW" with the accent bar
##   stars(m, n, of, pos, size)                filled gold / unfilled, plus the count
##   bar(m, pos, dims, frac, f)                a progress bar
##   hero(m, f, pos, dims)                     the faction's original character (transparent cutout)
## Faction accents are UI colours (SCREEN-SYSTEM.md), separate from the match's ownership colours (Rules).

const HEAD := preload("res://assets/fonts/RussoOne-Regular.ttf")
const BODY := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const SYMBOLS := preload("res://assets/fonts/DejaVuSansMono.woff2")   # arrows, stars, ticks (Hud.SYMBOL_FONT)
# Rajdhani and Russo One have no arrows (← →), stars (★ ☆) or ticks (✓), and the web build has no system fonts to
# fall back on (they showed as boxes): both faces take DejaVu Sans Mono as their fallback, once, when UiKit loads -
# the shared font resources, so every label in the game gets it.
static var _symbols_ready := _add_symbol_fallback()


static func _add_symbol_fallback() -> bool:
	for f: Font in [HEAD, BODY]:
		if not f.fallbacks.has(SYMBOLS):
			var fb := f.fallbacks.duplicate()
			fb.append(SYMBOLS)
			f.fallbacks = fb
	return true
const BASE := Color("1a0e16")                      # base surface (43B copper punk: plum-dark ground)
const PANEL := Color("2a1421")                     # panel surface, opaque beneath text (burgundy cabinet)
const INK := Color("f4e7d4")                       # primary text (cream)
const MUTED := Color("cdb5a3")                     # secondary text (warm)
const DIM := Color("8a6f76")                       # captions, unavailable
const FRAME := Color("9a6640")                     # quiet frame (bronze)
const COPPER := Color("e3a56d")                    # 43B kickers / section titles on plum (proofs: HOME, ARMIES)
const CYAN := Color("14d3e4")                      # VEX / neutral action
const STAR := Color("ffce68")                      # earned stars
const WEAKER := Color("ff4f64")                    # a stat below baseline - a rose red no faction accent is near (Daniele:
                                                  # the old amber read like EMBER / SOLAR)
const BAR := Color("1c0e17f2")                     # top / bottom bars
const CARD := Color("24121df0")                    # card fill
const ACCENTS := {"vex": Color("14d3e4"), "null": Color("f327c3"), "bloom": Color("a1eb39"),
		"ember": Color("ff7c19"), "solar": Color("ffce58")}
const ORDER := ["vex", "null", "bloom", "ember", "solar"]
## Daniele 2026-11-02: the faction is BLOOM - no VIRIDIAN anywhere; it has no second word (SUBS "")
const NAMES := {"vex": "VEX", "null": "NULL", "bloom": "BLOOM", "ember": "EMBER", "solar": "AEGIS"}
const SUBS := {"vex": "R&D", "null": "FINANCE", "bloom": "PEOPLE & CULTURE", "ember": "OPERATIONS", "solar": "COMPLIANCE"}   # departments, WORLD-LORE-2026-11 §5 (designer 10, 11-18)
const TAGS := {"vex": "VEX / R&D", "null": "NULL / FINANCE", "bloom": "BLOOM / PEOPLE & CULTURE",
		"ember": "EMBER / OPERATIONS", "solar": "AEGIS / COMPLIANCE"}
const CUT := 10                                    # the standard corner cut
const CFG := "user://ui.cfg"
const K := 1280.0 / 1672.0                       # = Menu.K, Menu.MIN_TAP_PT, Menu.MIN_FONT_PT - copied so the pieces
const MIN_TAP_PT := 44.0                          #   (and their tests) load without menu.gd and its autoloads
const MIN_FONT_PT := 12.5


static func accent(f: String) -> Color:
	return ACCENTS.get(f, CYAN)


static func pt(m) -> float:
	## One canvas unit in pt at the live fit (landscape-phone reference); 0.0 on desktop (no minimum).
	var f: float = m._pt_factor()
	return f / K if f > 0.0 else 0.0


static func tap_h(m, h: float) -> float:
	## A tappable height in canvas units: `h`, or taller where a phone needs it for 44 pt.
	var p := pt(m)
	return maxf(h, MIN_TAP_PT / p) if p > 0.0 else h


const COMPACT_PT := 370.0                          # iOS (2026-10-27): shorter pages (iPhone Safari with its bars) lay out compact


static func compact(m) -> bool:
	## The page is a short landscape phone (iPhone Safari: 320-340 pt tall): pages drop secondary lines and shrink their
	## titles instead of overlapping. False on desktop and on taller phones (390 / 430 pt home-screen apps).
	var p := pt(m)
	if p <= 0.0 or m == null or not ("content" in m) or not is_instance_valid(m.content):
		return false
	return m.content.size.y * p < COMPACT_PT


static func px(m, size: float) -> int:
	## A font size in canvas units, grown on phones to >= 12.5 pt.
	var p := pt(m)
	return int(round(maxf(size, MIN_FONT_PT / p) if p > 0.0 else size))


static func label(m, text: String, size: float, col := INK, head := false, spacing := 0) -> Label:
	var l := Label.new()
	l.text = text
	var font: Font = HEAD if head else BODY
	if spacing != 0:                                 # the spaced-out kickers / breadcrumbs
		var fv := FontVariation.new()
		fv.base_font = font
		fv.spacing_glyph = spacing
		font = fv
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px(m, size))
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func text_w(m, text: String, size: float, head := false) -> float:
	## A one-line text's width at its (phone-grown) size - Label.get_minimum_size() is unreliable before the tree.
	return (HEAD if head else BODY).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px(m, size)).x


static func text_h(m, text: String, size: float, width: float, head := false) -> float:
	## A word-wrapped text's height inside `width` (for laying out before the label is in the tree).
	var f: Font = HEAD if head else BODY
	var fs := px(m, size)
	var h := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, fs, -1,
			TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
	# a Label also puts its theme's line_spacing (3 px) between lines, which the font's measure leaves out: a three-line
	# text came out 6 px short and its last line touched what follows (0.22.2: the skill cards' TAP TO EQUIP)
	var lines := maxi(1, int(round(h / maxf(1.0, f.get_height(fs)))))
	return h + (lines - 1) * LABEL_LINE_SPACING


const LABEL_LINE_SPACING := 3.0                     # Godot's default Label line_spacing (the theme's, unchanged here)


static func cap(f: Font, fs: int) -> float:
	## The height of the visible capitals and digits (px): a word stands in the middle of its place when these do, not the font's line box.
	var b: Font = f.base_font if f is FontVariation else f
	return fs * (0.7 if b == HEAD else 0.643) if b == HEAD or b == BODY else f.get_ascent(fs) - f.get_descent(fs)


static func line_h(m, size: float, head := false) -> float:
	## One line's height at a (phone-grown) size.
	return (HEAD if head else BODY).get_height(px(m, size))


static func rect(pos: Vector2, dims: Vector2, col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.position = pos
	r.size = dims
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func add(m, node: Control, pos: Vector2) -> Control:
	node.position = pos
	m.content.add_child(node)
	return node


# ------------------------------------------------------------------ surfaces and buttons
static func sb(fill: Color, border := Color(0, 0, 0, 0), bw := 0, cut := CUT, glow := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	## A clipped-corner box: StyleBoxFlat's corner_detail 1 turns each radius into a straight 45-degree cut.
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(cut)
	s.corner_detail = 1
	s.anti_aliasing = true
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	if glow.a > 0.0:
		s.shadow_color = glow
		s.shadow_size = 8
	s.set_content_margin_all(10)
	return s


static func style_button(b: Button, kind: String, f := "vex") -> void:
	## 0.24.5: the 40B2 chrome (MenuSkin): primary / secondary = ivory keys, selected = dark glass tab with the seat rim,
	## small = the nav key; tertiary stays text-led. The old flat boxes below remain for kinds the skin does not cover.
	match kind:
		"primary", "secondary", "small", "quit":
			MenuSkin.style_ivory(b, kind)
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			return
		"selected":
			MenuSkin.style_tab(b, true)
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			return
	var a := accent(f)
	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var pressed: StyleBoxFlat
	var fc := INK
	match kind:
		"primary":                                    # solid accent, dark text, a soft glow of its own colour
			normal = sb(a, a.lightened(0.25), 1, CUT, Color(a, 0.28))
			hover = sb(a.lightened(0.12), a.lightened(0.4), 1, CUT, Color(a, 0.4))
			pressed = sb(a.darkened(0.18), a, 1, CUT)
			fc = BASE
		"selected":                                   # tinted fill, accent frame (tabs, chips, picked tiles)
			normal = sb(Color(a.darkened(0.72), 0.94), a, 2)
			hover = sb(Color(a.darkened(0.62), 0.96), a.lightened(0.2), 2)
			pressed = sb(Color(a.darkened(0.55), 0.96), a, 2)
		"tertiary":                                   # text-led
			normal = sb(Color(0, 0, 0, 0))
			hover = sb(Color(a, 0.08))
			pressed = sb(Color(a, 0.16))
		_:                                            # secondary: dark surface, quiet frame, the accent on hover
			normal = sb(Color(PANEL, 0.94), FRAME, 1)
			hover = sb(Color(PANEL.lightened(0.05), 0.96), a, 1)
			pressed = sb(Color(a.darkened(0.7), 0.96), a, 1)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", sb(Color(PANEL, 0.7), Color(FRAME, 0.5), 1))
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_hover_color", fc if kind == "primary" else (a if kind == "tertiary" else INK))
	b.add_theme_color_override("font_pressed_color", fc if kind == "primary" else INK)
	b.add_theme_color_override("font_hover_pressed_color", fc if kind == "primary" else INK)
	b.add_theme_color_override("font_focus_color", fc)
	b.add_theme_color_override("font_disabled_color", DIM)


static func fit_size(m, text: String, width: float, size: float, pad := 60.0) -> float:
	## The largest font size <= `size` (never under 10) at which `text` fits a key `width` wide (COMING SOON labels).
	var sz := size
	while sz > 10.0 and text_w(m, text, sz, true) > width - pad:
		sz -= 0.5
	return sz


static func fit_text(m, full: String, short: String, width: float, size: float, pad := 60.0) -> String:
	## `full` if it fits a key `width` wide at the (phone-grown) size, else `short` (the 12.5 pt floor cannot shrink further).
	return full if text_w(m, full, size, true) <= width - pad else short


static func make_btn(m, text: String, dims: Vector2, call: Callable, kind := "secondary", f := "vex", size := 16.0) -> Button:
	## A button, not yet placed: text in the display face, at least 44 pt tall on phones.
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", HEAD)
	b.add_theme_font_size_override("font_size", px(m, size))
	b.clip_text = true
	style_button(b, kind, f)
	dims.y = tap_h(m, dims.y)
	b.custom_minimum_size = dims
	b.size = dims
	_shrink_btn(b, dims.x - 24.0)                     # designer 10 (11-18): "PLA" / "COMING SOO" - the words shrink to fit their key
	if call.is_valid():
		var ui := "confirm" if kind == "primary" else "tap"   # SOUND: the primary action confirms, the rest tap (sfx.gd)
		b.pressed.connect(func():
			Sfx.play_ui(ui)
			acknowledge(b, call))
	return b


static func _shrink_btn(b: Button, room: float) -> void:
	## The longest line of a key's text fits `room`: its font shrinks, down to 80 % of what it was given.
	if b.text == "" or room <= 0.0:
		return
	var f: Font = b.get_theme_font("font")
	var fs := b.get_theme_font_size("font_size")
	var lo := int(floor(fs * 0.8))
	var widest := func(n: int) -> float:
		var w := 0.0
		for line in b.text.split("\n"):
			w = maxf(w, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x)
		return w
	while fs > lo and widest.call(fs) > room:
		fs -= 1
	b.add_theme_font_size_override("font_size", fs)


static func shrink_label(l: Label, room: float) -> void:
	## A one-line label's font shrinks to fit `room`, down to 80 % of its size.
	var f: Font = l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	var lo := int(floor(fs * 0.8))
	while fs > lo and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	l.add_theme_font_size_override("font_size", fs)


static func acknowledge(b: Control, call: Callable) -> void:
	## A tap is answered at once (Daniele's phone test, 2026-09-28: "you need to double or triple click any menu item" -
	## the tap worked, but a phone builds the next page for a few tenths of a second with nothing on screen saying so,
	## so he tapped again): the button flashes and that frame is drawn before `call` runs; taps meanwhile are ignored.
	if b.get_meta("busy", false):
		return
	b.set_meta("busy", true)
	b.modulate = Color(1.45, 1.45, 1.45)
	Juice.punch(b)                                    # J4: a squeeze with the flash (a wired key squeezed on its press)
	var tree := b.get_tree()
	if tree != null:
		await tree.process_frame
		if DisplayServer.get_name() != "headless":    # headless (the suites) draws nothing, so frame_post_draw never comes
			await RenderingServer.frame_post_draw
	call.call()
	if is_instance_valid(b):                          # a pick that stays on the page (a toggle): back to normal
		b.modulate = Color.WHITE
		b.set_meta("busy", false)


static func btn(m, text: String, pos: Vector2, dims: Vector2, call: Callable, kind := "secondary", f := "vex", size := 16.0) -> Button:
	return add(m, make_btn(m, text, dims, call, kind, f, size), pos) as Button


static func flat_button(m, text: String, size: float, col := INK) -> Button:
	## A text-only button ("CONTINUE CAMPAIGN", "NEW HERE? START TRAINING ->"): no frame, still a full tap target.
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", HEAD)
	b.add_theme_font_size_override("font_size", px(m, size))
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_hover_color", CYAN)
	b.add_theme_color_override("font_pressed_color", CYAN)
	var none := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(s, none)
	return b


static func panel(m, pos: Vector2, dims: Vector2, f := "", selected := false, fill := CARD) -> Panel:
	## An opaque surface: the quiet frame, or the accent (with a tinted fill) when `selected`.
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := accent(f)
	if selected:
		p.add_theme_stylebox_override("panel", MenuSkin.lamp_plate())                                  # picked: bronze ring + seat lamp
	else:
		p.add_theme_stylebox_override("panel", MenuSkin.plate())                                         # M-E dark glass
	p.size = dims
	return add(m, p, pos) as Panel


# ------------------------------------------------------------------ text blocks
static func band(m, r: Rect2, alpha := 0.82) -> Panel:
	## A dark-glass band (40B2 M-C strip) behind a title block, so cyan kickers and white headlines hold >= 4.5:1 on any backdrop.
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", MenuSkin.strip(alpha))
	p.size = r.size
	return add(m, p, r.position) as Panel


static func title(m, x: float, y: float, kicker: String, headline: String, f := "vex", size := 34.0) -> float:
	## A page's kicker + headline; returns the y under them.
	var kw := text_w(m, kicker.to_upper(), 12, true) + kicker.length() * 3.0
	var hw := text_w(m, headline.to_upper(), size, true)
	band(m, Rect2(x - 14.0, y - 8.0, maxf(kw, hw) + 32.0, line_h(m, 12, true) + 2.0 + line_h(m, size, true) + 16.0))
	var k := label(m, kicker.to_upper(), 12, COPPER, true, 3)   # kickers = copper (43B), never the faction's
	add(m, k, Vector2(x, y))
	y += k.get_minimum_size().y + 2.0
	var h := label(m, headline.to_upper(), size, INK, true)
	add(m, h, Vector2(x - 2.0, y))
	return y + h.get_minimum_size().y


static func back_link(m, right_x: float, y: float, call: Callable, text := "←  BACK") -> Button:
	## A page's BACK (or LEAVE ROOM) at the right of its title row: a framed secondary button like every other one
	## (Daniele, 0.22.0: "the LEAVE ROOM button needs to be like other buttons, right now it's invisible").
	var w := text_w(m, text, 15, true) + 40.0
	var b := make_btn(m, text, Vector2(w, 42.0), Callable(), "secondary", m.shell_f if "shell_f" in m else "vex", 15)
	b.pressed.connect(func():
		Sfx.play_ui("back")                                 # SOUND
		acknowledge(b, call))
	return add(m, b, Vector2(right_x - w, y)) as Button


static func row(m, pos: Vector2, dims: Vector2, num: String, title_text: String, sub: String, call: Callable,
		f := "vex", selected := false, chevron := true) -> Button:
	## A numbered row: "01" in the accent, the title over a caption, a chevron; the whole row is the target.
	dims.y = tap_h(m, dims.y)
	var b := make_btn(m, "", dims, call, "selected" if selected else "secondary", f)
	add(m, b, pos)
	var x := 16.0
	if num != "":
		var n := label(m, num, 22, accent(f), true)
		n.position = Vector2(x, (dims.y - n.get_minimum_size().y) / 2.0)
		b.add_child(n)
		x += text_w(m, num, 22, true) + 14.0
	var t := label(m, title_text.to_upper(), 16, INK, true)
	var s := label(m, sub, 13, MUTED)
	var th := t.get_minimum_size().y + (s.get_minimum_size().y if sub != "" else 0.0)
	t.position = Vector2(x, (dims.y - th) / 2.0)
	t.clip_text = true
	t.size = Vector2(dims.x - x - 36.0, t.get_minimum_size().y)
	b.add_child(t)
	if sub != "":
		s.position = t.position + Vector2(0, t.get_minimum_size().y)
		s.clip_text = true
		s.size = Vector2(dims.x - x - 36.0, s.get_minimum_size().y)
		b.add_child(s)
	if chevron:
		var c := label(m, "›", 22, MUTED)
		c.position = Vector2(dims.x - 26.0, (dims.y - c.get_minimum_size().y) / 2.0)
		b.add_child(c)
	return b


static func chip(m, text: String, pos: Vector2, call: Callable, f := "vex", selected := false, size := 14.0) -> Button:
	var w := text_w(m, text.to_upper(), size, true) + 32.0
	return btn(m, text.to_upper(), pos, Vector2(maxf(w, 56.0), 40.0), call, "selected" if selected else "secondary", f, size)


static func stat(m, pos: Vector2, value: String, caption: String, col := INK) -> float:
	## A value over its caption; returns the block's width.
	var v := label(m, value, 22, col, true)
	add(m, v, pos)
	var c := label(m, caption, 12, MUTED)
	add(m, c, pos + Vector2(0, v.get_minimum_size().y))
	return maxf(text_w(m, value, 22, true), text_w(m, caption, 12))


static func tag(m, text: String, pos: Vector2, f := "vex", mark := true) -> Vector2:
	## "EMBER / MAW": a dark plate with the accent bar on its left and the faction's emblem (`mark`); returns its size.
	var l := label(m, text.to_upper(), 14, INK, true, 2)
	var lh := l.get_minimum_size().y
	var es := lh + 6.0 if mark else 0.0
	var dims := Vector2(text_w(m, text.to_upper(), 14, true) + text.length() * 2.0 + 30.0 + (es + 6.0 if mark else 0.0), lh + 14.0)
	m.content.add_child(rect(pos, dims, Color(BASE, 0.88)))
	m.content.add_child(rect(pos, Vector2(3.0, dims.y), accent(f)))
	if mark:
		emblem_rect(m, f, pos + Vector2(12.0, (dims.y - es) / 2.0), es)
	add(m, l, pos + Vector2(16.0 + (es + 6.0 if mark else 0.0), 7.0))
	return dims


const STAR_OFF := Color(1.0, 0.808, 0.408, 0.3)   # an unearned star: the same filled star, faint (the sweep: the thin
                                                  # outline glyph read as ~5 pt)


static func star_row(m, n: int, of: int, size: float) -> HBoxContainer:
	## Earned stars bright gold, the rest the same filled star faint - one row, not yet placed.
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 0)
	if n > 0:
		row.add_child(label(m, "★".repeat(n), size, STAR))
	if of - n > 0:
		row.add_child(label(m, "★".repeat(of - n), size, STAR_OFF))
	return row


static func stars(m, n: int, of: int, pos: Vector2, size := 20.0, count := true) -> Control:
	## The star row and the number beside it, so it never rests on colour alone.
	var row := star_row(m, maxi(0, n), maxi(0, of), size)
	if count:
		row.add_child(label(m, "   %d / %d" % [n, of], size * 0.85, STAR if n > 0 else MUTED))
	return add(m, row, pos)


static func bar(m, pos: Vector2, dims: Vector2, frac: float, f := "vex") -> void:
	m.content.add_child(rect(pos, dims, Color(FRAME, 0.6)))
	m.content.add_child(rect(pos, Vector2(dims.x * clampf(frac, 0.0, 1.0), dims.y), accent(f)))


# ------------------------------------------------------------------ real points on the web
static var _ppp := 0.0                             # pt_per_px's last answer, and the frame / viewport it was for
static var _ppp_frame := -1
static var _ppp_vp := Vector2.ZERO
static var test_pt_h := _arg_pt_h()                # screenshots / tests: --pt-height=320 plays a phone that many pt tall


static func _arg_pt_h() -> float:
	## --pt-height=N: off the web, the viewport stands for a landscape phone N pt tall (iPhone Safari with its bars: 320-340).
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pt-height="):
			return float(a.substr(12))
	return 0.0


static func pt_per_px(vp: Vector2) -> float:
	## Points per viewport pixel on a phone. The web page knows its real size in CSS px (= iOS points, Android dp) via
	## web/viewport-fix.js's OozeViewport.size(); elsewhere the landscape-phone reference (390 pt tall) stands in, as it
	## always did. The iPhone sweep (0.21.5): the 390 guess left taps at 42-43 pt and text near 10.5 pt on the shorter
	## iPhones. Cached per frame - every px() / tap_h() asks.
	var frame := Engine.get_process_frames()
	if frame == _ppp_frame and vp == _ppp_vp:
		return _ppp
	_ppp_frame = frame
	_ppp_vp = vp
	_ppp = (test_pt_h if test_pt_h > 0.0 else MIN_PHONE_REF) / maxf(vp.y, 1.0)
	if OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
		var js = JavaScriptBridge.eval("window.OozeViewport ? OozeViewport.size().join(',') : ''", true)
		var f := str(js).split(",")
		if f.size() == 2 and float(f[0]) > 0.0 and vp.x > 0.0:
			_ppp = float(f[0]) / vp.x
	return _ppp


# ------------------------------------------------------------------ FOLDABLES (ui-fold, 2026-11-07): the HUD's screen factor
# The GMN-1 / GMN-2 HUD is drawn in points for the 812 x 375 pt reference phone. hud_k scales the WHOLE pt-sized HUD by one
# factor (every piece keeps its geometry and aspect; nothing is re-cut): a short screen (a book foldable's cover strip, ~360 pt
# tall) shrinks it so the SEND tank and the skill column fit; a tall screen (a foldable's near-square inner screen, a tablet:
# 500+ pt tall) grows it up to HUD_K_MAX so it uses the room. Phones 375-500 pt tall: 1.0, exactly as before.
# Detection = the screen's real size in points only (UiKit.pt_per_px: the page's CSS size), never the brand. --hud-k=F forces it.
const HUD_K_REF_H := 375.0                         # the reference phone's height (pt)
const HUD_K_GROW_FROM := 500.0                     # taller than this: the HUD grows
const HUD_K_GROW_SPAN := 350.0                     # ... reaching HUD_K_MAX at 850 pt
const HUD_K_MAX := 1.6                        # ui-send-tank: 1.35 -> 1.6 (Daniele: "bigger on foldables")
const HUD_K_MIN := 0.8
static var test_hud_k := _arg_float("--hud-k=")


static func _arg_float(prefix: String) -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return float(a.substr(prefix.length()))
	return 0.0


static func hud_k_for(h_pt: float) -> float:
	if h_pt < HUD_K_REF_H:
		return maxf(HUD_K_MIN, h_pt / HUD_K_REF_H)
	if h_pt > HUD_K_GROW_FROM:
		return minf(HUD_K_MAX, 1.0 + (h_pt - HUD_K_GROW_FROM) / HUD_K_GROW_SPAN * (HUD_K_MAX - 1.0))
	return 1.0


static func hud_k(vp: Vector2) -> float:
	## The HUD's screen factor on this viewport (see above). VIEWPORT RULE (📱 foldables 2026-12-14): from the SHORT side (a near-square
	## inner screen held upright counts its width), clamped to the room the top row and the skill rail need (ViewFit.hud_k).
	if test_hud_k > 0.0:
		return test_hud_k
	var frame := Engine.get_process_frames()          # cached per frame and viewport (the insets read the page's CSS)
	if frame == _hk_frame and vp == _hk_vp:
		return _hk
	var ppt := pt_per_px(vp)
	_hk = ViewFit.hud_k(vp * ppt, safe_insets(vp) * ppt)
	_hk_frame = frame
	_hk_vp = vp
	return _hk


static var _hk := 1.0
static var _hk_frame := -1
static var _hk_vp := Vector2.ZERO


# ui-demo-hud-scale (2026-11-09, Daniele on demo8: "looks like it's warped to be small"): the GMN HUD's desktop size. On a desktop
# (not mobile) the tank and the skill plates were laid out at the pre-GMN desktop numbers (1 pt = 1 canvas unit, legacy slot
# widths): the tank came out 0.81x and the plates 0.73x as tall as staging 0.23.26's SEND panel and skill cards, and squat. Now the
# desktop draws the SAME pt layout as the phone, as a screen HUD_DESKTOP_PT_H pt tall would (the canvas is 720 units tall at any
# landscape window wider than 16:9, so the HUD keeps its share of the height): the tank's 304 pt = 59 % of the height, as staging's
# SEND panel (58 %). Phones are untouched (hud_k / pt_per_px as before).
const HUD_DESKTOP_PT_H := 515.0


static func hud_px_per_pt(vp: Vector2, is_mobile: bool) -> float:
	## Canvas units per HUD point: on a phone the page's real points x hud_k; on a desktop the canvas's 16:9 height / HUD_DESKTOP_PT_H
	## (x a forced --hud-k=F).
	if not is_mobile:
		var h := minf(vp.y, vp.x * 9.0 / 16.0)     # a window squarer than 16:9 grows the canvas taller: keep the 16:9 height
		return h / HUD_DESKTOP_PT_H * (test_hud_k if test_hud_k > 0.0 else 1.0)
	return hud_k(vp) / maxf(pt_per_px(vp), 0.01)


const MIN_PHONE_REF := 390.0                       # = Menu.PHONE_PT_H: the landscape phone the sizes assume off the web


# ------------------------------------------------------------------ the safe area (notch, Dynamic Island, home indicator)
static var test_insets := _arg_insets()            # screenshots / tests: fake insets in viewport px (x < 0: the device's)


static func _arg_insets() -> Vector4:
	## --safe-insets=left,top,right,bottom (viewport px): a notched phone's bands on a desktop window, for screenshots.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--safe-insets="):
			var v := a.substr(14).split(",")
			if v.size() == 4:
				return Vector4(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
	return Vector4(-1, -1, -1, -1)


static var test_orient := _arg_orient()            # screenshots / tests: --orient=90 | 270 (the screen's landscape angle; -1 unknown)
static var insets_known := false                   # the last safe_insets() read real per-side insets (main: symmetric fallback when not)
static var insets_how := ""                        # what the last read used: "test", "web", "web+angle", "native", "none" (probes / report)
const FALLBACK_SIDE := 0.035                       # x the width: each side's band on a phone that reports no insets at all
const NO_CUTOUT_PT := 0.0                          # the inset kept on the side away from the cut-out once the angle says which side it is


static func _arg_orient() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--orient="):
			return int(a.substr(9))
	return -1


static func safe_insets(vp: Vector2) -> Vector4:
	## The device's unsafe bands in viewport px - left, top, right, bottom - PER SIDE (Ooze 3.0 WP4, Daniele 2026-11-27: the HUD's
	## side panels hug each edge by the real safe area of that side, in both landscape rotations - the cut-out can be left or
	## right). Sources, the same for main._apply_safe_area, Hud43.zones, the menus, VersusScreen and MatchScreens:
	##   - the web page's env() insets (web/viewport-fix.js OozeViewport.safe(), CSS px). Android Chrome reports the cut-out side
	##     only (already per side). iOS Safari reports the SAME inset left and right in landscape (UIKit's symmetric safe area),
	##     though the notch / Dynamic Island sits on one side only: with the screen's angle (OozeViewport.angle(): 90 = the
	##     phone's top on the LEFT, 270 = on the RIGHT) the side away from the cut-out drops to NO_CUTOUT_PT;
	##   - a native phone's display safe area (DisplayServer.get_display_safe_area, the engine's own per-side read) + its
	##     screen orientation for the same symmetric case;
	##   - --safe-insets=l,t,r,b (+ --orient=90 | 270) on a desktop window: the emulated devices of tests and shots.
	## Symmetric (unresolved) insets stay as reported; insets_known is false when nothing was read (main falls back to a
	## symmetric side margin). Zero on desktop.
	var ins := Vector4.ZERO
	var angle := -1
	insets_known = false
	insets_how = "none"
	if test_insets.x >= 0.0:
		ins = test_insets
		angle = test_orient
		insets_known = true
		insets_how = "test"
	else:
		if OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
			var js = JavaScriptBridge.eval("window.OozeViewport ? OozeViewport.safe().concat(OozeViewport.size())" 					+ ".concat([OozeViewport.angle ? OozeViewport.angle() : -1]).join(',') : ''", true)
			var f := str(js).split(",")
			if f.size() >= 6 and float(f[4]) > 0.0:
				var kw := vp.x / float(f[4])                 # CSS px -> viewport units
				ins = Vector4(float(f[0]), float(f[1]), float(f[2]), float(f[3])) * kw
				insets_known = true
				insets_how = "web"
				if f.size() >= 7:
					angle = int(float(f[6]))
		if OS.has_feature("mobile"):
			var screen := Vector2(DisplayServer.screen_get_size())
			var safe := Rect2(DisplayServer.get_display_safe_area())
			safe.position -= Vector2(DisplayServer.screen_get_position())
			var k := vp.x / maxf(screen.x, 1.0)
			ins = Vector4(maxf(ins.x, safe.position.x * k), maxf(ins.y, safe.position.y * k),
					maxf(ins.z, (screen.x - safe.end.x) * k), maxf(ins.w, (screen.y - safe.end.y) * k))
			insets_known = true
			insets_how = "native"
			if angle < 0:
				match DisplayServer.screen_get_orientation():
					DisplayServer.SCREEN_LANDSCAPE:
						angle = 90
					DisplayServer.SCREEN_REVERSE_LANDSCAPE:
						angle = 270
	if not insets_known and (OS.has_feature("web_android") or OS.has_feature("web_ios")):
		ins.x = vp.x * FALLBACK_SIDE                   # a phone browser that reported nothing (no OozeViewport): the old symmetric
		ins.z = vp.x * FALLBACK_SIDE                   # side band on both sides, the only symmetric case left
		insets_how = "fallback"
	return resolve_sides(ins, angle, vp)


static func resolve_sides(ins: Vector4, angle: int, vp: Vector2) -> Vector4:
	## iOS-style symmetric side insets -> the real side: the cut-out keeps its inset, the other side NO_CUTOUT_PT. Asymmetric
	## insets (Android, the engine's per-side read) and an unknown angle pass unchanged.
	if ins.x <= 0.0 or ins.z <= 0.0 or absf(ins.x - ins.z) > 0.5 or not angle in [90, 270, -90]:
		return ins
	var keep := NO_CUTOUT_PT / maxf(pt_per_px(vp), 0.0001)
	if angle == 90:                                    # the phone's top (its cut-out) on the left
		ins.z = minf(ins.z, keep)
	else:                                              # 270 / -90: on the right
		ins.x = minf(ins.x, keep)
	if insets_how == "web":
		insets_how = "web+angle"
	return ins


# ------------------------------------------------------------------ the texture cache (Daniele's phone test, 2026-09-28:
# "loading between menus takes very long"). A page used to load() its art and free it when it closed, so every visit -
# and every in-page pick, which rebuilds the page - decoded the 1600 px backdrops, the cutouts and the 88 map thumbnails
# again (tens of ms each on a desktop, several times that on a phone's web build). tex() keeps them, least recently
# used out first beyond TEX_BUDGET (the decoded size: w x h x 4); warm() queues art to load while the menu sits idle.
const TEX_BUDGET := 96 * 1024 * 1024               # the pages' art
const THUMB_BUDGET := 48 * 1024 * 1024             # the map thumbnails (960 x 540 each: ~2 MB decoded), kept apart so
const THUMBS := "res://assets/maps4/thumbs/"       # a BATTLEFIELD visit never pushes the pages' art out
static var _tex := {}                              # path -> Texture2D
static var _order := {"art": [], "thumb": []}      # least recently used first, per bucket
static var _bytes := {"art": 0, "thumb": 0}
static var _warm: Array = []                       # paths waiting for an idle frame


static func _tex_cost(t: Texture2D) -> int:
	return t.get_width() * t.get_height() * 4 if t != null else 0


static func tex(p: String) -> Texture2D:
	## A UI texture, loaded once and kept (null when the file doesn't exist).
	var bucket := "thumb" if p.begins_with(THUMBS) else "art"
	var order: Array = _order[bucket]
	if _tex.has(p):
		order.erase(p)
		order.append(p)
		return _tex[p]
	if p == "" or not ResourceLoader.exists(p):
		return null
	var t: Texture2D = load(p)
	if t == null:
		return null
	_tex[p] = t
	order.append(p)
	_bytes[bucket] += _tex_cost(t)
	var budget := THUMB_BUDGET if bucket == "thumb" else TEX_BUDGET
	while _bytes[bucket] > budget and order.size() > 1:
		var old: String = order.pop_front()
		_bytes[bucket] -= _tex_cost(_tex[old])
		_tex.erase(old)
	return t


static func cached(p: String) -> bool:
	return _tex.has(p)


static func warm(paths: Array) -> void:
	## Queue art for idle frames (the pages the player is likely to open next); already-cached paths are skipped.
	for p in paths:
		if not _tex.has(p) and not (p in _warm):
			_warm.append(p)


static func warm_step() -> bool:
	## One queued texture loaded (Menu._process calls it while no finger / button is down); true while more wait.
	while not _warm.is_empty():
		var p: String = _warm.pop_front()
		if not _tex.has(p):
			tex(p)
			return not _warm.is_empty()
	return false


static func warm_menu(f: String) -> void:
	## What the menu pages draw most: the pages' room, every creature and emblem (yours first).
	var paths := [PAGES_ROOM, hero_path(f)]
	for g in ORDER:
		paths.append(hero_path(g))
		paths.append("res://assets/art/ui/hero_neon_%s.png" % g)
		paths.append(emblem_path(g, true))
		paths.append(emblem_path(g))
	warm(paths)


# ------------------------------------------------------------------ art
static func hero_path(f: String) -> String:
	## OOZE HEROES 2026-11-17 (Daniele: "use these wherever unit pictures appear"): the locked-lineup oozes, one shared crop
	## (tools/units/build_heroes_1117.py), so every picture keeps the lineup's relative sizes; the neon line is a separate
	## white layer (hero_neon) tinted the SEAT colour (goo = faction colour, neon = seat colour).
	return "res://assets/art/ui/hero_%s.png" % (f if ACCENTS.has(f) else "vex")


static func hero_neon(r: TextureRect, f: String, col := Color(0, 0, 0, 0)) -> TextureRect:
	## The hero's neon line over a hero TextureRect `r` (same box, same stretch), in `col` (the viewer's seat colour if unset).
	var path := "res://assets/art/ui/hero_neon_%s.png" % (f if ACCENTS.has(f) else "vex")
	if not ResourceLoader.exists(path):
		return null
	var n := TextureRect.new()
	n.texture = tex(path)
	n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	n.stretch_mode = r.stretch_mode
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.set_anchors_preset(Control.PRESET_FULL_RECT)
	n.modulate = Color(MenuSkin.seat() if col.a == 0.0 else col, 1.0)
	r.add_child(n)
	return n


static func ai_screen_path(f: String, blink := false) -> String:
	## The faction AI's screen (ai-clean 2026-11-17: back, glitch in the AI colour, the AI, the brass bezel), pre-composited.
	return "res://assets/art/ui/ai_screen_%s%s.png" % [f if ACCENTS.has(f) else "vex", "_blink" if blink else ""]


static func hero(m, f: String, pos: Vector2, dims: Vector2, glow := true, neon := Color(0, 0, 0, 0)) -> TextureRect:
	## The faction's ooze hero, standing in `dims`, its neon line in `neon` (the viewer's seat colour if unset);
	## a soft accent glow behind it.
	if glow:
		var g := TextureRect.new()
		var grad := Gradient.new()
		grad.set_color(0, Color(accent(f), 0.28))
		grad.set_color(1, Color(accent(f), 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = grad
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.55)
		gt.fill_to = Vector2(0.5, 0.0)
		g.texture = gt
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.size = dims * 1.3
		add(m, g, pos - dims * 0.15)
	var r := TextureRect.new()
	r.texture = tex(hero_path(f))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = dims
	hero_neon(r, f, neon)
	return add(m, r, pos) as TextureRect


# ------------------------------------------------------------------ the race emblems (THE faction mark, everywhere)
## Daniele's race emblems v2 (Art/Interface/Final set 2026-09-28/emblems; SOLAR = v2), cut out by tools/ui_art.py:
## emblem_<f>.png (192 px) and emblem_<f>_32.png (32 px, downsampled offline so small spots stay crisp). Every faction
## mark reads from here: the menus (emblem / emblem_rect), the HUD's badges, chips and inspector (Hud.emblem_texture ->
## emblem_mip, tinted in the seat colour there), the lobby's hex chips (their white silhouette).
static var _emblem_mips := {}


static func emblem_path(f: String, small := false) -> String:
	return "res://assets/art/ui/emblem_%s%s.png" % [f if ACCENTS.has(f) else "vex", "_32" if small else ""]


static func emblem(f: String, px := 64.0) -> Texture2D:
	## The faction's emblem for a spot `px` canvas units across (<= 40: the 32 px cut).
	return tex(emblem_path(f, px <= 40.0))


static func emblem_mip(f: String) -> Texture2D:
	## The 192 px emblem with mipmaps (made once per faction), for spots drawn at many sizes (the HUD's badges scale
	## with ui_scale; TEXTURE_FILTER_LINEAR_WITH_MIPMAPS there); the small levels' coverage lifted so the thin ring
	## keeps reading as a line at ~18 px.
	if _emblem_mips.has(f):
		return _emblem_mips[f]
	var tex := emblem(f, 192.0)
	var out: Texture2D = tex
	var img: Image = tex.get_image() if tex else null
	if img and not img.is_empty():
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		img.fix_alpha_edges()                          # no dark fringe in the smaller mip levels
		img.generate_mipmaps()
		var lut := PackedByteArray()
		lut.resize(256)
		for a in range(256):
			lut[a] = int(round(255.0 * pow(a / 255.0, 0.6)))
		var data := img.get_data()
		var from := img.get_mipmap_offset(mini(2, img.get_mipmap_count()))
		for i in range(from + 3, data.size(), 4):
			data[i] = lut[data[i]]
		img = Image.create_from_data(img.get_width(), img.get_height(), true, Image.FORMAT_RGBA8, data)
		out = ImageTexture.create_from_image(img)
	_emblem_mips[f] = out
	return out


static func emblem_node(f: String, side: float, pos := Vector2.ZERO) -> TextureRect:
	## The faction's emblem, `side` units square at `pos`, not yet added (a tile's or a row's child).
	var r := TextureRect.new()
	r.texture = emblem(f, side)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = pos
	r.size = Vector2(side, side)
	return r


static func emblem_rect(m, f: String, pos: Vector2, side: float) -> TextureRect:
	## The faction's emblem, `side` canvas units square, added to the page at `pos` (its own colours: a faction mark;
	## ownership stays the seat colour beside it).
	var r := emblem_node(f, side)
	return add(m, r, pos) as TextureRect


static func emblem_badge(parent: Control, f: String, side := 20.0) -> TextureRect:
	## The emblem in a character tile's bottom-right corner (the tiles that show a creature: which race it is, at a glance).
	var r := emblem_node(f, side, parent.size - Vector2(side + 3.0, side + 3.0))
	parent.add_child(r)
	return r


static func map_thumb(path: String) -> Texture2D:
	## A map's menu thumbnail (MapPool.thumb, 960x540) without its baked caption strip (the bottom 11 %: name and modes in
	## ~4 pt type on a phone - the iPhone sweep - which every page already writes out beside it). The map itself is whole.
	if _thumbs.has(path) and cached(path):
		return _thumbs[path]
	var t := tex(path)
	if t == null:
		return null
	if path.ends_with("-shot.webp"):                   # life pass shots have no caption strip: the whole picture
		_thumbs[path] = t
		return t
	var a := AtlasTexture.new()
	a.atlas = t
	a.region = Rect2(Vector2.ZERO, Vector2(t.get_width(), roundf(t.get_height() * 0.885)))
	_thumbs[path] = a
	return a


static var _thumbs := {}                           # thumbnail path -> its cropped AtlasTexture


const PAGES_ROOM := "res://assets/ui/rooms/pages.webp"   # menu_room.gd's room behind the pages (2026-12-26)


static func background(_f: String) -> Texture2D:
	## The backdrop of a card drawn without the Menu (the campaign's briefings): the pages' room. The factions' own wallpapers (page_ / bg_ /
	## stage_ / play_*.jpg, September) left the build on 2026-12-26; they stay in git's history.
	return tex(PAGES_ROOM)


# ------------------------------------------------------------------ the last played faction (HOME's hero)
static var path := _cfg_path()                     # tests point it elsewhere; UI preferences only, never progression


static func _cfg_path() -> String:
	## --ui-cfg=<file> (screenshots / tests) wherever the run starts - a match launched straight from the command line too
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ui-cfg="):
			return a.substr(9)
	return CFG


static func last_faction() -> String:
	## Daniele 2026-09-28: HOME always shows the faction you played last - VEX until you have played one.
	var c := ConfigFile.new()
	if c.load(path) != OK:                           # none yet, or no storage at all (private browsing)
		return "vex"
	var f := str(c.get_value("home", "faction", "vex"))
	return f if Rules.FACTIONS.has(f) else "vex"


static func save_last_faction(f: String) -> bool:
	if not Rules.FACTIONS.has(f):
		return false
	var c := ConfigFile.new()
	c.load(path)                                      # keep anything else saved there (none: a fresh file)
	c.set_value("home", "faction", f)
	return c.save(path) == OK


static func last_play() -> String:
	## The mode played last: "ai" / "online" ("" none yet). PLAY's selector lights it.
	var c := ConfigFile.new()
	return str(c.get_value("home", "play", "")) if c.load(path) == OK else ""


static func save_last_play(kind: String) -> void:
	if last_play() == kind:
		return
	var c := ConfigFile.new()
	c.load(path)
	c.set_value("home", "play", kind)
	c.save(path)


# ------------------------------------------------------------------ the last setup (Alpha 24 step 3, UX): HOME's PLAY replays it
const COLOUR_DEFAULT_V := 2                         # setups saved since 0.30.6 carry it: their colour was the player's own


static func last_setup() -> Dictionary:
	## The setup DEPLOY used last: map, mode, ai, colour, rivals (seat -> pick). Empty until a first DEPLOY (or no storage).
	## 0.30.6 COLOUR DEFAULT (Daniele 2026-12-02): the default colour became "faction" (palette "A", cyan, until 0.30.5). Saves
	## from before cannot tell a picked "A" from the old default (every DEPLOY saved the colour), so a pre-0.30.6 "A" moves to
	## "faction" once and the file is stamped colour_v; an "A" picked after that is kept.
	var c := ConfigFile.new()
	if c.load(path) != OK or not c.has_section("setup"):
		return {}
	if int(c.get_value("setup", "colour_v", 0)) < COLOUR_DEFAULT_V:
		if str(c.get_value("setup", "colour", "")) == "A":
			c.set_value("setup", "colour", "faction")
		c.set_value("setup", "colour_v", COLOUR_DEFAULT_V)
		c.save(path)
	var d := {}
	for k in c.get_section_keys("setup"):
		d[k] = c.get_value("setup", k)
	return d


static func save_last_setup(d: Dictionary) -> bool:
	var c := ConfigFile.new()
	c.load(path)
	for k in d:
		c.set_value("setup", k, d[k])
	return c.save(path) == OK


static func map_list(key: String) -> Array:
	## MAP PICKER's lists: "recent" (newest first, 8) and "favourites" (map paths).
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return []
	return Array(c.get_value("maps", key, []))


static func save_map_list(key: String, list: Array) -> bool:
	var c := ConfigFile.new()
	c.load(path)
	c.set_value("maps", key, list)
	return c.save(path) == OK


# ------------------------------------------------------------------ SETTING PICK (2026-11-13): the match's setting, the
# successor of the old BATTLEFIELD > BACKGROUND (retired with its five battle backdrops). A LookTheme id, LAB by default,
# remembered here; your matches only (online the room owner's pick wins: LookTheme.pick).
static func setting_choice() -> String:
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return LookTheme.LAB
	var v := str(c.get_value("match", "setting", LookTheme.LAB))
	return v if v in LookTheme.IDS else LookTheme.LAB


static func save_setting_choice(v: String) -> bool:
	if not v in LookTheme.IDS:
		return false
	var c := ConfigFile.new()
	c.load(path)
	c.set_value("match", "setting", v)
	return c.save(path) == OK


static func campaign_view() -> String:
	## CAMPAIGN opens on the view you used last: "map" (the 3D city - Daniele 2026-09-28: "i like the current campaign
	## map view", the default) or "cards" (the mission cards).
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return "map"
	return "cards" if str(c.get_value("campaign", "view", "map")) == "cards" else "map"


static func save_campaign_view(v: String) -> bool:
	var c := ConfigFile.new()
	c.load(path)
	c.set_value("campaign", "view", "cards" if v == "cards" else "map")
	return c.save(path) == OK


static func hero_art(f: String) -> Texture2D:
	## The faction's full scene (assets/art/<faction>.png; VEX's is the old MAIN art minus its baked-in buttons) -
	## FrameCard's default art.
	return load("res://assets/art/%s.png" % f)   # (45B: VEX's own scene too; the old MAIN art is gone)
