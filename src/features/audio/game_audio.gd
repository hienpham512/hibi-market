class_name GameAudio
extends Node
## D231 (the owner: "music like a Japanese market, a music theme, and Japanese character voices"): which music and
## ambient loop play, from the place shown, the game clock's hour and the weather (Audio crossfades; the same track is
## never restarted):
##   market   morning (5–11) market_morning, by day (11–18) market_day, at night market_night
##   farm     by day farm_day, at night (19–5) farm_night
##   ambient  rain in the rain; night insects at night; wind chimes at the market by day
## And who speaks: each character's voice set (data/audio/voice_cast.tres, tools/audio/voice_cast.py) says short
## Japanese lines (assets/audio/voice/<set>/<line>.ogg) from where they stand, not too often.

const CAST_PATH: String = "res://data/audio/voice_cast.tres"
const VOICE_DIR: String = "res://assets/audio/voice/"
const GAP: float = 0.9  # (seconds between any two lines)
const SAME_PERSON: float = 6.0

var places: Places
var _check: float = 0.0
var _music: StringName = &""
var _ambient: StringName = &"__"
var _cast: Dictionary = {}
var _last_any: float = -99.0
var _last_by: Dictionary = {}


func _ready() -> void:
	var res: Resource = load(CAST_PATH) if ResourceLoader.exists(CAST_PATH) else null
	if res != null and res.has_meta(&"voices"):
		_cast = res.get_meta(&"voices")


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0 or places == null:
		return
	_check = 1.0
	var place: StringName = places.current
	var h: float = GameClock.hour()
	# D552 (the owner: "use Rural Morning for the whole game"): one track everywhere, day and night (never restarted)
	var id: StringName = &"rural_morning"
	if id != _music:
		_music = id
		Audio.play_music(id)
	var night: bool = h < 5.0 or h >= 19.0
	var weather: Array = Weather.draw(UtcClock.shared().now())
	var kind: int = int(weather[0])
	var own_bed: bool = _ambience(place, night, kind, bool(weather[1]))  # (D541: the owner's beds first)
	# (D234, the owner: "happier, a crowded market": the market by day is busy: its crowd, with chimes in it)
	# (D516, the owner: "make the woods and the mountain different": leaves in the woods by day, wind on the mountain
	# day and night)
	# (D552: no insect loop at night: the creatures one at a time, _night_creature)
	var amb: StringName = &"rain" if kind == Weather.Kind.RAIN else (&"mountain_wind" if place == &"mountain" else (&"" if night \
		else (&"" if place == &"market" else (&"forest_leaves" if place == &"forest" else &""))))  # (D546: no crowd murmur: the voices are the market's background)
	if not own_bed and amb != _ambient:
		_ambient = amb
		Audio.play_ambient(amb)
	if night:
		_creature_in -= 1.0
		if _creature_in <= 0.0:
			_creature_in = randf_range(CREATURE_GAP.x, CREATURE_GAP.y)
			_night_creature()
	if place == &"market" and not night:
		_call_in -= 1.0
		if _call_in <= 0.0:
			_call_in = randf_range(CHATTER_GAP.x, CHATTER_GAP.y)
			_chatter(h < 11.0)


# --- D541: the ambience beds, one-shots and weather (the owner's files) ---------------------------------------------

## D541 (the owner's sound list: a day and a night bed for each area, short sounds now and then over it, the weather on
## top, the night spirits' giggles): files by name, so adding one needs no code:
##   assets/audio/ambience/<area>/<area>_day_bed.ogg, <area>_night_bed.ogg    (area: farm, market, woods, mountain)
##   assets/audio/ambience/<area>/day_<anything>.ogg, night_<anything>.ogg    the one-shots, any number
##   assets/audio/ambience/weather/rain.ogg, wind.ogg (loops), thunder.ogg (heavy rain, now and then)
##   assets/audio/voice/spirit/giggle.ogg, hum.ogg                            a night spirit at the market, now and then
## An area without its bed keeps the old loops (D231, D516). See assets/audio/ambience/README.md.
const AMBIENCE_DIR: String = "res://assets/audio/ambience/"
const AREA_DIRS: Dictionary = {&"farm": "farm", &"market": "market", &"forest": "woods", &"mountain": "mountain"}
const ONE_SHOT_GAP: Vector2 = Vector2(7.0, 18.0)  # (seconds between two one-shots)
const THUNDER_GAP: Vector2 = Vector2(25.0, 60.0)
const SPIRIT_GAP: Vector2 = Vector2(9.0, 22.0)
const SPIRIT_SOUNDS: Array[String] = ["res://assets/audio/voice/spirit/giggle.ogg", "res://assets/audio/voice/spirit/hum.ogg"]
var _weather_player: AudioStreamPlayer
var _weather_path: String = "__"
var _shot_in: float = 5.0
var _thunder_in: float = 20.0
var _spirit_in: float = 8.0
var _shots_cache: Dictionary = {}  # "area|day" -> Array[String]


## The bed, the weather layer and the one-shots for this place and hour; false when the area has no bed of its own
## (the old loops then play).
func _ambience(place: StringName, night: bool, kind: int, heavy: bool) -> bool:
	var area: String = String(AREA_DIRS.get(place, ""))
	var part: String = "night" if night else "day"
	var bed: String = "%s%s/%s_%s_bed.ogg" % [AMBIENCE_DIR, area, area, part]
	if area.is_empty() or not ResourceLoader.exists(bed):
		_set_weather("")
		return false
	Audio.play_ambient_path(bed)
	_ambient = &"__bed"
	var wet: String = AMBIENCE_DIR + "weather/" + ("rain.ogg" if kind == Weather.Kind.RAIN else ("wind.ogg" if kind == Weather.Kind.SNOW and heavy else ""))
	_set_weather(wet if not wet.ends_with("/") and ResourceLoader.exists(wet) else "")
	_shot_in -= 1.0
	if _shot_in <= 0.0:
		_shot_in = randf_range(ONE_SHOT_GAP.x, ONE_SHOT_GAP.y)
		var shots: Array = _one_shots(area, part)
		if not shots.is_empty():
			_play_flat(String(shots[randi() % shots.size()]), randf_range(-12.0, -5.0))
	if kind == Weather.Kind.RAIN and heavy:
		_thunder_in -= 1.0
		if _thunder_in <= 0.0:
			_thunder_in = randf_range(THUNDER_GAP.x, THUNDER_GAP.y)
			_play_flat(AMBIENCE_DIR + "weather/thunder.ogg", -8.0)
	if place == &"market" and night:
		_spirit_in -= 1.0
		if _spirit_in <= 0.0:
			_spirit_in = randf_range(SPIRIT_GAP.x, SPIRIT_GAP.y)
			_spirit_sound()
	return true


## The area's one-shots for day or night: every <part>_*.ogg in its folder (listed once).
func _one_shots(area: String, part: String) -> Array:
	var key: String = area + "|" + part
	if not _shots_cache.has(key):
		var found: Array = []
		var dir: String = AMBIENCE_DIR + area + "/"
		for f: String in ResourceLoader.list_directory(dir):  # (empty when the folder isn't there; works in exports)
			if f.begins_with(part + "_") and f.ends_with(".ogg") and not f.ends_with("_bed.ogg"):
				found.append(dir + f)
		_shots_cache[key] = found
	return _shots_cache[key]


## The weather loop over the bed ("" none), faded in and out.
func _set_weather(path: String) -> void:
	if path == _weather_path:
		return
	_weather_path = path
	if _weather_player == null:
		_weather_player = AudioStreamPlayer.new()
		_weather_player.bus = &"Ambient" if AudioServer.get_bus_index(&"Ambient") >= 0 else &"Master"
		add_child(_weather_player)
	var p: AudioStreamPlayer = _weather_player
	if path.is_empty():
		if p.playing:
			p.create_tween().tween_property(p, ^"volume_db", -40.0, 1.5).finished.connect(p.stop)
		return
	var stream := load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	p.stream = stream
	p.volume_db = -40.0
	p.play()
	p.create_tween().tween_property(p, ^"volume_db", -4.0, 2.0)


