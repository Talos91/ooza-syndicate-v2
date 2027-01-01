class_name MatchScreens
extends RefCounted
## Alpha 21 UI pass - the in-match screens (SCREEN-SYSTEM.md 17 PAUSE, 18 VICTORY, 19 DEFEAT, 20 MATCH DETAILS and the
## YOU'RE OUT card), built with UiKit straight on the match's canvas (the menu's shell isn't there). A MatchScreens is
## the object UiKit's pieces want - `content` + `_pt_factor()` (the menu's live phone fit, so taps stay >= 44 pt and
## text >= 12.5 pt) - over one full-screen layer that swallows every tap under it. Hud (show_end / pause_menu /
## show_out_panel) build their pages through it:
##   open(layer, mobile, f)   clears `layer` for a page in faction f's accent (again for a resize or another page)
##   result(d)                VICTORY / DEFEAT: kicker, headline, name, the hero, stars, three metrics, the actions
## Round 04 (old-screens, Daniele LOCKED 2026-12-03): card / result / details draw on a 44 stage (PANEL44, KEY44, the gold
## GOLD44, life44 heroes); the Alpha 21 versions stay as card_v21 / result_v21 / details_v21 (unused).
##   details(d, table)        MATCH DETAILS: the per-seat stats of seat_table(), CONTINUE / BACK
##   card(d)                  PAUSE / YOU'RE OUT: a centred card - kicker, headline, a line, the hero, the actions
##   seat_table(sim, human)   every per-seat stat the Sim / Progression.seat_stats record (pure; test_match_report)
## Faction accent = UI identity; seat colours (Rules) appear only where they name a seat of this match.

const DEFEAT_INK := Color("f4c7bd")                 # DEFEAT.'s headline: a pale warning, never a celebration
const GOOD := Color("59e07a")
const BAD := Color("ff6b6b")
const STAR_OFF := Color("3d5561")

var layer: Control
var content: Control                                # where UiKit adds (the layer, or a page group inside it)
var mobile := false
var f := "vex"


static func open(parent: Control, is_mobile: bool, faction: String) -> MatchScreens:
	var s := MatchScreens.new()
	s.layer = parent
	s.mobile = is_mobile
	s.f = faction if UiKit.ACCENTS.has(faction) else "vex"
	s.clear()
	return s


func _pt_factor() -> float:
	## Menu._pt_factor's formula on this canvas: 0.0 on desktop (no minimum applies).
	if not mobile or layer == null or not layer.is_inside_tree():
		return 0.0
	var v := full()
	if v.x <= 0.0 or v.y <= 0.0:
		return 0.0
	return UiKit.K * minf(v.x / 1280.0, v.y / 720.0) * UiKit.pt_per_px(v)


func full() -> Vector2:
	return layer.get_viewport_rect().size


func vp() -> Vector2:
	## The area the screen lays out in: the viewport inside the device's safe area (UiKit.safe_insets).
	var ins := UiKit.safe_insets(full())
	return full() - Vector2(ins.x + ins.z, ins.y + ins.w)


func phone() -> bool:
	return _pt_factor() > 0.0


func margin() -> float:
	return maxf(26.0, vp().x * 0.024)


func clear() -> void:
	for c in layer.get_children():
		layer.remove_child(c)
		c.queue_free()
	var ins := UiKit.safe_insets(full())
	layer.position = Vector2(ins.x, ins.y)             # inside the notch / home-indicator bands
	layer.size = vp()
	content = layer


func backdrop(dim: float, art := false) -> void:
	## The dim over the match (it stays visible behind a card), or the faction's environment (the results);
	## either way the layer takes every tap, so nothing reaches the map or the HUD under it.
	var v := full()                                    # the dim / art covers the whole screen, bands included
	var at := -layer.position
	if art:
		var tex := UiKit.tex(UiKit.PAGES_ROOM)   # 45B (GAP-LIST §0): the room plate, not the sky city
		if tex != null:
			var r := TextureRect.new()
			r.texture = tex
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			r.size = v
			r.position = at
			r.modulate = Color(0.85, 0.85, 0.85)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.add_child(r)
	var shade := UiKit.rect(at, v, Color(UiKit.BASE, dim))
	shade.mouse_filter = Control.MOUSE_FILTER_STOP      # the bands outside the (inset) layer take taps too
	layer.add_child(shade)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP


func _group() -> Control:
	## A page group inside the layer (so a block can be centred after it is laid out); UiKit adds into it.
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(g)
	content = g
	return g


func _wrapped(text: String, size: float, col: Color, pos: Vector2, w: float, head := false) -> float:
	## A word-wrapped label; returns its height.
	var l := UiKit.label(self, text, size, col, head)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var h := UiKit.text_h(self, text, size, w, head)
	l.size = Vector2(w, h)
	UiKit.add(self, l, pos)
	return h


func _hero_block(x0: float, x1: float, top: float, bottom: float, mood := "") -> void:
	## The faction's unit, and its tag plate under it.
	var tag := str(UiKit.TAGS.get(f, ""))
	var tag_h := UiKit.line_h(self, 14, true) + 14.0
	var hs := minf(x1 - x0, bottom - top - tag_h - 8.0)
	var pos := Vector2(x0 + (x1 - x0 - hs) / 2.0, top + (bottom - top - tag_h - 8.0 - hs) / 2.0)
	UiKit.hero(self, f, pos, Vector2(hs, hs), false).self_modulate = Color(0.8, 0.8, 0.86) if mood == "loss" else Color.WHITE
	var tw := UiKit.text_w(self, tag, 14, true) + tag.length() * 2.0 + 30.0
	var tp := Vector2(pos.x + (hs - tw) / 2.0, pos.y + hs + 8.0)
	UiKit.band(self, Rect2(tp, Vector2(tw, tag_h)), 0.92)
	UiKit.add(self, UiKit.label(self, tag.to_upper(), 14, UiKit.INK, true, 2), tp + Vector2(15.0, 7.0))


# ------------------------------------------------------------------ 18 / 19: VICTORY / DEFEAT
func _split() -> float:
	## Where the hero column ends and the result's text column starts.
	return vp().x * (0.36 if phone() else 0.4)


func result_width() -> float:
	return vp().x - (_split() + margin() * 0.4) - margin() - 20.0


func reward_scale(base: float) -> float:
	## RewardStrip's `scale` for the result column: its text grown to the phone minimum, its XP bar (440 x scale)
	## still inside the column.
	return clampf(UiKit.px(self, 14) / 14.0, base, maxf(base, result_width() / 450.0))


