class_name ArmiesI5
extends RefCounted
## ARMIES "B6-1" (Astra's interface round 6 in the painting of round 12), behind `--hud-i5`: the unit in the round window, its numbers in the tabbed
## plate, the five armies, the fixed skill with RESET, seven active and seven map skills. Same calls as Menu.show_armies.

const KEY_X := [676.0, 1052.0, 1428.0, 1804.0, 2180.0]   # the five armies across the panel under them
const VAT := Vector2(366, 440)                       # the middle of the vat window: on the side pipe's middle line


static func draw(m, sub: bool, rlock: bool) -> void:
	var st := MenuBits.stage(m, m.content, m.content.size)
	st.name = "ArmiesStage"
	m._stage = st
	var p := PageI5.open(m, st)
	var f: String = m._army
	var goo: Color = Rules.FACTIONS[f][1]
	var seat := PageI5.lit(f)
	# --- the pipes behind the page
	p.row(2)
	p.sides(200.0, true)
	# --- the vat window: pool, the living unit, the pouring stream, glass; its metal comes over the plate with the numbers
	VatWindow.draw(p, VAT, f, m._picked != "" and m._picked != f)
	m._picked = f
	# --- ring and name plate; the numbers stand under the plate, as wide as it, and nothing lies over anything
	p.put("machine-card", Rect2(102, 764, 528, 231))
	VatWindow.ring(p, VAT)
	VatWindow.word(p, VAT, str(UiKit.NAMES[f]))
	p.say(str(Rules.faction_trait(f)[0]).to_upper(), Rect2(146, 793 if p.tight else 783, 460, 42), 13.0, Kit45.INK44, true, -1)
	# the whole card says what the army's trait does (the name alone told nobody that AEGIS's Gookets reach further)
	var info := p.at(Rect2(566, 786 if p.tight else 783, 42, 42))
	p.art.calls.append(func(ci):
		var ic := info.get_center()
		ci.draw_arc(ic, info.size.x * 0.44, 0.0, TAU, 40, Kit45.TEAL44, info.size.x * 0.08, true)
		ci.draw_circle(ic - Vector2(0.0, info.size.x * 0.19), info.size.x * 0.06, Kit45.TEAL44, true, -1.0, true)
		ci.draw_line(ic - Vector2(0.0, info.size.x * 0.05), ic + Vector2(0.0, info.size.x * 0.24), Kit45.TEAL44, info.size.x * 0.1, true))
	p.hit(Rect2(112, 770, 508, 219), "TRAIT", func(): m._toggle_tip("trait", m._skills_slot))
	var stats := [["speed", "SPD"], ["health", "HP"], ["attack", "ATK"], ["garrison", "GAR"]]
	for j in range(4):
		var y := 844.0 + 37.0 * j
		var v := Rules.stat(f, str(stats[j][0]))
		var ics := str(stats[j][0])
		if p.tight:                                      # a small phone: two and two, no bars (the letters are taller than the painted lines)
			var x := 140.0 + 240.0 * (j % 2)
			y = 873.0 + 62.0 * (j / 2)
			p.say(str(stats[j][1]), Rect2(x, y - 28, 100, 56), 12.5, Kit45.TEAL44, false, -1)
			p.say("%d%%" % roundi(v * 100.0), Rect2(x + 98, y - 28, 124, 56), 12.5, Kit45.INK44, false, -1)
			continue
		var icq := p.at(Rect2(144, y - 20, 40, 40))
		p.art.calls.append(func(ci): PageI5.symbol(ci, ics, icq))
		p.say(str(stats[j][1]), Rect2(200, y - 20, 84, 40), 12.5, Kit45.INK44, false, -1)
		p.bars(Rect2(290, y - 12, 208, 24), v / 1.2, goo)
		p.say("%d%%" % roundi(v * 100.0), Rect2(500, y - 20, 100, 40), 12.5, Kit45.INK44, false, 1)
	# --- header
	p.row(0)
	p.top("ARMIES", "YOU'RE READY · UN-READY TO CHANGE" if rlock else "SKILLS · PICK ONE OF EACH",
			m._save_armies if sub else Callable(), "SAVE · LOBBY" if HudI5.net().in_room() or m._army_back == m.show_factions or m._army_back == m.show_setup else "SAVE · BACK")
	# --- the armies
	p.row(1)
	for i in range(m.FACTIONS.size()):
		var tf: String = m.FACTIONS[i]
		var r := Rect2(KEY_X[i], 164, 258, 132)
		var fw := p.at(Rect2(r.position + Vector2(57 - 43, 66 - 43), Vector2(86, 86)))
		var face := Life44.avatar_tex(tf)
		p.art.calls.append(func(ci): ci.draw_colored_polygon(PageI5.pill(fw), Color(0.02, 0.05, 0.07)))
		if face != null:
			p.art.calls.append(func(ci): _round(ci, face, fw))
		p.key("key-picture", r, tf == f, PageI5.lit(tf))
		p.say(str(UiKit.NAMES[tf]), Rect2(r.position + Vector2(98 if p.tight else 107, 41), Vector2(154 if p.tight else 138, 48)), 12.5, Kit45.INK44, not p.tight, 0, tf == f)
		Sfx.mark(p.hit(r, str(UiKit.NAMES[tf]), func():
			m._skill_tip = ""
			m.show_armies(tf)), "select")
	# --- the skills
	p.row(2)
	p.put("panel", Rect2(672, 308, 1766, 620))
	var rects := {}
	_skills(m, p, f, seat, rlock, rects)
	p.bar("armies")
	if m._skill_tip != "" and rects.has(m._skill_tip):
		m._skill_popup(m._skill_tip, rects[m._skill_tip], m._skills_slot)
	elif m._skill_tip == "trait":
		m._trait_sheet()


