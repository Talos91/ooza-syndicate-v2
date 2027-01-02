class_name Lessons
extends RefCounted
## THE NEW TUTORIAL's save (Daniele 2027-01-02: "1 single session not many ... cover all the basic"). One state for the whole tutorial, in
## the old tutorial's file (it is part of the cloud save: Account) under its OWN section: the old [progress] keys are never read as done
## and never changed. SKIP is stored as skipped, never as completed; a finished tutorial stays finished.

const SECTION := "basics"


static func _file() -> ConfigFile:
	var cf := ConfigFile.new()
	cf.load(OldProgress.tutorial_path)
	return cf


static func has(key: String) -> bool:
	## "completed" | "skipped" | "offered"
	return bool(_file().get_value(SECTION, key, false))


static func mark(key: String) -> void:
	var cf := _file()                                 # (read again right before the write: every other key stays)
	if bool(cf.get_value(SECTION, key, false)):
		return
	cf.set_value(SECTION, key, true)
	cf.save(OldProgress.tutorial_path)


static func offer_due() -> bool:
	## Once, to somebody who has never played a match on this device (or account).
	if has("offered") or has("completed") or has("skipped"):
		return false
	Progression.level()                               # (loads the save)
	return Progression.xp <= 0 and Progression.history.is_empty()


class Offer extends Node:
	## Waits on HOME until nothing lies over it (privacy notice, fullscreen gate, a sheet), then asks once.
	var main
	var _t := 0.0

	func _process(dt: float) -> void:
		var m = main.menu_layer
		if not is_instance_valid(m):
			queue_free()
			return
		_t = _t + dt if _clear(m) else 0.0
		if _t < 0.6:
			return
		Lessons.mark("offered")
		ConfirmSheet.make(m, "NEW HERE?", "Learn the basics", "One short round, a few minutes. You find it on HOME any time.",
				"PLAY TUTORIAL", "NOT NOW", main.start_lessons, func(): pass, m.faction)
		queue_free()

	func _clear(m) -> bool:
		if str(m.telemetry_page_name()) != "home":
			return false
		for c in main.get_children():
			if c is PrivacyNotice or c is FullscreenGate:
				return false
		for c in m.content.get_children():
			if c is ConfirmSheet:
				return false
		return true