func result_v21(d: Dictionary) -> Dictionary:
	## d: won, draw, kicker, headline, name, sub (a line under the name), stars (-1: not a mission), star_note,
	## metrics [[value, caption] x 3], primary [text, Callable], details (Callable; invalid: no MATCH DETAILS),
	## quiet [[text, Callable]...], extras [Control...] (Progression's strip, the rematch line: placed as they are).
	## Returns {"stars": [Mark...], "primary": Button, "page": Control}.
	clear()
	backdrop(0.4, true)
	var v := vp()
	var ph := phone()
	var mg := margin()
	var out := {"stars": []}
	var split := _split()
	var won0 := bool(d.get("won", false))
	_hero_block(mg, split - mg * 0.5, mg, v.y - mg, "win" if won0 else ("" if bool(d.get("draw", false)) else "loss"))
	var page := _group()
	var x := split + mg * 0.4
	var w := v.x - x - mg - 20.0                      # FIX 11: the plate (col + 20) keeps the safe margin
	var y := 0.0
	var title_h := 0.0
	var acc := MenuSkin.seat()                         # 0.24.5: kickers / accents follow the SEAT (cyan for seat A), never the faction
	UiKit.add(self, UiKit.label(self, str(d.get("kicker", "")).to_upper(), 13, acc, true, 3), Vector2(x, y))
	y += UiKit.line_h(self, 13, true) + 2.0
	var won := bool(d.get("won", false))
	var hcol := UiKit.INK if won else (UiKit.MUTED if bool(d.get("draw", false)) else DEFEAT_INK)
	var hsize := 60.0 if ph else 68.0
	var head := str(d.get("headline", ""))
	while hsize > 32.0 and UiKit.text_w(self, head, hsize, true) > w:   # the syndicate's longer lines shrink to fit
		hsize -= 4.0
	UiKit.add(self, UiKit.label(self, head, hsize, hcol, true), Vector2(x - 3.0, y))
	y += UiKit.line_h(self, hsize, true) + 2.0
	title_h = y
	var name_text := str(d.get("name", "")).to_upper()
	if name_text != "":
		UiKit.add(self, UiKit.label(self, name_text, 20, UiKit.INK, true), Vector2(x, y))
		y += UiKit.line_h(self, 20, true) + 4.0
	# iOS (Safari's 320-340 pt, a narrow column): where the quiet buttons need a second row, the sub line (the matchup -
	# MATCH DETAILS shows it too) gives them its height
	var quiet_rows := maxi(1, ceili((d.get("quiet", []) as Array).size() / 3.0))   # (three per row, equal widths)
	var sub := str(d.get("sub", ""))
	if quiet_rows > 1 and ph:
		sub = ""
	if sub != "":
		y += _wrapped(sub, 15, UiKit.MUTED, Vector2(x, y), w) + 6.0
	var stars := int(d.get("stars", -1))
	if stars >= 0:                                     # campaign missions: earned filled gold, and the count
		var ss := 34.0
		var sx := x
		for i in range(3):
			var mk := Mark.new()
			mk.kind = "star"
			mk.color = UiKit.STAR if i < stars else STAR_OFF
			mk.size = Vector2(ss, ss)
			UiKit.add(self, mk, Vector2(sx, y + 4.0))
			(out["stars"] as Array).append(mk)
			sx += ss + 18.0
		var cnt := UiKit.label(self, "%d / 3" % stars, 18, UiKit.STAR if stars > 0 else UiKit.DIM, true)
		UiKit.add(self, cnt, Vector2(sx + 4.0, y + 4.0 + (ss - UiKit.line_h(self, 18, true)) / 2.0))
		y += ss + 12.0
		var note := str(d.get("star_note", ""))
		if note != "":
			y += _wrapped(note, 13, UiKit.MUTED, Vector2(x, y), w) + 6.0
	page.add_child(UiKit.rect(Vector2(x, y), Vector2(w, 1.0), Color(UiKit.FRAME, 0.9)))
	y += 12.0
	var metrics: Array = d.get("metrics", [])
	var cw := w / maxf(1.0, float(metrics.size()))
	for i in range(metrics.size()):
		var mv: Array = metrics[i]
		UiKit.add(self, UiKit.label(self, str(mv[0]), 28, UiKit.INK, true), Vector2(x + i * cw, y))
		UiKit.add(self, UiKit.label(self, str(mv[1]), 13, UiKit.MUTED), Vector2(x + i * cw, y + UiKit.line_h(self, 28, true)))
	if not metrics.is_empty():
		y += UiKit.line_h(self, 28, true) + UiKit.line_h(self, 13) + 10.0
		page.add_child(UiKit.rect(Vector2(x, y), Vector2(w, 1.0), Color(UiKit.FRAME, 0.9)))
		y += 12.0
	for c in d.get("extras", []):                      # Progression's strip (kept whole), the rematch line...
		var ctl := c as Control
		page.add_child(ctl)                            # (in the tree first: a container measures its children there)
		var ms := ctl.get_combined_minimum_size()
		if ctl is RewardStrip:                         # its rows summed (the cached minimum lags a label behind)
			ms.y = 0.0
			for k in ctl.get_children():
				ms.y += (k as Control).get_combined_minimum_size().y
			ms.y += ctl.get_theme_constant("separation") * maxf(0.0, ctl.get_child_count() - 1)
		ctl.position = Vector2(x + maxf(0.0, (w - ms.x) / 2.0) if ctl is RewardStrip else x, y)
		ctl.size = Vector2(minf(ms.x, w) if ctl is RewardStrip else w, ms.y)
		y += ms.y + 10.0
	var prim: Array = d.get("primary", [])
	var det: Callable = d.get("details", Callable())
	# UX pass (Daniele 2026-11-04): two rows of the same total width - the primary (2 parts) + MATCH DETAILS (1 part), then
	# the quiet ways out sharing the second row in equal parts
	var gap := 10.0
	var dw := floorf((w - gap) / 3.0) if det.is_valid() else 0.0
	if not prim.is_empty():
		var pw := w - (dw + gap if det.is_valid() else 0.0)
		out["primary"] = UiKit.btn(self, str(prim[0]), Vector2(x, y), Vector2(pw, 52.0), prim[1], "primary", f, 17)
	if det.is_valid():
		UiKit.btn(self, "MATCH DETAILS", Vector2(x + w - dw, y), Vector2(dw, 52.0), det, "secondary", f, 15)
	y += UiKit.tap_h(self, 52.0) + 8.0
	var quiet: Array = d.get("quiet", [])
	var per := mini(maxi(quiet.size(), 1), 3)           # up to three per row, equal widths
	var qw := floorf((w - gap * (per - 1)) / per)
	for i in range(quiet.size()):
		var q: Array = quiet[i]
		if i > 0 and i % per == 0:
			y += UiKit.tap_h(self, 44.0) + 8.0
		UiKit.btn(self, str(q[0]), Vector2(x + (i % per) * (qw + gap), y), Vector2(qw, 44.0), q[1], "secondary", f, 14)
	if not (d.get("quiet", []) as Array).is_empty():
		y += UiKit.tap_h(self, 44.0)
	_result_plates(page, Rect2(x, 0.0, w, y), title_h, won0, bool(d.get("draw", false)))
	page.position.y = clampf((v.y - y) / 2.0, 24.0, maxf(24.0, v.y - y - 24.0))   # FIX 11: off the bottom edge
	out["page"] = page
	content = layer
	return out