static func _skills(m, p: PageI5, f: String, seat: Color, rlock: bool, rects: Dictionary) -> void:
	var ult: String = Rules.FACTION_ULTIMATE_ID[f]
	var un := ArmyPresets.skill_name(ult).to_upper()
	var uic := Life44.skill_tex(ult)
	p.pic(uic if uic != null else ArmyPresets.icon(ult), Rect2(736, 367, 70, 70))
	p.say(un, Rect2(834, 369, 420, 66), 19.0, Kit45.INK44, true, -1)
	p.say("~%d s charge" % int(Rules.ult_charge_time(ult)), Rect2(1270, 375, 500, 54), 16.0, Kit45.MUTED44, false, -1)
	rects[ult] = p.at(Rect2(712, 339, 1380, 126))
	p.hit(Rect2(712, 339, 1380, 126), un, func(): m._toggle_tip(ult, m._skills_slot))
	var plain := ArmyPresets.is_default(f)
	var rk := Rect2(2124, 337, 278, 132)
	p.key("key-oval", rk)
	p.say("RESET", Rect2(rk.position + Vector2(24, 39), Vector2(230, 52)), 15.0, Kit45.MUTED44 if rlock or plain else Kit45.INK44)
	p.hit(rk, "RESET", func():
		ArmyPresets.reset(f)
		m._preset_changed()
		m.show_armies(), rlock or plain)
	var lo := ArmyPresets.loadout_for(f)
	var rows := [["ACTIVE SKILL · PICK ONE", Rules.ACTIVE_SKILLS, "active", 496.0], ["MAP SKILL · PICK ONE", Rules.MAP_SKILLS, "map", 708.0]]
	for row in rows:
		var y: float = row[3]
		var slot: String = row[2]
		p.say(row[0], Rect2(728, y - 24, 540 if p.tight else 450, 46), 13.0, Kit45.TEAL44, false, -1)
		var ln := p.at(Rect2(1290 if p.tight else 1190, y - 1, 1104 if p.tight else 1204, 3))
		p.art.calls.append(func(ci): ci.draw_rect(ln, HudI5.METAL))
		var ids: Array = row[1]
		var step := 1692.0 / ids.size()
		for i in range(ids.size()):
			var sid: String = ids[i]
			var r := Rect2(709.0 + step * i + (step - 234.0) / 2.0, y + 30.0, 234, 153)
			var open := Progression.is_unlocked("skill:" + sid)
			p.key("key-skill-choice", r, lo.get(slot, "") == sid, seat)
			var ink := Kit45.INK44 if open else Kit45.INK44_OFF
			var nm := ArmyPresets.skill_name(sid).to_upper()
			var ic := Life44.skill_tex(sid)
			p.pic(ic if ic != null else ArmyPresets.icon(sid), Rect2(r.position + Vector2(117 - 31, 54 - 31), Vector2(62, 62)), ink)
			p.say(str(m.SKILL_SHORT44.get(nm, nm.split(" ")[0])), Rect2(r.position + Vector2(12, 98), Vector2(210, 42)), 12.5 if nm.length() > 7 else 13.0, ink, not p.tight, 0, lo.get(slot, "") == sid)
			rects[sid] = p.at(r)
			var sb := p.hit(r, "", func():
				if Progression.is_unlocked("skill:" + sid) and not rlock:   # (READY: the tip shows, nothing changes)
					ArmyPresets.set_pick(f, slot, sid)
					m._preset_changed()
				m._skill_tip = sid
				m.show_skills(slot))
			sb.tooltip_text = nm
			Sfx.mark(sb, "select")


