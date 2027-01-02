extends SceneTree
## Films one skill for its clip (ARMIES' skill sheet): a staged match on TWIN STARS, close camera, no HUD, no words. Run it through tools/skill_film.py.
##   -s res://tests/skill_film.gd -- --mobile --pt-height=390 skill=<id> out=<dir> [every=12: a few frames only]
## Writes f-0000.jpg ... (30 a second of match time, so start Godot with --fixed-fps 30) and film.json: for every frame where the finger is (0..1 of the
## picture) and how far its tap is. The hand is drawn later, so a new hand needs no new film. Needs a window: hidden desktop only (Tools/Godot/hd.ps1).
##
## A scene: own = [node, seat, shown units, tier, structure]; lines = [seat, route, shown units, bridge a, bridge b, how far over it 0..1];
## at = nodes the camera looks at the middle of, zoom = metres away, dz = metres nearer; cast = the target; taps = [second, where]:
## where = a node id, "line" (the first line), "deck" (the bridge of the cast). The cast happens at the last tap. still = the second of the still.
## dx = metres to the right (default: a seventh of the zoom to the left, the camera leaves room there). cut = [[from, to], ...]: these seconds are left out, with
## a short blend. rival_sees = from the cast on the picture is the rival's screen (Smog hides nothing from its own player).
## TWIN STARS: 0 2 3 touch (upper left), 8 5 6 touch (lower right); bridges 3-7, 2-1, 5-1, 6-7; relay 4 in the middle opens 3-4-5 or 1-4-7.

const SCENES := {
	"surge": {"own": [[7, "A", 30], [6, "B", 20]], "lines": [["A", [7, 6], 40, 7, 6, 0.0]], "at": [7, 6], "zoom": 33, "dz": -3, "dx": -2, "taps": [[1.2, "line"]], "still": 2.4},
	"spore_burst": {"own": [[3, "A", 20, 3]], "at": [3], "zoom": 22, "dz": 1, "cast": 3, "taps": [[1.4, 3]], "still": 3.0},
	"scorch": {"own": [[7, "A", 40], [6, "B", 60]], "lines": [["B", [6, 7], 16, 6, 7, 0.35]], "at": [7, 6], "zoom": 33, "dz": -3, "dx": -2, "cast": [6, 7], "taps": [[0.9, "deck"]], "still": 1.9},
	"ghost_line": {"own": [[7, "A", 40], [6, "B", 60, 2, "laser"]], "at": [7, 6], "zoom": 34, "dz": -3, "dx": -2, "cast": [7, 6], "pair": true, "taps": [[0.9, 7], [1.5, 6]], "cut": [[2.1, 7.9]], "secs": 12.8, "still": 9.6},
	"sinkhole": {"own": [[6, "B", 60, 3]], "at": [6], "zoom": 24, "dz": 1, "cast": 6, "taps": [[1.2, 6]], "still": 1.75, "secs": 4.8},
	"evac": {"own": [[6, "B", 60], [5, "B", 15], [7, "A", 30]], "at": [6, 5], "zoom": 33, "dz": 1, "dx": -7, "cast": 6, "taps": [[1.0, 6]], "still": 3.2},
	"relay_hack": {"own": [[3, "A", 20], [4, "B", 30], [5, "B", 30]], "lines": [["B", [5, 4, 3], 40, 4, 3, 0.45]], "at": [4, 3], "zoom": 36, "dz": 0, "dx": -2, "cast": 4, "taps": [[0.9, 4]], "still": 2.5},
	"quake": {"own": [[7, "A", 30], [6, "B", 40], [3, "B", 40]], "lines": [["B", [6, 7], 35, 6, 7, 0.35], ["B", [3, 7], 30, 3, 7, 0.35]], "at": [7, 7, 6, 3], "zoom": 46, "dz": -2, "dx": -3, "cast": 7, "taps": [[1.0, 7]], "still": 2.8},
	"sever": {"own": [[1, "A", 30], [5, "B", 60]], "lines": [["B", [5, 1], 40, 5, 1, 0.3]], "at": [1, 5], "zoom": 37, "dz": 3, "cast": [5, 1], "taps": [[1.2, "deck"]], "still": 2.0},
	"backwash": {"own": [[3, "A", 20], [7, "B", 50]], "lines": [["B", [7, 3], 30, 7, 3, 0.3]], "at": [3, 7], "zoom": 34, "dz": 1, "cast": [7, 3], "taps": [[1.0, "deck"]], "still": 1.2},
	"fog": {"own": [[0, "A", 30], [2, "A", 20], [3, "A", 40], [7, "B", 40]], "lines": [["A", [3, 7], 25, 3, 7, 0.0]], "at": [3, 3, 7], "zoom": 46, "dz": 0, "cast": 3, "rival_sees": true, "taps": [[1.2, 3]], "still": 2.6},
	"portal": {"own": [[3, "A", 30], [7, "A", 15], [5, "B", 25]], "lines": [["A", [3, 7, 6, 5], 40, 3, 7, 0.55]], "at": [7, 7, 5], "zoom": 43, "dz": -1, "dx": -2, "cast": [7, 5], "pair": true, "taps": [[0.9, 7], [1.5, 5]], "still": 4.0, "secs": 6.2},
	"echo_split": {"army": "null", "own": [[3, "A", 30], [7, "B", 90], [4, "B", 30, 2, "laser"]], "lines": [["A", [3, 7], 24, 3, 7, 0.1]], "at": [3, 4, 7], "zoom": 40, "dz": 0, "ult": true, "taps": [], "go": 0.9, "cut": [[1.6, 4.8], [6.0, 11.2]], "secs": 14.8, "still": 5.9},
	"superbloom": {"army": "bloom", "own": [[0, "A", 20, 2], [2, "A", 15, 2], [3, "A", 20, 3]], "at": [0, 2, 3], "zoom": 33, "dz": 3, "ult": true, "taps": [], "still": 3.0, "go": 1.3},
	"core_meltdown": {"army": "ember", "rival": "vex", "own": [[7, "A", 30], [6, "B", 45]], "lines": [["A", [7, 6], 50, 7, 6, 0.3]], "at": [7, 6], "zoom": 33, "dz": -3, "dx": -2, "ult": true, "taps": [[1.0, "line"]], "still": 3.0, "secs": 5.0},
	"overdrive": {"own": [[3, "A", 40, 3], [7, "A", 30], [6, "B", 30]], "lines": [["A", [3, 7], 30, 3, 7, 0.0], ["A", [7, 6], 45, 7, 6, 0.0]], "at": [3, 7, 7, 6], "zoom": 44, "dz": -2, "dx": 1.5, "ult": true, "taps": [], "go": 1.5, "still": 2.8},
	"relay_aegis": {"army": "solar", "own": [[0, "A", 20, 2], [2, "A", 20, 2], [3, "A", 30, 3], [7, "B", 60]], "lines": [["B", [7, 3], 40, 7, 3, 0.1]], "at": [0, 2, 3, 3, 7], "zoom": 42, "dz": 2, "dx": -2, "ult": true, "cast": 3, "taps": [[1.0, 3]], "still": 2.8},
	"pivot": {"own": [[3, "A", 30, 3], [7, "B", 60]], "lines": [["B", [7, 3], 40, 7, 3, 0.1]], "at": [3, 3, 7], "zoom": 33, "dz": -3, "dx": -3, "cast": 3, "taps": [[1.0, 3]], "still": 2.8},
	"demolish": {"own": [[7, "A", 40], [6, "B", 60]], "lines": [["B", [6, 7], 45, 6, 7, 0.3]], "at": [7, 6], "zoom": 33, "dz": -3, "dx": -2, "cast": [6, 7], "taps": [[1.2, "deck"]], "still": 3.0},
}
const DOWN := 0.45                                 # the finger comes, taps, and stays this long

var m: Node
var sim: Sim


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _initialize() -> void:
	_run.call_deferred()


func _process(_dt: float) -> bool:
	if Time.get_ticks_msec() > 110000:                 # never hang
		printerr("STUCK at ", sim.time if sim else -1.0)
		return true
	return false


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _own(id: int, seat: String, shown: float, tier := 0, structure := "") -> void:
	var n: Dictionary = sim.nodes[id]
	n["owner"] = seat
	n["units"] = shown * Rules.SCALE
	if structure != "":
		n["structure"] = structure
	if tier > 0:
		n["tier"] = tier
	sim._sync_legacy(n)
	load("res://scripts/map_builder.gd").apply_owner(m.vis[id]["parts"], seat)


func _edge(a: int, b: int) -> int:
	return sim._edge_index(a, b)


func _line(seat: String, route: Array, shown: float, a: int, b: int, share: float) -> Dictionary:
	## A whole line already walking, its head `share` of the way over the bridge a-b.
	var h: Dictionary = sim._new_horde(seat, shown * Rules.SCALE, route)
	h["units"] = h["ordered"]
	h["streaming"] = false
	for sp in h["spans"]:
		if int(sp["edge"]) == _edge(a, b):
			h["s"] = lerpf(float(sp["s0"]), float(sp["s1"]), share)
	sim.hordes.append(h)
	return h


func _spot(where, sc: Dictionary, first: Dictionary) -> Vector3:
	if where is int:
		return sim.nodes[where]["pos"]
	if where == "line":
		return Sim.sample(first, maxf(float(first["s"]) - 4.0, 0.0))[0]
	return m.skill_fx._deck_at(_edge(sc["cast"][0], sc["cast"][1]), 0.5)