func _result_plates(page: Control, col: Rect2, title_h: float, won: bool, draw: bool) -> void:
	## 40B2 WIN / LOSS: the text column on the dark-glass result plate, its title on the title plate - WIN with a warm light sweep,
	## LOSS cooler and darker with a faint crack. (Added behind everything already in the page.)
	var pl := Panel.new()
	pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pl.add_theme_stylebox_override("panel", MenuSkin.plate(0.94))
	pl.position = Vector2(col.position.x - 20.0, -16.0)
	pl.size = Vector2(col.size.x + 40.0, col.end.y + 32.0)
	page.add_child(pl)
	page.move_child(pl, 0)
	var tr := Rect2(col.position.x - 12.0, -8.0, col.size.x + 24.0, title_h + 12.0)
	var tp := Panel.new()
	tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tp.add_theme_stylebox_override("panel", MenuSkin.strip(1.0))
	tp.position = tr.position
	tp.size = tr.size
	if not won and not draw:
		tp.modulate = Color(0.55, 0.68, 0.95)
	elif won:
		tp.modulate = Color(1.18, 1.02, 0.8)
	page.add_child(tp)
	page.move_child(tp, 1)
	var fx := ResultFx.new()
	fx.position = tr.position
	fx.size = tr.size
	fx.mood = "win" if won else ("" if draw else "loss")
	page.add_child(fx)
	page.move_child(fx, 2)


class ResultFx extends Control:
	## Over the title plate: WIN a warm diagonal light sweep, LOSS a faint crack in the glass.
	var mood := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if mood == "win":
			# (designer 11 FIX 11: no diagonal streak across the title; the warm sheen stays)
			draw_rect(Rect2(3.0, 3.0, w - 6.0, h * 0.18), Color(1.0, 0.9, 0.62, 0.07))
		elif mood == "loss":
			var c := Color(0.82, 0.9, 1.0, 0.3)
			var p := PackedVector2Array([Vector2(w * 0.72, 3.0), Vector2(w * 0.69, h * 0.3), Vector2(w * 0.75, h * 0.52), Vector2(w * 0.7, h * 0.78), Vector2(w * 0.73, h - 3.0)])
			draw_polyline(p, c, 1.5, true)
			draw_polyline(PackedVector2Array([p[2], Vector2(w * 0.84, h * 0.62), Vector2(w * 0.88, h * 0.8)]), c, 1.2, true)
			draw_polyline(PackedVector2Array([p[1], Vector2(w * 0.6, h * 0.42)]), c, 1.0, true)


# ------------------------------------------------------------------ 20: MATCH DETAILS
func details_v21(d: Dictionary, table: Dictionary) -> void:
	## d: name, sub ("1v1 · 03:42"), outcome ("VICTORY"), back (Callable), primary [text, Callable] (or none),
	## notes [[kind "star"|"check"|"cross", text, ok]...] (a mission's stars and optional objective, over the table).
	clear()
	backdrop(0.55, true)
	var v := vp()
	var ph := phone()
	var mg := margin()
	var acc := MenuSkin.seat()                         # 0.24.5: kickers / accents follow the SEAT (cyan for seat A), never the faction
	var top := mg * (0.4 if ph else 0.7)
	var y := UiKit.title(self, mg, top, "AFTER ACTION", "MATCH DETAILS.", f, 34.0 * (0.8 if ph else 1.0)) + 10.0
	UiKit.back_link(self, v.x - mg, top, d.get("back", Callable()))
	var bh := UiKit.tap_h(self, 50.0)
	var bottom := v.y - mg * 0.5 - bh
	var prim: Array = d.get("primary", [])
	if not prim.is_empty():
		var bw := maxf(220.0, UiKit.text_w(self, str(prim[0]), 17, true) + 60.0)
		UiKit.btn(self, str(prim[0]), Vector2(v.x - mg - bw, bottom), Vector2(bw, 50.0), prim[1], "primary", f, 17)
	var sub := str(d.get("sub", ""))
	if sub != "":
		UiKit.add(self, UiKit.label(self, sub, 14, UiKit.MUTED), Vector2(mg, bottom + (bh - UiKit.line_h(self, 14)) / 2.0))
	var row_h := UiKit.line_h(self, 15) + (14.0 if ph else 16.0)
	var notes: Array = d.get("notes", [])
	var rows: Array = table.get("rows", [])
	var inner_h := (notes.size() + rows.size()) * row_h
	var head_h := 12.0 + maxf(UiKit.line_h(self, 18, true), UiKit.line_h(self, 12, true) + 10.0) + 10.0 + UiKit.line_h(self, 12, true) * 2.0 + 12.0
	var box := Rect2(mg, y, v.x - 2.0 * mg, minf(bottom - 12.0 - y, head_h + inner_h + 10.0))   # no taller than its rows
	UiKit.panel(self, box.position, box.size, f)
	var pad := 18.0
	var x0 := box.position.x + pad
	var x1 := box.end.x - pad
	var ty := box.position.y + 12.0
	UiKit.add(self, UiKit.label(self, str(d.get("name", "")).to_upper(), 18, UiKit.INK, true), Vector2(x0, ty))
	var outcome := str(d.get("outcome", ""))
	if outcome != "":                                  # the result chip, top right
		var ow := UiKit.text_w(self, outcome, 12, true) + outcome.length() + 24.0   # (+1 px a glyph: its spacing)
		var oh := UiKit.line_h(self, 12, true) + 10.0
		content.add_child(UiKit.rect(Vector2(x1 - ow, ty), Vector2(ow, oh), Color(UiKit.FRAME, 0.7)))
		UiKit.add(self, UiKit.label(self, outcome, 12, UiKit.INK, true, 1), Vector2(x1 - ow + 11.0, ty + 5.0))
	ty += maxf(UiKit.line_h(self, 18, true), UiKit.line_h(self, 12, true) + 10.0) + 10.0
	# the header row
	var cols: Array = table.get("cols", [])
	var label_w := (x1 - x0) * (0.4 if cols.size() <= 2 else 0.3)
	var col_w := (x1 - x0 - label_w) / maxf(1.0, float(cols.size()))
	var lh := UiKit.line_h(self, 12, true)
	var two := false                                   # "YOU / SOLAR" on one line, or over two where it doesn't fit
	for c in cols:
		two = two or UiKit.text_w(self, "%s / %s" % [c["head"], c["faction"]], 12, true) + 16.0 > col_w - 12.0
	var hh := lh * (2.0 if two else 1.0)
	UiKit.add(self, UiKit.label(self, "MATCH STAT", 12, acc, true, 2), Vector2(x0 + 12.0, ty + hh - lh))
	for i in range(cols.size()):
		var c: Dictionary = cols[i]
		# (an escaped newline: the literal one this had became "\r\n" in a CRLF checkout, and the second line of a
		# two-line head fell onto the first row - HUD pass: the names made two-line heads common)
		var hl := UiKit.label(self, ("%s\n%s" if two else "%s / %s") % [c["head"], c["faction"]], 12, acc, true, 1)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hl.clip_text = true
		hl.size = Vector2(col_w - 12.0, hh)
		UiKit.add(self, hl, Vector2(x0 + label_w + i * col_w, ty))
		var cw := minf(46.0, col_w - 12.0)             # the seat's own colour: which side of the board it was
		var bx := x0 + label_w + (i + 1) * col_w - 12.0 - cw
		content.add_child(UiKit.rect(Vector2(bx, ty + hh + 9.0), Vector2(cw, 3.0), Rules.seat_color(str(c["seat"]))))
		if c.has("f"):                                 # its race emblem beside the colour
			UiKit.emblem_rect(self, str(c["f"]), Vector2(bx - 24.0, ty + hh + 1.0), 19.0)
	ty += hh + 26.0
	content.add_child(UiKit.rect(Vector2(x0, ty - 1.0), Vector2(x1 - x0, 1.0), Color(UiKit.FRAME, 0.9)))
	# the rows (a mission's notes first), scrolling when they don't fit
	var avail := box.end.y - 8.0 - ty
	var scroll := TouchScroll.new()
	scroll.position = Vector2(x0, ty)
	scroll.size = Vector2(x1 - x0, avail)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if inner_h > avail else ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_PASS
	inner.custom_minimum_size = Vector2(x1 - x0 - (14.0 if inner_h > avail else 0.0), inner_h)
	scroll.add_child(inner)
	var keep := content
	content = inner
	var ry := 0.0
	for n in notes:                                    # [kind, text, ok]
		var mk := Mark.new()
		mk.kind = str(n[0])
		var ok := bool(n[2])
		mk.color = (UiKit.STAR if ok else STAR_OFF) if mk.kind == "star" else (GOOD if ok else BAD)
		var ms := UiKit.line_h(self, 15) * 0.8
		mk.size = Vector2(ms, ms)
		UiKit.add(self, mk, Vector2(12.0, ry + (row_h - ms) / 2.0))
		var nl := UiKit.label(self, str(n[1]), 15, UiKit.INK if ok else UiKit.MUTED)
		nl.clip_text = true
		nl.size = Vector2(inner.custom_minimum_size.x - ms - 30.0, UiKit.line_h(self, 15))
		UiKit.add(self, nl, Vector2(ms + 24.0, ry + (row_h - UiKit.line_h(self, 15)) / 2.0))
		inner.add_child(UiKit.rect(Vector2(0, ry + row_h - 1.0), Vector2(inner.custom_minimum_size.x, 1.0), Color(UiKit.FRAME, 0.6)))
		ry += row_h
	for r in rows:                                     # [label, [value per column]]
		var ll := UiKit.label(self, str(r[0]), 15, UiKit.INK)
		UiKit.add(self, ll, Vector2(12.0, ry + (row_h - UiKit.line_h(self, 15)) / 2.0))
		var vals: Array = r[1]
		for i in range(vals.size()):
			var vl := UiKit.label(self, str(vals[i]), 15, UiKit.INK if i == 0 else UiKit.MUTED)
			vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			vl.size = Vector2(col_w - 12.0, UiKit.line_h(self, 15))
			UiKit.add(self, vl, Vector2(label_w + i * col_w, ry + (row_h - UiKit.line_h(self, 15)) / 2.0))
		inner.add_child(UiKit.rect(Vector2(0, ry + row_h - 1.0), Vector2(inner.custom_minimum_size.x, 1.0), Color(UiKit.FRAME, 0.6)))
		ry += row_h
	content = keep


