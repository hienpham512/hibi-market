class_name TestCamera
extends Node3D
## A free camera for test scenes (the owner, 7 Dec: "I can zoom in and out, change the camera angle"): zoom from
## a face up close to the whole map, turn all the way round, tilt from nearly level to straight down, pan. Not the
## game's camera (MarketCamera keeps the art bible's corners and limited tilt); this one is for looking at things.
## This node is the pivot on the ground; its Camera3D orbits it.
##
## Mouse: wheel = zoom, right-drag = turn and tilt, middle-drag = pan.
## Trackpad: pinch or two-finger scroll = zoom, Option + drag = turn and tilt, Shift + drag = pan.
## Keys: W A S D / arrows = pan, Q / E = turn, R / F = tilt, Z / X (or + / -) = zoom, Home = back to the start.

const MIN_DISTANCE: float = 1.0
const MAX_DISTANCE: float = 40.0
const MIN_PITCH: float = 4.0
const MAX_PITCH: float = 88.0
const FOV: float = 26.0
const TURN_SPEED: float = 1.6       # radians per second (keys)
const TILT_SPEED: float = 50.0      # degrees per second (keys)
const DRAG_TURN: float = 0.006      # radians per pixel
const DRAG_TILT: float = 0.25       # degrees per pixel
const ZOOM_STEP: float = 1.12       # per wheel notch
const PAN_SPEED: float = 0.9        # screen heights per second (keys), scaled by the distance
const EASE: float = 12.0

var camera: Camera3D
var target_position: Vector3 = Vector3.ZERO
var target_distance: float = 8.0
var target_yaw: float = PI / 4.0
var target_pitch: float = 30.0

var _distance: float = 8.0
var _yaw: float = PI / 4.0
var _pitch: float = 30.0
var _start: Array = []
var _panning: bool = false


func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = FOV
	camera.far = 400.0
	add_child(camera)
	camera.current = true
	_start = [target_position, target_distance, target_yaw, target_pitch]
	snap()


## Sets where it looks from (and remembers it for Home).
func set_view(at: Vector3, distance: float, yaw: float, pitch: float) -> void:
	target_position = at
	target_distance = distance
	target_yaw = yaw
	target_pitch = pitch
	_start = [at, distance, yaw, pitch]
	snap()


func snap() -> void:
	position = target_position
	_distance = target_distance
	_yaw = target_yaw
	_pitch = target_pitch
	if camera != null:
		_place()


func yaw() -> float:
	return _yaw


func _process(delta: float) -> void:
	var pan := Vector2(Input.get_axis(&"ui_left", &"ui_right"), Input.get_axis(&"ui_up", &"ui_down"))
	pan += Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if pan != Vector2.ZERO:
		_pan(pan.limit_length(1.0) * PAN_SPEED * _distance * 0.5 * delta)
	if Input.is_physical_key_pressed(KEY_Q):
		target_yaw -= TURN_SPEED * delta
	if Input.is_physical_key_pressed(KEY_E):
		target_yaw += TURN_SPEED * delta
	if Input.is_physical_key_pressed(KEY_R):
		target_pitch = clampf(target_pitch + TILT_SPEED * delta, MIN_PITCH, MAX_PITCH)
	if Input.is_physical_key_pressed(KEY_F):
		target_pitch = clampf(target_pitch - TILT_SPEED * delta, MIN_PITCH, MAX_PITCH)
	if Input.is_physical_key_pressed(KEY_Z) or Input.is_physical_key_pressed(KEY_EQUAL) or Input.is_physical_key_pressed(KEY_KP_ADD):
		_zoom(pow(ZOOM_STEP, -6.0 * delta))
	if Input.is_physical_key_pressed(KEY_X) or Input.is_physical_key_pressed(KEY_MINUS) or Input.is_physical_key_pressed(KEY_KP_SUBTRACT):
		_zoom(pow(ZOOM_STEP, 6.0 * delta))
	var t: float = 1.0 - exp(-EASE * delta)
	position = position.lerp(target_position, t)
	_distance = lerpf(_distance, target_distance, t)
	_yaw = lerpf(_yaw, target_yaw, t)
	_pitch = lerpf(_pitch, target_pitch, t)
	_place()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(1.0 / ZOOM_STEP)
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(ZOOM_STEP)
		elif b.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = b.pressed
	elif event is InputEventMagnifyGesture:  # trackpad pinch
		_zoom(1.0 / maxf((event as InputEventMagnifyGesture).factor, 0.01))
	elif event is InputEventPanGesture:  # trackpad two-finger scroll
		_zoom(pow(ZOOM_STEP, (event as InputEventPanGesture).delta.y * 0.6))
	elif event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		var left: bool = (m.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if _panning or (left and m.shift_pressed):
			var metres: float = _distance * tan(deg_to_rad(FOV) / 2.0) * 2.0 / maxf(get_viewport().get_visible_rect().size.y, 1.0)
			_pan(-m.relative * metres)
		elif (m.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0 or (left and m.alt_pressed):
			target_yaw -= m.relative.x * DRAG_TURN
			target_pitch = clampf(target_pitch + m.relative.y * DRAG_TILT, MIN_PITCH, MAX_PITCH)
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).physical_keycode == KEY_HOME:
		target_position = _start[0]
		target_distance = _start[1]
		target_yaw = _start[2]
		target_pitch = _start[3]


func _zoom(factor: float) -> void:
	target_distance = clampf(target_distance * factor, MIN_DISTANCE, MAX_DISTANCE)


## Pans by a screen-relative offset in metres (x right, y down the screen).
func _pan(offset: Vector2) -> void:
	var right := Vector3(cos(target_yaw), 0.0, -sin(target_yaw))
	var down := Vector3(sin(target_yaw), 0.0, cos(target_yaw))
	target_position += right * offset.x + down * offset.y


func _place() -> void:
	var p: float = deg_to_rad(_pitch)
	camera.position = Vector3(sin(_yaw) * cos(p), sin(p), cos(_yaw) * cos(p)) * _distance
	# look a little above the ground when close, so a character's face is in the middle
	var aim := Vector3(0, lerpf(0.55, 0.0, clampf((_distance - MIN_DISTANCE) / 6.0, 0.0, 1.0)), 0)
	camera.look_at(global_position + aim, Vector3.UP)
