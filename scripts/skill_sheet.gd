class_name SkillSheet
extends RefCounted
## What stands in a skill's sheet over ARMIES (Menu._skill_popup): its clip, one short line, and its numbers. The line has no numbers: they stand in
## the rows, read from Rules.SKILLS each time, so they are always the ones in play. A new clip = web/clips/<id>.mp4 + its still assets/ui/clips/<id>.webp
## (a skill without a still shows its picture in the window and asks the site for nothing).

const SIZE := Vector2(716, 250)                    # points
const HEAD := 56.0                                 # title and kind
const PAD := 16.0
const LINES := {
	"surge": "One of your lines runs faster.",
	"spore_burst": "One of your vats makes units faster.",
	"pivot": "One of your vats becomes a " + Rules.GAT_NAME + " for a while.",
	"scorch": "Sets a bridge on fire. Enemies on it die.",
	"ghost_line": "A fake line. It draws fire, but never fights.",
	"sinkhole": "An enemy building drops a level. The smallest is destroyed.",
	"evac": "Most units on an enemy platform must leave.",
	"demolish": "Breaks a bridge. Everyone on it falls.",
	"relay_hack": "Turns an enemy relay, or jams it.",
	"quake": "All bridges to your platform fall. Your units on them too.",
	"sever": "A quick trap. Any bridge drops with everyone on it.",
	"backwash": "Pushes enemy lines on a bridge back.",
	"fog": "Hides an area from your enemies.",
	"portal": "Links two platforms. Lines go in here and come out there.",
	"overdrive": "All your lines run faster. Use relays anywhere.",
	"echo_split": "Your lines send out echoes. They stop enemy vats and weapons.",
	"superbloom": "All your vats make more units.",
	"core_meltdown": "Arm an attacking line. Part of it melts and kills the defenders.",
	"relay_aegis": "A platform and its neighbours: vats shoot and keep making units.",
}


static func line(id: String) -> String:
	return str(LINES.get(id, Rules.SKILLS[id]["desc"]))


static func kind(id: String) -> String:
	var sk: Dictionary = Rules.SKILLS[id]
	var k: String = {"active": "ACTIVE SKILL", "map": "MAP SKILL", "ultimate": "ULTIMATE"}.get(str(sk["slot"]), "")
	return k + (" · NEEDS RELAYS" if sk.get("needs_relays", false) else "")


static func rows(id: String) -> Array:
	var sk: Dictionary = Rules.SKILLS[id]
	var out := []
	for it in [["warn", "FALLS AFTER"], ["down", "BACK AFTER"], ["dur", "LASTS"]]:
		if sk.has(it[0]):
			out.append([it[1], _s(float(sk[it[0]]))])
	var ult: bool = str(sk["slot"]) == "ultimate"
	out.append(["READY EVERY", ("~" + _s(Rules.ult_charge_time(id))) if ult else _s(float(sk["cd"]))])
	return out


static func _s(v: float) -> String:
	return ("%d s" % roundi(v)) if is_equal_approx(v, roundf(v)) else ("%.1f s" % v)


static func box(m: Menu) -> Rect2:
	## Where the sheet stands (points; x is the menu's own): as large as SIZE, smaller where a small phone has no room above BACK and DONE.
	var st := Kit45.Stage.new()
	st.setup(m, m.content.size, true)
	var g: float = m._k44(st) / 44.0
	var big := g > 1.0                                 # (Menu._s44 draws the whole sheet larger then)
	var w := minf(SIZE.x, st.W / g - 12.0)
	var foot := st.H / g - (52.0 if big else 110.0)    # the top of the sheet's two keys
	st.free()
	if big:
		return Rect2(0, 2, w, minf(SIZE.y, foot - 2.0))
	return Rect2(0, maxf(18.0, (foot - SIZE.y) / 2.0), w, SIZE.y)


static func fill(m: Menu, o: Array, r: Rect2, id: String, state: String, locked: bool) -> void:
	var st: Kit45.Stage = o[0]
	var x: float = o[1]
	var y: float = o[2]
	if state != "":
		m._t44(st, x + r.size.x - PAD, y + 15.0, 240, state, 12.0, m.DANGER44 if locked else Kit45.TEAL44, true, 2)
	if locked:                                         # (the price is long: it must not touch the key's ends)
		for b in st.get_children():
			if b is Kit45.Btn and b.fam == "GOLD44":
				b.size_pt = 12.5
	# the window
	var h := r.size.y - HEAD - 14.0
	var w := h * 16.0 / 9.0
	var still := "res://assets/ui/clips/%s.webp" % id
	if ResourceLoader.exists(still):
		var pic := Life44.inset(st, load(still), x + PAD, y + HEAD, w, h, 6.0)
		SkillClip.over(pic, id, 6.0 * st.u)
	else:
		var back := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.008, 0.02, 0.028)
		sb.set_corner_radius_all(roundi(6.0 * st.u))
		back.add_theme_stylebox_override("panel", sb)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var q := st.R(x + PAD, y + HEAD, w, h)
		back.position = q.position
		back.size = q.size
		st.add_child(back)
		var t := Life44.skill_tex(id)
		st.pic(t if t != null else ArmyPresets.icon(id), x + PAD + w / 2.0 - 44.0, y + HEAD + h / 2.0 - 44.0, 88, 88)
	# the words and the numbers
	var tx := x + PAD + w + 20.0
	var tw := x + r.size.x - PAD - tx
	st.txt(line(id), tx, y + HEAD, tw, 62, 19.0, Kit45.INK44, false, 0, 2)
	var rr := rows(id)
	var ult: bool = str(Rules.SKILLS[id]["slot"]) == "ultimate"
	var ry := y + HEAD + h - 30.0 * rr.size() - (20.0 if ult else 0.0) + 15.0
	for it in rr:
		m._t44(st, tx, ry, 130, it[0], 14.0, Kit45.TEAL44, false, 0, true)
		m._t44(st, tx + 130.0, ry, tw - 130.0, it[1], 17.0, Kit45.INK44, true, 0, true)
		ry += 30.0
	if ult:
		m._t44(st, tx, ry - 4.0, tw, "Enemy kills speed it up", 13.0, Kit45.MUTED44, false, 0, true)