# ------------------------------------------------------------------ 17: PAUSE, and YOU'RE OUT
func card_v21(d: Dictionary) -> Dictionary:
	## d: kicker, headline, body, actions [[text, Callable, kind]...] (the first is the primary), pairs [[text, Callable]]
	## (two side by side: the pause's toggles; placed after the first action), pairs2 (a second row of them under the
	## first: the pause's MUSIC toggles), glow (the hero's accent glow), dim.
	## No actions: a message card (the mission's closing line) - no hero either. Returns {"buttons": [Button...]} in
	## the order given (pairs after the actions).
	clear()
	backdrop(float(d.get("dim", 0.62)))
	var v := vp()
	var ph := phone()
	var mg := margin()
	var pad := float(d.get("pad", 28.0))
	var actions: Array = d.get("actions", [])
	var pairs: Array = d.get("pairs", [])
	var pairs2: Array = d.get("pairs2", []) if not pairs.is_empty() else []
	var bw := 520.0 if ph else 300.0
	for row in [pairs, pairs2]:
		for p in row:                                  # wide enough that the toggles' text never clips
			bw = maxf(bw, (UiKit.text_w(self, str(p[0]), 14, true) + 34.0) * (row as Array).size() + 10.0)
	var cw := minf(v.x - 2.0 * mg, (1080.0 if ph else 700.0) + bw - (520.0 if ph else 300.0))
	var row_h := float(d.get("row_h", 48.0))          # 0.22.4: PAUSE > SETTINGS (6 rows) overflowed a 585 px phone
	var row_gap := float(d.get("row_gap", 10.0))      # by ~8 px; that card alone asks for a tighter row_h/row_gap
	var bh := UiKit.tap_h(self, row_h)                # (never below the 44 pt tap minimum) - every other card()
	var rows := actions.size() + (1 if not pairs.is_empty() else 0) + (1 if not pairs2.is_empty() else 0)
	var col_h := maxf(0.0, rows * (bh + row_gap) - row_gap)   # caller keeps the defaults above and is unaffected
	if rows == 0:
		cw = minf(v.x - 2.0 * mg, 980.0 if ph else 620.0)
	var body := str(d.get("body", ""))
	var body_h := UiKit.text_h(self, body, 14, cw - 2.0 * pad) + 6.0 if body != "" else 0.0
	var head_h := UiKit.line_h(self, 12, true) + 2.0 + UiKit.line_h(self, 34, true) + 8.0
	var hero_h := minf(maxf(col_h, 230.0 if ph else 170.0), cw - bw - 3.0 * pad)   # a short column still shows the character
	var ch := pad + head_h + body_h + (10.0 + maxf(col_h, hero_h) if rows > 0 else 0.0) + pad
	# iOS (Safari's 320-340 pt: PAUSE > SETTINGS ran off the screen): the actions after the first go two to a row, then
	# the body line goes
	var act_pairs := false
	if ch > v.y - 12.0 and actions.size() > 2:
		act_pairs = true
		for k in range(1, actions.size()):             # wide enough that the halves' text never clips
			bw = maxf(bw, (UiKit.text_w(self, str(actions[k][0]), 14, true) + 30.0) * 2.0 + 10.0)
		bw = minf(bw, cw - 3.0 * pad - 120.0)
		rows = 1 + ceili((actions.size() - 1) / 2.0) + (1 if not pairs.is_empty() else 0) + (1 if not pairs2.is_empty() else 0)
		col_h = maxf(0.0, rows * (bh + row_gap) - row_gap)
		hero_h = minf(maxf(col_h, 230.0 if ph else 170.0), cw - bw - 3.0 * pad)
		ch = pad + head_h + body_h + 10.0 + maxf(col_h, hero_h) + pad
	if ch > v.y - 12.0 and body != "":
		ch -= body_h
		body = ""
		body_h = 0.0
	var pos := ((v - Vector2(cw, ch)) / 2.0).floor()
	pos.y = maxf(pos.y, 6.0)
	UiKit.panel(self, pos, Vector2(cw, ch), f, false, Color(UiKit.PANEL, 0.97))
	var y := UiKit.title(self, pos.x + pad, pos.y + pad, str(d.get("kicker", "")), str(d.get("headline", "")), f) + 6.0
	if body != "":
		y += _wrapped(body, 14, UiKit.MUTED, Vector2(pos.x + pad, y), cw - 2.0 * pad)
	y += 10.0
	var block_h := maxf(col_h, hero_h)
	var hs := minf(hero_h, block_h)
	if rows == 0:
		return {"buttons": []}
	UiKit.hero(self, f, Vector2(pos.x + pad + (cw - bw - 3.0 * pad - hs) / 2.0, y + (block_h - hs) / 2.0), Vector2(hs, hs), false)
	var bx := pos.x + cw - pad - bw
	var by := y + (block_h - col_h) / 2.0
	var out := {"buttons": []}
	for i in range(actions.size()):
		var a: Array = actions[i]
		var kind := str(a[2]) if a.size() > 2 else ("primary" if i == 0 else "secondary")
		var half := act_pairs and i > 0
		var aw := (bw - 10.0) / 2.0 if half else bw
		var ax := bx + (aw + 10.0 if half and (i - 1) % 2 == 1 else 0.0)
		if half and (i - 1) % 2 == 0 and i == actions.size() - 1:
			aw = bw                                    # an odd one out keeps the full width
		var b := UiKit.btn(self, str(a[0]), Vector2(ax, by), Vector2(aw, bh), a[1], kind, f, 16 if not half else 14)
		(out["buttons"] as Array).append(b)
		if not half or (i - 1) % 2 == 1 or i == actions.size() - 1:
			by += bh + row_gap
		if i == 0 and not pairs.is_empty():            # the toggles, side by side under the primary (one or two rows)
			for row in [pairs, pairs2]:
				if (row as Array).is_empty():
					continue
				var pw := (bw - 10.0 * float((row as Array).size() - 1)) / float((row as Array).size())   # n toggles, 10 px gaps
				for j in range((row as Array).size()):
					var p: Array = row[j]
					(out["buttons"] as Array).append(UiKit.btn(self, str(p[0]), Vector2(bx + j * (pw + 10.0), by), Vector2(pw, bh),
							p[1], "secondary", f, 14))
				by += bh + row_gap
	return out