## A one-shot over the bed (not placed in the world), a little varied each time.
func _play_flat(path: String, db: float) -> void:
	if not ResourceLoader.exists(path) or not Audio.output_enabled:
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.bus = &"Ambient" if AudioServer.get_bus_index(&"Ambient") >= 0 else &"Master"
	p.volume_db = db
	p.pitch_scale = randf_range(0.94, 1.06)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## A giggle or a hum from one of the night's spirits at the market, from where they stand.
func _spirit_sound() -> void:
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.visitors == null:
		return
	var spirits: Array = []
	for c: Variant in market.visitors.walking:
		var v: Dictionary = market.visitors.walking[c]
		if is_instance_valid(c) and (c as Node3D).visible and v.has("profile") and (v.profile as CustomerProfile).night:
			spirits.append(c)
	var sounds: Array = SPIRIT_SOUNDS.filter(func(s: String) -> bool: return ResourceLoader.exists(s))
	if spirits.is_empty() or sounds.is_empty():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(String(sounds[randi() % sounds.size()]))
	p.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	p.unit_size = 10.0
	p.max_distance = 60.0
	p.pitch_scale = randf_range(0.92, 1.12)
	p.position = Vector3(0, 1.2, 0)
	(spirits[randi() % spirits.size()] as Node3D).add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## D234: now and then a seller or a shopkeeper calls out いらっしゃいませ from their stall.
## D544 (the owner: "the background in the day: these lines, in Japanese, clearly, sometimes, randomly one, not
## mixed"): every few seconds one person says one fitting line: a seller or a shopkeeper, or a customer passing by;
## おはようございます before 11. Never two at once (say()).
var _call_in: float = 4.0
const CHATTER_GAP: Vector2 = Vector2(4.0, 9.0)
const SELLER_LINES: Array[String] = ["welcome", "welcome", "dozo", "thanks", "come_again", "itterasshai"]
const CUSTOMER_LINES: Array[String] = ["hello", "buy", "yum", "kawaii", "thanks_casual", "bye"]
var _speaking: AudioStreamPlayer3D


## D548 (the owner: "only the young girl and boy, the little girl and boy, the grandmother"): the background voices.
## D552 (the owner: "the market keeps only the young girl's voice, randomly saying things in Japanese").
const BACKGROUND_VOICES: Array[String] = ["young_girl"]


## D552 (the owner: "at night random crickets, frogs…, not continuous"): one creature now and then, quiet between.
const NIGHT_DIR: String = "res://assets/audio/sfx/night/"
const CREATURE_GAP: Vector2 = Vector2(3.0, 10.0)
var _creature_in: float = 2.0
var _creatures: Array = []


func _night_creature() -> void:
	if _creatures.is_empty():
		for f: String in ResourceLoader.list_directory(NIGHT_DIR):
			if f.ends_with(".wav") or f.ends_with(".ogg"):
				_creatures.append(NIGHT_DIR + f)
	if not _creatures.is_empty():
		_play_flat(String(_creatures[randi() % _creatures.size()]), randf_range(-12.0, -5.0))


## D558 (the owner: "I put voices in voice/ref: use them randomly"): the owner's clips, made the market's lines
## (assets/audio/voice/market/*.ogg); the generated young girl's lines only while there are none.
const MARKET_VOICE_DIR: String = "res://assets/audio/voice/market/"
var _market_clips: Array = []


func _chatter(morning: bool) -> void:
	if _market_clips.is_empty():
		for f: String in ResourceLoader.list_directory(MARKET_VOICE_DIR):
			if f.ends_with(".ogg"):
				_market_clips.append(MARKET_VOICE_DIR + f)
	if not _market_clips.is_empty():
		_background_clip(String(_market_clips[randi() % _market_clips.size()]))
		return
	var lines: Array[String] = (SELLER_LINES if randf() < 0.5 else CUSTOMER_LINES).duplicate()
	if morning:
		lines.append("morning")
	_background_line(lines[randi() % lines.size()])


## D548: a line from one of the background voices, heard over the market (not from anyone in it), never over another.
func _background_line(line: String) -> void:
	if _speaking_bg != null and is_instance_valid(_speaking_bg) and _speaking_bg.playing:
		return
	if _speaking != null and is_instance_valid(_speaking) and _speaking.playing:
		return
	_background_clip(VOICE_DIR + BACKGROUND_VOICES[randi() % BACKGROUND_VOICES.size()] + "/" + line + ".ogg")


