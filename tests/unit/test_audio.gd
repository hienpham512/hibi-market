extends "res://tests/test_case.gd"
## Audio: buses, volumes saved on the device, safe missing sounds,
## cooldown, crossfaded music that never restarts the same track.

const BEEP_PATH: String = "user://test_beep.tres"
const TUNE_PATH: String = "user://test_tune.tres"

var audio: Node
var _saved_library: SoundLibrary


func before_each() -> void:
	audio = tree.root.get_node(^"Audio")
	_saved_library = audio.library
	ResourceSaver.save(_stream(), BEEP_PATH)
	ResourceSaver.save(_stream(), TUNE_PATH)
	var library := SoundLibrary.new()
	library.sfx = {&"beep": BEEP_PATH, &"ui_click": BEEP_PATH, &"gone": "res://missing.wav"}
	library.music = {&"day": TUNE_PATH, &"day_again": TUNE_PATH}
	audio.library = library
	audio.crossfade_seconds = 0.01


func after_each() -> void:
	audio.stop_all()
	audio.library = _saved_library
	audio.crossfade_seconds = 1.5
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BEEP_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TUNE_PATH))


func _stream() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.data = PackedByteArray([0, 0, 0, 0])
	return wav


func test_all_buses_exist() -> void:
	for bus: StringName in audio.BUSES:
		assert_true(AudioServer.get_bus_index(bus) >= 0, "bus %s" % bus)


func test_default_volumes() -> void:
	assert_near(audio.get_volume(&"Master"), 0.8, 0.001)
	assert_near(audio.get_volume(&"Music"), 0.5, 0.001)
	assert_near(audio.get_volume(&"SFX"), 0.7, 0.001)


func test_volume_is_clamped_saved_and_reloaded() -> void:
	audio.set_volume(&"Music", 1.7)
	assert_near(audio.get_volume(&"Music"), 1.0, 0.001)
	audio.set_volume(&"Music", 0.25)
	audio._volumes.clear()
	audio.load_settings()
	assert_near(audio.get_volume(&"Music"), 0.25, 0.001)


func test_zero_volume_mutes_the_bus() -> void:
	audio.set_volume(&"SFX", 0.0)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")))
	audio.set_volume(&"SFX", 0.5)
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")))


func test_invalid_saved_volume_uses_default() -> void:
	DeviceSettings.set_value(audio.settings_path, "audio", "music", "loud")
	audio.load_settings()
	assert_near(audio.get_volume(&"Music"), 0.5, 0.001)


func test_missing_sound_is_skipped_safely() -> void:
	assert_false(audio.play_sfx(&"unknown"))
	assert_false(audio.play_sfx(&"gone"))


func test_same_sound_waits_for_its_cooldown() -> void:
	assert_true(audio.play_sfx(&"beep"))
	assert_false(audio.play_sfx(&"beep"), "70 ms cooldown")
	assert_true(audio.play_sfx(&"ui_click"), "another sound plays at once")
	audio.reset_cooldowns()
	assert_true(audio.play_sfx(&"beep"))


func test_ui_sounds_use_the_ui_bus() -> void:
	audio.play_sfx(&"ui_click")
	var used: Array[StringName] = []
	for voice: AudioStreamPlayer in audio._voices:
		if voice.stream != null:
			used.append(voice.bus)
	assert_true(&"UI" in used)


func test_music_crossfades_and_never_doubles() -> void:
	audio.play_music(&"day")
	assert_eq(audio.current_music_path(), TUNE_PATH)
	assert_eq(audio.playing_music_count(), 1)
	audio.play_music(&"day")
	audio.play_music(&"day_again")  # another id, same file: keeps playing
	assert_eq(audio.playing_music_count(), 1)


func test_music_to_silence_and_unknown_tracks() -> void:
	audio.play_music(&"day")
	audio.play_music(&"no_such_track")
	assert_eq(audio.current_music_path(), "")
	var released: bool = await wait_until(func() -> bool: return audio.playing_music_count() == 0)
	assert_true(released, "faded out and released")
