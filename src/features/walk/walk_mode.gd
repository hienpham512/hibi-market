class_name WalkMode
extends Node
## D578 (the owner: "the player can become a character in third person and walk on the map"; chosen: a new fixed hero,
## a Walk button to switch, walking and exploring first, WASD and the mouse). Changes the GDD's "no walking avatar".
## The hero stands where the camera looks; a camera follows behind; WASD walks (relative to the view), Shift runs, the
## right mouse button turns the view, the wheel zooms; V or Esc goes back to the usual view. The hero walks on the ground,
## bridges and piers, never into deep water or through a building. Switching places or opening build mode ends it.
## D579 (the owner: "use a character we have, don't make a new one"): the hero is Hana (the cast standard); her own
## character is hidden while you walk as her, so there is never two of her. E uses what is in front of her (as a click
## there would); the camera comes in front of a wall or a stall between it and her.
## D1015 (the owner: "change the third person in walking mode to first person"): the view is her eyes (EYE_HEIGHT over
## the ground she stands on); right-drag looks round and up and down; the wheel zooms the view (its field of view); her
## own model is on a layer the walk camera doesn't draw (she still walks, stops at walls and water, and E uses what is in
## the middle of the view, in front of her).

const HERO: String = "res://data/characters/c01_hana.tres"
const HERO_ID: StringName = &"c01_hana"
const USE_REACH: float = 1.6  # (metres in front of her that E reaches)
const WALK_SPEED: float = 2.4  # (metres a second, at the world's scale)
const RUN_SPEED: float = 4.6
const TURN_RADIANS_PER_PIXEL: float = 0.006
const DIST_MIN: float = 2.5
const DIST_MAX: float = 10.0
const PITCH_MIN: float = 0.08
const PITCH_MAX: float = 1.1
const EYE_HEIGHT: float = 1.55
const FOV_MIN: float = 40.0
const FOV_MAX: float = 80.0
const LOOK_PITCH: float = 1.25  # (radians up or down)
const HERO_LAYER: int = 1 << 19  # (her meshes: not drawn by the walk camera)
const DEEP: float = 0.12  # (deeper than this under the water's top: no wading; D580: ankle-deep at most)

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
	_gather_blockers()
	var at: Vector3 = _dry_spot_near(place.camera.target_position)  # (D580: never in the water)
	at.y = place.walk_height(at.x, at.z)
	hero.position = at
	place.add_child(hero)
	cam = Camera3D.new()
	cam.name = "WalkCamera"
	cam.fov = 66.0
	cam.near = 0.08
	cam.far = 600.0
	cam.cull_mask = cam.cull_mask & ~HERO_LAYER
	place.add_child(cam)
	cam.make_current()
	place.camera.input_enabled = false
	yaw = 0.0
	pitch = 0.0
	active = true
	var moves: String = "".join([Controls.key_text(&"hibi_walk_forward"), Controls.key_text(&"hibi_walk_left"),
		Controls.key_text(&"hibi_walk_back"), Controls.key_text(&"hibi_walk_right")])  # (D615: the player's keys)
	play.hud.hint(tr("Walking: %s to walk · Shift to run · %s to use · right mouse looks around · wheel zooms · %s or Esc to stop")
		% [moves, Controls.key_text(&"hibi_use"), Controls.key_text(&"hibi_walk")])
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
	_show_her_twin(true)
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


## D580 (the owner: "I'm under water and can't walk out"): the nearest spot to `near` she may stand on (out from it in
## rings, half a metre apart), else `near` itself.
func _dry_spot_near(near: Vector3) -> Vector3:
	if _can_stand(near) and place.walk_height(near.x, near.z) >= LookDev.WATER_LEVEL:
		return near
	for ring: int in range(1, 80):
		var r: float = ring * 0.5
		var steps: int = maxi(8, ring * 6)
		for i: int in steps:
			var a: float = TAU * i / steps
			var p := Vector3(near.x + cos(a) * r, 0.0, near.z + sin(a) * r)
			if _can_stand(p) and place.walk_height(p.x, p.z) >= LookDev.WATER_LEVEL:
				return p
	return near


## A step from `from` to `to`: onto ground she may stand on, or (D580: if she is in water too deep) any step that takes
## her shallower, so she can always walk out.
func _can_step(from: Vector3, to: Vector3) -> bool:
	if _can_stand(to):
		return true
	return not _can_stand(from) and place.walk_height(to.x, to.z) > place.walk_height(from.x, from.z) \
		and not _in_building(to)


