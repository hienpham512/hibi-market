class_name EffectWarmup
extends Node
## D237 (the owner: "the game is laggy"): the first spirit of each kind to appear stalled a frame for about 70 ms while
## its effects' shaders compiled (foxfire, frost, the see-through body, a lantern's light…). At start, one spirit of
## each kind of effects is built tiny (2%) at the camera's focus for a few frames, then taken away, so the shaders
## are ready before play. Behind the title, or in the first seconds of a new game.

## One spirit for each set of effects in data/characters (glow; + foxfire, translucent, frost, float, lantern_glow,
## hood_glow).
const SAMPLES: Array[String] = ["y03_tanuki", "y01_kitsune_lady", "y14_zashiki", "y15_yuki", "y18_ittan", "y16_chochin",
	"x06_ferryman"]
const FRAMES: int = 4

var place: PlaceBase
var _built: Array[Node3D] = []
var _frames: int = 0


func _ready() -> void:
	if place == null or place.camera == null:
		queue_free()
		return
	for id: String in SAMPLES:
		var data := load("res://data/characters/%s.tres" % id) as CastCharacterData
		if data == null or data.model == null:
			continue
		var c := MarketCharacter.new()
		c.name = "Warmup_%s" % id
		c.model_scene = data.model
		c.lighting = place.lighting
		c.pause_seconds = 1000.0
		c.position = place.camera.target_position
		c.scale = Vector3.ONE * 0.02
		place.add_child(c)
		c.add_child(SpiritEffects.from_data(data))
		_built.append(c)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames < FRAMES:
		return
	for c: Node3D in _built:
		if is_instance_valid(c):
			c.queue_free()
	_built.clear()
	queue_free()
