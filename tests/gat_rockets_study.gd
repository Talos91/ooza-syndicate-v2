extends "res://tests/balance_study.gd"
## tests/balance_study.gd with the Googatling's reach settable (--gatreach=11.4): the stream at the rockets' reach, to tell the reach from the area.
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gatreach="):
			Rules.GAT_REACH = float(a.substr(11))
	super()