func _run() -> void:
	var id := _arg("skill", "")
	var sc: Dictionary = SCENES[id]
	var out := _arg("out", ".")
	var every := int(_arg("every", "1"))
	root.size = Vector2i(1920, 1080)
	await _frames(3)
	var army: String = sc.get("army", "vex")
	var slot: String = str(Rules.SKILLS[id]["slot"])
	var load_ := {"active": "surge", "map": "demolish"}
	if slot != "ultimate":
		load_[slot] = id
	load("res://scripts/main.gd").relaunch = {"faction": army, "rival": sc.get("rival", "ember"), "mode": "1v1", "map": "res://maps4/Y-14-twin-stars.json", "loadout": load_}
	change_scene_to_file("res://main.tscn")
	await _frames(100)
	m = current_scene
	sim = m.sim
	m.ais.clear()
	m.hud.visible = false
	node_added.connect(func(x: Node) -> void:          # no words: the "VAT IN 15" under a turned vat
		if x is Label3D and x.get_parent().get_script() == load("res://scripts/gat_rockets.gd"):
			(x as Label3D).layers = 0)
	for o in sc["own"]:
		_own(o[0], o[1], o[2], o[3] if o.size() > 3 else 0, o[4] if o.size() > 4 else "")
	var mid := Vector3.ZERO
	for n in sc["at"]:
		mid += sim.nodes[n]["pos"] / float(sc["at"].size())
	m.scenario_focus = mid + Vector3(sc.get("dx", -float(sc["zoom"]) / 7.0), 0, sc["dz"])
	m.scenario_zoom = float(sc["zoom"])
	m.cam_target = m.scenario_focus
	m.cam_dist = m.scenario_zoom
	m._place_camera()
	await _frames(70)                                  # (machines turn to their new tier and owner)
	for o in sc["own"]:
		sim.nodes[o[0]]["units"] = float(o[2]) * Rules.SCALE
	var first := {}
	for l in sc.get("lines", []):
		var h := _line(l[0], l[1], l[2], l[3], l[4], l[5])
		if first.is_empty():
			first = h
	await _frames(12)
	sim.skill_cd["A"] = {}
	var target = null
	if sc.has("cast"):
		target = sc["cast"] if sc.get("pair", false) else (_edge(sc["cast"][0], sc["cast"][1]) if sc["cast"] is Array else sc["cast"])
	elif not sc["taps"].is_empty():
		target = first["id"]
	var n := roundi(float(sc.get("secs", 5.6)) * 30.0)
	var taps: Array = sc["taps"]
	var go := roundi(float(taps[-1][0] if not taps.is_empty() else sc["go"]) * 30.0)
	var vp := root.get_visible_rect().size
	var finger := []
	for i in range(n):
		if i == go:
			sim.ult_charge["A"] = 1.0
			sim.ult_since["A"] = 999.0
			var why := sim.cast_check("A", slot, target)
			print("CAST ", id, " ", sim.cast("A", slot, target), " ", why)
			if sc.get("rival_sees", false):
				m.HUMAN = "B"
				for v in m.find_children("*", "", true, false):
					for prop in ["viewer", "human"]:
						if prop in v and v.get(prop) is String:
							v.set(prop, "B")
		var f = null
		for t in taps:
			var k := i / 30.0 - float(t[0])
			if k > -0.5 and k <= DOWN and (f == null or k > -0.25):
				var p: Vector2 = m.cam.unproject_position(_spot(t[1], sc, first)) / vp
				f = [snappedf(p.x, 0.0001), snappedf(p.y, 0.0001), snappedf(k, 0.001)]
		finger.append(f)
		for l in m.skill_fx.find_children("*", "Label3D", true, false):   # no words in the film
			(l as Label3D).layers = 0
		m.vat_count.flashes.clear()
		for id_ in m.vat_count.screens:                # the vats' screens show their numbers: no skill names, no faces
			m.vat_count.override[id_] = m.vat_count.count_text(sim.nodes[id_])
		await RenderingServer.frame_post_draw
		if i % every == 0:
			root.get_texture().get_image().save_jpg("%s/f-%04d.jpg" % [out, i], 0.95)
		await process_frame
	var js := FileAccess.open(out + "/film.json", FileAccess.WRITE)
	js.store_string(JSON.stringify({"skill": id, "version": Rules.VERSION, "fps": 30, "frames": n, "still": sc["still"], "cut": sc.get("cut", []), "army": army, "colour": Rules.seat_color("A").to_html(false), "finger": finger}))
	js.close()
	print("FILMED ", id, " ", n, " lines left ", sim.hordes.size(), " units ", sc["own"].map(func(o): return [o[0], sim.nodes[o[0]]["owner"], roundi(float(sim.nodes[o[0]]["units"]) / Rules.SCALE), sim.nodes[o[0]]["tier"]]))
	quit()
