extends SceneTree
## VIEWPORT SWEEP (📱 foldables 2026-12-14; Daniele 12-14: "a fix for new foldable phones so its playable especially samsung one of the
## last 2 generations and in general some kind of rule that scales interface and map so its at least playable"). Headless:
##   Godot --headless --path . -s tests/test_viewports.gd [-- verbose]
## Exit 0 = all passed. For every screen below (Samsung Galaxy Z Fold6 / Fold7 inner screen both ways up and cover screen, Z Flip6 /
## Flip7 main and cover screen, the reference phones, and a sweep of aspects 1:1 .. 2.6:1 x short sides 320 .. 1000 CSS px) it sets
## up the game's own canvas (stretch canvas_items / expand from 1280 x 720) at that CSS size and checks the VIEWPORT RULE
## (rules.gd, scripts/view_fit.gd):
##   - state: the targets that must play do (a Fold's near-square inner screen held upright included); a flip's cover screen says
##     SCREEN TOO SMALL; an upright phone says TURN SIDEWAYS; web/fullscreen-gate.js carries the same three numbers;
##   - HUD (P1, Hud12.zones): bar, keys and skill rail inside the safe area, not on each other, keys >= the tap floor;
##   - MAP: every POOL3 map's start view (Board3.view_rect: rims, tower tops) inside the pit after the game's own fit and lens shift,
##     and its smallest node tap target (phone_fit's measure) >= Rules.VIEW_TAP_FLOOR_PT;
##   - MENU: the 1280 x 720 page fits the screen and keeps room for six 44 pt rows (no scrolling);
##   - the reference phones (812 x 375, 844 x 390) are unchanged: HUD factor 1.0 and the locked camera distance.
## The device sizes are from spec sites / arithmetic (INFERRED where noted), never a real device: docs/VIEWPORT-RULE.md.
## Count screens (VatCount, built by a running match) are not in this view rect; the game's own fit includes them.

const TAP_FALLBACK := 33.0
const BASE := Vector2(1280, 720)

# name -> [css size as held (w, h), insets in pt (left, top, right, bottom), expected state ("" = any)]
const TARGETS := {
	"phone-ref-812x375":   [Vector2(812, 375), Vector4(44, 0, 0, 0), "play"],    # the GMN / round-12 reference (notch left)
	"control-19.5x9":      [Vector2(844, 390), Vector4(47, 0, 0, 0), "play"],    # iPhone 13/14 class, the second reference
	"fold7-inner-land":    [Vector2(1092, 984), Vector4.ZERO, "play"],           # 1968 x 2184 @ DPR 2.0 (yesviz)
	"fold7-inner-port":    [Vector2(984, 1092), Vector4.ZERO, "play"],           # the same held upright (1.11 : 1)
	"fold7-inner-d3-land": [Vector2(728, 656), Vector4.ZERO, "play"],            # @ DPR 3.0 (bigger display-size setting; INFERRED)
	"fold7-inner-d3-port": [Vector2(656, 728), Vector4.ZERO, "play"],
	"fold6-inner-land":    [Vector2(1080, 928), Vector4.ZERO, "play"],           # 1856 x 2160 @ 2.0 (INFERRED)
	"fold6-inner-port":    [Vector2(928, 1080), Vector4.ZERO, "play"],
	"fold7-cover":         [Vector2(840, 360), Vector4.ZERO, "play"],            # 1080 x 2520 (21:9) @ 3.0 (INFERRED)
	"fold7-cover-hole":    [Vector2(840, 360), Vector4(32, 0, 0, 0), "play"],    # + a punch-hole inset on the left
	"fold7-cover-up":      [Vector2(360, 840), Vector4.ZERO, "rotate"],          # held upright
	"fold6-cover":         [Vector2(792, 323), Vector4.ZERO, "play"],            # 968 x 2376 (22:9) @ 3.0 (INFERRED)
	"flip7-main":          [Vector2(840, 360), Vector4(32, 0, 0, 0), "play"],    # 1080 x 2520 @ 3.0 (yesviz 360 x 840)
	"flip6-main":          [Vector2(880, 360), Vector4(32, 0, 0, 0), "play"],    # 1080 x 2640 (22:9) @ 3.0 (INFERRED)
	"flip7-cover":         [Vector2(316, 349), Vector4.ZERO, "small"],           # 948 x 1048 @ 3.0 (Samsung dev forum)
	"flip6-cover":         [Vector2(360, 374), Vector4.ZERO, "small"],           # 720 x 748 @ 2.0 (INFERRED)
	"phone-up":            [Vector2(390, 844), Vector4.ZERO, "rotate"],          # any phone held upright
}
const ASPECTS := [1.0, 1.2, 1.5, 1.8, 2.0, 2.17, 2.4, 2.6]
const SHORTS := [320, 360, 420, 500, 600, 800, 1000]

var failures := 0
var checks := 0
var verbose := false
var vf: Script = null                              # scripts/view_fit.gd (absent before the rule: the old behaviour is measured)
var rules_c := {}
var maps := []                                     # [{code, sim nodes}]
var sv: SubViewport
var cam: Camera3D
var fake: FakeMain


class FakeMain extends Node:
	## What Board3.view_rect reads off main: cam, sim.nodes (vat_count absent).
	var cam: Camera3D
	var sim := {}


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		print("FAIL  " + what)
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _floor() -> float:
	return float(rules_c.get("VIEW_TAP_FLOOR_PT", TAP_FALLBACK))


func _state(css: Vector2) -> String:
	if vf:
		return vf.call("state", css)
	return "rotate" if css.y > css.x * 1.05 else "play"    # before the rule: web/fullscreen-gate.js portrait() only


func _canvas(css: Vector2) -> Vector2:
	## project.godot: viewport 1280 x 720, stretch canvas_items, aspect expand.
	if css.x / css.y >= BASE.x / BASE.y:
		return Vector2(BASE.y * css.x / css.y, BASE.y)
	return Vector2(BASE.x, BASE.x * css.y / css.x)


func _setup_screen(css: Vector2, ins_pt: Vector4) -> Vector2:
	var vp := _canvas(css)
	sv.size = Vector2i(roundi(vp.x), roundi(vp.y))
	vp = Vector2(sv.size)
	UiKit.test_pt_h = css.y                          # off the web: pt per px = test_pt_h / canvas height
	UiKit._ppp_frame = -1
	var uk: Script = load("res://scripts/ui_kit.gd")
	if uk.get_script_property_list().any(func(p): return p["name"] == "_hk_frame"):
		uk.set("_hk_frame", -1)
	var ppt := UiKit.pt_per_px(vp)
	UiKit.test_insets = ins_pt / ppt
	UiKit.test_orient = 90
	return vp


func _place(d: float) -> void:
	var pitch := deg_to_rad(Board3.CAM_PITCH)
	var target := Vector3(0.0, 0.0, Board3.CAM_AIM_Z)
	var back := Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, Rules.view_yaw)
	cam.position = target + back * d
	cam.look_at(target, Vector3.UP)


func _measure_map(vp: Vector2, pit: Rect2, ppt: float, nodes: Array) -> Dictionary:
	fake.sim = {"nodes": nodes}
	Board3.apply_shift(cam, Vector2.ZERO, vp.y)
	var d := Board3.CAM_DIST
	if vf:
		d = vf.call("board_dist", func(x: float) -> void: _place(x), func() -> Rect2: return Board3.view_rect(fake), pit, Board3.CAM_DIST)
	_place(d)
	var shift := pit.get_center() - Board3.view_rect(fake).get_center()
	Board3.apply_shift(cam, shift, vp.y)
	var view := Board3.view_rect(fake)
	var tap := INF
	var cs := {}
	for n in nodes:
		cs[n["id"]] = cam.unproject_position(n["pos"])
	var right := cam.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var fwd := right.cross(Vector3.UP).normalized()
	var tap_r := Rules.R + 2.5
	for n in nodes:
		if str(n.get("node_kind", "")) == "junction":
			continue
		var c: Vector2 = cs[n["id"]]
		var hx := (cam.unproject_position(n["pos"] + right * tap_r) - c).length()
		var hy := (cam.unproject_position(n["pos"] + fwd * tap_r) - c).length()
		var size := 2.0 * minf(hx, hy)
		for o in nodes:
			if o["id"] != n["id"] and str(o.get("node_kind", "")) != "junction":
				size = minf(size, c.distance_to(cs[o["id"]]))
		tap = minf(tap, size)
	Board3.apply_shift(cam, Vector2.ZERO, vp.y)
	return {"dist": d, "view": view, "tap": tap * ppt}


func _check_screen(name: String, css: Vector2, ins_pt: Vector4, want: String) -> void:
	var st := _state(css)
	if want != "":
		check(st == want, "%s %dx%d: state %s (want %s)" % [name, css.x, css.y, st, want])
	if st != "play":
		if verbose:
			print("      %-22s %4dx%-4d %s" % [name, css.x, css.y, st])
		return
	var vp := _setup_screen(css, ins_pt)
	var ppt := UiKit.pt_per_px(vp)
	var k_hud := UiKit.hud_k(vp)
	var px_pt := Hud12.px(vp)                        # screen px per HUD pt
	var ins := UiKit.safe_insets(vp)
	var safe := Rect2(ins.x, ins.y, vp.x - ins.x - ins.z, vp.y - ins.y - ins.w).grow(0.5)
	var screen := Rect2(Vector2.ZERO, vp).grow(0.5)
	var z := Hud12.zones(vp)
	var parts := ["nav", "key0", "key1", "skill0", "skill1", "skill2"]
	parts.append_array(["face_l", "face_r"])         # the unit portraits (2026-12-25; they stand on the bar's ends)
	var face_w: float = (z["face_r"] as Rect2).size.x / px_pt
	var pit_top: float = Hud12.pit(vp).position.y
	var bad := []
	for p in parts:
		var r: Rect2 = z[p]
		if not screen.encloses(r) or (p.begins_with("key") or p.begins_with("skill")) and not safe.encloses(r):
			bad.append(p + " off")
	for i in range(parts.size()):
		for j in range(i + 1, parts.size()):
			if parts[i] == "nav" and (parts[j] as String).begins_with("face"):
				continue
			if (z[parts[i]] as Rect2).grow(-0.5).intersects((z[parts[j]] as Rect2).grow(-0.5)):
				bad.append("%s on %s" % [parts[i], parts[j]])
	if (z["face_l"] as Rect2).end.y > pit_top + 0.5 or (z["face_l"] as Rect2).position.x < ins.x - 0.5:
		bad.append("portrait over the map or the cut-out")
	check(bad.is_empty(), "%s %dx%d: HUD in bounds, nothing on anything (%s)" % [name, css.x, css.y, ", ".join(bad)])
	_check_result(name, css, vp, z, parts + ["key2"], ppt, screen)
	var key_pt: float = (z["key0"] as Rect2).size.y * ppt
	check(key_pt >= _floor() - 0.01, "%s %dx%d: keys %.1f pt >= %.0f" % [name, css.x, css.y, key_pt, _floor()])
	var pit := Hud12.pit(vp)
	check(pit.size.x > 0.0 and pit.size.y > 0.0 and screen.encloses(pit), "%s: the pit is on screen" % name)
	# menu: the 1280 x 720 page at its fit (Menu._fit), with room for six 44 pt rows
	var s := minf(vp.x / 1280.0, vp.y / 720.0)
	var page := Rect2((vp - Vector2(1280, 720) * s) / 2.0, Vector2(1280, 720) * s)
	check(screen.encloses(page) and page.size.y * ppt >= 6.0 * 44.0, "%s: menu page on screen, %.0f pt tall (>= 264)" % [name, page.size.y * ppt])
	_check_home_version(name, css, vp, ins, ppt)
	var worst_tap := INF
	var worst_map := ""
	var cut := []
	var max_d := 0.0
	for mp in maps:
		var r := _measure_map(vp, pit, ppt, mp["nodes"])
		max_d = maxf(max_d, r["dist"])
		if not pit.grow(1.0).encloses(r["view"]):
			cut.append("%s (view %s pit %s)" % [mp["code"], str(r["view"]), str(pit)])
		if r["tap"] < worst_tap:
			worst_tap = r["tap"]
			worst_map = mp["code"]
		if name.begins_with("phone-ref") or name.begins_with("control"):
			check(absf(r["dist"] - Board3.CAM_DIST) < 0.001, "%s %s: the locked camera distance (%.2f == %.2f)" % [name, mp["code"], r["dist"], Board3.CAM_DIST])
	check(cut.is_empty(), "%s %dx%d: every map's start view inside the pit (%d cut: %s)" % [name, css.x, css.y, cut.size(), "; ".join(cut.slice(0, 3))])
	check(worst_tap >= _floor(), "%s %dx%d: smallest node tap %.1f pt (%s) >= %.0f" % [name, css.x, css.y, worst_tap, worst_map, _floor()])
	if name.begins_with("phone-ref") or name.begins_with("control"):
		check(absf(k_hud - 1.0) < 0.001, "%s: HUD factor %.3f == 1.0 (unchanged)" % [name, k_hud])
		check(face_w >= HudP1.FACE_IN + HudP1.FACE_OVER - 0.01, "%s: the unit portraits at full width (%.0f pt)" % [name, face_w])
	if verbose or name in TARGETS:
		print("      %-22s %4dx%-4d %-6s hud k %.2f  keys %4.1f pt  plate %3.0f pt  pit %4.0fx%-4.0f pt  cam %5.1f  tap %5.1f pt (%s)  portrait %.0f pt" % [
				name, css.x, css.y, st, k_hud, key_pt, (z["skill0"] as Rect2).size.y * ppt, pit.size.x * ppt, pit.size.y * ppt, max_d, worst_tap, worst_map, face_w])


func _check_home_version(name: String, css: Vector2, vp: Vector2, ins: Vector4, ppt: float) -> void:
	## HOME's version chip (Daniele 2026-12-15 "add back the version in the mainmenu"): Menu._fit's shell page and Kit45.Stage's
	## wide canvas, Life44's TV and chip geometry: the chip inside the TV, under LIVE DEMO, over the console (no key under it),
	## its text >= 12.5 pt.
	var s := minf(vp.x / 1280.0, vp.y / 720.0)
	var area := (vp - Vector2(ins.x + ins.z, ins.y + ins.w)) / s
	var u := minf(area.x / Kit45.DW, area.y / Kit45.DH)
	var W := area.x / u
	var H := area.y / u
	var fs := maxf(12.5 * u, UiKit.MIN_FONT_PT / (s * ppt))   # Kit45.draw_text's size: the phone floor in page units
	var tv := Life44.home_tv(W)
	var chip := Life44.version_chip(tv, Life44.version_chip_size(Rules.version_label(), fs, u))
	var console_y := H - 58.0 - 8.0 - 118.0
	var text_pt := fs * s * ppt
	check(tv.encloses(chip) and chip.position.y >= tv.position.y + 30.0 and chip.end.y <= console_y - 2.0 and text_pt >= UiKit.MIN_FONT_PT - 0.01,
			"%s %dx%d: HOME version chip %s in TV %s over the console (y %.0f), text %.1f pt" % [name, css.x, css.y, str(chip), str(tv), console_y, text_pt])


func _check_result(name: String, css: Vector2, vp: Vector2, z: Dictionary, hud_parts: Array, ppt: float, screen: Rect2) -> void:
	## anim-polish (12-14): the VICTORY screen (MatchScreens.result with the HUD's free room, as hud._build_end calls it) leaves the
	## HUD's bar, keys, AI screens and skill rail alone (they stay drawn under its dim): no key or panel piece on any of them, the
	## VICTORY word off them at its entrance size (Juice.enter_result, 1.3x), every key on screen and >= the tap floor.
	var host := Control.new()
	host.size = vp
	sv.add_child(host)
	var ms = load("res://scripts/match_screens.gd").open(host, true, "vex")
	ms.result({"won": true, "draw": false, "kicker": "THE BOARD IS DELIGHTED", "headline": "MARKET CORNERED.", "name": "STRAIT",
			"sub": "VEX AI 3 v YOU\n1v1 · 04:12 · decided on Collection Day",
			"metrics": [["04:12", "Match time"], ["7 / 12", "Nodes held"], ["5", "Captures"]], "primary": ["PLAY AGAIN  →", func(): pass],
			"details": func(): pass, "quiet": [["HOME", func(): pass], ["RANDOM MAP", func(): pass], ["CHANGE SETUP", func(): pass]],
			"hero": ["vex", "WINNER", "YOU · VEX"], "free": Hud12.pit(vp)})
	var hud_rects: Array = []
	for p in hud_parts:
		hud_rects.append([p, (z[p] as Rect2).grow(-0.5)])
	var on := []
	var keys := 0
	var small := []
	var title: Control = null
	for c in host.find_children("*", "Control", true, false):
		var ctl := c as Control
		if ctl is ColorRect or ctl.size.x < 1.0 or ctl.size.y < 1.0 or ctl.get_class() == "Control" and ctl.get_child_count() > 3:
			continue                                     # the dim, empty boxes, the stage itself
		if ctl.get("text") == "VICTORY":
			title = ctl
		var r := ctl.get_global_rect()
		var what := str(ctl.get("label")) if ctl is Button else ctl.get_class()
		if ctl is Button:
			keys += 1
			if not screen.encloses(r):
				on.append(what + " off screen")
			if r.size.y * ppt < _floor() - 0.01 or r.size.x * ppt < _floor() - 0.01:
				small.append("%s %.0fx%.0f pt" % [what, r.size.x * ppt, r.size.y * ppt])
		for h in hud_rects:
			if r.intersects(h[1]):
				on.append("%s on %s" % [what, h[0]])
	if title:
		title.scale = Vector2.ONE * 1.3                  # its entrance size
		var xf := title.get_global_transform()
		var tr := Rect2(xf * Vector2.ZERO, Vector2.ZERO).expand(xf * title.size)
		for h in hud_rects:
			if tr.intersects(h[1]):
				on.append("VICTORY x1.3 on %s" % h[0])
	check(title != null and keys >= 5, "%s %dx%d: the result screen built (title %s, %d keys)" % [name, css.x, css.y, title != null, keys])
	check(on.is_empty(), "%s %dx%d: the result screen keeps off the HUD (%s)" % [name, css.x, css.y, ", ".join(on.slice(0, 4))])
	check(small.is_empty(), "%s %dx%d: result keys >= %.0f pt (%s)" % [name, css.x, css.y, _floor(), ", ".join(small)])
	host.queue_free()


func _run() -> void:
	verbose = "verbose" in OS.get_cmdline_user_args()
	rules_c = (load("res://scripts/rules.gd") as Script).get_script_constant_map()
	if ResourceLoader.exists("res://scripts/view_fit.gd"):
		vf = load("res://scripts/view_fit.gd")
	check(vf != null, "the viewport rule exists (scripts/view_fit.gd)")
	check(rules_c.has("VIEW_PORTRAIT_MAX") and rules_c.has("VIEW_MIN_W_PT") and rules_c.has("VIEW_MIN_H_PT") and rules_c.has("VIEW_TAP_FLOOR_PT"),
			"rules.gd holds the viewport rule's numbers")
	# the web overlay carries the same three numbers
	var js := FileAccess.get_file_as_string("res://web/fullscreen-gate.js")
	var rx := RegEx.create_from_string("VIEW_PORTRAIT_MAX = ([0-9.]+), VIEW_MIN_W_PT = ([0-9.]+), VIEW_MIN_H_PT = ([0-9.]+)")
	var m := rx.search(js)
	check(m != null and is_equal_approx(float(m.get_string(1)), float(rules_c.get("VIEW_PORTRAIT_MAX", -1)))
			and is_equal_approx(float(m.get_string(2)), float(rules_c.get("VIEW_MIN_W_PT", -1)))
			and is_equal_approx(float(m.get_string(3)), float(rules_c.get("VIEW_MIN_H_PT", -1))),
			"web/fullscreen-gate.js uses rules.gd's VIEW_PORTRAIT_MAX / VIEW_MIN_W_PT / VIEW_MIN_H_PT")
	check(HudP1.on(), "the HUD measured is style P1 (the game's)")
	sv = SubViewport.new()
	sv.size = Vector2i(1280, 720)
	sv.disable_3d = false
	root.add_child(sv)
	cam = Camera3D.new()
	cam.fov = 42.0
	cam.far = 2000.0
	sv.add_child(cam)
	cam.current = true
	fake = FakeMain.new()
	fake.cam = cam
	root.add_child(fake)
	var pool: Array = MapPool.all().filter(func(p): return str(p).get_file().substr(0, 4) in MapPool.POOL3)
	for path in pool:
		var mp: Dictionary = MapBuilder.load_map(path)
		var md: String = mp["modes"][0]
		var seats := {}
		for s in mp["seats"][md]:
			seats[int(s["node"])] = s["seat"]
		var sim := Sim.new()
		sim.setup(mp, MapBuilder.layout(mp), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, 1)
		maps.append({"code": str(mp["code"]), "nodes": sim.nodes})
	check(maps.size() == MapPool.POOL3.size(), "every POOL3 map loaded (%d of %d)" % [maps.size(), MapPool.POOL3.size()])
	print("TARGETS (CSS px as held; INFERRED sizes: docs/VIEWPORT-RULE.md)")
	for name in TARGETS:
		var t: Array = TARGETS[name]
		_check_screen(name, t[0], t[1], t[2])
	print("SWEEP aspects %s x short sides %s (landscape; near-square also upright)" % [str(ASPECTS), str(SHORTS)])
	var played := 0
	for a in ASPECTS:
		for s in SHORTS:
			var css := Vector2(roundf(s * a), s)
			_check_screen("sweep-%.2f-%d" % [a, s], css, Vector4.ZERO, "")
			if a <= float(rules_c.get("VIEW_PORTRAIT_MAX", 1.05)) and a > 1.0:
				_check_screen("sweep-%.2f-%d-up" % [a, s], Vector2(css.y, css.x), Vector4.ZERO, "")
			if _state(css) == "play":
				played += 1
	print("sweep: %d of %d landscape sizes play" % [played, ASPECTS.size() * SHORTS.size()])
	UiKit.test_pt_h = 0.0
	UiKit.test_insets = Vector4(-1, -1, -1, -1)
	print("test_viewports: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
