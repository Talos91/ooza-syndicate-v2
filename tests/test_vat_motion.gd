extends SceneTree
## THE MOVING MOMENTS OF THE NUMBER SCREENS (0.38.0, scripts/vat_motion.gd + VatScreen.play + VatCount.moment), in a real match:
##   godot --headless --path . -s res://tests/test_vat_motion.gd -- --no-notice --no-telemetry --no-account
## what starts each moment; the order (who cuts whom); it ends in the plain picture; nothing is redrawn at rest; at most 30 pictures a
## second and 4 screens at once; a rival's ?? gives nothing away; the goo in front never covers the number; the sim is not touched.
const Motion := preload("res://scripts/vat_motion.gd")
var bad := 0
var m: Node
var vc
var S: Sim


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	bad += int(not ok)


func _initialize() -> void:
	_run.call_deferred()


func _steps(secs: float) -> void:
	## The screens alone run on (the match stands still).
	for i in range(int(round(secs * 60.0))):
		vc._process(1.0 / 60.0)


func _vp(id: int) -> VatScreen:
	return vc.screens[id]["vp"]


func _calm() -> void:
	vc.playing.clear()
	vc.flashes.clear()
	vc._boot_at.clear()
	vc._in.clear()
	vc._keep.clear()
	vc.started.clear()
	for id in vc.screens:
		_vp(id).stop()
		_vp(id).end_pops()
		vc.idle_next[id] = 1e9
	_steps(0.2)
	for id in vc.screens:
		_vp(id).stop()


