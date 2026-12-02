extends SceneTree
## FACE TINT PROBE (0.30.7, Daniele 2026-12-02 Desk dec-face-tint = TINT: "AI faces on vat screens follow the player's picked
## colour"). For every colour the game can give a seat - each YOUR COLOUR choice (palette keys + "faction" with each of the 5
## factions), each online room hue (Rules.HUES) and the colour-blind palette (Rules.CB_FFA) - it renders ONE VatScreen twice:
## the owner AI's face (every AI, two states) with look.tint = VatCount.face_ink(seat), and the count "88" in the same ink, then
## measures the mean hue of the lit pixels of each picture (pixels that differ from the bare glass). PASS when the face hue matches
## the digits' hue and the seat colour's hue (within HUE_TOL), every white master loads, and the face keeps its shape (the lit
## pixel mask of the tinted face = the painted original's, IoU >= 0.9).
## Windowed only (needs a renderer); run it on the hidden desktop:
##   Godot --path . --script res://tests/vat_face_tint.gd --audio-driver Dummy --position -6000,-6000
const W := 154
const H := 100
const HUE_TOL := 0.035          # of the hue circle (~12.6 deg)

var vs: SubViewport
var base: Image
var fails := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("PASS  " if ok else "FAIL  ") + what)


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _render(look: Dictionary) -> Image:
	vs.look = {}
	vs.set_look(look)
	vs.age = 1.0
	vs.set("_redraw", true)
	vs.tick(0.0)
	vs.age = 1.0
	vs.canvas.queue_redraw()
	vs.render_target_update_mode = SubViewport.UPDATE_ONCE
	await _frames(3)
	return vs.get_texture().get_image()


func _lit(img: Image) -> Dictionary:
	## The pixels that differ from the bare glass: their mask and the saturation-weighted mean hue (a vector mean on the circle).
	var mask := {}
	var v := Vector2.ZERO
	for y in range(H):
		for x in range(W):
			var a := img.get_pixel(x, y)
			var b := base.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.12:
				mask[y * W + x] = true
				var wgt := a.s * a.v
				v += Vector2(cos(a.h * TAU), sin(a.h * TAU)) * wgt
	return {"mask": mask, "hue": fposmod(v.angle() / TAU, 1.0), "n": mask.size(), "strength": v.length()}


func _hue_gap(a: float, b: float) -> float:
	var d := absf(a - b)
	return minf(d, 1.0 - d)


func _iou(a: Dictionary, b: Dictionary) -> float:
	var inter := 0
	for k in a:
		if b.has(k):
			inter += 1
	var uni := a.size() + b.size() - inter
	return float(inter) / maxf(float(uni), 1.0)


func _run() -> void:
	vs = (load("res://scripts/vat_screen.gd") as GDScript).new()
	root.add_child(vs)
	await _frames(2)
	base = await _render({"mode": "off"})
	var VC: GDScript = load("res://scripts/vat_count.gd")
	var ais := ["vex", "ember", "bloom", "null", "aegis"]
	# every white master exists and matches its original's size
	var missing := 0
	for ai in ais:
		for st in VatScreen.STATES.values():
			for part in st:
				var w: Texture2D = VatScreen.tex("white/%s/%s" % [ai, part])
				var o: Texture2D = VatScreen.tex("%s/%s" % [ai, part])
				if w == null or o == null or w.get_size() != o.get_size():
					missing += 1
	check(missing == 0, "white masters: every AI x every face layer loads at its original's size (%d missing)" % missing)
	# every colour a seat can get
	var palettes := []
	for k in ["A", "B", "C", "D", "E", "F"]:
		if Rules.SEATS.has(k):
			palettes.append(["choice " + k, Rules.SEATS[k]])
	for fac in ["vex", "ember", "bloom", "null", "solar"]:
		palettes.append(["faction " + fac, Rules.FACTIONS[fac][1]])
	for k in Rules.HUES:
		palettes.append(["room " + k, Rules.HUES[k]])
	for i in range(Rules.CB_FFA.size()):
		palettes.append(["colour-blind %d" % i, Rules.CB_FFA[i]])
	var n := 0
	for pal in palettes:
		Rules.seat_colors = {"A": pal[1]}
		var ink: Color = VC.face_ink("A")
		check(ink.is_equal_approx((pal[1] as Color).lerp(Color.WHITE, 0.2)), "%s: face ink = the digits' ink (seat + 20 %% white)" % pal[0])
		var dig := _lit(await _render({"mode": "count", "text": "88", "ink": ink}))
		for ai in [ais[n % ais.size()], ais[(n + 2) % ais.size()]]:
			for state in ["neutral", "angry"]:
				var face := _lit(await _render({"mode": "face", "ai": ai, "state": state, "anim": "pop", "tint": ink}))
				var orig := _lit(await _render({"mode": "face", "ai": ai, "state": state, "anim": "pop"}))
				var grey: bool = ink.s < 0.15
				var g_dig := _hue_gap(face["hue"], dig["hue"])
				var g_seat := _hue_gap(face["hue"], (pal[1] as Color).h)
				var iou := _iou(face["mask"], orig["mask"])
				check(face["n"] > 150 and (grey or (g_dig <= HUE_TOL and g_seat <= HUE_TOL)) and iou >= 0.9,
						"%s %s %s: face hue %.3f / digits %.3f / seat %.3f (gaps %.3f, %.3f), shape IoU %.2f, %d px" % [
						pal[0], ai, state, face["hue"], dig["hue"], (pal[1] as Color).h, g_dig, g_seat, iou, face["n"]])
		n += 1
	print("\n%s (%d checks, %d failed, %d colours)" % ["ALL PASSED" if fails == 0 else "FAILURES", checks, fails, palettes.size()])
	quit(1 if fails > 0 else 0)