func _in_building(p: Vector3) -> bool:
	var at := Vector2(p.x, p.z)
	for r: Rect2 in _blockers:
		if r.has_point(at):
			return true
	return false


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
		want += fwd * Input.get_axis(&"hibi_walk_back", &"hibi_walk_forward")  # (D615: the player's keys)
		want += right * Input.get_axis(&"hibi_walk_left", &"hibi_walk_right")
	var moving: bool = want.length() > 0.01
	if moving:
		var speed: float = RUN_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
		var step: Vector3 = want.normalized() * speed * delta
		var next: Vector3 = hero.position + step
		var here: Vector3 = hero.position
		if _can_step(here, next):
			hero.position = next
		elif _can_step(here, here + Vector3(step.x, 0, 0)):  # (slides along a wall)
			hero.position += Vector3(step.x, 0, 0)
		elif _can_step(here, here + Vector3(0, 0, step.z)):
			hero.position += Vector3(0, 0, step.z)
		hero.pace = 1.9 if Input.is_key_pressed(KEY_SHIFT) else 1.0
	hero.rotation.y = yaw + PI  # (D1015: she faces where you look: the model's front is +Z, the view's -Z)
	hero.walk_in_place = moving
	hero.position.y = place.walk_height(hero.position.x, hero.position.z)
	_show_her_twin(false)
	for vi: Node in hero.find_children("*", "VisualInstance3D", true, false):  # (D1015: not drawn by her own eyes)
		(vi as VisualInstance3D).layers = HERO_LAYER
	_place_camera()


## Hana's own character (a customer, a resident) out of sight while you walk as her; back after.
func _show_her_twin(on: bool) -> void:
	var market := place as MarketBase if place != null and is_instance_valid(place) else null
	if market == null:
		return
	var twin: Variant = market.present_ids.get(HERO_ID)
	if twin is Node3D and is_instance_valid(twin):
		(twin as Node3D).visible = on


## How far the camera may stand behind her: in front of the nearest building or piece between them (the game's own
## ray test on the meshes of what stands near; a few times a second).
var _clear_t: float = 0.0
var _clear_dist: float = DIST_MAX


func _camera_room() -> float:
	if hero == null:
		return dist
	var target: Vector3 = hero.position + Vector3(0, 1.2, 0)
	var back := Vector3(sin(yaw), 0.0, cos(yaw)) * cos(pitch) + Vector3.UP * sin(pitch)
	var nearest: float = dist
	var near: Array = place.building_nodes.values()
	var market := place as MarketBase
	if market != null and market.world != null:
		near.append_array(market.world.nodes.values())
	var reach2: float = (dist + 4.0) * (dist + 4.0)
	for n: Variant in near:
		if not (n is Node3D) or not is_instance_valid(n) or not (n as Node3D).visible:
			continue
		var p: Vector3 = (n as Node3D).global_position
		if Vector2(p.x - hero.position.x, p.z - hero.position.z).length_squared() > reach2:
			continue
		var hit: float = play._ray_hits(n as Node3D, target, back)
		if hit < nearest:
			nearest = hit
	return maxf(DIST_MIN * 0.5, nearest - 0.35)


## E: what is just in front of her, used as if clicked there (a field, a stall, a person, a tree…).
func _use_in_front() -> void:
	if hero == null or cam == null:
		return
	var front := Vector3(sin(hero.rotation.y), 0.0, cos(hero.rotation.y))
	var spot: Vector3 = hero.position + front * USE_REACH + Vector3(0, 0.6, 0)
	if cam.is_position_behind(spot):
		return
	var at: Vector2 = cam.unproject_position(spot)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e)


func _place_camera() -> void:
	if cam == null or hero == null:
		return
	# D1015: her eyes, looking where you look (yaw round, pitch up and down)
	cam.global_position = hero.position + Vector3(0, EYE_HEIGHT, 0)
	cam.rotation = Vector3(pitch, yaw, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if Controls.pressed(event, &"hibi_walk") and not _typing() and play.place() != null \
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
	if Controls.pressed(event, &"hibi_use") and not _typing():
		_use_in_front()  # (D579)
		get_viewport().set_input_as_handled()
		return
	var mm := event as InputEventMouseMotion
	if mm != null and mm.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		yaw -= mm.relative.x * TURN_RADIANS_PER_PIXEL
		pitch = clampf(pitch - mm.relative.y * TURN_RADIANS_PER_PIXEL, -LOOK_PITCH, LOOK_PITCH)  # (D1015: drag up looks up)
		get_viewport().set_input_as_handled()
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		cam.fov = clampf(cam.fov + (-4.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 4.0), FOV_MIN, FOV_MAX)  # (D1015)
		get_viewport().set_input_as_handled()


## Typing in a text box (a name): the keys are its, not the walk's.
func _typing() -> bool:
	var f: Control = get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit
