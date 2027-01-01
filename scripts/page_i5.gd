class_name PageI5
extends RefCounted
## What every menu page of the new interface shares (`--hud-i5`, Astra's painted parts of round 12): places in shape px of a 2532 x 1170 page,
## pieces, words, keys, the pipe with its sleeves, the bottom bar with PLAY. Pages: ArmiesI5 (HomeI5 uses the bar). Everything left of the middle
## is the mirror of what is right of it. The game draws words, icons, goo and the player's colour; the parts are neutral.

const S := Vector2(2532, 1170)
const CARD_R := 30.0                                  # the painted panel: its corner radius and the width of its copper rim, shape px
const CARD_RIM := 10.0
const CARD_BG := Color(0.016, 0.031, 0.043)
static var _rim: ImageTexture
## THE LIGHT of every chosen key, tab, tile and toggle of the menus = the player's army (Daniele 2026-12-28); the match keeps the players' colours.
## Close to the armies' own colours; EMBER leans to red, away from the gold keys; AEGIS is its units' gold (lemon turned olive on the lit glass, 0.36.4). No page writes its own: lit() is the one source.
const LIGHTS := {"vex": Color("12d8f2"), "null": Color("ff1fa0"), "bloom": Color("52f01e"), "ember": Color("ff5208"), "solar": Color("ffa814")}
const LIGHT_NONE := Color("a9bcc4")                   # no army yet (RANDOM)
const GLASS_MAX := 0.215                              # how bright the lit glass may be, so that the ivory words read on all five
static var menu: WeakRef                              # the menu that is open: it knows whose army the page shows
const TABS := [["HOME", 363.0, "home"], ["ARMIES", 699.0, "armies"], ["PROFILE", 1503.0, "profile"], ["GUIDE", 1839.0, "guide"]]
var m
var st: Kit45.Stage
var art: HomeI5.Art                                  # what pieces are drawn on (over() starts a new layer)
var u: float                                         # stage units per shape px
var o: Vector2                                       # the page's 0, 0: centred
var size: Vector2
var page: Vector2                                    # the content's offset on the screen (notch)
var full: Vector2
var tight := false                                   # a small phone: 12.5 pt letters are larger here than the painted places were made for


static func open(menu, stage: Kit45.Stage, wide := 2440.0) -> PageI5:
	## wide = the shape px that must fit across: a narrower screen draws the page smaller.
	var p := PageI5.new()
	p.m = menu
	p.st = stage
	p.size = menu.content.size
	p.page = menu.content.position / menu.content.scale
	p.full = menu.get_viewport().get_visible_rect().size / menu.content.scale
	p.u = minf(stage.H * stage.u / S.y if stage.H <= 376.0 else stage.u * 375.0 / S.y, p.size.x / wide)
	p.tight = Kit45.floor_px(menu) / p.u > 41.0
	p.o = Vector2((p.size.x - S.x * p.u) / 2.0, (p.size.y - S.y * p.u) / 2.0)
	p.over()
	return p


func row(i: int) -> void:
	## A page taller than 2532 x 1170: 0 = the header stays at the top, 1 / 2 = the rows between stand in the middle, a little further apart, so touches
	## never meet (bar() keeps to the foot by itself).
	var spare := maxf(size.y - S.y * u, 0.0)
	var gap := minf(spare / 3.0, 40.0 * u)
	o.y = [minf(spare / 6.0, 45.0 * u) if spare > 0.0 else (size.y - S.y * u) / 2.0, (spare - gap) / 2.0, (spare + gap) / 2.0][i]


func need() -> float:
	## 44 pt in shape px.
	return 44.2 / (UiKit.pt_per_px(m.get_viewport().get_visible_rect().size) * m.content.scale.y) / u


func foot() -> float:
	## Where a panel ends over the bottom bar, in the open row's y (928 on a 2532 x 1170 page).
	return (size.y - o.y) / u - 242.0


func line_px(pt: float) -> float:
	## The height of a line of words in shape px, never under the text floor.
	return maxf(pt * 3.0, Kit45.floor_px(m) / u) * 1.22


func wrap(t: String, pt: float, w: float, head := false) -> Array:
	var f: Font = UiKit.HEAD if head else UiKit.BODY
	var k := maxf(pt * 3.0, Kit45.floor_px(m) / u) / 100.0
	var out := []
	var cur := ""
	for word in t.split(" ", false):
		var next := word if cur == "" else cur + " " + word
		if cur != "" and f.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x * k > w:
			out.append(cur)
			cur = word
		else:
			cur = next
	return out + [cur] if cur != "" else out


func bold(words: Array, w: float) -> bool:
	## A row of keys has ONE kind of letters: the bold ones only when every word fits w at its smallest size.
	var px := int(round(Kit45.floor_px(m)))
	return words.all(func(t): return UiKit.HEAD.get_string_size(str(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= w * u + 1.0)


func btn(n: String, r: Rect2, word: String, call: Callable, lit := false, off := false, pt := 14.0) -> Button:
	## A key with its word and its touch.
	if n == "key-gold":                                  # (never lower than painted: its two halves would meet in a hard line)
		var q := at(r)
		art.calls.append(func(ci): HudI5.piece(ci, n, q, minf(u, q.size.y / 204.0), Color(0.5, 0.48, 0.46) if off else Color.WHITE))
	elif off:
		put(n, r, Color(0.66, 0.66, 0.66))
	else:
		key(n, r, lit, PageI5.lit())
	var col := Color("2a1608") if n == "key-gold" else (Kit45.INK44_OFF if off else Kit45.INK44)
	var g := HudI5.glass(n, r, 1.0)
	say(word, Rect2(g.position + Vector2(24, g.size.y * 0.2), g.size - Vector2(48, g.size.y * 0.4)), pt, col, true, 0, lit and not off)
	var b := hit(r, word, call, off)
	if n == "key-gold" and Sfx.kind_of(b) == "tap":
		Sfx.mark(b, "confirm")
	return b


func stroke(r: Rect2, col := HudI5.METAL) -> void:
	var q := at(r)
	art.calls.append(func(ci): ci.draw_rect(q, col))


func line(x0: float, x1: float, y: float) -> void:
	stroke(Rect2(x0, y - 1.5, x1 - x0, 3))


func edge(r: Rect2, rad: float, col := HudI5.METAL) -> void:
	## A round rim over a picture.
	var q := at(r)
	art.calls.append(func(ci):
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.set_corner_radius_all(int(rad * u))
		sb.set_border_width_all(maxi(1, int(round(5.0 * u))))
		sb.border_color = col
		ci.draw_style_box(sb, q))


func face(f: String, r: Rect2) -> void:
	## An army's face in a round window with its brass ring.
	var q := at(r)
	var t := Life44.avatar_tex(f)
	art.calls.append(func(ci):
		ci.draw_colored_polygon(pill(q), Color(0.02, 0.05, 0.07))
		if t != null:
			ArmiesI5._round(ci, t, q)
		ci.draw_arc(q.get_center(), q.size.x / 2.0, 0.0, TAU, 64, HudI5.METAL.lightened(0.15), 5.0 * u, true))


func tab_words(plate_r: Rect2, small: String, big: String) -> float:
	## The tabbed plate, its tab as wide as its two words (teal, white). Returns the y where its content starts.
	var fl := Kit45.floor_px(m) / u
	var w1 := UiKit.BODY.get_string_size(small, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 * maxf(39.0, fl)
	var w2 := UiKit.HEAD.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 * maxf(51.0, fl)
	if 46.0 + w1 + 12.0 + w2 + 36.0 > 500.0:              # two long words (FAVOURITE and a long name): the head goes over the whole width, no tab and no screws
		var full := plate_r.size.x
		var at0 := plate_r.position
		w1 *= maxf(37.5, fl) / maxf(39.0, fl)
		w2 *= maxf(46.0, fl) / maxf(51.0, fl)
		put("machine-card", plate_r)
		var ln := at(Rect2(at0.x + 10.0, at0.y + 70.0, full - 20.0, 4.0))
		art.calls.append(func(ci): ci.draw_rect(ln, HudI5.METAL))
		if 34.0 + w1 + 20.0 + w2 + 34.0 > full:            # (a small phone: the name alone)
			say(big, Rect2(at0.x + 56.0, at0.y + 13.0, full - 112.0, 56), 17.0, Kit45.INK44, true, -1)
		else:
			say(small, Rect2(at0.x + 36.0, at0.y + 17.0, w1 + 2, 48), 12.5, Kit45.TEAL44, false, -1)
			say(big, Rect2(at0.x + full - 36.0 - w2, at0.y + 13.0, w2 + 2, 56), 46.0 / 3.0, Kit45.INK44, true, -1)
		return at0.y + 82.0
	var tab := clampf(56.0 + w1 + 24.0 + w2 + 46.0, 408.0, 500.0)
	var pad := maxf((tab - 102.0 - w1 - w2) / 3.0, 0.0) if tab == 408.0 else 0.0
	var x := plate_r.position.x
	var y := plate_r.position.y
	tabbed("quote-box", plate_r, tab)
	say(small, Rect2(x + 56 + pad, y + 14, w1 + 2, 48), 13.0, Kit45.TEAL44, false, -1)
	say(big, Rect2(x + tab - 46 - pad - w2, y + 10, w2 + 2, 56), 17.0, Kit45.INK44, true, -1)
	return y + 82.0


func over() -> void:
	art = HomeI5.Art.new()
	art.size = size
	st.add_child(art)


func at(r: Rect2) -> Rect2:
	return Rect2(o + r.position * u, r.size * u)


func put(n: String, r: Rect2, mod := Color.WHITE, mirror := false) -> void:
	var q := at(r)
	art.calls.append(func(ci): HudI5.piece(ci, n, q, u, mod, false, mirror))


func tabbed(n: String, r: Rect2, tab: float) -> void:
	## panel-tab / quote-box as ONE frame of any size: `tab` = the width of its tab.
	var q := at(r)
	art.calls.append(func(ci): HudI5.tabbed(ci, n, q, tab, u))


func say(t: String, r: Rect2, pt: float, col := Kit45.INK44, head := true, align := 0, lit := false) -> void:
	var q := at(r)
	if lit:                                              # on a lit key: a dark edge under the word
		for d in [Vector2(0, 4), Vector2(3, 2), Vector2(-3, 2), Vector2(0, -2)]:
			say(t, Rect2(r.position + d, r.size), pt, Color(0.02, 0.03, 0.05, 0.42), head, align)
	art.calls.append(func(ci):
		if align > 0:                                    # to the right edge
			var f: Font = UiKit.HEAD if head else UiKit.BODY
			var w := minf(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(maxf(pt * u * 3.0, Kit45.floor_px(m))))).x, q.size.x)
			HomeI5._say(ci, m, t, Rect2(q.end.x - w, q.position.y, w + 1.0, q.size.y), pt * u * 3.0, col, head, -1)
		else:
			HomeI5._say(ci, m, t, q, pt * u * 3.0, col, head, align))


func pic(t: Texture2D, r: Rect2, col := Kit45.INK44, white := true) -> void:
	if t == null:
		return
	var q := at(r)
	var w: Texture2D = Kit45.white(t) if white else t
	art.calls.append(func(ci): ci.draw_texture_rect(w, q, false, col))


func hit(r: Rect2, text: String, call: Callable, off := false) -> Button:
	## The touch: 44 pt or more, also where the page is drawn smaller.
	var q := at(r)
	var least := need() * u
	var gx := maxf(least - q.size.x, 0.0) / 2.0
	var gy := maxf(least - q.size.y, 0.0) / 2.0
	var p := st.pt_of(q.grow_individual(gx, gy, gx, gy))
	var b := st.tap(p.position.x, p.position.y, p.size.x, p.size.y, call)
	b.text = text
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.TRANSPARENT)   # (the word is drawn by the art; tests and screen readers find it here)
	b.add_theme_font_size_override("font_size", 1)
	b.disabled = off
	b.clip_text = true
	b.draw.connect(func():
		if b.is_pressed():
			b.draw_colored_polygon(HudP1.round_rect_pts(Rect2(q.position - b.position, q.size), minf(q.size.x, q.size.y) / 2.0), Color(0, 0, 0, 0.28)))
	return b


func key(n: String, r: Rect2, lit := false, col := Color.WHITE) -> void:
	## A key; lit = its neutral lit painting in `col`, with a glow of that colour round it.
	put(n, r)
	if not lit:
		return
	var q := at(r)
	art.calls.append(func(ci): light(ci, n, q, u, col))


static func light(ci: CanvasItem, n: String, q: Rect2, k: float, col: Color, glass := true) -> void:
	## Key n in q lit in `col`: the glow round it, the glass, the light's edge along the rim. k = units per shape px.
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.set_corner_radius_all(int(minf(q.size.y, q.size.x) * 0.45))
	sb.shadow_color = Color(col, 0.55)
	sb.shadow_size = int(18.0 * k)
	ci.draw_style_box(sb, q.grow(-2.0 * k))
	if glass:
		HudI5.piece(ci, n + "-lit", q, k, lamp(col))
	var ln := StyleBoxFlat.new()
	ln.draw_center = false
	ln.set_corner_radius_all(int((minf(q.size.y / k, 132.0) / 2.0 - 7.0) * k))
	ln.set_border_width_all(maxi(1, int(round(4.0 * k))))
	ln.border_color = Color(col.lightened(0.35), 0.9)
	ci.draw_style_box(ln, q.grow(-7.0 * k))


static func letters(m, nodes: Array) -> void:
	## Keys and words that belong together (Kit45.Btn, Kit45.Txt) get one kind of letters: bold only when every one of them fits.
	var px := int(round(Kit45.floor_px(m)))
	var fits := nodes.all(func(n):
		var t: String = n.label if n is Kit45.Btn else n.text
		return UiKit.HEAD.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= n.size.x - (8.0 * n.u if n is Kit45.Btn else 0.0))
	if not HudI5.on() or fits:
		return
	for n in nodes:
		if n is Kit45.Btn:
			n.thin = true
		else:
			n.head = false
		n.queue_redraw()


static func skill_key(ci: CanvasItem, r: Rect2, pt_u: float, col := Color.TRANSPARENT) -> void:
	## The skill key of ARMIES at any width: its left half, its right half, the ring whole in the middle. col = lit in that colour.
	var k := minf(pt_u / 3.0, r.size.y / 153.0)
	HudI5.smooth(ci)
	if absf(r.size.x - 234.0 * k) < 8.0 * k:
		HudI5.piece(ci, "key-skill-choice", r, k)
		if col.a > 0.0:
			light(ci, "key-skill-choice", r, k, col)
		return
	var kq := minf(k, minf(r.size.x, r.size.y) / 132.0) * (1.0 if r.size.x > 60.0 * pt_u else 0.66)      # (a narrow key: rounder corners would cut its word)
	HudI5.piece(ci, "key-oval", r, kq)
	if col.a > 0.0:
		light(ci, "key-oval", r, kq, col)
	var o := Rect2(r.get_center().x - 45.0 * k, r.position.y + 9.0 * k, 90.0 * k, 90.0 * k)
	ci.draw_colored_polygon(pill(o), Color(0.02, 0.05, 0.07))
	ci.draw_arc(o.get_center(), 43.0 * k, 0.0, TAU, 64, HudI5.METAL, 4.0 * k, true)


static func skin(ci: CanvasItem, fam: String, state: String, r: Rect2, pt_u: float, tints: Dictionary, fill: float, over_only: bool) -> bool:
	## The older pages' pieces (Kit45, pt_u units per pt) in the painted parts. False = this family has none.
	var k := pt_u / 3.0
	var fit := func(w: float, h: float) -> float: return minf(k, minf(r.size.x / w, r.size.y / h))
	HudI5.smooth(ci)
	match fam:
		"KEY44":
			k = fit.call(132.0, 132.0)
			if r.size.y > 200.0 * k:                       # a card with a picture: a frame, not a key
				k = fit.call(110.0, 110.0)
				if not over_only:                          # its ground, without the panel's own screws: the picture lies there
					var bg := StyleBoxFlat.new()
					bg.bg_color = CARD_BG
					bg.set_corner_radius_all(int(round(CARD_R * k)))
					ci.draw_style_box(bg, r.grow(-1.0 * k))
				if state == "SELECTED":                    # the ONE rim, lit or not; again over the picture, whose corners follow its inside
					frame(ci, r, k, tints.get("lit", lit()), not over_only)
				else:
					rim(ci, r, k, {"DISABLED": Color(0.66, 0.66, 0.66), "PRESSED": Color(0.72, 0.72, 0.72)}.get(state, Color.WHITE))
				return true
			if not over_only:
				HudI5.piece(ci, "key-oval", r, k, {"DISABLED": Color(0.66, 0.66, 0.66), "PRESSED": Color(0.72, 0.72, 0.72)}.get(state, Color.WHITE))
			if state == "SELECTED":
				light(ci, "key-oval", r, k, tints.get("lit", lit()), not over_only)
		"GOLD44":
			k = fit.call(204.0, 204.0)                       # (never lower than painted: its screws would go flat)
			if not over_only:
				HudI5.piece(ci, "key-gold", r, k, {"DISABLED": Color(0.5, 0.48, 0.46), "PRESSED": Color(0.8, 0.8, 0.8)}.get(state, Color.WHITE))
		"PANEL44", "CONSOLE44", "NAV44":
			HudI5.piece(ci, "panel", r, fit.call(110.0, 110.0))
		"HEADER44":
			HudI5.piece(ci, "header", r, fit.call(100.0, 100.0))
		"WELL44", "FIELD44", "LEVEL44":
			k = fit.call(48.0, 48.0)
			HudI5.piece(ci, "chat-field", r, k)
			if state == "FOCUSED":
				var ln := StyleBoxFlat.new()
				ln.draw_center = false
				ln.set_corner_radius_all(int(18.0 * k))
				ln.set_border_width_all(maxi(1, int(round(4.0 * k))))
				ln.border_color = lit()
				ci.draw_style_box(ln, r.grow(-3.0 * k))
		"PROGRESS44":
			track(ci, r, fit.call(48.0, 24.0), fill, tints.get("fill", Kit45.seat()))
		"DIVIDER-H44", "DIVIDER-V44":
			ci.draw_rect(Rect2(r.position, Vector2(maxf(r.size.x, 1.0), maxf(r.size.y, 1.0))), HudI5.METAL)
		_:
			return false
	return true


static func card_k(sz: Vector2, pt_u: float) -> float:
	## A picture card's px per shape px, as skin() draws it; 0 = this key is too low for a card (a key's face).
	var k := minf(pt_u / 3.0, minf(sz.x, sz.y) / 132.0)
	return minf(pt_u / 3.0, minf(sz.x, sz.y) / 110.0) if sz.y > 200.0 * k else 0.0


static func rim(ci: CanvasItem, r: Rect2, k: float, mod := Color.WHITE) -> void:
	## Only the copper rim of the painted panel (10 px, corners of 30), nothing inside it: the frame of a picture card.
	if _rim == null:
		var im := HudI5.tex("panel").get_image()
		im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		im.clear_mipmaps()
		var sz := Vector2(im.get_size())
		for y in range(im.get_height()):
			for x in range(im.get_width()):
				var q := (Vector2(x + 0.5, y + 0.5) - sz / 2.0).abs() - (sz / 2.0 - Vector2(CARD_R, CARD_R))
				var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - CARD_R
				var px := im.get_pixel(x, y)
				px.a *= clampf(d + CARD_RIM + 0.5, 0.0, 1.0)
				im.set_pixel(x, y, px)
		im.generate_mipmaps()
		_rim = ImageTexture.create_from_image(im)
	HudI5.piece_of(ci, _rim, "panel", r, k, mod)


static func frame(ci: CanvasItem, r: Rect2, k: float, col: Color, glow := true) -> void:
	## The chosen card: its rim as a bright line with its glow, as wide and as round as the copper one it stands for.
	var ln := StyleBoxFlat.new()
	ln.draw_center = false
	ln.set_corner_radius_all(int(round(CARD_R * k)))
	ln.set_border_width_all(maxi(1, int(round(CARD_RIM * k))))
	ln.border_color = col.lightened(0.15)
	ln.shadow_color = Color(col, 0.5)
	ln.shadow_size = int(16.0 * k) if glow else 0
	ci.draw_style_box(ln, r)
	if TextProbe.on:
		TextProbe.note(ci, {"p": "rim", "r": r, "u": k})


static func track(ci: CanvasItem, r: Rect2, k: float, fill: float, col: Color) -> void:
	## A progress bar, filled 0..1.
	HudI5.piece(ci, "progress", r, k)
	var b := Rect2(r.position + Vector2(8, 6.5) * k, Vector2((r.size.x - 16.0 * k) * clampf(fill, 0.0, 1.0), r.size.y - 13.0 * k))
	if b.size.x >= b.size.y:
		ci.draw_colored_polygon(pill(b), col)


func bars(r: Rect2, fill: float, col: Color) -> void:
	var q := at(r)
	art.calls.append(func(ci): track(ci, q, u, fill, col))


