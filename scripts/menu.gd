class_name Menu
extends CanvasLayer
## Alpha 11's front menu, ported page for page (Daniele: "I want the damn menu as for Alpha 11"):
## a moving room behind them (menu_room.gd), neon-cut frames (neon_panel.gd), ui-kit buttons
## per faction (ui_skin.gd), stepper strip, wordmark, Russo One headings, and the same coordinates
## - Alpha 11 laid out on a 1672x941 canvas, ours is 1280x720, so everything is scaled by K.
## MAIN -> 01 FACTION (portrait / stats + trait / abilities / faction tabs) -> 02 BATTLEFIELD
## (3D thumbnails + preview) -> 03 SETUP (players, your colour, your faction, rival, difficulty,
## Last Stand) -> DEPLOY. OPTIONS holds the match switches (Last Stand,
## enemy counts, detail). ONLINE -> CREATE ROOM / JOIN ROOM ->
## the room lobby (players, faction, colour, map, PLAYERS, Last Stand) -> DEPLOY by
## the host (Net, through the room server). TUTORIAL (TUTORIAL-DESIGN.md §7): the nine lesson rows
## (TutorialPage, TutorialDirector's table and progress), CONTINUE = the first lesson not done.
## ARMIES (0.18.7, SKILLS 2.0): the army presets - per faction its fixed ultimate plus 1 active and 1 map skill
## picked from the shared pools (ArmyPresets, saved on the device). 01 FACTION shows the preset; 03 SETUP and
## the lobby carry ABILITIES ON / OFF; DEPLOY and the room send your preset as the match loadout.

const UI_FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const HEAD_FONT := preload("res://assets/fonts/RussoOne-Regular.ttf")
const FACTIONS := ["vex", "null", "bloom", "ember", "solar"]
const K := 1280.0 / 1672.0
const NAMES := {"vex": "VEX\nR&D", "null": "NULL\nFINANCE", "bloom": "BLOOM\nPEOPLE & CULTURE", "ember": "EMBER\nOPERATIONS", "solar": "AEGIS\nCOMPLIANCE"}

var main: Node3D
var content: Control
var faction := "null"
var rival_picks: Dictionary = {}                  # seat letter -> "random" | faction id (0.19.2, one per enemy seat)
var rival: String:                                # kept for the RIVAL summary card: seat B's pick
	get: return str(rival_picks.get("B", "random"))
	set(v): rival_picks["B"] = v
var map_path := ""                                # setup() takes main's, or the pool's first map
var ai_level := "Standard"
var mode := "1v1"
var colour := "faction"                           # 0.30.6: the faction colour is the default (main.color_choice)
const MODES_OFFERED := ["1v1"]   # OOZE 3.0 (Daniele 2026-11-27): BRAWL 1v1 only; 2v2 / FFA deleted in WP6
const MODE_NAMES := {"1v1": "1 V 1"}   # max 4 seats: FFA5 / 3v3 / 2v2v2 deleted 2026-11-23 (Daniele 2026-11-18)
const COLOUR_NAMES := {"A": "CYAN", "B": "GREEN", "C": "PURPLE", "D": "RED", "E": "GOLD", "F": "ROSE", "faction": "FACTION"}
var maps: Array = []
var _is_main := false
var _last_show := Callable():                    # the page on screen (rebuilt when a resize changes the phone sizing)
	set(v):
		_prev_show = _last_show                      # UI: the page before it - a meta page's BACK (_meta_open)
		_last_show = v
var _prev_show := Callable()
var _built_pt := 0.0                             # _pt_factor() the page was built with (0 while building)
var scene: MenuRoom                                # the moving room behind the page (menu_room.gd, 2026-12-26)
                                                  # lower, so the wallpaper's creature stands above the tab bar)
# UI: the Alpha 21 app shell (Daniele's navigation mockups, 2026-09-28): a shell page lays out full screen width in
# canvas units (UiKit) between a TopBar and a NavBar - HOME / PLAY / ARMIES / CAMPAIGN.
var _shell := false
var _built_w := 0.0                              # the shell page's canvas width when built (a rotation rebuilds it)
var top_bar: TopBar
var nav_bar: NavBar
var shell_bar := true
var shell_f := "vex"                             # the faction a shell page is dressed in (its accent, its backdrop)
var shell_back := Callable()                     # the page's BACK (a subflow), or none (a top-level tab)
var shell_slim := false                          # a phone subflow: BACK in the bar, no tab bar
var safe := Vector4.ZERO                         # the device's unsafe bands around a shell page, in page units
var _page := ""                                  # "online" / "lobby": rebuilt when the room changes
var _tele_page := ""                               # PROGRESSION (Alpha 21): the open page for telemetry (the breadcrumb's last part)


func telemetry_page_name() -> String:
	## The page the menu shows, for the menu perf sample ("home", "faction", "settings"; an old-style page's _page).
	return _tele_page if _tele_page != "" else _page
var _map_scroll := 0
var _map_page := -1                                # MAP PICKER: the open page of 10 (-1: the picked map's page)
# map filters on 02 BATTLEFIELD (Daniele, 0.18.6: "add in game filters for maps like 1v1 2v2 ffa etc"): players
# (a mode the map offers) and type (the map's group); static, so they survive a trip through the match
static var map_filter_mode := "all"
static var _guide_tab := "basics"                  # GUIDE: the open tab
static var map_filter_type := "all"
# MAPS 5.0 (📐 Architect, 2026-09-30): the pool is only the N- maps now (MapPool.POOL_GROUPS), all group "new" -
# the old BRAWL / SIEGE / CORE / ALPHA 11 / TRAINING groups never match, so TYPE relabels by each map's own "size"
# (XS / S / M / L, baked by the map builder) instead.
const MAP_TYPES := ["all", "xs", "s", "m", "l"]
const MAP_TYPE_NAMES := {"all": "ALL SIZES", "xs": "TINY", "s": "SMALL", "m": "MEDIUM", "l": "LARGE", "none": "OTHER"}
var _chat_btn: Button
var _chat_t := 0.0
var _lobby_note := ""                              # READY: the host's last notice in the lobby ("Settings changed - ...")
const HUE_NAMES := ["red", "green", "blue", "gold", "purple", "cyan", "rose", "orange"]   # Rules.HUES, lobby order
var _army := ""                                    # ARMIES: the faction whose preset is open
var _army_back := Callable()                       # ARMIES: the page it was opened from
var _tut_page: TutorialPage                        # TUTORIAL: the lesson page (its own canvas, over the backdrop)
var _join_open := false                            # UX pass: HOME's JOIN WITH CODE sheet is up
var _draft := {}                                   # UX pass: the setup as it was when a picker opened (its BACK puts it back)
var _map_list := ""                                # MAP PICKER: "" (every map), "recent" or "favourites"

# Phone sizing (Daniele, 0.18.8: "quite small on mobile in certain parts"): every tappable control
# reaches Apple's 44 pt guideline and every label a readable size on a landscape phone (844 x 390 pt -
# the same reference map_camera.gd and the phone-fit probe use), not just hud.gd's ui_scale bump.
# content is scaled twice - by K (this canvas's 1672->1280 conversion, baked into every P() call and
# every text_label size_value) and by _fit()'s s (1280 canvas -> the real viewport) - so a raw unit
# alone can't say what lands as N pt; _pt_factor() works out raw-unit -> pt at the live viewport fit.
const MIN_TAP_PT := 44.0                           # Apple's guideline (map_camera.gd, phone_fit.gd)
const MIN_FONT_PT := 12.5                          # readable body/caption text (Daniele: >= 12 / 10 pt asked)
const PHONE_PT_H := 390.0                          # landscape phone reference height
var mobile := false                                # main.mobile


func _pt_factor() -> float:
	## Raw (pre-K, Alpha-11-style) unit -> pt at the current viewport fit; 0.0 on desktop (no minimum
	## applies) or before the first _fit().
	if not mobile:
		return 0.0
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return 0.0
	var s := minf(vp.x / 1280.0, vp.y / 720.0)
	if s <= 0.0:
		return 0.0
	return K * s * UiKit.pt_per_px(vp)                # real points on the web (the page's CSS size)


func _tap_min_raw() -> float:
	## The shortest a tappable control's raw (pre-K) height may be to land at >= 44 pt. 0.0 on desktop.
	var f := _pt_factor()
	return (MIN_TAP_PT / f) if f > 0.0 else 0.0


func _tap_min() -> float:
	## _tap_min_raw(), already K-scaled - what dims: Vector2 (every P() result) already are.
	return _tap_min_raw() * K


func tap(dims: Vector2) -> Vector2:
	## Grows a control's HEIGHT (never its width - rows keep their column count) to the phone minimum;
	## a no-op on desktop or where dims is already tall enough.
	return Vector2(dims.x, maxf(dims.y, _tap_min()))


func rh(base: float) -> float:
	## A raw (pre-K) row height: `base` on desktop, the phone tap minimum on mobile if that is taller.
	return maxf(base, _tap_min_raw())


func foot_y(h: float = 58.0) -> float:
	## The foot nav row (BACK / NEXT / DEPLOY / LEAVE ROOM...) sits at a raw y of 866 by design, `h` (58)
	## raw units tall; grown by tap() on mobile (rh(), the same growth nav_button applies), that would run
	## past the bottom of the 720/K raw canvas - foot_y() nudges the row up just enough to keep it fully
	## on screen (a no-op at the desktop height, where rh() doesn't grow it).
	return minf(866.0, 720.0 / K - rh(h) - 4.0)


func fsz(size_value: int) -> int:
	## A raw (pre-K) text size_value: itself on desktop, grown on mobile so it renders at >= 12.5 pt
	## (Daniele: text was unreadably small alongside the undersized buttons).
	var f := _pt_factor()
	return maxi(size_value, int(ceil(MIN_FONT_PT / f))) if f > 0.0 else size_value


func setup(m: Node3D) -> void:
	main = m
	mobile = m.mobile
	ArmyPresets.load_all()                            # the saved army presets (none, or no storage: the defaults)
	var dark := ColorRect.new()                       # (behind the room: a screen wider than its picture ends in the same dark)
	dark.color = Color("03050a")
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	PageI5.menu = weakref(self)                       # (the light of the chosen keys follows this menu's army)
	scene = MenuRoom.new()
	add_child(scene)
	get_viewport().size_changed.connect(_fit)
	faction = m.SEAT_FACTIONS[m.HUMAN]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ui-cfg="):              # UI: tests / screenshots use their own ui.cfg
			UiKit.path = arg.substr(9)
	if not m.relaunched:                              # UI: a fresh start opens on the faction played last (HOME's hero);
		faction = UiKit.last_faction()                # AUDIT FIX: main cleared relaunch already - its own flag says it
	if Net.in_room() or Net.status != "":             # back from a room: keep the faction you played
		faction = Net.preferred_faction
	ai_level = m.ai_level
	map_path = m.map_path
	mode = m.mode
	colour = m.color_choice
	for mp in MapPool.battlefield():
		maps.append({"path": mp, "data": m.pool_map(mp)})   # AUDIT FIX (B1): parsed once per session, read-only
	if not maps.any(func(x): return x["path"] == map_path):
		map_path = maps[0]["path"]                     # the pool is maps4/: the old roster is archive
	if not Net.in_room() and Net.status == "":         # UX pass: HOME's PLAY and MATCH SETUP start from the last DEPLOY
		_load_last_setup()
	if not mode in MODES_OFFERED:                      # 3.0: an old setup's 2v2 / FFA falls back to 1v1
		mode = MODES_OFFERED[0]
	Net.lobby_changed.connect(_on_net_changed)
	Net.order_feedback.connect(_on_lobby_note)         # READY: the host's notices show in the lobby's foot
	show_main()
	if "--menu-strip" in OS.get_cmdline_user_args():   # J4 slice 4 Web proof (Juice.menu_strip)
		Juice.menu_strip(self)


static func P(x: float, y: float) -> Vector2:
	return Vector2(x, y) * K


func color() -> Color:
	return Color("18dae8") if _is_main else Rules.FACTIONS[skin()][1]


func skin() -> String:
	## The faction the page is dressed in: yours, or on ARMIES the faction whose preset is open.
	return _army if _page == "armies" and _army != "" else faction


# ------------------------------------------------------------------ Alpha 11's widgets
func clear_page(art: String) -> void:
	if HudI5.on():
		if not _warming:
			PlayPick.drop(self)
		_put_by()
	elif is_instance_valid(content):
		remove_child(content)
		content.queue_free()
	if is_instance_valid(_tut_page):
		_tut_page.queue_free()
		_tut_page = null
	_built_pt = 0.0                                   # no rebuild check while this page is being built
	_shell = art == "shell"                           # UI: before _fit(), which sizes a shell page full width
	top_bar = null
	_stage = null
	nav_bar = null
	content = Control.new()
	if HudI5.on():
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE   # (the frame's keys lie under the page)
		under = Control.new()
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(under)
		move_child(under, frame_i5().get_index())
		_frame.begin()
	add_child(content)
	_fit()
	_built_pt = _pt_factor()
	_built_w = content.size.x
	_is_main = art == "ui-main"
	_page = ""
	_tele_page = ""                                   # PROGRESSION: the page name for the menu perf sample
	if _warming:
		return
	Juice.page_cleared()                              # J4 slice 4: a new page fades in and rises (a redraw of the same page does not)
	_juice_page.call_deferred()


func _juice_page() -> void:
	if HudI5.on():
		_page_in()
		return
	Juice.enter_page(content, "%s|%s|%s" % [_last_show.get_method() if _last_show.is_valid() else "", _page, hdr44_title])


func text_label(text: String, size_value: int = 20, col: Color = Color.WHITE, grow := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", HEAD_FONT if size_value >= 24 else UI_FONT)   # the font family follows the
	l.add_theme_font_size_override("font_size", int(round((fsz(size_value) if grow else size_value) * K)))   # DESIGNED size, not the phone bump
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func label_at(text: String, pos: Vector2, size_value: int = 20, col: Color = Color.WHITE, grow := true) -> Label:
	## `grow=false`: a label whose neighbour sits close enough (an inline number/tag pair, a badge in a
	## corner) that growing it to the phone minimum would run the two together - keeps its designed size
	## on mobile too rather than overlapping (an open issue: still small there, not a size-rule fix).
	var l := text_label(text, size_value, col, grow)
	l.position = pos
	content.add_child(l)
	return l


func button(text: String, call: Callable, width: float = 130.0) -> Button:
	var b := Button.new()
	b.add_theme_font_override("font", UI_FONT)
	b.text = text
	b.custom_minimum_size = Vector2(width, 52.0 * K)
	b.add_theme_stylebox_override("normal", Hud.panel_style())
	b.add_theme_stylebox_override("hover", Hud.panel_style(color()))
	var pressed := Hud.panel_style(Color("00ddf2"))
	pressed.bg_color = Color("147185")
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_color_override("font_disabled_color", Color("a6b2bb"))
	b.add_theme_font_size_override("font_size", int(round(fsz(19) * K)))
	b.pressed.connect(func(): call.call_deferred())
	UiSkin.button(b, skin())
	return b


func nav_button(text: String, pos: Vector2, dims: Vector2, call: Callable, primary := false, grow := true) -> Button:
	if grow:
		dims = tap(dims)                              # phone: grow to >= 44 pt (a no-op on desktop)
	var b := button(text, call, dims.x)
	b.position = pos
	b.custom_minimum_size = dims
	b.size = dims
	b.add_theme_font_size_override("font_size", int(round(fsz(25) * K)))
	UiSkin.button(b, "vex" if _is_main else skin(), primary)
	content.add_child(b)
	return b


func hex_chip(pos: Vector2, dims: Vector2, fill: Color, wedges: Array, picked: bool, tip: String, call: Callable) -> HexChip:
	## A colour-picker chip (0.19.0, Daniele: "the actual hexagon should be in full color... no words,
	## border same color"): a solid hexagon (or, `wedges` non-empty, a FACTION-style split hexagon),
	## border the same colour, no text; the picked chip gets a white ring + a slight scale-up (HexChip).
	## `tip` is the chip's colour name, read out as its tooltip / accessible name for colour-blind players.
	dims = Vector2(maxf(dims.x, _tap_min()), maxf(dims.y, _tap_min()))   # a square tap target, both axes
	var b := HexChip.new()
	b.custom_minimum_size = dims
	b.size = dims
	b.position = pos
	b.fill = fill
	b.wedges = wedges
	b.tooltip_text = tip
	b.pressed.connect(func(): call.call_deferred())
	content.add_child(b)
	b.picked = picked                                 # after add_child: picked's setter needs `size` set
	return b


func neon_panel(pos: Vector2, dims: Vector2, accent: Color, glow: bool, fill: Color) -> Control:
	var p := NeonPanel.new()
	p.position = pos
	p.size = dims
	p.accent = accent
	p.glowing = glow
	p.fill = fill
	return p


func frame(pos: Vector2, dims: Vector2, skin := "Panels/panel-large") -> Control:
	var p := neon_panel(pos, dims, color(), false, Color("030c12ec") if skin != "row" else Color("020a10e8"))
	content.add_child(p)
	return p


func stack_open(pos: Vector2, dims: Vector2) -> Dictionary:
	## A scrollable, phone-safe row stack (TouchScroll, Alpha 18's map-grid pattern): a page whose rows
	## grow to the phone tap/text minimums (rh() / fsz()) can outgrow its fixed frame on mobile before
	## any single row does - safer than hand-tuning every gap to a possibly-wrong hand calculation. Rows
	## are still built with the usual label_at() / nav_button() (position relative to `pos`, i.e. starting
	## near (0, 0)) and moved in with stack_add(); call stack_close() once every row is placed.
	var scroll := TouchScroll.new()
	scroll.position = pos
	scroll.size = dims
	content.add_child(scroll)
	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(inner)
	return {"scroll": scroll, "inner": inner}


func stack_add(stack: Dictionary, node: Control) -> Control:
	content.remove_child(node)
	(stack["inner"] as Control).add_child(node)
	return node


func stack_close(stack: Dictionary, content_h: float) -> void:
	var inner: Control = stack["inner"]
	var w: float = (stack["scroll"] as Control).size.x
	inner.custom_minimum_size = Vector2(w, content_h)
	inner.size = inner.custom_minimum_size


func stack_capture(stack: Dictionary, before: int) -> void:
	## Reparents into the stack every `content` child added since `before` (a content.get_child_count()
	## sampled right before the call(s) that built them) - lets a whole helper (_lobby_row(), a summary
	## card, ...) feed a stack without every one of them taking a parent argument.
	var inner: Control = stack["inner"]
	while content.get_child_count() > before:
		var c := content.get_child(before)
		content.remove_child(c)
		inner.add_child(c)


# --- UI (speed, Daniele's phone test 2026-09-28): the map grid's thumbnails fill in a few per frame, and idle frames warm
# the texture cache (UiKit.tex / warm) - never while a finger or button is down, so a tap is never held up by a load
var _thumb_queue: Array = []                       # [TextureRect, thumbnail path]
var _warm_armed := false


func _speed_step() -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	var n := 0
	while not _thumb_queue.is_empty() and n < 3:
		var job: Array = _thumb_queue.pop_front()
		if is_instance_valid(job[0]):
			Life44.retex(job[0] as TextureRect, UiKit.map_thumb(str(job[1])))   # (life pass cards: their crop again)
			n += 1
	if n > 0:
		return
	if not _warm_armed:                                # once: the pages' common art, then every map thumbnail
		_warm_armed = true
		UiKit.warm_menu(faction)
		var thumbs := []
		for entry in maps.slice(0, 18):                # the grid's first screens (the rest fill in as it opens)
			thumbs.append(MapPool.thumb(str((entry["data"] as Dictionary).get("code", ""))))
		UiKit.warm(thumbs)
	UiKit.warm_step()
# --- end UI (speed) ---


func picture(path: String, pos: Vector2, dims: Vector2) -> TextureRect:
	if not ResourceLoader.exists(path):
		return null
	var p := TextureRect.new()
	p.texture = UiKit.tex(path)
	p.position = pos
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if path.ends_with(".svg") else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(p)
	p.size = dims
	p.set_deferred("size", dims)                      # Alpha 11 gotcha: size set before enter-tree is reset
	return p


func atlas_picture(path: String, region: Rect2, pos: Vector2, dims: Vector2) -> TextureRect:
	var texture: Texture2D = load(path)
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(region.position * Vector2(texture.get_size()), region.size * Vector2(texture.get_size()))
	atlas.filter_clip = true
	var p := TextureRect.new()
	p.texture = atlas
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p.position = pos
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(p)
	p.size = dims
	p.set_deferred("size", dims)
	return p


func portrait(f: String, pos: Vector2, dims: Vector2, neon := Color(0, 0, 0, 0)) -> TextureRect:
	## OOZE HEROES 2026-11-17: the faction's ooze hero (UiKit.hero_path) with its neon line in the seat colour.
	if Rules.FACTIONS.has(f):
		var r := _cutout(f, pos, dims)
		if neon.a > 0.0 and r.get_child_count() > 0:
			(r.get_child(0) as TextureRect).modulate = Color(neon, 1.0)
		content.add_child(r)
		return r
	return atlas_picture("res://assets/art/%s.png" % f, Rect2(0.43, 0.035, 0.54, 0.86), pos, dims)


func neon_icon(icon_name: String, pos: Vector2, dims: Vector2, col: Color) -> void:
	var path := "res://assets/icons/%s.png" % icon_name
	if not ResourceLoader.exists(path):
		return
	for spread in [8.0, 4.0]:
		var glow := atlas_picture(path, Rect2(0, 0, 1, 1), pos - Vector2.ONE * spread / 2.0, dims + Vector2.ONE * spread)
		glow.modulate = Color(col, 0.23)
	var icon := atlas_picture(path, Rect2(0, 0, 1, 1), pos, dims)
	icon.modulate = col


func skill_icon(id: String, pos: Vector2, dims: Vector2, col: Color, parent: Control = null) -> TextureRect:
	## A skill's line icon (assets/ui/skills, ArmyPresets.icon) in a colour, with the neon glow of neon_icon.
	var tex := ArmyPresets.icon(id)
	if tex == null:
		return null
	var host := parent if parent != null else content
	var out: TextureRect
	for spread in [6.0, 0.0]:
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.position = pos - Vector2.ONE * spread / 2.0
		r.modulate = Color(col, 0.25) if spread > 0.0 else col
		host.add_child(r)
		r.size = dims + Vector2.ONE * spread
		r.set_deferred("size", dims + Vector2.ONE * spread)
		out = r
	return out


func loadout_icons(f: String, lo: Dictionary, pos: Vector2, icon: float, gap: float, has_relays := true) -> void:
	## Three small icons - active, map, ultimate - of a loadout (the map skill a no-relay map swaps in, dimmed
	## gold, when the preset's is a relay skill).
	var eff := ArmyPresets.effective(f, lo, has_relays)
	var fc: Color = Rules.FACTIONS[f][1]
	var ids := [eff["active"], eff["map"], eff["ultimate"]]
	for i in range(3):
		var p := pos + Vector2(i * (icon + gap), 0)
		content.add_child(neon_panel(p - Vector2.ONE * 3.0 * K, Vector2.ONE * (icon + 6.0 * K), fc if i < 2 else Color("ffd15c"), false, Color("020a10d8")))
		skill_icon(ids[i], p + Vector2.ONE * icon * 0.1, Vector2.ONE * icon * 0.8, Color("ffd15c") if (i == 1 and eff["swapped"] != "") else fc)


func header(step: int) -> void:
	picture("res://assets/ui/Ooze-Syndicate-Wordmark.svg", P(35, 10), P(172, 64))
	if step > 0:
		picture("res://assets/ui-kit/Navigation/stepper-%d.png" % step, P(565, 20), P(620, 59))
	label_at(Rules.version_label(), P(1480, 34), 16, Color("839da9"))


func map_preview(pos: Vector2, dims: Vector2) -> void:
	var code: String = _selected_map().get("code", "")
	var p := picture(MapPool.thumb(code), pos, dims)
	if p != null:
		p.texture = UiKit.map_thumb(MapPool.thumb(code))   # UI: the map alone, without the baked caption strip
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED     # the whole map, letterboxed, never cropped


# ------------------------------------------------------------------ pages
# ------------------------------------------------------------------ UI: the app shell (Alpha 21 UI pass)
# ------------------------------------------------------------------ changing pages (Daniele 2026-12-28: "it seems the whole page reloads")
## The frame (header, bottom bar, side pipes) stands; only what is between them changes: the old page goes while the new one comes, 0.15 s, no empty
## frame. HOME, ARMIES, PROFILE and GUIDE are kept ready and come back as they are while nothing they show has changed (_page_sig); the rooms of
## HOME and of the pages both stay loaded. The lobby and a match let go of them.
const PAGE_FADE := 0.15
var under: Control                                 # what a page draws under the frame (HOME: the shade at the foot)
var _frame: MenuFrame
var _shell_low := false
var _kept := {}                                    # page id -> the page, off the tree
var _keep_next := ""                               # the page being built is kept under this id
var _now := {}                                     # the page on screen: {id, sig, key, calls}
var _old := {}                                     # the page that goes
var _fade := -1.0
var _rooms := {}                                   # "main" / "pages" / "other" -> MenuRoom
var _room_old: MenuRoom


func frame_i5() -> MenuFrame:
	if not is_instance_valid(_frame):
		_frame = MenuFrame.new()
		add_child(_frame)
	return _frame


func room(which: String) -> void:
	## The room behind the page; another one comes softly over the last.
	if not HudI5.on():
		scene.show_room(which)
		return
	if _warming:
		return
	var id := which if which in ["main", "pages"] else "other"
	if _rooms.is_empty():
		_rooms[id] = scene
	if not _rooms.has(id):
		var r := MenuRoom.new()
		add_child(r)
		move_child(r, scene.get_index() + 1)
		_rooms[id] = r
	var next: MenuRoom = _rooms[id]
	next.show_room(which)
	if next == scene:
		return
	if is_instance_valid(_room_old) and _room_old != next:
		_room_off(_room_old)
	_room_old = scene
	scene = next
	move_child(_room_old, 1)                           # (0 is the dark behind every room)
	move_child(scene, 2)
	scene.modulate.a = 0.0


func _room_off(r: MenuRoom) -> void:
	r.visible = false
	r.set_process(false)
	r.modulate.a = 1.0
	if scene == _rooms.get("other"):                   # the lobby needs the memory: HOME and the pages load their rooms again after it
		for id in ["main", "pages"]:
			if _rooms.has(id):
				_rooms[id].hide_room()
	elif r == _rooms.get("other"):
		r.hide_room()


func _page_sig(id: String) -> String:
	## Everything the kept page `id` shows. The same words = the same page.
	var vp := get_viewport().get_visible_rect().size
	var s := [vp, UiKit.safe_insets(vp), _pt_factor(), faction, Net.in_room(), Net.rejoin, Juice.reduced(), Progression.wallet, Progression.xp]
	match id:
		"home": s.append_array([map_path, mode, ai_level, colour, rival_picks, _online_open, _install_guide_open, _install_available(), Progression.claimable(),
				Progression.challenges, _hub_faction()])
		"armies": s.append_array([_army, _army_tab, _skill_tip, _skills_slot, ArmyPresets.picks, Progression.unlocks, Progression.unlock_all])
		"profile": s.append_array([Progression.factions, Progression.unlocks, Progression.unlock_all, _account().player_name, _fav_army()])
		"guide": s.append_array([_guide_tab, _pg, map_path])
	return str(s)


func _keep(id: String) -> bool:
	## True: page `id` was ready and is on the screen again. False: build it now (it is kept when you leave it).
	if not HudI5.on():
		return false
	_keep_next = id
	if _now.get("id", "") == id:                       # (a redraw of the page you are on is always built)
		return false
	if _fade >= 0.0:
		_page_step(1.0)
	var d: Dictionary = _kept.get(id, {})
	if d.is_empty():
		return false
	PlayPick.drop(self)
	_kept.erase(id)
	if d["sig"] != _page_sig(id):
		_free_page(d)
		return false
	_put_by()
	_keep_next = ""
	content = d["content"]
	under = d["under"]
	for k in d["vars"]:
		set(k, d["vars"][k])
	add_child(under)
	move_child(under, frame_i5().get_index())
	add_child(content)
	content.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_now = d
	room("main" if id == "home" else "pages")
	_fit()
	_frame.begin()
	for c in d["calls"]:
		c.call()
	Juice.page_cleared()
	_page_in.call_deferred()
	return true


func _warm_step(dt: float) -> void:
	## HOME stands and nobody touches it: the pages' room and then the pages themselves are made ready, one at a time, so the first visit is quick too.
	if is_instance_valid(_play_pick) or _page != "home" or _now.get("id", "") != "home" or _fade >= 0.0 or Net.in_room() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_warm_t = 0.8
		return
	_warm_t -= dt
	if _warm_t > 0.0:
		return
	_warm_t = 0.5
	if not _rooms.has("pages") or _rooms["pages"].kind != "pages":
		if not _rooms.has("pages"):
			_rooms["pages"] = MenuRoom.new()
			add_child(_rooms["pages"])
		var r: MenuRoom = _rooms["pages"]
		move_child(r, 1)                               # (drawn once, under HOME's room)
		r.show_room("pages")
		await get_tree().process_frame
		await get_tree().process_frame
		if scene != r and _room_old != r:
			_room_off(r)
		return
	for it in [["armies", func(): show_armies(faction, show_main)], ["profile", show_profile], ["guide", show_help]]:
		if _kept.has(it[0]) and _kept[it[0]]["sig"] == _page_sig(it[0]) or _warmed.has(it[0]):
			continue
		_warmed[it[0]] = true                          # (once each: what changes later is built when it is opened)
		_warm_page(it[0], it[1])
		return
	_warm_done = true


var _play_pick = null                              # PLAY's selector, open over the page (PlayPick)
var _bar_sel := "home"
var _sound_seen := false
var _sound_t := 0.0
var _warming := false
var _warm_done := false
var _warmed := {}
var _warm_t := 0.8


func _warm_page(id: String, build: Callable) -> void:
	## Page `id` built beside the one on screen, drawn once (almost clear) so its pictures and letters are ready, then kept off the tree.
	var had := {}
	for k in WARM_VARS + PAGE_VARS:
		had[k] = get(k)
	var real := _frame
	_warming = true
	_frame = MenuFrame.new()
	add_child(_frame)
	content = null
	under = null
	_now = {}
	build.call()
	var d := {"id": id, "sig": _page_sig(id), "key": "", "calls": _frame.calls, "parts": _frame.asked, "content": content, "under": under, "vars": {}}
	for k in PAGE_VARS:
		d["vars"][k] = get(k)
	var spare := _frame
	for k in WARM_VARS + PAGE_VARS:
		set(k, had[k])
	_frame = real
	_warming = false
	_keep_next = ""
	for n in [d["content"], d["under"], spare]:
		n.modulate.a = 0.004
		n.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		move_child(n, _frame.get_index())
	await get_tree().process_frame
	await get_tree().process_frame
	spare.queue_free()
	for n in [d["content"], d["under"]]:
		if n.get_parent() == self:
			remove_child(n)
		n.modulate.a = 1.0
	if _kept.has(id) or _now.get("id", "") == id:      # (opened meanwhile)
		_free_page(d)
	else:
		_kept[id] = d


const PAGE_VARS := ["_shell", "_stage", "_built_pt", "_built_w", "_is_main", "_page", "_tele_page", "shell_f", "shell_back", "shell_slim"]
const WARM_VARS := ["_bar_sel", "content", "under", "_now", "_last_show", "_prev_show", "_army", "_army_back", "_picked", "top_bar", "nav_bar", "_keep_next"]


func _put_by() -> void:
	## The page on screen makes room for the next: it stays to be seen until that one has come.
	if _fade >= 0.0:
		_page_step(1.0)
	if not _old.is_empty():                            # (built twice in one frame)
		_free_page({"content": content, "under": under})
		content = null
		return
	if is_instance_valid(content):
		_now["content"] = content
		_now["under"] = under
		_now["vars"] = {}
		for k in PAGE_VARS:
			_now["vars"][k] = get(k)
		content.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		_old = _now
		_now = {}
		content = null


func _page_in() -> void:
	## The new page stands: start its entrance, or just show it when it is the same page drawn anew.
	if not is_instance_valid(content):
		return
	var key := "%s|%s|%s|%s|%s" % [_last_show.get_method() if _last_show.is_valid() else "", _page, _tele_page, _guide_tab if _page == "guide" else "", _army_tab if _page == "armies" else ""]
	if _keep_next != "":
		_now = {"id": _keep_next, "sig": _page_sig(_keep_next)}
	_keep_next = ""
	_now["key"] = key
	_now["calls"] = _frame.calls
	_frame.enter(_old.get("parts", {}))
	_now["parts"] = _frame.asked
	if _old.is_empty() or _old.get("key", "") == key or Juice.reduced():
		_page_step(1.0)
		return
	Juice.pages += 1
	_fade = 0.0
	_page_step(0.034)


func _page_step(dt: float) -> void:
	## Both pages together never show less than one whole page.
	_fade = maxf(_fade, 0.0) + dt / PAGE_FADE
	var x := clampf(_fade, 0.0, 1.0)
	var a := smoothstep(0.0, 0.7, x)
	if is_instance_valid(content):
		content.modulate.a = a
		under.modulate.a = a
	if not _old.is_empty():
		_old["content"].modulate.a = 1.0 - smoothstep(0.3, 1.0, x)
		_old["under"].modulate.a = _old["content"].modulate.a
	if is_instance_valid(_frame):
		_frame.step(x)
	scene.modulate.a = x if is_instance_valid(_room_old) else 1.0
	if x < 1.0:
		return
	_fade = -1.0
	if is_instance_valid(_room_old):
		_room_off(_room_old)
	_room_old = null
	var d := _old
	_old = {}
	if d.is_empty():
		return
	var id := str(d.get("id", ""))
	if id == "" or id == _now.get("id", "") or d.get("sig", "") != _page_sig(id):
		_free_page(d)
		return
	for n in [d["content"], d["under"]]:
		remove_child(n)
		n.modulate.a = 1.0
	if _kept.has(id):
		_free_page(_kept[id])
	_kept[id] = d


func _free_page(d: Dictionary) -> void:
	for k in ["content", "under"]:
		var n = d.get(k)
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.queue_free()


func shell_open(crumb: String, tab: String, back := Callable(), f := "") -> Rect2:
	## Clears to a shell page (Alpha 21 UI pass): the faction's environment behind it, TopBar (breadcrumb,
	## balances, level -> PROFILE, gear -> OPTIONS, "?" -> HELP) and NavBar (HOME / PLAY / ARMIES / CAMPAIGN,
	## `tab` lit). A subflow (`back` given: faction, battlefield, setup, lobby...) on a phone is SLIM - BACK and the
	## breadcrumb only, no tab bar (SCREEN-SYSTEM.md "Mobile layout"); on desktop it keeps the full shell and its
	## title row carries the BACK link (page_title). Returns the free area in canvas units (full screen width).
	clear_page("shell")
	_page = tab
	_tele_page = crumb.get_slice("/", crumb.get_slice_count("/") - 1).strip_edges().to_lower()   # PROGRESSION: "OOZE / FACTION" -> "faction"
	shell_f = f if f != "" else faction
	shell_back = back
	shell_slim = mobile and back.is_valid()
	room("pages")
	if HudI5.on():                                     # TEST (--hud-i5): header and bottom bar in the painted parts
		var ps := PageI5.open(self, MenuBits.stage(self, content, content.size))
		ps.o.y = maxf((ps.need() - 132.0) / 2.0 - 13.0, 0.0) * ps.u      # (a small phone: its keys take touches on 44 pt, all of it on the screen)
		if _shell_low:                                 # (the PROFILE family: its header and pipes where OVERVIEW has them)
			ps.row(2)
			ps.sides()
			ps.row(0)
		ps.top(hdr44_title if hdr44_title != "" else _tele_page.to_upper(), hdr44_sub, back, "BACK")
		if shell_bar:
			ps.bar(tab)
		hdr44_title = ""
		hdr44_sub = ""
		return Rect2(0, 156.0 * ps.u, content.size.x, content.size.y - (156.0 + 214.0) * ps.u)
	top_bar = TopBar.make(self, crumb, shell_f, shell_slim)
	hdr44_title = ""                                   # (menu44: a page sets its header title right before shell_open)
	hdr44_sub = ""
	# (the bar's BACK / ? / gear / level block call bar_back / show_help / show_options / show_profile themselves - 0.22.1)
	content.add_child(top_bar)
	var y0 := top_bar.bar_height()
	var y1 := content.size.y
	if not shell_slim:
		nav_bar = NavBar.make(self, tab, shell_f)
		pass                                           # (its tabs call _on_tab themselves - 0.22.1)
		content.add_child(nav_bar)
		y1 = nav_bar.position.y
	return Rect2(0, y0, content.size.x, y1 - y0)


func bare_open(crumb: String, tab: String, back := Callable()) -> void:
	## A page without the header and the tab bar (HOME, the lobby): it draws its own over its room.
	clear_page("shell")
	_page = tab
	_tele_page = crumb.get_slice("/", crumb.get_slice_count("/") - 1).strip_edges().to_lower()
	shell_f = faction
	shell_back = back
	shell_slim = false
	hdr44_title = ""
	hdr44_sub = ""


func bar_back() -> void:
	## The slim top bar's BACK: the page's own way back (shell_open's `back`).
	if shell_back.is_valid():
		shell_back.call()


func shell_x() -> float:
	## The shell pages' side margin.
	return maxf(26.0, content.size.x * 0.024)


func page_title(area: Rect2, kicker: String, headline: String, size := 34.0) -> float:
	## The page's kicker + headline at the top of `area`, and BACK at the right when the page has one and the bar
	## doesn't; returns the y under the title (canvas units).
	var x := shell_x()
	if UiKit.compact(self):                            # iOS (Safari's 320-340 pt): kicker and headline share one row when
		var hs := size * 0.8                           # they fit beside the title row's own buttons
		var kw := UiKit.text_w(self, kicker.to_upper(), 12, true) + kicker.length() * 3.0
		var hw := UiKit.text_w(self, headline.to_upper(), hs, true)
		if kw + 18.0 + hw <= content.size.x * 0.62 - x:
			var ty := area.position.y + 10.0
			var hl := UiKit.label(self, headline.to_upper(), hs, UiKit.INK, true)
			var kl := UiKit.label(self, kicker.to_upper(), 12, UiKit.COPPER, true, 3)
			var rowh := UiKit.line_h(self, hs, true)      # (font measures: a label off the tree reports its default size)
			UiKit.band(self, Rect2(x - 14.0, ty - 6.0, kw + 18.0 + hw + 32.0, rowh + 12.0))
			_shell_add(kl, Vector2(x, ty + (rowh - UiKit.line_h(self, 12, true)) / 2.0 + 2.0))
			_shell_add(hl, Vector2(x + kw + 18.0, ty))
			if shell_back.is_valid() and not shell_slim:
				UiKit.back_link(self, content.size.x - x, ty, shell_back)
			return ty + rowh + 10.0
	var y := UiKit.title(self, x, area.position.y + (10.0 if shell_slim else 18.0), kicker, headline, shell_f,
			size * (0.8 if shell_slim or UiKit.compact(self) else 1.0))
	if shell_back.is_valid() and not shell_slim:
		UiKit.back_link(self, content.size.x - x, area.position.y + 20.0, shell_back)
	return y + 14.0


func shell_raise() -> void:
	## Keeps the bars over anything a page drew after shell_open().
	if is_instance_valid(top_bar):
		content.move_child(top_bar, -1)
	if is_instance_valid(nav_bar) and nav_bar.get_parent() == content:
		content.move_child(nav_bar, -1)                # (ARMIES SPLIT) the tab bar is never under a page's controls
	if is_instance_valid(nav_bar):
		content.move_child(nav_bar, -1)
	if HudI5.on():
		MenuBits.tap44(self)


func _on_tab(id: String) -> void:
	# LOBBY FIXES (0.31.21, Daniele 12-23: "in lobbies when you click army if then you click skill you automatically leave the
	# room and then you have to reconnect"): the nav bar shows on every page, the room's too. Its HOME and ARMIES led out of
	# the room's pages, ARMIES with no way back to the lobby, and HOME showed RECONNECT <code> (the rejoin details are kept
	# from the join on) - the room looked gone, and its RECONNECT really dropped and re-joined. In a room the lobby is home:
	# HOME returns to it (show_main), ARMIES opens as the lobby's subflow (SAVE · LOBBY). Only LEAVE ROOM leaves.
	if Net.in_room() and id in ["home", "play"]:
		show_lobby()
		return
	match id:
		"home":
			show_main()
		"play":                                        # (no PLAY tab since the UX pass; kept for old callers)
			show_setup()
		"armies":
			show_armies(faction, show_main)
		"campaign":                                    # UI (Daniele, 0.22.0): the tab opens every campaign first; the
			show_chapters()                            # city map opens once you pick one (show_campaign)
		"profile":                                     # UI (0.22.x): PROFILE is a tab of its own now, not a meta page
			show_profile()
		"guide":                                       # 2026-11-05: the quick guide (HELP) is a tab
			show_help()


func _shell_add(c: Control, pos: Vector2) -> Control:
	return UiKit.add(self, c, pos)


func _redraw() -> void:
	## Rebuild the page on screen (a pick inside a page or a sheet keeps you where you are).
	if _last_show.is_valid():
		_last_show.call()


func _load_last_setup() -> void:
	var d := UiKit.last_setup()
	if d.is_empty():
		return
	var mp := str(d.get("map", ""))
	if maps.any(func(x): return x["path"] == mp):
		map_path = mp
	var md := str(d.get("mode", mode))
	if md in _modes_of(_selected_map()):
		mode = md
	var lv := str(d.get("ai", ai_level))
	if Rules.AI_LEVELS.has(lv):
		ai_level = lv
	var cl := str(d.get("colour", colour))
	if COLOUR_NAMES.has(cl):
		colour = cl
	var rv = d.get("rivals", {})
	if rv is Dictionary:
		rival_picks = (rv as Dictionary).duplicate()


func _save_last_setup() -> void:
	UiKit.save_last_setup({"map": map_path, "mode": mode, "ai": ai_level, "colour": colour, "colour_v": UiKit.COLOUR_DEFAULT_V,
			"rivals": rival_picks.duplicate()})
	var recent := UiKit.map_list("recent")
	recent.erase(map_path)
	recent.push_front(map_path)
	UiKit.save_map_list("recent", recent.slice(0, 8))


func _setup_summary() -> Array:
	## PLAY LAST SETUP's two lines: "1 V 1  ·  KNOT" and "VS STANDARD AI  ·  VEX".
	var modes := _modes_of(_selected_map())
	if not mode in modes:                              # the map's own modes (a saved or default mode it lacks)
		mode = str(modes[0])
	var md := mode
	var mname := str(_selected_map().get("name", "")).replace("*", "").to_upper()
	var n := _enemy_seats().size()
	var foes := ("VS %s AI" % ai_level.to_upper()) if n <= 1 else ("%d AI  ·  %s" % [n, ai_level.to_upper()])
	return ["%s  ·  %s" % [MODE_NAMES.get(md, md), mname], "%s  ·  %s" % [foes, UiKit.NAMES[faction]]]


func _pick(page: Callable) -> void:
	## Open a picker from MATCH SETUP: remember the setup, so the picker's BACK cancels and CHOOSE / SAVE keeps.
	_draft = {"faction": faction, "map": map_path, "mode": mode, "ai": ai_level, "colour": colour, "rivals": rival_picks.duplicate(),
			"last_stand": Rules.last_stand, "abilities": Rules.abilities_on, "hidden": Rules.hide_enemy_counts,
			"filter_mode": map_filter_mode, "filter_type": map_filter_type, "setting": UiKit.setting_choice()}
	page.call()


func _open_maps() -> void:
	## MATCH SETUP's map -> the MAP PICKER, filtered to the chosen mode (board 04).
	_rules_from = ""
	_pick(func():
		map_filter_mode = "all" if Net.in_room() else mode
		_map_list = ""
		_map_scroll = 0
		_map_page = -1
		show_maps())


func _cancel_pick() -> void:
	## A picker's BACK: the setup as it was, then MATCH SETUP (or the room).
	if not _draft.is_empty():
		faction = str(_draft["faction"])
		main.SEAT_FACTIONS[main.HUMAN] = faction
		map_path = str(_draft["map"])
		mode = str(_draft["mode"])
		ai_level = str(_draft["ai"])
		colour = str(_draft["colour"])
		rival_picks = (_draft["rivals"] as Dictionary).duplicate()
		map_filter_mode = str(_draft["filter_mode"])
		map_filter_type = str(_draft["filter_type"])
		if _draft.has("setting") and str(_draft["setting"]) != UiKit.setting_choice():
			UiKit.save_setting_choice(str(_draft["setting"]))
		if Rules.last_stand != bool(_draft["last_stand"]) or Rules.abilities_on != bool(_draft["abilities"]) \
				or Rules.hide_enemy_counts != bool(_draft["hidden"]):
			Rules.last_stand = bool(_draft["last_stand"])
			Rules.abilities_on = bool(_draft["abilities"])
			Rules.hide_enemy_counts = bool(_draft["hidden"])
			main.keep_own_settings()
	_draft = {}
	_bg_sheet = false
	_back_to_setup()


func _back_to_setup() -> void:
	_draft = {}
	_bg_sheet = false
	_lobby_sheet = ""
	if Net.in_room():
		show_lobby()
	else:
		show_setup()




func show_main() -> void:
	## HOME = the launch pad (Alpha 24 step 3, UX board 02a, Daniele 2026-11-04): the headline and CHALLENGES at the top, a
	## row of tiles at the foot - ONLINE (HOST ROOM straight into a room; JOIN WITH CODE: the code sheet over HOME), CAMPAIGN
	## (the next mission, CONTINUE), TRAINING / HOW TO PLAY, and PLAY LAST SETUP (its summary, CHANGE -> MATCH SETUP, PLAY =
	## DEPLOY with the last setup: one tap to a match). The PLAY hub page is gone.
	if Net.in_room():                                  # LOBBY FIXES (0.31.21): in a room HOME is the lobby (_on_tab); every
		show_lobby()                                   # way back to HOME (a picker's or ARMIES' BACK) lands there too
		return
	if _last_show != show_main:                 # HOME just opened (a rebuild of HOME keeps its words): the next pair
		_home_words = _next_words(_home_words)
	_last_show = show_main                  # a resize that changes the phone sizing rebuilds it (_fit)
	if _join_open:                                     # 45B: JOIN is a page of its own (the code field's page "online")
		_code_box = null
		_join_sheet()
		return
	_code_box = null
	if _keep("home"):
		return
	bare_open("OOZE / HOME", "home")
	_is_main = true
	room("main")
	HomePage.draw(self)
	if _install_guide_open:
		_install_guide_panel()


## HOME's rotating words (Daniele 2026-11-15, designer 9): [tagline, title line 1, title line 2], one pair each time HOME opens.
const HOME_WORDS := [
	["DISAPPOINT THE OVERSEER ONCE.", "HIT QUOTA.", "OR BECOME IT."],
	["THE OVERSEER LOVES A GOOD WAR.", "MORE GOO.", "FEWER COWORKERS."],
	["PRODUCTIVITY IS MANDATORY.", "OUTPRODUCE.", "OUTOOZE."],
	["GROWTH AT ANY COST. MOSTLY THEIRS.", "SEIZE SUPPLY.", "PLEASE THE BOSS."]]
var _home_words := -1
var _online_open := false                          # HOME: the ONLINE key's plate (HOST / JOIN) is open


func _next_words(prev: int) -> int:
	var n := randi() % HOME_WORDS.size()
	if n == prev:
		n = (n + 1) % HOME_WORDS.size()
	return n


var hdr44_title := ""                              # menu44: the header's page title (BUILD-HANDOFF rule 5; HOME: "" = the logo)
var hdr44_sub := ""                                # menu44: its teal sub-line
var _stage: Kit45.Stage                            # the open page's remake canvas (Kit45), null on older pages
# ui-home-0307: the tabbed pages (GUIDE, SETTINGS, the PROFILE family): no title row (the tabs name the page), SUB-TABs 34 -> 45 pt
# at y 46 under the 42 pt header, the content from y 96, the foot row of keys 33 -> 45 pt at y 279 over the 50 pt nav (y 325)
const TAB_Y := 46.0
const TAB_H := 45.0
const BOT_Y := 279.0
const BOT_H := 45.0
const ROW_W := 372.0                               # SETTINGS: a row's width inside its cabinet
const ROW_STEP := 49.0                             # SETTINGS: 45 pt keys + 4




func _join_sheet() -> void:
	## JOIN = the remake (45B sizes.json JOIN, a page of its own): ONLINE, the cabinet with JOIN A ROOM, the four letter
	## boxes (CHAT-FIELD, the next one FOCUS), the error / status line, BACK and JOIN ROOM. Web: the native code field
	## (OozeRoom.placeCode, phone keyboards) sits on the boxes' row (_code_box); the boxes show what was typed.
	if HudI5.on():
		PagesI5.join(self)
		return
	var st := _page44("OOZE / JOIN", "home", "ONLINE", "JOIN WITH A CODE", _close_join, faction)
	_page = "online"
	var web := OS.has_feature("web")
	## menu44 12: one panel (360 pt, centred): JOIN A ROOM, the line (status / error), four 64 pt letter fields (the next one
	## FOCUSED), BACK and the gold JOIN ROOM. Web: the native code field (OozeRoom.placeCode) sits on the fields' row.
	var x0 := (st.W - 360.0) / 2.0
	_panel44(st, x0, 70, 360, 236)
	## LIFE PASS Part 2 (LIFE-12): your army's avatar beside JOIN A ROOM, Dr. Vesk's line over the keys.
	Life44.avatar(st, faction, x0 + 16.0, 80, 40)
	_t44(st, x0 + 66.0, 84, 280, "JOIN A ROOM", 17.0, Kit45.INK44, true)
	var err := _code_error if _code_error != "" else Net.status
	_t44(st, x0 + 66.0, 106, 280, err if err != "" else "Enter the four-letter room code.", 13.0, UiKit.STAR if err != "" else Color(Kit45.MUTED44, 0.8))
	var code := _code_value.to_upper()
	for k in range(4):
		var x := x0 + 40.0 + 72.0 * k
		st.piece("FIELD44", x, 134, 64, 64, "FOCUSED" if k == mini(code.length(), 3) else "NORMAL")
		_t44(st, x + 32.0, 167, 60, code.substr(k, 1) if k < code.length() else "", 26.0, Kit45.INK44, true, 1, true)
	var box := LineEdit.new()                          # the frame the HTML field sits on (never typed into)
	box.editable = false
	box.focus_mode = Control.FOCUS_NONE
	for sn in ["normal", "read_only", "focus"]:
		box.add_theme_stylebox_override(sn, StyleBoxEmpty.new())
	var br := st.R(x0 + 40.0, 134, 280, 64)
	box.position = br.position
	box.size = br.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st.add_child(box)
	_code_box = box
	Life44.vesk(self, st, x0 + 20.0, 209, 320, "join")
	st.key("KEY44", x0 + 16.0, 252, 110, 44, "BACK", _close_join)
	var jb := st.key("GOLD44", x0 + 360.0 - 16.0 - 168.0, 252, 168, 44, "JOIN ROOM", _join_from_field, true, not web)
	jb.size_pt = 16.0
	if not web:
		jb.tooltip_text = "Online rooms run in the browser build"
	if web:
		_place_code_field.call_deferred()
	shell_raise()


func _close_join() -> void:
	_join_open = false
	_code_error = ""
	Net.status = ""
	show_main()


func show_play() -> void:
	## UX pass (Alpha 24 step 3): the PLAY hub page is gone - HOME plays; old ways in land on MATCH SETUP.
	show_setup()


func show_help() -> void:
	_last_show = show_help
	## GUIDE = menu44 06 (Daniele "Yes, lock and build" 2026-12-03): BASICS / FACTIONS / SKILLS / MAPS tabs (44 pt, full width),
	## one panel: the picture at the left, the page's title (teal) and four numbered steps at the right; the pager centred in
	## the bottom row; TRAINING · SOON (disabled while the tutorial is remade) or ARMIES at the right.
	if HudI5.on():
		if _keep("guide"):
			return
		PagesI5.guide(self)
		_page = "guide"
		return
	var st := _page44("OOZE / GUIDE", "guide", "GUIDE", "HOW TO PLAY", Callable(), faction)
	_page = "guide"
	var R := st.W - 22.0
	var tabs := [["basics", "BASICS"], ["factions", "FACTIONS"], ["skills", "SKILLS"], ["maps", "MAPS"]]
	_tabs44(st, tabs, _guide_tab, func(id: String):
		_guide_tab = id
		show_help())
	var by := st.H - 110.0
	_panel44(st, 22, 114, R - 22.0, by - 6.0 - 114.0)
	var pages: Array = GUIDE.get(_guide_tab, GUIDE["basics"])
	var p := _pager44(st, "guide:" + _guide_tab, pages.size(), show_help, (st.W - 132.0) / 2.0, by)
	var ph := by - 6.0 - 122.0 - 8.0
	match _guide_tab:
		"factions", "skills":
			UiKit.hero(self, faction, st.P(94, 122), Vector2(130, ph) * st.u, false)
		_:                                             # life pass Part 2 (LIFE-06): the map shot as a rounded picture with its ring
			Life44.inset(st, UiKit.map_thumb(MapPool.thumb(str(_selected_map().get("code", "")))), 30, 122, 258, ph, 4.5)
			Life44.ring(st, st.R(30, 122, 258, ph), st.u)
			if _guide_tab == "basics" and p == 0:          # TAKE CONTROL: a send drawn across the board in your faction's colour
				var ln := Line2D.new()
				ln.points = PackedVector2Array([st.P(30 + 258 * 0.27, 122 + ph * 0.70), st.P(30 + 258 * 0.65, 122 + ph * 0.39)])
				ln.width = 2.5 * st.u
				ln.default_color = UiKit.accent(faction)
				ln.begin_cap_mode = Line2D.LINE_CAP_ROUND
				ln.end_cap_mode = Line2D.LINE_CAP_ROUND
				st.add_child(ln)
	var pg: Array = pages[p]
	_t44(st, 302, 125.5, R - 314.0, str(pg[0]), 14.0, Kit45.TEAL44, true)
	var lines: Array = pg[1]
	var step := minf(26.0, (by - 6.0 - 148.0) / maxf(1.0, lines.size()))
	for k in range(lines.size()):                      # life pass: each step's number in a glowing dot of your faction's colour
		Life44.glow_dot(st, 312, 156.5 + step * k, 7.0, UiKit.accent(faction))
		_t44(st, 312, 156.5 + step * k, 14, str(k + 1), 11.0, Color8(14, 16, 18), true, 1, true)
		_t44(st, 328, 149.5 + step * k, R - 340.0, str(lines[k]), 14.0, Kit45.INK44)
	if _guide_tab in ["factions", "skills"]:
		st.key("KEY44", R - 160.0, by, 160, 44, "ARMIES", func(): show_armies()).size_pt = 14.0
	else:
		var tb := st.key("KEY44", R - 160.0, by, 160, 44, "TRAINING" if TutorialDirector.ENABLED else "TRAINING · SOON", show_tutorial, false,
				not TutorialDirector.ENABLED)               # Daniele 2026-11-15: the tutorial is being remade
		tb.size_pt = 13.0
	shell_raise()


func _tabs44(st: Kit45.Stage, tabs: Array, sel: String, pick: Callable, y := 62.0) -> void:
	## menu44 tabs: 44 pt keys across the full width (L 22 .. W - 22, 8 pt apart), the open one SELECTED (seat glow + lamp).
	var n := tabs.size()
	var w := (st.W - 44.0 - 8.0 * (n - 1)) / n
	for i in range(n):
		var id: String = tabs[i][0]
		var b := st.key("KEY44", 22.0 + i * (w + 8.0), y, w, 44, str(tabs[i][1]), func(): pick.call(id), id == sel)
		b.size_pt = 14.0


func _pager44(st: Kit45.Stage, page: String, n_pages: int, redraw: Callable, x: float, y: float, more := Callable()) -> int:
	## < p / n > : two 44 pt keys, the count between (132 pt); returns the page index to show. `more`: > on the last page asks
	## for more (history).
	var p := clampi(int(_pg.get(page, 0)), 0, maxi(0, n_pages - 1))
	_pg[page] = p
	var kk := _k44(st)                                 # (bigger keys grow up and out, the count stays)
	y -= kk - 44.0
	x -= kk - 44.0
	st.key("KEY44", x, y, kk, kk, "<", func():
		_pg[page] = p - 1
		redraw.call(), false, p <= 0)
	_t44(st, x + kk + 22.0, y + kk / 2.0, 44, "%d / %d" % [p + 1, maxi(1, n_pages)], 14.0, Kit45.INK44, true, 1, true)
	var last := p >= n_pages - 1
	st.key("KEY44", x + kk + 44.0, y, kk, kk, ">", func():
		if last and more.is_valid():
			more.call()
		else:
			_pg[page] = p + 1
			redraw.call(), false, last and not more.is_valid())
	return p


func show_settings() -> void:
	## SETTINGS (the header's gear): the same list as PAUSE > SETTINGS (SettingsRows), every value a 44 pt key, applied and saved at once.
	_last_show = show_settings
	_meta_open("settings", show_main)
	if HudI5.on():
		PagesI5.settings(self)
		return
	var st := _page44("OOZE / SETTINGS", "home", "SETTINGS", "APPLY AT ONCE", func(): _meta_back("settings", show_main), faction)
	_page = "settings"
	var R := st.W - 22.0
	var y0 := 66.0
	_panel44(st, 22, y0, R - 22.0, st.H - 62.0 - y0)
	st.piece("DIVIDER-V44", 406, y0 + 10.0, 1, st.H - 72.0 - y0 - 10.0)
	var rows := SettingsRows.rows()
	var L := [34.0, y0 + 10.0]
	var RC := [418.0, y0 + 10.0]
	var ty: float = L[1]                               # (rows 54.5 pt apart: 44 pt touches on a short phone too, tap44)
	_opt44(st, L, "Sound", rows["sound"]["opts"])
	L[1] += 2.5
	st.key("KEY44", 310, ty, 74, 44, "TEST", rows["test"]["act"], false, not Sfx.sound_on()).size_pt = 13.0
	_set_steps(st, L, "Volume", rows["volume"], not Sfx.sound_on())
	L[1] += 2.5
	_opt44(st, L, "Music", rows["music"]["opts"])
	L[1] += 2.5
	_set_steps(st, L, "Match music", rows["match_music"], not Music.music_on())
	_opt44(st, RC, "Graphics", rows["graphics"]["opts"])
	RC[1] += 2.5
	_opt44(st, RC, "Frame rate", rows["fps"]["opts"], PerfProfile.level() == "low")
	RC[1] += 2.5
	_opt44(st, RC, "Detail", rows["detail"]["opts"])
	RC[1] += 2.5
	if rows.has("fullscreen"):
		_opt44(st, RC, "Screen", [["FULLSCREEN", false, rows["fullscreen"]["act"]]], false, false)
	_t44(st, 418, st.H - 84.0, R - 430.0, "Graphics now: %s · Frame rate: %s" % [rows["graphics"]["now"], rows["fps"]["now"]], 12.5, Kit45.INK44_OFF)
	shell_raise()
	MenuBits.tap44(self)


func _set_steps(st: Kit45.Stage, at: Array, label: String, row: Dictionary, off: bool) -> void:
	var i := SettingsRows.picked(row)
	var o: Array = row["opts"]
	_step44(st, at, label, row["now"], i > 0, i < o.size() - 1, func(): o[i - 1][2].call(), func(): o[i + 1][2].call(), off)


static var _opt_tab := "display"                   # SETTINGS: the open tab (kept while the game runs)
static var _opt_arg_read := false
const OPT_TABS := [["display", "GAME"], ["audio", "AUDIO"], ["privacy", "PRIVACY"], ["debug", "TESTING"]]   # 45B: tabs, never a scroll
# (Last Stand, enemy counts) live in SETUP, not here; the test tools sit apart in TESTING (id "debug"); PROGRESSION:
# PRIVACY (Alpha 21) between them


func show_options() -> void:
	_last_show = show_options                  # a resize that changes the phone sizing rebuilds it (_fit)
	## SETTINGS = menu44 05 (Daniele "Yes, lock and build" 2026-12-03): GAME / AUDIO / PRIVACY / TESTING tabs (44 pt), one panel
	## with two columns of rows (the label, then 74 x 44 option keys, the picked one SELECTED; steppers - value +), notes under
	## the right column, the version line at the foot. DONE is gone: every switch applies at once, the nav bar leaves.
	if not _opt_arg_read:                              # UI: screenshots open a tab (--options-tab=audio)
		_opt_arg_read = true
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--options-tab="):
				_opt_tab = arg.substr(14)
	_meta_open("options", show_main)
	var back := func(): _meta_back("options", show_main)
	var st := _page44("OOZE / SETTINGS", "home", "SETTINGS", "APPLY AT ONCE", back, faction)
	_page = "options"
	if not OPT_TABS.any(func(t): return t[0] == _opt_tab):
		_opt_tab = "display"
	_tabs44(st, OPT_TABS, _opt_tab, func(id: String):
		_opt_tab = id
		show_options())
	var R := st.W - 22.0
	_panel44(st, 22, 114, R - 22.0, st.H - 66.0 - 114.0)
	st.piece("DIVIDER-V44", 22 + 384, 124, 1, st.H - 75.0 - 124.0)
	var L := [34.0, 124.0]                            # [x, y] of the left column's first row (rows 52 pt apart)
	var RC := [418.0, 124.0]
	var notes: Array = []                             # under the right column (Rajdhani 12, dim)
	_audio_readout = null
	match _opt_tab:
		"audio":
			_opt44(st, L, "Sound", [["ON", Sfx.sound_on(), func(): Sfx.set_on(true)], ["OFF", not Sfx.sound_on(), func(): Sfx.set_on(false)]])
			_vol44(st, L, "Volume", Rules.SOUND_VOLUME_STEPS, Sfx.volume(), Sfx.volume_label(Sfx.volume()), func(v): Sfx.set_volume(v), not Sfx.sound_on())
			_opt44(st, L, "Test", [["TEST SOUND", false, func(): AudioDiag.run_test(_audio_refresh)]], false, false)
			var ro := AudioDiag.readout()
			if ro != "":
				_audio_readout = Label.new()                 # (AudioDiag refreshes it after a TEST SOUND)
				_audio_readout.text = ro
				_audio_readout.visible = false
				st.add_child(_audio_readout)
				notes.append(ro)
			_opt44(st, RC, "Music", [["ON", Music.music_on(), func(): Music.set_on(true)], ["OFF", not Music.music_on(), func(): Music.set_on(false)]])
			_vol44(st, RC, "Menus", Rules.MUSIC_VOLUME_STEPS, Music.volume("menu"), Music.volume_label(Music.volume("menu"), "menu"),
					func(v): Music.set_volume(v, "menu"), not Music.music_on())
			_vol44(st, RC, "Match", Rules.MUSIC_VOLUME_STEPS, Music.volume("match"), Music.volume_label(Music.volume("match"), "match"),
					func(v): Music.set_volume(v, "match"), not Music.music_on())
			if notes.is_empty():
				notes.append(Rules.MUSIC_CREDIT)
		"privacy":
			_t44(st, L[0], L[1], 360, "SHARE PLAY & CRASH DATA", 11.0, Kit45.TEAL44, true)
			st.txt("Gameplay and performance numbers and crash reports, tied only to your game account id. OFF: nothing leaves this device.",
					L[0], L[1] + 16.0, 360, 50, 13.0, Kit45.INK44_OFF, false, 0, 3)
			L[1] += 72.0
			_opt44(st, L, "Sharing", [["ON", Telemetry.sharing(), func(): _set_share(true)], ["OFF", not Telemetry.sharing(), func(): _set_share(false)]])
			_t44(st, RC[0], RC[1], 360, "WHAT THE GAME KEEPS", 11.0, Kit45.TEAL44, true)
			st.key("KEY44", RC[0], RC[1] + 20.0, 170, 44, "PRIVACY", func(): show_privacy(show_options)).size_pt = 14.0
			st.key("KEY44", RC[0], RC[1] + 72.0, 170, 44, "ACCOUNT", show_account).size_pt = 14.0
		"debug":
			_opt44(st, L, "Debug tools", [["ON", Rules.debug_tools, func(): Rules.debug_tools = true], ["OFF", not Rules.debug_tools, func(): Rules.debug_tools = false]])
			_t44(st, L[0], L[1], 360, "The Debug button and live sliders in matches.", 12.0, Kit45.INK44_OFF)
			_opt44(st, RC, "Locks", [["OFF", Progression.unlock_all, func(): Progression.unlock_all = true], ["ON", not Progression.unlock_all, func(): Progression.unlock_all = false]])
			notes.append("OFF: everything unlocked (the testing default).")
			notes.append("ON: the game as players will see it.")
		_:                                            # GAME
			var modes := []
			for m in PerfProfile.MODES:
				var md: String = m
				modes.append([str(PerfProfile.MODE_NAMES[md]), PerfProfile.mode() == md, func(): PerfProfile.set_mode(md)])
			_opt44(st, L, "Graphics", modes)
			var low := PerfProfile.level() == "low"
			var fps := []
			for fm in PerfProfile.FPS_MODES:
				var fv: String = fm
				fps.append(["AUTO" if fv == "auto" else fv, PerfProfile.fps_mode() == fv, func(): PerfProfile.set_fps(fv)])
			_opt44(st, L, "Frame rate", fps, low)
			var cs := Rules.count_size()
			_step44(st, L, "Count size", "%s x%s" % [Rules.COUNT_SIZE_NAMES[cs], str(Rules.count_scale())], cs > 0, cs < Rules.COUNT_SIZES.size() - 1,
					func(): Rules.set_count_size(cs - 1), func(): Rules.set_count_size(cs + 1))
			_opt44(st, RC, "Detail", [["FULL", not Rules.low_detail, func(): Rules.low_detail = false], ["LOW", Rules.low_detail, func(): Rules.low_detail = true]])
			_opt44(st, RC, "Colour-blind", [["OFF", not Rules.colour_blind(), func(): Rules.set_colour_blind(false)], ["ON", Rules.colour_blind(), func(): Rules.set_colour_blind(true)]])
			_settings_preview44(st)                    # life pass Part 2 (LIFE-05): the preview card + the colour-blind seat dots
	for i in range(notes.size()):
		st.txt(str(notes[i]), 418, RC[1] + 8.0 + 16.0 * i, R - 430.0, 17, 12.0, Kit45.INK44_OFF, false, 0, 1)
	if _opt_tab == "display":
		_t44(st, 610, 280, R - 622.0, "AUTO = %s · %s" % ["PHONE" if PerfProfile.is_phone() else "FULL", Rules.version_label().to_upper()], 12.0, Kit45.INK44_OFF)
	else:
		_t44(st, 34, st.H - 83.0, 372, Rules.version_label(), 12.0, Kit45.INK44_OFF)
	shell_raise()


func _settings_preview44(st: Kit45.Stage) -> void:
	## SETTINGS > GAME (life pass Part 2, LIFE-05): what the picked graphics look like - the current map's shot (LOW RES shows it
	## pixelated), PREVIEW · <mode> on it, and the seat colours COLOUR-BLIND gives.
	var t := UiKit.map_thumb(MapPool.thumb(str(_selected_map().get("code", ""))))
	var low := PerfProfile.level() == "low"
	if low and t != null:                              # LOW RES: the shot at a fifth of its size, drawn with hard pixels
		var im := t.get_image()
		if im != null and not im.is_empty():
			if im.is_compressed():
				im.decompress()
			im.resize(maxi(1, im.get_width() / 6), maxi(1, im.get_height() / 6), Image.INTERPOLATE_BILINEAR)
			t = ImageTexture.create_from_image(im)
	var pv := Life44.inset(st, t, 418, 230, 180, 70, 4.5)
	pv.name = "SettingsPreview"
	if low:
		pv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Life44.ring(st, st.R(418, 230, 180, 70), st.u)
	_t44(st, 426, 238, 160, "PREVIEW · %s" % str(PerfProfile.MODE_NAMES.get(PerfProfile.mode(), "AUTO")), 11.0, Kit45.TEAL44)
	_t44(st, 610, 238, 170, "Colour-blind seats:", 12.0, Kit45.MUTED44)
	for j in range(4):
		_dot44(st, 618.0 + 18.0 * j, 260, 6, Rules.CB_FFA[j])


func _opt44(st: Kit45.Stage, at: Array, label: String, opts: Array, off := false, redraw := true) -> void:
	## A settings row at at = [x, y] (advanced 52 pt): the label (Rajdhani 15), then 74 x 44 option keys from x + 116, 80 pt
	## apart (one wide key: 154 pt), the picked one SELECTED.
	var x: float = at[0]
	var y: float = at[1]
	_t44(st, x, y + 22.0, 112, label, 15.0, Kit45.INK44, false, 0, true)
	var kw := 74.0 if opts.size() > 1 else 154.0
	for j in range(opts.size()):
		var o: Array = opts[j]
		var apply: Callable = o[2]
		var b := st.key("KEY44", x + 116.0 + j * 80.0, y, kw, 44, str(o[0]), func():
			apply.call()
			if redraw:
				_last_show.call(), bool(o[1]), off)
		b.size_pt = 13.0
		if bool(o[1]):
			Juice.value_tick(b, "opt:%s@%d,%d" % [label, int(x), int(y)], str(o[0]))   # J4 slice 4: the newly picked key ticks
	at[1] = y + 52.0


func _step44(st: Kit45.Stage, at: Array, label: String, shown: String, can_dec: bool, can_inc: bool, dec: Callable, inc: Callable, off := false) -> void:
	## A stepper row: the label, "-", the value (a key face, not a tap), "+"; each tap moves one step and applies at once.
	var x: float = at[0]
	var y: float = at[1]
	_t44(st, x, y + 22.0, 112, label, 15.0, Kit45.INK44, false, 0, true)
	var mb := st.key("KEY44", x + 116.0, y, 74, 44, "-", func():
		dec.call()
		_last_show.call(), false, off or not can_dec)
	mb.name = "Step- " + label
	st.piece("KEY44", x + 196.0, y, 74, 44, "NORMAL")
	var vt := _t44(st, x + 233.0, y + 22.0, 70, shown, 13.0, Kit45.INK44 if not off else Kit45.INK44_OFF, true, 1, true)
	Juice.value_tick(vt, "step:" + label, shown)       # J4 slice 4: a changed value ticks
	var pb := st.key("KEY44", x + 276.0, y, 74, 44, "+", func():
		inc.call()
		_last_show.call(), false, off or not can_inc)
	pb.name = "Step+ " + label
	at[1] = y + 52.0


func _vol44(st: Kit45.Stage, at: Array, label: String, steps: Array, now: int, shown: String, set_v: Callable, off := false) -> void:
	## A volume row as a stepper over Rules' discrete steps.
	var i := maxi(0, steps.find(now))
	_step44(st, at, label, shown, i > 0, i < steps.size() - 1, func(): set_v.call(int(steps[i - 1])), func(): set_v.call(int(steps[i + 1])), off)


var _audio_readout: Label = null                  # AUDIO DIAG: SETTINGS' audio readout (refreshed after a TEST SOUND)


func _audio_refresh() -> void:
	if is_instance_valid(_audio_readout):
		_audio_readout.text = AudioDiag.readout()


var _picked := ""                                # the army ARMIES / ARMY PICK showed last (a new one jumps)


func show_factions() -> void:
	## OLD-SCREENS (round 04, OLD-06 ARMY PICK, Daniele LOCKED 2026-12-03): five hero cards at full height (the picture card,
	## the department line in the faction colour, the name), NO goo pool (Daniele 2026-12-03); selected = the lamp (the
	## card's bottom 7 pt left free); BACK cancels, Dr. Vesk's line, the gold CONFIRM keeps it. (No faction is locked
	## today, so no level badge shows; the loadout is edited in ARMIES.)
	_last_show = show_factions                  # a resize that changes the phone sizing rebuilds it (_fit)
	var seat := Net.local_seat() if Net.in_room() else "A"
	var st := _page44("OOZE / ARMY", "home", "ARMIES", "PICK YOUR ARMY · SEAT " + str(seat), _cancel_pick, faction, false)
	var R := st.W - 22.0
	var cw := (R - 22.0 - 32.0) / 5.0
	var kk := _k44(st)
	var by := st.H - 66.0 - kk
	var ch := by - 6.0 - 62.0 if HudI5.on() else 196.0
	var fl := maxf(Kit45.floor_px(self) / st.u, 10.0)    # the smallest letters, in the stage's points
	for i in range(FACTIONS.size()):
		var f: String = FACTIONS[i]
		var kx := 22.0 + i * (cw + 8.0)
		var k := st.key("KEY44", kx, 62, cw, ch, "", func():
			faction = f
			main.SEAT_FACTIONS[main.HUMAN] = f
			show_factions(), f == faction)
		k.text = str(UiKit.NAMES[f])                   # (tests find the keys by their text)
		Life44.unit_card(k, f, 0.165 if not HudI5.on() else 0.205 * cw / 151.0, Vector2(0.5, 0.68 if not HudI5.on() else 0.72), f == faction and _picked != "" and _picked != f, f == faction and not HudI5.on())
		var tx := 12.0 if fl < 13.0 else (7.0 if HudI5.on() else 6.0)
		var ty := 62.0 + ch - (39.0 if HudI5.on() else 48.0)          # (the two lines stand midway between the unit's foot and the rim)
		_t44(st, kx + tx, ty - 2.0 - fl, cw - (24.0 if fl < 13.0 else 8.0), str(UiKit.SUBS[f]), 10.0, UiKit.accent(f))
		_t44(st, kx + (tx if HudI5.on() else 12.0), ty, cw - 24.0, str(UiKit.NAMES[f]), 18.0, Kit45.INK44, true)
	if faction in FACTIONS and not HudI5.on():
		Life44.chosen_frame(st, 22.0 + FACTIONS.find(faction) * (cw + 8.0), 62, cw, ch, faction)
	_picked = faction
	st.key("KEY44", 22, by, 110, kk, "BACK", _cancel_pick)
	Life44.vesk(self, st, 148, by + (4.0 if HudI5.on() else 0.0), R - 148.0 - 148.0 - 16.0, "factions")
	Life44.gold(st.key("GOLD44", R - 148.0, by, 148, kk, "CONFIRM", _choose_faction))
	shell_raise()


func _choose_faction() -> void:
	## ROUND 4: the ARMY page's CHOOSE - in a room the pick (and its ARMIES preset) goes to the room, then back to the
	## lobby you came from (Daniele: picking an army online must not send you anywhere else).
	main.SEAT_FACTIONS[main.HUMAN] = faction
	if Net.in_room():
		ArmyPresets.room_faction(Net, faction)
	_back_to_setup()


func _cutout(f: String, pos: Vector2, dims: Vector2) -> TextureRect:
	## The faction's character cutout, not yet placed (a tile's or a chip's child; UiKit.hero adds it to the page).
	var r := TextureRect.new()
	r.texture = UiKit.tex(UiKit.hero_path(f))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = pos
	r.size = dims
	UiKit.hero_neon(r, f, _viewer_col())
	return r


func _viewer_col() -> Color:
	## The viewer's own seat colour in a room (the lobby's accents); seat A's in the menus.
	var seat := Net.local_seat() if Net.in_room() else "A"
	return Rules.HUES.get(str(Net.room_colours().get(seat, "")), Rules.SEATS.get(seat, MenuSkin.seat()))


func _cutout_mark(f: String, pos: Vector2, dims: Vector2, _rim := Color(0, 0, 0, 0)) -> Control:
	## Small faction chips (room seats, pickers): the faction AI's small screen (UiKit.ai_screen_path: brass bezel, the AI on
	## its glitch back), no ring socket around it (Daniele 11-18: "the circle around the AI is not necessary ... use the
	## small screen instead").
	var t := TextureRect.new()
	t.texture = UiKit.tex(UiKit.ai_screen_path(f))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = pos
	t.size = dims
	return t


func _roster_tile(f: String, pos: Vector2, dims: Vector2) -> void:
	## FACTION's roster tile: the character and the name; the picked one in its accent. A tap picks the faction.
	var picked := f == faction
	var b := UiKit.btn(self, "", pos, dims, func():
		faction = f
		main.SEAT_FACTIONS[main.HUMAN] = f
		show_factions(), "selected" if picked else "secondary", f)
	var hs := b.size.y - 10.0
	var nh := UiKit.line_h(self, 15, true)
	# iOS: the name keeps its letters on a narrow tile ("EMBEI") - the emblem goes first, then the character shrinks
	var name_w := UiKit.text_w(self, UiKit.NAMES[f], 15, true)
	var with_em := hs + 14.0 + nh + 6.0 + name_w + 8.0 <= b.size.x
	hs = clampf(b.size.x - 14.0 - (nh + 6.0 if with_em else 0.0) - name_w - 8.0, hs * 0.55, hs)
	b.add_child(_cutout_mark(f, Vector2(6, (b.size.y - hs) / 2.0), Vector2(hs, hs)))
	var two := nh + UiKit.line_h(self, 12) <= b.size.y - 6.0
	var ty := (b.size.y - (nh + (UiKit.line_h(self, 12) if two else 0.0))) / 2.0
	if with_em:
		b.add_child(UiKit.emblem_node(f, nh, Vector2(hs + 14.0, ty)))   # the race emblem before the name
	var tx := hs + 14.0 + (nh + 6.0 if with_em else 0.0)
	var nm := UiKit.label(self, UiKit.NAMES[f], 15, UiKit.accent(f) if picked else UiKit.INK, true)
	var sl := UiKit.label(self, UiKit.SUBS[f], 12, UiKit.MUTED)
	for l in ([nm, sl] if two else [nm]):
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.position = Vector2(tx, ty)
		l.size = Vector2(maxf(10.0, b.size.x - tx - 8.0), l.get_minimum_size().y)
		b.add_child(l)
		ty += nh


func _faction_card(pos: Vector2, dims: Vector2) -> void:
	## FACTION's big card: the character over its glow, the name block with the persistent trait, the five stats
	## (Rules.stat, as 01 FACTION always showed them) under a rule.
	var acc := UiKit.accent(faction)
	UiKit.panel(self, pos, dims, faction)
	var pad := 18.0
	var stat_h := UiKit.line_h(self, 22, true) + UiKit.line_h(self, 12)
	var sy := pos.y + dims.y - pad - stat_h
	var body_h := sy - 14.0 - (pos.y + pad)
	var hs := minf(body_h, dims.x * 0.42)
	var es := clampf(dims.y * 0.14, 40.0, 64.0)          # the race emblem, the card's top-right corner
	UiKit.emblem_rect(self, faction, Vector2(pos.x + dims.x - pad - es, pos.y + pad), es)
	var tx := pos.x + pad + hs + 18.0
	var tw := pos.x + dims.x - pad - tx - es * 0.6
	var with_stats := true
	var ft: Array = Rules.faction_trait(faction)
	# [text, size, colour, head, spacing] - measured as they draw (Daniele 2026-09-28: on his screen PERSISTENT TRAIT ·
	# COMING SOON wrapped where the old width estimate said one line, and COMING SOON sat on the trait's name). Where the
	# card is short (phones) it makes room in steps: the tagline goes, then the spacer, then the kicker shortens.
	var nb := "PERSISTENT\u00a0TRAIT"                          # (a no-break space: the words wrap as one)
	var attempts := [[true, true, nb], [false, true, nb], [false, false, nb], [false, false, "TRAIT"], [false, false, "TRAIT", "no stats"]]
	var labels := []
	var hts := []
	var total := 0.0
	for at in attempts:
		if at.size() > 3:                               # iOS (Safari's 320-340 pt): still too tall - the stats row goes
			with_stats = false                         # (as on ARMIES), its height to the text
			body_h = dims.y - pad * 2.0
		for l in labels:
			if l != null:
				(l as Label).queue_free()
		labels = []
		hts = []
		total = 0.0
		var lines := [[UiKit.SUBS[faction], 12, acc, true, 3], [UiKit.NAMES[faction], 38, acc, true, 0]]
		if at[0]:
			lines.append([Rules.FACTION_TAGLINES[faction], 15, UiKit.MUTED, false, 0])
		if at[1]:
			lines.append(["", 10, UiKit.INK, false, 0])
		var kick: String = at[2]                           # (the trait is the live stat leans: no COMING SOON)
		lines.append([kick, 12, acc, true, 2])
		lines.append([str(ft[0]).to_upper(), 16, UiKit.INK, true, 0])
		lines.append([str(ft[1]), 14, UiKit.MUTED, false, 0])
		for ln in lines:
			var h := float(ln[1])
			var l: Label = null
			if ln[0] != "":
				l = UiKit.label(self, ln[0], ln[1], ln[2], ln[3], ln[4])
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a line that still runs long wraps, and is measured so
				l.custom_minimum_size = Vector2(tw, 0)
				l.size = Vector2(tw, 0)
				_shell_add(l, Vector2(tx, pos.y + pad))
				h = l.get_combined_minimum_size().y + 2.0
			labels.append(l)
			hts.append(h)
			total += h
		if total <= body_h:
			break
	UiKit.hero(self, faction, Vector2(pos.x + pad, pos.y + pad + (body_h - hs) / 2.0), Vector2(hs, hs))
	var ly := pos.y + pad + maxf(0.0, (body_h - total) / 2.0)
	for i in range(labels.size()):
		if labels[i] != null:
			(labels[i] as Label).position = Vector2(tx, ly)
		ly += hts[i]
	if not with_stats:
		return
	# the stats
	content.add_child(UiKit.rect(Vector2(pos.x + pad, sy - 12.0), Vector2(dims.x - pad * 2.0, 1.0), UiKit.FRAME))
	var rows := [["speed", "Speed", "Faster", "Slower"], ["health", "Health", "Tougher", "Fragile"],
			["attack", "Attack", "Stronger", "Weaker"], ["production", "Production", "Faster", "Slower"],
			["garrison", "Garrison", "Stronger", "Weaker"]]
	var sw := (dims.x - pad * 2.0) / float(rows.size())
	for i in range(rows.size()):
		var r: Array = rows[i]
		var v := Rules.stat(faction, r[0])
		var rating: String = r[2] if v > 1.001 else (r[3] if v < 0.999 else "Baseline")
		var cap := "%s · %s" % [r[1], rating]
		if UiKit.text_w(self, cap, 12) > sw - 10.0:            # phones: the name only; the value's colour carries the rest
			cap = r[1]
		UiKit.stat(self, Vector2(pos.x + pad + i * sw, sy), "%d%%" % roundi(v * 100.0), cap,
				acc if v > 1.001 else (UiKit.WEAKER if v < 0.999 else UiKit.INK))


func _preset_rows(pos: Vector2, dims: Vector2) -> void:
	## FACTION's army preset (SKILLS 2.0): 01 the active skill, 02 the map skill, 03 the faction's ultimate.
	var lo := ArmyPresets.loadout_for(faction)
	var ids := [lo["active"], lo["map"], Rules.FACTION_ULTIMATE_ID[faction]]
	var kicks := ["ACTIVE SKILL  ·  ARMY PRESET", "MAP SKILL  ·  ARMY PRESET", "ULTIMATE  ·  %s ONLY" % UiKit.NAMES[faction]]
	var gap := 10.0
	var h := (dims.y - gap * 2.0) / 3.0
	for i in range(3):
		_skill_row(pos + Vector2(0, i * (h + gap)), Vector2(dims.x, h), "%02d" % (i + 1), ids[i], kicks[i], i == 2)


func _skill_row(pos: Vector2, dims: Vector2, num: String, id: String, kicker: String, ultimate: bool) -> void:
	## One preset row: the slot number, the skill's icon, kicker + cooldown, name, its line; the row opens ARMIES.
	var acc := UiKit.accent(faction)
	var b := UiKit.btn(self, "", pos, dims, func(): show_armies(faction, show_factions), "secondary", faction)
	var h := b.size.y
	var pad := 14.0
	var n := UiKit.label(self, num, 24, acc, true)
	n.position = Vector2(pad, (h - UiKit.line_h(self, 24, true)) / 2.0)
	b.add_child(n)
	var ix := pad + UiKit.text_w(self, num, 24, true) + 12.0
	var isz := minf(h - pad * 2.0, 64.0)
	skill_icon(id, Vector2(ix, (h - isz) / 2.0), Vector2(isz, isz), acc, b)
	var tx := ix + isz + 14.0
	var tw := dims.x - tx - 34.0
	var kh := UiKit.line_h(self, 11, true)
	var thh := UiKit.line_h(self, 18, true)
	var dl := UiKit.line_h(self, 14)
	var dn := clampi(int((h - pad - kh - thh) / dl), 0, 2)
	var desc := ArmyPresets.line(id)
	var need := mini(dn, int(ceil(UiKit.text_h(self, desc, 14, tw) / dl - 0.1)))
	var ty := (h - (kh + thh + need * dl)) / 2.0
	var cd := ArmyPresets.cd_text(id) + ("" if ultimate else " CD")
	var cdw := UiKit.text_w(self, cd, 12)
	var cl := UiKit.label(self, cd, 12, UiKit.STAR if ultimate else UiKit.MUTED)
	cl.position = Vector2(dims.x - 34.0 - cdw, ty)
	b.add_child(cl)
	var kw := maxf(10.0, tw - cdw - 12.0)
	if UiKit.text_w(self, kicker, 11, true) + kicker.length() * 2.0 > kw:   # phones: "ACTIVE SKILL" without the preset note
		kicker = kicker.get_slice("  ·  ", 0)
	var k := UiKit.label(self, kicker, 11, acc, true, 2)
	k.clip_text = true
	k.position = Vector2(tx, ty)
	k.size = Vector2(kw, kh)
	b.add_child(k)
	var t := UiKit.label(self, ArmyPresets.skill_name(id).to_upper(), 18, UiKit.INK, true)
	t.clip_text = true
	t.position = Vector2(tx, ty + kh)
	t.size = Vector2(tw, thh)
	b.add_child(t)
	if need > 0:
		var d := UiKit.label(self, desc, 14, UiKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.max_lines_visible = need
		d.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		d.clip_text = true
		d.position = Vector2(tx, ty + kh + thh)
		d.size = Vector2(tw, need * dl)
		b.add_child(d)
	var c := UiKit.label(self, "›", 22, UiKit.MUTED)
	c.position = Vector2(dims.x - 24.0, (h - UiKit.line_h(self, 22)) / 2.0)
	b.add_child(c)


# ------------------------------------------------------------------ TUTORIAL (TUTORIAL-DESIGN.md §7)
func show_tutorial() -> void:
	## TRAINING (screen system 11, a PLAY subflow): the shell with "TRAINING / n OF 10", and in its free area the
	## TutorialPage (host_in) - the ten lesson rows (any order, a tick when done), CONTINUE = the first lesson not
	## done. BACK (the shell's) goes through the page's back_pressed. A lesson starts with the faction and colour
	## picked here last (NEW GAME's picks).
	_last_show = show_tutorial                  # a resize that changes the phone sizing rebuilds it (_fit)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tutorial-cfg=") and TutorialDirector.path != arg.substr(15):   # UI: screenshots
			TutorialDirector.path = arg.substr(15)
			TutorialDirector.reload_progress()
	var page := TutorialPage.new()
	var area := shell_open("OOZE / TRAINING", "home", func(): page.back_pressed.emit())   # BACK: HOME (Daniele), so HOME's tab
	var top := page_title(area, "%s / %d OF %d" % [TutorialDirector.line("page_title"), TutorialDirector.done_count(),
			TutorialDirector.TOTAL_LESSONS], "LEARN THE CITY.")
	_tut_page = page
	_tut_page.standalone_backdrop = false             # the menu's own backdrop shows through
	_tut_page.set_faction(shell_f)
	_tut_page.set_mobile(mobile)
	_tut_page.set_lessons(TutorialDirector.lesson_rows())
	_tut_page.set_progress_note("" if TutorialDirector.saved else TutorialDirector.line("no_storage"))
	_tut_page.host_in(self, Rect2(0, top, content.size.x, area.end.y - top))
	_tut_page.continue_pressed.connect(func(): _start_lesson(TutorialDirector.first_unfinished()))
	_tut_page.lesson_pressed.connect(_start_lesson)
	_tut_page.back_pressed.connect(show_main)
	content.add_child(_tut_page)
	if _tut_page.get("content") is Control:            # UI (0.22.x button sweep): its empty area let the desktop BACK
		(_tut_page.content as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE   # (title row) under it take no tap
	shell_raise()


func _start_lesson(id: int) -> void:
	UiKit.save_last_faction(faction)                   # UI: HOME's hero is the faction played last
	main.SEAT_FACTIONS[main.HUMAN] = faction
	main.start_tutorial(id, false, faction, colour)


# ------------------------------------------------------------------ PROGRESSION (0.20.1, PROGRESSION-DESIGN §8)
func _balance(amount: int, currency: String, pos: Vector2, pt_k: float, named := true) -> RewardTicker:
	## A currency balance with its mark ("1 260 SCRAP"; named false: "1 260" + the mark), shown at once.
	var t := RewardTicker.make(amount, currency, func(n: float) -> float: return n * pt_k)
	t.sign = false
	t.named = named
	t.tooltip_text = Rules.CURRENCY_NAMES.get(currency, "")
	t.position = pos
	t.fit()
	content.add_child(t)
	t.play(true)
	return t


func _wrapped(text: String, pos: Vector2, size_value: int, col: Color, width: float) -> Label:
	## A label that wraps inside `width` (canvas units) at its designed size (a dense box - see label_at()).
	var l := label_at(text, pos, size_value, col, false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width * K, 0)
	l.size = l.custom_minimum_size
	return l


func _bar(pos: Vector2, dims: Vector2, f: float, col: Color) -> void:
	## A plain progress bar (XP, challenge progress, faction vat wins).
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.05, 0.07, 0.92)
	bg.position = pos
	bg.size = dims
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(bg)
	var fill := ColorRect.new()
	fill.color = col
	fill.position = pos
	fill.size = Vector2(dims.x * clampf(f, 0.0, 1.0), dims.y)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(fill)


func show_profile() -> void:
	_last_show = show_profile                  # a resize that changes the phone sizing rebuilds it (_fit)
	## PROFILE > OVERVIEW = menu44 07: the level panel (name / YOUR LEVEL, LEVEL n, XP to the next level on the S1 track, SCRAP
	## and CHIPS with where they come from) and the factions panel (a row per faction: played / won, its vat's progress).
	if HudI5.on():
		if _keep("profile"):
			return
		PagesI5.profile(self)
		_page = "profile"
		return
	var st := _profile_tabs("", "OOZE / PROFILE")
	_page = "profile"
	var a := _account()
	var lf := Progression.level_for(Progression.xp)
	var PR := Rules.PROGRESSION
	var R := st.W - 22.0
	## LIFE PASS 07 (Daniele LOCKED 2026-12-03): the favourite army (most played; tap = ARMIES) as a hero card beside
	## the level (LEVEL n, the XP track, SCRAP and CHIPS with their glyphs); each faction row leads with its avatar in a ring of
	## its colour, played / won, and the vat's progress as a bar in the faction colour.
	_panel44(st, 22, 114, 300, 195)
	var fav := _fav_army()
	var fc := st.key("KEY44", 30, 122, 120, 179, "", func(): show_armies(fav))
	fc.text = "FAVOURITE " + str(UiKit.NAMES[fav])
	Life44.unit_card(fc, fav, 0.155)
	_t44(st, 40, 256, 100, "FAVOURITE", 10.0, Kit45.TEAL44)
	_t44(st, 40, 268, 100, str(UiKit.NAMES[fav]), 15.0, Kit45.INK44, true)
	var lx := 162.0
	_t44(st, lx, 124, 150, a.player_name.to_upper() if a.player_name != "" else "YOUR LEVEL", 11.0, Kit45.TEAL44)
	_t44(st, lx, 136, 150, "LEVEL %d" % int(lf["level"]), 24.0, Kit45.INK44, true)
	_bar44(st, lx, 172, 148, float(lf["into"]) / maxf(1.0, float(lf["need"])), Kit45.seat())
	_t44(st, lx, 184, 150, "%s / %s XP" % [_thou(int(lf["into"])), _thou(int(lf["need"]))], 12.0, Kit45.MUTED44)
	var rows := [["soft", "CUR-1", "SCRAP · buys skills"], ["premium", "CUR-2", "CHIPS · looks only"]]
	for k in range(2):
		var y := 212.0 + 40.0 * k
		st.pic(Kit45.white(Kit45.art(str(rows[k][1]))), lx + 1.0, y + 1.0, 18, 18, false, Kit45.INK44)
		_t44(st, lx + 26.0, y + 10.0, 120, _thou(Progression.balance(str(rows[k][0]))), 17.0, Kit45.INK44, true, 0, true)
		_t44(st, lx, y + 22.0, 150, str(rows[k][2]), 11.0, Kit45.MUTED44)
	var x0 := 330.0
	_panel44(st, x0, 114, R - x0, 195)
	var need: int = PR["faction_vat_wins"]
	_t44(st, x0 + 12.0, 122, R - x0 - 24.0, "FACTIONS · %d WINS UNLOCK THE VAT" % need, 11.0, Kit45.TEAL44)
	for i in range(FACTIONS.size()):
		var f: String = FACTIONS[i]
		var fs := Progression.faction_stats(f)
		var owned := Progression.owns("vat:faction:" + f)
		var y := 140.0 + 33.0 * i
		Life44.avatar(st, f, x0 + 10.0, y, 30)
		_t44(st, x0 + 50.0, y + 8.0, 140, str(UiKit.NAMES[f]), 13.0, UiKit.accent(f), true, 0, true)
		_t44(st, x0 + 50.0, y + 23.0, 140, "PLAYED %d · WON %d" % [int(fs["plays"]), int(fs["wins"])], 11.0, Kit45.MUTED44, false, 0, true)
		var bx := x0 + 200.0
		_bar44(st, bx, y + 12.0, R - 70.0 - bx, 1.0 if owned else float(fs["vat_wins"]) / maxf(1.0, float(need)), UiKit.accent(f))
		_t44(st, R - 14.0, y + 16.0, 60, "OWNED" if owned else "%d / %d" % [int(fs["vat_wins"]), need], 12.0,
				UiKit.accent(f) if owned else Kit45.INK44, true, 2, true)
	shell_raise()


func show_challenges(just_claimed := "") -> void:
	_last_show = func(): show_challenges()                  # a resize that changes the phone sizing rebuilds it (_fit)
	## PROFILE > CHALLENGES = menu44 08: the reset times on top, one row per challenge (title, kind · progress + reward, the S1
	## track, a 44 pt REROLL / CLAIM at the right, or DONE / IN PROGRESS), three rows a page (< > at the top right when more).
	_meta_open("challenges", show_main)
	var st := _profile_tabs("CHALLENGES", "OOZE / CHALLENGES", func(): _meta_back("challenges", show_main), "CHALLENGES")
	_page = "challenges"
	var R := st.W - 22.0
	var kk := _k44(st)
	var per := 3 if kk < 45.0 else 2                   # (a small phone: two rows a page, their keys 44 real points high)
	var pitch := 50.0 if per == 3 else minf(kk + 8.0, (st.H - 66.0 - 114.0 - kk - 6.0) / 2.0)
	_panel44(st, 22, 114, R - 22.0, 195.0 if per == 3 else kk + 6.0 + pitch * 2.0)
	_t44(st, 34, 114.0 + kk / 2.0, 420, "DAILY RESET %s  ·  WEEKLY %s" % [Progression.duration_text(Progression.seconds_to_reset("daily")).to_upper(),
			Progression.duration_text(Progression.seconds_to_reset("weekly")).to_upper()], 13.0, Kit45.INK44_OFF, false, 0, true)
	var rerolled: bool = Progression.challenges.get("daily", {}).get("rerolled", false)
	var list := []
	for kind in ["daily", "weekly"]:
		for c in Progression.current_challenges(kind):
			list.append([kind, c])
	var n_pages := maxi(1, ceili(list.size() / float(per)))
	var p := 0
	if n_pages > 1:                                    # more than three: the pager on the reset line, over the bars (the rows stay clear)
		p = _pager44(st, "challenges", n_pages, func(): show_challenges(), R - 330.0 + kk - 44.0, 115.0 + kk - 44.0)
	for k in range(per):
		var i := p * per + k
		if i >= list.size():
			break
		_challenge_row44(st, str(list[i][0]), list[i][1], (158.0 if per == 3 else 117.0 + kk + (pitch - kk) / 2.0 + (kk - 44.0) / 2.0) + pitch * k, R, just_claimed, rerolled)
	if list.is_empty():
		_t44(st, 34, 180, R - 46.0, "No challenges right now - they come back at the next reset.", 13.0, Kit45.INK44_OFF)
	shell_raise()


func _challenge_row44(st: Kit45.Stage, kind: String, c: Dictionary, y: float, R: float, just_claimed: String, rerolled: bool) -> void:
	var claimed: bool = c["claimed"]
	var done: bool = c["done"]
	var id: String = c["id"]
	var ink := Kit45.INK44_OFF if claimed else Kit45.INK44
	## LIFE PASS Part 2 (LIFE-08): the row's picture (its faction's hero, a map shot for the board challenges, else your army's
	## hero), the title and DAILY · n / m, the bar, and the rewards as chips with the SCRAP / CHIPS glyphs under it.
	var cf := str(c.get("faction", ""))
	var txt := str(c["text"]).to_lower()
	var pic: Texture2D
	var hero := true
	if cf != "" and UiKit.ACCENTS.has(cf):
		pic = Life44.hero_tex(cf)
	elif ["relay", "node", "bridge", "void", "map"].any(func(w): return w in txt):
		pic = UiKit.map_thumb(MapPool.thumb(str(_selected_map().get("code", ""))))
		hero = false
	else:
		pic = Life44.hero_tex(faction)
	var in5 := 8.0 if HudI5.on() else 0.0                # (clear of the painted panel's rim and screws)
	var pr := Life44.inset(st, pic, 32.0 + in5, y, 56, 44, 4.5, Vector2(0.5, 0.42) if hero else Vector2(0.5, 0.5))
	if claimed:
		pr.modulate = Color(0.5, 0.5, 0.5)
	Life44.ring(st, st.R(32.0 + in5, y, 56, 44), st.u)
	_t44(st, 98.0 + in5, y + 6.0, R - 438.0 - in5, str(c["text"]), 14.0, ink, true)
	_t44(st, 98.0 + in5, y + 26.0, R - 438.0 - in5, ("DAILY · " if kind == "daily" else "WEEKLY · ") + "%d / %d" % [int(c["progress"]), int(c["target"])], 12.0, Kit45.INK44_OFF)
	_bar44(st, R - 330.0, y + 9.0, 150, float(c["progress"]) / maxf(1.0, float(c["target"])), Kit45.seat())
	var chx := R - 330.0
	for ch in [["CUR-1", int(c["soft"]), "+%s"], ["", int(c["xp"]), "+%s XP"], ["CUR-2", int(c["premium"]), "+%s"]]:
		if int(ch[1]) <= 0:
			continue
		var cx := chx
		if str(ch[0]) != "":
			st.pic(Kit45.white(Kit45.art(str(ch[0]))), cx, y + 26.0, 13, 13, false, ink)
			cx += 17.0
		var label := str(ch[2]) % _thou(int(ch[1]))
		_t44(st, cx, y + 32.5, 70, label, 12.0, ink, true, 0, true)
		chx = cx + UiKit.text_w(self, label, 12.0, true) / st.u + 12.0
	var kx := R - 8.0 - in5 - 110.0
	if claimed:
		if id == just_claimed:                          # the paid SCRAP counts up on the row it came from
			var t := _ticker(int(c["soft"]), "soft", st.P(kx, y), false)
			t.position.y = st.P(0, y + 22.0).y - t.size.y / 2.0
		else:
			_t44(st, kx + 55.0, y + 22.0, 110, "DONE", 13.0, Kit45.INK44_OFF, true, 1, true)
	elif done:
		st.key("KEY44", kx, y - (_k44(st) - 44.0) / 2.0, 110, _k44(st), "CLAIM", func():
			if not Progression.claim(kind, id).is_empty():
				show_challenges(id), true).size_pt = 14.0
	elif kind == "daily" and not rerolled:
		st.key("KEY44", kx, y - (_k44(st) - 44.0) / 2.0, 110, _k44(st), "REROLL", func():
			Progression.reroll(id)
			show_challenges()).size_pt = 14.0
	else:
		_t44(st, kx + 55.0, y + 22.0, 110, "IN PROGRESS", 12.5, Kit45.INK44_OFF, true, 1, true)


# ------------------------------------------------------------------ UI: parts of the online / progression / settings pages (Alpha 21)
var _meta_from := {}                               # page -> [the page it was opened from (its BACK), the tab kept lit]
var _meta_returning := false                       # a BACK is under way: the page it lands on keeps its own record
const META_TABS := ["home", "play", "armies", "campaign", "profile", "guide"]


func _meta_open(page: String, fallback: Callable) -> String:
	## PROFILE, CHALLENGES, LEADERBOARD, MATCH HISTORY, ACCOUNT and SETTINGS open from the shell (the level block, the
	## gear, HOME's CHALLENGES) and from each other: remembers the page each came from - its BACK - and returns the tab
	## to keep lit (that page's). A rebuild of the same page, or a BACK landing on it, keeps what it had.
	if not _meta_from.has(page) or (_page != page and not _meta_returning):
		var tab := "home"
		if is_instance_valid(nav_bar) and nav_bar.active in META_TABS:
			tab = nav_bar.active
		elif _meta_from.has(_page):
			tab = str(_meta_from[_page][1])
		# UI (Daniele 2026-09-28: "the BACK in LEADERBOARD just reloads the leaderboard"): every meta page sets _last_show
		# to itself before it gets here, so the page it came from is the one before that (_prev_show)
		_meta_from[page] = [_prev_show if _prev_show.is_valid() and _page != "" else fallback, tab]
	return str(_meta_from[page][1])


func _meta_back(page: String, fallback: Callable) -> void:
	var to: Callable = _meta_from[page][0] if _meta_from.has(page) else fallback
	_meta_returning = true
	to.call()
	_meta_returning = false


func _say(text: String, pos: Vector2, size: float, col := UiKit.INK, width := 0.0, head := false, spacing := 0) -> float:
	## A label at `pos` (wrapping inside `width` when one is given); returns its height.
	var l := UiKit.label(self, text, size, col, head, spacing)
	var h := UiKit.line_h(self, size, head)
	if width > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h = UiKit.text_h(self, text, size, width, head)
		l.custom_minimum_size = Vector2(width, 0)
		l.size = Vector2(width, h)
	UiKit.add(self, l, pos)
	return h


func _clip(text: String, pos: Vector2, size: float, col: Color, width: float, head := false) -> Label:
	## A one-line label cut to `width` with an ellipsis (names, map names in a row).
	var l := UiKit.label(self, text, size, col, head)
	UiKit.shrink_label(l, width)                      # designer 10 (11-18): shrink to fit first (to 80 % of the floor), then cut
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size = Vector2(maxf(width, 10.0), UiKit.line_h(self, size, head))
	return UiKit.add(self, l, pos) as Label


func _column(pos: Vector2, dims: Vector2, selected := false) -> Dictionary:
	## An opaque panel whose inside scrolls (phones grow rows to 44 pt and text to 12.5 pt, more than fits): build its
	## rows at (0, y) in `content`, then _column_end(col, before, height) moves them in. col["w"] = the width to fill.
	var pnl := UiKit.panel(self, pos, dims, shell_f, selected)
	var col := stack_open(pos + Vector2(18.0, 12.0), dims - Vector2(26.0, 24.0))
	col["panel"] = pnl
	var sc: TouchScroll = col["scroll"]
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bar := sc.get_v_scroll_bar()                  # a slim accent grabber, not the default grey bar
	var track := UiKit.sb(Color(UiKit.FRAME, 0.35), Color(0, 0, 0, 0), 0, 2)
	var grab := UiKit.sb(Color(UiKit.accent(shell_f), 0.75), Color(0, 0, 0, 0), 0, 2)
	for s in [track, grab]:
		s.set_content_margin_all(2)
	bar.add_theme_stylebox_override("scroll", track)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(k, grab)
	col["w"] = dims.x - 34.0                           # (the pager is a strip under the column, ROUND 2b)
	return col


func _column_end(col: Dictionary, before: int, h: float, fit := false) -> void:
	## `fit`: the panel shrinks to its rows when they need less than it was given.
	stack_capture(col, before)
	var inner: Control = col["inner"]
	inner.custom_minimum_size = Vector2(float(col["w"]), h + 6.0)
	inner.size = inner.custom_minimum_size
	var sc: Control = col["scroll"]
	if fit and h + 12.0 < sc.size.y:
		sc.size.y = h + 12.0                            # a little over the rows: no scroll bar
		(col["panel"] as Control).size.y = h + 36.0


func _flow(nodes: Array, pos: Vector2, width: float, gap := 8.0) -> float:
	## Places the (already added) controls left to right from `pos`, wrapping at `width`; returns the height used.
	var cx := 0.0
	var cy := 0.0
	var row := 0.0
	for c in nodes:
		var s: Vector2 = (c as Control).size
		if cx > 0.0 and cx + s.x > width:
			cx = 0.0
			cy += row + gap
			row = 0.0
		(c as Control).position = pos + Vector2(cx, cy)
		cx += s.x + gap
		row = maxf(row, s.y)
	return cy + row


func _ticker(amount: int, cur: String, pos: Vector2, balance := true) -> RewardTicker:
	## SCRAP / CHIPS with its mark, sized in pt on phones: a balance ("1 260 SCRAP") shows at once, a claim ("+140
	## SCRAP") counts up.
	var p := UiKit.pt(self)
	var t := RewardTicker.make(amount, cur, func(n: float) -> float: return n * 0.8 / p if p > 0.0 else n * 1.1)
	t.sign = not balance
	t.tooltip_text = Rules.CURRENCY_NAMES.get(cur, "")
	t.fit()
	UiKit.add(self, t, pos)
	t.play(balance)
	return t


# ------------------------------------------------------------------ PROGRESSION: ACCOUNT, LEADERBOARD, MATCH HISTORY (0.20.5)
var _board_rows: Array = []                        # LEADERBOARD: the last answer
var _board_state := "idle"                         # idle | loading | done | offline
var _board_me := {}                                # LEADERBOARD: your own {rank, name, wins} when you're not in the list
var _history_online: Array = []                    # MATCH HISTORY: server rounds loaded so far
var _history_state := "idle"                       # idle | loading | done | offline
var _history_more := true                          # the server may have older rounds
var _account_note := ""                            # ACCOUNT: what the last action did ("Check your inbox ...")
var _account_hooked := false
const MONTHS := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]


func _account() -> Account:
	var a := Account.get_instance()
	if not _account_hooked:
		_account_hooked = true
		a.changed.connect(func():
			if _page in ["account", "profile"] and _last_show.is_valid():
				_last_show.call())
	return a


func _line_edit(pos: Vector2, dims: Vector2, placeholder: String, text := "") -> LineEdit:
	## A text field in the shell's style (ACCOUNT's name, ONLINE ROOMS' code frame), >= 44 pt tall on phones; the
	## phone's own keyboard opens on tap (the web build lays a native HTML field over it instead).
	dims.y = UiKit.tap_h(self, dims.y)
	var e := LineEdit.new()
	e.size = dims
	e.custom_minimum_size = dims
	e.placeholder_text = placeholder
	e.text = text
	e.add_theme_font_override("font", UiKit.HEAD)
	e.add_theme_font_size_override("font_size", UiKit.px(self, 17))
	e.add_theme_color_override("font_color", UiKit.INK)
	e.add_theme_color_override("font_placeholder_color", UiKit.DIM)
	e.add_theme_color_override("font_uneditable_color", UiKit.MUTED)
	var box := UiKit.sb(Color(UiKit.BASE, 0.96), UiKit.FRAME, 1, 6)
	box.set_content_margin_all(12)
	var lit := UiKit.sb(Color(UiKit.BASE, 0.96), UiKit.accent(shell_f), 2, 6)
	lit.set_content_margin_all(12)
	e.add_theme_stylebox_override("normal", box)
	e.add_theme_stylebox_override("read_only", box)
	e.add_theme_stylebox_override("focus", lit)
	e.virtual_keyboard_enabled = true
	UiKit.add(self, e, pos)
	return e


func show_account() -> void:
	_last_show = show_account                  # a resize that changes the phone sizing rebuilds it (_fit)
	## ACCOUNT = PROFILE > ACCOUNT (45B): left PLAYER PROFILE (avatar, name, level), DISPLAY NAME field + SAVE NAME; right
	## ACCOUNT STATUS (where progress is kept, the last note), SIGN IN WITH GOOGLE / ADD GOOGLE (guest), PRIVACY (the
	## share switch + the policy) and DELETE ACCOUNT. Optional: the game plays offline without it.
	var a := _account()
	_meta_open("account", show_profile)
	var st := _profile_tabs("ACCOUNT", "OOZE / ACCOUNT", func():
		_account_note = ""
		_meta_back("account", show_profile), "ACCOUNT")
	_page = "account"
	var web := OS.has_feature("web")
	var R := st.W - 22.0
	# menu44 09: left = DISPLAY NAME (the S1 field 356 x 44) + SAVE NAME, the player line; right = ACCOUNT STATUS and its keys
	var kk := _k44(st)                                   # (a small phone: the keys grow, the panels with them)
	var in5 := 8.0 if HudI5.on() else 0.0                # (clear of the painted panel's rim and screws)
	var ph := 195.0 if not HudI5.on() else maxf(195.0, 78.0 + kk * 2.0 + 8.0 + 16.0 + in5)
	var fy := 206.0 + in5
	_panel44(st, 22, 114, 380, ph)
	var lf := Progression.level_for(Progression.xp)
	## LIFE PASS Part 2 (LIFE-09): the player's card on top - the favourite army's avatar (56 pt), the name, PLAYER · LEVEL · ARMY.
	var fav := _fav_army()
	Life44.avatar(st, fav, 34.0 + in5, 124.0 + in5 * 0.5, 56)
	_t44(st, 102.0 + in5, 129.0 + in5 * 0.5, 288.0 - in5 * 2.0, (a.player_name if a.player_name != "" else "PLAYER").to_upper(), 17.0, Kit45.INK44, true)
	_t44(st, 102.0 + in5, 153.0 + in5 * 0.5, 288.0 - in5 * 2.0, "PLAYER · LEVEL %d · %s" % [int(lf["level"]), str(UiKit.NAMES[fav])], 12.0, Kit45.MUTED44)
	_t44(st, 34.0 + in5, 190.0 + in5 * 0.5, 340, "DISPLAY NAME", 11.0, Kit45.TEAL44)
	var on := a.signed_in()
	var fp := st.piece("FIELD44", 34.0 + in5, fy, 220.0 - in5, kk, "NORMAL" if on else "DISABLED")
	fp.name = "NameField"
	var fr := st.R(48.0 + in5, fy, 196.0 - in5, kk)
	var e := LineEdit.new()
	e.size = fr.size
	e.placeholder_text = "3-16 letters or digits"
	e.text = a.player_name
	e.add_theme_font_override("font", UiKit.BODY)
	e.add_theme_font_size_override("font_size", int(maxf(13.0 * st.u, Kit45.floor_px(self))))
	e.add_theme_color_override("font_color", Kit45.INK44)
	e.add_theme_color_override("font_placeholder_color", Kit45.INK44_OFF)
	e.add_theme_color_override("font_uneditable_color", Kit45.INK44_OFF)
	for sn in ["normal", "read_only", "focus"]:
		e.add_theme_stylebox_override(sn, StyleBoxEmpty.new())
	e.virtual_keyboard_enabled = true
	e.position = fr.position
	e.focus_entered.connect(func():
		fp.st = "FOCUSED"
		fp.queue_redraw())
	e.focus_exited.connect(func():
		fp.st = "NORMAL" if on else "DISABLED"
		fp.queue_redraw())
	st.add_child(e)
	if web:                                            # the HTML field sits on this frame (never typed into)
		e.editable = false
		e.focus_mode = Control.FOCUS_NONE
		e.text = ""
		e.placeholder_text = ""
		_name_box = e
		_name_enabled = on
		_name_value = a.player_name
		_place_name_field.call_deferred()
	else:
		e.editable = on
	st.key("KEY44", 262, fy, 128.0 - in5, kk, "SAVE NAME", func():
		if web:
			_rename_from_field()
			return
		if await a.rename(e.text):
			_account_note = "Name saved: " + a.player_name
		else:
			_account_note = a.last_error
		show_account(), on, not on).size_pt = 13.0
	# right: the account
	var status := "Offline: you play as a guest on this device."
	var col := Color("ffd15c")
	match a.state:
		"guest":
			status = "Guest account: this device, with a cloud copy."
			col = Color("9cb2bf")
		"linked":
			status = "Signed in with Google" + ((": " + a.email) if a.email != "" else ".")
			col = Color("6fff2a")
		"signing_in":
			status = "Signing in ..."
		"deleted":
			status = "Account deleted: this device keeps its progress."
	var x0 := 410.0
	_panel44(st, x0, 114, R - x0, ph)
	var xi := x0 + 12.0 + in5
	var k1 := 192.0 + in5 * 0.5
	var k2 := k1 + kk + 8.0
	_t44(st, xi, 122.0 + in5 * 0.5, R - xi - 20.0, "ACCOUNT STATUS", 11.0, Kit45.TEAL44)
	Life44.glow_dot(st, xi + 8.0, 148.0 + in5 * 0.5, 5.0, col)       # life pass: the status lamp
	_t44(st, xi + 20.0, 148.0 + in5 * 0.5, R - xi - 32.0, status, 14.0, col, false, 0, true)
	var line2 := _account_note if _account_note != "" else ("Progress saved on this device." if Progression.saved else "This browser keeps no storage.")
	_t44(st, xi, 166.0 + in5 * 0.5, R - xi - 20.0, line2, 13.0, UiKit.STAR if _account_note != "" else Kit45.INK44_OFF)
	if web and not a.google_ready and a.state != "offline":
		a.check_google()                           # redraws through Account.changed when the answer differs
	var google_ok := web and a.google_ready
	var kw2 := R - x0 - 202.0 - in5 * 2.0
	var row := []
	row.append(st.key("KEY44", xi, k1, 170, kk, "SIGN IN", func():
		if not await a.google(false):
			_account_note = a.last_error
			show_account(), a.state != "linked" and google_ok, not google_ok or a.state == "linked"))
	if a.state == "guest":
		row.append(st.key("KEY44", xi + 178.0, k1, kw2, kk, "ADD GOOGLE", func():
			if not await a.google(true):
				_account_note = a.last_error
				show_account(), google_ok, not google_ok))
	row.append(st.key("KEY44", xi, k2, 170, kk, "PRIVACY", func(): show_privacy(show_account)))
	row.append(st.key("KEY44", xi + 178.0, k2, kw2, kk, "DELETE ACCOUNT", _delete_prompt, false, not a.signed_in()))
	for b in row:
		b.size_pt = 13.0
	PageI5.letters(self, row)
	shell_raise()


# ------------------------------------------------------------------ PROGRESSION: PRIVACY (Alpha 21)

func _share_label() -> String:
	return "SHARE PLAY & CRASH DATA: " + ("ON" if Telemetry.sharing() else "OFF")


func _toggle_share() -> void:
	_set_share(not Telemetry.sharing())


func _set_share(on: bool) -> void:
	Telemetry.choose(on)
	if on:
		Telemetry.flush_soon()


func show_privacy(back: Callable = Callable()) -> void:
	## PRIVACY (from SETTINGS and ACCOUNT): the full notice - the same text as privacy.html beside the game. Round 04
	## (old-screens, pattern A): a 44 page, the text in one PANEL44 in pages (< p / n >, never a scroll), the switch at
	## the left, the gold DONE back to where it was opened.
	var ret: Callable = back if back.is_valid() else show_account   # (SETTINGS is COMING SOON: ACCOUNT is the way in)
	_last_show = func(): show_privacy(ret)
	var tab := _meta_open("privacy", ret)
	var st := _page44("OOZE / PRIVACY", tab, "PRIVACY", "SHARE PLAY & CRASH DATA: " + ("ON" if Telemetry.sharing() else "OFF"), ret, faction)
	_page = "privacy"
	var R := st.W - 22.0
	_panel44(st, 22, 62, R - 22.0, 196)
	var cw := R - 22.0 - 32.0
	var per := maxi(20, int(cw / 5.8))                 # characters per Rajdhani 14 line (a safe estimate)
	var cap := 9
	var parts := []
	for para in Telemetry.privacy_text().split("\n\n"):
		var head: bool = para == para.to_upper()
		if head or ceili(para.length() / float(per)) <= cap - 1:
			parts.append(para)
			continue
		var chunk := ""                                # a long paragraph: cut between sentences
		for sen in para.split(". "):
			var add: String = sen if sen.ends_with(".") else sen + "."
			if chunk != "" and ceili((chunk.length() + add.length() + 1) / float(per)) > cap - 1:
				parts.append(chunk)
				chunk = ""
			chunk = add if chunk == "" else chunk + " " + add
		if chunk != "":
			parts.append(chunk)
	var pages := [[]]
	var used := 0
	for para in parts:
		var n: int = 1 if para == para.to_upper() else ceili(para.length() / float(per))
		var last_head: bool = not pages[-1].is_empty() and pages[-1][-1] == str(pages[-1][-1]).to_upper()
		if used + n > cap and not pages[-1].is_empty():
			var carry = pages[-1].pop_back() if last_head else null   # never a heading alone at a page's foot
			pages.append([] if carry == null else [carry])
			used = 0 if carry == null else 1
		pages[-1].append(para)
		used += n
	var by := st.H - 110.0
	var p := _pager44(st, "privacy", pages.size(), func(): show_privacy(ret), (st.W - 132.0) / 2.0, by)
	var y := 74.0
	for para in pages[p]:
		var head: bool = para == para.to_upper()
		var n: int = 1 if head else ceili(para.length() / float(per))
		st.txt(para, 38, y, cw, n * 14.0 * 1.45, 14.0, Kit45.TEAL44 if head else Kit45.INK44, head, 0, n)
		y += n * 14.0 * 1.45 + (2.0 if head else 6.0)
	st.key("KEY44", 22, by, 220, 44, _share_label(), func():
		_toggle_share()
		show_privacy(ret)).size_pt = 13.0
	Life44.gold(st.key("GOLD44", R - 148.0, by, 148, 44, "DONE", ret))
	shell_raise()


func _delete_prompt() -> void:
	## OLD-05 (round 04): DELETE ACCOUNT's confirm sheet over ACCOUNT - what goes, what stays, CANCEL / DELETE (red).
	var o := _s44("DELETE ACCOUNT?", "", 420, 214, 80, Callable(), Callable(), "", show_account, false)
	var st: Kit45.Stage = o[0]
	var x: float = o[1]
	var y: float = o[2]
	_t44(st, x + 16.0, y + 42.0, 388, "Your account, cloud save, match history,", 14.0, Kit45.INK44)
	_t44(st, x + 16.0, y + 60.0, 388, "leaderboard entries and shared play data go.", 14.0, Kit45.INK44)
	_t44(st, x + 16.0, y + 80.0, 388, "This cannot be undone. This device keeps its save.", 14.0, DANGER44)
	Life44.vesk(self, st, x + 16.0, y + 104.0, 388, "delete")
	var a := _account()
	var busy := [false]
	st.key("KEY44", x + 16.0, y + 156.0, 150, 44, "CANCEL", show_account)
	var d := st.key("KEY44", x + 420.0 - 166.0, y + 156.0, 150, 44, "DELETE", func():
		if busy[0]:
			return
		busy[0] = true
		if await a.delete_account():
			_account_note = "Account deleted."
		else:
			_account_note = "Not deleted: " + a.last_error
		show_account())
	d.ink = DANGER44

# The web build's name field: a native DOM <input> laid over ACCOUNT's NAME box (like web/room-ui.js's room code, the
# player taps the DOM element itself, so Android / iOS raise the keyboard). Defined at runtime, so the export's script
# list stays as it is. place() makes it or only moves it (a rebuild never steals focus from a field being typed in).
# Round 04 (old-screens): the input is transparent and borderless, so the FIELD44 frame drawn under it is the field (no native box).
const NAME_UI_JS := """(()=>{if(window.OozeName)return;let result='';
const st=document.createElement('style');st.textContent=`#ooze-name-input{position:fixed;z-index:1100;box-sizing:border-box;margin:0;padding:0 10px;background:transparent;color:#f2e6d0;border:none;font-family:system-ui;font-weight:700;letter-spacing:1px;text-align:center;touch-action:manipulation;user-select:text;-webkit-user-select:text;outline:none}#ooze-name-input:focus{border:none}#ooze-name-input:disabled{opacity:.55}`;document.head.appendChild(st);
function place(fx,fy,fw,fh,v,on){const c=document.getElementById('canvas');if(!c)return;const b=c.getBoundingClientRect();let el=document.getElementById('ooze-name-input');
if(!el){el=document.createElement('input');el.id='ooze-name-input';el.type='text';el.inputMode='text';el.enterKeyHint='done';el.autocomplete='off';el.autocapitalize='characters';el.spellcheck=false;el.maxLength=16;el.setAttribute('aria-label','Your name');el.value=v||'';
el.addEventListener('input',()=>{const p=el.selectionStart;el.value=el.value.toUpperCase().replace(/[^A-Z0-9 _-]/g,'').slice(0,16);try{el.setSelectionRange(p,p)}catch(e){}});
el.addEventListener('keydown',e=>{if(e.key==='Enter'){e.preventDefault();const n=el.value.trim();if(/^[A-Z0-9 _-]{3,16}$/.test(n)){result=n;el.blur()}}});
el.addEventListener('pointerdown',e=>e.stopPropagation());document.body.appendChild(el)}
el.disabled=!on;el.style.left=(b.left+fx*b.width)+'px';el.style.top=(b.top+fy*b.height)+'px';el.style.width=(fw*b.width)+'px';el.style.height=(fh*b.height)+'px';el.style.fontSize=Math.max(14,Math.round(fh*b.height*0.42))+'px'}
window.OozeName={place:place,value:()=>(document.getElementById('ooze-name-input')?.value||'').trim(),take:()=>{const n=result;result='';return n},set:v=>{const el=document.getElementById('ooze-name-input');if(el)el.value=v},remove:()=>document.getElementById('ooze-name-input')?.remove()};})()"""

var _name_box: Control = null                      # ACCOUNT's NAME frame the HTML field sits on (web)
var _name_inline := false                          # the HTML field is on the page
var _name_enabled := false
var _name_value := ""
var _name_t := 0.0


func _place_name_field() -> void:
	## Web: lay the HTML name field over the NAME frame (canvas fractions -> CSS px in the page), or move it there.
	if not OS.has_feature("web") or _page != "account" or not is_instance_valid(_name_box):
		return
	JavaScriptBridge.eval(NAME_UI_JS, true)
	var t := _name_box.get_global_transform_with_canvas()
	var r := Rect2(t.origin, _name_box.size * t.get_scale())
	var vp := get_viewport().get_visible_rect().size
	JavaScriptBridge.eval("window.OozeName&&OozeName.place(%f,%f,%f,%f,%s,%s)" % [r.position.x / vp.x, r.position.y / vp.y,
			r.size.x / vp.x, r.size.y / vp.y, JSON.stringify(_name_value), "true" if _name_enabled else "false"], true)
	_name_inline = true


func _rename_from_field() -> void:
	var n := str(JavaScriptBridge.eval("window.OozeName?OozeName.value():''", true)).strip_edges().to_upper()
	await _rename_to(n)


func _rename_to(n: String) -> void:
	var a := _account()
	if await a.rename(n):
		_account_note = "Name saved: " + a.player_name
		JavaScriptBridge.eval("window.OozeName&&OozeName.set(%s)" % JSON.stringify(a.player_name), true)
		_name_value = a.player_name
	else:
		_account_note = a.last_error
	if _page == "account":
		show_account()


func _poll_name(dt: float) -> void:
	## Web, while the HTML name field is up: remove it off ACCOUNT, keep it on its frame, save on Enter.
	if not _name_inline:
		return
	if _page != "account":
		JavaScriptBridge.eval("window.OozeName&&OozeName.remove()", true)
		_name_inline = false
		return
	_name_t -= dt
	if _name_t <= 0.0:
		_name_t = 0.4
		_place_name_field()
	var n := str(JavaScriptBridge.eval("window.OozeName?OozeName.take():''", true))
	if n != "":
		_rename_to(n)


# 0.20.11: "on the main screen a guide on how to [add to home screen] so new users can figure it" (Daniele -
# chat and keyboards work properly only in the installed home-screen app). Web build only; the small JS
# interface below detects display-mode: standalone / navigator.standalone, the platform from the user
# agent, and captures `beforeinstallprompt` so Android Chrome can install directly instead of a menu hunt.
const INSTALL_JS := """(()=>{if(window.OozeInstall)return;
function standalone(){try{return window.matchMedia('(display-mode: standalone)').matches||navigator.standalone===true}catch(e){return false}}
function platform(){const ua=navigator.userAgent||'';if(/iPad|iPhone|iPod/.test(ua)||(navigator.platform==='MacIntel'&&navigator.maxTouchPoints>1))return'ios';if(/Android/.test(ua))return'android';return'desktop'}
let deferred=null;
window.addEventListener('beforeinstallprompt',e=>{e.preventDefault();deferred=e});
let hidden=false;try{hidden=localStorage.getItem('ooze20-hide-install')==='1'}catch(e){}
window.OozeInstall={standalone:()=>standalone(),platform:()=>platform(),canPrompt:()=>deferred!==null,
hidden:()=>hidden,hide:()=>{hidden=true;try{localStorage.setItem('ooze20-hide-install','1')}catch(e){}},
install:()=>{if(!deferred)return false;deferred.prompt();deferred=null;return true}};})()"""


func _install_ui():
	## null off the web build, or wherever JavaScriptBridge itself is missing (native builds).
	if not OS.has_feature("web") or not Engine.has_singleton("JavaScriptBridge"):
		return null
	JavaScriptBridge.eval(INSTALL_JS, true)
	return JavaScriptBridge.get_interface("OozeInstall")


var _install_guide_open := false
var _install_platform := ""                          # cached when the guide opens: "ios" | "android"


func _install_available() -> bool:
	## MAIN only: web build, phone browsers only (hidden on desktop), not already installed, not dismissed.
	var ui = _install_ui()
	if ui == null or bool(ui.standalone()) or bool(ui.hidden()):
		return false
	return str(ui.platform()) in ["ios", "android"]


func _open_install() -> void:
	var ui = _install_ui()
	_install_platform = str(ui.platform()) if ui != null else "android"
	_install_guide_open = true
	show_main()


func _share_glyph(pos: Vector2, size_value: float) -> Control:
	## A small share-icon glyph for the iOS steps (Safari's Share button): a bordered box with an upward
	## arrow - no new art asset, just the UI font's arrow glyph over a thin outline square.
	var box := PanelContainer.new()
	box.position = pos
	box.custom_minimum_size = Vector2(size_value, size_value)
	box.size = Vector2(size_value, size_value)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.border_width_left = 2
	st.border_width_right = 2
	st.border_width_top = 2
	st.border_width_bottom = 2
	st.border_color = Color("e6f4f8")
	st.corner_radius_top_left = 4
	st.corner_radius_top_right = 4
	st.corner_radius_bottom_left = 4
	st.corner_radius_bottom_right = 4
	box.add_theme_stylebox_override("panel", st)
	var l := Label.new()
	l.text = "↑"
	l.add_theme_font_override("font", UI_FONT)
	l.add_theme_font_size_override("font_size", int(size_value * 0.7))
	l.add_theme_color_override("font_color", Color("e6f4f8"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(l)
	content.add_child(box)
	return box


func _install_guide_panel() -> void:
	## OLD-SCREENS (round 04, pattern A): MAIN's INSTALL guide as a 44 sheet (drawn last, on top) - the right steps for
	## this platform, INSTALL NOW where Chrome offered one (beforeinstallprompt), DON'T SHOW AGAIN (localStorage), CLOSE.
	var ui = _install_ui()
	if ui == null:                                    # shouldn't happen (the button that opens this needs it)
		_install_guide_open = false
		return
	var close := func():
		_install_guide_open = false
		show_main()
	var o := _s44("INSTALL THE GAME", "CHAT AND THE KEYBOARD WORK PROPERLY ONLY IN THE INSTALLED APP", 520, 214, 60, Callable(),
			Callable(), "", close, false)
	var st: Kit45.Stage = o[0]
	var x: float = o[1]
	var y: float = o[2]
	var steps := ["1. In Safari's toolbar, tap Share (a square with an arrow).", "2. Scroll down and tap \"Add to Home Screen\".",
			"3. Tap \"Add\": the game opens full-screen from there."] if _install_platform == "ios" else \
			["1. Open Chrome's menu (the ⋮ in the top right).", "2. Tap \"Add to Home screen\" or \"Install app\".",
			"3. Confirm \"Install\" / \"Add\"."]
	for i in range(steps.size()):
		_t44(st, x + 16.0, y + 56.0 + i * 22.0, 488, steps[i], 14.0, Kit45.INK44)
	var ky := y + 214.0 - 58.0
	st.key("KEY44", x + 16.0, ky, 190, 44, "DON'T SHOW AGAIN", func():
		_install_ui().hide()
		close.call()).size_pt = 13.0
	st.key("KEY44", x + 214.0, ky, 110, 44, "CLOSE", close)
	if _install_platform != "ios" and bool(ui.canPrompt()):
		Life44.gold(st.key("GOLD44", x + 520.0 - 16.0 - 172.0, ky, 172, 44, "INSTALL NOW", func():
			_install_ui().install()
			close.call()))


func show_leaderboard() -> void:
	_last_show = show_leaderboard              # a resize that changes the phone sizing rebuilds it (_fit)
	## LEADERBOARD = PROFILE > LEADERBOARD (45B): this season's online wins (server rooms, two or more players), four rows
	## a page; YOU last when you are not on the list. REFRESH at the top right.
	_meta_open("leaderboard", show_profile)
	var now := Time.get_datetime_dict_from_system(true)
	var st := _profile_tabs("LEADERBOARD", "OOZE / LEADERBOARD", func():
		_board_state = "idle"
		_meta_back("leaderboard", show_profile), "SEASON %s %d · ONLINE WINS" % [MONTHS[int(now["month"]) - 1], int(now["year"])])
	_page = "leaderboard"
	st.key("KEY44", st.W - 22.0 - 120.0, st.H - 66.0 - _k44(st), 120, _k44(st), "REFRESH", func():
		_board_state = "idle"
		show_leaderboard()).size_pt = 14.0
	if _board_state == "idle":
		_board_state = "loading"
		_load_board.call_deferred()                    # after this page is built (an offline answer comes back at once)
	var cols := [["RANK", 0], ["PLAYER", 80], ["WINS", 560]]
	var rows := []
	var acc := UiKit.accent(shell_f)
	## LIFE PASS Part 2 (LIFE-10): medals for 1-3, each player's avatar by favourite army (yours; others when the server sends
	## "faction"), your own row tinted in your seat colour (18 %).
	var meta := []                                     # per row: [rank, is_me, faction]
	for row in _board_rows:
		var me: bool = row.get("is_me", false) == true   # the server may send null
		var rk := int(row.get("rank", 0))
		rows.append([["" if rk in [1, 2, 3] else "#%d" % rk, str(row.get("name", "")) + ("  (YOU)" if me else ""), "%d" % int(row.get("wins", 0))],
				[UiKit.STAR, acc if me else Kit45.INK44, acc if me else Kit45.INK44]])
		var rf := ""
		if me:
			rf = _fav_army()
		elif row.get("faction") != null:
			rf = str(row.get("faction"))
		meta.append([rk, me, rf])
	if not _board_me.is_empty():                      # YOU, when you're not on the list
		var wins := int(_board_me.get("wins", 0))
		rows.append([["#%d" % int(_board_me.get("rank", 0)) if wins > 0 else "-", str(_board_me.get("name", "")) + "  (YOU)", "%d" % wins],
				[UiKit.STAR, acc, acc]])
		meta.append([0, true, _fav_army()])
	var deco := func(s2: Kit45.Stage, i: int, cy: float) -> void:
		var mt: Array = meta[i]
		if bool(mt[1]):
			_tint44(s2, 31.0 if HudI5.on() else 28.0, cy - 12.0, s2.W - (62.0 if HudI5.on() else 56.0), 24, Kit45.seat())
		var medal: Color = {1: Color8(240, 200, 70), 2: Color8(200, 205, 215), 3: Color8(205, 130, 70)}.get(int(mt[0]), Color(0, 0, 0, 0))
		if medal.a > 0.0:
			_dot44(s2, 46.0 + _in5(), cy, 9, medal)
			_t44(s2, 46.0 + _in5(), cy, 18, str(mt[0]), 11.0, Color8(14, 16, 18), true, 1, true)
		if UiKit.ACCENTS.has(str(mt[2])):
			Life44.inset(s2, Life44.avatar_tex(str(mt[2])), 114.0 + _in5(), cy - 11.0, 22, 22, 4.0)
	var empty := "No wins yet this season - win an online match against another player to open the board."
	if _board_state == "loading":
		empty = "Loading ..."
	elif _board_state == "offline":
		empty = "The leaderboard needs a connection."
	_table44(st, cols, rows, "leaderboard", show_leaderboard, empty, Callable(), deco, {1: 30.0})
	shell_raise()


func _load_board() -> void:
	var rows := await _account().leaderboard("season_wins", 50)
	_board_rows = rows
	_board_me = {}
	if not rows.any(func(r): return r.get("is_me", false) == true):   # not on the list: say where you stand (0.20.13)
		_board_me = await _account().my_season_wins()
	_board_state = "done" if _account().state != "offline" or not rows.is_empty() else "offline"
	if _page == "leaderboard":
		show_leaderboard()


func show_history() -> void:
	_last_show = show_history                  # a resize that changes the phone sizing rebuilds it (_fit)
	## MATCH HISTORY = PROFILE > MATCH HISTORY (45B): this device's matches + the account's online rounds, four a page;
	## › on the last page asks the server for older rounds.
	var a := _account()
	_meta_open("history", show_profile)
	var st := _profile_tabs("MATCH HISTORY", "OOZE / MATCH HISTORY", func():
		_history_state = "idle"
		_history_online = []
		_meta_back("history", show_profile), "MATCH HISTORY · THIS DEVICE" + (" + ONLINE" if a.signed_in() else "") + (" · LOADING ..." if _history_state == "loading" else ""))
	_page = "history"
	if _history_state == "idle" and a.signed_in():
		_history_state = "loading"
		_load_history.call_deferred(false)             # after this page is built
	## LIFE PASS Part 2 (LIFE-11): WIN green / LOSS red chips, the map's shot beside its name, both armies' avatars (YOU VS).
	var cols := [["RESULT", 0], ["MAP", 90], ["YOU VS", 330], ["DURATION", 520], ["DATE", 630]]
	var names := _map_names()
	var rows := []
	var meta := []                                     # per row: [result, colour, map code, my army, their army]
	for h in Progression.merge_history(Progression.history, _history_online):
		var won := bool(h.get("won", false))
		var draw := bool(h.get("draw", false))
		var res := "DRAW" if draw else ("WIN" if won else "LOSS")
		var rc := Color("9cb2bf") if draw else (Color("6fff2a") if won else Color("ff5a4a"))
		var mine := ""
		var theirs := ""
		for pl in h.get("players", []):
			if pl is Dictionary and pl.get("is_me", false) == true:
				mine = str(pl.get("faction", ""))
			elif pl is Dictionary and theirs == "":
				theirs = str(pl.get("faction", ""))
		var code := str(h.get("map", ""))
		var dur := int(h.get("duration_s", 0))
		rows.append([["", str(names.get(code, code)).replace("*", "").to_upper(), "",
				"%d:%02d" % [dur / 60, dur % 60], _date_text(int(h.get("t", 0)))],
				[rc, Kit45.INK44, Kit45.INK44, Kit45.INK44, Kit45.INK44_OFF]])
		meta.append([res, rc, code, mine, theirs])
	var deco := func(s2: Kit45.Stage, i: int, cy: float) -> void:
		var mt: Array = meta[i]
		_tint44(s2, 34.0 + _in5(), cy - 9.0, 52, 18, mt[1], 0.24)
		_t44(s2, 60.0 + _in5(), cy, 50, str(mt[0]), 11.0, mt[1], true, 1, true)
		Life44.inset(s2, UiKit.map_thumb(MapPool.thumb(str(mt[2]))), 124.0 + _in5(), cy - 11.0, 34, 22, 3.0)
		for q in range(2):
			var f := str(mt[3 + q])
			if UiKit.ACCENTS.has(f):
				Life44.inset(s2, Life44.avatar_tex(f), 364.0 + _in5() + 40.0 * q, cy - 11.0, 22, 22, 4.0)
		_t44(s2, 394.0 + _in5(), cy, 16, "vs", 12.0, Kit45.MUTED44, false, 1, true)
	var more := Callable()
	if a.signed_in() and _history_more and not _history_online.is_empty():
		more = func(): _load_history(true)
	_table44(st, cols, rows, "history", show_history, "No matches yet - finish one and it shows here.", more, deco, {1: 42.0})
	shell_raise()


func _load_history(more: bool) -> void:
	var before := ""
	if more and not _history_online.is_empty():
		before = str(_history_online[-1].get("started_at", ""))
	var rows := await _account().match_history(20, before)
	_history_online = (_history_online if more else []) + rows
	_history_more = rows.size() >= 20
	_history_state = "done"
	if _page == "history":
		show_history()


func _placed(c: Control) -> Control:
	## neon_panel() hands back an unparented panel; stack_add() moves nodes out of `content`.
	content.add_child(c)
	return c


func _map_names() -> Dictionary:
	## map code -> its name, from the pool's file names ("C-05-karth-carousel.json" -> "KARTH CAROUSEL").
	var out := {}
	for p in MapPool.all():
		var f: String = p.get_file().get_basename()
		out[f.substr(0, 4)] = f.substr(5).replace("-", " ").to_upper()
	return out


static func _date_text(t: int) -> String:
	## "27 SEP 14:05" in the player's own time zone.
	if t <= 0:
		return ""
	var d := Time.get_datetime_dict_from_unix_time(t + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	return "%d %s %02d:%02d" % [int(d["day"]), MONTHS[int(d["month"]) - 1], int(d["hour"]), int(d["minute"])]


func _buy_prompt(item: String, title: String, line: String, back: Callable) -> void:
	## OLD-05 (round 04): the UNLOCK sheet over the page - the price in SCRAP (and in CHIPS when it is sold for them), what
	## you have, CANCEL. BUY with SCRAP is the gold key.
	var price := Progression.price(item)
	var curs := ["soft", "premium"].filter(func(c): return price.has(c))
	var h := 112.0 + curs.size() * 52.0
	var o := _s44("UNLOCK " + title, "", 460, h, maxf(40.0, 160.0 - h / 2.0), Callable(), Callable(), "", back, false)
	var st: Kit45.Stage = o[0]
	var x: float = o[1]
	var y: float = o[2]
	_t44(st, x + 16.0, y + 40.0, 428, line, 14.0, Kit45.MUTED44)
	var yy := y + 62.0
	for cur in curs:
		var cost: int = price[cur]
		var have := Progression.balance(cur)
		var c: String = cur
		var b := st.key("GOLD44" if cur == "soft" else "KEY44", x + 16.0, yy, 210, 44, "BUY · " + Progression.amount_text(cost, cur, false), func():
			if Progression.spend(item, c):
				back.call(), false, have < cost)
		if cur == "soft" and have >= cost:
			Life44.gold(b)
		_t44(st, x + 238.0, yy + 22.0, 206, ("YOU HAVE " + Progression.amount_text(have, cur, false)) if have >= cost else
				"YOU HAVE %s · %s SHORT" % [Progression.amount_text(have, cur, false), Progression.amount_text(cost - have, cur, false)],
				12.0, Kit45.MUTED44 if have >= cost else DANGER44, false, 0, true)
		yy += 52.0
	st.key("KEY44", x + 16.0, y + h - 58.0, 150, 44, "CANCEL", back)


func _cosmetic_path(family: String, id: String) -> String:
	## A locked cosmetic's way in, for its row: the faction vat's wins, the tutorial for the Graduate vat.
	var item := Progression.cosmetic_item(family, id, _army)
	if item == "vat:graduate":
		return TutorialDirector.line("locked_cosmetic").to_upper()
	if family == "vat" and id == "faction":
		return "%d / %d WINS AS %s OR ITS CAMPAIGN" % [int(Progression.faction_stats(_army)["vat_wins"]),
				int(Rules.PROGRESSION["faction_vat_wins"]), "BLOOM" if _army == "bloom" else _army.to_upper()]
	return "UNLOCK WITH SCRAP OR CHIPS"


# ------------------------------------------------------------------ CAMPAIGN (CAMPAIGN-DESIGN.md §3)
# CAMPAIGN (Alpha 21 UI pass, screen system 09 / 28): the hub - one district's missions as image cards (Campaign.hub),
# district paging, CHAPTERS (the faction picker) and CITY MAP (the 3D district diorama, CampaignPage, its own canvas
# over the backdrop). The hub is the CAMPAIGN tab and the page a mission returns to (menu_open = "campaign").
# Screenshot / test args: --campaign-all (every playable mission open), --campaign-cfg=<path> (read progress from
# another file), --campaign-district=<id> (the district shown), --campaign-card=<key> (opens the CITY MAP on that
# card); the last two are used once per menu.
var _camp_page: CampaignPage
var _hub_f := ""                                   # UI: the campaign the hub shows ("" = yours, else the first with content)
var _hub_i := -1                                   # UI: its district (-1 = the district of the next mission)
var _camp_args_used := false


func _campaign_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--campaign-all":
			Campaign.all_open = true
		elif arg.begins_with("--campaign-cfg=") and Campaign.path != arg.substr(15):
			Campaign.path = arg.substr(15)
			Campaign.reload_all()                      # the top bar may have read the default file already


func _hub_faction() -> String:
	## The campaign on show: the one picked in CHAPTERS, else yours, else the first with content.
	for f in [_hub_f, faction] + Campaign.FACTION_ORDER:
		if f != "" and Campaign.has_content(f):
			return f
	return ""


func show_campaign() -> void:
	## The CAMPAIGN tab: the view used last - the CITY MAP (the 3D district diorama, the default: Daniele 2026-09-28)
	## or the mission CARDS (the hub, screen system 09, on the district of the next mission); each has a switch to the
	## other. A mission's return (main's menu_open "campaign") lands here too, so the city's star / bridge animations play.
	_campaign_args()
	_hub_i = -1
	if not _camp_args_used:
		_camp_args_used = true
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--campaign-card="):
				show_city_map()
				return
			if arg.begins_with("--campaign-district="):
				var ds := Campaign.districts(_hub_faction())
				for i in range(ds.size()):
					if str(ds[i]["id"]) == arg.substr(20):
						_hub_i = i
	if UiKit.campaign_view() == "cards":
		_show_hub()
	else:
		show_city_map()


func _show_hub() -> void:
	## "CAMPAIGN / VEX BIOENGINEERS", the district's name and blurb; its missions as FrameCards in a row that swipes
	## sideways (number, the mission's art, title, stars; CONTINUE / PLAY / REPLAY, LOCKED with the reason, IN
	## DEVELOPMENT with what it needs); district paging and the stars at the foot; CITY MAP and CHAPTERS top right.
	_last_show = _show_hub
	var cf := _hub_faction()
	var h := Campaign.hub(cf, _hub_i) if cf != "" else {}
	var area := shell_open("OOZE / CAMPAIGN / %s" % str(UiKit.NAMES.get(cf, "")), "campaign", Callable(),
			cf if cf != "" else faction)                # the campaign's colour; ALL CAMPAIGNS (top right) goes back (0.22.0)
	var x := shell_x()
	var w := content.size.x - x * 2.0
	var bh := 42.0
	var bw := maxf(UiKit.text_w(self, "ALL CAMPAIGNS", 15, true), UiKit.text_w(self, "CITY MAP", 15, true)) + 40.0
	var by := area.position.y + 18.0
	UiKit.btn(self, "ALL CAMPAIGNS", Vector2(content.size.x - x - bw, by), Vector2(bw, bh), show_chapters, "secondary", shell_f, 15)
	if h.is_empty():                                   # no campaign has content (never in this build)
		page_title(area, "CAMPAIGN", "COMING LATER.")
		return
	_hub_i = int(h["district_index"])
	UiKit.btn(self, "CITY MAP", Vector2(content.size.x - x - bw * 2.0 - 12.0, by), Vector2(bw, bh), func():
		UiKit.save_campaign_view("map")                # the view switch: CAMPAIGN reopens on the city map
		show_city_map(), "secondary", shell_f, 15)
	var top := page_title(area, "CAMPAIGN / " + str(h["faction_title"]), str(h["district_name"]))
	var blurb := str(h["district_blurb"])              # "District 1 - where ..." : the foot already says which district
	if blurb.begins_with("District ") and blurb.find(" - ") > 0:
		blurb = blurb.substr(blurb.find(" - ") + 3)
		blurb = blurb.left(1).to_upper() + blurb.substr(1)
	var bl := UiKit.label(self, blurb, 15, UiKit.MUTED)
	bl.clip_text = true
	bl.size = Vector2(w - bw * 2.0 - 24.0, UiKit.line_h(self, 15))
	_shell_add(bl, Vector2(x, top - 10.0))
	top += UiKit.line_h(self, 15) - 2.0
	# the foot: district paging, the district's stars, the campaign's total
	var th := UiKit.tap_h(self, 42.0)
	var fy := area.end.y - th - 12.0
	var n := int(h["district_count"])
	var i := _hub_i
	var prev := UiKit.btn(self, "‹", Vector2(x, fy), Vector2(th, th), func(): _hub_page(i - 1), "secondary", shell_f, 22)
	prev.disabled = i <= 0
	var dl := UiKit.label(self, "DISTRICT %d OF %d" % [i + 1, n], 15, UiKit.INK, true, 2)
	var dw := UiKit.text_w(self, dl.text, 15, true) + dl.text.length() * 2.0
	_shell_add(dl, Vector2(x + th + 14.0, fy + (th - dl.get_minimum_size().y) / 2.0))
	var nxt := UiKit.btn(self, "›", Vector2(x + th + 28.0 + dw, fy), Vector2(th, th), func(): _hub_page(i + 1), "secondary", shell_f, 22)
	nxt.disabled = i >= n - 1
	var ds := UiKit.label(self, "★  %d / %d" % [int(h["stars"]), int(h["stars_max"])], 16, UiKit.STAR if int(h["stars"]) > 0 else UiKit.MUTED)
	_shell_add(ds, Vector2(x + th * 2.0 + 48.0 + dw, fy + (th - ds.get_minimum_size().y) / 2.0))
	var tt := "CAMPAIGN STARS   ★  %d / %d" % [Campaign.stars_total(cf), Campaign.stars_max(cf)]
	var tl := UiKit.label(self, tt, 16, UiKit.STAR if Campaign.stars_total(cf) > 0 else UiKit.MUTED, true)
	_shell_add(tl, Vector2(content.size.x - x - UiKit.text_w(self, tt, 16, true), fy + (th - tl.get_minimum_size().y) / 2.0))
	# the mission cards
	var cards: Array = h["missions"]
	var gap := 16.0
	var ch := fy - 14.0 - top
	var cw := (w - gap * (cards.size() - 1)) / cards.size() if cards.size() <= 3 else (w + gap) / 3.35 - gap
	var row := _card_row(Vector2(x, top), Vector2(w, ch), cards.size(), cw, gap)
	var scroll: TouchScroll = row[0]
	var focus := 0
	for k in range(cards.size()):
		var c: Dictionary = cards[k]
		var st := str(c["state"])
		var key := str(c["key"])
		var card := FrameCard.make(self, Vector2(cw, ch), shell_f, scroll)
		card.set_number(str(c["number"]))
		card.set_art(str(c["backdrop"]))
		card.set_title(str(c["title"]))
		card.set_kicker("NEXT MISSION" if st == "next" else {"side": "SIDE MISSION", "duel": "RIVAL DUEL", "finale": "FINALE"}.get(str(c["kind"]), ""))
		card.set_state(st)
		match st:
			"dev":
				card.set_note("IN DEVELOPMENT · needs %s" % str(c["needs"]))
			"locked":
				card.set_note(str(c["unlock_hint"]))
			_:
				card.set_stars(int(c["stars"]), int(c["stars_max"]))
				if not mobile:                         # a phone's card keeps its art: the stars say enough
					card.set_note(str(Campaign.mission(key).get("story", "")))
		if st == "next":
			focus = k
		card.pressed.connect(func(): _hub_play(key))
		card.position = Vector2(k * (cw + gap), 0)
		(row[1] as Control).add_child(card)
	if (focus + 1) * (cw + gap) > w:                   # the next mission is past the fold: start the row there
		var sx := int(focus * (cw + gap))
		(func(): scroll.scroll_horizontal = sx).call_deferred()
	shell_raise()


func _card_row(pos: Vector2, dims: Vector2, n: int, cw: float, gap: float) -> Array:
	## [TouchScroll, inner]: a row of `n` cards `cw` wide that swipes sideways when it is wider than `dims`
	## (a thin scrollbar under it for the mouse).
	var scroll := TouchScroll.new()
	scroll.horizontal = true
	scroll.size = dims + Vector2(0, 14.0)
	var grab := UiKit.sb(Color(UiKit.accent(shell_f), 0.7), Color(0, 0, 0, 0), 0, 2)
	grab.set_content_margin_all(3)
	var track := UiKit.sb(Color(UiKit.FRAME, 0.35), Color(0, 0, 0, 0), 0, 2)
	track.set_content_margin_all(3)
	var hb := scroll.get_h_scroll_bar()
	for s in ["grabber", "grabber_highlight", "grabber_pressed"]:
		hb.add_theme_stylebox_override(s, grab)
	hb.add_theme_stylebox_override("scroll", track)
	_shell_add(scroll, pos)
	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.custom_minimum_size = Vector2(n * (cw + gap) - gap, dims.y)
	scroll.add_child(inner)
	if inner.custom_minimum_size.x > dims.x + 1.0:     # iOS: a row that swipes says so - a fade and a "›" over the
		var hint := Control.new()                      # cut card at the right edge, gone once the row is scrolled to its end
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hw := minf(cw * 0.45, 140.0)
		var g := Gradient.new()
		g.set_color(0, Color(UiKit.BASE, 0.0))
		g.set_color(1, Color(UiKit.BASE, 0.88))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_to = Vector2(1, 0)
		var fade := TextureRect.new()
		fade.texture = gt
		fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fade.size = Vector2(hw, dims.y)
		hint.add_child(fade)
		var arrow := UiKit.label(self, "›", 54, UiKit.accent(shell_f), true)
		arrow.position = Vector2(hw - arrow.get_minimum_size().x - 6.0, (dims.y - arrow.get_minimum_size().y) / 2.0)
		hint.add_child(arrow)
		hint.size = Vector2(hw, dims.y)
		_shell_add(hint, pos + Vector2(dims.x - hw, 0))
		var bar := scroll.get_h_scroll_bar()
		bar.value_changed.connect(func(v: float):
			if is_instance_valid(hint):
				hint.visible = v < bar.max_value - bar.page - 4.0)
	return [scroll, inner]


func _hub_page(i: int) -> void:
	_hub_i = i
	_show_hub()


func _hub_play(key: String) -> void:
	## CONTINUE / PLAY / REPLAY on a card (a locked or IN DEVELOPMENT one does nothing): the mission's briefing.
	var m := Campaign.mission(key)
	if not (Campaign.playable(m) and Campaign.is_open(key)):
		return
	UiKit.save_last_faction(Campaign.faction_of(key))   # UI: HOME's hero is the faction played last
	main.SEAT_FACTIONS[main.HUMAN] = faction           # your pick: the briefing's accent, the menu's after the mission
	if main.has_method("start_mission"):
		main.call("start_mission", key, colour)


func show_chapters() -> void:
	## CAMPAIGN CHAPTERS (screen system 28): one card per faction (Campaign.episodes) - its character, OPEN CAMPAIGN /
	## LOCKED / COMING LATER, its stars; the open one opens its hub. The overall progress at the foot.
	_last_show = show_chapters
	var area := shell_open("OOZE / CAMPAIGN", "campaign", Callable(), _hub_faction() if _hub_faction() != "" else faction)   # the tab's page
	var x := shell_x()
	var w := content.size.x - x * 2.0
	var top := page_title(area, "CAMPAIGN", "CHOOSE YOUR SYNDICATE.")
	var th := UiKit.tap_h(self, 36.0)
	var fy := area.end.y - th - 10.0
	var pt := Campaign.progress_total()
	var pl := UiKit.label(self, "CAMPAIGN PROGRESS   ★  %d / %d" % [pt.x, pt.y], 16, UiKit.STAR if pt.x > 0 else UiKit.MUTED, true)
	_shell_add(pl, Vector2(x, fy + (th - pl.get_minimum_size().y) / 2.0))
	var eps := Campaign.episodes()
	var gap := 14.0
	var ch := fy - 12.0 - top
	var cw := (w - gap * (eps.size() - 1)) / eps.size()
	var min_w := 290.0 if UiKit.pt(self) > 0.0 else 210.0
	if cw < min_w:
		cw = (w + gap) / 3.4 - gap
	var row := _card_row(Vector2(x, top), Vector2(w, ch), eps.size(), cw, gap)
	for k in range(eps.size()):
		var ep: Dictionary = eps[k]
		var f := str(ep["faction"])
		var st := str(ep["state"])
		var card := FrameCard.make(self, Vector2(cw, ch), f, row[0])
		card.art_frac = 0.5
		card.set_hero(f)
		card.set_title(UiKit.NAMES.get(f, f.to_upper()), UiKit.SUBS.get(f, ""))
		card.set_kicker({"open": "CAMPAIGN", "locked": "LOCKED"}.get(st, "COMING LATER"))
		match st:
			"open":
				card.set_state("next")
				card.set_action("PLAY  →")
				card.set_note("%s  ·  ★ %d / %d" % [str(ep["title"]), int(ep["stars"]), int(ep["stars_max"])])
			"locked":
				card.set_state("locked")
				card.set_note("%s  ·  not unlocked yet" % str(ep["title"]))
			_:
				card.set_state("coming")
				card.set_note("Campaign not yet available")
		if st == "open":
			card.pressed.connect(func():
				_hub_f = f
				_hub_i = -1
				show_campaign())                       # its city map (or the cards, the view used last)
		card.position = Vector2(k * (cw + gap), 0)
		(row[1] as Control).add_child(card)
	shell_raise()


func show_city_map() -> void:
	## CITY MAP: the 3D district diorama (CampaignPage - the campaign as the sinking city; its own canvas, animations
	## and cards); BACK returns to the hub.
	_last_show = Callable()                            # CampaignPage fits itself; a rebuild would reset its camera
	clear_page("city")
	_page = "campaign"
	_campaign_args()
	_camp_page = CampaignPage.new()
	_camp_page.standalone_backdrop = false
	_camp_page.set_faction(_hub_faction() if _hub_faction() != "" else faction)
	_camp_page.set_mobile(mobile)
	_camp_page.view_switch = "CARDS"
	_camp_page.back_pressed.connect(show_chapters)       # UI (0.22.0): BACK to every campaign, the tab's page
	_camp_page.view_pressed.connect(func():
		UiKit.save_campaign_view("cards")
		_show_hub())
	_camp_page.play_pressed.connect(func(key: String):
		UiKit.save_last_faction(_camp_page.faction)     # UI: HOME's hero is the faction played last
		main.SEAT_FACTIONS[main.HUMAN] = faction       # your pick: the briefing's accent, the menu's after the mission
		if main.has_method("start_mission"):          # main.gd's mission launcher (the campaign session adds it)
			main.call("start_mission", key, colour))
	add_child(_camp_page)
	content.tree_exiting.connect(_camp_page.queue_free)   # the next page's clear_page takes it away
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--campaign-district="):
			var id := arg.substr(20)
			for i in range(Campaign.districts(_camp_page.faction).size()):
				if str(Campaign.districts(_camp_page.faction)[i]["id"]) == id:
					_camp_page.show_district(i, false)
		elif arg.begins_with("--campaign-card="):
			_camp_page.open_card(arg.substr(16))


# ------------------------------------------------------------------ ARMIES (army presets, SKILLS 2.0; UI: screens 06-08)
const LOCK_COL := Color("ffb12b")                  # ARMIES: a locked skill or look, its price, its way in
const STAT_ROWS := [["speed", "SPEED"], ["health", "HEALTH"], ["attack", "ATTACK"], ["production", "PRODUCTION"],
		["garrison", "GARRISON"]]


func show_armies(f: String = "", back: Callable = Callable()) -> void:
	_last_show = func(): show_armies(f, back)                  # a resize that changes the phone sizing rebuilds it (_fit)
	## Daniele (0.18.7): "time to add armies presets and skills (its own new menu item where you select what
	## skill each of your factions will use, follow the skill file from faction ultimates and ability pool)".
	## UI (Alpha 21, screen 06): the five-faction roster (tap: that faction's preset, and the page takes its accent),
	## the open faction's character, trait and stats, its three slots - 01 active and 02 map (tap: SKILLS, the
	## pools), the fixed ultimate - COSMETICS and RESET. A top-level tab (HOME, the tab bar); a subflow with BACK
	## when FACTION, SETUP or the lobby opened it. Saved on the device at once.
	if f != "":
		_army = f
	if _army == "":
		_army = faction
	if back.is_valid():
		_army_back = back
	if not _army_back.is_valid():
		_army_back = show_main
	if Net.in_room() and _army_back == show_main:      # LOBBY FIXES (0.31.21): in a room ARMIES is the lobby's subflow
		_army_back = show_lobby                        # (SAVE · LOBBY sends the pick to the room)
	var rlock := Net.in_room() and Net.ready_locked()  # READY in a room: the room keeps your skills until you UN-READY
	var sub := _army_back != show_main
	if HudI5.on():                                     # TEST (--hud-i5): Astra's painted page
		if not sub and _keep("armies"):
			return
		bare_open("OOZE / ARMIES", "armies", (func(): _leave_armies()) if sub else Callable())
		room("pages")
		ArmiesI5.draw(self, sub, rlock)
		return
	## menu44 03 / 04 (Daniele "Yes, lock and build" 2026-12-03): ARMIES + its sub-line; the faction row (five 104 pt keys,
	## their dots) with SKILLS / CUSTOM at the right; SKILLS = the faction panel (name, picture, trait, stats) and the skills
	## panel (the ultimate + RESET, the ACTIVE and MAP rows of 50 pt keys); CUSTOM = the wardrobe (_customize_body).
	var st := _page44("OOZE / ARMIES", "armies", "ARMIES", ("YOU'RE READY · UN-READY IN THE ROOM TO CHANGE" if rlock else "SKILLS · PICK ONE OF EACH")
			if _army_tab != "customize" else "CUSTOMIZE · COMING SOON",
			(func(): _leave_armies()) if sub else Callable(), _army)
	var R := st.W - 22.0
	if sub:                                            # ROUND 4 (Daniele: "no way to go back to the room lobby"): one big way back, in the header
		var to_lobby := Net.in_room() or _army_back == show_factions or _army_back == show_setup
		var sb := st.key("KEY44", 210, 5, 170, 44, "SAVE · LOBBY" if to_lobby else "SAVE · BACK", _save_armies)
		sb.size_pt = 13.0
		sb.reparent(top_bar)
	for i in range(FACTIONS.size()):
		var tf: String = FACTIONS[i]
		var fb := st.key("KEY44", 22.0 + 112.0 * i, 62, 104, 44, str(UiKit.NAMES[tf]), func():
			_skill_tip = ""
			show_armies(tf), tf == _army)
		fb.left44 = true
		fb.size_pt = 13.0
		fb.label_box44 = Rect2(44, 0, 58, 44)          # life pass Part 2: the 32 pt avatar at the left, the name beside it
		Life44.avatar(st, tf, 22.0 + 112.0 * i + 6.0, 68, 32)
	Life44.chosen_frame(st, 22.0 + 112.0 * FACTIONS.find(_army), 62, 104, 44, _army)
	st.key("KEY44", R - 192.0, 62, 92, 44, "SKILLS", func():
		_army_tab = "skills"
		show_armies(), _army_tab != "customize").size_pt = 13.0
	st.key("KEY44", R - 92.0, 62, 92, 44, "CUSTOM", func():
		_army_tab = "customize"
		show_armies(), _army_tab == "customize").size_pt = 13.0
	if _army_tab == "customize":
		if Cosmetics.SKINS:
			_customize_body(st)
		else:
			_custom_soon44(st)
		shell_raise()
		return
	## LIFE PASS Part 2 (LIFE-03): the army's hero as a picture card (no goo pool; sub-line + name on it), the trait, and four
	## stat rows (the game's speed / health / attack / garrison icons, a bar in the faction colour, the value).
	_panel44(st, 22, 114, 170, 195)
	var subn := str(UiKit.SUBS.get(_army, ""))
	var hc := st.key("KEY44", 30, 122, 154, 108, "", Callable())
	hc.text = "HERO " + str(UiKit.NAMES[_army])
	hc.focus_mode = Control.FOCUS_NONE
	Life44.unit_card(hc, _army, 0.125, Vector2(0.66, 0.93), _picked != "" and _picked != _army)
	_picked = _army
	_t44(st, 40, 190, 136, subn if subn != "" else "OOZE", 11.0, Kit45.TEAL44)
	_t44(st, 40, 202, 136, str(UiKit.NAMES[_army]), 16.0, Kit45.INK44, true)
	var ftrait: Array = Rules.faction_trait(_army)
	_t44(st, 34, 237, 150, str(ftrait[0]).to_upper(), 12.5, Kit45.INK44, true)
	var stats := [["speed", "SPD", "speed"], ["health", "HP", "health"], ["attack", "ATK", "attack"], ["garrison", "GAR", "garrison"]]
	for j in range(stats.size()):
		var y := 258.0 + 13.0 * j
		var v := Rules.stat(_army, str(stats[j][0]))
		st.pic(UiKit.tex("res://assets/icons/%s.png" % str(stats[j][2])), 35, y - 5.0, 10, 10, false, Kit45.MUTED44)
		_t44(st, 50, y, 30, str(stats[j][1]), 11.0, Kit45.MUTED44, false, 0, true)
		_bar44(st, 82, y - 4.0, 70, minf(1.0, v / 1.2), UiKit.accent(_army))
		_t44(st, 184, y, 32, "%d%%" % roundi(v * 100.0), 11.0, Kit45.INK44, false, 2, true)
	var x0 := 200.0
	_panel44(st, x0, 114, R - x0, 195)
	var ult: String = Rules.FACTION_ULTIMATE_ID[_army]
	var rects := {}
	var un := ArmyPresets.skill_name(ult).to_upper()
	var ub := st.key("KEY44", x0 + 8.0, 122, R - x0 - 16.0 - 104.0, 44, un,
			func(): _toggle_tip(ult, _skills_slot), _skill_tip == ult)
	ub.left44 = true
	ub.size_pt = 14.0
	var unw := UiKit.text_w(self, un, 14.0, true) / st.u
	ub.label_box44 = Rect2(40, 0, unw + 8.0, 44)     # life pass: the ultimate's icon, its name, the charge dim beside it
	ub.text = "%s   ~%d s charge" % [un, int(Rules.ult_charge_time(ult))]
	var uic := Life44.skill_tex(ult)
	if uic != null:
		st.pic(uic, x0 + 18.0, 132, 24, 24)
	else:
		st.pic(ArmyPresets.icon(ult), x0 + 20.0, 134, 20, 20, false, Kit45.INK44)
	_t44(st, x0 + maxf(160.0, 76.0 + unw), 144, 140, "~%d s charge" % int(Rules.ult_charge_time(ult)), 13.0, Kit45.MUTED44, false, 0, true)
	rects[ult] = st.R(x0 + 8.0, 122, R - x0 - 16.0 - 104.0, 44)
	st.key("KEY44", R - 8.0 - 96.0, 122, 96, 44, "RESET", func():
		ArmyPresets.reset(_army)
		_preset_changed()
		show_armies(), false, rlock or ArmyPresets.is_default(_army)).size_pt = 13.0
	var lo := ArmyPresets.loadout_for(_army)
	var rows := [["ACTIVE SKILL · PICK ONE", Rules.ACTIVE_SKILLS, "active"], ["MAP SKILL · PICK ONE", Rules.MAP_SKILLS, "map"]]
	for row in range(2):
		var y := 172.0 + 68.0 * row
		var ids: Array = rows[row][1]
		var slot: String = rows[row][2]
		_t44(st, x0 + 10.0, y, 300, str(rows[row][0]), 11.0, Kit45.TEAL44)
		var n := ids.size()
		var w := (R - x0 - 16.0 - 6.0 * (n - 1)) / float(n)
		for i in range(n):
			var sid: String = ids[i]
			var kx := x0 + 8.0 + i * (w + 6.0)
			var open := Progression.is_unlocked("skill:" + sid)
			var kb := st.key("KEY44", kx, y + 14.0, w, 50, "", func():
				if Progression.is_unlocked("skill:" + sid) and not rlock:   # (READY: the tip shows, nothing changes)
					ArmyPresets.set_pick(_army, slot, sid)
					_preset_changed()
				_skill_tip = sid
				show_skills(slot), lo.get(slot, "") == sid)
			var nm := ArmyPresets.skill_name(sid).to_upper()
			kb.tooltip_text = nm
			rects[sid] = st.R(kx, y + 14.0, w, 50)
			var ink := Kit45.INK44 if open else Kit45.INK44_OFF
			var sic := Life44.skill_tex(sid)                # life pass Part 2: the armies43 skill art (26 pt), dimmed while locked
			if sic != null:
				st.pic(sic, kx + w / 2.0 - 13.0, y + 20.0, 26, 26, false, Color.WHITE if open else Color(0.45, 0.45, 0.45))
			else:
				_ring44(st, kx + w / 2.0, y + 30.0, 9.0, ink)
				st.pic(ArmyPresets.icon(sid), kx + w / 2.0 - 6.5, y + 23.5, 13, 13, false, Color(ink, 1.0)).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_t44(st, kx + w / 2.0, y + 55.0, w - 4.0, str(SKILL_SHORT44.get(nm, nm.split(" ")[0])), 11.0, ink, true, 1, true)
	if _skill_tip != "" and rects.has(_skill_tip):
		_skill_popup(_skill_tip, rects[_skill_tip], _skills_slot)
	shell_raise()


const SKILL_SHORT44 := {}   # 0.31.2: one-word names (was RELAY HACK -> RELAY)   # menu44 03: the key's one word, else the first (the popup / tooltip keep the full name)


var _army_tab := "skills"                          # ARMIES: the open tab ("skills" | "customize")
var _skills_slot := "active"


func _title_right() -> float:
	## The right edge a page's title-row controls end at: the margin, or left of page_title's BACK link.
	var r := content.size.x - shell_x()
	if shell_back.is_valid() and not shell_slim:
		r -= UiKit.text_w(self, "←  BACK", 15, true) + 20.0 + 18.0
	return r


func _stat_glyph(c: Control, kind: String, s: float, col: Color) -> void:
	## A small line icon per stat (drawn; no art for them yet): SPEED chevrons, HEALTH cross, ATTACK sword,
	## PRODUCTION goo drop, GARRISON shield.
	var w := maxf(1.5, s * 0.12)
	match kind:
		"speed":
			for k in [0.0, 0.38]:
				c.draw_polyline(PackedVector2Array([Vector2(s * (0.12 + k), s * 0.15), Vector2(s * (0.48 + k), s * 0.5),
						Vector2(s * (0.12 + k), s * 0.85)]), col, w, true)
		"health":
			c.draw_rect(Rect2(s * 0.38, s * 0.08, s * 0.24, s * 0.84), col)
			c.draw_rect(Rect2(s * 0.08, s * 0.38, s * 0.84, s * 0.24), col)
		"attack":
			c.draw_line(Vector2(s * 0.15, s * 0.85), Vector2(s * 0.88, s * 0.12), col, w, true)
			c.draw_line(Vector2(s * 0.12, s * 0.55), Vector2(s * 0.45, s * 0.88), col, w, true)
		"production":
			var pts := PackedVector2Array([Vector2(s * 0.5, s * 0.05)])
			for k in range(13):
				var a := PI * (0.0 - 0.15 + 1.3 * k / 12.0) + PI * -0.0
				pts.append(Vector2(s * 0.5, s * 0.62) + Vector2(cos(a - PI * 0.0), sin(a)) * s * 0.32 * Vector2(1, 1))
			pts.append(Vector2(s * 0.5, s * 0.05))
			c.draw_polyline(pts, col, w, true)
		"garrison":
			c.draw_polyline(PackedVector2Array([Vector2(s * 0.5, s * 0.05), Vector2(s * 0.88, s * 0.2), Vector2(s * 0.82, s * 0.6),
					Vector2(s * 0.5, s * 0.95), Vector2(s * 0.18, s * 0.6), Vector2(s * 0.12, s * 0.2), Vector2(s * 0.5, s * 0.05)]), col, w, true)


func _kept_h(items: Array, heights: Array, drop: int) -> float:
	## _army_identity's text block height with the optional lines up to `drop` left out.
	var s := 0.0
	for i in range(items.size()):
		if items[i][7] == 0 or items[i][7] > drop:
			s += heights[i]
	return s


func _icon_box(id: String, pos: Vector2, s: float, col: Color, parent: Control = null) -> void:
	## A skill's line icon (ArmyPresets.icon) in a small dark clipped square framed in `col`.
	var box := Panel.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", UiKit.sb(Color(UiKit.BASE, 0.9), Color(col, 0.55), 1, 6))
	box.position = pos
	box.size = Vector2(s, s)
	if parent != null:
		parent.add_child(box)
	else:
		content.add_child(box)
	skill_icon(id, pos + Vector2.ONE * s * 0.14, Vector2.ONE * s * 0.72, col, parent)


var _skills_args := false                          # SKILLS: the screenshot arg below was read


var _skill_tip := ""                               # SKILLS: the skill whose description popup is open ("" none)
var _tile_fs := 14.0                               # SKILLS: the one tile font (all 14 tiles)
var _tile_ic := 40.0                               # SKILLS: the one tile icon size


func show_skills(slot: String = "active") -> void:
	## ARMIES > SKILLS is a tab of ARMIES since the split (2026-11-05); old callers land on it.
	if not _skills_args:                              # screenshot args: --skills-slot=map, --skills-tip=<id>
		_skills_args = true
		for a in OS.get_cmdline_user_args():
			if a == "--skills-slot=map":
				slot = "map"
			elif a.begins_with("--skills-tip="):
				_skill_tip = a.substr(13)
	_skills_slot = slot
	_army_tab = "skills"
	show_armies()


func _toggle_tip(id: String, slot: String) -> void:
	_skill_tip = "" if _skill_tip == id else id
	show_skills(slot)


func _name_lines(t: String, fs: float, room: float) -> int:
	## How many lines a tile name needs at font fs in width room, wrapping on whole words (99 = a word doesn't fit).
	var lines := 1
	var cur := ""
	for word in t.split(" "):
		if UiKit.text_w(self, word, fs, true) > room:
			return 99
		var tryl := word if cur == "" else cur + " " + word
		if UiKit.text_w(self, tryl, fs, true) > room:
			lines += 1
			cur = word
		else:
			cur = tryl
	return lines


func _skill_popup(id: String, at: Rect2, slot: String) -> void:
	## OLD-SCREENS (round 04, pattern A): a skill's detail as a 44 sheet over ARMIES - name, cooldown / charge, NEEDS RELAYS,
	## the full sentence, its state; BACK closes (so does a tap outside), the gold key UNLOCKs a locked skill (else DONE).
	var sk: Dictionary = Rules.SKILLS[id]
	var is_ult: bool = id == Rules.FACTION_ULTIMATE_ID[_army]
	var locked: bool = not is_ult and not Progression.is_unlocked("skill:" + id)
	var lo := ArmyPresets.loadout_for(_army)
	var equipped: bool = is_ult or lo.get("active", "") == id or lo.get("map", "") == id
	var sub := ("~%d S CHARGE · ENEMY KILLS SPEED IT UP" % int(Rules.ult_charge_time(id))) if is_ult else ("%s CD" % ArmyPresets.cd_text(id))
	if sk.get("needs_relays", false):
		sub += " · NEEDS RELAYS"
	var state := "ULTIMATE · FIXED" if is_ult else ("EQUIPPED" if equipped else ("LOCKED" if locked else ""))
	var close := func():
		_skill_tip = ""
		show_skills(slot)
	var price := Progression.amount_text(int(Rules.PRICES["skill"]["soft"]), "soft", false)
	var unlock := func():
		_skill_tip = ""
		_buy_prompt("skill:" + id, ArmyPresets.skill_name(id).to_upper(),
				"Unlocks %s for every faction's loadout. SCRAP only." % ArmyPresets.skill_name(id), func(): show_skills(slot))
	var o := _s44(ArmyPresets.skill_name(id).to_upper(), sub.to_upper(), 520, 176, 64, close, unlock if locked else close,
			("UNLOCK · " + price) if locked else "DONE", close)
	var st: Kit45.Stage = o[0]
	var x: float = o[1]
	var y: float = o[2]
	var t := Life44.skill_tex(id)
	var tx := x + 16.0
	if t != null:
		Life44.inset(st, t, x + 16.0, y + 56.0, 64, 64, 6.0)
		tx = x + 92.0
	st.txt(str(sk["desc"]), tx, y + 54.0, x + 520.0 - 16.0 - tx, 86, 14.0, Kit45.INK44, false, 0, 4)
	if state != "":
		_t44(st, tx, y + 148.0, 300, state, 12.0, Kit45.TEAL44 if not locked else DANGER44, true)


func _check(parent: Control, pos: Vector2, s: float, col: Color) -> void:
	## The check mark (assets/icons/check.png) in a colour.
	var r := TextureRect.new()
	r.texture = load("res://assets/icons/check.png")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate = col
	r.position = pos
	r.size = Vector2(s, s)
	parent.add_child(r)


func _quiet_bar(scroll: ScrollContainer) -> void:
	## A thin, quiet scroll bar for the ARMIES pages' lists (the theme's default is a wide grey one); vertical only.
	if scroll is TouchScroll:
		(scroll as TouchScroll).horizontal = false      # the setter turns sideways scrolling off
	for bar in [scroll.get_v_scroll_bar(), scroll.get_h_scroll_bar()]:
		bar.add_theme_stylebox_override("scroll", UiKit.sb(Color(UiKit.FRAME, 0.25), Color(0, 0, 0, 0), 0, 2))
		bar.add_theme_stylebox_override("grabber", UiKit.sb(Color(UiKit.FRAME, 0.9), Color(0, 0, 0, 0), 0, 2))
		bar.add_theme_stylebox_override("grabber_highlight", UiKit.sb(Color(UiKit.MUTED, 0.8), Color(0, 0, 0, 0), 0, 2))
		bar.add_theme_stylebox_override("grabber_pressed", UiKit.sb(Color(UiKit.MUTED, 0.9), Color(0, 0, 0, 0), 0, 2))
		for s in ["scroll", "grabber", "grabber_highlight", "grabber_pressed"]:
			(bar.get_theme_stylebox(s) as StyleBoxFlat).set_content_margin_all(0)
		bar.custom_minimum_size = Vector2(6, 6)


func _scroll_later(scroll: ScrollContainer, v: float) -> void:
	## Scrolls once the list has its size (two frames after the page is built).
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(scroll):
		if scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
			scroll.scroll_vertical = int(maxf(v, 0.0))
		else:
			scroll.scroll_horizontal = int(maxf(v, 0.0))


func _preset_changed() -> void:
	## In a room, your preset for the faction you play is your loadout: resend it.
	if Net.in_room() and _army == faction:
		ArmyPresets.send_to(Net, faction)


func _save_armies() -> void:
	## ROUND 4: ARMIES' SAVE (each tap already saves the loadout): from the ARMY page or a lobby, the faction on show
	## becomes yours and you land back in the lobby (PLAY VS AI or the room); elsewhere, the page that opened it.
	var back := _army_back
	if back == show_factions or back == show_setup or Net.in_room():
		faction = _army if _army != "" else faction
		_army_back = Callable()
		_army = ""
		_choose_faction()
		return
	_leave_armies()


func _leave_armies() -> void:
	var back := _army_back
	_army_back = Callable()
	_army = ""
	if Net.in_room():
		ArmyPresets.send_to(Net, faction)
	back.call()


# ------------------------------------------------------------------ ARMIES > COSMETICS (0.19.0, spec E/I; UI: screen 08)
const COSMETIC_FAMILIES := ["vat", "machinegoon", "laser", "forge", "monster_hub", "monster"]
const COSMETIC_FAMILY_LABEL := {"territory": "TERRITORY", "vat": "VAT", "machinegoon": Rules.GAT_CAPS, "laser": "LASER",
		"forge": "FORGE", "monster_hub": "MONSTER HUB", "monster": "MONSTER"}
const WARDROBE_CATS := ["territory", "vat", "machinegoon", "laser", "forge", "monster_hub", "monster"]
const TERRITORY_LOOKS := {"neon": ["NEON", "Your colour in neon on the decks, piers and platform rims you hold."],
		"goo": ["GOO", "A slab of goo in your player colour over everything you hold; it spreads as you capture."]}
var _ward_cat := "vat"                             # COSMETICS: the open category ("territory" or a Cosmetics family)
var _ward_sel := {}                                # COSMETICS: category -> the look on preview (not equipped yet)
var _ward_tier := 2                                # COSMETICS: the tier the vat / Machinegoon preview shows
var _ward_args := false                            # COSMETICS: the screenshot args below were read


func show_cosmetics(f: String = "") -> void:
	## A look per structure family, per faction (GAME-BIBLE sec17; Daniele, 2026-09-27): DEFAULT / the
	## faction set / GRADUATE / the skin lines for vats, DEFAULT / SPITTER / PEPPERBOX for the
	## Machinegoon, and so on - saved in user://armies.cfg (ArmyPresets), applied at match start
	## (main.gd's Cosmetics.set_loadout) and sent along with the skill loadout online (ArmyPresets.send_to).
	## UI (Alpha 21, screen 08, the wardrobe; Daniele: "needs lots of improvement"): the faction at the top right, the
	## categories on the left (TERRITORY - CORE, every faction - then the six families), ONE large turning preview of
	## the look on selection (its tier switchable for vats and Machinegoons), the category's looks as tiles
	## (EQUIPPED / on preview / LOCKED with its way in), and EQUIP - or UNLOCK (_buy_prompt) for a locked look.
	if not _ward_args:                                # screenshot args: --wardrobe-cat=<category> --wardrobe-look=<id>
		_ward_args = true
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--wardrobe-cat="):
				_ward_cat = arg.substr(15)
			elif arg.begins_with("--wardrobe-look="):
				_ward_sel[_ward_cat] = arg.substr(16)
			elif arg.begins_with("--wardrobe-wear="):   # <family>:<id> worn, in a throwaway save (screenshots)
				ArmyPresets.path = "user://shot-armies.cfg"
				var fw := arg.substr(16).split(":")
				ArmyPresets.set_cosmetic_pick(f if f != "" else (_army if _army != "" else faction), fw[0], fw[1])
	if f != "" and f != _army:
		_ward_sel = {}                                  # another faction: its own saved picks
	if f != "":
		_army = f
	_army_tab = "customize"
	show_armies()


const WARD_TILE := {"territory": "NEON", "vat": "VAT", "forge": "FORGE", "laser": "LASER", "machinegoon": Rules.GAT_TILE,
		"monster_hub": "HUB", "monster": "MONSTER"}


func _custom_soon44(st: Kit45.Stage) -> void:
	## SKINS OUT (Daniele 2026-12-03: "all old skins needs to be removed as they don t fit anymore, change customize to coming
	## soon"): CUSTOM is one COMING SOON card in the menu44 style (the HOME console's CAMPAIGN / TRAINING section: teal kicker,
	## cream title, muted caption, a disabled SOON key) and the way back to SKILLS. No picker; every seat plays the standard look.
	var R := st.W - 22.0
	var w := R - 22.0
	_panel44(st, 22, 114, w, 195)
	var cx := 22.0 + w / 2.0
	_t44(st, cx, 140, w - 40.0, "CUSTOMIZE", 13.0, Kit45.TEAL44, true, 1)
	_t44(st, cx, 162, w - 40.0, "COMING SOON", 31.5, Kit45.INK44, true, 1)
	_t44(st, cx, 206, w - 40.0, "New looks for the 3.0 armies are being made. Every army plays the standard look.", 13.0, Kit45.MUTED44, false, 1)
	st.key("KEY44", cx - 162.0, 245, 156, 44, "SOON", Callable(), false, true).size_pt = 14.0
	st.key("KEY44", cx + 6.0, 245, 156, 44, "SKILLS", func():
		_army_tab = "skills"
		show_armies()).size_pt = 14.0


func _customize_body(st: Kit45.Stage) -> void:
	## CUSTOM = menu44 04: the families (2 x 4 keys, 58 x 44), the preview panel (faction · family, the look's name, the LIVE
	## 3D model on the seat-lit pedestal, T1-T4 tier keys), eight look cards (render, name; LOCKED dimmed, EQUIPPED tagged),
	## the detail line and the gold EQUIP / UNLOCK / EQUIPPED key. Every look of a family fits at once (no scrolling).
	var cat := _ward_cat if _ward_cat in _ward_cats() else "vat"
	var looks: Array = TERRITORY_LOOKS.keys() if cat == "territory" else Cosmetics.OPTIONS[cat]
	var played := ArmyPresets.cosmetic_loadout_for(_army)          # what plays (a locked pick plays as the default)
	var saved := ArmyPresets.cosmetic_loadout_for(_army, true)     # the picks as saved
	var equipped: String = ArmyPresets.core_territory if cat == "territory" else str(played[cat])
	var sel := str(_ward_sel.get(cat, ArmyPresets.core_territory if cat == "territory" else str(saved[cat])))
	if not sel in looks:
		sel = equipped
	var seat := Kit45.seat()
	var R := st.W - 22.0
	var by := st.H - 110.0
	var cats := _ward_cats()
	for i in range(mini(cats.size(), 8)):
		var cc: String = cats[i]
		var tx := 22.0 + (i % 2) * 64.0
		var ty := 114.0 + (i / 2) * 50.0
		var tb := st.key("KEY44", tx, ty, 58, 44, "", func():
			_ward_cat = cc
			show_cosmetics(), cc == cat)
		tb.tooltip_text = COSMETIC_FAMILY_LABEL[cc]
		# the family word in Rajdhani: Russo at the phone's 12.5 pt floor overruns a 58 pt key (GATLING, MONSTER)
		_t44(st, tx + 29.0, ty + 22.0, 54, str(WARD_TILE.get(cc, cc.to_upper())), 13.0, Kit45.INK44, false, 1, true)
	var x0 := 158.0
	_panel44(st, x0, 114, 200, 195)
	_t44(st, x0 + 12.0, 122, 176, ("ALL FACTIONS" if cat == "territory" else str(UiKit.NAMES[_army])) + " · " + str(COSMETIC_FAMILY_LABEL[cat]), 11.0, Kit45.TEAL44)
	_t44(st, x0 + 12.0, 134, 176, _ward_look_name(cat, sel).to_upper(), 15.0, Kit45.INK44, true)
	var ped := st.piece("PEDESTAL-RING", x0 + 50.0, 204, 100, 30, "STATIC", "136x31pt")
	ped.tints = {"seat": seat}
	var tiers := {"vat": 4, "machinegoon": 3}.get(cat, 0) as int
	var pv: WardrobePreview = null
	var vr := st.R(x0 + 10.0, 150, 180, 82)
	if cat == "territory":
		_t44(st, x0 + 100.0, 190, 180, str(TERRITORY_LOOKS[sel][0]), 30.0, seat, true, 1, true)
	else:
		var tier := clampi(_ward_tier, 1, tiers) if tiers > 0 else 0
		pv = WardrobePreview.make(cat, sel, _army, tier, vr.size)
		pv.plinth = false                              # the pedestal ring (seat colour) is the plinth
		pv.accent = seat                               # neon = seat colour (COLOUR RULE 11-15)
		pv.position = vr.position
		pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.add_child(pv)
	if tiers > 0:                                       # in place: the preview switches its model, no rebuild
		var tabs := []
		for t in range(1, tiers + 1):
			var tt: int = t
			var tbx := st.key("KEY44", x0 + 8.0 + (t - 1) * 46.0, 257, 44, 44, "T%d" % t, Callable(), t == clampi(_ward_tier, 1, tiers))
			tbx.size_pt = 13.0
			tbx.tooltip_text = "TIER %d" % t
			tabs.append(tbx)
			tbx.pressed.connect(func():
				_ward_tier = tt
				if pv != null:
					pv.set_tier(tt)
				for i in range(tabs.size()):
					tabs[i].selected = i + 1 == tt
					tabs[i].queue_redraw())
	var x1 := x0 + 208.0
	var cw := (R - x1 - 24.0) / 4.0
	for i in range(mini(looks.size(), 8)):
		var lid: String = looks[i]
		var ls := _ward_state(cat, lid, equipped)
		var x := x1 + (i % 4) * (cw + 8.0)
		var y := 114.0 + (i / 4) * 76.0
		var nm := _ward_look_name(cat, lid).to_upper()
		var card := st.key("KEY44", x, y, cw, 70, "", func():
			_ward_sel[cat] = lid
			show_cosmetics(), lid == sel)
		card.tooltip_text = nm
		var rw := Rect2(st.P(x + 8.0, y + 6.0), Vector2(cw - 16.0, 40) * st.u)
		if cat == "territory":
			_t44(st, x + cw / 2.0, y + 26.0, cw - 16.0, str(TERRITORY_LOOKS[lid][0]), 20.0, seat, true, 1, true)
		else:
			var pic := LookThumbs.rect(cat, lid, _army, rw.size)
			pic.position = rw.position
			if ls["locked"]:
				pic.modulate = Color(1, 1, 1, 0.4)       # LOCKED: the render dimmed, its name dim
			st.add_child(pic)
		_t44(st, x + cw / 2.0, y + 58.0, cw - 8.0, nm, 11.0, Kit45.INK44_OFF if ls["locked"] else Kit45.INK44, true, 1, true)
		if ls["equipped"]:
			_t44(st, x + 6.0, y + 4.0, cw - 12.0, "EQUIPPED", 9.0, Kit45.TEAL44, true)
		elif ls["locked"]:
			_t44(st, x + 6.0, y + 4.0, cw - 12.0, "LOCKED", 9.0, Kit45.INK44_OFF, true)
	var ls2 := _ward_state(cat, sel, equipped)
	_t44(st, x1, by + 22.0, R - 148.0 - 12.0 - x1, _ward_detail(cat, sel, ls2), 12.0, LOCK_COL if ls2["locked"] else Kit45.MUTED44, false, 0, true)
	var item := "" if cat == "territory" else Progression.cosmetic_item(cat, sel, _army)
	if ls2["equipped"]:
		st.key("GOLD44", R - 148.0, by, 148, 44, "EQUIPPED", Callable(), false, true).size_pt = 15.0
	elif ls2["locked"] and not Progression.price(item).is_empty():   # PROGRESSION: UNLOCK where it can be bought
		st.key("GOLD44", R - 148.0, by, 148, 44, "UNLOCK", func():
			_buy_prompt(item, _ward_look_name(cat, sel).to_upper(), "A look only: play is unchanged.",
					func(): show_cosmetics()), true).size_pt = 15.0
	elif ls2["locked"]:
		st.key("GOLD44", R - 148.0, by, 148, 44, "LOCKED", Callable(), false, true).size_pt = 15.0
	else:
		st.key("GOLD44", R - 148.0, by, 148, 44, "EQUIP", func():
			if cat == "territory":
				ArmyPresets.set_core_territory(sel)
			else:
				ArmyPresets.set_cosmetic_pick(_army, cat, sel)
				_preset_changed()
			_ward_sel.erase(cat)
			show_cosmetics(), true).size_pt = 15.0


func _ward_look_name(cat: String, id: String) -> String:
	if cat == "territory":
		return TERRITORY_LOOKS[id][0]
	return Cosmetics.label(cat, id, _army)


func _ward_cats() -> Array:
	## CUSTOMIZE's categories: WARDROBE_CATS minus the families archived out of the game (Rules.ARCHIVED_FAMILIES).
	## The monster hub goes with an archived monster (Daniele 2026-11-05: "Hide both").
	var gone: Array = Rules.ARCHIVED_FAMILIES.duplicate()
	if "monster" in gone:
		gone.append("monster_hub")
	return WARDROBE_CATS.filter(func(c): return not c in gone)


func _ward_rail(pos: Vector2, h: float, cat: String, played: Dictionary) -> float:
	## The categories as model icons (Daniele 2026-11-05): each tile shows what that family wears now - its default
	## model, or the equipped look's - so the rail reads as your whole army at a glance; TERRITORY shows its word
	## (NEON / GOO). All seven fit in a grid of square tiles (2 or 3 columns); the open one lit. Returns the width used.
	var gap := 6.0
	var cats := _ward_cats()
	var n := cats.size()
	var rows := 3                                       # three rows: the tile size never changes, the columns follow
	var cols := ceili(n / float(rows))                  # the categories (an archived family takes its column's room)
	var cell := floorf(minf((h - gap * (rows - 1)) / rows, UiKit.tap_h(self, 44.0) * 2.2))
	for i in range(n):
		var cc: String = cats[i]
		var now := ArmyPresets.core_territory if cc == "territory" else str(played[cc])
		var b := UiKit.btn(self, "", pos + Vector2((i % cols) * (cell + gap), (i / cols) * (cell + gap)), Vector2(cell, cell), func():
			_ward_cat = cc
			show_cosmetics(), "selected" if cc == cat else "secondary", _army)
		b.tooltip_text = COSMETIC_FAMILY_LABEL[cc]
		if cc == "territory":
			var word: String = TERRITORY_LOOKS[now][0]
			var fs := 16.0
			while fs > 10.0 and UiKit.text_w(self, word, fs, true) > cell - 12.0:
				fs -= 1.0
			var t := UiKit.label(self, word, fs, UiKit.accent(_army), true, 1)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			t.position = Vector2.ZERO
			t.size = Vector2(cell, cell)
			b.add_child(t)
		else:
			b.add_child(_model_well(Vector2(4.0, 4.0), Vector2(cell - 8.0, cell - 8.0)))
			var pic := LookThumbs.rect(cc, now, _army, Vector2(cell - 8.0, cell - 8.0))
			pic.position = Vector2(4.0, 4.0)
			b.add_child(pic)
	return cols * (cell + gap) - gap


func _ward_state(cat: String, id: String, equipped: String) -> Dictionary:
	## A look's state for its tile and the stage: {"locked", "equipped", "line" (the tile's short state), "col"}.
	if cat == "territory":
		return {"locked": false, "equipped": id == equipped, "line": "EQUIPPED" if id == equipped else "ALL FACTIONS",
				"col": UiKit.accent(_army) if id == equipped else UiKit.DIM}
	var item := Progression.cosmetic_item(cat, id, _army)
	if not ArmyPresets.is_unlocked(id, cat, _army):
		return {"locked": true, "equipped": false, "line": "LOCKED  ·  " + _ward_price(item), "col": LOCK_COL}
	if id == equipped:
		return {"locked": false, "equipped": true, "line": "EQUIPPED", "col": UiKit.accent(_army)}
	# Daniele 2026-09-28: a look you own shows nothing; one open only while testing shows how it will be unlocked
	var owned := Progression.owns(item) or Progression.price(item).is_empty() and item != "vat:graduate"
	return {"locked": false, "equipped": false, "line": "" if owned else _ward_price(item), "col": LOCK_COL}


func _ward_price(item: String) -> String:
	## A look's way in, short (a tile's line): its SCRAP price, or the Graduate vat's condition.
	if item == "vat:graduate":
		return TutorialDirector.line("locked_cosmetic").to_upper()
	var price := Progression.price(item)
	return Progression.amount_text(int(price["soft"]), "soft", false) if price.has("soft") else "UNLOCK"


func _ward_stage(pos: Vector2, dims: Vector2, cat: String, sel: String, equipped: String) -> void:
	## The look on preview (round 3d, a narrow column): "VEX / VAT" and the look's name, the turning model (TERRITORY:
	## its word) and the tier chips (vat T1-T4, Machinegoon T1-T3) under it. The look's line and EQUIP / UNLOCK sit
	## under the looks (_ward_looks_grid).
	var acc := UiKit.accent(_army)
	UiKit.panel(self, pos, dims, _army)
	var ix := pos.x + 14.0
	var iw := dims.x - 28.0
	var y := pos.y + 10.0
	var kt: String = ("ALL FACTIONS" if cat == "territory" else UiKit.NAMES[_army]) + " / " + COSMETIC_FAMILY_LABEL[cat]
	var ksp := 2 if UiKit.text_w(self, kt, 12, true) + kt.length() * 2.0 <= iw else 0
	var k := UiKit.label(self, kt, 12, acc, true, ksp)
	k.clip_text = true
	k.size = Vector2(iw, UiKit.line_h(self, 12, true))
	_shell_add(k, Vector2(ix, y))
	y += UiKit.line_h(self, 12, true)
	var nm := _ward_look_name(cat, sel)
	var nfs := 22.0
	while nfs > 13.0 and UiKit.text_w(self, nm, nfs, true) > iw:
		nfs -= 1.0
	_shell_add(UiKit.label(self, nm, nfs, UiKit.INK, true), Vector2(ix - 1.0, y))
	y += UiKit.line_h(self, 22, true) + 4.0
	var tiers := {"vat": 4, "machinegoon": 3}.get(cat, 0) as int
	var ch_h := UiKit.tap_h(self, 44.0)
	var foot := (ch_h + 10.0) if tiers > 0 else 0.0
	var vh := pos.y + dims.y - 10.0 - foot - y
	if cat != "territory":                              # a model stands on the grey well (dark and white skins both read)
		_shell_add(_model_well(Vector2.ZERO, Vector2(iw, vh)), Vector2(ix, y))
	else:
		content.add_child(UiKit.rect(Vector2(ix, y), Vector2(iw, vh), Color(UiKit.BASE, 0.75)))
	var g := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(acc, 0.2))
	grad.set_color(1, Color(acc, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.62)
	gt.fill_to = Vector2(0.5, 0.0)
	g.texture = gt
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size = Vector2(iw, vh)
	_shell_add(g, Vector2(ix, y))
	var pv: WardrobePreview = null
	if cat == "territory":
		var big := UiKit.label(self, TERRITORY_LOOKS[sel][0], 44, acc, true, 4)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		big.size = Vector2(iw, big.get_minimum_size().y)
		_shell_add(big, Vector2(ix, y + (vh - big.size.y) / 2.0))
	else:
		var tier := clampi(_ward_tier, 1, tiers) if tiers > 0 else 0
		pv = WardrobePreview.make(cat, sel, _army, tier, Vector2(iw, vh))
		_shell_add(pv, Vector2(ix, y))
	if tiers > 0:                                       # in place: the preview switches its model, no rebuild
		var chips := []
		var cgap := 6.0
		var cw := floorf((iw - cgap * (tiers - 1)) / tiers)
		var cy := pos.y + dims.y - 10.0 - ch_h
		for t in range(1, tiers + 1):
			var tt: int = t
			var ch := UiKit.btn(self, "T%d" % t, Vector2(ix + (t - 1) * (cw + cgap), cy), Vector2(cw, 44), Callable(),
					"selected" if t == clampi(_ward_tier, 1, tiers) else "secondary", _army, 14)
			ch.tooltip_text = "TIER %d" % t
			chips.append(ch)
			ch.pressed.connect(func():
				_ward_tier = tt
				pv.set_tier(tt)
				for i in range(chips.size()):
					UiKit.style_button(chips[i], "selected" if i + 1 == tt else "secondary", _army))


func _model_well(pos: Vector2, dims: Vector2) -> TextureRect:
	## The mid-grey backdrop every model picture sits on (Daniele 2026-11-05: "give them a gray background so they are
	## easier to see, especially if they are dark ... works well also for grayish/white skins"): a slate grey, lighter
	## in the middle - dark kits read against it, and white / bone skins stay brighter than its lightest point.
	var grad := Gradient.new()
	grad.set_color(0, Color("6b7782"))
	grad.set_color(1, Color("444e57"))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.45)
	gt.fill_to = Vector2(1.05, 1.05)
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = pos
	r.size = dims
	return r


func _ward_action(pos: Vector2, dims: Vector2, cat: String, sel: String, equipped: String) -> void:
	## EQUIP / EQUIPPED / UNLOCK / LOCKED for the look on preview.
	var acc := UiKit.accent(_army)
	var st := _ward_state(cat, sel, equipped)
	var item := "" if cat == "territory" else Progression.cosmetic_item(cat, sel, _army)
	if st["equipped"]:
		var eb := UiKit.btn(self, "EQUIPPED", pos, dims, Callable(), "selected", _army, 16)
		eb.disabled = true
		eb.add_theme_stylebox_override("disabled", eb.get_theme_stylebox("normal"))
		eb.add_theme_color_override("font_disabled_color", acc)
	elif st["locked"] and not Progression.price(item).is_empty():   # PROGRESSION: UNLOCK where it can be bought
		UiKit.btn(self, "UNLOCK", pos, dims, func():
			_buy_prompt(item, _ward_look_name(cat, sel).to_upper(), "A look only: play is unchanged.",
					func(): show_cosmetics()), "primary", _army, 16)
	elif st["locked"]:
		var lb := UiKit.btn(self, "LOCKED", pos, dims, Callable(), "secondary", _army, 16)
		lb.disabled = true
	else:
		UiKit.btn(self, "EQUIP", pos, dims, func():
			if cat == "territory":
				ArmyPresets.set_core_territory(sel)
			else:
				ArmyPresets.set_cosmetic_pick(_army, cat, sel)
				_preset_changed()
			_ward_sel.erase(cat)
			show_cosmetics(), "primary", _army, 16)


func _ward_detail(cat: String, sel: String, st: Dictionary) -> String:
	## The stage's line: what the look does (TERRITORY), how to unlock it, or what it is - and the no-storage warning.
	var out := ""
	if cat == "territory":
		out = TERRITORY_LOOKS[sel][1]                  # (the stage says ALL FACTIONS)
	elif st["locked"] or not Progression.owns(Progression.cosmetic_item(cat, sel, _army)) and str(st["line"]) != "":
		var item := Progression.cosmetic_item(cat, sel, _army)
		out = "UNLOCK: " + _cosmetic_path(cat, sel)
		var price := Progression.price(item)
		var costs := []
		for cur in ["soft", "premium"]:
			if price.has(cur):
				costs.append(Progression.amount_text(int(price[cur]), cur, false))
		if not costs.is_empty():
			out += "  ·  " + " OR ".join(costs)
		if not st["locked"] and not st["equipped"]:     # (worn already: nothing to add)
			out += "  ·  OPEN WHILE TESTING"
	else:
		out = "A look only: play is unchanged."
		if cat in ["monster_hub", "monster"] or sel == "faction":
			out += " Made for %s." % UiKit.NAMES[_army]
	if not ArmyPresets.saved:
		out += "\nThis browser keeps no storage: your picks last until the page closes."
	return out


func _ward_looks_grid(pos: Vector2, dims: Vector2, cat: String, looks: Array, sel: String, equipped: String) -> void:
	## Every look of the category at once (no pages): each its model picture over its name (TERRITORY: its word); the
	## one on preview lit, the equipped one with a check, a locked one dimmed with LOCKED. Tap: preview it. Under the
	## grid: the look's line (what it is / how to unlock it) and EQUIP / UNLOCK.
	var acc := UiKit.accent(_army)
	var gap := 8.0
	var ah := UiKit.tap_h(self, 44.0)
	var gh := dims.y - ah - 10.0
	var rows := 1 if looks.size() <= 4 else 2
	var cols := ceili(looks.size() / float(rows))
	var tw := floorf((dims.x - gap * (cols - 1)) / cols)
	var th := floorf((gh - gap * (rows - 1)) / rows)
	var nl := UiKit.line_h(self, 13, true)
	for i in range(looks.size()):
		var lid: String = looks[i]
		var s := _ward_state(cat, lid, equipped)
		var b := UiKit.btn(self, "", pos + Vector2((i % cols) * (tw + gap), (i / cols) * (th + gap)), Vector2(tw, th), func():
			_ward_sel[cat] = lid
			show_cosmetics(), "selected" if lid == sel else "secondary", _army)
		var nm := _ward_look_name(cat, lid)
		var fs := 13.0
		while fs > 9.0 and UiKit.text_w(self, nm, fs, true) > tw - 10.0:
			fs -= 0.5
		var ps := minf(th - nl - 14.0, tw - 10.0)
		if cat == "territory":
			var wl := UiKit.label(self, TERRITORY_LOOKS[lid][0], 24, acc if lid == equipped else UiKit.INK, true, 2)
			wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			wl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			wl.size = Vector2(tw, th)
			wl.position = Vector2.ZERO
			b.add_child(wl)
			if s["equipped"]:
				_check(b, Vector2(tw - UiKit.line_h(self, 12, true) * 0.75 - 6.0, 6.0), UiKit.line_h(self, 12, true) * 0.75, acc)
			continue
		else:
			var well := _model_well(Vector2(6.0, 6.0), Vector2(tw - 12.0, ps))   # the tile's width: the picture sits in it
			if s["locked"]:
				well.modulate = Color(1, 1, 1, 0.6)
			b.add_child(well)
			var pic := LookThumbs.rect(cat, lid, _army, Vector2(ps, ps))
			pic.position = Vector2((tw - ps) / 2.0, 6.0)
			if s["locked"]:
				pic.modulate = Color(1, 1, 1, 0.45)
			b.add_child(pic)
		var n := UiKit.label(self, nm, fs, UiKit.MUTED if s["locked"] else (acc if lid == sel else UiKit.INK), true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.position = Vector2(4.0, th - nl - 6.0)
		n.size = Vector2(tw - 8.0, nl)
		n.clip_text = true
		b.add_child(n)
		var cs := UiKit.line_h(self, 12, true) * 0.75
		if s["equipped"]:
			_check(b, Vector2(tw - cs - 6.0, 6.0), cs, acc)
		elif s["locked"]:
			var lk := UiKit.label(self, "LOCKED", 10, LOCK_COL, true, 1)
			lk.position = Vector2(6.0, 4.0)
			b.add_child(lk)
	# the foot: the look's line, then its action
	var st := _ward_state(cat, sel, equipped)
	var aw := floorf(dims.x * 0.34)
	var ay := pos.y + dims.y - ah
	var dw := dims.x - aw - 12.0
	var plate := Panel.new()                           # a dark plate: the line reads over the backdrop
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UiKit.sb(Color(UiKit.BASE, 0.88), Color(UiKit.FRAME, 0.9), 1, 6))
	plate.size = Vector2(dw, ah)
	_shell_add(plate, Vector2(pos.x, ay))
	dw -= 20.0
	var dl := UiKit.label(self, _ward_detail(cat, sel, st), 12, LOCK_COL if st["locked"] else UiKit.MUTED)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.custom_minimum_size = Vector2(dw, 0)
	dl.size = Vector2(dw, ah)
	dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dl.max_lines_visible = 2
	_shell_add(dl, Vector2(pos.x + 10.0, ay))
	_ward_action(Vector2(pos.x + dims.x - aw, ay), Vector2(aw, ah), cat, sel, equipped)


func _ward_looks(pos: Vector2, dims: Vector2, cat: String, looks: Array, sel: String, equipped: String) -> void:
	## The category's looks as tiles: the one on preview framed in the accent, the equipped one with a check and an
	## accent bar, a locked one with its price or way in. Tap: preview it (EQUIP is on the stage).
	var acc := UiKit.accent(_army)
	var kt := "%d LOOKS" % looks.size()
	if Progression.unlock_all and cat != "territory":
		var more := kt + "  ·  ALL OPEN WHILE TESTING"
		if UiKit.text_w(self, more, 12, true) + more.length() * 2.0 <= dims.x:
			kt = more
	var k := UiKit.label(self, kt, 12, UiKit.MUTED, true, 2)
	k.clip_text = true
	k.size = Vector2(dims.x, UiKit.line_h(self, 12, true))
	_shell_add(k, pos + Vector2(2.0, 0))
	var ty := UiKit.line_h(self, 12, true) + 6.0
	var st := stack_open(pos + Vector2(0, ty), Vector2(dims.x, dims.y - ty))
	var scroll: TouchScroll = st["scroll"]
	_quiet_bar(scroll)
	var before := content.get_child_count()
	var th := maxf(UiKit.tap_h(self, 56.0), 18.0 + UiKit.line_h(self, 15, true) + UiKit.line_h(self, 12, true))
	var tw := dims.x - 10.0
	var y := 0.0
	var sel_y := 0.0
	for id in looks:
		var lid: String = id
		var s := _ward_state(cat, lid, equipped)
		var b := UiKit.btn(self, "", Vector2(0, y), Vector2(tw, th), func():
			if scroll.was_drag():
				return
			_ward_sel[cat] = lid
			show_cosmetics(), "selected" if lid == sel else "secondary", _army)
		if s["equipped"]:
			b.add_child(UiKit.rect(Vector2(9, 12.0), Vector2(3.0, th - 24.0), acc))
		var hh := UiKit.line_h(self, 15, true) + UiKit.line_h(self, 12, true)
		var tx := 16.0
		var n := UiKit.label(self, _ward_look_name(cat, lid), 15, UiKit.MUTED if s["locked"] else UiKit.INK, true)
		n.position = Vector2(tx, (th - hh) / 2.0)
		n.clip_text = true
		n.size = Vector2(tw - tx - 12.0, UiKit.line_h(self, 15, true))
		b.add_child(n)
		var lx := tx
		if s["equipped"]:
			var cs := UiKit.line_h(self, 12, true) * 0.75
			_check(b, Vector2(lx, n.position.y + UiKit.line_h(self, 15, true) + (UiKit.line_h(self, 12, true) - cs) / 2.0), cs, acc)
			lx += cs + 6.0
		var line: String = s["line"]
		if UiKit.text_w(self, line, 12, true) > tw - lx - 12.0 and s["locked"]:
			line = "LOCKED"                             # a phone's narrow tile: the stage spells the way in out
		var sl := UiKit.label(self, line, 12, s["col"], true, 1)
		sl.position = Vector2(lx, n.position.y + UiKit.line_h(self, 15, true))
		sl.clip_text = true
		sl.size = Vector2(tw - lx - 12.0, UiKit.line_h(self, 12, true))
		b.add_child(sl)
		if lid == sel:
			sel_y = y
		y += th + 8.0
	stack_capture(st, before)
	stack_close(st, y - 8.0)
	if y - 8.0 > dims.y - ty:
		_scroll_later(scroll, sel_y + th - (dims.y - ty) + 8.0)


func show_maps() -> void:
	_last_show = show_maps                  # a resize that changes the phone sizing rebuilds it (_fit)
	## MAP PICKER = the remake (45B sizes.json MAP-PICKER): CHOOSE A MAP, the mode keys + RECENT / ★ / RANDOM at the top
	## right, ten MAP-THUMB-CARDs (2 x 5 a page, the picked one SELECTED), CANCEL, ☆ (favourite) + the picked map's name
	## and detail, ‹ p / n › by CHOOSE (Daniele 11-04: 2 x 5 with ‹ › by CHOOSE, no scrolling).
	var room_host := Net.in_room() and Net.can_control()
	if Net.in_room():
		map_filter_mode = Net.mode                     # a room plays its own mode (the lobby's MODE sheet changes it)
	elif map_filter_mode == "all" or not map_filter_mode in _pool_modes():
		map_filter_mode = mode if mode in _pool_modes() else str(_pool_modes()[0])
	var by_mode := func(md: String) -> Array:
		return maps.filter(func(e): return md in _modes_of(e["data"]) and (not Net.in_room() or e["path"] in Net.maps_for(Net.mode)))
	map_filter_type = "all"                            # ROUND 2b: no size tabs - 2 x 5 pages instead (Daniele)
	var shown := _filtered_maps()
	if not shown.is_empty() and not shown.any(func(e): return e["path"] == map_path):
		map_path = shown[0]["path"]                    # a tab without the picked map: pick its first
	if _map_list == "" and not shown.is_empty():
		mode = map_filter_mode                         # a mode tab sets up that mode
	## menu44 02 (Daniele "Yes, lock and build" 2026-12-03): CHOOSE A MAP + the mode and count in the header; one panel of ten
	## 86 pt cards (2 x 5 a page, the map, its name; the picked one lit); the bottom row: CANCEL, the filters (modes, RECENT,
	## FAV n, RANDOM), the favourite star for the picked map, < p / n >, the gold CHOOSE.
	var sub := "%s · %d MAPS" % [str(MODE_NAMES.get(map_filter_mode, map_filter_mode)), shown.size()]
	if room_host:
		sub += " · THE ROOM SEES IT AFTER CHOOSE"
	var st := _page44("OOZE / MATCH SETUP / MAP", "home", "CHOOSE A MAP", sub, _cancel_pick, faction, false)
	var R := st.W - 22.0
	var kk := _k44(st)
	var by := st.H - 66.0 - kk
	var ch := (by - 6.0 - 62.0 - 32.0) / 2.0 if HudI5.on() else 86.0
	var small := maxf(Kit45.floor_px(self) / st.u, 12.0)
	var pad := 12.0 if HudI5.on() else 8.0            # the painted container: its tiles stay clear of its rim and its screws
	var gapy := 8.0 if HudI5.on() else 6.0
	_panel44(st, 22, 62, R - 22.0, ch * 2.0 + (32.0 if HudI5.on() else 24.0))
	var per := 10
	var pages := maxi(1, ceili(shown.size() / float(per)))
	var sel_i := shown.map(func(e): return e["path"]).find(map_path)
	if _map_page < 0:                                  # opening: the page with the picked map
		_map_page = maxi(0, sel_i) / per
	_map_page = clampi(_map_page, 0, pages - 1)
	shown = shown.slice(_map_page * per, _map_page * per + per)
	if shown.is_empty():
		_t44(st, 34, 90, R - 46.0, "No favourite maps yet: tap ☆ on a map to keep it here." if _map_list == "favourites"
				else ("No recent maps yet." if _map_list == "recent" else "No map matches."), 14.0, Kit45.MUTED44)
	var cw := (R - 22.0 - pad * 2.0 - 32.0) / 5.0
	var names := []
	for k in range(shown.size()):
		var entry: Dictionary = shown[k]
		var m: Dictionary = entry["data"]
		var mp: String = entry["path"]
		var code: String = m.get("code", "")
		var picked := mp == map_path
		var x := 22.0 + pad + (k % 5) * (cw + 8.0)
		var y := 62.0 + pad + (ch + gapy) * (k / 5)
		var nm := str(m.get("name", "")).replace("*", "").to_upper()
		var b := st.key("KEY44", x, y, cw, ch, "", func():
			map_path = mp
			show_maps(), picked)
		b.tooltip_text = nm
		b.text = nm
		if MapPool.is_test(mp):                        # TEST MAPS (2026-12-28)
			_t44(st, x + 12.0, y + 14.0, 40, "TEST", 12.0, UiKit.STAR, true, 0, true)
		# LIFE PASS 02 (Daniele LOCKED 2026-12-03): the map's own shot as a picture card (by map id), N NODES + the name over the
		# darkened bottom, FAV (gold) at the top right of a favourite; the picked card keeps the key's lamp + glow (rule 6).
		var tp := MapPool.thumb(code)
		var pc := Life44.card(b, UiKit.map_thumb(tp) if UiKit.cached(tp) else null)
		if HudI5.on():                                 # the map stands above its strip, not behind it
			var rin := (PageI5.CARD_R - PageI5.CARD_RIM + 1.0) * st.u / 3.0
			var strip := Rect2(pc.position + Vector2(0, pc.size.y - (small * 2.0 + 13.0) * st.u), Vector2(pc.size.x, (small * 2.0 + 13.0) * st.u))
			pc.size.y = strip.position.y - pc.position.y + rin   # (its round foot lies under the strip)
			Life44._cover(pc, pc.texture, pc.size, rin, false)
			var sp := Panel.new()                      # the dark strip, cut to the inside of the tile's one rim, under that rim
			sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = PageI5.CARD_BG
			sb.corner_radius_bottom_left = int(round(rin))
			sb.corner_radius_bottom_right = int(round(rin))
			sp.add_theme_stylebox_override("panel", sb)
			sp.position = strip.position
			sp.size = strip.size
			b.add_child(sp)
			b.move_child(sp, pc.get_index() + 1)
		if not UiKit.cached(tp):
			_thumb_queue.append([pc, tp])               # a picture not loaded yet fills in later (its crop is set again then)
		if HudI5.on():                                 # name and nodes on a dark strip, each on its own line
			var sh := small * 2.0 + 13.0
			names.append(st.txt(nm, x + 11.0, y + ch - 3.0 - sh + 2.0, cw - 20.0, small + 4.0, 13.0, Kit45.INK44, true))
			st.txt("%d NODES" % (m.get("nodes", []) as Array).size(), x + 11.0, y + ch - 3.0 - small - 6.0, cw - 20.0, small + 3.0, 12.0, Kit45.TEAL44, false)
			if mp in UiKit.map_list("favourites"):
				_t44(st, x + cw - 12.0, y + 14.0, 40, "FAV", 9.0, UiKit.STAR, true, 2, true)
			continue
		_t44(st, x + 10.0, y + ch - 8.0 - small * 2.0, cw - 20.0, "%d NODES" % (m.get("nodes", []) as Array).size(), 10.0, Kit45.TEAL44)
		_t44(st, x + 10.0, y + ch - 8.0 - small, cw - 20.0, nm, 12.0, Kit45.INK44, true)
		if mp in UiKit.map_list("favourites"):
			_t44(st, x + cw - 12.0, y + 14.0, 40, "FAV", 9.0, UiKit.STAR, true, 2, true)
	PageI5.letters(self, names)
	var keys := []
	if Net.in_room():                                  # a room keeps its mode; its RULES are here (the lobby's screen holds map and code)
		keys.append(["rules", ""])
	else:
		for md in _pool_modes():
			keys.append(["mode", md])
	keys += [["list", "recent"], ["list", "favourites"], ["random", ""]]
	var gap := 8.0 if kk < 45.0 else 5.0
	var cw0 := 90.0 if kk < 45.0 else 80.0
	var gw := 148.0 if kk < 45.0 else 126.0            # (a small phone: the gold key and the gaps give the room)
	var px := R - gw - 8.0 - kk * 2.0 - 44.0
	var row := [st.key("KEY44", 22, by, cw0, kk, "CANCEL", _cancel_pick)]
	var kx := 22.0 + cw0 + gap
	var fw := 66.0 if kk < 45.0 else minf(80.0, (px - gap - kk - kx) / keys.size() - gap)
	for it in keys:
		var kind: String = it[0]
		var val: String = it[1]
		var label := ""
		var lit := false
		var off := false
		var call := Callable()
		match kind:
			"mode":
				label = str(MODE_NAMES.get(val, val))
				lit = val == map_filter_mode and _map_list == ""
				off = (by_mode.call(val) as Array).is_empty() or (Net.in_room() and val != Net.mode)
				call = func():
					map_filter_mode = val
					map_filter_type = "all"
					_map_list = ""
					_map_page = 0
					show_maps()
			"list":
				label = "RECENT" if val == "recent" else "FAV %d" % UiKit.map_list("favourites").size()
				lit = _map_list == val
				call = func():
					_map_list = "" if _map_list == val else val
					_map_page = 0
					show_maps()
			"rules":
				label = "RULES"
				lit = not (Net.last_stand and Net.abilities)
				call = func():
					_rules_from = map_path
					_open_lobby_sheet("rules")
			"random":
				label = "RANDOM"
				call = func():
					var pool := _filtered_maps().filter(func(e): return not MapPool.is_test(e["path"]))
					if not pool.is_empty():
						map_path = pool[randi() % pool.size()]["path"]
					_map_page = -1
					show_maps()
		row.append(st.key("KEY44", kx, by, fw, kk, label, call, lit, off))
		row[-1].size_pt = 13.0
		kx += fw + gap
	PageI5.letters(self, row)
	if kx + kk <= px - gap + 1.0:                          # the picked map's favourite star (FAV n lists them)
		var is_fav := map_path in UiKit.map_list("favourites")
		var fv := st.key("KEY44", kx, by, kk, kk, "★" if is_fav else "☆", func():
			var fl := UiKit.map_list("favourites")
			if map_path in fl:
				fl.erase(map_path)
			else:
				fl.append(map_path)
			UiKit.save_map_list("favourites", fl)
			show_maps(), is_fav)
		fv.size_pt = 18.0
		fv.tooltip_text = "FAVOURITE"
	st.key("KEY44", px, by, kk, kk, "<", func():
		_map_page -= 1
		show_maps(), false, _map_page <= 0).size_pt = 17.0
	_t44(st, px + kk + 22.0, by + kk / 2.0, 44, "%d / %d" % [_map_page + 1, pages], 14.0, Kit45.INK44, true, 1, true)
	st.key("KEY44", px + kk + 44.0, by, kk, kk, ">", func():
		_map_page += 1
		show_maps(), false, _map_page >= pages - 1).size_pt = 17.0
	Life44.gold(st.key("GOLD44", R - gw, by, gw, kk, "CHOOSE", _choose_map))   # life pass rule 5: clean S3 gold + shimmer
	shell_raise()


func _size_key(m: Dictionary) -> String:
	## A map's size tab: xs / s / m / l, or "none" (no size tag).
	var t := _map_type(m)
	return t if t != "" else "none"


func _map_type(m: Dictionary) -> String:
	## MAPS 5.0: TYPE filters by size (XS / S / M / L, under "tags", not a top-level field); a map without
	## one (none baked before 5.0) never matches a size chip, only ALL SIZES.
	return str(m.get("tags", {}).get("size", "")).to_lower()


# --- SETTING PICK (2026-11-13, Daniele: "when you pick AI there should also be a pick of the setting"; it "completely
# supersedes the old backgrounds"): the match's setting (LookTheme: world + HUD shells). PLAY VS AI: yours (UiKit.setting_choice,
# remembered); the online room: the owner's for everyone (Net.room_backdrop, LookTheme.room_value). ---
var _bg_sheet := "--setting-sheet" in OS.get_cmdline_user_args()   # the SETTING sheet is open (screenshots: open)
var _setting_room := ""                            # the room the owner's remembered SETTING was last brought into


func _setting_tiles(r: Rect2, mine: String, on_pick: Callable, f: String, enabled := true) -> float:
	## The five settings in one row inside r, each by its picture (R-01 in that setting), its name and its line; the current
	## lit. Returns the height used. No scrolling: the row shrinks to fit (Daniele 2026-11-04).
	var n := LookTheme.IDS.size()
	var gap := 10.0
	var tw := floorf((r.size.x - gap * (n - 1)) / n)
	var two := false                                  # a narrow tile: the lines wrap to two rows (never cut)
	for id in LookTheme.IDS:
		two = two or UiKit.text_w(self, str(LookTheme.TAGLINES[id]), 12) > tw - 16.0
	var sub_h := UiKit.line_h(self, 12)
	if two:                                           # the wrapped height as the font draws it (2 x line_h clipped the 2nd row)
		for id in LookTheme.IDS:
			sub_h = maxf(sub_h, UiKit.text_h(self, str(LookTheme.TAGLINES[id]), 12, tw - 16.0) + 2.0)
	var cap := UiKit.line_h(self, 13, true) + sub_h + 10.0
	var th := floorf(minf(tw * 9.0 / 16.0, maxf(40.0, r.size.y - cap - 12.0)))
	var tile := Vector2(tw, th + cap + 10.0)
	for k in range(n):
		var id: String = LookTheme.IDS[k]
		var b := UiKit.btn(self, "", r.position + Vector2(k * (tw + gap), 0), tile, func(): on_pick.call(id),
				"selected" if id == mine else "secondary", f)
		b.disabled = not enabled
		var tex := LookTheme.preview(id)
		if tex != null:
			var pic := TextureRect.new()
			pic.texture = tex
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pic.position = Vector2(5, 5)
			pic.size = Vector2(tw - 10.0, th)
			b.add_child(pic)
		var title := str(LookTheme.NAMES[id])
		if UiKit.text_w(self, title, 13, true) > tw - 16.0:
			title = str(LookTheme.SHORT_NAMES[id])       # CORPORATE CAMPUS -> CAMPUS on a phone
		var nm := UiKit.label(self, title, 13, UiKit.accent(f) if id == mine else UiKit.INK, true)
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.position = Vector2(8, th + 10.0)
		nm.size = Vector2(tw - 16.0, UiKit.line_h(self, 13, true))
		b.add_child(nm)
		var sub := UiKit.label(self, str(LookTheme.TAGLINES[id]), 12, UiKit.MUTED)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if two else TextServer.AUTOWRAP_OFF
		sub.clip_text = not two
		sub.position = Vector2(8, th + 10.0 + nm.size.y)
		sub.size = Vector2(tw - 16.0, sub_h)
		b.add_child(sub)
	return tile.y


func _setting_sheet(_sel: Dictionary) -> void:
	## Over PLAY VS AI: the five settings; a pick saves and closes; so does a tap outside.
	var dim := UiKit.rect(Vector2(-safe.x, -safe.y), content.size + Vector2(safe.x + safe.z, safe.y + safe.w), Color(0, 0, 0, 0.62))
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_bg_sheet = false
			_redraw.call_deferred())
	content.add_child(dim)
	var pw := minf(content.size.x - 40.0, 1180.0)
	var note := "Where your matches here are played: the walls, the floor, the kit and the HUD. Online, the room's host picks it for everyone. Campaign missions and training keep their own."
	var head := UiKit.line_h(self, 12, true) + UiKit.line_h(self, 26, true) + UiKit.text_h(self, note, 13, pw - 48.0) + 28.0
	var ph := minf(content.size.y - 24.0, head + floorf((pw - 48.0 - 40.0) / 5.0) * 9.0 / 16.0 + 104.0)
	var pos := ((content.size - Vector2(pw, ph)) / 2.0).floor()
	var panel := UiKit.panel(self, pos, Vector2(pw, ph), faction)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var ty := UiKit.title(self, pos.x + 24.0, pos.y + 18.0, "MATCH SETUP / SETTING", "PICK THE PLACE.", faction, 26.0)
	_say(note, Vector2(pos.x + 24.0, ty + 2.0), 13, UiKit.MUTED, pw - 48.0)
	_setting_tiles(Rect2(pos.x + 24.0, pos.y + head, pw - 48.0, ph - head - 18.0), UiKit.setting_choice(), func(id):
		UiKit.save_setting_choice(id)
		_bg_sheet = false
		_redraw(), faction)


func _setting_owner_remembered(host: bool) -> void:
	## The room owner's remembered SETTING comes along into a new room (once per room; a later pick there is theirs).
	if not host or Net.room_code == "" or Net.room_code == _setting_room:
		return
	_setting_room = Net.room_code
	if Net.room_backdrop == "auto":
		Net.set_room_backdrop.call_deferred(LookTheme.room_value(UiKit.setting_choice()))


# --- end SETTING PICK ---


func _filtered_maps() -> Array:
	var out := maps.filter(func(e):
		return (map_filter_mode == "all" or _map_list != "" or map_filter_mode in _modes_of(e["data"])) 				and (map_filter_type == "all" or _size_key(e["data"]) == map_filter_type))
	if Net.in_room():                                  # a room's host: the maps the room's mode can play
		out = out.filter(func(e): return e["path"] in Net.maps_for(Net.mode))
	if _map_list != "":
		var lst := UiKit.map_list(_map_list)
		out = out.filter(func(e): return e["path"] in lst)
		if _map_list == "recent":
			out.sort_custom(func(a, b): return lst.find(a["path"]) < lst.find(b["path"]))
	return out


func _choose_map() -> void:
	## MAP PICKER's CHOOSE: back to MATCH SETUP with this map; an online host sets the room's map.
	if Net.in_room() and Net.can_control() and map_path != Net.map_path:
		Net.set_map(map_path)
	_map_list = ""
	_back_to_setup()


func _pool_modes() -> Array:
	## The modes some map in the pool offers, in MODE_NAMES order (no chip for a mode no map has).
	var have := {}
	for e in maps:
		for md in _modes_of(e["data"]):
			have[md] = true
	return MODES_OFFERED.filter(func(md): return have.has(md))


func _refilter() -> void:
	## A filter changed: back to the top of the grid.
	_map_scroll = 0
	show_maps()                                       # which picks a shown map and the filtered mode


func _relay_kinds(m: Dictionary) -> String:
	var kinds := {}
	for n in m["nodes"]:
		if n.get("relay") != null:
			kinds[n["relay"]] = true
	return "    /    " + " + ".join(kinds.keys()) if not kinds.is_empty() else ""


func _modes_of(m: Dictionary) -> Array:
	var out := []
	for k in MODES_OFFERED:
		if m.get("seats", {}).has(k) and MapPool.mode_offered(str(m.get("code", "")), k):   # 0.23.0: a kept older map fills gaps only
			out.append(k)
	return out if not out.is_empty() else ["1v1"]


func _enemy_seats() -> Array:
	## Every seat but yours (main.gd: "A" is always the human), in the current map/mode's seat list,
	## letter order - one rival-faction picker per seat (0.19.2, spec H3).
	var out := []
	for s in _selected_map().get("seats", {}).get(mode, []):
		var seat := str(s.get("seat", ""))
		if seat != "" and seat != "A":
			out.append(seat)
	out.sort()
	return out


func _map_blurb(m: Dictionary) -> String:
	## maps 3.0/4.0: group, family, seats, rings and raised decks; legacy roster maps: tier, layout
	## family and overpass count.
	if m.has("layout"):                               # maps 3.0: group, family, seats, raised decks, rings
		var raised: int = (m["layout"]["edges"] as Array).filter(func(e): return float(e["h"]) != 0.0).size()
		return "%s · %s · %s · %d rings%s" % [str(m.get("group", "")).capitalize(), m.get("family", ""), m.get("playersLabel", ""),
				int(m.get("rings", {}).get("count", 1)), ", %d raised decks" % raised if raised > 0 else ""]
	var overs: int = m["edges"].filter(func(e): return e.get("overpass", false)).size()
	return "%s map, %s layout%s" % [str(m.get("tier", "")).capitalize(), m.get("family", ""),
			", %d overpass%s" % [overs, "es" if overs > 1 else ""] if overs > 0 else ""]


func _selected_map() -> Dictionary:
	for entry in maps:
		if entry["path"] == map_path:
			return entry["data"]
	return maps[0]["data"]


func show_setup() -> void:
	_last_show = show_setup                  # a resize that changes the phone sizing rebuilds it (_fit)
	## PLAY VS AI = the online lobby (LobbyPage "solo", 2026-12-27, Daniele: it "should simply be the same"): you and the AI on the platforms.
	## Your unit: army, colour, skills. The AI's seat or AI LEVEL: its level and army. The hanging screen: RULES (the map) and CHANGE MAP.
	if _lobby_sheet == "":
		_draft = {}
	var modes := _modes_of(_selected_map())
	if not mode in modes:
		mode = modes[0]
	bare_open("OOZE / PLAY VS AI", "setup", _lobby_back)
	LobbyPage.draw(self, true, false, "Press START when you are ready. Your picks are saved.", "solo")
	if _bg_sheet and _lobby_sheet == "":
		_lobby_sheet = "setting"
	if _lobby_sheet != "" and _lobby_sheet != "choose":
		_setup_sheet_draw()
	MenuBits.tap44(self)


# --- menu44: the shared page frame and pieces (Daniele "Yes, lock and build" 2026-12-03; BUILD-HANDOFF.md) ---


func _life_key(st: Kit45.Stage, x: float, y: float, w: float, h: float, kicker: String, value: String, call: Callable, off := false, pic_w := 56.0) -> Rect2:
	## LIFE PASS (rule 4): a small key whose value is also a picture - the teal kicker over the value (Russo 14), `pic_w` pt
	## kept free at the right for the value's picture (pips, dots, crop, avatar, the colour dot) the caller draws there.
	var k := st.key("KEY44", x, y, w, h, "", call, false, off)
	k.text = kicker + " " + value                      # (tests find the keys by their text)
	var ink := Kit45.INK44_OFF if off else Kit45.INK44
	_t44(st, x + 12.0, y + (8.0 if h > 48.0 else 6.0), w - 24.0, kicker, 11.0, Kit45.INK44_OFF if off else Kit45.TEAL44)
	_t44(st, x + 12.0, y + (21.0 if h > 48.0 else 19.0), w - 18.0 - pic_w, value, 14.0, ink, true)
	return Rect2(x, y, w, h)


func _page44(crumb: String, tab: String, title: String, sub: String, back := Callable(), f := "", bar := true) -> Kit45.Stage:
	## A menu44 page: the 54 pt header with the page's title + teal sub-line (no logo, no "?"), the 58 pt nav, the canvas over
	## the content (Kit45.Stage wide: L 22, R = W - 22, the bottom key row 52 pt over the nav). `back` = Android back / Esc.
	hdr44_title = title
	hdr44_sub = sub
	shell_bar = bar                                    # TEST (--hud-i5): a step of the lobby (map, army) has no bottom bar: one gold key a page
	shell_open(crumb, tab, Callable(), f)
	shell_bar = true
	shell_back = back
	var st := Kit45.Stage.new()
	st.setup(self, content.size, true)
	if HudI5.on():
		st.H += -5.0 if bar else 56.0                  # (PLAY stands higher than the old bar; without the bar its room is the page's)
	content.add_child(st)
	_stage = st
	return st


func _k44(st: Kit45.Stage) -> float:
	## The height of a key in the stage's points: 44, or more on a small phone, where the stage is drawn smaller and 44 of its points are not 44 real ones.
	if not HudI5.on():
		return 44.0
	var k := 44.3 / maxf(UiKit.pt_per_px(get_viewport().get_visible_rect().size) * content.scale.y * st.u, 0.001)
	return k if k > 45.5 else 44.0


func _panel44(st: Kit45.Stage, x: float, y: float, w: float, h: float) -> Kit45.Piece:
	return st.piece("PANEL44", x, y, w, h)


func _sel44(st: Kit45.Stage, x: float, y: float, w: float, kicker: String, value: String, call: Callable, off := false) -> Kit45.Btn:
	## A 44 pt selector: teal kicker over the value (Russo 14), the dim ">" at the right; `acc_col` = a swatch.
	var b := st.key("KEY44", x, y, w, 44, value if value != "" else "-", call, false, off)
	b.sub44 = kicker
	b.chev44 = true
	return b


func _t44(st: Kit45.Stage, x: float, y: float, w: float, t: String, pt: float, col: Color, head := false, align := 0, mid := false) -> Kit45.Txt:
	## Text as the proofs place it: (x, y) = the top of the line (mid: its middle); align 0 left, 1 centre (x = the centre), 2 right (x = the end).
	var h := pt * 1.45
	var y0 := y - h / 2.0 if mid else y - pt * 0.2
	var x0 := x - w / 2.0 if align == 1 else (x - w if align == 2 else x)
	return st.txt(t, x0, y0, w, h, pt, col, head, align)


func _rule44(st: Kit45.Stage, x0: float, x1: float, y: float) -> void:
	st.piece("DIVIDER-H44", x0, y, x1 - x0, 1)


# --- OLD-SCREENS (round 04, Daniele LOCKED 2026-12-03 "Yes, lock them"; References/UI direction 2026-12 - 3.0 remake/
# round-04-old-screens/BUILD-HANDOFF-OLD-SCREENS.md, targets OLD-01..05 drawn by uiremake-r1-tools/lifepass3.py): pattern A,
# a SHEET over a 44 page - the page dimmed (black ~65 %), one PANEL44 with its title (Russo 17) + teal sub-line, 44 pt keys
# inside; BACK and the gold DONE sit exactly on the page's own bottom keys (BACK 90 x 44 at the left, gold 148 x 44 at the
# right). No goo pool anywhere (Daniele 2026-12-03). The same frame serves MATCH SETUP's sheets and the online room's.

const DANGER44 := Color("f06e5a")                  # a destructive label (DELETE) and DEFEAT's red


func _s44(title: String, sub: String, w: float, h: float, y: float, on_back: Callable, on_done: Callable, gold := "DONE",
		on_dim := Callable(), bottom := true) -> Array:
	## Opens a sheet over the page drawn so far; returns [stage, panel x, panel y]. A tap on the dim = on_dim (else on_done).
	shell_raise()                                     # the header and the nav go under the dim too (the targets dim the whole page)
	var dim := UiKit.rect(Vector2(-safe.x, -safe.y), content.size + Vector2(safe.x + safe.z, safe.y + safe.w), Color(0.016, 0.024, 0.031, 0.65))
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_meta("modal", true)                       # (menu_key_probe: the page under it is not measured)
	var tap_out: Callable = on_dim if on_dim.is_valid() else on_done
	if tap_out.is_valid():
		dim.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed:
				tap_out.call_deferred())
	content.add_child(dim)
	var st := Kit45.Stage.new()
	st.setup(self, content.size, true)
	content.add_child(st)
	_stage = st
	var grow := _k44(st) / 44.0                         # a small phone: the whole sheet bigger, so its keys are 44 real points
	if grow > 1.0:
		st.u *= grow
		st.W /= grow
		st.H /= grow
		y = clampf(st.H - 46.0 - 6.0 - h, 2.0, y)
	var x := floorf((st.W - w) / 2.0)
	var box := Control.new()                           # the panel swallows its own taps (only the dim closes)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	var r := st.R(x, y, w, h)
	box.position = r.position
	box.size = r.size
	st.add_child(box)
	_panel44(st, x, y, w, h)
	_t44(st, x + 16.0, y + 12.0, w - 32.0, title, 17.0, Kit45.INK44, true)
	if sub != "":
		_t44(st, x + 16.0, y + 34.0, w - 32.0, sub, 12.0, Kit45.TEAL44)
	if bottom:
		var by := st.H - (110.0 if grow <= 1.0 else 48.0)
		var bx := 22.0 if grow <= 1.0 else 8.0
		var lobby := content.get_node_or_null("LobbyStage")
		if HudI5.on() and lobby != null and (grow <= 1.0 or y * st.u > lobby.R(0, 54, 1, 1).position.y):   # over the lobby: BACK and DONE take the places of its own BACK and START
			for k in lobby.get_children():
				if not k is Kit45.Btn or k.is_queued_for_deletion():
					continue
				var top: bool = k.position == lobby.R(10, 8, 1, 1).position
				var go: Callable = on_back if top else (on_done if k.fam == "GOLD44" else Callable())
				if go.is_valid():
					var b := st.key("KEY44" if top else "GOLD44", (k.position.x - st.o.x) / st.u, (k.position.y - st.o.y) / st.u, k.size.x / st.u, k.size.y / st.u, "BACK" if top else gold, go)
					if not top:
						Life44.gold(b)
			on_back = Callable()
			on_done = Callable()
		if on_back.is_valid():
			st.key("KEY44", bx, by, 90, 44, "BACK", on_back)
		if on_done.is_valid():
			Life44.gold(st.key("GOLD44", st.W - bx - 148.0, by, 148, 44, gold, on_done))
	Juice.enter_sheet(dim, st, title)                 # J4 slice 4: the dim fades in, the sheet rises 10 pt (not on a redraw)
	return [st, x, y]


func _s44_key(st: Kit45.Stage, x: float, y: float, w: float, h: float, label: String, call: Callable, sel := false, off := false,
		fs := 0.0) -> Kit45.Btn:
	var b := st.key("KEY44", x, y, w, h, label, call, sel, off)
	if fs > 0.0:
		b.size_pt = fs
	return b


func _s44_ai(title: String, cur_f: String, cur_lv: String, on_f: Callable, on_lv: Callable, on_back: Callable, on_done: Callable,
		enabled := true, who := []) -> void:
	## OLD-01 AI LEVEL / RIVAL: five level keys with their 1-5 pips, then RANDOM (the five faction dots) + the five faction
	## avatar keys. `who` (the room's empty seat): [player_sel, on_player, on_ai, can] adds WHO PLAYS keys on top.
	var extra := 0.0 if who.is_empty() else 58.0
	var o := _s44(title, "AI LEVEL AND ARMY · APPLIES AT ONCE", 572, 194 + extra, 64.0 - extra * 0.85, on_back, on_done)
	var st: Kit45.Stage = o[0]
	var x: float = o[1]
	var y: float = o[2]
	if not who.is_empty():
		_t44(st, x + 16.0, y + 52.0, 300, "WHO PLAYS", 11.0, Kit45.TEAL44)
		_s44_key(st, x + 16.0, y + 64.0, 266, 44, "PLAYER · SHARE THE CODE", who[1], bool(who[0]), not bool(who[3]), 13.0).tints["lit"] = PageI5.lit(cur_f)
		_s44_key(st, x + 290.0, y + 64.0, 266, 44, "AI · UNTIL A PLAYER JOINS", who[2], not bool(who[0]), not bool(who[3]), 13.0).tints["lit"] = PageI5.lit(cur_f)   # (the rival's card: the rival's army)
		y += extra
	_t44(st, x + 16.0, y + 52.0, 200, "AI LEVEL", 11.0, Kit45.TEAL44)
	var levels: Array = Rules.AI_LEVELS.keys()
	for i in range(levels.size()):
		var lv := str(levels[i])
		var kx := x + 16.0 + i * 109.0
		var k := _s44_key(st, kx, y + 64.0, 101, 48, "", func(): on_lv.call(lv), lv.to_lower() == cur_lv.to_lower(), not enabled)
		k.tints["lit"] = PageI5.lit(cur_f)
		k.text = lv.to_upper()                         # (tests find the keys by their text)
		_t44(st, kx + 50.5, y + 80.0, 95, lv.to_upper(), 12.0, Kit45.INK44_OFF if not enabled else Kit45.INK44, true, 1, true)
		Life44.pips(st, kx + 22.5, y + 96.0, i + 1)
	_t44(st, x + 16.0, y + 118.0, 200, "ARMY", 11.0, Kit45.TEAL44)
	var rk := _s44_key(st, x + 16.0, y + 132.0, 92, 52, "", func(): on_f.call("random"), cur_f == "random" or not UiKit.NAMES.has(cur_f), not enabled)
	rk.text = "RANDOM"
	rk.tints["lit"] = PageI5.lit(cur_f)
	_t44(st, x + 62.0, y + 149.0, 86, "RANDOM", 12.0, Kit45.INK44, true, 1, true)
	Life44.dots(st, x + 34.0, y + 167.0, FACTIONS.map(func(f): return UiKit.accent(f)), 4.0, 12.0)
	for i in range(FACTIONS.size()):
		var f: String = FACTIONS[i]
		var kx := x + 116.0 + i * 90.0
		var k := _s44_key(st, kx, y + 132.0, 84, 52, "", func(): on_f.call(f), f == cur_f, not enabled)
		k.text = str(UiKit.NAMES[f])
		k.tints["lit"] = PageI5.lit(f)              # (the army's own colour, as in ARMIES)
		Life44.avatar(st, f, kx + (28.0 if HudI5.on() else 27.0), y + (137.0 if HudI5.on() else 136.0), 28.0 if HudI5.on() else 30.0)
		_t44(st, kx + 42.0, y + (174.0 if HudI5.on() else 176.0), 80, str(UiKit.NAMES[f]), 10.0, Kit45.INK44 if HudI5.on() else UiKit.accent(f), true, 1, true)


func _s44_colour(sub: String, opts: Array, cur: String, on_pick: Callable, on_back: Callable, on_done: Callable, wide_keys: Array,
		note: Array) -> void:
	## OLD-02 TEAM COLOUR: one 54 pt key per colour (a glowing seat-colour dot; taken = off), then the wide keys (FACTION / AUTO).
	## opts: [[key, colour, enabled]], wide_keys: [[label, key, enabled]].
	var o := _s44("TEAM COLOUR", sub, 512, 182, 74, on_back, on_done)
	var st: Kit45.Stage = o[0]
	var x: float = o[1]
	var y: float = o[2]
	var step := minf(60.0, (480.0 + 6.0) / maxf(1.0, opts.size()))
	for i in range(opts.size()):
		var it: Array = opts[i]
		var key := str(it[0])
		var kx := x + 16.0 + i * step
		var k := _s44_key(st, kx, y + 62.0, step - 6.0, 54, "", func(): on_pick.call(key), key == cur, not bool(it[2]))
		k.text = key.to_upper()
		Life44.glow_dot(st, kx + (step - 6.0) / 2.0, y + 87.0, 11.0, it[1] if bool(it[2]) or key == cur else Color(it[1], 0.35))
	for i in range(wide_keys.size()):
		var wk: Array = wide_keys[i]
		var key := str(wk[1])
		_s44_key(st, x + 16.0 + i * 138.0, y + 126.0, 130, 44, str(wk[0]), func(): on_pick.call(key), key == cur, not bool(wk[2]), 14.0)
	var nx := x + 16.0 + wide_keys.size() * 138.0 + 8.0
	for i in range(note.size()):
		_t44(st, nx, y + 134.0 + i * 16.0, x + 512.0 - 16.0 - nx, str(note[i]), 12.0, Kit45.MUTED44)


func _s44_rules(sub: String, rows: Array, on_back: Callable, on_done: Callable, defaults := Callable()) -> void:
	## OLD-03 RULES: one row per rule - its name (Russo 14) over its line (Rajdhani 12), ON / OFF keys at the right.
	## rows: [[name, line, on, set_on: Callable(bool), enabled]]. DEFAULTS sits by BACK while anything is off the default.
	var pitch := 60.0 if rows.size() <= 2 else 50.0
	var h := 58.0 + rows.size() * pitch + (10.0 if rows.size() <= 2 else 4.0)
	var o := _s44("RULES", sub, 512, h, minf(70.0, 257.0 - h), on_back, on_done)
	var st: Kit45.Stage = o[0]
	var x: float = o[1]
	var y: float = o[2]
	for i in range(rows.size()):
		var rw: Array = rows[i]
		var yy := y + 54.0 + i * pitch
		var set_on: Callable = rw[3]
		_t44(st, x + 16.0, yy + 6.0, 300, str(rw[0]), 14.0, Kit45.INK44, true)
		_t44(st, x + 16.0, yy + 25.0, 300, str(rw[1]), 12.0, Kit45.MUTED44)
		var on := bool(rw[2])
		var k1 := _s44_key(st, x + 512.0 - 16.0 - 170.0, yy, 82, 44, "ON", func(): set_on.call(true), on, not bool(rw[4]), 14.0)
		var k2 := _s44_key(st, x + 512.0 - 16.0 - 82.0, yy, 82, 44, "OFF", func(): set_on.call(false), not on, not bool(rw[4]), 14.0)
		k1.tooltip_text = str(rw[0]) + " ON"
		k2.tooltip_text = str(rw[0]) + " OFF"
		if i < rows.size() - 1:
			_rule44(st, x + 16.0, x + 512.0 - 16.0, yy + pitch - 7.0)
	if defaults.is_valid():
		st.key("KEY44", 120, st.H - (110.0 if _k44(st) <= 44.0 and st.H > 340.0 else 48.0), 150, 44, "DEFAULTS", defaults).size_pt = 14.0


func _s44_setting(sub: String, cur: String, on_pick: Callable, on_back: Callable, on_done: Callable, enabled := true) -> void:
	## OLD-04 SETTING: the five settings as backdrop picture cards (LookTheme.preview), the name on the card; selected = the
	## lamp, the bottom 7 pt left free of the picture.
	var o := _s44("SETTING", sub, 672, 188, 70, on_back, on_done)
	var st: Kit45.Stage = o[0]
	var x: float = o[1]
	var y: float = o[2]
	var n := LookTheme.IDS.size()
	var cw := floorf((672.0 - 32.0 - 8.0 * (n - 1)) / n)
	for i in range(n):
		var id: String = LookTheme.IDS[i]
		var kx := x + 16.0 + i * (cw + 8.0)
		var k := _s44_key(st, kx, y + 54.0, cw, 120, "", func(): on_pick.call(id), id == cur, not enabled)
		k.text = str(LookTheme.SHORT_NAMES[id])
		Life44.card(k, LookTheme.preview(id), true, Vector2(0.5, 0.5), id == cur)
		_t44(st, kx + 10.0, y + 54.0 + 88.0, cw - 20.0, str(LookTheme.SHORT_NAMES[id]), 14.0, Kit45.INK44, true)


# --- ROUND 4: the shared lobby grid (PLAY VS AI and the online room) ---


const TEXT_IN := 22.0                              # note 2: text inset inside a 43B plate (its 14 pt chamfer + bolt)


func _seat_rows(r: Rect2, cur_f: String, cur_lv: String, on_f: Callable, on_lv: Callable, enabled := true, y0 := -1.0) -> float:
	## ROUND 4: an AI seat's sheet rows, the same in PLAY VS AI and the room - FACTION (ANY + the five) and AI LEVEL
	## (the five, every AI seat). Returns the y under them.
	var y := r.position.y if y0 < 0.0 else y0
	var acc := UiKit.accent(shell_f)
	var kl := UiKit.line_h(self, 12, true)
	var n0 := content.get_child_count()
	_say("FACTION", Vector2(r.position.x, y), 12, acc, 0.0, true, 3)
	y += kl + 4.0
	var s := UiKit.tap_h(self, 54.0)
	var gap := 8.0
	var aw := floorf((r.size.x - gap * 5.0) / 6.0)
	var opts := ["random"] + FACTIONS
	for i in range(opts.size()):
		var f: String = opts[i]
		var b := UiKit.btn(self, "ANY" if f == "random" else "", Vector2(r.position.x + i * (aw + gap), y), Vector2(aw, s), func(): on_f.call(f),
				"selected" if f == cur_f else "secondary", shell_f if f == "random" else f, 15)
		if f != "random":
			var ts := s - 8.0
			var named := aw - ts - 14.0 >= UiKit.text_w(self, "BLOOM", 13, true)
			b.add_child(_cutout_mark(f, Vector2(6 if named else (aw - ts) / 2.0, 4), Vector2(ts, ts)))
			if not named:                              # a narrow phone: the character alone (+ its emblem)
				UiKit.emblem_badge(b, f, s * 0.36)
				continue
			var nl := UiKit.label(self, UiKit.NAMES[f], 13, UiKit.accent(f) if f == cur_f else UiKit.INK, true)
			nl.clip_text = true
			nl.position = Vector2(ts + 10.0, (s - UiKit.line_h(self, 13, true)) / 2.0)
			nl.size = Vector2(maxf(10.0, aw - ts - 14.0), UiKit.line_h(self, 13, true))
			b.add_child(nl)
	y += s + 12.0
	_say("AI LEVEL  ·  EVERY AI SEAT", Vector2(r.position.x, y), 12, acc, 0.0, true, 3)
	y += kl + 4.0
	var levels: Array = Rules.AI_LEVELS.keys()
	var lw := floorf((r.size.x - gap * (levels.size() - 1)) / levels.size())
	var lh := UiKit.tap_h(self, 44.0)
	for i in range(levels.size()):
		var lv: String = levels[i]
		var b := UiKit.btn(self, lv.to_upper(), Vector2(r.position.x + i * (lw + gap), y), Vector2(lw, 44), func(): on_lv.call(lv),
				"selected" if lv.to_lower() == cur_lv.to_lower() else "secondary", shell_f, 14)
		b.add_theme_font_override("font", UiKit.BODY)
	y += lh
	if not enabled:
		_ready_lock(n0)
	return y


func _setup_sheet_draw() -> void:
	## PLAY VS AI's sheets over the lobby (the room's _sheet_frame): MODE, or a seat (an AI: faction + AI level).
	var which := _lobby_sheet
	if which == "mode":
		var r := _sheet_frame("PLAY VS AI / MODE", "HOW MANY PLAY.", Vector2(900, 330))
		var modes := _modes_of(_selected_map())
		var mcols := mini(4, modes.size())
		var mw := floorf((r.size.x - 10.0 * (mcols - 1)) / mcols)
		var mh := UiKit.tap_h(self, 64.0)
		for i in range(modes.size()):
			var md: String = modes[i]
			UiKit.btn(self, MODE_NAMES.get(md, md), r.position + Vector2((i % mcols) * (mw + 10.0), (i / mcols) * (mh + 10.0)), Vector2(mw, 64), func():
				mode = md
				_close_lobby_sheet(), "selected" if md == mode else "secondary", faction, 18)
		_say("The modes this map seats. Other modes: MAP picks a map that seats them.",
				r.position + Vector2(0, ceilf(modes.size() / float(mcols)) * (mh + 10.0)), 13, UiKit.MUTED, r.size.x)
	elif which.begins_with("seat:"):
		var seat := which.substr(5)
		if seat == "A":
			_lobby_sheet = ""
			_pick(show_factions)
			return
		_s44_ai("RIVAL " + seat, str(rival_picks.get(seat, "random")), ai_level, func(f):
			rival_picks[seat] = f
			show_setup(), func(lv):
			ai_level = lv
			show_setup(), _sheet_back(), _back_to_setup)
		return
	elif which == "colour":
		var opts := []
		for k in COLOUR_NAMES.keys():
			if k != "faction":
				opts.append([k, Rules.SEATS[k], true])
		var note := ["COLOUR-BLIND MODE: the match", "picks colour-blind-safe colours."] if Rules.colour_blind() else \
				["Goo stays your faction colour;", "the seat colour is the neon."]
		_s44_colour("YOUR SEAT LIGHTS · NEON, LAMPS, YOUR NUMBERS", opts, colour, func(k):
			colour = k
			show_setup(), _sheet_back(), _back_to_setup, [["FACTION", "faction", true]], note)
		return
	elif which == "rules":
		var setr := func(which_rule: String, on: bool) -> void:
			match which_rule:
				"ls": Rules.last_stand = on
				"ab": Rules.abilities_on = on
				"hc": Rules.hide_enemy_counts = on
			main.keep_own_settings()
			show_setup()
		var reset := Callable()
		if not (Rules.last_stand and Rules.abilities_on and not Rules.hide_enemy_counts):
			reset = func():
				Rules.last_stand = true
				Rules.abilities_on = true
				Rules.hide_enemy_counts = false
				main.keep_own_settings()
				show_setup()
		# LAST STAND ON/OFF hidden in 3.0 (Daniele, Desk bal-ls-off = a, 2026-12-04): the game always plays with Last Stand ON;
		# the switch's code path stays (setr "ls", Rules.last_stand, Net.toggle_last_stand) for when it comes back.
		_s44_rules("THIS MATCH ONLY", [
			["ABILITIES", "Active + map skills in play.", Rules.abilities_on, func(on): setr.call("ab", on), true],
			["HIDDEN COUNTS", "No unit numbers on enemy nodes.", Rules.hide_enemy_counts, func(on): setr.call("hc", on), true]],
			_sheet_back(), _back_to_setup, reset)
		return
	elif which == "setting":
		_s44_setting("THE ROOM BEHIND THE MAP · LOOKS ONLY", UiKit.setting_choice(), func(id):
			UiKit.save_setting_choice(id)
			show_setup(), _sheet_back(), _back_to_setup)
		return
	_sheet_fit()


func show_setup_advanced() -> void:
	## OLD-SCREENS (round 04, OLD-03): MATCH SETUP > RULES is a sheet over MATCH SETUP now (was its own page). The three
	## switches are the same Rules.last_stand / abilities_on / hide_enemy_counts (main.keep_own_settings).
	_open_setup_sheet("rules")


func show_colours() -> void:
	## OLD-SCREENS (round 04, OLD-02): MATCH SETUP > TEAM COLOUR is a sheet over MATCH SETUP now (was its own page).
	_open_setup_sheet("colour")


func show_sheet_ai() -> void:
	## SCREENSHOT / PROBE HELPER (round 04): MATCH SETUP's AI LEVEL / RIVAL sheet.
	_open_setup_sheet("seat:B")


func show_sheet_setting() -> void:
	## SCREENSHOT / PROBE HELPER (round 04): MATCH SETUP's SETTING sheet.
	_open_setup_sheet("setting")


func show_delete_demo() -> void:
	## SCREENSHOT / PROBE HELPER (round 04): DELETE ACCOUNT's confirm over ACCOUNT.
	show_account()
	_delete_prompt()


func show_buy_demo() -> void:
	## SCREENSHOT / PROBE HELPER (round 04): the UNLOCK sheet over ARMIES > SKILLS.
	show_skills()
	_buy_prompt("skill:" + str(Rules.SKILLS.keys()[0]), ArmyPresets.skill_name(str(Rules.SKILLS.keys()[0])).to_upper(),
			"Unlocks it for every faction's loadout. SCRAP only.", func(): show_skills())


func show_skill_demo() -> void:
	## SCREENSHOT / PROBE HELPER (round 04): a skill's detail sheet over ARMIES > SKILLS.
	show_skills()
	if _army == "":
		_army = faction
	_skill_popup(str(Rules.SKILLS.keys()[0]), Rect2(), "active")


func show_notice_demo() -> void:
	## SCREENSHOT / PROBE HELPER (round 04): the first-launch privacy notice over HOME (the tree not paused).
	show_main()
	var n := PrivacyNotice.new()
	n.set_meta("demo", true)
	add_child(n)


func show_gate_demo() -> void:
	## SCREENSHOT / PROBE HELPER (round 04): the fullscreen gate (Android wording) over HOME.
	show_main()
	var g := FullscreenGate.new()
	add_child(g)
	g.dismissed = true                                # (no fullscreen check on a desktop run)
	g.panel.visible = true


func show_launch_demo() -> void:
	## SCREENSHOT HELPER (round 04): the room's launch card (LaunchCard) over HOME.
	show_main()
	(func(): LaunchCard.raise(get_tree().root, {"players": {"A": faction, "B": "null"}}, "STRAIT 2")).call_deferred()


func _open_setup_sheet(which: String) -> void:
	## A MATCH SETUP sheet: the setup remembered first (_pick), so its BACK puts it back and DONE keeps it.
	if Net.in_room():
		_open_lobby_sheet(which)
		return
	_pick(func(): _open_lobby_sheet(which))


func _sheet_back() -> Callable:
	return _cancel_pick if not _draft.is_empty() else _close_lobby_sheet


func _setup_map(pos: Vector2, dims: Vector2) -> void:
	## SETUP's map panel: the name and CHANGE (-> BATTLEFIELD), the whole-map preview, its mode / nodes / relays.
	var sel := _selected_map()
	UiKit.panel(self, pos, dims, faction)
	var pad := 16.0
	var ct := "CHANGE MAP"
	var cw := UiKit.text_w(self, ct, 14, true) + 34.0
	var cb := UiKit.btn(self, ct, Vector2(pos.x + dims.x - pad / 2.0 - cw, pos.y + 6.0), Vector2(cw, 38), _open_maps, "tertiary", faction, 14)
	var nm := UiKit.label(self, str(sel.get("name", "")).replace("*", "").to_upper(), 18, UiKit.INK, true)
	nm.clip_text = true
	nm.size = Vector2(dims.x - pad * 2.0 - cw, UiKit.line_h(self, 18, true))
	_shell_add(nm, Vector2(pos.x + pad, cb.position.y + (cb.size.y - nm.size.y) / 2.0))
	var th := UiKit.line_h(self, 12, true) + 10.0
	var py := cb.position.y + cb.size.y + 6.0
	var pd := Vector2(dims.x - pad * 2.0, pos.y + dims.y - pad - th - 10.0 - py)
	content.add_child(UiKit.rect(Vector2(pos.x + pad, py), pd, Color(UiKit.BASE, 0.9)))
	var tex := TextureRect.new()
	tex.texture = UiKit.map_thumb(MapPool.thumb(str(sel.get("code", ""))))   # the map alone, name + tags beside it
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED     # the whole map, letterboxed, never cropped
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex.size = pd
	_shell_add(tex, Vector2(pos.x + pad, py))
	var hit := Button.new()                            # UX pass: the map itself opens the MAP PICKER too
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.size = pd
	hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	hit.pressed.connect(_open_maps)
	_shell_add(hit, Vector2(pos.x + pad, py))
	var tx := pos.x + pad
	var tags := [MODE_NAMES.get(mode, mode), "%d NODES" % sel["nodes"].size()]
	for k in _relay_kinds(sel).replace("    /    ", "").split(" + ", false):
		tags.append(k.to_upper())
	for t in tags:
		var tw := UiKit.text_w(self, t, 12, true) + 20.0
		if tx + tw > pos.x + dims.x - pad:
			break
		content.add_child(UiKit.rect(Vector2(tx, pos.y + dims.y - pad - th), Vector2(tw, th), Color(UiKit.FRAME, 0.55)))
		_shell_add(UiKit.label(self, t, 12, UiKit.INK, true), Vector2(tx + 10.0, pos.y + dims.y - pad - th + 5.0))
		tx += tw + 6.0


func _setup_colours(pos: Vector2, width: float) -> void:
	## YOUR TEAM COLOUR: the hex chips (0.19.0), FACTION's split hexagon with your emblem (0.19.2 spec H2).
	_shell_add(UiKit.label(self, "YOUR TEAM COLOUR", 12, UiKit.MUTED, true, 3), pos)
	var hy := pos.y + UiKit.line_h(self, 12, true) + 8.0
	var keys := COLOUR_NAMES.keys()
	var hs := UiKit.tap_h(self, 44.0)
	var rows := _colour_rows(width)                    # iOS (the iPhone SE): two rows where seven 44 pt chips don't fit one
	var per := ceili(keys.size() / float(rows))
	var gap := clampf((width - hs * per) / float(maxi(per - 1, 1)), 4.0, 14.0)
	for i in range(keys.size()):
		var ck: String = keys[i]
		var wedges := FACTIONS.map(func(f): return Rules.FACTIONS[f][1]) if ck == "faction" else []
		var cc: Color = Color.WHITE if ck == "faction" else Rules.SEATS[ck]
		var cp := Vector2(pos.x + (i % per) * (hs + gap), hy + (i / per) * (hs + 8.0))
		var chip := hex_chip(cp, Vector2(hs, hs), cc, wedges, ck == colour, COLOUR_NAMES[ck], func():
			colour = ck
			_redraw())
		if ck == "faction":
			chip.emblem_faction = faction              # a recognisable face, not just wedges
	var y := hy + hs * rows + 8.0 * (rows - 1) + (10.0 if not mobile else 6.0)
	if Rules.colour_blind():                           # UI: COLOUR-BLIND MODE decides the match's colours
		_shell_add(UiKit.label(self, "COLOUR-BLIND MODE: the match picks colour-blind-safe colours", 13, Color("ffd15c")), Vector2(pos.x, y))
		y += UiKit.line_h(self, 13) + 6.0
	elif colour == "faction":                          # a one-line caption while FACTION is picked
		_shell_add(UiKit.label(self, "Every player in their faction's colour", 13, Color("ffd15c")), Vector2(pos.x, y))
		y += UiKit.line_h(self, 13) + 6.0
	if not mobile:
		var n := UiKit.label(self, "FACTION: every seat in its own faction colour (Alpha 11).", 13, UiKit.MUTED)
		n.clip_text = true
		n.size = Vector2(width, UiKit.line_h(self, 13))
		_shell_add(n, Vector2(pos.x, y))


func _colour_rows(width: float) -> int:
	## YOUR TEAM COLOUR's rows: one, or two where the chips (>= 44 pt) don't fit the column on one.
	var n := COLOUR_NAMES.size()
	return 1 if UiKit.tap_h(self, 44.0) * n + 4.0 * (n - 1) <= width else 2


func _setup_faction(pos: Vector2, dims: Vector2) -> void:
	## SETUP's faction card: your character, name, your army preset on this map (a relay skill greyed to its
	## fallback where the map has no relays; tap: ARMIES), CHANGE (-> FACTION).
	var acc := UiKit.accent(faction)
	UiKit.panel(self, pos, dims, faction)
	var pad := 8.0
	var hs := dims.y - pad * 2.0
	_shell_add(_cutout(faction, Vector2.ZERO, Vector2(hs, hs)), pos + Vector2(pad, pad))
	var ct := "CHANGE"
	var cw := UiKit.text_w(self, ct, 14, true) + 34.0
	var cb := UiKit.btn(self, ct, Vector2(pos.x + dims.x - pad - cw, pos.y), Vector2(cw, 40), show_factions, "tertiary", faction, 14)
	cb.position.y = pos.y + (dims.y - cb.size.y) / 2.0
	var relays := ArmyPresets.map_has_relays(_selected_map())
	var eff := ArmyPresets.effective(faction, ArmyPresets.loadout_for(faction), relays)
	var isz := minf(34.0, cb.size.y - 16.0)
	var aw := isz * 3.0 + 12.0 + 20.0
	var ab := UiKit.btn(self, "", Vector2(cb.position.x - 8.0 - aw, cb.position.y), Vector2(aw, cb.size.y), func(): show_armies(faction, show_setup),
			"secondary", faction)
	ab.tooltip_text = "Your army preset - tap to change it in ARMIES"
	var ids := [eff["active"], eff["map"], eff["ultimate"]]
	for i in range(3):
		var ic: Color = UiKit.STAR if (i == 2 or (i == 1 and eff["swapped"] != "")) else acc
		skill_icon(ids[i], Vector2(10.0 + i * (isz + 6.0), (ab.size.y - isz) / 2.0), Vector2(isz, isz), ic, ab)
	var tx := pos.x + pad + hs + 12.0
	var tw := ab.position.x - 8.0 - tx
	var sub := "%s  ·  SEAT A" % UiKit.SUBS[faction]
	if UiKit.text_w(self, sub, 13) > tw:                 # a narrow phone column (the iPhone SE): the name alone
		sub = UiKit.SUBS[faction]
	var lines := [[UiKit.NAMES[faction], 17, acc, true], [sub, 13, UiKit.MUTED, false]]
	if not Rules.abilities_on:
		lines.append(["ABILITIES OFF", 12, UiKit.DIM, false])
	elif eff["swapped"] != "":
		lines.append(["NO RELAYS: %s" % ArmyPresets.skill_name(eff["map"]).to_upper(), 12, Color("ffd15c"), false])
	var total := 0.0
	for ln in lines:
		total += UiKit.line_h(self, ln[1], ln[3])
	var ly := pos.y + (dims.y - total) / 2.0
	for i in range(lines.size()):
		var ln: Array = lines[i]
		var l := UiKit.label(self, ln[0], ln[1], ln[2], ln[3])
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size = Vector2(maxf(10.0, tw), UiKit.line_h(self, ln[1], ln[3]))
		var ex := 0.0
		if i == 0:                                    # the race emblem before the name
			ex = l.size.y + 6.0
			UiKit.emblem_rect(self, faction, Vector2(tx, ly), l.size.y)
			l.size.x = maxf(10.0, tw - ex)
		_shell_add(l, Vector2(tx + ex, ly))
		ly += l.size.y


func _faction_picks(seat: String, pos: Vector2, width: float, back: Callable, size := 0.0) -> float:
	## An AI seat's faction pick (0.19.2 spec H3: one per enemy seat): ANY (drawn when you deploy) or one of the five -
	## the characters, the picked one lit. Returns the row's height.
	var pick := str(rival_picks.get(seat, "random"))
	var s := maxf(UiKit.tap_h(self, 50.0), size)
	var aw := UiKit.text_w(self, "ANY", 14, true) + 36.0
	var gap := clampf((width - aw - s * 5.0) / 5.0, 4.0, 10.0)
	UiKit.btn(self, "ANY", pos, Vector2(aw, s), func():
		rival_picks[seat] = "random"
		back.call(), "selected" if pick == "random" else "secondary", faction, 14).tooltip_text = "ANY FACTION"
	for i in range(FACTIONS.size()):
		var f: String = FACTIONS[i]
		var b := UiKit.btn(self, "", pos + Vector2(aw + gap + i * (s + gap), 0), Vector2(s, s), func():
			rival_picks[seat] = f
			back.call(), "selected" if pick == f else "secondary", f)
		b.tooltip_text = UiKit.NAMES[f]
		b.add_child(_cutout(f, Vector2(5, 5), b.size - Vector2(10, 10)))
		UiKit.emblem_badge(b, f, s * 0.36)
	return s


func _difficulty(pos: Vector2, width: float) -> void:
	## DIFFICULTY: Alpha 11's five levels side by side - or, where they don't fit (phones), a < LEVEL > stepper.
	var levels: Array = Rules.AI_LEVELS.keys()
	var gap := 6.0
	var lw := (width - gap * (levels.size() - 1)) / float(levels.size())
	var fs := UiKit.px(self, 15)
	var fits := levels.all(func(l): return UiKit.BODY.get_string_size(str(l).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14.0 <= lw)
	if fits:
		for i in range(levels.size()):
			var lv: String = levels[i]
			var b := UiKit.btn(self, lv.to_upper(), pos + Vector2(i * (lw + gap), 0), Vector2(lw, 44), func():
				ai_level = lv
				_redraw(), "selected" if lv == ai_level else "secondary", faction, 15)
			b.add_theme_font_override("font", UiKit.BODY)
		return
	var i0 := maxi(0, levels.find(ai_level))
	var sw := UiKit.tap_h(self, 44.0)
	UiKit.btn(self, "‹", pos, Vector2(sw, 44), func():
		ai_level = levels[(i0 + levels.size() - 1) % levels.size()]
		_redraw(), "secondary", faction, 20)
	UiKit.btn(self, "›", pos + Vector2(width - sw, 0), Vector2(sw, 44), func():
		ai_level = levels[(i0 + 1) % levels.size()]
		_redraw(), "secondary", faction, 20)
	var mid := UiKit.panel(self, pos + Vector2(sw + 8.0, 0), Vector2(width - sw * 2.0 - 16.0, sw), faction, true)
	var l := UiKit.label(self, "%s   %d / %d" % [str(levels[i0]).to_upper(), i0 + 1, levels.size()], 15, UiKit.INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(mid.size.x, UiKit.line_h(self, 15, true))
	_shell_add(l, mid.position + Vector2(0, (sw - l.size.y) / 2.0))


func show_seats() -> void:
	## RIVALS (a MATCH SETUP sheet; round 2, Daniele 2026-11-04: one screen, no scroll, no pager): compact cells two per
	## row - YOU (your faction, CHANGE -> FACTION), AI LEVEL, then every AI seat (a rival)
	## with its pick (ANY or one of the five). SAVE returns to MATCH SETUP.
	_last_show = show_seats                  # a resize that changes the phone sizing rebuilds it (_fit)
	var sel := _selected_map()
	var modes := _modes_of(sel)
	if not mode in modes:
		mode = modes[0]
	var area := shell_open("OOZE / MATCH SETUP / RIVALS", "home", _cancel_pick, faction)
	var x := shell_x()
	var w := content.size.x - x * 2.0
	var y := area.position.y + 10.0 if shell_slim else page_title(area, "MATCH SETUP / RIVALS", "PICK YOUR RIVALS.")
	var gap := 10.0
	var bh := UiKit.tap_h(self, 48.0)
	var fy := area.end.y - bh - 10.0
	var dw := maxf(UiKit.text_w(self, "SAVE  →", 18, true) + 56.0, 170.0)
	UiKit.btn(self, "SAVE  →", Vector2(content.size.x - x - dw, fy), Vector2(dw, 48), _back_to_setup, "primary", faction, 18)
	_shell_add(UiKit.label(self, "%s  ·  you + %d AI" % [MODE_NAMES.get(mode, mode), _enemy_seats().size()], 15, UiKit.MUTED),
			Vector2(x, fy + (bh - UiKit.line_h(self, 15)) / 2.0))
	var cells := ["A", "level"] + _enemy_seats()
	var cw := floorf((w - gap) / 2.0)
	var ph := UiKit.tap_h(self, 50.0)
	var kl := UiKit.line_h(self, 12, true)
	var rows := ceili(cells.size() / 2.0)
	var avail := fy - 10.0 - y
	var card_h := floorf((avail - gap * (rows - 1)) / rows)                 # ROUND 2b: the cards fill the page
	var aw0 := UiKit.text_w(self, "ANY", 14, true) + 36.0
	ph = clampf(minf(card_h - kl - 6.0 - 20.0, (cw - 28.0 - aw0 - 50.0) / 5.0), ph, ph * 1.8)   # bigger faction picks
	var pad_y := maxf(4.0, (card_h - kl - 6.0 - ph) / 2.0)
	for i in range(cells.size()):
		var s: String = cells[i]
		var p := Vector2(x + (i % 2) * (cw + gap), y + (i / 2) * (card_h + gap))
		UiKit.panel(self, p, Vector2(cw, card_h), faction, s == "A")
		var ry := p.y + pad_y + kl + 6.0
		if s == "level":
			_shell_add(UiKit.label(self, "AI LEVEL", 12, UiKit.COPPER, true, 3), Vector2(p.x + 14.0, p.y + pad_y))
			_difficulty(Vector2(p.x + 14.0, ry), cw - 28.0)
			continue
		var role := "YOU" if s == "A" else "AI RIVAL"
		var kick := "SEAT %s  ·  %s" % [s, role]
		_shell_add(UiKit.label(self, kick, 12, UiKit.COPPER, true, 3), Vector2(p.x + 14.0, p.y + pad_y))
		if s == "A":
			_shell_add(_cutout(faction, Vector2.ZERO, Vector2(ph, ph)), Vector2(p.x + 14.0, ry))
			var nl := UiKit.line_h(self, 15, true)
			UiKit.emblem_rect(self, faction, Vector2(p.x + 14.0 + ph + 10.0, ry + (ph - nl) / 2.0), nl)
			var ct := "CHANGE"
			var chw := UiKit.text_w(self, ct, 14, true) + 34.0
			var nx := 14.0 + ph + 10.0 + nl + 6.0
			_clip(str(UiKit.TAGS[faction]), Vector2(p.x + nx, ry + (ph - nl) / 2.0), 15, UiKit.INK, cw - nx - chw - 24.0, true)
			UiKit.btn(self, ct, Vector2(p.x + cw - 14.0 - chw, ry), Vector2(chw, ph), func():
				_draft = {}
				_pick(show_factions), "tertiary", faction, 14)
		else:
			_faction_picks(s, Vector2(p.x + 14.0, ry), cw - 28.0, show_seats, ph)
	shell_raise()


func _seat_faction_picks() -> Dictionary:
	## Every enemy seat's pick for this mode (0.19.2 spec H3): a faction id, or "random" - main.gd
	## resolves "random" through Sim.resolve_factions (the seed, so it matches Sim.setup()'s own way).
	var out := {}
	for seat in _enemy_seats():
		out[seat] = str(rival_picks.get(seat, "random"))
	return out


func deploy() -> void:
	var modes := _modes_of(_selected_map())
	if not mode in modes:                              # HOME's PLAY with a saved mode this map lost
		mode = modes[0]
	UiKit.save_last_faction(faction)                   # UI: HOME's hero is the faction played last
	UiKit.save_last_play("ai")
	_save_last_setup()                                 # UX pass: HOME's PLAY LAST SETUP
	main.start_match(map_path, faction, _seat_faction_picks(), ai_level, mode, colour, ArmyPresets.loadout_for(faction))   # your ARMIES preset


func show_confirm_demo() -> void:
	## UI: SCREENSHOT HELPER only (--menu-page=confirm_demo) - ConfirmSheet (screen system 26) over a page, with the
	## words a LEAVE MATCH would use. No button in the game opens it; both actions just go back to HOME.
	_last_show = show_confirm_demo
	shell_open("OOZE / CONFIRM", "home", Callable(), faction)
	ConfirmSheet.make(self, "CONFIRM ACTION", "LEAVE THIS MATCH?",
			"Your current match will end. Campaign progress from this attempt will not be saved.",
			"KEEP PLAYING", "LEAVE MATCH", show_main, show_main, faction)


# ------------------------------------------------------------------ online (Net, rooms through the room server)
var _code_box: Control = null                      # ONLINE ROOMS' ROOM CODE frame (web: the native field sits on it)
var _code_inline := false                          # web: room-ui.js's inline code field is on the page
var _code_t := 0.0
var _code_error := ""                              # the field's own error (an incomplete code), shown under it
var _code_value := ""                              # the code last tried: the field keeps it after a failed join
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"   # a room code's characters (no I / O / 0 / 1; web/room-ui.js)


func show_online() -> void:
	## UX pass (Alpha 24 step 3): no ONLINE page - HOME's ONLINE tile hosts (straight into the room) or opens the JOIN WITH
	## CODE sheet; a failed join (Net.status) or a room you left lands back on HOME with the sheet.
	if _room_try != "":                                # a room you made or went back to is gone: its own page says why, never JOIN
		show_lobby()
		return
	_join_open = Net.status != "" or _code_error != "" or _join_open
	show_main()


func _leave_online() -> void:
	Net.status = ""
	_code_error = ""
	_join_open = false
	show_main()


func _faction_row(pos: Vector2, tile: float) -> float:
	## Your faction: its five characters as tiles (the picked one lit in its accent), each name under it - the room
	## gets the pick and its ARMIES preset. Returns the height used.
	tile = UiKit.tap_h(self, tile)
	var nw := 0.0
	for f in FACTIONS:
		nw = maxf(nw, UiKit.text_w(self, UiKit.NAMES[f], 13))
	var step := maxf(tile + 10.0, nw + 10.0)
	for i in range(FACTIONS.size()):
		var f: String = FACTIONS[i]
		var picked := f == faction
		var b := UiKit.btn(self, "", pos + Vector2(i * step + (step - tile) / 2.0, 0), Vector2(tile, tile), func(): _pick_faction(f),
				"selected" if picked else "secondary", f)
		b.tooltip_text = UiKit.TAGS[f]
		var art := TextureRect.new()
		art.texture = UiKit.tex(UiKit.hero_path(f))
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.position = Vector2.ONE * tile * 0.1
		art.size = Vector2.ONE * tile * 0.8
		art.modulate = Color.WHITE if picked else Color(1, 1, 1, 0.72)
		UiKit.hero_neon(art, f, _viewer_col())
		b.add_child(art)
		UiKit.emblem_badge(b, f, tile * 0.34)
		var nm: String = UiKit.NAMES[f]
		_say(nm, pos + Vector2(i * step + (step - UiKit.text_w(self, nm, 13)) / 2.0, tile + 4.0), 13, UiKit.INK if picked else UiKit.MUTED)
	return tile + 4.0 + UiKit.line_h(self, 13)


func _pick_faction(f: String) -> void:
	faction = f
	main.SEAT_FACTIONS[main.HUMAN] = f
	ArmyPresets.room_faction(Net, f)                          # the faction and its ARMIES preset
	if _page == "lobby":
		_close_lobby_sheet()
	else:
		show_main()


var _versus_warmed := false


# --- HOST / RECONNECT (2026-12-27, Daniele: HOST opened the JOIN page for a moment): Net is in no room until the server answers, and the way out
# of "no room" was the JOIN page. Now the lobby itself waits for the room (LobbyPage "opening"), and says so when it does not come.
static var _room_try := ""                         # "host" | "reconnect": the room was asked for here (static: a lost match reloads the scene)
static var _room_was_open := false                 # it opened: what went wrong later is a closed room, not a failed start
var _open_slow := false                            # the waiting page already says the server is slow
var _open_sig := ""                                # what the waiting page says now
const OPEN_SLOW := 6.0                             # seconds


func open_join() -> void:
	## ONLINE > JOIN: the page for the code.
	_join_open = true
	_room_try = ""
	Net.status = ""
	_code_error = ""
	show_main()


func open_room(how: String) -> void:
	UiKit.save_last_play("online")
	_room_try = how
	_room_was_open = false
	_join_open = false
	_lobby_sheet = ""
	_lobby_note = ""
	if how == "reconnect":
		var f := str(Net.rejoin.get("faction", faction))
		faction = f if f in FACTIONS else faction
		ArmyPresets.send_to(Net, faction)
		Net.reconnect()
	else:
		ArmyPresets.send_to(Net, faction)
		Net.host_room(faction)
	show_lobby()


func _stop_opening() -> void:
	## CANCEL / BACK: home. A room we never got into is forgotten; one we dropped out of keeps its RECONNECT.
	var forget := _room_try == "host" and not _room_was_open
	_room_try = ""
	Net.leave(forget)
	main.restore_own_settings()
	show_main()


func _draw_opening() -> void:
	_lobby_sheet = ""
	var failed: bool = Net.bridge == null
	_open_slow = not failed and Net._elapsed > OPEN_SLOW
	var back := _room_try == "reconnect"
	var o := {"failed": failed, "back": _stop_opening, "gold": "START", "go": Callable(), "title": "GOING BACK IN" if back else "OPENING YOUR ROOM"}
	var hint := "Asking the room server for your seat." if back else "Asking the room server for a room."
	if _open_slow:
		hint = "The room server is slow to answer. Still trying."
	if Net.status.begins_with("The match server"):     # (it could not host: this browser does, unranked)
		hint = Net.status
	if failed:
		hint = Net.status if Net.status != "" else "The room server did not answer."
		var again := "reconnect" if not Net.rejoin.is_empty() else "host"
		o["title"] = "ROOM CLOSED" if _room_was_open else ("NOT BACK IN" if back else "NO ROOM YET")
		o["gold"] = "RECONNECT" if again == "reconnect" else ("NEW ROOM" if _room_was_open or back else "TRY AGAIN")
		o["go"] = func(): open_room(again)
	var sig := "%s|%s|%s" % [o["title"], o["gold"], hint]
	if _page == "lobby" and sig == _open_sig and _built_pt > 0.0 and _built_w > 0.0:
		return                                         # (the same words again: a redraw is one empty frame; a resize clears _built_*)
	_open_sig = sig
	bare_open("OOZE / ROOM", "lobby", _stop_opening)
	_chat_btn = null
	_chat_seen = -1
	LobbyPage.draw(self, true, false, hint, "opening", o)
	MenuBits.tap44(self)


func show_lobby() -> void:
	_last_show = show_lobby                  # a resize that changes the phone sizing rebuilds it (_fit)
	if not _versus_warmed:                   # 0.23.3: the VERSUS art decoded while the lobby sits, not on DEPLOY
		_versus_warmed = true
		var fs := [faction]
		for id in Net.roster:
			fs.append(str(Net.roster[id]["faction"]))
		(func(): VersusScreen.warm_art(fs)).call_deferred()
	if _room_try != "":
		if not Net.connected:                      # asked for, not there yet - or not any more
			_draw_opening()
			return
		_room_was_open = true
		_open_sig = ""
	if not Net.in_room():
		show_online()
		return
	if Net.roster.has(Net.local_id()):
		faction = str(Net.roster[Net.local_id()]["faction"])
	## 2026-12-26: the room's own page (LobbyPage): units on their platforms, the hanging screen, the choose panel. No header, no tab bar: nothing
	## on it leads out of the room except LEAVE ROOM.
	bare_open("OOZE / ROOM", "lobby", _lobby_back)
	map_path = Net.map_path                           # the seats' skills read the room's map (relays)
	var host := Net.can_control()                     # the browser host, or a server room's owner (Alpha 20)
	var locked := Net.ready_locked() or Net.active
	var hint := "Press START when you are ready." if host else "The host starts the match."
	var waiting := Net.present_ids().filter(func(id): return not Net.is_ready(int(id))).size()
	if _lobby_note != "":                              # READY: the host's last notice (e.g. "Settings changed - press READY again")
		hint = _lobby_note
	elif Net.status != "" and not (Net.connected and Net.status.begins_with("ROOM ")):   # ("ROOM K7QX - ...": the screen above says it)
		hint = Net.status
	elif host and Net.roster.size() < Net.slots() and Net.ai_fill == "":
		hint = "Share the code, or tap a seat for an AI."
	elif host and waiting > 0:
		hint = "Waiting for %d player%s to press READY." % [waiting, "" if waiting == 1 else "s"]
	elif not host and not Net.is_ready(Net.local_id()):
		hint = "Press READY when your picks are set."
	LobbyPage.draw(self, host, locked, hint)
	if _lobby_sheet != "" and _lobby_sheet != "choose":
		_lobby_sheet_draw(host)
	MenuBits.tap44(self)


var _chat_seen := -1                               # ROUND 4: the last chat line the room's chat panel shows


func _leave_room() -> void:
	_room_try = ""
	_lobby_sheet = ""
	_army_back = Callable()                            # LOBBY FIXES (0.31.21): ARMIES' way back is not the lobby any more
	Net.leave()
	main.restore_own_settings()                        # AUDIT FIX: a round's settings don't outlive the room
	_join_open = false
	Net.status = ""
	show_main()


# --- READY (Alpha 21, ooze20-net-6): the lobby's ready lock and the host's notices ---
func _ready_lock(from: int) -> void:
	## Grey every button built since child `from` (a ready player's picks; the host refuses them anyway).
	for i in range(from, content.get_child_count()):
		var c := content.get_child(i)
		for b in [c] + c.find_children("*", "BaseButton", true, false):
			if b is BaseButton:
				(b as BaseButton).disabled = true


func _on_lobby_note(msg: String) -> void:
	if _page == "lobby" and not Net.active:
		_lobby_note = msg
		show_lobby()
# --- end READY ---


func _loadout_chips(parent: Control, f: String, lo: Dictionary, right_x: float, cy: float, ic: float) -> float:
	## A seat's loadout (SKILLS 2.0) as three framed icons ending at `right_x`: active, map (gold: the no-relay fallback
	## on a map without relays), ultimate (gold frame); dimmed while ABILITIES is OFF. Returns their left edge.
	var eff := ArmyPresets.effective(f, lo, ArmyPresets.map_has_relays(_selected_map()))
	var ids := [eff["active"], eff["map"], eff["ultimate"]]
	var fa := UiKit.accent(f)
	var gold := Color("ffd15c")
	var gap := 6.0
	var x0 := right_x - 3.0 * ic - 2.0 * gap
	for k in range(3):
		var p := Vector2(x0 + k * (ic + gap), cy - ic / 2.0)
		var fr := Panel.new()
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fr.add_theme_stylebox_override("panel", UiKit.sb(Color(UiKit.BASE, 0.9), gold if k == 2 else Color(fa, 0.7), 1, 5))
		fr.position = p
		fr.size = Vector2(ic, ic)
		parent.add_child(fr)
		skill_icon(ids[k], p + Vector2.ONE * ic * 0.14, Vector2.ONE * ic * 0.72, gold if (k == 1 and eff["swapped"] != "") else fa, parent)
	if not Net.abilities:                             # ABILITIES OFF: the icons dimmed
		parent.add_child(UiKit.rect(Vector2(x0 - 2.0, cy - ic / 2.0 - 2.0), Vector2(3.0 * ic + 2.0 * gap + 4.0, ic + 4.0), Color(0.01, 0.04, 0.06, 0.62)))
	return x0


func _colour_row(pos: Vector2, w: float, d := 0.0) -> float:
	## Your colour: one hexagon chip per hue, filled solid in its colour, border the same colour, no words (Daniele,
	## 0.19.0 - the picked one is named in the caption above); taken hues
	## are dimmed and disabled. The picked chip gets HexChip's white ring + scale-up. Wraps on a narrow column; returns
	## the height used.
	var me := Net.local_id()
	var mine := Net.colour_of(me)
	if d <= 0.0:
		d = UiKit.tap_h(self, 44.0)
	var per := maxi(1, int((w + 6.0) / (d + 6.0)))
	for i in range(HUE_NAMES.size()):
		var k: String = HUE_NAMES[i]
		var ok := Net.colour_allowed(me, k) or k == mine
		var b := hex_chip(pos + Vector2((i % per) * (d + 6.0), (i / per) * (d + 6.0)), Vector2(d, d), Rules.HUES[k], [], k == mine, k.to_upper(), func():
			Net.set_colour(k)
			_close_lobby_sheet())
		b.disabled = not ok or Net.active
	var rows := int(ceil(HUE_NAMES.size() / float(per)))
	return rows * d + (rows - 1) * 6.0


# --- ROUND 2 (Daniele 2026-11-04): the lobby on one screen - summaries and seat chips open sheets over the room ---
var _lobby_sheet := ""                             # the open sheet: "mode" | "rules" | "faction" | "colour" | "seat:<slot>"
var _sheet_box: Panel = null                       # the open sheet's panel (_sheet_fit grows it to what was drawn in it)


func _open_lobby_sheet(which: String) -> void:
	_lobby_sheet = which
	if Net.in_room():
		show_lobby()
	else:
		show_setup()


var _rules_from := ""                              # the picker's picked map while the room's RULES sheet is open over it ("" = not from there)
var _choose_info := ""                             # the lobby's choose panel: the skill tapped last (its line is shown)


func _lobby_again() -> void:
	## The open lobby drawn again: the room's, or PLAY VS AI's.
	if Net.in_room():
		show_lobby()
	else:
		show_setup()


func _choose_army(f: String) -> void:
	## The lobby's ARMY keys: the pick and its skills go to the room; you stay where you are.
	if f == faction or Net.ready_locked() or Net.active:
		return
	faction = f
	main.SEAT_FACTIONS[main.HUMAN] = f
	_choose_info = ""
	if Net.in_room():
		ArmyPresets.room_faction(Net, f)
	_lobby_again()


func _choose_skill(slot: String, id: String) -> void:
	_choose_info = id
	if not (Net.ready_locked() or Net.active):
		ArmyPresets.set_pick(faction, slot, id)
		if Net.in_room():
			ArmyPresets.send_to(Net, faction)
	_lobby_again()


func _choose_reset() -> void:
	_choose_info = ""
	ArmyPresets.reset(faction)
	if Net.in_room():
		ArmyPresets.send_to(Net, faction)
	_lobby_again()


func _close_lobby_sheet() -> void:
	_lobby_sheet = ""
	if _rules_from != "":                              # the room's RULES were opened in the map picker: back to it, its map still picked
		map_path = _rules_from
		_rules_from = ""
		if Net.in_room() and Net.can_control() and not Net.active:
			show_maps()
			return
	if Net.in_room():
		show_lobby()
	else:
		show_setup()


func _lobby_back() -> void:
	## The room's BACK (Esc, a phone's back): closes an open sheet. It never leaves the room: only LEAVE ROOM does (2026-12-26).
	if _lobby_sheet != "":
		_close_lobby_sheet()
	elif not Net.in_room():                            # PLAY VS AI: nothing to lose, back to HOME
		show_main()


func _sheet_frame(kicker: String, headline: String, dims: Vector2) -> Rect2:
	## A sheet over the page: the dim (a tap on it closes), a panel centred, its title and CLOSE. Returns the free area
	## inside the panel under the title.
	var dim := UiKit.rect(Vector2(-safe.x, -safe.y), content.size + Vector2(safe.x + safe.z, safe.y + safe.w), Color(0, 0, 0, 0.62))
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_close_lobby_sheet.call_deferred())
	content.add_child(dim)
	dims = Vector2(content.size.x - 2.0 * maxf(60.0, shell_x() * 2.5), minf(dims.y, content.size.y - 20.0))   # ROUND 2b: wide sheets, big controls
	var pos := Vector2(floorf((content.size.x - dims.x) / 2.0), floorf(content.size.y * 0.14))
	var panel := UiKit.panel(self, pos, dims, shell_f)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet_box = panel
	var cw := UiKit.text_w(self, "CLOSE", 14, true) + 34.0
	UiKit.btn(self, "CLOSE", Vector2(pos.x + dims.x - 16.0 - cw, pos.y + 12.0), Vector2(cw, 44), _close_lobby_sheet, "secondary", shell_f, 14)
	var ty := UiKit.title(self, pos.x + 20.0, pos.y + 12.0, kicker, headline, shell_f, 22.0)
	ty = maxf(ty, pos.y + 12.0 + UiKit.tap_h(self, 44.0)) + 10.0
	return Rect2(pos.x + 20.0, ty, dims.x - 40.0, pos.y + dims.y - 16.0 - ty)


func _sheet_fit() -> void:
	## The sheet's panel ends 18 units under the lowest thing drawn after it.
	if not is_instance_valid(_sheet_box):
		return
	var bottom := 0.0
	for i in range(_sheet_box.get_index() + 1, content.get_child_count()):
		var c := content.get_child(i) as Control
		if c != null and c.visible:
			bottom = maxf(bottom, c.position.y + maxf(c.size.y, c.get_combined_minimum_size().y))
	_sheet_box.size.y = bottom - _sheet_box.position.y + 18.0


func _lobby_sheet_draw(host: bool) -> void:
	## OLD-SCREENS (round 04): the room's RULES / SETTING / COLOUR / SEAT sheets in the 44 frame (pattern A, OLD-01..04);
	## MODE and FACTION (hidden: 1V1 only, ARMY opens the army pick page) keep the older sheet.
	var which := _lobby_sheet
	var back := _close_lobby_sheet
	var me := Net.local_id()
	if which == "rules":
		var en := host and not Net.active
		var rows := [                                  # (LAST STAND hidden: always ON, bal-ls-off = a, 2026-12-04)
			["ABILITIES", "Active + map skills in play.", Net.abilities, func(on):
				if on != Net.abilities:
					ArmyPresets.room_toggle_abilities(Net)
				show_lobby(), en],
			["EMPTY SEATS: AI", "Off: the seats wait for players.", Net.ai_fill != "", func(on):
				Net.set_ai_fill(("Standard" if Net.ai_fill == "" else Net.ai_fill) if on else "")
				show_lobby(), en]]
		_s44_rules("THIS ROOM · EVERYONE SEES IT · READY RESETS" if host else "THE HOST SETS THE MAP AND THE RULES", rows, back, back)
	elif which == "setting":
		_s44_setting("THE ROOM BEHIND THE MAP · LOOKS ONLY" if host else "THE HOST PICKS THE SETTING",
				LookTheme.of_room_value(Net.room_backdrop), func(id):
					UiKit.save_setting_choice(id)
					Net.set_room_backdrop(LookTheme.room_value(id))
					show_lobby(), back, back, host and not Net.active)
	elif which == "colour":
		var mine := Net.colour_of(me)
		var free := not (Net.ready_locked() or Net.active)
		var opts := []
		for k in HUE_NAMES:
			opts.append([k, Rules.HUES[k], free and (Net.colour_allowed(me, k) or k == mine)])
		var note := ["COLOUR-BLIND MODE is on:", "your screen shows safe colours."] if Rules.colour_blind() else \
				["One colour per seat, the same", "on every screen. Taken = dim."]
		_s44_colour("YOUR SEAT LIGHTS · NEON, LAMPS, YOUR NUMBERS", opts, mine, func(k):
			Net.set_colour(k)
			show_lobby(), back, back, [], note)
	elif which.begins_with("seat:"):
		_room_seat_sheet(host, int(which.substr(5)))
	else:
		_lobby_sheet_body(host)
		_sheet_fit()


func _room_seat_sheet(host: bool, slot: int) -> void:
	## A room seat: a player (the hero picture, faction, state words, the loadout; your own COLOUR / ARMY keys) or an empty
	## seat (OLD-01: WHO PLAYS, then the AI's level and army).
	var id := -1
	for pid in Net.roster:
		if int(Net.roster[pid]["slot"]) == slot:
			id = int(pid)
	var seat: String = Net.SEATS[slot]
	var back := _close_lobby_sheet
	if id < 0:
		var ai_on := Net.ai_fill != ""
		var can := host and not Net.active
		_s44_ai("SEAT %s · %s" % [seat, ("AI " + Net.ai_fill.to_upper()) if ai_on else "OPEN SEAT"], str(Net.ai_picks.get(seat, "random")),
				Net.ai_fill if ai_on else "Standard", func(f):
					Net.set_ai_pick(seat, f)
					show_lobby(), func(lv):
					Net.set_ai_fill(lv)
					show_lobby(), back, back, can and ai_on,
				[not ai_on, func():
					Net.set_ai_fill("")
					show_lobby(), func():
					Net.set_ai_fill("Standard" if Net.ai_fill == "" else Net.ai_fill)
					show_lobby(), can])
		return
	var me := id == Net.local_id()
	var locked := Net.ready_locked() or Net.active
	var f: String = str(Net.roster[id]["faction"])
	var words := ["HOST" if id == Net.room_owner or (id == 1 and not Net.server_hosted()) else "JOINED"]
	if Net.is_away(id):
		words.append("RECONNECTING")
	elif id != Net.room_owner:
		words.append("READY" if Net.is_ready(id) else "NOT READY")
	var hue := Net.colour_of(id)
	if hue != "":
		words.append(hue.to_upper())
	var o := _s44("SEAT %s · %s" % [seat, "YOU" if me else Net.name_of(id).to_upper()], " · ".join(words), 460, 196, 62, back, back)
	var st: Kit45.Stage = o[0]
	var x: float = o[1]
	var y: float = o[2]
	Life44.inset(st, Life44.hero_tex(f), x + 16.0, y + 54.0, 104, 128, 4.5, Vector2(0.5, 0.42))
	Life44.ring(st, st.R(x + 16.0, y + 54.0, 104, 128), st.u)
	_t44(st, x + 134.0, y + 56.0, 310, str(UiKit.NAMES[f]), 18.0, UiKit.accent(f), true)
	_t44(st, x + 134.0, y + 78.0, 310, str(UiKit.TAGS[f]), 12.0, Kit45.MUTED44)
	_t44(st, x + 134.0, y + 98.0, 200, "LOADOUT", 11.0, Kit45.TEAL44)
	var lo = Net.roster[id].get("loadout", {})
	var eff := ArmyPresets.effective(f, lo if lo is Dictionary else {}, ArmyPresets.map_has_relays(_selected_map()))
	var ids := [eff["active"], eff["map"], eff["ultimate"]]
	for k in range(3):
		var t := Life44.skill_tex(str(ids[k]))
		if t != null:
			Life44.inset(st, t, x + 134.0 + k * 42.0, y + 112.0, 36, 36, 4.5)
	if me:
		_s44_key(st, x + 134.0, y + 152.0, 150, 44, "COLOUR", func(): _open_lobby_sheet("colour"), false, locked, 14.0)
		_s44_key(st, x + 292.0, y + 152.0, 150, 44, "ARMY", func():
			_lobby_sheet = ""
			_pick(show_factions), false, locked, 14.0)


func _lobby_sheet_body(host: bool) -> void:
	var which := _lobby_sheet
	var rowh := UiKit.tap_h(self, 44.0)
	var locked := Net.ready_locked() or Net.active
	if which == "mode":
		var r := _sheet_frame("ROOM / MODE", "HOW MANY PLAY." if host else "THE HOST PICKS THE MODE.", Vector2(900, 330))
		var room_modes: Array = Net.MODES.filter(func(x): return x in MODES_OFFERED)   # 3.0: 1v1 only
		var mcols := 4
		var mw := floorf((r.size.x - 10.0 * (mcols - 1)) / mcols)
		var mh := UiKit.tap_h(self, 60.0)
		for i in range(room_modes.size()):
			var m2: String = room_modes[i]
			var mb := UiKit.btn(self, Net.MODE_LABELS[m2], r.position + Vector2((i % mcols) * (mw + 10.0), (i / mcols) * (mh + 10.0)), Vector2(mw, 60), func():
				Net.set_mode(m2)
				_close_lobby_sheet(), "selected" if m2 == Net.mode else "secondary", shell_f, 18)
			mb.disabled = not host or Net.roster.size() > Net.SLOTS[m2] or Net.maps_for(m2).is_empty()
		var hh := ceilf(room_modes.size() / float(mcols)) * (mh + 10.0) - 10.0
		_say("A mode needs a map that seats it; greyed modes have none, or fewer seats than players in the room.",
				r.position + Vector2(0, hh + 10.0), 13, UiKit.MUTED, r.size.x)
	elif which == "rules":
		var r := _sheet_frame("ROOM / RULES", "MATCH RULES." if host else "THE HOST SETS THE RULES.", Vector2(900, 330))
		var tw := floorf((r.size.x - 10.0) / 2.0)
		var big := UiKit.tap_h(self, 64.0)
		var y := r.position.y
		var items := [                                 # (LAST STAND hidden: always ON, bal-ls-off = a, 2026-12-04)
			["ABILITIES  ·  %s" % ("ON" if Net.abilities else "OFF"), Net.abilities, func(): ArmyPresets.room_toggle_abilities(Net)],
			["EMPTY SEATS  ·  %s" % ("AI " + Net.ai_fill.to_upper() if Net.ai_fill != "" else "PLAYERS"), Net.ai_fill != "",
				func(): Net.set_ai_fill(Net.AI_FILL[(Net.AI_FILL.find(Net.ai_fill) + 1) % Net.AI_FILL.size()])]]
		for k in range(items.size()):
			var it: Array = items[k]
			var act: Callable = it[2]
			var b := UiKit.btn(self, it[0], r.position + Vector2((k % 2) * (tw + 10.0), (k / 2) * (big + 10.0)), Vector2(tw, 64), func():
				act.call()
				show_lobby(), "selected" if it[1] else "secondary", shell_f, 18)
			b.disabled = not host
		y += 2.0 * (big + 10.0)
		var note := "Tap a rule to change it; everyone sees the change and READY resets." if host else "Only the host changes these."
		if host and not Net.can_start():
			note += " DEPLOY opens when every seat is filled (or EMPTY SEATS: AI) and every player is READY."
		_say(note, Vector2(r.position.x, y), 13, UiKit.MUTED, r.size.x)
	elif which == "setting":                          # SETTING PICK: the owner's, for everyone (was BACKGROUND)
		var r := _sheet_frame("ROOM / SETTING", "WHERE THE BATTLE IS FOUGHT." if host else "THE HOST PICKS THE SETTING.", Vector2(1100, 380))
		var used := _setting_tiles(r, LookTheme.of_room_value(Net.room_backdrop), func(id):
			UiKit.save_setting_choice(id)
			Net.set_room_backdrop(LookTheme.room_value(id))
			_close_lobby_sheet(), shell_f, host)
		_say("Everyone in the room plays in it: the walls, the floor, the kit and the HUD." if host else "Only the host changes it.",
				r.position + Vector2(0, used + 8.0), 13, UiKit.MUTED, r.size.x)
	elif which == "faction":
		var r := _sheet_frame("ROOM / YOUR FACTION", str(UiKit.TAGS[faction]) + ".", Vector2(900, 330))
		var fr0 := content.get_child_count()
		var fh := _faction_row(r.position, minf(190.0, r.size.x / 5.0 - 14.0))
		if locked:
			_ready_lock(fr0)
		_say("Your ARMIES preset for it comes along (its skills). " + ("You're READY: UN-READY to change." if Net.ready_locked() else ""),
				r.position + Vector2(0, fh + 10.0), 13, UiKit.MUTED, r.size.x)
	elif which == "colour":
		var mine := Net.colour_of(Net.local_id())
		var r := _sheet_frame("ROOM / YOUR COLOUR", (mine.to_upper() if mine != "" else "PICK A COLOUR") + ".", Vector2(900, 330))
		var cr0 := content.get_child_count()
		var ch := _colour_row(r.position, r.size.x, maxf(UiKit.tap_h(self, 70.0), floorf(r.size.x / 8.0) - 8.0))
		if locked:
			_ready_lock(cr0)
		var hint := "Every seat has one colour, the same on every screen. Taken colours are greyed."
		if Rules.colour_blind():
			hint += " COLOUR-BLIND MODE is on: in the match your screen shows colour-blind-safe colours."
		_say(hint, r.position + Vector2(0, ch + 10.0), 13, UiKit.MUTED, r.size.x)
	elif which.begins_with("seat:"):
		var slot := int(which.substr(5))
		var id := -1
		for pid in Net.roster:
			if int(Net.roster[pid]["slot"]) == slot:
				id = int(pid)
		var seat: String = Net.SEATS[slot]
		var me := id == Net.local_id()
		var head := ("YOU" if me else Net.name_of(id).to_upper()) if id >= 0 else ("AI " + Net.ai_fill.to_upper() if Net.ai_fill != "" else "OPEN SEAT")
		var r := _sheet_frame("ROOM / SEAT %s" % seat, head + ".", Vector2(900, 330))
		var y := r.position.y
		if id >= 0:
			var f: String = str(Net.roster[id]["faction"])
			var ps := 150.0
			portrait(f, Vector2(r.position.x, y), Vector2(ps, ps), Rules.seat_color(seat))
			var tx := r.position.x + ps + 16.0
			var tw := r.size.x - ps - 16.0
			var words := ["HOST · DEPLOYS" if id == Net.room_owner or (id == 1 and not Net.server_hosted()) else "JOINED"]
			if Net.is_away(id):
				words.append("RECONNECTING")
			elif id != Net.room_owner:
				words.append("READY" if Net.is_ready(id) else "NOT READY")
			var hue := Net.colour_of(id)
			if hue != "":
				words.append(hue.to_upper())
			var ty := y + _say(str(UiKit.TAGS[f]), Vector2(tx, y), 17, UiKit.accent(f), tw, true)
			ty += _say("  ·  ".join(words), Vector2(tx, ty + 2.0), 13, UiKit.MUTED, tw) + 10.0
			var lo = Net.roster[id].get("loadout", {})
			var holder := Control.new()
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.position = Vector2(tx, ty)
			holder.size = Vector2(tw, 40)
			content.add_child(holder)
			_loadout_chips(holder, f, lo if lo is Dictionary else {}, 3.0 * 36.0 + 12.0, 20.0, 36.0)
			y += ps + 14.0
		else:                                         # ROUND 4: the vs-AI seat sheet + PLAYER (Daniele)
			var ai_on := Net.ai_fill != ""
			var kl := UiKit.line_h(self, 12, true)
			_say("WHO PLAYS" + ("" if host else "  ·  THE HOST PICKS"), Vector2(r.position.x, y), 12, UiKit.accent(shell_f), 0.0, true, 3)
			y += kl + 4.0
			var wh := UiKit.tap_h(self, 44.0)
			var ww := floorf((r.size.x - 8.0) / 2.0)
			var w0 := content.get_child_count()
			UiKit.btn(self, "PLAYER  ·  SHARE THE CODE", Vector2(r.position.x, y), Vector2(ww, 44), func():
				Net.set_ai_fill("")
				show_lobby(), "selected" if not ai_on else "secondary", shell_f, 14)
			UiKit.btn(self, "AI  ·  UNTIL A PLAYER JOINS", Vector2(r.position.x + ww + 8.0, y), Vector2(r.size.x - ww - 8.0, 44), func():
				Net.set_ai_fill("Standard" if Net.ai_fill == "" else Net.ai_fill)
				show_lobby(), "selected" if ai_on else "secondary", shell_f, 14)
			if not host or Net.active:
				_ready_lock(w0)
			y += wh + 12.0
			_seat_rows(r, str(Net.ai_picks.get(seat, "random")), Net.ai_fill, func(f):
				Net.set_ai_pick(seat, f)
				show_lobby(), func(lv):
				Net.set_ai_fill(lv)
				show_lobby(), host and ai_on and not Net.active, y)
			_sheet_fit()
			return
		# actions: your own picks
		var acts := []
		if me:
			for a in [["COLOUR", "colour"]]:
				var key: String = a[1]
				var b := UiKit.chip(self, a[0], Vector2.ZERO, func(): _open_lobby_sheet(key), shell_f, false)
				b.disabled = locked
				acts.append(b)
			var arm := UiKit.chip(self, "ARMY", Vector2.ZERO, func():
				_lobby_sheet = ""
				_pick(show_factions), shell_f, false)
			arm.disabled = locked
			acts.append(arm)
		elif id < 0:
			var sh := UiKit.chip(self, "SHARE CODE", Vector2.ZERO, _share_code, shell_f, false)
			sh.disabled = Net.room_code == ""
			acts.append(sh)
		if not acts.is_empty():
			_flow(acts, Vector2(r.position.x, minf(y, r.end.y - rowh)), r.size.x)
# --- end ROUND 2 lobby ---


func _step_map(d: int) -> void:
	var pool: Array = Net.maps_for(Net.mode)
	if pool.is_empty():
		return
	var i := pool.find(Net.map_path)
	Net.set_map(pool[posmod(i + d, pool.size())])
	show_lobby()


func _on_net_changed() -> void:
	if _page == "lobby" or (_page == "online" and Net.in_room()):
		_join_open = false
		show_lobby()
	elif _page == "online":
		show_main()


func _open_code() -> void:
	if OS.has_feature("web"):
		var ui = JavaScriptBridge.get_interface("OozeRoom")
		if ui != null:
			ui.openCode("")


func _share_code() -> void:
	if OS.has_feature("web"):
		var ui = JavaScriptBridge.get_interface("OozeRoom")
		if ui != null:
			ui.shareCode(Net.room_code)
	else:
		DisplayServer.clipboard_set(Net.room_code)


static func _valid_code(code: String) -> bool:
	if code.length() != 4:
		return false
	for c in code:
		if CODE_CHARS.find(c) < 0:
			return false
	return true


func _code_field_ready() -> bool:
	## Web: this page's room-ui.js has the inline code field (an older cached one only has the code dialog).
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("!!(window.OozeRoom&&window.OozeRoom.placeCode)", true))


func _join_from_field() -> void:
	## JOIN ROOM: the code in the field (web/room-ui.js's inline <input>); an incomplete one is said under the field.
	## Without the inline field (an older cached room-ui.js) it opens the code dialog, as before.
	if not OS.has_feature("web"):
		return
	if not _code_field_ready():
		_open_code()
		return
	var code := str(JavaScriptBridge.eval("OozeRoom.codeValue()", true)).strip_edges().to_upper()
	if not _valid_code(code):
		_code_error = "Enter all four characters from the host." if code != "" else "Type the host's four-character code first."
		show_main()
		return
	_code_error = ""
	_code_value = code
	ArmyPresets.send_to(Net, faction)                         # the register carries your ARMIES preset
	Net.join_room(code, faction)
	UiKit.save_last_play("online")
	if Net.in_room():
		_join_open = false
	show_lobby()


func _place_code_field() -> void:
	## Web: lay the native code field over ROOM CODE's frame (canvas fractions -> CSS px in the page), or move it
	## there - the same way ACCOUNT's name field sits on its box (_place_name_field).
	if _page != "online" or not is_instance_valid(_code_box) or not _code_field_ready():
		return
	var t := _code_box.get_global_transform_with_canvas()
	var r := Rect2(t.origin, _code_box.size * t.get_scale())
	var vp := get_viewport().get_visible_rect().size
	JavaScriptBridge.eval("OozeRoom.placeCode(%f,%f,%f,%f,%s,%s)" % [r.position.x / vp.x, r.position.y / vp.y,
			r.size.x / vp.x, r.size.y / vp.y, JSON.stringify(_code_value), JSON.stringify("#" + UiKit.accent(shell_f).to_html(false))], true)
	_code_inline = true


func _poll_code(dt: float) -> void:
	## Web, while the inline code field is up: remove it off ONLINE ROOMS, keep it on its frame.
	if not _code_inline:
		return
	if _page != "online":
		JavaScriptBridge.eval("window.OozeRoom&&OozeRoom.removeCode&&OozeRoom.removeCode()", true)
		_code_inline = false
		return
	_code_t -= dt
	if _code_t <= 0.0:
		_code_t = 0.4
		_place_code_field()


func _process(dt: float) -> void:
	## The room code comes from the native DOM field (phone keyboards: web/room-ui.js, Alpha 11's).
	_speed_step()
	if _fade >= 0.0:
		_page_step(minf(dt, 0.034))                    # (the long frame a page is built in does not eat the move)
	if not _sound_seen:                                # the first tap woke the sound: the speaker shows it
		_sound_t -= dt
		if _sound_t <= 0.0:
			_sound_t = 0.25
			_sound_seen = Sfx.awake()
			if _sound_seen:
				for a in find_children("*", "Control", true, false):
					if a is HomeI5.Art:
						a.queue_redraw()
	if _fade < 0.0 and not _warm_done and HudI5.on():
		_warm_step(dt)
	if _page == "lobby" and _room_try != "" and not Net.connected and Net.bridge != null and (Net._elapsed > OPEN_SLOW) != _open_slow:
		show_lobby()                                   # (the server is slow: say so)
	if _page == "lobby" and _lobby_sheet == "":              # ROUND 4: the room chat panel shows a new line
		var hist: Array = Net.chat_history
		var last := int(hist[-1].get("id", hist.size())) if not hist.is_empty() else -1
		if last != _chat_seen:
			_chat_seen = last
			show_lobby()
	if _page == "lobby" and is_instance_valid(_chat_btn):   # unread count on the lobby CHAT button
		_chat_t -= dt
		if _chat_t <= 0.0:
			_chat_t = 0.5
			var n := Net.chat_unread()
			_chat_btn.text = "CHAT (%d)" % n if n > 0 else "CHAT"
			_chat_btn.disabled = not Net.connected
	if OS.has_feature("web"):                                  # PROGRESSION: the HTML name field (ACCOUNT)
		_poll_name(dt)
		_poll_code(dt)                                         # UI: ONLINE ROOMS' inline code field
	if not OS.has_feature("web") or _page != "online":
		return
	var ui = JavaScriptBridge.get_interface("OozeRoom")
	if ui == null:
		return
	var code := str(ui.takeCode())                             # the dialog's code, or Enter in the inline field
	if code.length() == 4:
		_code_error = ""
		_code_value = code
		ArmyPresets.send_to(Net, faction)                         # the register carries your ARMIES preset
		Net.join_room(code, faction)
		UiKit.save_last_play("online")
		show_lobby()


func _exit_tree() -> void:
	for d in _kept.values():                           # (pages kept ready are off the tree: nobody else frees them)
		_free_page(d)
	_kept = {}
	if OS.has_feature("web"):
		var ui = JavaScriptBridge.get_interface("OozeRoom")
		if ui != null:
			ui.closeCode()
		if _code_inline:                                 # UI: ONLINE ROOMS' inline code field, if it is up
			JavaScriptBridge.eval("window.OozeRoom&&OozeRoom.removeCode&&OozeRoom.removeCode()", true)
		if _name_inline:                                 # PROGRESSION: the HTML name field, if it is up
			JavaScriptBridge.eval("window.OozeName&&OozeName.remove()", true)


func _fit() -> void:
	## The page is laid out on a 1280x720 canvas; scale it to fit any screen shape and centre it
	## (Alpha 14 playtest: "screen size varies and half the interface is shrunk to the left").
	if not is_instance_valid(content):
		return
	var vp := get_viewport().get_visible_rect().size
	for r in [scene, _room_old]:
		if is_instance_valid(r) and r.visible:
			r.fit()
	var s := minf(vp.x / 1280.0, vp.y / 720.0)
	content.size = Vector2(1280, 720)
	content.scale = Vector2(s, s)
	content.position = (vp - Vector2(1280, 720) * s) / 2.0
	if _shell:                                        # UI: a shell page spans the whole screen (bars edge to edge),
		var ins := UiKit.safe_insets(vp)              # its controls inside the notch / home-indicator bands
		safe = ins / s                                # (in page units: the bars paint their backs out into them)
		content.size = (vp - Vector2(ins.x + ins.z, ins.y + ins.w)) / s
		content.position = Vector2(ins.x, ins.y)
		if is_instance_valid(_frame):
			for c in [_frame, under]:
				c.position = content.position
				c.scale = content.scale
				c.size = content.size
		if _built_w > 0.0 and _last_show.is_valid() and absf(content.size.x / _built_w - 1.0) > 0.02:
			_built_w = 0.0
			_last_show.call_deferred()
			return
	# A page's tap heights and text sizes (rh / tap / fsz) are computed from the screen when it is built: a page
	# built in portrait, or mid-rotation / fullscreen switch, kept giant buttons after the phone turned (0.20.2,
	# Daniele: "emergency this is what my gf see"). When the phone sizing moves by more than 10 %, rebuild it.
	if _built_pt > 0.0 and _last_show.is_valid():
		var f := _pt_factor()
		if f > 0.0 and absf(f / _built_pt - 1.0) > 0.1:
			_built_pt = 0.0
			_last_show.call_deferred()


func _ring44(st: Kit45.Stage, cx: float, cy: float, r: float, col: Color) -> void:
	var d := Control.new()
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rr := st.R(cx - r, cy - r, r * 2.0, r * 2.0)
	d.position = rr.position
	d.size = rr.size
	d.draw.connect(func(): d.draw_arc(d.size / 2.0, d.size.x / 2.0 - 1.0, 0.0, TAU, 32, col, maxf(1.0, 1.0 * st.u), true))
	st.add_child(d)


func show_room_demo() -> void:
	## SCREENSHOT HELPER only (--menu-page=room_demo): a made-up 1v1 room (host YOU, a ready player,
	## an open seat, an away player) and two chat lines, so the ONLINE ROOM can be shot offline. Never reached in play.
	Net.bridge = RefCounted.new()
	Net.hosting = true
	Net.connected = true
	Net.room_owner = 1
	Net.room_code = "TSBP"
	Net.mode = "1v1"
	var fs := [faction, "null", "", "bloom"]
	Net.roster = {}
	for k in range(Net.slots()):
		if fs[k % 4] == "":
			continue
		Net.roster[k + 1] = {"faction": fs[k % 4], "slot": k, "name": "Player %d" % (k + 1), "ready": k == 1, "away": k == 3}
	Net.chat_history = [{"id": 1, "pid": 2, "who": "Player 2", "text": "gl hf"}, {"id": 2, "pid": 1, "who": "you", "text": "ready when you are"}]
	Net.map_path = map_path
	show_lobby()


func _room_sheet_demo(which: String, empty_b := false) -> void:
	## SCREENSHOT / PROBE HELPER (round 04): a room sheet over the made-up room (show_room_demo).
	show_room_demo()
	if empty_b:
		Net.roster.erase(2)
	_lobby_sheet = which
	show_lobby()


func show_room_rules() -> void:
	_room_sheet_demo("rules")


func show_room_colour() -> void:
	_room_sheet_demo("colour")


func show_room_setting() -> void:
	_room_sheet_demo("setting")


func show_room_seat() -> void:
	_room_sheet_demo("seat:0")


func show_room_ai_seat() -> void:
	_room_sheet_demo("seat:1", true)


var _pg := {}                                      # 45B pagers: page -> the page index shown (no scrolling: ‹ › pages)


static func _thou(n: int) -> String:
	## 6620 -> "6,620" (the remake's numbers)
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _profile_tabs(sel: String, crumb: String, back := Callable(), sub := "YOUR SYNDICATE RECORD", _sub_box := Vector2.ZERO) -> Kit45.Stage:
	## The PROFILE family = menu44 07-11 (Daniele "Yes, lock and build" 2026-12-03, UX #11): ONE page, PROFILE + its sub-line in
	## the header, five 44 pt tabs OVERVIEW / CHALLENGES / LEADERBOARD / HISTORY / ACCOUNT (no page hops, no BACK); `sel` lit
	## ("" = OVERVIEW). The nav keeps PROFILE lit.
	_shell_low = HudI5.on()
	var st := _page44(crumb, "profile", "PROFILE", sub, back, faction)
	_shell_low = false
	var tabs := [["OVERVIEW", show_profile], ["CHALLENGES", func(): show_challenges()], ["LEADERBOARD", show_leaderboard],
			["MATCH HISTORY", show_history], ["ACCOUNT", show_account]]
	var cur := sel if sel != "" else "OVERVIEW"
	if HudI5.on():                                       # the same row of keys as OVERVIEW's, so nothing jumps from tab to tab
		var ps := PageI5.open(self, MenuBits.stage(self, content, content.size))
		PagesI5.tabs(ps, PagesI5.profile_tabs(self), cur)
		content.move_child(st, -1)
		var under := (ps.at(Rect2(0, 230, 1, 1)).position.y + maxf(ps.need(), 132.0) / 2.0 * ps.u) / st.u + 8.0 - 114.0
		st.o.y += under * st.u                             # (what is under the tabs starts right below them)
		st.H -= under
		return st
	var w := (st.W - 44.0 - 32.0) / 5.0
	for i in range(5):
		var t: String = tabs[i][0]
		var b := st.key("KEY44", 22.0 + i * (w + 8.0), 62, w, 44, "HISTORY" if t == "MATCH HISTORY" else t, tabs[i][1] if t != cur else Callable(), t == cur)
		b.size_pt = 14.0
	return st


func _fav_army() -> String:
	## The favourite army: the most played on this device (your current pick until one is played).
	var fav := faction
	var most := 0
	for f in FACTIONS:
		var n := int(Progression.faction_stats(f)["plays"])
		if n > most:
			most = n
			fav = f
	return fav


func _tint44(st: Kit45.Stage, x: float, y: float, w: float, h: float, col: Color, fill := 0.18) -> void:
	## A rounded tint box (the own leaderboard row, the WIN / LOSS chips): col at `fill`, its rim at 0.65.
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, fill)
	sb.border_color = Color(col, 0.65)
	sb.set_border_width_all(maxi(1, int(round(st.u))))
	sb.set_corner_radius_all(int(round(4.0 * st.u)))
	p.add_theme_stylebox_override("panel", sb)
	var r := st.R(x, y, w, h)
	p.position = r.position
	p.size = r.size
	st.add_child(p)


func _dot44(st: Kit45.Stage, cx: float, cy: float, r: float, col: Color) -> void:
	## A faction / seat dot (r pt) at its centre.
	var d := Control.new()
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rr := st.R(cx - r, cy - r, r * 2.0, r * 2.0)
	d.position = rr.position
	d.size = rr.size
	d.draw.connect(func(): d.draw_circle(d.size / 2.0, d.size.x / 2.0, col, true, -1.0, true))
	st.add_child(d)


func _bar44(st: Kit45.Stage, x: float, y: float, w: float, frac: float, col: Color) -> void:
	## The S1 progress track (8 pt) with its fill mask clipped to frac in col.
	var b := st.piece("PROGRESS44", x, y, w, 8)
	b.fill = clampf(frac, 0.0, 1.0)
	b.tints = {"fill": col}


func _in5() -> float:
	## The painted panel (--hud-i5) has screws in its corners: a table's lines and words start this much further in.
	return 6.0 if HudI5.on() else 0.0


func _table44(st: Kit45.Stage, cols: Array, rows: Array, page: String, redraw: Callable, empty: String, more := Callable(), deco := Callable(), cell_dx := {}) -> void:
	## The records table (menu44 10 / 11): one panel, teal column heads, gold rules, four read-only rows of 28 pt a page, the
	## pager centred in the bottom row. cols = [[head, x]] (x from the panel's text inset); a row = [cells] or [cells, colours].
	var R := st.W - 22.0
	var by := st.H - 110.0
	_panel44(st, 22, 114, R - 22.0, by - (_k44(st) - 44.0) - 6.0 - 114.0)
	var rh := minf(28.0, (by - (_k44(st) - 44.0) - 6.0 - 144.0) / 4.0)
	for j in range(cols.size()):
		_t44(st, 34.0 + _in5() + float(cols[j][1]), 126, _col_w(cols, j, R), str(cols[j][0]), 11.0, Kit45.TEAL44)
	for i in range(5):
		_rule44(st, 34.0 + _in5(), R - 12.0 - _in5(), 140.0 + rh * i)
	var n_pages := maxi(1, ceili(rows.size() / 4.0))
	var p := _pager44(st, page, n_pages, redraw, (st.W - 132.0) / 2.0, by, more)
	if rows.is_empty():
		_t44(st, 34.0 + _in5(), 154, R - 46.0 - _in5(), empty, 13.0, Color(Kit45.MUTED44, 0.8), false, 0, true)
		return
	for k in range(4):
		var i := p * 4 + k
		if i >= rows.size():
			break
		var r: Array = rows[i]
		var cells: Array = r[0]
		var cc: Array = r[1] if r.size() > 1 else []
		if deco.is_valid():                            # life pass Part 2: the row's pictures (medals, avatars, map shots, chips)
			deco.call(st, i, 140.0 + rh * (k + 0.5))
		for j in range(mini(cells.size(), cols.size())):
			var col: Color = cc[j] if j < cc.size() and cc[j] is Color else Kit45.INK44
			var dx := float(cell_dx.get(j, 0.0))
			_t44(st, 34.0 + _in5() + float(cols[j][1]) + dx, 140.0 + rh * (k + 0.5), _col_w(cols, j, R) - dx, str(cells[j]), 13.0, col, j <= 1, 0, true)


func _col_w(cols: Array, j: int, R: float) -> float:
	return (float(cols[j + 1][1]) - float(cols[j][1]) - 8.0) if j + 1 < cols.size() else (R - 46.0 - _in5() * 2.0 - float(cols[j][1]))


func show_board_demo() -> void:
	## SCREENSHOT HELPER only (--menu-page=board_demo): LEADERBOARD with made-up rows (three medals, YOU at 48), offline.
	_board_rows = [{"rank": 1, "name": "GOOLORD", "wins": 142, "faction": "null"}, {"rank": 2, "name": "VATMAN", "wins": 131, "faction": "ember"},
			{"rank": 3, "name": "SPLORP", "wins": 97, "faction": "bloom"}]
	_board_me = {"rank": 48, "name": "GUEST-4821", "wins": 3}
	_board_state = "done"
	show_leaderboard()


func show_history_demo() -> void:
	## SCREENSHOT HELPER only (--menu-page=history_demo): MATCH HISTORY with four made-up rows on this device (not saved).
	var now := int(Time.get_unix_time_from_system())
	var rows := [[true, "Y-01", "null", 372, 0], [false, "Y-06", "ember", 520, 3600], [true, "Y-07", "bloom", 303, 90000], [true, "Y-03", "solar", 475, 180000]]
	Progression.history = []
	for r in rows:
		Progression.history.push_front({"t": now - int(r[4]), "map": str(r[1]), "mode": "1v1", "online": false, "room_key": "",
				"duration_s": float(r[3]), "draw": false, "won": bool(r[0]),
				"players": [{"seat": "A", "faction": faction, "is_me": true, "won": bool(r[0])}, {"seat": "B", "faction": str(r[2]), "is_me": false, "won": not bool(r[0])}]})
	show_history()


func show_join_demo() -> void:
	## SCREENSHOT HELPER only (--menu-page=join_demo): the JOIN page with two letters typed.
	_join_open = true
	_code_value = "TS"
	show_main()


const GUIDE := {
	"basics": [
		["TAKE CONTROL", ["Drag from your vat to a connected target.", "Pick 25 %, 50 %, 75 % or 100 % before sending.",
				"Grey nodes never regrow: take them.", "Tap a node to inspect it; UPGRADE in its panel, or double-tap a node you own."]],
		["LEARN BY DOING", ["TRAINING walks you through a first match.", "PLAY VS AI: pick the AI level in MATCH SETUP.",
				"ONLINE: host a room and share its four-letter code.", "CHALLENGES pay SCRAP and XP: claim them in PROFILE."]]],
	"factions": [
		["FIVE SYNDICATES", ["VEX, NULL, BLOOM, EMBER and AEGIS: one army each.", "Every army has its own stats, skills and ultimate.",
				"ARMIES shows them all and keeps your picks.", "Win with a faction to unlock its own vat."]]],
	"skills": [
		["ABILITIES", ["Pick an active, a map skill and the ultimate in ARMIES.", "A ready ability has a bright frame.",
				"Tap it, then choose a valid target.", "Map skills need relays; without them a fallback skill plays."]]],
	"maps": [
		["RELAYS", ["Relays move bridges: switch, ferry, conveyor, launcher.", "A laser relay is a laser tower anyone can take.",
				"Neutral relay buildings fire only when attacked.", "MAP PICKER shows each map's relays and node count."]]],
}
