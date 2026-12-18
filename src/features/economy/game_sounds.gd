class_name GameSounds
extends Node
## The first playable's sounds, made in code until real recordings exist (docs/music-sound.md): a coin's ding for a
## sale, a soft pop for a harvest, a rising chime for an upgrade, a wooden knock for placing, a little fanfare for a
## goal or an order, a click for a panel. Played on the SFX bus, only after an accepted answer (rule 7).

const RATE: int = 22050
const SFX_DIR: String = "res://assets/audio/sfx/"
## Per-sound volume (dB): a click stays soft, the big moments a little louder.
const VOLUME_DB: Dictionary = {&"click": -10.0, &"knock": -4.0, &"coin": -3.0, &"pop": -3.0, &"legendary": 1.0,
	&"harvest": -7.0, &"make": -7.0, &"throw": -6.0, &"munch": -4.0, &"temple_bell": 0.0}
## D1137: a giant's footsteps, swishes and splats every second or so: soft.
const MOVE_DB: float = -11.0  # (D621, the owner: "harvest and making: lighter, softer")
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	_streams[&"coin"] = _tones([[1568.0, 0.0, 0.18], [2093.0, 0.06, 0.22]], 0.35)
	_streams[&"pop"] = _tones([[660.0, 0.0, 0.08], [990.0, 0.03, 0.1]], 0.4, 6.0)
	_streams[&"chime"] = _tones([[784.0, 0.0, 0.5], [988.0, 0.1, 0.5], [1175.0, 0.2, 0.6], [1568.0, 0.32, 0.8]], 0.3)
	_streams[&"knock"] = _tones([[180.0, 0.0, 0.07], [120.0, 0.0, 0.09]], 0.6, 14.0)
	_streams[&"fanfare"] = _tones([[523.0, 0.0, 0.25], [659.0, 0.12, 0.25], [784.0, 0.24, 0.45], [1047.0, 0.36, 0.6]], 0.3)
	_streams[&"click"] = _tones([[1200.0, 0.0, 0.03]], 0.25, 30.0)
	_streams[&"bell"] = _tones([[880.0, 0.0, 1.0], [1320.0, 0.0, 0.8]], 0.25, 2.0)
	# D235 (the owner: "change the sound effects too"): the Japanese-style effects made by tools/audio/generate_music.py
	# (koban coins, a wooden pon, a koto run, hyoshigi, taiko and festival flute, furin, rin, a gong) replace the tones
	for id: StringName in [&"coin", &"pop", &"chime", &"knock", &"fanfare", &"click", &"bell", &"wind_chime", &"rin", &"legendary",
			&"harvest", &"make"]:
		var path: String = SFX_DIR + String(id) + ".wav"
		if ResourceLoader.exists(path):
			_streams[id] = load(path)
	# D1137: the market events' sounds (tools/audio/generate_music.py events): each file in sfx/events by its name
	for file: String in ResourceLoader.list_directory(SFX_DIR + "events"):
		if file.ends_with(".wav") or file.ends_with(".wav.import"):
			var id2 := StringName(file.trim_suffix(".import").trim_suffix(".wav"))
			if not _streams.has(id2):
				var st: AudioStream = load(SFX_DIR + "events/" + file.trim_suffix(".import")) as AudioStream
				if st != null:
					_streams[id2] = st
	for id: StringName in [&"harvest", &"make"]:  # (D621: before their files are imported, the old pop)
		if not _streams.has(id):
			_streams[id] = _streams[&"pop"]
	for i: int in 6:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
		add_child(p)
		_players.append(p)


func play(id: StringName) -> void:
	if not _streams.has(id) or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[id]
	p.volume_db = float(VOLUME_DB.get(id, MOVE_DB if String(id).ends_with("_move") else -2.0))
	p.play()


## A short sound from a few bell-like tones: [frequency, start s, length s] each, softly decaying.
static func _tones(parts: Array, volume: float, decay: float = 4.0) -> AudioStreamWAV:
	var total: float = 0.0
	for t: Array in parts:
		total = maxf(total, float(t[1]) + float(t[2]))
	var n: int = int(total * RATE) + 64
	var data := PackedByteArray()
	data.resize(n * 2)
	for i: int in n:
		var time: float = float(i) / RATE
		var v: float = 0.0
		for t: Array in parts:
			var local: float = time - float(t[1])
			if local < 0.0 or local > float(t[2]):
				continue
			var env: float = exp(-local * decay) * minf(1.0, local * 400.0)
			v += sin(TAU * float(t[0]) * local) * env + 0.25 * sin(TAU * float(t[0]) * 2.0 * local) * env
		data.encode_s16(i * 2, int(clampf(v * volume, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