static func symbol(ci: CanvasItem, id: String, r: Rect2, col := Kit45.INK44) -> void:
	## SPD / HP / ATK / GAR, bold as in B6-1, on a 42-unit square.
	var k := r.size.x / 42.0
	var c := r.get_center()
	var w := 4.2 * k
	var line := func(a: Vector2, b: Vector2) -> void:
		ci.draw_line(c + a * k, c + b * k, col, w, true)
		for e in [a, b]:
			ci.draw_circle(c + e * k, w / 2.0, col, true, -1.0, true)
	match id:
		"speed":
			ci.draw_arc(c + Vector2(0, 8) * k, 16.0 * k, PI, TAU, 40, col, w, true)
			line.call(Vector2(-16, 8), Vector2(-13.5, 10))
			line.call(Vector2(16, 8), Vector2(13.5, 10))
			line.call(Vector2(0, 8), Vector2(8, -4))
			ci.draw_circle(c + Vector2(0, 8) * k, 3.6 * k, col, true, -1.0, true)
		"health":
			ci.draw_circle(c, 16.5 * k, col, true, -1.0, true)
			for d in [Vector2(9, 0), Vector2(0, 9)]:
				ci.draw_line(c - d * k, c + d * k, Color("0b1218"), 4.6 * k, true)
		"attack":
			line.call(Vector2(-11, -9), Vector2(15, 14))
			line.call(Vector2(-11, 9), Vector2(15, -14))
			for y in [-11.5, 11.5]:
				ci.draw_arc(c + Vector2(-13.5, y) * k, 4.2 * k, 0.0, TAU, 24, col, 3.6 * k, true)
			line.call(Vector2(8, 0), Vector2(16, 0))
		"garrison":
			var pts := PackedVector2Array()
			for v in [Vector2(-14.5, -16), Vector2(14.5, -16), Vector2(13.5, 0), Vector2(10.5, 7), Vector2(0, 16.5), Vector2(-10.5, 7), Vector2(-13.5, 0)]:
				pts.append(c + v * k)
			ci.draw_colored_polygon(pts, col)
			pts.append(pts[0])
			ci.draw_polyline(pts, col, 1.2 * k, true)


static func pill(r: Rect2) -> PackedVector2Array:
	## A bar or a circle with round ends (no point twice: the triangulation needs that).
	var rad := minf(r.size.x, r.size.y) / 2.0
	var pts := PackedVector2Array()
	for i in range(48):
		var a := TAU * (i + 0.5) / 48.0
		var d := Vector2(cos(a), sin(a))
		pts.append(r.get_center() + d * rad + Vector2(signf(d.x) * (r.size.x / 2.0 - rad), signf(d.y) * (r.size.y / 2.0 - rad)))
	return pts


static func lit(f := "") -> Color:
	## The light of army f; without a name: of your army, on ARMIES of the one you look at (Menu.skin()).
	## RANDOM (or any other word) = no army yet.
	if f == "":
		var m = menu.get_ref() if menu != null else null
		f = m.skin() if m != null else str(GooTone.factions.get(GooTone.human, UiKit.last_faction()))   # (pause and result: the army you play)
	return LIGHTS.get(f, LIGHT_NONE)


static func lamp(col: Color) -> Color:
	## A colour as light through the neutral lit glass (its grey is about 0.6): never brighter than GLASS_MAX, one rule for all colours.
	var d := deep(col)
	return Color(d.r * 1.5 + 0.04, d.g * 1.5 + 0.04, d.b * 1.5 + 0.04, 1.0)


static func deep(col: Color) -> Color:
	## The colour as a ground for ivory words.
	var c := col.srgb_to_linear()
	var k := minf(1.0, pow(GLASS_MAX / maxf(c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722, 0.001), 1.0 / 2.2))
	return Color(col.r * k, col.g * k, col.b * k)


func pipe(x0: float, x1: float, y: float, h: float, flip := false) -> void:
	## The menu's pipe: its bands repeat at their own size; flip = the mirror (the right half of a page).
	var q := at(Rect2(x0, y, x1 - x0, h))
	art.calls.append(func(ci): HudI5.piece(ci, "menu-tube-straight", q, u * h / 93.0, Color.WHITE, false, flip))


func sleeve(x: float, y: float, h: float, flip := false) -> void:
	## One brass band round a pipe; x = its outer edge towards the screen's side, y = the pipe's middle.
	var w := 60.0 * h / 111.0
	put("menu-sleeve", Rect2(x - (w if flip else 0.0), y - h / 2.0, w, h), Color.WHITE, flip)


func both(call: Callable) -> void:
	## call(x -> px, flip): once for the left side, once mirrored for the right.
	call.call(func(x: float) -> float: return x, false)
	call.call(func(x: float) -> float: return S.x - x, true)


func bar(sel: String) -> void:
	## The bottom bar, in the frame that stands while pages change (MenuFrame).
	var f: MenuFrame = m.frame_i5()
	f.part("bar", self, "%s|%s|%s" % [sel, lit(), m._is_main], func(p): p.bar(sel))
	var q := f.page_of("bar")
	if q != null:
		q._bar(sel)


func top(title: String, sub: String, back := Callable(), back_word := "") -> void:
	var f: MenuFrame = m.frame_i5()
	Progression.level()
	var sig := "%s|%s|%s|%s|%s|%s|%s|%s" % [Sfx.heard(), title, sub, back, back_word, Progression.balance("soft"), Progression.balance("premium"), Progression.xp]
	f.part("top", self, sig, func(p): p.top(title, sub, back, back_word))
	var q := f.page_of("top")
	if q != null:
		q._top(title, sub, back, back_word)