static func _round(ci: CanvasItem, t: Texture2D, r: Rect2) -> void:
	## A picture in a round window.
	var pts := PageI5.pill(r)
	var uv := PackedVector2Array()
	for q in pts:
		uv.append((q - r.position) / r.size)
	ci.draw_colored_polygon(pts, Color.WHITE, uv, t)


static func window(p: PageI5, hole: Rect2, f: String, jump := false) -> void:
	## The round window: Astra's water of that army, bubbles, the living unit, the glass, the ring. `hole` = the ring's square.
	var k := hole.size.x / 576.0
	var c := hole.get_center()
	var pool := p.at(Rect2(c - Vector2(232, 232) * k, Vector2(464, 464) * k))
	var goo: Color = Rules.FACTIONS[f][1]
	p.art.calls.append(func(ci):
		HudI5.smooth(ci)
		_water(ci, pool, f, goo))
	var unit := HomeUnit.boxed(p.st, p.at(Rect2(c - Vector2(222, 222) * k, Vector2(444, 444) * k)), f, Vector2(0.5, 0.90), 0.49 * p.u * k)
	if jump:
		unit.chosen()
	p.over()
	p.art.calls.append(func(ci): _front(ci, pool, f))
	var q := p.at(Rect2(c - Vector2(228, 228) * k, Vector2(456, 456) * k))
	p.art.calls.append(func(ci):
		HudI5.smooth(ci)
		ci.draw_texture_rect(HudI5.tex("porthole-glass"), q, false))
	p.put("porthole", hole)


static var _soft := {}                               # gradients: no steps, no edges


static func _grad(id: String, stops: Array, from: Vector2, to: Vector2, round := false) -> Texture2D:
	if not _soft.has(id):
		var g := Gradient.new()
		g.offsets = PackedFloat32Array(stops.map(func(s): return s[0]))
		g.colors = PackedColorArray(stops.map(func(s): return s[1]))
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
		var t := GradientTexture2D.new()
		t.width = 256
		t.height = 256
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL if round else GradientTexture2D.FILL_LINEAR
		t.fill_from = from
		t.fill_to = to
		_soft[id] = t
	return _soft[id]


static var _waters := {}                             # kept: a drawing does not hold its picture, and it would be drawn white


static func _painted(f: String) -> Texture2D:
	## Astra's water (round 13) for that army, or nothing yet. Named by the army's name: AEGIS is "solar" in the rules.
	if _waters.has(f):
		return _waters[f]
	var path := HudI5.DIR + "water-%s.jpg" % ("aegis" if f == "solar" else f)
	_waters[f] = load(path) if ResourceLoader.exists(path) else null
	return _waters[f]


