class_name SettingsRows
extends RefCounted
## THE settings (Daniele 2026-12-28: the header's gear works again): one list for PAUSE > SETTINGS (hud.gd: one tap = the next value) and the
## menu's SETTINGS page (menu.gd show_settings: every value a key). Names, values and what a tap does live here only; Sfx, Music and
## PerfProfile save them in user://settings.cfg, so both places always show the same.


static func rows() -> Dictionary:
	## id -> {"name", "now" (the value in words), "opts": [[text, picked, call], ...]} or {"name", "act"} for a plain button.
	var fps_auto := PerfProfile.fps_mode() == "auto"
	var gfx_auto := PerfProfile.mode() == "auto"
	var out := {
		"sound": _on_off("SOUND", Sfx.sound_on(), Sfx.set_on),
		"volume": _steps("VOLUME", Rules.SOUND_VOLUME_STEPS, Sfx.volume(), Sfx.set_volume),
		"test": {"name": "TEST SOUND", "act": func(): AudioDiag.run_test()},
		"music": _on_off("MUSIC", Music.music_on(), Music.set_on),
		"match_music": _steps("MATCH MUSIC", Rules.MUSIC_VOLUME_STEPS, Music.volume("match"), func(v): Music.set_volume(v, "match")),
		"graphics": {"name": "GRAPHICS", "now": "AUTO (%s)" % ("PHONE" if PerfProfile.is_phone() else "FULL") if gfx_auto else str(PerfProfile.MODE_NAMES[PerfProfile.mode()]),
				"opts": PerfProfile.MODES.map(func(m): return [str(PerfProfile.MODE_NAMES[m]), PerfProfile.mode() == m, func(): PerfProfile.set_mode(m)])},
		"fps": {"name": "FRAME RATE", "now": "AUTO (%d)" % int(PerfProfile.PROFILES[PerfProfile.level()]["fps"]) if fps_auto else PerfProfile.fps_mode(),
				"opts": PerfProfile.FPS_MODES.map(func(f): return ["AUTO" if f == "auto" else f, PerfProfile.fps_mode() == f, func(): PerfProfile.set_fps(f)])},
		"detail": {"name": "DETAIL", "now": "LOW" if Rules.low_detail else "FULL",
				"opts": [["FULL", not Rules.low_detail, func(): PerfProfile.set_detail(false)], ["LOW", Rules.low_detail, func(): PerfProfile.set_detail(true)]]},
	}
	if FullscreenGate.available():                     # (web, not iPhone: no fullscreen there)
		out["fullscreen"] = {"name": "FULLSCREEN", "act": FullscreenGate.request}
	return out


static func _on_off(label: String, on: bool, set_v: Callable) -> Dictionary:
	return {"name": label, "now": "ON" if on else "OFF", "opts": [["ON", on, set_v.bind(true)], ["OFF", not on, set_v.bind(false)]]}


static func _steps(label: String, steps: Array, now: int, set_v: Callable) -> Dictionary:
	return {"name": label, "now": "%d %%" % now, "opts": steps.map(func(v): return ["%d %%" % int(v), int(v) == now, set_v.bind(int(v))])}


static func picked(row: Dictionary) -> int:
	for i in range(row["opts"].size()):
		if row["opts"][i][1]:
			return i
	return 0


static func next(row: Dictionary) -> void:
	## One tap in PAUSE: the value after the picked one, round.
	(row["opts"][(picked(row) + 1) % row["opts"].size()][2] as Callable).call()


static func pause_key(row: Dictionary, again: Callable) -> Array:
	## [text, call] for a MatchScreens card; `again` draws the card anew with the new value.
	if row.has("act"):
		return [row["name"], row["act"]]
	return ["%s: %s" % [row["name"], row["now"]], func(): next(row); again.call()]
