extends SceneTree
## WHOLE MATCHES NOBODY DISTURBS (Daniele 2027-01-02, folded phone: "there was no rotation or anything, the game just started bugging"):
## every seat is played by the AI on the folded phone (916 x 393 pt, its telemetry), one match after another, and nothing touches the
## screen. scripts/tap_soak.gd watches: what changed in the view, and how far a press is read from the spot drawn. PASS = 2 pt at most.
##   Godot --headless --fixed-fps 30 --path . --script res://tests/test_touch_match.gd -- --demo [maps=Y-06,Y-07,X-02] [secs=900] [size=916x393]
const LIMIT_PT := 2.0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _match(code: String) -> void:
	for p in MapPool.all():
		if p.get_file().begins_with(code):
			load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": p}
	seed(1)
	change_scene_to_file("res://main.tscn")
	for i in range(300):
		await process_frame
		if current_scene != null and current_scene.get("started") and current_scene.get("vat_count") != null:
			break
	var m := current_scene
	m.mobile = true
	if RenderScale.current == null:
		RenderScale.attach(m, 0.55)                   # as on a phone: the 3D on its own scaled picture
	var w: Node = load("res://scripts/tap_soak.gd").new()
	w.main = m
	m.add_child(w)
	while not m.sim.over and m.sim.time < float(_arg("secs", "900")):
		await process_frame
	await process_frame
	if not w._done:
		w.report()
	var ok: bool = w.worst <= LIMIT_PT and w.secs > 10
	fails += 0 if ok else 1
	print("%s %s: %d s, worst %.1f pt, %d view changes" % ["PASS" if ok else "FAIL", code, w.secs, w.worst, w.changes])


func _run() -> void:
	var s := _arg("size", "916x393").split("x")
	UiKit.test_pt_h = float(s[1])
	root.size = Vector2i(int(s[0]) * 2, int(s[1]) * 2)
	UiKit.test_insets = Vector4.ZERO
	await process_frame
	for code in _arg("maps", "Y-06,Y-07,X-02").split(","):
		await _match(code)
	print("test_touch_match: " + ("ALL PASSED" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
