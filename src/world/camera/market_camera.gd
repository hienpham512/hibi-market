class_name MarketCamera
extends Node3D
## The Hay Day-style camera (docs/gdd.md "Camera", docs/tech-architecture.md
## "Camera"): this node is the pivot on the ground; the Camera3D child sits at
## a distance along the view direction. Zoom changes the distance (and tilts a
## little closer to level when near, never level with the ground), turning
## moves between the 4 corners in smooth 90° steps, panning moves the pivot,
## kept inside the map. Every move is eased. Limits come from data
## (data/camera/market_camera.tres). Free rotation (decoration and photo
## modes) and saved views arrive with those modes (Milestones 2-3).
##
## Inputs: mouse wheel zoom; Q/E or right-drag sideways to turn; right-drag up and down or Page Up / Page Down to
## tilt the view (the owner, 7 Dec: "how do I move the camera up and down?"); left- or middle-drag, WASD or the
## arrow keys to pan. (Equivalent to a spring arm with no collisions: a
## top-down view never needs them.)

signal turned(corner: int)

## Corner 0 looks from +X +Z toward the origin; each corner is 90° more.
const DEFAULT_YAW: float = PI / 4.0
const LIMITS_PATH: String = "res://data/camera/market_camera.tres"
## Right-drag distance (pixels) that counts as one turn.
const DRAG_TURN_PIXELS: float = 80.0
const ACTIONS: Dictionary[StringName, Array] = {
	&"camera_left": [KEY_A, KEY_LEFT], &"camera_right": [KEY_D, KEY_RIGHT],
	&"camera_forward": [KEY_W, KEY_UP], &"camera_back": [KEY_S, KEY_DOWN],
	&"camera_turn_left": [KEY_Q], &"camera_turn_right": [KEY_E],
}

@export var limits: CameraLimits
## Whether the player's inputs move it (off for captures and tests).
@export var input_enabled: bool = true

var camera: Camera3D
## The land's height at (x, z) for a place with terrain (the camera keeps above it); not set: flat ground.
var ground_height: Callable
const GROUND_CLEARANCE: float = 3.0
## Where things are heading (the eased values follow).
var target_position: Vector3 = Vector3.ZERO
var target_zoom: float = 0.4  # 0 = closest, 1 = farthest
## The player's own tilt on top of the zoom's (degrees: + looks more from above, - lower and closer to level).
var pitch_offset: float = 0.0
const PITCH_MIN: float = 8.0
const PITCH_MAX: float = 78.0
const DRAG_TILT_SPEED: float = 0.18     # degrees per pixel while right-dragging up and down
const KEY_TILT_SPEED: float = 40.0      # degrees per second while Page Up / Page Down is held
var corner: int = 0
## Free turning on top of the corner (the owner, 7 Dec: "the player can turn the camera 360 degrees"): right-drag
## turns smoothly, holding Q / E keeps turning.
var yaw_offset: float = 0.0
const DRAG_TURN_SPEED: float = 0.006   # radians per pixel of right-drag
const KEY_TURN_SPEED: float = 1.6      # radians per second while Q / E is held

var _zoom: float = 0.4
var _yaw: float = DEFAULT_YAW
var _drag_turn: float = 0.0
var _panning: bool = false


func _ready() -> void:
	if limits == null:
		limits = load(LIMITS_PATH) as CameraLimits if ResourceLoader.exists(LIMITS_PATH) else CameraLimits.new()
	camera = get_node_or_null(^"Camera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)
	camera.fov = limits.fov
	camera.current = true
	ensure_actions()
	target_position = _clamp_to_bounds(position)
	snap()


## Registers the camera's input actions if the project has none yet.
static func ensure_actions() -> void:
	if not InputMap.has_action(&"hibi_map"):
		Controls.apply()  # (D615: every action with the player's own keys)
	for action: StringName in ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in ACTIONS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


func _process(delta: float) -> void:
	if input_enabled and not ModalGate.blocking(get_viewport()) and not Controls.typing():  # (polish-01 item 34: no panning under a pop-up; D768: nor while typing)
		var move := Vector2(Input.get_axis(&"camera_left", &"camera_right"), Input.get_axis(&"camera_forward", &"camera_back"))
		if move != Vector2.ZERO:
			pan_by(move.normalized() * limits.pan_speed * lerpf(0.45, 1.0, _zoom) * delta)
		yaw_offset += Input.get_axis(&"camera_turn_left", &"camera_turn_right") * KEY_TURN_SPEED * delta
		var tilt: float = (1.0 if Input.is_physical_key_pressed(KEY_PAGEUP) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_PAGEDOWN) else 0.0)
		if tilt != 0.0:
			_tilt(tilt * KEY_TILT_SPEED * delta)
	var ease_t: float = 1.0 - exp(-delta / maxf(limits.ease_seconds, 0.001))
	position = position.lerp(target_position, ease_t)
	_zoom = lerpf(_zoom, target_zoom, ease_t)
	var turn_t: float = 1.0 - exp(-delta * 4.0 / maxf(limits.turn_seconds, 0.001))
	_yaw = lerp_angle(_yaw, target_yaw(), turn_t)
	_place_camera()


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	var release := event as InputEventMouseButton
	if release != null and not release.pressed:  # (a drag always ends, wherever the button comes up)
		_panning = false
	if ModalGate.blocking(get_viewport()):  # (polish-01 item 34: a pop-up takes the input; the map gets none)
		_panning = false
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(-1)
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1)
		elif button.button_index == MOUSE_BUTTON_MIDDLE or button.button_index == MOUSE_BUTTON_LEFT:
			_panning = button.pressed  # (the owner, 7 Dec: drag with the mouse to move the camera)
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			_drag_turn = 0.0
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _panning:
			pan_by(-motion.relative * _metres_per_pixel())
		elif motion.button_mask & MOUSE_BUTTON_MASK_RIGHT:  # (sideways turns, up and down tilts)
			yaw_offset += motion.relative.x * DRAG_TURN_SPEED
			_tilt(motion.relative.y * DRAG_TILT_SPEED)
	elif event is InputEventPanGesture:
		# D873 (the owner: "on a laptop I can't zoom in and out"): two fingers up and down zoom, like a mouse's wheel;
		# sideways they move the camera (dragging with a finger still moves it any way)
		var g := event as InputEventPanGesture
		if absf(g.delta.y) >= absf(g.delta.x):
			zoom_by(g.delta.y * 0.35)
		else:
			pan_by(Vector2(g.delta.x, 0.0) * _metres_per_pixel() * 12.0)
	elif event is InputEventMagnifyGesture:  # (pinch to zoom; D873: stronger)
		zoom_by((1.0 - (event as InputEventMagnifyGesture).factor) * 14.0)
	# (Q / E turn while held: see _process)


