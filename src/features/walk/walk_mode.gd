class_name WalkMode
extends Node
## D578 (the owner: "the player can become a character in third person and walk on the map"; chosen: a new fixed hero,
## a Walk button to switch, walking and exploring first, WASD and the mouse). Changes the GDD's "no walking avatar".
## The hero stands where the camera looks; a camera follows behind; WASD walks (relative to the view), Shift runs, the
## right mouse button turns the view, the wheel zooms; V or Esc goes back to the usual view. The hero walks on the ground,
## bridges and piers, never into deep water or through a building. Switching places or opening build mode ends it.
## The hero's look: data/player/hero.tres (a stand-in until the hero's own model is made).

const HERO: String = "res://data/player/hero.tres"
const WALK_SPEED: float = 2.4  # (metres a second, at the world's scale)
const RUN_SPEED: float = 4.6
const TURN_RADIANS_PER_PIXEL: float = 0.006
const DIST_MIN: float = 2.5
const DIST_MAX: float = 10.0
const PITCH_MIN: float = 0.08
const PITCH_MAX: float = 1.1
const DEEP: float = 0.25  # (deeper than this under the water's top: no wading)

var play: GamePlay
var active: bool = false
var hero: MarketCharacter
var cam: Camera3D
var place: PlaceBase
var yaw: float = 0.0
var pitch: float = 0.35
var dist: float = 5.0
var _blockers: Array[Rect2] = []


func toggle() -> void:
	if active:
		stop()
	else:
		start()


func start() -> void:
	place = play.place()
	if place == null or place.camera == null or place.terrain == null:
		return
	if play.build.active or (play.builder != null and play.builder.active):
		play.hud.toast(tr("Finish building first"))
		return
	var data := load(HERO) as CastCharacterData
	if data == null or data.model == null:
		return
	hero = MarketCharacter.new()
	hero.name = "Hero"
	hero.model_scene = data.model
	hero.lighting = place.lighting
	hero.shadow_size = 0.42 * data.height_m
	hero.pause_seconds = 0.0
	var at: Vector3 = place.camera.target_position
	at.y = place.walk_height(at.x, at.z)
	hero.position = at
	place.add_child(hero)
	cam = Camera3D.new()
	cam.name = "WalkCamera"
	cam.fov = 55.0
	cam.far = 600.0
	place.add_child(cam)
	cam.make_current()
	place.camera.input_enabled = false
	yaw = 0.0
	_gather_blockers()
	active = true
	play.hud.hint(tr("Walking: WASD to walk · Shift to run · right mouse turns the view · wheel zooms · V or Esc to stop"))
	_place_camera()


func stop() -> void:
	if not active:
		return
	active = false
	if place != null and is_instance_valid(place) and place.camera != null:
		if hero != null and is_instance_valid(hero):
			place.camera.target_position = Vector3(hero.position.x, 0, hero.position.z)  # (the view comes back over them)
		place.camera.input_enabled = true
		for c: Node in place.camera.find_children("*", "Camera3D", true, false):
			(c as Camera3D).make_current()
			break
	if hero != null and is_instance_valid(hero):
		hero.queue_free()
	if cam != null and is_instance_valid(cam):
		cam.queue_free()
	hero = null
	cam = null
	play.hud.hint("")


## Buildings the hero walks round: the farm's and the market's buildings and its standing pieces (not paths, decks or
## bridges), by what stands on the ground (Footprint.object_rect), a little smaller.
func _gather_blockers() -> void:
	_blockers.clear()
	for node: Variant in place.building_nodes.values():
		if node is Node3D and is_instance_valid(node):
			_add_blocker(node as Node3D)
	var market := place as MarketBase
	if market != null and market.world != null:
		for uid: Variant in market.world.nodes:
			var n: Node3D = market.world.nodes[uid] as Node3D
			var gp: Dictionary = market.world.grid.pieces.get(String(uid), {})
			if n == null or gp.is_empty():
				continue
			var d: BuildPieceData = gp.data
			if d.walkable or d.ground or d.bridge or d.category in [BuildPieceData.Category.DECORATION, BuildPieceData.Category.WATER_EDGE, BuildPieceData.Category.BOAT]:
				continue
			_add_blocker(n)


func _add_blocker(n: Node3D) -> void:
	var r: Rect2 = Footprint.object_rect(n).grow(-0.25)
	if r.has_area():
		_blockers.append(r)


func _can_stand(p: Vector3) -> bool:
	if place.walk_height(p.x, p.z) < LookDev.WATER_LEVEL - DEEP:
		return false  # (deep water, no deck over it)
	var at := Vector2(p.x, p.z)
	for r: Rect2 in _blockers:
		if r.has_point(at):
			return false
	return true


func _process(delta: float) -> void:
	if not active:
		return
	if play.place() != place or hero == null or not is_instance_valid(hero) or play.build.active \
			or (play.builder != null and play.builder.active):
		stop()
		return
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))  # (away from the camera)
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var want := Vector3.ZERO
	if not _typing():
		want += fwd * (float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)))
		want += right * (float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)))
	var moving: bool = want.length() > 0.01
	if moving:
		var speed: float = RUN_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
		var step: Vector3 = want.normalized() * speed * delta
		var next: Vector3 = hero.position + step
		if _can_stand(next):
			hero.position = next
		elif _can_stand(hero.position + Vector3(step.x, 0, 0)):  # (slides along a wall)
			hero.position += Vector3(step.x, 0, 0)
		elif _can_stand(hero.position + Vector3(0, 0, step.z)):
			hero.position += Vector3(0, 0, step.z)
		hero.rotation.y = lerp_angle(hero.rotation.y, atan2(want.x, want.z), 1.0 - exp(-12.0 * delta))  # (the model's front is +Z)
		hero.pace = 1.9 if Input.is_key_pressed(KEY_SHIFT) else 1.0
	hero.walk_in_place = moving
	hero.position.y = place.walk_height(hero.position.x, hero.position.z)
	_place_camera()


func _place_camera() -> void:
	if cam == null or hero == null:
		return
	var target: Vector3 = hero.position + Vector3(0, 1.2, 0)
	var back := Vector3(sin(yaw), 0.0, cos(yaw)) * cos(pitch) + Vector3.UP * sin(pitch)
	var at: Vector3 = target + back * dist
	var ground: float = place.walk_height(at.x, at.z) + 0.4
	at.y = maxf(at.y, ground)  # (never under the ground on a slope)
	cam.global_position = at
	cam.look_at(target, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_V and not _typing() and play.place() != null \
			and not play.build.active and not (play.builder != null and play.builder.active):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not active:
		return
	if key != null and key.pressed and key.keycode == KEY_ESCAPE:
		stop()
		get_viewport().set_input_as_handled()
		return
	var mm := event as InputEventMouseMotion
	if mm != null and mm.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		yaw -= mm.relative.x * TURN_RADIANS_PER_PIXEL
		pitch = clampf(pitch + mm.relative.y * TURN_RADIANS_PER_PIXEL, PITCH_MIN, PITCH_MAX)
		get_viewport().set_input_as_handled()
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		dist = clampf(dist + (-0.6 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 0.6), DIST_MIN, DIST_MAX)
		get_viewport().set_input_as_handled()


## Typing in a text box (a name): the keys are its, not the walk's.
func _typing() -> bool:
	var f: Control = get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit
