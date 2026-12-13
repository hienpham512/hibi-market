extends Node
## Autoload "Audio": the game's one place for music, ambient loops, sound
## effects and volume (docs/music-sound.md, "Technical"). Adapted from
## Hibi Town's AudioManager. Lives across scene changes, so music keeps
## playing and only changes when asked.
##   - Music: play_music(id) crossfades (1.5 s) to that track from the
##     SoundLibrary; the same track is never restarted or doubled.
##   - Ambient: play_ambient(id) crossfades the ambient loop the same way.
##   - Sound effects: play_sfx(id), at most once per 70 ms per sound, 8
##     voices (the oldest reused). Ids starting with "ui_" use the UI bus.
##   - Volume: one 0..1 slider per bus, saved on this device.
## Missing files or sounds are skipped silently: audio never breaks play.
## Success sounds play only after an action is accepted (CLAUDE.md, rule 7);
## refusals play &"ui_error".

signal music_changed(music_id: StringName, path: String)
signal ambient_changed(ambient_id: StringName, path: String)
signal volume_changed(bus: StringName, value: float)
## The music dipped for a moment (a Legendary arrival, docs/rarity.md): by `depth_db`, for about `seconds`.
signal music_ducked(depth_db: float, seconds: float)

const LIBRARY_PATH: String = "res://data/audio/sound_library.tres"
const MASTER: StringName = &"Master"
const MUSIC: StringName = &"Music"
const AMBIENT: StringName = &"Ambient"
const SFX: StringName = &"SFX"
const UI: StringName = &"UI"
const BUSES: Array[StringName] = [MASTER, MUSIC, AMBIENT, SFX, UI]
## First-run volumes (docs/hibi-town-lessons.md §5: Master 80 %, Music 50 %, Effects 70 %).
const DEFAULT_VOLUMES: Dictionary[StringName, float] = {MASTER: 0.8, MUSIC: 0.5, AMBIENT: 0.7, SFX: 0.7, UI: 0.7}
const SILENT_DB: float = -60.0
const SFX_COOLDOWN_MS: int = 70
const SFX_VOICES: int = 8
const SETTINGS_SECTION: String = "audio"

var library: SoundLibrary
## Where volumes are saved (shared device settings file; tests use their own).
var settings_path: String = DeviceSettings.DEFAULT_PATH
var crossfade_seconds: float = 1.5
var current_music: StringName = &""
var current_ambient: StringName = &""
## Sound ids played recently, newest last (tests and debugging).
var recent_sfx: Array[StringName] = []
## False without a real audio device (headless runs use the Dummy driver).
## State, fades and volumes still work; only the play() calls are skipped.
var output_enabled: bool = AudioServer.get_driver_name() != "Dummy"

var _volumes: Dictionary[StringName, float] = {}
var _music: CrossfadePair
var _ambient: CrossfadePair
var _voices: Array[AudioStreamPlayer] = []
var _last_played: Dictionary[StringName, int] = {}
var _clock_ms: int = 0
var _streams: Dictionary[String, AudioStream] = {}
## How far the music is dipped now (0 = not; duck_music()), on top of the Music volume.
var music_duck_db: float = 0.0:
	set(value):
		music_duck_db = minf(value, 0.0)
		_set_bus_db(MUSIC)
var _duck: Tween


## Two players that crossfade into each other (one for music, one for ambient).
class CrossfadePair extends RefCounted:
	var players: Array[AudioStreamPlayer] = []
	var active: int = 0
	var path: String = ""
	var fades: Dictionary[AudioStreamPlayer, Tween] = {}

	func current() -> AudioStreamPlayer:
		return players[active]

	func playing_count() -> int:
		return players.filter(func(p: AudioStreamPlayer) -> bool: return p.stream != null).size()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false  # see _quit_quietly()
	library = load(LIBRARY_PATH) as SoundLibrary if ResourceLoader.exists(LIBRARY_PATH) else null
	if library == null:
		library = SoundLibrary.new()
	_music = _make_pair("Music", MUSIC)
	_ambient = _make_pair("Ambient", AMBIENT)
	for i: int in SFX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "Sfx%d" % i
		add_child(voice)
		_voices.append(voice)
	load_settings()


func _process(delta: float) -> void:
	_clock_ms += roundi(delta * 1000.0)


func _make_pair(prefix: String, bus: StringName) -> CrossfadePair:
	var pair := CrossfadePair.new()
	for i: int in 2:
		var player := AudioStreamPlayer.new()
		player.name = "%s%d" % [prefix, i]
		player.bus = _bus_or_master(bus)
		player.volume_db = SILENT_DB
		player.finished.connect(_on_loop_finished.bind(pair, player))
		add_child(player)
		pair.players.append(player)
	return pair


# --- music and ambient -------------------------------------------------------------------

## Crossfades to a music track (&"" for silence). The same track keeps playing.
func play_music(music_id: StringName) -> void:
	if music_id == current_music:
		return
	current_music = music_id
	var path: String = _crossfade(_music, library.music.get(music_id, ""))
	music_changed.emit(music_id, path)


## Crossfades to an ambient loop (&"" for silence).
func play_ambient(ambient_id: StringName) -> void:
	if ambient_id == current_ambient:
		return
	current_ambient = ambient_id
	var path: String = _crossfade(_ambient, library.ambient.get(ambient_id, ""))
	ambient_changed.emit(ambient_id, path)


## D541: crossfades to an ambient loop by its file (the owner's ambience beds, found by name, not in the library);
## the same file is never restarted.
func play_ambient_path(path: String) -> void:
	if StringName(path) == current_ambient:
		return
	current_ambient = StringName(path)
	var shown: String = _crossfade(_ambient, path)
	ambient_changed.emit(StringName(path), shown)


## The music file playing now ("" for silence).
func current_music_path() -> String:
	return _music.path


## Music players holding a track (never more than one, except mid-crossfade).
func playing_music_count() -> int:
	return _music.playing_count()


## Returns the path that plays ("" if missing).
func _crossfade(pair: CrossfadePair, path: String) -> String:
	var stream: AudioStream = _load(path)
	if stream == null:
		path = ""
	if path == pair.path and (path.is_empty() or pair.current().stream != null):
		return path  # same track: keep it going
	pair.path = path
	_fade(pair, pair.current(), SILENT_DB, true)
	if stream == null:
		return path
	pair.active = 1 - pair.active
	var next: AudioStreamPlayer = pair.current()
	if pair.fades.has(next):
		pair.fades[next].kill()
	next.stream = stream
	next.volume_db = SILENT_DB
	if output_enabled:
		next.play()
	_fade(pair, next, 0.0, false)
	return path


func _fade(pair: CrossfadePair, player: AudioStreamPlayer, to_db: float, stop_after: bool) -> void:
	if pair.fades.has(player):
		pair.fades[player].kill()
		pair.fades.erase(player)
	if player.stream == null:
		return
	var tween := create_tween()
	tween.tween_property(player, ^"volume_db", to_db, crossfade_seconds).set_trans(Tween.TRANS_SINE)
	if stop_after:
		tween.tween_callback(_silence.bind(pair, player))
	pair.fades[player] = tween


func _silence(pair: CrossfadePair, player: AudioStreamPlayer) -> void:
	player.stop()
	player.stream = null
	pair.fades.erase(player)


## Tracks loop: restart the current one when it ends.
func _on_loop_finished(pair: CrossfadePair, player: AudioStreamPlayer) -> void:
	if player == pair.current() and not pair.path.is_empty():
		player.play()


## Dips the music for a moment (a Legendary arrival): down by `depth_db` in `fade_seconds`, held `hold_seconds`,
## then back. The Music volume slider is untouched. Safe with no music playing.
func duck_music(depth_db: float = -10.0, hold_seconds: float = 3.0, fade_seconds: float = 0.6) -> void:
	if _duck != null:
		_duck.kill()
	_duck = create_tween()
	_duck.tween_property(self, ^"music_duck_db", minf(depth_db, 0.0), fade_seconds).set_trans(Tween.TRANS_SINE)
	_duck.tween_interval(hold_seconds)
	_duck.tween_property(self, ^"music_duck_db", 0.0, fade_seconds * 2.0).set_trans(Tween.TRANS_SINE)
	music_ducked.emit(depth_db, fade_seconds * 3.0 + hold_seconds)


