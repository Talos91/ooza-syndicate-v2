class_name NavBar
extends Control
## The app shell's bottom tab bar (Alpha 21 UI pass, Daniele's navigation mockups 2026-09-28): HOME / PLAY /
## ARMIES / CAMPAIGN, the open one lit in the faction accent. Full screen width at the foot of every shell
## page, tabs at least 44 pt tall on phones. A tab calls Menu._on_tab(id) itself (0.22.1: bound to the Menu, which outlives a page rebuild).

signal tab_pressed(id: String)

const TABS := [["home", "HOME"], ["armies", "ARMIES"], ["profile", "PROFILE"], ["guide", "GUIDE"]]   # UX pass: no PLAY tab (HOME plays); 2026-11-05: no CAMPAIGN tab (HOME's tile)

const H_PT := 58.0                                  # menu44 (Daniele "Yes, lock S2" 2026-12-02): the 58 pt NAV-BAR
const TAB_W := 136.0                                # tabs 136 x 44 pt at y 7, icon 20 pt at +26, the word centred at +78
const TAB_H := 44.0
const TAB_GAP := 8.0
var menu                                           # the Menu (untyped: the pieces load without menu.gd)
var active := ""
var shade: Control                               # the bar's fill (HOME, 35C2: a glass strip over the painting)
var buttons := {}                                  # id -> Button (tests, Hud.action_rect-style lookups)


static func make(m, p_active: String, f := "vex") -> NavBar:
	var n := NavBar.new()
	n.menu = m
	n.active = p_active
	if not TABS.any(func(t): return t[0] == p_active):
		n.active = "home"                              # a page without a tab of its own (CAMPAIGN since 2026-11-05) sits under HOME
	n._build(f)
	return n


func bar_height() -> float:
	return size.y


func _build(_f: String) -> void:
	## UI remake 45B (GAP-LIST §0): the 45B NAV-CABINET full width, four cream NAV-BUTTON keys (100 x 30 pt, the 43B line
	## glyphs), the open tab SELECTED = the cyan seat rim on the whole key (not an underline). Centred, the remake's 38 pt bar.
	var w: float = menu.content.size.x
	var u := minf(w / Kit45.DW, float(menu.content.size.y) / Kit45.DH)
	var h := H_PT * u                                  # ui-home-0307: 50 pt (y 325..375; was the native 42) for tabs 30 % bigger
	size = Vector2(w, h)
	position = Vector2(0, float(menu.content.size.y) - h)
	mouse_filter = Control.MOUSE_FILTER_PASS
	var sf: Vector4 = menu.safe                        # the cabinet reaches over the notch bands and the home indicator
	var sh := Control.new()
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.position = Vector2(-sf.x, 0)
	sh.size = Vector2(w + sf.x + sf.z, h + sf.w)
	sh.draw.connect(func():
		Kit45.draw_part(sh, "NAV44", "", "STATIC", Rect2(Vector2.ZERO, sh.size), u))
	shade = sh
	add_child(shade)
	var span := TAB_W * TABS.size() + TAB_GAP * (TABS.size() - 1)
	var x0 := (w - span * u) / 2.0
	for i in range(TABS.size()):
		var id: String = TABS[i][0]
		var b := Kit45.Btn.new()
		b.m = menu
		b.fam = "KEY44"
		b.key = "136x44pt"
		b.label = TABS[i][1]
		b.u = u
		b.selected = id == active
		b.glyph = Kit45.art("NAV-%s-INK" % id.to_upper())
		b.glyph_rect = Rect2(16, 12, 20, 20)
		b.label_box44 = Rect2(42, 0, 72, 44)
		var th := TAB_H * u
		var hit := maxf(th, Kit45.MIN_HIT * u)
		b.position = Vector2(x0 + i * (TAB_W + TAB_GAP) * u, 7.0 * u - (hit - th) / 2.0)
		b.size = Vector2(TAB_W * u, hit)
		b.art = Rect2(Vector2(0, (hit - th) / 2.0), Vector2(TAB_W, TAB_H) * u)
		# UI (0.22.1): through the Menu (it outlives a rebuild during the tap's flash frame), not this bar's signal
		Sfx.mark(b, "page")
		b.pressed.connect(func(): Sfx.press(b))
		b.pressed.connect(Callable(menu, "_on_tab").bind(id))
		add_child(b)
		buttons[id] = b