# ------------------------------------------------------------------ ROUND 04 (old-screens, pattern C; Daniele LOCKED
# 2026-12-03, targets OLD-07..09): the match cards on a 44 stage over the dimmed live match - one PANEL44, Russo titles,
# KEY44 / gold GOLD44 keys, life44 hero cards and avatars. No goo pool under any hero (Daniele 2026-12-03).

const GOLD44 := Color("f0c846")                     # VICTORY's title
const RED44 := Color("f06e5a")                      # DEFEAT's title


func _stage44(dim := 0.66) -> Kit45.Stage:
	## The dim over the whole screen (bands included) + a wide 44 stage over the safe area; `self` is the font-floor host.
	clear()
	backdrop(dim)
	return Life44.overlay(layer, vp(), self, 0.0)


func _kk(st: Kit45.Stage) -> float:
	## The height of a key: 44, more on a small phone, where the stage is drawn smaller and 44 of its points are not 44 real ones.
	if not HudI5.on():
		return 44.0
	var k := 44.3 / maxf(UiKit.pt_per_px(layer.get_viewport().get_visible_rect().size) * st.get_global_transform().get_scale().y * st.u, 0.001)
	return k if k > 45.5 else 44.0


func _keys44(st: Kit45.Stage, x: float, y: float, w: float, items: Array, per: int, gap := 8.0) -> Array:
	## items [[label, Callable, kind]] in rows of `per` (the last row shares its width); a "primary" item = the gold key.
	var out := []
	var i := 0
	var kk := _kk(st)
	while i < items.size():
		var n := mini(per, items.size() - i)
		var kw := (w - gap * (n - 1)) / n
		for j in range(n):
			var a: Array = items[i + j]
			var gold := a.size() > 2 and str(a[2]) == "primary"
			var b := st.key("GOLD44" if gold else "KEY44", x + j * (kw + gap), y, kw, kk, str(a[0]).replace("  →", "").replace(" →", ""), a[1])
			if gold:
				Life44.gold(b)
			out.append(b)
		PageI5.letters(self, out.slice(-n))
		i += n
		y += kk + gap
	return out