func _run() -> void:
	var path := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with("Y-06-") and f.ends_with(".json"):
			path = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "ember", "mode": "1v1", "map": path}
	change_scene_to_file("res://main.tscn")
	for i in range(60):
		await process_frame
	m = current_scene
	for i in range(1200):
		if m.started:
			break
		await process_frame
	check(m.started, "the match runs")
	vc = m.vat_count
	S = m.sim
	m.ais.clear()
	for i in range(30):
		await process_frame
	m.set_process(false)
	m.set_physics_process(false)
	vc.set_process(false)
	var K: float = Rules.SCALE
	var ids := []
	for n in S.nodes:
		if vc.screen_shown(n["id"]):
			ids.append(n["id"])
	check(ids.size() >= 6, "%d platforms have a screen" % ids.size())
	var mine := -1
	var foe := -1
	var free := []
	for id in ids:
		match str(S.nodes[id]["owner"]):
			"A": mine = id
			"B": foe = id
			_: free.append(id)
	for id in ids:
		S.nodes[id]["units"] = 4.0 * K                 # (too few to upgrade: the gold frame of "upgrade ready" pulses, 10 steps a second)
	_steps(3.0)
	_calm()
	# ---------------------------------------------------- the art and the times
	var gone := []
	for n in Motion.names():
		if Motion.tex(n) == null:
			gone.append(n)
	for k in vc.MOMENTS:
		if k != "launch":
			for l in Motion.moment(k).get("layers", [{"tex": "(no moment %s)" % k}]):
				if Motion.tex(l["tex"]) == null or Motion.tex(l["tex"] + "_light") == null:
					gone.append(l["tex"])
	check(gone.is_empty() and Motion.names().size() >= 40, "every layer is there (%d) %s" % [Motion.names().size(), str(gone)])
	# ---------------------------------------------------- at rest
	var d0 := 0
	for id in ids:
		d0 -= _vp(id).draws
	_steps(10.0)
	for id in ids:
		d0 += _vp(id).draws
	check(d0 == 0, "a still map: %d pictures drawn in 10 s" % d0)
	# ---------------------------------------------------- what starts a moment
	var before := var_to_str([S.time, S.hordes.size()])
	S.events.append({"type": "send", "from": mine, "seat": "A"})
	_steps(0.15)
	check(_vp(mine).moment == "sent", "units leave: sent (%s)" % _vp(mine).moment)
	d0 = -_vp(mine).draws
	_steps(0.5)
	d0 += _vp(mine).draws
	check(d0 >= 13 and d0 <= 16, "it is drawn 30 times a second (%d in half a second at 60)" % d0)
	_steps(1.5)
	check(_vp(mine).moment == "", "and ends by itself")
	var n_mine: Dictionary = S.nodes[mine]
	vc._in[mine] = {"A": vc._clock}
	n_mine["units"] = 12.0 * K
	_steps(0.15)
	check(_vp(mine).moment == "arrive", "units go in: arrive (%s)" % _vp(mine).moment)
	for i in range(20):
		vc._in[mine] = {"A": vc._clock}
		n_mine["units"] += K * 0.5
		_steps(0.1)
	check(_vp(mine).moment == "arrive" and _vp(mine).look["text"] == vc.count_text(n_mine), "more go in: it runs on, the number counts on (%s)" % _vp(mine).look["text"])
	vc._in[mine] = {"B": vc._clock}
	n_mine["units"] -= 2.0 * K
	_steps(0.15)
	check(_vp(mine).moment == "hit", "an enemy bites: hit cuts arrive (%s)" % _vp(mine).moment)
	S.events.append({"type": "send", "from": mine, "seat": "A"})
	_steps(0.15)
	check(_vp(mine).moment == "hit", "sent does not cut hit")
	_steps(2.0)
	check(_vp(mine).moment == "", "the bite is over")
	n_mine["units"] -= 2.0 * K
	_steps(0.15)
	check(_vp(mine).moment == "", "a loss without an enemy inside: no bite")
	_calm()
	n_mine["tier"] = int(n_mine["tier"]) + 1
	_steps(0.15)
	check(_vp(mine).moment == "upgraded", "a new tier: upgraded (%s)" % _vp(mine).moment)
	_steps(1.9)
	check(_vp(mine).moment == "" and vc.playing.get(mine, {}).get("id", "") == "UPGRADED", "then its AI is happy (%s)" % str(vc.playing.get(mine, {})))
	_calm()
	n_mine["units"] = S.node_cap(n_mine)
	_steps(0.15)
	check(_vp(mine).moment == "full", "at the cap: full (%s)" % _vp(mine).moment)
	_steps(3.0)
	_calm()
	vc.idle_next[mine] = 0.0
	vc._last_idle = -99.0
	_steps(0.15)
	check(_vp(mine).moment == "idle", "a quiet screen of yours: a bubble (%s)" % _vp(mine).moment)
	vc.notice(mine, "NO UNITS", Color.WHITE)
	check(_vp(mine).moment == "", "a word for the player goes before it")
	_steps(3.0)
	vc._last_idle = -99.0
	vc.idle_next[mine] = 0.0
	_steps(0.15)
	check(_vp(mine).moment == "" and vc.playing.has(mine), "the next time its AI peeks")
	_calm()
	var f: int = free[0]
	S.nodes[f]["owner"] = "A"
	_steps(0.15)
	check(_vp(f).moment == "captured" and _vp(f).old_seat == Rules.NEUTRAL, "a new owner: captured")
	S.nodes[f]["tier"] = int(S.nodes[f]["tier"]) + 1
	_steps(0.15)
	check(_vp(f).moment == "captured", "nothing cuts it")
	_steps(1.5)
	# ---------------------------------------------------- four at once
	_calm()
	for id in ids.slice(0, 5):
		S.nodes[id]["owner"] = "A"
	_steps(3.0)
	_calm()
	for id in ids.slice(0, 4):
		vc.moment(id, "sent")
	check(not vc.moment(ids[4], "sent"), "four screens move: a fifth of the same kind does not start")
	check(vc.moment(ids[4], "hit") and vc._lowest()[0] == 4, "a bite does, and one of the four stops (%d move)" % vc._lowest()[0])
	# ---------------------------------------------------- a rival's ??
	_calm()
	S.nodes[foe]["owner"] = "B"
	_steps(2.0)
	_calm()
	Rules.hide_enemy_counts = true
	var nf: Dictionary = S.nodes[foe]
	_steps(0.2)
	check(vc.count_text(nf) == "??", "the rival's number is ??")
	var seen := {}
	for act in ["up", "down", "tier", "full"]:
		vc._in[foe] = {"A": vc._clock, "B": vc._clock}
		match act:
			"up": nf["units"] += 3.0 * K
			"down": nf["units"] -= 5.0 * K
			"tier": nf["tier"] = int(nf["tier"]) + 1
			"full": nf["units"] = S.node_cap(nf)
		_steps(0.15)
		seen[act] = _vp(foe).moment
	check(seen.values().all(func(x): return x == ""), "nothing tells what it hides: %s" % str(seen))
	Rules.hide_enemy_counts = false
	# ---------------------------------------------------- Last Stand and the shields
	_calm()
	var v := _vp(mine)
	var look: Dictionary = v.look.duplicate()
	look.merge({"mode": "state", "vs": 7, "frac": 1.0, "pts": 2, "secs": "3", "shields": 0}, true)
	v.set_look(look)
	check(v.moving(), "the next to launch: an alarm")
	for i in range(120):
		v.tick(1.0 / 60.0)
	check(not v.moving(), "then it rests (the goo drains at the 10 Hz tick)")
	look = look.duplicate()
	look.merge({"vs": 10}, true)
	v.set_look(look)
	v.tick(0.1)
	d0 = -v.draws
	for i in range(120):
		v.tick(1.0 / 60.0)
	check(d0 + v.draws == 0, "waiting: nothing moves")
	look = look.duplicate()
	look.merge({"vs": 1, "shields": 3, "armour": 1.19, "shield_col": Color.CYAN}, true)
	v.set_look(look)
	v.tick(0.1)
	check(not v.moving(), "shields at rest")
	look = look.duplicate()
	look["armour"] = 1.2
	v.set_look(look)
	check(v.popping() and float(v._pops[1]) == 0.0 and float(v._pops[0]) > 1.0, "the one that has just filled pops")
	for i in range(60):
		v.tick(1.0 / 60.0)
	check(not v.moving(), "once")
	# ---------------------------------------------------- the goo in front and the number
	var worst := [0.0, "", 0.0]
	for k in vc.MOMENTS:
		if k == "launch":
			continue
		for text in ["45", "128"]:
			for sh in [0, 3]:
				var c := _covered(v, k, text, sh)
				if c[0] > worst[0]:
					worst = [c[0], "%s %s, %d shields" % [k, text, sh], c[1]]
	check(float(worst[0]) < 0.01, "the goo in front covers at most %.2f %% of the number (%s at %.2f s)" % [worst[0] * 100.0, worst[1], worst[2]])
	check(before == var_to_str([S.time, S.hordes.size()]), "the match did not move on by it")
	print("ALL PASSED" if bad == 0 else "FAILURES (%d)" % bad)
	quit(0 if bad == 0 else 1)


