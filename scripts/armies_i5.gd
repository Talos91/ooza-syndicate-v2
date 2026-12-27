class_name ArmiesI5
extends RefCounted
## ARMIES "B6-1" (Astra's interface round 6 in the painting of round 12), behind `--hud-i5`: the unit in the round window, its numbers in the tabbed
## plate, the five armies, SKILLS / CUSTOM, the fixed skill with RESET, seven active and seven map skills. Same calls as Menu.show_armies.

const KEY_X := [579.0, 846.0, 1113.0, 1380.0, 1647.0]
const HOLE := Rect2(90, 158, 576, 576)


static func draw(m, sub: bool, rlock: bool) -> void:
	var st := MenuBits.stage(m, m.content, m.content.size)
	st.name = "ArmiesStage"
	m._stage = st
	var p := PageI5.open(m, st)
	var f: String = m._army
	var goo: Color = Rules.FACTIONS[f][1]
	var seat: Color = UiKit.accent(m.faction)
	var skills: bool = m._army_tab != "customize"
	var x0 := (-p.page.x - p.o.x) / p.u
	# --- the pipes behind the page
	p.row(2)
	p.pipe(x0, 200, 383, 114)
	p.pipe(2300, x0 + p.full.x / p.u, 383, 114, true)
	p.both(func(x: Callable, fl: bool): p.sleeve(x.call(38.0), 440.0, 136, fl))
	# --- the round window: water of its goo, the living unit, the glass, the ring
	var c: Vector2 = p.at(HOLE).get_center()
	var rad := 232.0 * p.u
	p.art.calls.append(func(ci): _water(ci, c, rad, goo))
	var box := p.at(Rect2(HOLE.get_center() - Vector2(222, 222), Vector2(444, 444)))
	var unit := HomeUnit.boxed(st, box, f, Vector2(0.5, 0.93), 0.50 * p.u)
	if m._picked != "" and m._picked != f:
		unit.chosen()
	m._picked = f
	p.over()
	var q := p.at(Rect2(HOLE.get_center() - Vector2(228, 228), Vector2(456, 456)))
	p.art.calls.append(func(ci):
		HudI5.smooth(ci)
		ci.draw_texture_rect(HudI5.tex("porthole-glass"), q, false))
	p.put("porthole", HOLE)
	# --- the plate under it: one frame, tab and all
	var plate := Rect2(90, 690, 552, 303)
	var subn := str(UiKit.SUBS.get(f, ""))
	subn = subn if subn != "" else "OOZE"
	var nm := str(UiKit.NAMES[f])
	var floor_u := Kit45.floor_px(m) / p.u                 # the tab is as wide as its two words
	var w1 := UiKit.BODY.get_string_size(subn, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 * maxf(39.0, floor_u)
	var w2 := UiKit.HEAD.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 * maxf(51.0, floor_u)
	var tab := clampf(56.0 + w1 + 24.0 + w2 + 46.0, 408.0, 500.0)
	var pad := maxf((tab - 102.0 - w1 - w2) / 3.0, 0.0) if tab == 408.0 else 0.0
	p.tabbed("quote-box", plate, tab)
	p.say(subn, Rect2(146 + pad, 704, w1 + 2, 48), 13.0, Kit45.TEAL44, false, -1)
	p.say(nm, Rect2(90 + tab - 46 - pad - w2, 700, w2 + 2, 56), 17.0, Kit45.INK44, true, -1)
	p.say(str(Rules.faction_trait(f)[0]).to_upper(), Rect2(146, 772, 460, 42), 13.0, Kit45.INK44, true, -1)
	var stats := [["speed", "SPD"], ["health", "HP"], ["attack", "ATK"], ["garrison", "GAR"]]
	for j in range(4):
		var y := 832.0 + 38.0 * j
		var v := Rules.stat(f, str(stats[j][0]))
		p.pic(UiKit.tex("res://assets/icons/%s.png" % str(stats[j][0])), Rect2(146, y - 21, 42, 42))
		p.say(str(stats[j][1]), Rect2(200, y - 20, 84, 40), 12.5, Kit45.INK44, false, -1)
		p.put("progress", Rect2(290, y - 12, 208, 24))
		var b := p.at(Rect2(298, y - 5.5, 192.0 * minf(1.0, v / 1.2), 11))
		p.art.calls.append(func(ci): ci.draw_colored_polygon(PageI5.pill(b), goo))
		p.say("%d%%" % roundi(v * 100.0), Rect2(500, y - 20, 100, 40), 12.5, Kit45.INK44, false, 1)
	# --- header
	p.row(0)
	p.top("ARMIES", ("YOU'RE READY · UN-READY TO CHANGE" if rlock else "SKILLS · PICK ONE OF EACH") if skills else "CUSTOMIZE · COMING SOON",
			m._save_armies if sub else Callable(), "SAVE · LOBBY" if Net.in_room() or m._army_back == m.show_factions or m._army_back == m.show_setup else "SAVE · BACK")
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
		p.key("key-picture", r, tf == f, Rules.FACTIONS[tf][1])
		p.say(str(UiKit.NAMES[tf]), Rect2(r.position + Vector2(107, 42), Vector2(138, 48)), 12.5, Kit45.INK44, true, 0, tf == f)
		p.hit(r, str(UiKit.NAMES[tf]), func():
			m._skill_tip = ""
			m.show_armies(tf))
	for it in [["SKILLS", 1914.0, "skills"], ["CUSTOM", 2178.0, "customize"]]:
		var r := Rect2(it[1], 164, 258, 132)
		var id: String = it[2]
		p.key("key-oval", r, (id == "skills") == skills, seat)
		p.say(it[0], Rect2(r.position + Vector2(24, 42), Vector2(210, 48)), 13.5, Kit45.INK44, true, 0, (id == "skills") == skills)
		p.hit(r, it[0], func():
			m._army_tab = id
			m.show_armies())
	# --- the skills
	p.row(2)
	p.put("panel", Rect2(672, 308, 1766, 620))
	var rects := {}
	if skills:
		_skills(m, p, f, seat, rlock, rects)
	else:
		p.say("COMING SOON", Rect2(772, 530, 1566, 90), 22.0)
		p.say("Skins for your syndicate. First delivery overdue.", Rect2(772, 630, 1566, 50), 14.0, Kit45.MUTED44, false)
	p.bar("armies")
	if skills and m._skill_tip != "" and rects.has(m._skill_tip):
		m._skill_popup(m._skill_tip, rects[m._skill_tip], m._skills_slot)


static func _skills(m, p: PageI5, f: String, seat: Color, rlock: bool, rects: Dictionary) -> void:
	var ult: String = Rules.FACTION_ULTIMATE_ID[f]
	var un := ArmyPresets.skill_name(ult).to_upper()
	var uic := Life44.skill_tex(ult)
	p.pic(uic if uic != null else ArmyPresets.icon(ult), Rect2(736, 356, 70, 70))
	p.say(un, Rect2(834, 358, 420, 66), 19.0, Kit45.INK44, true, -1)
	p.say("~%d s charge" % int(Rules.ult_charge_time(ult)), Rect2(1270, 364, 500, 54), 16.0, Kit45.MUTED44, false, -1)
	rects[ult] = p.at(Rect2(712, 328, 1380, 126))
	p.hit(Rect2(712, 328, 1380, 126), un, func(): m._toggle_tip(ult, m._skills_slot))
	var plain := ArmyPresets.is_default(f)
	var rk := Rect2(2124, 326, 278, 132)
	p.key("key-oval", rk)
	p.say("RESET", Rect2(rk.position + Vector2(24, 40), Vector2(230, 52)), 15.0, Kit45.MUTED44 if rlock or plain else Kit45.INK44)
	p.hit(rk, "RESET", func():
		ArmyPresets.reset(f)
		m._preset_changed()
		m.show_armies(), rlock or plain)
	var lo := ArmyPresets.loadout_for(f)
	var rows := [["ACTIVE SKILL · PICK ONE", Rules.ACTIVE_SKILLS, "active", 484.0], ["MAP SKILL · PICK ONE", Rules.MAP_SKILLS, "map", 696.0]]
	for row in rows:
		var y: float = row[3]
		var slot: String = row[2]
		p.say(row[0], Rect2(728, y - 24, 450, 46), 13.0, Kit45.TEAL44, false, -1)
		var ln := p.at(Rect2(1190, y - 1, 1204, 3))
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
			p.say(str(m.SKILL_SHORT44.get(nm, nm.split(" ")[0])), Rect2(r.position + Vector2(12, 98), Vector2(210, 42)), 12.5 if nm.length() > 7 else 13.0, ink, true, 0, lo.get(slot, "") == sid)
			rects[sid] = p.at(r)
			p.hit(r, "", func():
				if Progression.is_unlocked("skill:" + sid) and not rlock:   # (READY: the tip shows, nothing changes)
					ArmyPresets.set_pick(f, slot, sid)
					m._preset_changed()
				m._skill_tip = sid
				m.show_skills(slot)).tooltip_text = nm


static func _round(ci: CanvasItem, t: Texture2D, r: Rect2) -> void:
	## A picture in a round window.
	var pts := PageI5.pill(r)
	var uv := PackedVector2Array()
	for q in pts:
		uv.append((q - r.position) / r.size)
	ci.draw_colored_polygon(pts, Color.WHITE, uv, t)


static func _water(ci: CanvasItem, c: Vector2, rad: float, goo: Color) -> void:
	## The tank behind the glass: dark at the rim, its goo's light in the middle, a pool at the foot, bubbles.
	for i in range(14):
		var k := 1.0 - i / 14.0
		ci.draw_circle(c + Vector2(0, rad * 0.10 * (1.0 - k)), rad * k, goo.darkened(0.86 - 0.50 * (1.0 - k)).lerp(Color(0.01, 0.05, 0.07), 0.28), true, -1.0, true)
	var pool := PackedVector2Array()
	for i in range(33):
		var a := lerpf(0.62, PI - 0.62, i / 32.0)
		pool.append(c + Vector2(cos(a), sin(a)) * rad)
	ci.draw_colored_polygon(pool, Color(goo.darkened(0.15), 0.32))
	for b in [[-0.62, -0.18, 5.0], [-0.66, 0.06, 9.0], [-0.60, 0.22, 4.0], [-0.64, 0.33, 7.0], [0.62, -0.10, 6.0], [0.66, 0.12, 9.0], [0.60, 0.27, 5.0], [-0.18, -0.66, 5.0], [0.55, -0.34, 4.0]]:
		var q := c + Vector2(b[0], b[1]) * rad
		var br: float = b[2] * rad / 232.0
		ci.draw_circle(q, br, Color(goo.lightened(0.4), 0.25), true, -1.0, true)
		ci.draw_arc(q, br, 0.0, TAU, 20, Color(goo.lightened(0.6), 0.75), maxf(1.0, rad / 160.0), true)
