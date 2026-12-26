extends "res://tests/balance_study.gd"
## tests/balance_study.gd with the Googatling's reach settable (--gatreach=11.4): the stream at the rockets' reach, to tell the reach from the area.
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gatreach="):
			Rules.GAT_REACH = float(a.substr(11))
		elif a == "--old-armour":                         # as before 0.35.0: vats 1.0 / 1.2 / 1.4 / 1.6, the Gooket Launcher none
			Rules.ARMOUR_TIER = {1: 1.0, 2: 1.2, 3: 1.4, 4: 1.6}
			Rules.ARMOUR_GAT = {}
	super()