static func _water(ci: CanvasItem, r: Rect2, f: String, goo: Color) -> void:
	var art := _painted(f)
	if art != null:
		_round(ci, art, r)
	else:                                                # until round 13 is here: soft light only
		var lit := goo.lightened(0.25)
		_round(ci, _grad("deep" + f, [[0.0, goo.darkened(0.50).lerp(Color("04262b"), 0.35)], [0.55, goo.darkened(0.70).lerp(Color("03181d"), 0.4)], [1.0, goo.darkened(0.90).lerp(Color("010a0e"), 0.5)]], Vector2(0.5, 0.45), Vector2(0.5, 1.02), true), r)
		_round(ci, _grad("floor" + f, [[0.0, Color(lit, 0.0)], [0.3, Color(lit, 0.16)], [0.75, Color(lit, 0.55)], [1.0, Color(lit, 0.85)]], Vector2(0.5, 0.56), Vector2(0.5, 1.0)), r)
		_round(ci, _grad("sky" + f, [[0.0, Color(lit, 0.55)], [1.0, Color(lit, 0.0)]], Vector2(0.38, -0.05), Vector2(0.38, 0.55), true), r)
		var g := _grad("glint", [[0.0, Color(1, 1, 1, 0.85)], [0.35, Color(1, 1, 1, 0.22)], [1.0, Color(1, 1, 1, 0.0)]], Vector2(0.5, 0.5), Vector2(0.5, 1.0), true)
		var s := r.size.x
		ci.draw_texture_rect(g, Rect2(r.position + Vector2(0.36, 0.90) * s, Vector2(0.28, 0.085) * s), false, lit.lightened(0.3))
	for b in [[-0.61, -0.29, 7.0], [-0.52, -0.23, 4.0], [-0.70, 0.02, 10.5], [-0.68, 0.23, 8.0], [-0.67, 0.31, 4.5], [-0.75, 0.21, 3.5], [-0.18, -0.65, 5.0], [0.56, -0.29, 4.0], [0.62, -0.21, 5.0], [0.59, -0.04, 8.5], [0.60, 0.04, 4.0], [0.57, 0.11, 4.0], [0.57, 0.33, 7.5], [0.50, 0.44, 5.5]]:
		var br: float = b[2] * r.size.x / 464.0
		_bubble(ci, r.get_center() + Vector2(b[0], b[1]) * r.size.x / 2.0, br, goo.lightened(0.55))


static func _front(ci: CanvasItem, r: Rect2, f: String) -> void:
	## The water in front of the unit: the same picture again over its lowest goo, coming in softly, so that it stands IN the ripples.
	var art := _painted(f)
	if art == null:
		return
	HudI5.smooth(ci)
	var steps := [[0.76, 0.0], [0.80, 0.10], [0.84, 0.34], [0.88, 0.62], [0.92, 0.8], [0.98, 0.9]]   # height in the window, strength
	for i in range(steps.size() - 1):
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for e in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i + 1, -1.0]]:
			var y: float = steps[e[0]][0]
			pts.append(Vector2(0.5 + float(e[1]) * sqrt(maxf(0.25 - (y - 0.5) * (y - 0.5), 0.0)), y))
			cols.append(Color(1, 1, 1, float(steps[e[0]][1])))
		var at := PackedVector2Array()
		for q in pts:
			at.append(r.position + q * r.size)
		ci.draw_polygon(at, cols, pts, art)


static func _bubble(ci: CanvasItem, c: Vector2, rad: float, col: Color) -> void:
	## Small and soft: clear in the middle, a lit skin that fades both ways, a highlight at the upper left, a weak light opposite.
	var skin := _grad("bubble", [[0.0, Color(1, 1, 1, 0.05)], [0.55, Color(1, 1, 1, 0.12)], [0.78, Color(1, 1, 1, 0.62)], [0.88, Color(1, 1, 1, 0.42)], [1.0, Color(1, 1, 1, 0.0)]], Vector2(0.5, 0.5), Vector2(0.5, 1.0), true)
	var spot := _grad("glint", [[0.0, Color(1, 1, 1, 0.85)], [0.35, Color(1, 1, 1, 0.22)], [1.0, Color(1, 1, 1, 0.0)]], Vector2(0.5, 0.5), Vector2(0.5, 1.0), true)
	var o := Vector2.ONE * rad * 1.15
	ci.draw_texture_rect(skin, Rect2(c - o, o * 2.0), false, Color(col, 0.8))
	var h := Vector2.ONE * rad * 0.62
	ci.draw_texture_rect(spot, Rect2(c + Vector2(-0.38, -0.40) * rad - h, h * 2.0), false)
	h *= 0.7
	ci.draw_texture_rect(spot, Rect2(c + Vector2(0.42, 0.45) * rad - h, h * 2.0), false, Color(col, 0.55))