## Drag the ground: metres per screen pixel at this distance.
func _metres_per_pixel() -> float:
	return distance() * tan(deg_to_rad(limits.fov) / 2.0) * 2.0 / maxf(get_viewport().get_visible_rect().size.y, 1.0)


## Zooms by wheel notches (+ out, - in).
func zoom_by(steps: float) -> void:
	target_zoom = clampf(target_zoom + steps * limits.zoom_step, 0.0, 1.0)


## Turns to the next corner (+1 one way, -1 the other), from the nearest corner to the free angle.
func turn(direction: int) -> void:
	corner = posmod(corner + direction + int(round(yaw_offset / (PI / 2.0))), 4)
	yaw_offset = 0.0
	turned.emit(corner)


## Pans by a screen-relative offset in metres (x right, y down the screen).
func pan_by(offset: Vector2) -> void:
	var right := Vector3(cos(target_yaw()), 0.0, -sin(target_yaw()))
	var down := Vector3(sin(target_yaw()), 0.0, cos(target_yaw()))  # toward the camera
	target_position = _clamp_to_bounds(target_position + right * offset.x + down * offset.y)


## Jumps to the targets at once (no easing): captures, tests, loading a view.
func snap() -> void:
	position = target_position
	_zoom = target_zoom
	_yaw = target_yaw()
	if camera != null:
		_place_camera()


## Looks at `point` from low down in front of it (`front`: the way it faces), close: the photo mode's front views
## (game-flow v4 3.3).
func look_from_front(point: Vector3, front: Vector3) -> void:
	target_position = point
	target_zoom = 0.0
	corner = 0
	yaw_offset = atan2(front.x, front.z) - DEFAULT_YAW
	pitch_offset = PITCH_MIN + 4.0 - limits.pitch_near


func target_yaw() -> float:
	return DEFAULT_YAW + corner * PI / 2.0 + yaw_offset


func yaw() -> float:
	return _yaw


func zoom() -> float:
	return _zoom


func distance() -> float:
	return lerpf(limits.min_distance, limits.max_distance, _zoom)


## Degrees down from level: the zoom's tilt plus the player's own.
func pitch() -> float:
	return clampf(lerpf(limits.pitch_near, limits.pitch_far, _zoom) + pitch_offset, PITCH_MIN, PITCH_MAX)


func _tilt(degrees: float) -> void:
	var base: float = lerpf(limits.pitch_near, limits.pitch_far, _zoom)
	pitch_offset = clampf(pitch_offset + degrees, PITCH_MIN - base, PITCH_MAX - base)


func _place_camera() -> void:
	var p: float = deg_to_rad(pitch())
	var direction := Vector3(sin(_yaw) * cos(p), sin(p), cos(_yaw) * cos(p))
	camera.position = direction * distance()
	if ground_height.is_valid():  # (never inside a hill: lifted over the land between it and the pivot)
		var lift: float = 0.0
		for f: float in [1.0, 0.75, 0.5]:
			var at: Vector3 = global_position + camera.position * f
			lift = maxf(lift, float(ground_height.call(at.x, at.z)) + GROUND_CLEARANCE - at.y)
		camera.position.y += maxf(lift, 0.0)
	camera.look_at(global_position, Vector3.UP)


func _clamp_to_bounds(point: Vector3) -> Vector3:
	var b: Rect2 = limits.bounds
	return Vector3(clampf(point.x, b.position.x, b.end.x), point.y, clampf(point.z, b.position.y, b.end.y))
