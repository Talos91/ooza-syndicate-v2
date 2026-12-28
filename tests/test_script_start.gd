extends SceneTree
## Every suite starts with --script, where autoload names do not exist: the shared classes must still compile there and the new look be on.
## Godot --headless --path . --script res://tests/test_script_start.gd
func _initialize() -> void:
	var bad := 0
	for n in ["hud_i5", "page_i5", "pages_i5", "home_i5", "armies_i5", "kit45", "life44", "menu_bits", "ui_kit", "map_builder", "arena_a", "family", "unit_view", "vat_count"]:
		var p := "res://scripts/%s.gd" % n
		var s: Script = load(p) if ResourceLoader.exists(p) else null
		if s == null or not s.can_instantiate():
			bad += 1
			print("FAIL ", p, " does not compile")
	if not load("res://scripts/arena_a.gd").on:
		bad += 1
		print("FAIL the old arena is on")
	print("test_script_start: ", "PASS" if bad == 0 else "FAIL %d" % bad)
	quit(mini(bad, 1))
