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
	var id: StringName
	if place == &"market":
		id = &"market_morning" if h >= 5.0 and h < 11.0 else (&"market_day" if h >= 11.0 and h < 18.0 else &"market_night")
	else:
		id = &"farm_day" if h >= 5.0 and h < 19.0 else &"farm_night"
	if id != _music:
		_music = id
		Audio.play_music(id)
	var night: bool = h < 5.0 or h >= 19.0
	var kind: int = int(Weather.draw(UtcClock.shared().now())[0])
	# (D234, the owner: "happier, a crowded market": the market by day is busy: its crowd, with chimes in it)
	# (D516, the owner: "make the woods and the mountain different": leaves in the woods by day, wind on the mountain
	# day and night)
	var amb: StringName = &"rain" if kind == Weather.Kind.RAIN else (&"mountain_wind" if place == &"mountain" else (&"night_insects" if night \
		else (&"market_crowd" if place == &"market" else (&"forest_leaves" if place == &"forest" else &""))))
	if amb != _ambient:
		_ambient = amb
		Audio.play_ambient(amb)
	if place == &"market" and not night:
		_call_in -= 1.0
		if _call_in <= 0.0:
			_call_in = randf_range(6.0, 12.0)
			_stall_call()


## D234: now and then a seller or a shopkeeper calls out いらっしゃいませ from their stall.
var _call_in: float = 4.0


func _stall_call() -> void:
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
	say(pick[0], pick[1], "welcome")


## The voice set a character speaks with ("" none).
func voice_of(character_id: StringName) -> String:
	return String(_cast.get(String(character_id), ""))


## `who` says `line` (hello, welcome, buy, thanks, yum, order, yay, bye) from where it stands, if nobody spoke just now.
func say(who: Node3D, character_id: StringName, line: String) -> void:
	if who == null or not is_instance_valid(who) or not who.is_inside_tree():
		return
	var now: float = Time.get_ticks_msec() / 1000.0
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
