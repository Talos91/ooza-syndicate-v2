class_name OldProgress
extends RefCounted
## The tutorial and the campaign left the game on 2026-12-28 (both will be made anew; the old ones: tag before-cleanup-0.36).
## What players did in them stays: the two save files on the device are never changed here, and the account's cloud save keeps
## carrying them, in the same form as before (Account.pack_save / restore_save). The new tutorial and campaign can read them.

static var tutorial_path := "user://tutorial.cfg"    # [progress] completed_v2 / skipped_v2 = lesson ids, offered, relay_kill
static var campaign_path := "user://campaign.cfg"    # [progress] vex_04 = {stars, won, ...}, [unlocks], [seen]
const LESSONS := ["quick", "relays", "structures", "skills", "team"]


static func tutorial_done() -> bool:
	## All five lessons completed: the Graduate vat was earned.
	var cf := ConfigFile.new()
	if cf.load(tutorial_path) != OK:
		return false
	var done: Array = cf.get_value("progress", "completed_v2", [])
	return LESSONS.all(func(id): return id in done)


static func campaign() -> Dictionary:
	## The campaign file as the cloud save holds it: {version, progress: {"vex:04": record}, unlocks_pending, seen}.
	var out := {"version": 1, "progress": {}, "unlocks_pending": {}, "seen": {}}
	var cf := ConfigFile.new()
	if cf.load(campaign_path) != OK:
		return out
	for k in _keys(cf, "progress"):
		var v = cf.get_value("progress", k, {})
		if v is Dictionary:
			out["progress"][str(k).replace("_", ":")] = v
	for k in _keys(cf, "unlocks"):
		out["unlocks_pending"][str(k).replace("|", ":")] = str(cf.get_value("unlocks", k, ""))
	for k in _keys(cf, "seen"):
		out["seen"][str(k).replace("|", ":")] = true
	return out


static func put_campaign(d: Dictionary) -> bool:
	## The cloud copy onto this device (the account wins).
	var cf := ConfigFile.new()
	cf.set_value("meta", "version", int(d.get("version", 1)))
	for k in d.get("progress", {}):
		if d["progress"][k] is Dictionary:
			cf.set_value("progress", str(k).replace(":", "_"), d["progress"][k])
	for k in d.get("unlocks_pending", {}):
		cf.set_value("unlocks", str(k).replace(":", "|"), str(d["unlocks_pending"][k]))
	for k in d.get("seen", {}):
		cf.set_value("seen", str(k).replace(":", "|"), true)
	return cf.save(campaign_path) == OK


static func _keys(cf: ConfigFile, section: String) -> PackedStringArray:
	return cf.get_section_keys(section) if cf.has_section(section) else PackedStringArray()
