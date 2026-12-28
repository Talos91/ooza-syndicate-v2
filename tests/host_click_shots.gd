extends Node
## HOME > ONLINE > HOST, frame by frame, against a made-up room server (a real WebSocket on this PC; no relay, no match host): which page is up
## in every frame, with pictures. The JOIN page (menu page "online") may never show.
##   Godot --path . res://tests/host_click_shots.tscn -- --no-notice --no-account --relay=ws://127.0.0.1:47811 --out=<dir> [--size=2532x1170@390]
## Cases: ok (answers after 0.4 s) · slow (after 8 s) · dead (nobody listens) · busy (the server cannot host: this browser does) · silent (never
## answers: Net gives up) · lost (the room was open, then it is gone) · back (RECONNECT). Exit 0 = no JOIN page in any frame.
const PORT := 47811
var m
var out := "user://"
var pt := 390.0
var bad := 0
var srv := TCPServer.new()
var ws: WebSocketPeer
var asked := -1                                    # msec of the create / join request
var delay := 0.4
var answer := "room"                               # "room" | "busy" | "none"
var done := false
var pages := []                                    # [page, frames] in order


func _process(_dt: float) -> void:
	if m != null and is_instance_valid(m):
		var p: String = m._page
		if pages.is_empty() or pages[-1][0] != p:
			pages.append([p, 0])
		pages[-1][1] += 1
	if srv.is_listening() and srv.is_connection_available():
		ws = WebSocketPeer.new()
		ws.accept_stream(srv.take_connection())
		asked = -1
		done = false
	if ws == null:
		return
	ws.poll()
	while ws.get_ready_state() == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0:
		ws.get_packet()
		if asked < 0:
			asked = Time.get_ticks_msec()
	if asked >= 0 and not done and answer != "none" and Time.get_ticks_msec() - asked >= delay * 1000.0:
		done = true
		if answer == "busy":
			answer = "room"                            # (the second request is this browser's own room)
			delay = 0.5
			_tell({"type": "error", "code": "busy", "message": "The match server is busy."})
			return
		_tell({"type": "open", "code": "K7QX"})
		if Net.hosting:
			return
		_tell({"type": "connection", "peer": "host"})
		await get_tree().create_timer(0.15).timeout
		_say("identity", {"id": 2, "token": "t"})
		_say("lobby", {"roster": {2: {"faction": m.faction, "slot": 0, "colour": "red", "loadout": {}, "cosmetic": {}, "name": "ME", "ready": false}},
				"mode": "1v1", "map": Net.maps_for("1v1")[0], "last_stand": true, "round": 0, "ai_fill": "", "abilities": true, "owner": 2, "backdrop": "auto", "ai_picks": {}})


func _tell(d: Dictionary) -> void:
	ws.send_text(JSON.stringify(d))


func _say(kind: String, d) -> void:
	_tell({"type": "data", "peer": "host", "data": Net._encode(kind, var_to_bytes(d).compress(FileAccess.COMPRESSION_DEFLATE))})


func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _key(t: String) -> BaseButton:
	for b in m.find_children("*", "BaseButton", true, false):
		if (b as Control).is_visible_in_tree() and str(b.text).begins_with(t):
			return b
	return null


func _home() -> void:
	Net.leave()
	Net.rejoin = {}
	m._join_open = false
	m.show_main()
	PlayPick.test_why = ""
	PlayPick.toggle(m)                                 # HOST is behind PLAY > ONLINE
	m._play_pick.step = "online"
	m._play_pick._draw_all()
	await _wait(0.6)


func _click(t: String) -> void:
	pages = []
	var b := _key(t)
	if b == null:
		bad += 1
		print("FAIL  no %s key" % t)
		return
	b.pressed.emit()                                   # (greyed outside the browser build; the key's own handler runs)


func _told(n: String) -> void:
	var s := " > ".join(pages.map(func(p): return "%s x%d" % p))
	var joined := pages.any(func(p): return p[0] == "online")
	bad += 1 if joined else 0
	print("%s  %s: %s   | %s" % ["FAIL" if joined else "PASS", n, s, Net.status])


func _ready() -> void:
	var size := Vector2i(2532, 1170)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--size="):
			var q := a.substr(7).split("@")
			size = Vector2i(int(q[0].split("x")[0]), int(q[0].split("x")[1]))
			pt = float(q[1])
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	for i in range(40):
		await get_tree().process_frame
	m = main.menu_layer
	m.mobile = true
	m.faction = "vex"
	UiKit.test_pt_h = pt
	UiKit.test_insets = Vector4.ZERO
	get_window().content_scale_size = Vector2i.ZERO
	get_window().size = size
	Net.allow_native = true
	Net.no_reload = true
	srv.listen(PORT, "127.0.0.1")
	# ok: a quick server, one picture every 0.12 s
	await _home()
	await _snap("host-ok-0-home")
	_click("HOST")
	for i in range(8):
		await _wait(0.1)
		await _snap("host-ok-%d" % (i + 1))
	await _wait(0.6)
	await _snap("host-ok-9-room")
	_told("ok")
	# every drawn frame from the click to the open room: the page's fade and how bright the gold key's place is (a blink = a dark frame)
	await _home()
	_click("HOST")
	var line := []
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1300:
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		var g := 0.0
		for q in range(16):
			g += im.get_pixel(int(im.get_width() * (0.80 + 0.01 * q)), int(im.get_height() * 0.862)).v / 16.0
		line.append("%d:%s%.1f/%.2f" % [Time.get_ticks_msec() - t0, "R" if Net.connected else "w", m.content.modulate.a, g])
	print("frames  ", " ".join(line))
	# lost: the open room goes away
	pages = []
	ws.close()
	await _wait(1.0)
	await _snap("host-lost")
	_told("lost")
	# back: RECONNECT from HOME
	Net.leave(false)
	Net.rejoin = {"code": "K7QX", "token": "t", "faction": "vex"}
	m._join_open = false
	if "_room_try" in m:
		m._room_try = ""
	m.show_main()
	await _wait(0.4)
	delay = 1.0
	_click("RECONNECT")
	await _wait(0.6)
	await _snap("reconnect-1")
	await _wait(1.4)
	await _snap("reconnect-2")
	_told("back")
	# slow
	delay = 8.0
	await _home()
	_click("HOST")
	await _wait(1.0)
	await _snap("host-slow-1s")
	await _wait(6.2)
	await _snap("host-slow-7s")
	await _wait(2.0)
	await _snap("host-slow-9s-room")
	_told("slow")
	# busy: this browser hosts
	delay = 0.4
	answer = "busy"
	await _home()
	_click("HOST")
	await _wait(0.75)
	await _snap("host-busy-1")
	await _wait(1.2)
	await _snap("host-busy-2-room")
	_told("busy")
	# silent: Net's own 30 s limit (its clock moved on)
	answer = "none"
	await _home()
	_click("HOST")
	await _wait(0.8)
	Net._elapsed = 29.9
	await _wait(0.6)
	await _snap("host-silent")
	_told("silent")
	# dead: nobody listens
	srv.stop()
	ws = null
	await _home()
	_click("HOST")
	await _wait(1.0)
	if Net.bridge != null:                             # (its own 15 s limit, moved on)
		Net.bridge._since -= 15000
	await _wait(1.0)
	await _snap("host-dead")
	_told("dead")
	print("host_click_shots: ", "PASS" if bad == 0 else "%d FAILED" % bad)
	get_tree().quit(1 if bad > 0 else 0)
