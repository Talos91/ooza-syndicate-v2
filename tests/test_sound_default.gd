extends SceneTree
## SOUND and MUSIC: on for who never chose, off for who switched it off (2026-12-28).
## Godot --headless --path . --script res://tests/test_sound_default.gd
const F := "user://test_sound_default.cfg"
var bad := 0


func _start(saved: Dictionary) -> void:
	var cf := ConfigFile.new()
	for k in saved:
		cf.set_value("audio", k, saved[k])
	cf.set_value("graphics", "mode", "auto")
	cf.save(F)
	Sfx.path = F
	Sfx._volume = -1
	Music._volume = -1
	Sfx._chosen = false
	Music._chosen = false


func _ok(what: String, sound: bool, music: bool) -> void:
	var good := Sfx.sound_on() == sound and Music.music_on() == music
	bad += 0 if good else 1
	print("%s  %s: sound %s, music %s" % ["ok  " if good else "FAIL", what, Sfx.sound_on(), Music.music_on()])


func _initialize() -> void:
	_start({})
	_ok("a new player", true, true)
	_start({"volume": 60, "music_volume_v2": 15})
	_ok("only the volumes were ever changed", true, true)
	_start({"on_v3": false, "music_on_v3": false})
	_ok("both switched off", false, false)
	_start({"music_on_v3": false})
	_ok("silenced with the speaker key", false, false)
	_start({"on_v3": true, "music_on_v3": false})
	_ok("effects without music", true, false)
	_start({"on_v3": false})
	_ok("effects switched off, music never touched: stays silent", false, false)
	_start({})
	Sfx.set_volume(15)
	Music.set_volume(15)
	var cf := ConfigFile.new()
	cf.load(F)
	var none := not cf.has_section_key("audio", "on_v3") and not cf.has_section_key("audio", "music_on_v3") and str(cf.get_value("graphics", "mode", "")) == "auto"
	bad += 0 if none else 1
	print("%s  a new volume saves no ON or OFF, other settings stay" % ("ok  " if none else "FAIL"))
	Sfx.toggle_all()
	_ok("the speaker key: all off", false, false)
	Sfx.toggle_all()
	_ok("the speaker key again: as before", true, true)
	Music.set_on(false)
	Sfx.toggle_all()
	Sfx.toggle_all()
	_ok("off and on keeps the music off", true, false)
	print("test_sound_default: %s" % ("PASS" if bad == 0 else "%d FAILED" % bad))
	quit(mini(bad, 1))
