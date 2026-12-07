class_name RarityChime
extends Node
## The rarity arrivals' sounds (docs/rarity.md section 1, docs/music-sound.md): a soft chime (Epic), a special sound
## (Mythic: a wind chime for day customers, a low "rin" bell for spirits) and a Legendary bell.
## The game has no recorded sounds for them yet: Audio plays the sound library's "rarity_<id>" when it has one; until
## then a soft bell note is synthesised here once (a few decaying partials, gentle attack) and played at each note's
## pitch, so every arrival is heard. The node frees itself when its last note has rung out.

## The sounds by id: [notes as (frequency Hz, start seconds)], partial set.
const SOUNDS: Dictionary[StringName, Array] = {
	&"chime": [[Vector2(1318.5, 0.0), Vector2(1975.5, 0.13)], &"bright"],
	&"wind_chime": [[Vector2(1760.0, 0.0), Vector2(1318.5, 0.08), Vector2(1174.7, 0.17), Vector2(987.8, 0.27),
		Vector2(880.0, 0.4)], &"bright"],
	&"rin": [[Vector2(523.3, 0.0), Vector2(784.0, 0.03)], &"bell"],
	&"legendary": [[Vector2(392.0, 0.0), Vector2(587.3, 0.3), Vector2(784.0, 0.55), Vector2(987.8, 0.8),
		Vector2(1174.7, 1.05)], &"bell"],
}
## One synthesised note per partial set: partials as [ratio, amplitude], decay per second, seconds (at BASE_HZ).
const VOICES: Dictionary[StringName, Array] = {
	&"bright": [[[1.0, 1.0], [2.0, 0.35], [3.01, 0.14], [4.17, 0.06]], 2.4, 2.2],  # a glassy chime
	&"bell": [[[1.0, 1.0], [2.76, 0.32], [5.4, 0.12], [1.5, 0.18]], 1.2, 3.6],  # a temple bowl's shimmer
}
const BASE_HZ: float = 880.0
const MIX_RATE: int = 22050
const PEAK: float = 0.42
## Volume of the synthesised sounds (soft: they sit under the music).
const VOLUME_DB: float = -8.0

## Which sound it plays.
var sound: StringName = &""
## Seconds until it frees itself.
var seconds_left: float = 0.0

static var _voices: Dictionary[StringName, AudioStreamWAV] = {}


## Plays a sound: the library's "rarity_<id>" through Audio when it exists, else the synthesised one under `parent`.
## Returns the node playing it (null when Audio played it or the id is unknown).
static func play(id: StringName, parent: Node) -> RarityChime:
	var audio: Node = parent.get_node_or_null(^"/root/Audio") if parent.is_inside_tree() else null
	if audio != null and audio.has_method(&"play_sfx") and bool(audio.call(&"play_sfx", StringName("rarity_" + String(id)))):
		return null
	if not SOUNDS.has(id):
		push_warning("RarityChime: unknown sound '%s'" % id)
		return null
	var node := RarityChime.new()
	node.name = "Sound_" + String(id)
	node.sound = id
	node.seconds_left = length(id)
	parent.add_child(node)
	return node


## The sound's length in seconds (0 for an unknown id).
static func length(id: StringName) -> float:
	if not SOUNDS.has(id):
		return 0.0
	var notes: Array = SOUNDS[id][0]
	var last: Vector2 = notes[notes.size() - 1]
	var lowest: float = INF
	for note: Vector2 in notes:
		lowest = minf(lowest, note.x)
	return last.y + float(VOICES[SOUNDS[id][1]][2]) * BASE_HZ / lowest  # (a lower note rings longer)


func _ready() -> void:
	var notes: Array = SOUNDS[sound][0]
	var stream: AudioStreamWAV = voice(SOUNDS[sound][1])
	var bus: StringName = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	for i: int in notes.size():
		var note: Vector2 = notes[i]
		var player := AudioStreamPlayer.new()
		player.name = "Note%d" % i
		player.stream = stream
		player.pitch_scale = note.x / BASE_HZ
		player.volume_db = VOLUME_DB - i * 0.8  # later notes a little softer
		player.bus = bus
		add_child(player)
		if AudioServer.get_driver_name() == "Dummy":
			continue
		if note.y <= 0.0:
			player.play()
		else:
			get_tree().create_timer(note.y).timeout.connect(player.play)


func _process(delta: float) -> void:
	seconds_left -= delta
	if seconds_left <= 0.0:
		queue_free()


## One bell note at BASE_HZ for a partial set (made once, then pitched for each note).
static func voice(kind: StringName) -> AudioStreamWAV:
	if _voices.has(kind):
		return _voices[kind]
	var spec: Array = VOICES[kind]
	var partials: Array = spec[0]
	var decay: float = spec[1]
	var count: int = int(float(spec[2]) * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for k: int in partials.size():
		# a turning phasor (cheap sine) whose size decays a little each sample
		var step: float = TAU * BASE_HZ * float(partials[k][0]) / MIX_RATE
		var turn_cos: float = cos(step)
		var turn_sin: float = sin(step)
		var shrink: float = exp(-decay * (1.0 + k * 0.7) / MIX_RATE)
		var re: float = float(partials[k][1])
		var im: float = 0.0
		for i: int in count:
			samples[i] += im
			var next_re: float = (re * turn_cos - im * turn_sin) * shrink
			im = (re * turn_sin + im * turn_cos) * shrink
			re = next_re
	var peak: float = 0.0001
	for s: float in samples:
		peak = maxf(peak, absf(s))
	var attack: int = int(0.006 * MIX_RATE)
	var fade: int = int(0.08 * MIX_RATE)  # no click at the end
	var data := PackedByteArray()
	data.resize(count * 2)
	for i: int in count:
		var envelope: float = minf(float(i) / attack, 1.0) * clampf(float(count - i) / fade, 0.0, 1.0)
		data.encode_s16(i * 2, int(clampf(samples[i] / peak * PEAK * envelope, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	_voices[kind] = stream
	return stream