func sides(reach := 200.0, joined := false) -> void:
	## The pipes from the screen's sides to the page's panel. joined = the left one ends in a collar of the page's own (the vat window's).
	var f: MenuFrame = m.frame_i5()
	f.part("side", self, "%s|%s" % [reach, joined], func(p): p.sides(reach, joined))
	var q := f.page_of("side")
	if q == null:
		return
	var x0 := (-page.x - o.x) / u
	q.pipe(x0, reach, 383, 114)
	q.pipe(2500.0 - reach if reach <= 200.0 else 2532.0 - reach, x0 + full.x / u, 383, 114, true)
	q.both(func(x: Callable, fl: bool):
		if fl or not joined:
			q.sleeve(x.call(38.0), 440.0, 136, fl))


static var _ink := {}


static func ink_box(t: Texture2D, side: float) -> Rect2:
	## The painted part of an icon drawn `side` large (its clear border left out).
	if t == null:
		return Rect2(0, 0, side, side)
	if not _ink.has(t):
		var img := t.get_image()
		if img.is_compressed():
			img.decompress()
		var b := img.get_used_rect()
		_ink[t] = Rect2(Vector2(b.position) / Vector2(img.get_size()), Vector2(b.size) / Vector2(img.get_size()))
	return Rect2(_ink[t].position * side, _ink[t].size * side)


func _bar(sel: String) -> void:
	m._bar_sel = sel
	## The bottom bar: pipe, two sleeves a side, housing, four keys, PLAY. It stays at the foot, also of a taller page.
	var keep := o
	o.y = size.y - S.y * u
	var x0 := (-page.x - o.x) / u
	var x1 := x0 + full.x / u
	pipe(x0, S.x / 2.0, 1026, 93)
	pipe(S.x / 2.0, x1, 1026, 93, true)
	both(func(x: Callable, f: bool):
		sleeve(x.call(200.0), 1072.5, 111, f)
		sleeve(x.call(279.0), 1072.5, 111, f))
	put("housing-left", Rect2(319, 996, 108, 153))
	put("housing-middle", Rect2(426, 996, 1680, 153))
	put("housing-right", Rect2(2105, 996, 108, 153))
	var seat := lit()
	var head := bold(TABS.map(func(t): return t[0]), 196)
	for it in TABS:
		var r := Rect2(it[1], 1006.5, 330, 132)
		var id: String = it[2]
		key("key-bottom", r, id == sel, seat)
		var t: Texture2D = HomeI5._house() if id == "home" else Kit45.art("NAV-%s-INK" % it[0])
		var ink := ink_box(t, 60.0)                          # icon and word = one group in the middle of the key, the same gap in every key (what is seen counts)
		var w := minf((UiKit.HEAD if head else UiKit.BODY).get_string_size(it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 * maxf(42.0, Kit45.floor_px(m) / u), 196.0)
		var gx := r.get_center().x - (ink.size.x + 15.0 + w) / 2.0
		pic(t, Rect2(gx - ink.position.x, 1041.5, 60, 60))
		say(it[0], Rect2(gx + ink.size.x + 15.0, 1046.5, w, 50), 14.0, Kit45.INK44, head, 0, id == sel)
		if not (id == "home" and m._is_main):
			Sfx.mark(hit(r, it[0], func(): m._on_tab(id)), "page")
	put("play-raised", Rect2(1029, 960, 474, 204))
	say("PLAY", Rect2(1107, 1018, 318, 84), 24.0, Color("2a1608"))
	hit(Rect2(1041, 966, 450, 183), "PLAY", func(): PlayPick.toggle(m))
	o = keep


func _top(title: String, sub: String, back := Callable(), back_word := "") -> void:
	## The page header on its pipe: name and what to do, SCRAP, CHIPS, LEVEL (-> PROFILE), sound, settings.
	var x0 := (-page.x - o.x) / u
	pipe(x0, 160, 49, 60)
	pipe(S.x - 160, x0 + full.x / u, 49, 60, true)
	both(func(x: Callable, f: bool): sleeve(x.call(80.0), 79.0, 72, f))
	put("header", Rect2(117, 6, 2298, 146))                 # (the touches stay 2 px lower than the keys: on a small phone they reach the screen's top)
	var fl := Kit45.floor_px(m) / u                         # everything in it round the middle of its glass (76): two lines as one block, keys, icons, words
	var ln := HudI5.two(76.0, 57.5, 0.7 * maxf(57.0, fl), 0.643 * maxf(39.0, fl))
	say(title, Rect2(183, ln.x - 31, 700, 62), 19.0, Kit45.INK44, true, -1)
	say(sub, Rect2(183, ln.y - 22.5, 980, 45), 13.0, Kit45.TEAL44, false, -1)
	if back.is_valid():
		key("key-oval", Rect2(860, 11, 390, 132))
		say(back_word, Rect2(890, 48, 330, 56), 13.0)
		Sfx.mark(hit(Rect2(860, 13, 390, 132), back_word, back), "back")
	var sx := 2235.0 - maxf(150.0, need() + 1.0)            # (a small phone: SOUND steps aside, so the two touches never meet)
	Progression.level()
	for it in [["CUR-1", "soft", 1300.0], ["CUR-2", "premium", 1558.0]]:
		pic(Kit45.art(it[0]), Rect2(it[2], 50, 52, 52))
		say(TopBar.group(int(Progression.balance(it[1]))), Rect2(it[2] + 70, 49, 130, 54), 15.0)
	for x in [1511.0, 1769.0]:
		var q := at(Rect2(x, 45, 3, 62))
		art.calls.append(func(ci): ci.draw_rect(q, HudI5.METAL))
	say("LEVEL %d" % int(Progression.level_for(Progression.xp)["level"]), Rect2(1782, 49, sx - 1794, 54), 15.0)
	hit(Rect2(1782, 13, sx - 1794 - maxf(need() - 144.0, 0.0) / 2.0, 132), "", m.show_profile).tooltip_text = "PROFILE"
	for x in [sx, 2235.0]:
		key("key-oval", Rect2(x, 11, 144, 132))
	pic(Kit45.art("ICON-SOUND"), Rect2(sx + 39, 43, 66, 66))
	pic(Kit45.art("ICON-SETTINGS"), Rect2(2274, 43, 66, 66))
	var cross := at(Rect2(sx + 54, 58, 36, 36))
	art.calls.append(func(ci):
		if not Sfx.heard():
			ci.draw_line(cross.position, cross.end, HomeI5.RED, 7.0 * u, true))
	var a := art
	hit(Rect2(sx, 13, 144, 132), "", func():
		Sfx.toggle_all()
		Sfx.play_ui("tap")
		a.queue_redraw()).tooltip_text = "SOUND"
	var gear := hit(Rect2(2235, 13, 144, 132), "", m.show_settings)
	gear.name = "SettingsGear"
	gear.tooltip_text = "SETTINGS"


static func plate(ci: Control, pt_u: float, rim: Color) -> void:
	## MenuBits.plate in the painted parts: a panel, or a round key for a small square (a skill's symbol).
	var r := Rect2(Vector2.ZERO, ci.size)
	HudI5.smooth(ci)
	if r.size.x <= 34.0 * pt_u and absf(r.size.x - r.size.y) < 1.0:
		ci.draw_texture_rect(HudI5.tex("key-round"), r, false)
		return
	var low := r.size.y < 60.0 * pt_u                      # (low plates: the plain frame, there is no room for screws)
	var own := rim.s > 0.72 and rim.v > 0.72 or not rim in [Color("96623a"), Color("b07a42"), Color("6e523a"), Color("60787c")]
	var bar := low and r.size.y >= 30.0 * pt_u             # (a name plate: the thick brass bar without screws)
	var k := minf(pt_u / 3.0, minf(r.size.x, r.size.y) / (93.0 if bar else (48.0 if low else 110.0)))
	HudI5.piece(ci, "hint-bar" if bar else ("chat-field" if low else "panel"), r, k)
	if bar:
		if own:                                            # the player's colour as light: strong at the rim, soft towards the middle
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(rim, 0.10)
			sb.border_color = Color(rim, 0.78)
			sb.border_blend = true
			sb.set_corner_radius_all(int(12.0 * k))
			sb.set_border_width_all(int(round(15.0 * k)))
			ci.draw_style_box(sb, r.grow(-11.0 * k))
		return
	if own:
		var ln := StyleBoxFlat.new()
		ln.draw_center = false
		ln.set_corner_radius_all(int(20.0 * k))
		ln.set_border_width_all(maxi(1, int(round(4.5 * k))))
		ln.border_color = rim
		ln.shadow_color = Color(rim, 0.35)
		ln.shadow_size = int(8.0 * k)
		ci.draw_style_box(ln, r.grow((-6.0 if low else -12.0) * k))