var _img := {}


func _alpha(t: Texture2D) -> Image:
	if not _img.has(t):
		var im := t.get_image()
		if im.is_compressed():
			im.decompress()
		_img[t] = im
	return _img[t]


func _covered(v: VatScreen, what: String, text: String, shields: int) -> Array:
	## [the largest part of the number's ink under a front layer, when].
	var M: Dictionary = Motion.moment(what)
	var fronts: Array = M["layers"].filter(func(l): return l["z"] == "front" and not (shields > 0 and l["tex"] == "goo_flood"))
	if fronts.is_empty():
		return [0.0, 0.0]
	v.look = {"vs": 1, "shields": shields, "scale": 1.0}
	var vs := 5 if what == "full" else 1
	v._set_lift(vs)
	var at := v._spot(vs, text)
	var cells := VatScreen._cells(text)
	var out := [0.0, 0.0]
	var t := 0.0
	while t <= float(M["dur"]):
		var k := Motion.key(M["number"], t)
		if k.is_empty():
			k = [0, 1, 1, 0, 0]
		var boxes := []
		for l in fronts:
			var q := Motion.key(l["keys"], t)
			if not q.is_empty() and float(q[6]) > 0.05:
				boxes.append([Transform2D(deg_to_rad(q[5]), Vector2(q[3], q[4]), 0.0, (Motion.MID + Vector2(q[1], q[2])) * Motion.K).affine_inverse(), Motion.box(l["tex"]), _alpha(Motion.tex(l["tex"]))])
		var ink := 0
		var hid := 0
		var foot := at.y + at.z * 0.48
		var x0 := at.x - VatScreen._wide(cells, at.z) * 0.5
		for i in range(cells.size()):
			var im := _alpha(VatScreen.tex("digits/" + cells[i]))
			for py in range(2, im.get_height(), 5):
				for px in range(2, im.get_width(), 5):
					if im.get_pixel(px, py).a < 0.5:
						continue
					ink += 1
					var p := Vector2(x0 + i * at.z * VatScreen.DIGIT_PITCH + px * at.z / 151.0, at.y - at.z * 0.5 + py * at.z / 151.0)
					p = Vector2(at.x + (p.x - at.x) * k[1], foot + (p.y - foot) * k[2] + k[3] * Motion.K)
					for b in boxes:
						var c: Vector2 = ((b[0] as Transform2D) * p) / Motion.K
						var r: Rect2 = b[1]
						if r.has_point(c):
							var g: Image = b[2]
							var u := (c - r.position) / r.size * Vector2(g.get_size())
							if g.get_pixel(mini(int(u.x), g.get_width() - 1), mini(int(u.y), g.get_height() - 1)).a > 0.3:
								hid += 1
								break
		if ink > 0 and float(hid) / ink > out[0]:
			out = [float(hid) / ink, t]
		t += 0.05
	return out
