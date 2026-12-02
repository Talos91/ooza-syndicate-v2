extends SceneTree
## ONE MAIN COLOUR PROBE (0.30.7, Daniele 2026-12-02 on 0.30.6: "goo/units/ai/troop count/halo etc all one main color, whatever the
## player pick, default is the race color"). For every way a seat gets its colour - DEFAULT ("faction", each faction vs each other),
## PICKED (each YOUR COLOUR key), MIRROR (both seats the same faction) and COLOUR-BLIND (Rules.CB_FFA) - it builds each seat's
## materials the way the match does and checks that the goo (Mats.goo / Mats.ooze / GooTone.liquid = vats, tanks, flows, the HUD
## SEND tank + vessels via GooTone.mine), the unit (creature body hue after Mats.body_shift, its rim accent, its apparatus neon),
## the AI face and the count digits (VatCount.face_ink), the HUD's per-seat goo (Hud12.goo_of: top bar, ring) and the neon / halo / rings (Mats.light) all carry the seat colour's hue
## (HUE_TOL), that the default seat colour is the faction colour, that the two seats always differ, and that neutral stays light grey.
## RIMS (0.30.7 rims-0307, "Rims glow owner colour"): an owned platform's rim light (slot_platform.gd) == the seat colour in
## every case above, neutral = no light, and an owner change fades from the old colour on a material of its own.
## Headless:  Godot --headless --path . --script res://tests/one_colour_probe.gd
const HUE_TOL := 0.02
const VatCount := preload("res://scripts/vat_count.gd")
const FACTIONS := ["vex", "null", "bloom", "ember", "solar"]

var fails := 0
var checks := 0


func _initialize() -> void:
	Rules._colour_blind = 0
	for f in FACTIONS:
		for r in FACTIONS:
			_case("default %s vs %s%s" % [f, r, " (MIRROR)" if f == r else ""], f, r, "faction", false)
	for k in Rules.SEATS:
		_case("picked %s, vex vs ember" % k, "vex", "ember", k, false)
		_case("picked %s, mirror solar" % k, "solar", "solar", k, false)
	for f in FACTIONS:
		_case("colour-blind %s vs %s" % [f, "null"], f, "null", "faction", true)
		_case("colour-blind mirror %s" % f, f, f, "B", true)
	_neutral()
	# the fade needs the tree (a frame later): _process


var _step := 0
var _fp: Node3D
var _t := 0.0


func _process(dt: float) -> bool:
	_step += 1
	if _step == 2:
		_fp = _fade_start()
	elif _step > 2:
		_t += dt
		if _t > 1.2 or _step > 400:
			_fade_end(_fp)
			print("ONE COLOUR PROBE: %d checks, %d fails" % [checks, fails])
			print("ALL PASSED" if fails == 0 else "FAILED")
			quit(1 if fails > 0 else 0)
	return false


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  " + what)


static func gap(a: float, b: float) -> float:
	var d := absf(fposmod(a, 1.0) - fposmod(b, 1.0))
	return minf(d, 1.0 - d)


func _case(name: String, f: String, r: String, choice: String, cb: bool) -> void:
	var factions := {"A": f, "B": r}
	Rules._colour_blind = 1 if cb else 0
	Rules.assign_colors(["A", "B"], factions, "A", choice)
	Rules.apply_colour_blind(["A", "B"], "A")
	GooTone.factions = factions
	GooTone.human = "A"
	var line := name + ":"
	for s in ["A", "B"]:
		var seat: Color = Rules.seat_color(s)
		var fac: String = factions[s]
		var tex: Texture2D = load("res://assets/units/%s_texture_diffuse.png" % fac)
		var cr := Mats.creature(fac, s, tex)
		var v4 := Mats.is_v4(cr)
		var body_h := fposmod(float(Mats.V4_BODY_HUE[fac]) + float(cr.get_shader_parameter("hue_shift")), 1.0)
		var parts := {
			"goo": (Mats.goo(s).emission as Color).h, "ooze": (Mats.ooze(s).emission as Color).h,
			"liquid": GooTone.liquid(s, Color.BLACK).h, "unit body": body_h,
			"unit rim": (cr.get_shader_parameter("accent") as Color).h, "unit neon": (cr.get_shader_parameter("tint_color") as Color).h,
			"face/digits": VatCount.face_ink(s).h, "hud seat goo": Hud12.goo_of(s, {}).h, "neon": (Mats.light(s).emission as Color).h,
		}
		if s == "A":
			parts["hud goo"] = GooTone.mine(Color.BLACK).h
		check(v4, "%s %s is a v4 unit" % [name, s])
		for k in parts:
			check(gap(parts[k], seat.h) <= HUE_TOL, "%s seat %s %s hue %.3f vs seat %.3f" % [name, s, k, parts[k], seat.h])
		check(GooTone.liquid(s, Color.BLACK).is_equal_approx(seat), "%s seat %s goo == seat colour" % [name, s])
		var rim := _rim_of(s)
		check(rim.is_equal_approx(seat), "%s seat %s platform rim light %s == seat colour %s" % [name, s, rim.to_html(false), seat.to_html(false)])
		if choice == "faction" and not cb and s == "A":
			check(seat.is_equal_approx(Rules.FACTIONS[fac][1]), "%s default = the race colour" % name)
		line += " %s %s %s" % [s, fac, seat.to_html(false)]
	check(gap(Rules.seat_color("A").h, Rules.seat_color("B").h) > 0.05 or Rules.seat_color("A").v - Rules.seat_color("B").v > 0.2,
			"%s seats differ" % name)
	print(line)


func _platform(s: String) -> Node3D:
	var p: Node3D = (load(Slots3.PLATFORM_SCENE) as PackedScene).instantiate()
	p.call("mount", "Platform_Standard")
	p.call("set_seat", s)
	return p


func _rim_of(s: String) -> Color:
	## The owned rim light's colour (BLACK = none) of a fresh kit3 platform owned by `s`.
	var p := _platform(s)
	var c := Color.BLACK
	var surfs: Array = p.call("_rim_surfaces")
	check(not surfs.is_empty(), "platform %s has its painted body" % s)
	for e in surfs:
		var o := (e[0] as MeshInstance3D).get_surface_override_material(e[1]) as StandardMaterial3D
		if o != null and o.emission_enabled and o.emission_texture != null:
			c = o.emission
	p.free()
	return c


func _fade_start() -> Node3D:
	## An owner change in a running match: the rim fades from the old colour on a material of its own (not the shared one).
	Rules.assign_colors(["A", "B"], {"A": "vex", "B": "ember"}, "A", "faction")
	var p := _platform("A")
	root.add_child(p)
	var shared := ((p.call("_rim_surfaces") as Array)[0][0] as MeshInstance3D).get_surface_override_material(0)
	p.call("set_seat", "B")
	var e: Array = (p.call("_rim_surfaces") as Array)[0]
	var o := (e[0] as MeshInstance3D).get_surface_override_material(e[1]) as StandardMaterial3D
	check(o != null and o != shared and o.emission.is_equal_approx(Rules.seat_color("A")), "capture: rim starts its fade from the old owner's colour")
	check(p.get("_rim_tw") != null and (p.get("_rim_tw") as Tween).is_valid(), "capture: rim fade tween running (%.1f s)" % float(p.get("RIM_FADE")))
	return p


func _fade_end(p: Node3D) -> void:
	var e: Array = (p.call("_rim_surfaces") as Array)[0]
	var o := (e[0] as MeshInstance3D).get_surface_override_material(e[1]) as StandardMaterial3D
	check(o != null and o.emission.is_equal_approx(Rules.seat_color("B")), "capture: after the fade the rim = the new owner's colour")
	check(o == _platform_shared("B"), "capture: after the fade the rim is back on the shared (batched) material")
	p.call("set_seat", "")
	check(p.get("_rim_seat") == "", "lost: rim fades to dark")
	p.free()
	check(_rim_of("") == Color.BLACK, "neutral platform rim: no light")


func _platform_shared(s: String) -> Material:
	var q := _platform(s)
	var e: Array = (q.call("_rim_surfaces") as Array)[0]
	var m := (e[0] as MeshInstance3D).get_surface_override_material(e[1])
	q.free()
	return m


func _neutral() -> void:
	var g := GooTone.liquid("", GooTone.NEUTRAL_LIQUID)
	check(g.s < 0.12 and g.v > 0.7, "neutral goo light grey %s" % g.to_html(false))
	var n: Color = Mats.light("").emission
	check(n.s < 0.2 and n.v > 0.7, "neutral neon light grey %s" % n.to_html(false))
	var no := Mats.ooze_neutral().emission as Color
	check(no.s < 0.12 and no.v > 0.7, "neutral vat ooze light grey %s" % no.to_html(false))