func card(d: Dictionary) -> Dictionary:
	## d: kicker, headline, body, actions [[text, Callable, kind]...] (the first is the primary, gold), pairs / pairs2
	## [[text, Callable]] (rows of toggles after the first action: PAUSE > SETTINGS), players [[faction, name, nodes]]
	## (PAUSE, OLD-07: both players with avatar + node count). No actions: a message card. Returns {"buttons": [...]}.
	var st := _stage44(float(d.get("dim", 0.62)) + 0.08)
	var actions: Array = d.get("actions", [])
	var pairs: Array = d.get("pairs", [])
	var pairs2: Array = d.get("pairs2", []) if not pairs.is_empty() else []
	var players: Array = d.get("players", [])
	var wide := not pairs.is_empty() or actions.size() > 4
	var w := 600.0 if wide else 360.0
	var body := str(d.get("body", ""))
	var body_lines := 0 if body == "" else mini(4, body.split("\n").size() + int(body.length() / (w / 6.2)))
	var rest := actions.slice(1) if not actions.is_empty() else []
	for k in range(rest.size()):
		if (rest[k] as Array).size() < 3:
			rest[k] = (rest[k] as Array) + ["secondary"]
	var per := 3 if wide else 2
	var kr := _kk(st) + 8.0
	var key_rows := (1 if not actions.is_empty() else 0) + ceili(rest.size() / float(per)) + (1 if not pairs.is_empty() else 0) \
			+ (1 if not pairs2.is_empty() else 0)
	var h := 58.0 + players.size() * 40.0 + body_lines * 18.0 + (6.0 if body_lines > 0 else 0.0) + key_rows * kr + 8.0
	var x := floorf((st.W - w) / 2.0)
	var y := maxf(6.0, floorf((st.H - h) / 2.0))
	Life44.panel(st, x, y, w, h, str(d.get("headline", "")).trim_suffix("."), str(d.get("kicker", "")))
	var yy := y + 56.0
	for p in players:                                  # avatar, name, faction, nodes
		var pf := str(p[0])
		Life44.avatar(st, pf, x + 16.0, yy, 32)
		Life44.t44(st, x + 58.0, yy + 9.0, w - 200.0, str(p[1]), 13.0, Kit45.INK44, true, 0, true)
		Life44.t44(st, x + 58.0, yy + 25.0, w - 200.0, str(UiKit.NAMES.get(pf, pf.to_upper())), 11.0, UiKit.accent(pf), false, 0, true)
		Life44.t44(st, x + w - 16.0, yy + 16.0, 140, ("%d NODE" if int(p[2]) == 1 else "%d NODES") % int(p[2]), 13.0, Kit45.INK44, true, 2, true)
		yy += 40.0
	if body_lines > 0:
		Life44.t44(st, x + 16.0, yy, w - 32.0, body, 13.0, Kit45.MUTED44, false, 0, false, body_lines)
		yy += body_lines * 18.0 + 6.0
	var out := {"buttons": []}
	if actions.is_empty():
		return out
	var first: Array = actions[0]
	var fk := str(first[2]) if first.size() > 2 else "primary"
	out["buttons"].append_array(_keys44(st, x + 16.0, yy, w - 32.0, [[first[0], first[1], fk]], 1))
	yy += kr
	for row in [pairs, pairs2]:                        # the toggles, under the primary
		if (row as Array).is_empty():
			continue
		out["buttons"].append_array(_keys44(st, x + 16.0, yy, w - 32.0, row, (row as Array).size()))
		yy += kr
	out["buttons"].append_array(_keys44(st, x + 16.0, yy, w - 32.0, rest, per))
	return out


func result(d: Dictionary) -> Dictionary:
	## OLD-08 / OLD-09 VICTORY / DEFEAT (DRAW the same): the hero card (yours when you won, the winner's when you lost),
	## the panel - the title (gold / red), the joke, who and where, the reward chips, the level bar, the match numbers,
	## Dr. Vesk (or the room's rematch line) - and the keys: DETAILS, the quiet ways on, the gold primary.
	## d: won, draw, kicker, headline, name, sub, metrics [[value, caption]], primary [text, Callable], details (Callable),
	## quiet [[text, Callable]], extras [Control] (the online rematch Label is placed), hero [faction, kicker, name],
	## rewards (main.rewards), free (Rect2, screen px: the room the match HUD leaves, Hud12.pit). Returns {"primary": Button}.
	## anim-polish (12-14): with `free` the whole group (hero, panel, keys) sits inside it, centred, so nothing lands on the HUD's
	## top bar or skill rail, which stay drawn under the dim; the keys follow the panel instead of the screen's bottom.
	if d.has("scene"):                               # 2026-12-26: the match's own end is a scene (ResultPage); a mission keeps this card
		return ResultPage.draw(self, d)
	var st := _stage44(0.6)
	var won := bool(d.get("won", false))
	var draw := bool(d.get("draw", false))
	var g := result_box(st, d.get("free", null))
	var L: float = g["L"]
	var R: float = g["R"]
	var dy: float = g["top"] - 40.0                     # every y below was laid out with the panel's top at 40 pt
	var hero: Array = d.get("hero", [f, "WINNER" if won else ("DRAW" if draw else "BEATEN BY"), str(UiKit.NAMES.get(f, ""))])
	var hf := str(hero[0])
	var hw: float = g["hero"]                         # 220 pt; narrower only when the free room is
	var hc := st.key("KEY44", L + 10.0, 40 + dy, hw, 216, "", Callable())
	hc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Life44.card(hc, Life44.hero_tex(hf), true, Vector2(0.5, 0.42))
	Life44.t44(st, L + 24.0, 40.0 + 162.0 + dy, hw - 28.0, str(hero[1]), 11.0, UiKit.accent(hf))
	Life44.t44(st, L + 24.0, 40.0 + 177.0 + dy, hw - 28.0, str(hero[2]), 16.0, Kit45.INK44, true)
	var x := L + hw + 26.0
	var w := R - x
	Life44.panel(st, x, 40 + dy, w, 216, "")
	var title := "DRAW" if draw else ("VICTORY" if won else "DEFEAT")
	var title_txt := Life44.t44(st, x + 18.0, 48.0 + dy, 230, title, 40.0, Kit45.INK44 if draw else (GOLD44 if won else RED44), true)
	var counters: Array = []                           # J4 slice 2: the rewards count up (Juice.enter_result)
	Life44.t44(st, x + 250.0, 58.0 + dy, w - 268.0, str(d.get("kicker", "")), 11.0, Kit45.TEAL44)
	Life44.t44(st, x + 250.0, 72.0 + dy, w - 268.0, str(d.get("headline", "")), 15.0, Kit45.INK44, true)
	var sub: Array = str(d.get("sub", "")).split("\n")
	Life44.t44(st, x + 20.0, 100.0 + dy, w - 40.0, " · ".join(sub.slice(0, 2)), 12.0, Kit45.TEAL44)
	var cx := x + 20.0                                 # the reward chips: SCRAP, XP, CHIPS
	var rw = d.get("rewards", {})
	var tot := {"soft": 0, "xp": 0, "premium": 0}
	if rw is Dictionary:
		for l in (rw as Dictionary).get("lines", []):
			for k in tot.keys():
				tot[k] = int(tot[k]) + int((l as Dictionary).get(k, 0))
	for ch in [["CUR-1", "soft", "+%d SCRAP"], ["", "xp", "+%d XP"], ["CUR-2", "premium", "+%d CHIPS"]]:
		if int(tot[ch[1]]) <= 0 and ch[1] != "xp":
			continue
		st.piece("WELL44", cx, 120 + dy, 110, 26)
		var tx := cx + 10.0
		if str(ch[0]) != "":
			st.pic(Kit45.art(str(ch[0])), cx + 6.0, 124 + dy, 18, 18)
			tx = cx + 28.0
		var chip := Life44.t44(st, tx, 133.0 + dy, 110.0 - (tx - cx) - 6.0, str(ch[2]) % int(tot[ch[1]]), 12.0, Kit45.INK44, true, 0, true)
		counters.append([chip, str(ch[2]), int(tot[ch[1]])])
		cx += 118.0
	Progression.level()
	var lf: Dictionary = Progression.level_for(Progression.xp)
	Life44.t44(st, x + 20.0, 156.0 + dy, 80, "LEVEL %d" % int(lf.get("level", 1)), 13.0, Kit45.INK44, true)
	var bar := st.piece("PROGRESS44", x + 96.0, 160 + dy, w - 136.0, 8)
	bar.fill = clampf(float(lf.get("into", 0)) / maxf(1.0, float(lf.get("need", 1))), 0.0, 1.0)
	bar.tints = {"fill": Kit45.TEAL44}
	var mx := x + 20.0                                 # the match numbers (time, nodes held, captures)
	var metrics: Array = d.get("metrics", [])
	var mw := (w - 40.0) / maxf(1.0, metrics.size())
	for m in metrics:
		Life44.t44(st, mx, 176.0 + dy, mw - 8.0, str(m[0]), 15.0, Kit45.INK44, true)
		Life44.t44(st, mx, 194.0 + dy, mw - 8.0, str(m[1]).to_upper(), 10.0, Kit45.MUTED44)
		mx += mw
	var label_placed := false
	for e in d.get("extras", []):                      # the online rematch line, where Dr. Vesk speaks offline
		if e is Label:
			var r := st.R(x + 20.0, 212 + dy, w - 40.0, 40)
			(e as Label).position = r.position
			(e as Label).size = r.size
			(e as Label).clip_text = true
			st.add_child(e)
			label_placed = true
		elif e is Node:
			(e as Node).queue_free()                   # (the old reward strip: the chips above say it)
	if not label_placed:
		Life44.t44(st, x + 20.0, 214.0 + dy, 200, "DR. VESK", 11.0, Kit45.TEAL44)
		Life44.t44(st, x + 20.0, 229.0 + dy, w - 40.0, str(Life44.VESK["draw" if draw else ("win" if won else "loss")]), 13.0, Kit45.INK44)
	var by: float = g["keys"]
	var kh: float = g["kh"]                            # 44, taller where the stage is drawn under 0.77 pt per unit (taps >= 34 pt)
	var kx := L
	var prim: Array = d.get("primary", [])
	var det: Callable = d.get("details", Callable())
	var quiet: Array = d.get("quiet", [])
	var qws: Array = []                                # the quiet keys' widths, squeezed together if the row would reach the primary
	var room := R - L - (170.0 + 8.0 if not prim.is_empty() else 0.0) - (128.0 if det.is_valid() else 0.0)
	var need := 0.0
	for q in quiet:
		qws.append(clampf(UiKit.text_w(self, str(q[0]), 15.0, true) / st.u + 40.0, 90.0, 160.0))
		need += float(qws[-1]) + 8.0
	if need > room and need > 0.0:
		var k := maxf(room, 0.0) / need
		for i in range(qws.size()):
			qws[i] = maxf(float(qws[i]) * k, 64.0)
	if det.is_valid():
		st.key("KEY44", kx, by, 120, kh, "DETAILS", det)
		kx += 128.0
	for i in range(quiet.size()):
		var q: Array = quiet[i]
		st.key("KEY44", kx, by, float(qws[i]), kh, str(q[0]), q[1])
		kx += float(qws[i]) + 8.0
	var out := {}
	if not prim.is_empty():
		var pb := st.key("GOLD44", R - 170.0, by, 170, kh, str(prim[0]).replace("  →", "").replace(" →", ""), prim[1])
		Life44.gold(pb)
		out["primary"] = pb
	Juice.enter_result(st, title_txt, counters)        # J4 slice 2: the title drops in, the rest staggers in, rewards count up
	return out


