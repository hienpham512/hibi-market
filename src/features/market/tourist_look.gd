class_name TouristLook
extends Node3D
## D1317 (HANDOFF, D1255: "the tourists' own look"): while the liner is in port, the extra share of the day's crowd
## it brings are tourists, and they look it: an old rangefinder camera in the left hand (held before the chest, the
## lens ahead), and now and then, standing still, a photo: a quick white flash from the lens. The right hand stays free
## for what they buy. A child of the character; characters without hands carry nothing (no tourist look).

const CAMERA: String = "res://assets/models/world/tourist_camera_a.glb"
const CAMERA_SIZE: float = 1.8  # (the model is a real camera's size: a chibi hand holds it a little big)
const PHOTO_EVERY: Vector2 = Vector2(5.0, 11.0)  # (seconds between photos while standing still)
const FLASH_SECONDS: float = 0.12

var character: MarketCharacter
var _camera: Node3D
var _flash: OmniLight3D
var _next: float = 0.0
var _flash_left: float = 0.0
var _rng := RandomNumberGenerator.new()


## The share of the day's customers who are the liner's tourists now (0 when it is not in port).
static func share(game: GameState) -> float:
	if game == null:
		return 0.0
	var crowd: float = SeaTrade.tourist_crowd(game)
	return 0.0 if crowd <= 1.0 else (crowd - 1.0) / crowd


## Whether a new customer arriving now is a tourist (day customers only, while the liner is in port).
static func picks(game: GameState, night: bool, roll: float) -> bool:
	return not night and roll < share(game)


## D1318: whether `item` is a souvenir (a gift pack tourists look for).
static func is_souvenir(game: GameState, item: String) -> bool:
	var it: ItemData = game.items.get(StringName(item)) as ItemData if game != null else null
	return it != null and it.souvenir


## D1318: what a tourist picks at a counter: the souvenirs first, the rest as they were.
static func souvenirs_first(game: GameState, picks: Array) -> Array:
	var gifts: Array = picks.filter(func(k: Variant) -> bool: return is_souvenir(game, String(k)))
	var rest: Array = picks.filter(func(k: Variant) -> bool: return not is_souvenir(game, String(k)))
	return gifts + rest


## D1318: whether a shop's shelf has a souvenir on it now.
static func shelf_has_souvenir(game: GameState, store: String) -> bool:
	var shelf: Dictionary = game.stock.get(store, {}) if game != null else {}
	for k: Variant in shelf:
		if int(shelf[k]) > 0 and is_souvenir(game, String(k)):
			return true
	return false


## Dresses `c` as a tourist; null when it has no hands to hold the camera.
static func dress(c: MarketCharacter) -> TouristLook:
	var scene := load(CAMERA) as PackedScene
	if scene == null or c == null:
		return null
	var look := TouristLook.new()
	look.name = "TouristLook"
	look.character = c
	c.add_child(look)
	var cam: Node3D = scene.instantiate() as Node3D
	look.add_child(cam)
	ToonMaterials.apply(cam)
	look._camera = cam
	c.set_meta(&"tourist", true)
	c.hold_item(look, cam, CAMERA_SIZE, Vector3.ZERO, false, "l")
	return look


func _ready() -> void:
	_rng.randomize()
	_next = _rng.randf_range(PHOTO_EVERY.x, PHOTO_EVERY.y)


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0 and _flash != null:
			_flash.visible = false
	if character == null or not is_instance_valid(character) or _camera == null or not is_instance_valid(_camera):
		return
	if bool(character.get("_moving_now")):
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = _rng.randf_range(PHOTO_EVERY.x, PHOTO_EVERY.y)
	snap()


## A photo: the lens flashes white for a moment.
func snap() -> void:
	if _camera == null or not is_instance_valid(_camera) or not _camera.is_inside_tree():
		return
	if _flash == null or not is_instance_valid(_flash):
		_flash = OmniLight3D.new()
		_flash.light_color = Color(1.0, 0.98, 0.92)
		_flash.light_energy = 2.5
		_flash.omni_range = 1.6
		_flash.position = Vector3(0.0, 0.035, 0.09)  # (just ahead of the lens, in the camera's own space)
		_camera.add_child(_flash)
	_flash.visible = true
	_flash_left = FLASH_SECONDS
