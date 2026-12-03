class_name LaunchCard
extends CanvasLayer
## 0.23.1 (Daniele: "the game freezes on the deploy page, shows the vs screen for half a sec and then starts"): a room's launch
## reloads the whole scene, and nothing draws during that reload - so the VERSUS card could only appear after the freeze.
## This card goes up on the window's root (it survives reload_current_scene) the moment the launch arrives, is drawn before the
## reload starts (Net._reload_after_card), and stays until the match scene's own VERSUS card is up (VersusScreen removes it) -
## the player sees one loading screen from DEPLOY to the battlefield. Never on the room server or a headless run.

const NAME := "LaunchCard"
const MAX_SECONDS := 30.0                            # safety: gone by itself if nothing takes over (a failed launch)

var _t := 0.0


static func raise(root: Node, info: Dictionary, map_name: String) -> void:
	drop(root)
	var c := LaunchCard.new()
	c.name = NAME
	c.layer = 120
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(c)
	c._build(info, map_name)


static func drop(root: Node) -> void:
	var old := root.get_node_or_null(NAME)
	if old != null:
		old.queue_free()
	if VersusScreen._lobby_card != null and is_instance_valid(VersusScreen._lobby_card):   # 0.23.2: also one still being added
		VersusScreen._lobby_card.queue_free()
	VersusScreen._lobby_card = null


func _build(info: Dictionary, map_name: String) -> void:
	## Round 04 (old-screens, OLD-10's frame): the same 44 VERSUS frame as the match's card - the two hero cards, the gold
	## VS, the map name, the loading line - drawn at once on the dark base (no tap reaches the lobby while it reloads).
	var bg := ColorRect.new()
	bg.color = UiKit.BASE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP      # no tap reaches the lobby underneath while it reloads
	add_child(bg)
	var st := Life44.overlay(bg, get_viewport().get_visible_rect().size, null, 0.0)
	var W := st.W
	var players: Dictionary = info.get("players", {})
	var seats := players.keys()
	seats.sort()
	for i in range(mini(2, seats.size())):
		var f := str(players[seats[i]])
		var cx := 60.0 if i == 0 else W - 60.0 - 200.0
		var k := st.key("KEY44", cx, 24, 200, 234, "", Callable())
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Life44.card(k, Life44.hero_tex(f), true, Vector2(0.5, 0.42))
		Life44.t44(st, cx + 14.0, 24.0 + 178.0, 172, str(UiKit.SUBS.get(f, "")), 11.0, UiKit.accent(f))
		Life44.t44(st, cx + 14.0, 24.0 + 193.0, 172, str((Rules.FACTION_NAMES.get(f, [f.to_upper()]) as Array)[0]).to_upper(), 16.0, Kit45.INK44, true)
	Life44.t44(st, W / 2.0, 104.0, 200, "VS", 54.0, Color("f0c846"), true, 1, true)
	Life44.t44(st, W / 2.0, 190.0, 300, map_name.to_upper(), 16.0, Kit45.INK44, true, 1, true)
	st.piece("PROGRESS44", W / 2.0 - 200.0, 318, 400, 8)
	Life44.t44(st, W / 2.0, 340.0, 400, "LOADING THE BATTLEFIELD …", 13.0, Kit45.MUTED44, false, 1, true)


func _text(s: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _process(dt: float) -> void:
	_t += dt
	if _t > MAX_SECONDS:
		queue_free()