const RESULT_W := 768.0        # hero + gap + panel: the 812 pt canvas less its 22 pt sides
const RESULT_H := 270.0        # the panel (216) + 10 + the key row (44)


func result_box(st: Kit45.Stage, free) -> Dictionary:
	## Where result() puts its group, in stage pt: L, R, top (the panel's top), keys (the key row's top), hero (its width).
	## No `free` rect: the 0.31.10 layout (panel at 40 pt, keys 110 pt over the bottom). With one (screen px, e.g. Hud12.pit):
	## the group centred inside it, 8 pt clear of its sides, as wide as it allows up to RESULT_W; the hero card gives up width
	## first (down to 150 pt) so the panel keeps its 446 pt.
	var ppu := UiKit.pt_per_px(full()) * st.u          # screen pt per stage unit (1.0 on the reference phones)
	var kh := maxf(44.0, ceilf(34.0 / maxf(ppu, 0.01)))
	if not (free is Rect2):
		return {"L": 22.0, "R": st.W - 22.0, "top": 40.0, "keys": st.H - 110.0, "hero": 220.0, "kh": 44.0}
	var fr: Rect2 = free
	fr.position -= layer.position                      # screen px -> this layer (inside the safe bands)
	var f := st.pt_of(fr).intersection(Rect2(0.0, 0.0, st.W, st.H))
	var gw := minf(RESULT_W, f.size.x - 16.0)
	var L := f.position.x + floorf((f.size.x - gw) / 2.0)
	var top := f.position.y + maxf(4.0, floorf((f.size.y - (RESULT_H - 44.0 + kh)) / 2.0))
	return {"L": L, "R": L + gw, "top": top, "keys": top + 226.0, "hero": clampf(gw - 472.0, 150.0, 220.0), "kh": kh}


func details(d: Dictionary, table: Dictionary) -> void:
	## MATCH DETAILS on the same panel: the per-seat numbers of seat_table() in two halves side by side (no scrolling),
	## BACK, the gold primary. d: name, sub, outcome, back, primary [text, Callable], notes (a mission's stars: lines).
	var st := _stage44(0.66)
	var L := 22.0
	var R := st.W - 22.0
	Life44.panel(st, L, 14, R - L, 238, "MATCH DETAILS", "%s · %s · %s" % [str(d.get("outcome", "")), str(d.get("name", "")).to_upper(),
			str(d.get("sub", "")).to_upper()])
	var cols: Array = table.get("cols", [])
	var rows: Array = table.get("rows", [])
	var notes: Array = d.get("notes", [])
	var y0 := 66.0
	if not notes.is_empty():
		var ns := []
		for n in notes:
			ns.append(("✓ " if bool(n[2]) else "✗ ") + str(n[1]))
		Life44.t44(st, L + 16.0, y0, R - L - 32.0, "   ".join(ns), 12.0, Kit45.MUTED44)
		y0 += 18.0
	var half := ceili(rows.size() / 2.0)
	var hw := (R - L - 48.0) / 2.0
	var vw := minf(80.0, (hw - 150.0) / maxf(1.0, cols.size()))
	var pitch := minf(22.0, (246.0 - y0 - 18.0) / maxf(1.0, half))
	for g in range(2):
		var gx := L + 16.0 + g * (hw + 16.0)
		for c in range(cols.size()):                   # the column heads: the seat's avatar line
			var col: Dictionary = cols[c]
			var cf := str(col.get("faction", ""))
			Life44.t44(st, gx + hw - (cols.size() - c) * vw + vw / 2.0, y0, vw, str(col.get("head", "")), 11.0,
					UiKit.accent(cf) if UiKit.ACCENTS.has(cf) else Kit45.TEAL44, true, 1)
		for i in range(half):
			var ri := g * half + i
			if ri >= rows.size():
				break
			var row: Array = rows[ri]
			var ry := y0 + 18.0 + i * pitch
			Life44.t44(st, gx, ry, hw - cols.size() * vw - 8.0, str(row[0]), 12.0, Kit45.INK44)
			var vals: Array = row[1]
			for c in range(vals.size()):
				Life44.t44(st, gx + hw - (vals.size() - c) * vw + vw / 2.0, ry, vw, str(vals[c]), 13.0, Kit45.INK44, true, 1)
	var by := st.H - 110.0
	var back: Callable = d.get("back", Callable())
	if back.is_valid():
		st.key("KEY44", L, by, 110, _kk(st), "BACK", back)
	var prim: Array = d.get("primary", [])
	if not prim.is_empty():
		Life44.gold(st.key("GOLD44", R - 170.0, by, 170, _kk(st), str(prim[0]).replace("  →", "").replace(" →", ""), prim[1]))


