extends SceneTree
## VAT SCREEN SAFE-AREA PROBE (0.30.6, Daniele 2026-12-02: the faces and counts sat on the glass border). Renders ONE VatScreen
## (VatScreen.W x H px) through every state - counts (1..4 glyphs, count sizes x1.0 / x1.15 / x1.3, the arrival pulse at its peak, ??),
## every AI x every face state x every animation at several times, every banner through its landing, one- and two-line words,
## the corner symbols through their bob - and measures the box of pixels that differ from the bare glass. Frame and glitch tears
## are switched off (they are the border by design). Prints the smallest margin per side in % of the glass and FAILs a state
## that comes closer to the edge than `margin` (default 10 %, 0.5 px filtering slack).
## Windowed only (needs a renderer); run it on the hidden desktop:
##   Godot --path . --script res://tests/vat_screen_margin.gd --audio-driver Dummy --position -6000,-6000 -- [margin=10]
##       [script=<path to another vat_screen.gd, e.g. the 0.30.5 one, class_name line removed>]
const W := VatScreen.W
const H := VatScreen.H                 # 154 x 107 since the slim bezel (2026-12-04)

var vs: SubViewport
var base: Image
var worst := {"left": INF, "top": INF, "right": INF, "bottom": INF}
var worst_what := {}
var fails := 0
var states := 0
var margin_px := Vector2.ZERO


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _render(look: Dictionary, age: float) -> Image:
	vs.look = {}
	vs.set_look(look)
	vs.age = age
	vs.set("_redraw", true)
	vs.tick(0.0)
	vs.age = age
	vs.canvas.queue_redraw()
	vs.render_target_update_mode = SubViewport.UPDATE_ONCE
	await _frames(3)
	return vs.get_texture().get_image()


func _measure(what: String, look: Dictionary, age := 0.0) -> void:
	var img := await _render(look, age)
	var lo := Vector2i(W, H)
	var hi := Vector2i(-1, -1)
	for y in range(H):
		for x in range(W):
			var a := img.get_pixel(x, y)
			var b := base.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.06:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	states += 1
	if hi.x < 0:
		return
	var m := {"left": lo.x, "top": lo.y, "right": W - 1 - hi.x, "bottom": H - 1 - hi.y}
	var bad := []
	for k in m:
		var lim: float = margin_px.x if k in ["left", "right"] else margin_px.y
		if float(m[k]) < worst[k]:
			worst[k] = float(m[k])
			worst_what[k] = what
		if float(m[k]) + 0.5 < lim:
			bad.append("%s %d px" % [k, m[k]])
	if not bad.is_empty():
		fails += 1
		if fails <= 40:
			print("FAIL  %s: %s" % [what, ", ".join(bad)])


func _run() -> void:
	root.size = Vector2i(400, 300)
	var pct := float(_arg("margin", "10")) / 100.0
	margin_px = Vector2(W * pct, H * pct)
	var sp := _arg("script", "")
	var scr: GDScript = load("res://scripts/vat_screen.gd")
	if sp != "":
		scr = GDScript.new()
		scr.source_code = FileAccess.get_file_as_string(sp)
		scr.reload()
		print("SCRIPT ", sp)
	vs = scr.new()
	root.add_child(vs)
	await _frames(3)
	base = await _render({"mode": "off"}, 0.0)
	# counts
	for sc in [1.0, 1.15, 1.3]:
		for t in ["8", "88", "888", "1888", "-24", "??"]:
			for pulse in [0.0, 1.0]:
				await _measure("count %s x%.2f pulse %d" % [t, sc, int(pulse)], {"mode": "count", "text": t, "ink": Color.WHITE,
						"scale": sc, "pulse": pulse})
	# faces
	var anims := ["pop", "hop", "shake", "sag", "bob", "jitter", "spin", "boot"]
	for ai in ["vex", "null", "bloom", "ember", "aegis"]:
		for st in vs.STATES:
			for an in anims:
				for age in [0.05, 0.07, 0.12, 0.17, 0.3, 0.45, 0.6, 0.9]:
					await _measure("face %s %s %s t%.2f" % [ai, st, an, age], {"mode": "face", "ai": ai, "state": st, "anim": an,
							"energy": 1.35, "react": "probe"}, age)
	# banners
	for bn in ["CAPTURED", "UNDER_ATTACK", "UPGRADE", "FULL"]:
		for age in [0.0, 0.05, 0.1, 0.2, 0.5]:
			await _measure("banner %s t%.2f" % [bn, age], {"mode": "banner", "banner": bn, "banner_col": Color.WHITE, "react": "probe"}, age)
	# words
	for w in ["TAKEN", "LAUNCH 6s", "DROP 12s", "▼T2", "NO UNITS\nTO SEND", "NEED 40\nUNITS"]:
		await _measure("word %s" % w.replace("\n", "/"), {"mode": "word", "text": w, "ink": Color.WHITE})
	# symbols (on an otherwise empty screen), through the bob
	for sym in ["fx_upgrade", "fx_relay_ready", "fx_swirl", "fx_shield", "fx_fire", "fx_crown"]:
		for lift in [0.0, 1.5, 3.0]:
			await _measure("symbol %s lift %.1f" % [sym, lift], {"mode": "off", "symbol": sym, "symbol_col": Color.WHITE, "symbol_lift": lift})
	var line := []
	for k in ["left", "top", "right", "bottom"]:
		var lim: float = W if k in ["left", "right"] else H
		line.append("%s %.1f %% (%s)" % [k, worst[k] * 100.0 / lim, worst_what.get(k, "-")])
	print("MARGIN min per side over %d states: %s" % [states, "; ".join(line)])
	print("vat_screen_margin: ", "PASS" if fails == 0 else "%d FAILED (margin %.0f %%)" % [fails, pct * 100.0])
	quit(1 if fails > 0 else 0)
