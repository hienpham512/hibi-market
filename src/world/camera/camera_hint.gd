class_name CameraHint
extends Node
## A short camera hint (a Legendary arrival, docs/rarity.md): the market camera eases over to frame a point, holds a
## moment and eases back to where the player had it. Any click or key skips it at once (back to the player's view).
## The player's camera inputs are off while it plays and come back after. Freed early, it still puts the camera back.

## It ended: the camera is going back to the player's view (skipped: cut short by a click or key).
signal ended(skipped: bool)

## Seconds it holds the framed point (the camera eases there and back on its own, MarketCamera.limits.ease_seconds).
@export var hold_seconds: float = 2.4
## How close it frames the point (0 closest .. 1 farthest; never further out than the player was).
@export var zoom: float = 0.12

var camera: MarketCamera
## The point it frames (world).
var focus: Vector3 = Vector3.ZERO
var playing: bool = false

var _time: float = 0.0
var _saved_position: Vector3
var _saved_zoom: float
var _saved_input: bool


## Starts a hint under `parent`; null without a camera.
## Off while a scripted capture holds the camera (its pictures stay framed).
static var allowed: bool = true


static func start(on_camera: MarketCamera, at: Vector3, parent: Node) -> CameraHint:
	if on_camera == null or not allowed:
		return null
	var hint := CameraHint.new()
	hint.name = "CameraHint"
	hint.camera = on_camera
	hint.focus = at
	parent.add_child(hint)
	return hint


func _ready() -> void:
	if camera == null:
		queue_free()
		return
	playing = true
	_saved_position = camera.target_position
	_saved_zoom = camera.target_zoom
	_saved_input = camera.input_enabled
	camera.input_enabled = false
	var bounds: Rect2 = camera.limits.bounds
	camera.target_position = Vector3(clampf(focus.x, bounds.position.x, bounds.end.x), _saved_position.y,
		clampf(focus.z, bounds.position.y, bounds.end.y))
	camera.target_zoom = minf(_saved_zoom, zoom)


func _process(delta: float) -> void:
	_time += delta
	if playing and _time >= hold_seconds:
		finish(false)


func _input(event: InputEvent) -> void:
	if not playing:
		return
	if (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo) \
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
		get_viewport().set_input_as_handled()  # the skipping click does nothing else
		finish(true)


## Ends it now: the camera eases back to the player's view.
func finish(skipped: bool) -> void:
	if not playing:
		return
	_restore()
	ended.emit(skipped)
	queue_free()


func _exit_tree() -> void:
	_restore()


func _restore() -> void:
	if not playing:
		return
	playing = false
	if is_instance_valid(camera):
		camera.target_position = _saved_position
		camera.target_zoom = _saved_zoom
		camera.input_enabled = _saved_input