## D558: one clip over the market, never over another voice.
func _background_clip(path: String) -> void:
	if _speaking_bg != null and is_instance_valid(_speaking_bg) and _speaking_bg.playing:
		return
	if _speaking != null and is_instance_valid(_speaking) and _speaking.playing:
		return
	if not ResourceLoader.exists(path) or not Audio.output_enabled:
		return
	if _speaking_bg == null:
		_speaking_bg = AudioStreamPlayer.new()
		_speaking_bg.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
		add_child(_speaking_bg)
	_speaking_bg.stream = load(path)
	_speaking_bg.volume_db = randf_range(-7.0, -3.0)  # (a little near or far; D550: the owner "too low")
	_speaking_bg.play()


var _speaking_bg: AudioStreamPlayer


func _chatter_by_people(morning: bool) -> void:  # (D544's: the lines from the people in the market; kept for later)
	if randf() < 0.5:
		var lines: Array[String] = SELLER_LINES.duplicate()
		if morning:
			lines.append("morning")
		_stall_call(lines[randi() % lines.size()])
		return
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.visitors == null:
		return
	var people: Array = []
	for c: Variant in market.visitors.walking:
		var v: Dictionary = market.visitors.walking[c]
		if is_instance_valid(c) and (c as Node3D).visible and v.has("profile"):
			people.append(c)
	if people.is_empty():
		_stall_call(SELLER_LINES[randi() % SELLER_LINES.size()])
		return
	var who: Node3D = people[randi() % people.size()]
	var line: String = CUSTOMER_LINES[randi() % CUSTOMER_LINES.size()]
	if morning and line == "hello":
		line = "morning"
	say(who, ((market.visitors.walking[who] as Dictionary).profile as CustomerProfile).character.id, line)


func _stall_call(line: String = "welcome") -> void:
	var callers: Array = []
	if places.play != null:
		for who: Variant in places.play._seller_nodes:
			var c := places.play._seller_nodes[who] as Node3D
			if c != null and is_instance_valid(c) and c.visible:
				callers.append([c, StringName(String(who))])
	var market := places.places.get(&"market") as MarketBase
	if market != null and market.world != null:
		for k: Variant in market.world._keepers.values():
			var n := k as Node3D
			if n != null and is_instance_valid(n) and n.visible:
				callers.append([n, StringName(String(n.get_meta(&"keeper", "")))])
	if callers.is_empty():
		return
	var pick: Array = callers[randi() % callers.size()]
	say(pick[0], pick[1], line)


## The voice set a character speaks with ("" none).
func voice_of(character_id: StringName) -> String:
	return String(_cast.get(String(character_id), ""))


## `who` says `line` (hello, welcome, buy, thanks, yum, order, yay, bye; D544: morning, thanks_casual, come_again,
## itterasshai, dozo, kawaii) from where it stands, if nobody spoke just now and nobody is speaking (never mixed).
func say(who: Node3D, character_id: StringName, line: String) -> void:
	if who == null or not is_instance_valid(who) or not who.is_inside_tree():
		return
	var market: Node = places.places.get(&"market") if places != null else null
	if market != null and market.is_ancestor_of(who):
		return  # (D552: in the market only the young girl's background voice speaks)
	var now: float = Time.get_ticks_msec() / 1000.0
	if (_speaking != null and is_instance_valid(_speaking) and _speaking.playing) \
			or (_speaking_bg != null and is_instance_valid(_speaking_bg) and _speaking_bg.playing):
		return  # (D544: one voice at a time; D548: the background's too)
	if now - _last_any < GAP or now - float(_last_by.get(character_id, -99.0)) < SAME_PERSON:
		return
	var voice: String = voice_of(character_id)
	var path: String = VOICE_DIR + voice + "/" + line + ".ogg"
	if voice.is_empty() or not ResourceLoader.exists(path):
		return
	_last_any = now
	_last_by[character_id] = now
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	p.unit_size = 12.0
	p.max_distance = 70.0
	p.position = Vector3(0, 1.4, 0)
	who.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	_speaking = p
