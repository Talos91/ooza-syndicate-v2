extends Node
## Dev (--tap-soak, tests/web_touch_room.py): a match nobody disturbs. Every frame: did anything that draws or picks the board change?
## Every second: how far is each node's picked ground from its drawn ground, and does a press on a vat this seat owns (platform middle,
## its machine 2 and 4 m up) take that vat? Prints TAPSOAK lines. With --tap-room=Y-17;Y-03@93;Z-08;... and --tap-role=host | guest it also
## plays a whole evening by itself on one page load: the AI on both seats, at each end both vote the next map, and at "@93" (s) both leave
## the match and meet in a new room (the page's test hands the code over: window.oozeTapCode). --tap-speed=F runs the clock faster.
var main: Node
static var round_no := 0
static var old_code := ""                            # the room this page was last in
var _wait := 2.0
var was := {}
var last := -1
var worst := 0.0
var secs := 0
var bad_secs := 0
var first_bad := -1.0
var held := {}                                       # vat -> [s owned, s a press on it took another node or none, metres off]
var changes := 0
var line_t := -99.0
var _end := 0.0
var _done := false
var _played := false


static func arg(name: String, def := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.substr(name.length() + 3)
	return def


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000                           # after everything that may move the view this frame


func _maps() -> PackedStringArray:
	return arg("tap-room").split(";", false)


func _path(code: String) -> String:
	for p in MapPool.all():
		if p.get_file().begins_with(code):
			return p
	return ""


func _state() -> Dictionary:
	var root := get_tree().root
	var vp: Vector2 = root.get_visible_rect().size
	var c: Camera3D = main.cam
	var rs := RenderScale.current
	return {"view": vp, "window": root.size, "pt": snappedf(UiKit.pt_per_px(vp), 0.0001), "insets": UiKit.safe_insets(vp), "pit": main.pit_rect(),
			"3D": [rs.sub.size, rs.sub.size_2d_override, rs.scale, rs.rect.get_global_rect()] if rs != null else ["root"], "shift": main.pit_shift.snapped(Vector2(0.01, 0.01)),
			"lens": [c.projection, c.frustum_offset.snapped(Vector2(0.00001, 0.00001)), c.fov, c.near], "camera": [c.global_position.snapped(Vector3.ONE * 0.01), c.global_rotation.snapped(Vector3.ONE * 0.0001)],
			"hud": main.hud.get_instance_id(), "fallen": main._fit_gone}


func _process(dt: float) -> void:
	var net := get_node_or_null("/root/Net")
	if not main.started:
		_lobby(net, dt)
		return
	if not "--tap-soak" in OS.get_cmdline_user_args() and arg("tap-role") != "":
		return                                            # (tests/web_touch_online.py: only the room was wanted)
	if not _played and not main.sim.over:
		_played = true
		Engine.time_scale = float(arg("tap-speed", "1"))
	if not _maps().is_empty() and net != null and net.is_host() and main.ais.is_empty():   # (the room takes them off seats with a player)
		for seat in main.sim.factions:
			main.ais.append(SeatAI.new(seat, 2.5, "Standard"))
	if not main.sim.over:
		_sample()
		var leave := float(_maps()[round_no].get_slice("@", 1)) if not _maps().is_empty() and "@" in _maps()[round_no] else 0.0
		if arg("tap-role") == "host":                 # the guest leaves first, as on the evening (the host's clock runs a little ahead)
			leave += 8.0 if leave > 0.0 else 0.0
		if leave > 0.0 and main.sim.time >= leave and not _done:
			_done = true
			report()
			round_no += 1
			main.to_menu.call_deferred()
		return
	if not _done:
		_done = true
		report()
	_end += dt
	if _end > 4.0 and net != null and net.finished and round_no + 1 < _maps().size():
		_end = -9999.0
		round_no += 1
		if net.is_host():
			net.mode = "1v1"
			net.map_path = _path(_maps()[round_no].get_slice("@", 0))
		net.request_rematch()


func _lobby(net: Node, dt: float) -> void:
	## Into the room without the menus: the host opens it, the guest joins with the code the test hands over, ready, start.
	_wait -= dt
	if net == null or net.active or arg("tap-role") == "" or _wait > 0.0 or round_no >= _maps().size():
		return
	_wait = 1.0
	if arg("tap-role") == "host":
		if not net.hosting and not net.connected:
			net.host_room("vex")
			_wait = 12.0                                  # (a room server is asked first; without one this page hosts)
			return
		if str(net.room_code) != "" and str(net.room_code) != old_code:
			old_code = net.room_code
			print("TAPROOM " + old_code)
		net.mode = "1v1"
		net.map_path = _path(_maps()[round_no].get_slice("@", 0))
		if net.can_start():
			net.start_match()
	elif not net.connected:
		var code := str(JavaScriptBridge.eval("window.oozeTapCode || ''", true)) if OS.has_feature("web") else ""
		if code.length() == 4 and code != old_code:
			old_code = code
			net.join_room(code, "ember")
	if net.connected and not net.is_ready(net.local_id()):
		net.set_ready(true)


func _name() -> String:
	return "%s #%d" % [str(main.map.get("code", "")), round_no + 1]


func _sample() -> void:
	var now := _state()
	var diff := PackedStringArray()
	for k in now:
		if was.has(k) and was[k] != now[k] and not (k == "camera" and main._zoom_t >= 0.0):
			diff.append("%s %s -> %s" % [k, was[k], now[k]])
	if was.is_empty():
		print("TAPSOAK %s t=%.1f start %s" % [_name(), main.sim.time, now])
	elif not diff.is_empty():
		changes += 1
		if changes <= 20:
			print("TAPSOAK %s t=%.1f CHANGED %s" % [_name(), main.sim.time, "; ".join(diff)])
	was = now
	if int(main.sim.time) == last:
		return
	last = int(main.sim.time)
	secs += 1
	var vp := get_tree().root.get_visible_rect().size
	var bad := PackedStringArray()
	var shares := PackedStringArray()
	for n in main.sim.nodes:
		if n.get("node_kind", "") == "junction" or main.sim.collapsed.get(n["id"], false):
			continue
		var p: Vector2 = main.cam.unproject_position(n["pos"])
		var g: Vector3 = main._ground(p)
		worst = maxf(worst, 999.0 if g == Vector3.INF else main.cam.unproject_position(g).distance_to(p) * UiKit.pt_per_px(vp))
		if str(n.get("owner", "")) != str(main.HUMAN):
			continue
		var h: Array = held.get_or_add(n["id"], [0, 0, 0.0, 0.0])
		h[0] += 1
		h[2] = maxf(h[2], g.distance_to(n["pos"]))
		h[3] = 100.0 * p.y / vp.y
		shares.append(_share(n))
		var miss := 0
		for up in [0.0, 2.0, 4.0]:
			var q: Vector2 = main.cam.unproject_position((n["pos"] as Vector3) + Vector3(0, up, 0))
			miss += 1 if main._node_at(main._ground(q), q) != n["id"] else 0
		if miss > 0:
			h[1] += 1
			bad.append("%d (%d of 3)" % [n["id"], miss])
	if main.sim.time - line_t >= 20.0:                 # what a player meets: how much of each own machine answers, glass and all
		line_t = main.sim.time
		print("TAPSOAK %s t=%.0f own: %s" % [_name(), main.sim.time, "; ".join(shares)])
	if not bad.is_empty():
		bad_secs += 1
		if first_bad < 0.0:
			first_bad = main.sim.time
			print("TAPSOAK %s t=%.1f FIRST own vat that does not answer where it is drawn: %s" % [_name(), main.sim.time, ", ".join(bad)])


func _share(n: Dictionary) -> String:
	## The drawn machine and its platform, pressed in many places: "node kind tier: glass ok?, machine 5/12, platform 3/9".
	var id: int = n["id"]
	var right: Vector3 = main.cam.global_transform.basis.x
	var hit := [0, 0, 0]
	var all := [0, 0, 0]
	var spots := [[], [], [n["pos"]]]
	if main.vat_count != null and main.vat_count.screen_shown(id):
		spots[0].append((main.vat_count.screen_xform(id) as Transform3D).origin)
	for up in [1.0, 2.5, 4.0, 5.5]:
		for side in [-2.5, 0.0, 2.5]:
			spots[1].append((n["pos"] as Vector3) + Vector3(0, up, 0) + right * side)
	for k in range(8):
		spots[2].append((n["pos"] as Vector3) + Vector3(cos(TAU * k / 8.0), 0.0, sin(TAU * k / 8.0)) * Rules.R * 0.7)
	for i in range(3):
		for w in spots[i]:
			var q: Vector2 = main.cam.unproject_position(w)
			all[i] += 1
			hit[i] += 1 if main._node_at(main._ground(q), q) == id else 0
	return "%d %s T%s: glass %s, machine %d/%d, platform %d/%d" % [id, str(n.get("structure", n.get("kind", ""))), str(n.get("tier", "")),
			"none" if all[0] == 0 else ("yes" if hit[0] > 0 else "NO"), hit[1], all[1], hit[2], all[2]]


func report() -> void:
	print("TAPSOAK %s END seat %s, %d s, %d view changes; worst drawn-to-picked %.1f pt; own vats missed in %d of %d s, first at %.1f s" % [_name(), main.HUMAN, secs, changes, worst, bad_secs, secs, first_bad])
	for id in held:
		print("TAPSOAK %s    vat %d at %.0f%% of the screen height: owned %d s, missed %d s, picked ground %.1f m off" % [_name(), id, held[id][3], held[id][0], held[id][1], held[id][2]])