# --- sound effects -----------------------------------------------------------------------

## Plays a sound effect. Returns false if it doesn't exist or just played.
func play_sfx(sound_id: StringName) -> bool:
	var stream: AudioStream = _load(library.sfx.get(sound_id, ""))
	if stream == null:
		return false
	if _last_played.has(sound_id) and _clock_ms - _last_played[sound_id] < SFX_COOLDOWN_MS:
		return false
	_last_played[sound_id] = _clock_ms
	var voice: AudioStreamPlayer = _free_voice()
	voice.stream = stream
	voice.bus = _bus_or_master(UI if String(sound_id).begins_with("ui_") else SFX)
	voice.volume_db = library.sfx_volume_db.get(sound_id, 0.0)
	if output_enabled:
		voice.play()
	recent_sfx.append(sound_id)
	if recent_sfx.size() > 32:
		recent_sfx.pop_front()
	return true


## Forgets recent plays, so every sound can play again at once (tests).
func reset_cooldowns() -> void:
	_last_played.clear()


func _free_voice() -> AudioStreamPlayer:
	for voice: AudioStreamPlayer in _voices:
		if not voice.playing:
			return voice
	var best: AudioStreamPlayer = _voices[0]
	for voice: AudioStreamPlayer in _voices:
		if voice.get_playback_position() > best.get_playback_position():
			best = voice
	return best


func _load(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if not _streams.has(path):
		_streams[path] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _streams[path]


# --- volume and settings -----------------------------------------------------------------

func get_volume(bus: StringName) -> float:
	return _volumes.get(bus, DEFAULT_VOLUMES.get(bus, 1.0))


## Sets a bus volume (0..1), applies it at once and saves it.
func set_volume(bus: StringName, value: float) -> void:
	_apply_volume(bus, value)
	DeviceSettings.set_value(settings_path, SETTINGS_SECTION, String(bus).to_lower(), get_volume(bus))
	EventBus.setting_changed.emit(SETTINGS_SECTION, String(bus).to_lower(), get_volume(bus))


## Reads saved volumes; anything missing or invalid uses the default.
func load_settings() -> void:
	for bus: StringName in BUSES:
		var value: Variant = DeviceSettings.get_value(settings_path, SETTINGS_SECTION, String(bus).to_lower(), null)
		var valid: bool = (value is float or value is int) and is_finite(float(value)) and float(value) >= 0.0 and float(value) <= 1.0
		_apply_volume(bus, float(value) if valid else DEFAULT_VOLUMES[bus])


func _apply_volume(bus: StringName, value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	_volumes[bus] = value
	_set_bus_db(bus)
	volume_changed.emit(bus, value)


func _set_bus_db(bus: StringName) -> void:
	var value: float = get_volume(bus)
	var index: int = AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_mute(index, value <= 0.001)  # (linear_to_db(0) is -inf)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.001)) + (music_duck_db if bus == MUSIC else 0.0))


func _bus_or_master(bus: StringName) -> StringName:
	return bus if AudioServer.get_bus_index(bus) >= 0 else MASTER


# --- quitting ----------------------------------------------------------------------------

## Stops and releases every stream (a stream still playing at exit is
## reported as leaked).
func stop_all() -> void:
	for pair: CrossfadePair in [_music, _ambient]:
		for player: AudioStreamPlayer in pair.players:
			player.stop()
			player.stream = null
		pair.fades.clear()
		pair.path = ""
	for voice: AudioStreamPlayer in _voices:
		voice.stop()
		voice.stream = null
	_streams.clear()
	current_music = &""
	current_ambient = &""


## Closing the window: silence first, then quit two frames later (no click,
## no leak warnings).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_quietly()


func _quit_quietly() -> void:
	stop_all()
	for i: int in 2:
		await get_tree().process_frame
	get_tree().quit()


func _exit_tree() -> void:
	stop_all()