# ------------------------------------------------------------------ the verdict (Daniele 2026-09-28: "something more
# thematic for win/loss on the syndicate theme, kinda a joke in game lore") - [kicker, headline], one per match (the seed,
# so everyone in a room reads the same line); the outcome still reads first, and MATCH DETAILS keeps VICTORY / DEFEAT.
const WIN_LINES := [["QUARTERLY TARGETS: EXCEEDED", "HOSTILE TAKEOVER."], ["THE BOARD IS DELIGHTED", "MARKET CORNERED."],
		["SHAREHOLDERS: THRILLED", "ACQUISITION COMPLETE."], ["BONUSES ALL ROUND", "MONOPOLY ACHIEVED."]]
const LOSS_LINES := [["THE BOARD WOULD LIKE A WORD", "LIQUIDATED."], ["PLEASE CLEAR YOUR DESK", "BOUGHT OUT."],
		["SHAREHOLDERS: FURIOUS", "RESTRUCTURED."], ["YOUR ASSETS ARE THEIR ASSETS NOW", "ASSETS SEIZED."]]
const DRAW_LINES := [["NOBODY GETS A BONUS", "HUNG BOARD."], ["THE AUDITORS ARE CONFUSED", "MERGER PENDING."]]


static func verdict(won: bool, draw: bool, seed: int) -> Array:
	var pool: Array = DRAW_LINES if draw else (WIN_LINES if won else LOSS_LINES)
	return pool[absi(seed) % pool.size()]


# ------------------------------------------------------------------ the numbers
static func clock(t: float) -> String:
	return "%02d:%02d" % [int(t) / 60, int(t) % 60]


static func nodes_held(sim: Sim, seat: String) -> int:
	var held := 0
	for n in sim.nodes:
		if n["owner"] == seat and not sim.collapsed.get(n["id"], false):
			held += 1
	return held


static func seat_table(sim: Sim, human: String, heads := {}) -> Dictionary:
	## Every per-seat number this device can show (the Sim's events through Progression.seat_stats - the same counting
	## as the rewards and the server's report - plus the board at the end). {cols: [{seat, head, faction}], rows:
	## [[label, [value per column]]]}: you first, then every rival. Rows a match can't have
	## (relays on a map without them, skills with ABILITIES off, monsters nobody launched) are left out. heads (HUD
	## pass: seat -> [head, second line], Hud._seat_heads): a human column by the player's name over the faction, an AI
	## column by faction over its level; without it, YOU / ALLY / RIVAL over the faction.
	var seats: Array = sim.factions.keys()
	seats.sort()
	var order := [human]
	for s in seats:
		if s != human and sim.allied(s, human):
			order.append(s)
	for s in seats:
		if not s in order:
			order.append(s)
	var rivals := order.filter(func(s): return not sim.allied(s, human)).size()
	var cols := []
	var st := {}
	var rn := 0
	for s in order:
		var head := "YOU"
		if s != human:
			if sim.allied(s, human):
				head = "ALLY"
			else:
				rn += 1
				head = "RIVAL" if rivals == 1 else "RIVAL %d" % rn
		var fname := str(UiKit.NAMES.get(str(sim.factions[s]), str(sim.factions[s]).to_upper()))
		if heads.has(s):
			head = str(heads[s][0])
			fname = str(heads[s][1])
		cols.append({"seat": s, "head": head, "faction": fname, "f": str(sim.factions[s])})   # "f": its race emblem
		st[s] = Progression.seat_stats(sim, s)
	var rows := []
	var col := func(fn: Callable) -> Array:
		return order.map(func(s): return fn.call(s))
	rows.append(["Nodes held", col.call(func(s): return "%d / %d" % [nodes_held(sim, s), sim.nodes.size()])])
	rows.append(["Captures", col.call(func(s): return st[s]["captures"])])
	rows.append(["Nodes lost", col.call(func(s): return st[s]["nodes_lost"])])
	rows.append(["Sends", col.call(func(s): return st[s]["sends"])])
	rows.append(["Units lost in combat", col.call(func(s): return st[s]["units_lost_combat"])])
	rows.append(["Units lost to falls", col.call(func(s): return st[s]["units_lost_falls"])])
	if sim.has_relays:
		rows.append(["Relays fired", col.call(func(s): return st[s]["relay_fires"])])
		rows.append(["Rivals dropped by relays", col.call(func(s): return st[s]["void_drops"])])
	if sim.abilities_on:
		rows.append(["Skills used", col.call(func(s): return st[s]["skills"])])
	if order.any(func(s): return int(st[s]["monster_launches"]) > 0):
		rows.append(["Monsters launched", col.call(func(s): return st[s]["monster_launches"])])
		rows.append(["Units kicked off by monsters", col.call(func(s): return st[s]["monster_kicked"])])
	rows.append(["Final strength", col.call(func(s): return Rules.shown(sim.seat_strength(s)))])
	if order.any(func(s): return float(st[s]["out_at_s"]) >= 0.0):
		rows.append(["Out at", col.call(func(s): return clock(float(st[s]["out_at_s"])) if float(st[s]["out_at_s"]) >= 0.0 else "-")])
	return {"cols": cols, "rows": rows}


# ------------------------------------------------------------------ drawn marks
class Mark extends Control:
	## A star, a tick or a cross, drawn (the web build has no symbol-font fallback for them).
	var kind := "star"
	var color := Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		match kind:
			"star":
				var pts := PackedVector2Array()
				for i in range(10):
					var a := -PI / 2.0 + i * PI / 5.0
					pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
				draw_colored_polygon(pts, color)
			"check":
				draw_polyline(PackedVector2Array([c + Vector2(-0.8, 0.0) * r, c + Vector2(-0.25, 0.6) * r,
						c + Vector2(0.85, -0.65) * r]), color, maxf(2.0, r * 0.32), true)
			_:
				var w := maxf(2.0, r * 0.3)
				draw_line(c + Vector2(-0.7, -0.7) * r, c + Vector2(0.7, 0.7) * r, color, w, true)
				draw_line(c + Vector2(-0.7, 0.7) * r, c + Vector2(0.7, -0.7) * r, color, w, true)
