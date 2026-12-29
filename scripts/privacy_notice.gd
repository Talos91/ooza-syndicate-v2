class_name PrivacyNotice
extends CanvasLayer
## PROGRESSION (Alpha 21, TELEMETRY-PRIVACY-DESIGN §6): the privacy notice, once, on the first launch - over the
## tutorial's first card or the menu, under the fullscreen gate. Both buttons close it for good (Telemetry.choose).
## Consent (Daniele, 2026-09-28): outside the EU / UK the switch is already ON - OK / TURN OFF; in the EU / UK it is
## OFF until the player turns it on - SHARE / NO THANKS, the same size and weight (no nudging).
## Sizes are in the 1280x720 stretched canvas: buttons 96 tall (>= 44 pt on a 360 pt phone), text >= 26.

signal closed(share: bool)

const UI_FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const HEAD_FONT := preload("res://assets/fonts/RussoOne-Regular.ttf")

var panel: Control
var _paused_tree := false


func _ready() -> void:
	layer = 95                                      # over the menu / HUD / coach, under the fullscreen gate (100)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var net := get_node_or_null("/root/Net")        # by path: headless --script runs have no autoloads
	if (net == null or not net.in_room()) and not FullscreenGate.needed() and not has_meta("demo"):   # the tutorial's first card waits under it (never a room,
														# never over the in-game fullscreen gate, which must stay tappable)
		get_tree().paused = true
		_paused_tree = true
	## Round 04 (old-screens, pattern A): a 44 sheet - the dim, one PANEL44 (title + the notice), two 44 pt keys at its foot.
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var area := get_viewport().get_visible_rect().size
	var st := Life44.overlay(panel, area, null, 0.78)
	var eu := Telemetry.opt_in()
	var w := 600.0
	var h := 250.0
	var x := floorf((st.W - w) / 2.0)
	var y := floorf((st.H - h) / 2.0)
	Life44.panel(st, x, y, w, h, "SHARE PLAY & CRASH DATA?" if eu else "YOUR DATA", "PRIVACY · CHANGE IT ANY TIME IN PROFILE · ACCOUNT")   # (SETTINGS is COMING SOON, 2026-12-04)
	Life44.t44(st, x + 16.0, y + 56.0, w - 32.0, Telemetry.notice_text(), 14.0, Kit45.INK44, false, 0, false, 6)
	Life44.t44(st, x + 16.0, y + h - 82.0, w - 32.0, "Switch starts OFF where you are - it's your choice." if eu
			else "It's ON now - TURN OFF keeps everything on this device.", 12.0, Color("f0c846"))
	var kw := (w - 40.0) / 2.0
	if eu:                                          # the same size and weight: no nudging
		st.key("KEY44", x + 16.0, y + h - 58.0, kw, 44, "SHARE", func(): _close(true))
		st.key("KEY44", x + 24.0 + kw, y + h - 58.0, kw, 44, "NO THANKS", func(): _close(false))
	else:
		st.key("KEY44", x + 16.0, y + h - 58.0, kw, 44, "TURN OFF", func(): _close(false))
		Life44.gold(st.key("GOLD44", x + 24.0 + kw, y + h - 58.0, kw, 44, "OK", func(): _close(true)))


func _width() -> float:
	var vp := get_viewport().get_visible_rect().size
	return minf(1120.0, vp.x - 80.0)


func _label(text: String, size_value: int, font: Font, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size_value)
	l.add_theme_color_override("font_color", col)
	return l


func _button(text: String, call: Callable, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(380, 96)
	b.add_theme_font_override("font", UI_FONT)
	b.add_theme_font_size_override("font_size", 34)
	UiSkin.button(b, "vex", primary)
	b.pressed.connect(func(): Sfx.press(b))
	b.pressed.connect(call)
	return b


func _close(share: bool) -> void:
	Telemetry.choose(share)
	if share:
		Telemetry.flush_soon()
	if _paused_tree:
		get_tree().paused = false
	closed.emit(share)
	queue_free()
