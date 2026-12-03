class_name FullscreenGate
extends CanvasLayer
## Phones must play fullscreen (Daniele, Alpha 14 playtest: "screen size now varies and half the
## interface is shrunk... should mandate full screen - on Android via button, on Apple via convert to
## app"). In a phone browser that is neither fullscreen nor launched from the home screen, this gate
## covers the game: Android gets a PLAY FULLSCREEN button (the browser only allows it from a tap);
## iPhone/iPad Safari can't go fullscreen, so it shows the Add to Home Screen steps - the home-screen
## app opens fullscreen and landscape (PWA manifest). It reappears if the player leaves fullscreen.
## A small "continue in the browser" link stays as an escape hatch in case detection is wrong.

const UI_FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const HEAD_FONT := preload("res://assets/fonts/RussoOne-Regular.ttf")

var ios := false
var dismissed := false
var panel: Control
var _check_t := 0.0


static func needed() -> bool:
	## Alpha 16: the page's native gate (web/fullscreen-gate.js) does this job; this in-game one is
	## only a fallback if that script is missing.
	if not (OS.has_feature("web") and (OS.has_feature("web_android") or OS.has_feature("web_ios"))):
		return false
	return JavaScriptBridge.eval("!!window.OozeGate", true) != true


static func available() -> bool:
	## A FULLSCREEN button makes sense: the web build, not iPhone / iPad Safari (no fullscreen API there).
	return OS.has_feature("web") and not OS.has_feature("web_ios")


static func request() -> void:
	## The FULLSCREEN buttons (main menu, PAUSE > SETTINGS; 0.22.3): fullscreen the page through the native gate
	## (web/fullscreen-gate.js OozeGate.request - the whole document, so the DOM room / chat panels stay visible, then
	## the landscape lock); without the script, the engine's own request (the canvas). Runs in the tap's transient
	## activation window, which Chrome honours for a few seconds after the gesture.
	if not OS.has_feature("web"):
		return
	var done = JavaScriptBridge.eval("(window.OozeGate && OozeGate.request) ? (OozeGate.request(), true) : false", true)
	if done != true:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _ready() -> void:
	layer = 100
	ios = OS.has_feature("web_ios")
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var bg := TextureRect.new()
	bg.texture = load(Armies43.DIR + "ARMIES-PLATE.jpg")   # 45B: the room plate (the old sky-city art is gone)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.45, 0.5, 0.55)
	panel.add_child(bg)
	## Round 04 (old-screens, pattern A): the gate as a 44 sheet over the plate - the logo, PANEL44 with the version, the
	## steps (iOS) or the gold PLAY FULLSCREEN, and a 44 pt key to stay in the browser (was a small text link).
	var area := get_viewport().get_visible_rect().size
	var st := Life44.overlay(panel, area, null, 0.45)
	var logo := st.pic(load("res://assets/ui/Ooze-Syndicate-Logo.svg"), st.W / 2.0 - 150.0, 20, 300, 96)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := 520.0
	var x := floorf((st.W - w) / 2.0)
	var y := 126.0
	Life44.panel(st, x, y, w, 176, "PLAY FULLSCREEN", Rules.version_label())
	if ios:
		Life44.t44(st, x + 16.0, y + 56.0, w - 32.0, "Ooze Syndicate plays fullscreen. On iPhone and iPad:", 14.0, Kit45.INK44)
		Life44.t44(st, x + 16.0, y + 78.0, w - 32.0, "Safari → Share → Add to Home Screen,", 16.0, Kit45.TEAL44, true)
		Life44.t44(st, x + 16.0, y + 98.0, w - 32.0, "then open the new icon, phone sideways.", 16.0, Kit45.TEAL44, true)
	else:
		Life44.t44(st, x + 16.0, y + 60.0, w - 32.0, "Turn your phone sideways, then tap PLAY FULLSCREEN.", 14.0, Kit45.INK44)
		Life44.gold(st.key("GOLD44", x + w - 16.0 - 220.0, y + 118.0, 220, 44, "PLAY FULLSCREEN", _go_fullscreen))
	st.key("KEY44", x + 16.0, y + 118.0, 220, 44, "STAY IN THE BROWSER", func():
		dismissed = true
		panel.visible = false).size_pt = 13.0
	panel.visible = not _is_fullscreen()


func _label(t: String, size: int, font: Font, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _go_fullscreen() -> void:
	## Must run inside the tap (browsers only grant fullscreen to a user gesture).
	JavaScriptBridge.eval("""
		(function(){
			var el = document.documentElement;
			var req = el.requestFullscreen || el.webkitRequestFullscreen;
			if (req) { var p = req.call(el, {navigationUI: 'hide'});
				if (p && p.then) p.then(function(){ try { screen.orientation.lock('landscape'); } catch(e){} }); }
		})();""", true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _is_fullscreen() -> bool:
	if not OS.has_feature("web"):
		return true
	var r = JavaScriptBridge.eval("""(document.fullscreenElement != null || document.webkitFullscreenElement != null
		|| window.matchMedia('(display-mode: fullscreen)').matches || window.matchMedia('(display-mode: standalone)').matches
		|| window.navigator.standalone === true)""", true)
	return r == true


func _process(dt: float) -> void:
	_check_t += dt
	if _check_t < 0.5 or dismissed:
		return
	_check_t = 0.0
	panel.visible = not _is_fullscreen()
