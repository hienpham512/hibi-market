class_name FisherRig
extends Node3D
## Polish-02 #32 (the owner: "the fisherman: real fishing animation and his belongings around him: rod, basket, small
## boat, net rack"): a fisherman seated on the bank (his `sit_ground` pose), his bamboo rod in his right hand aimed out
## over the water, the line down to the float; the rod and the float run a fisherman's loop: wait (the float rides the
## ripples, the rod still) → a bite (the float bobs and dips, the rod tip twitches) → the strike (the rod lifts sharply,
## the float leaps out) → the cast (back, then forward: the float flies out and lands with a small splash ring) → wait.
## His creel beside him, a net drying on its rack behind, his small boat moored along the bank. Only the rod's pivot,
## the float and a two-point line move each frame (a handful of fishermen at most).

const W: String = "res://assets/models/world/"
const ROD_LENGTH: float = 3.6
const WAIT: Vector2 = Vector2(6.0, 13.0)

var character: MarketCharacter
var paused: bool = false
var water_dir: Vector3 = Vector3.FORWARD  # (flat, toward the water)
var water_level: float = -0.75
var _rod: Node3D
var _pivot: Node3D
var _float: Node3D
var _line: MeshInstance3D
var _ring: MeshInstance3D
var _hand: int = -1
var _skeleton: Skeleton3D
var _phase: StringName = &"wait"
var _t: float = 0.0
var _next: float = 8.0
var _rng := RandomNumberGenerator.new()
var _land: Vector3
## D701 (the owner: "when fishing, show the fish caught on the rod and the line"): land(picture) plays the strike with
## that fish hanging from the line under the float, swaying, until he casts again; idle: his bag is full, the rod rests
## (no bites).
var idle: bool = false
var _fish: Sprite3D
## D935 (the owner: "Tetsu stands on the water: give him a boat; he fishes from it, rows to the shore when his bag is
## full and walks to the shops"): fishing from his rowboat out on the water (its own node: it stays when the rod is
## put away), rocking gently.
var on_boat: bool = false
var boat: Node3D
var boat_y: float = 0.0


## Its belongings round `seat` (on the bank, facing the water): the creel, the net rack, the boat.
func build(seat: Vector3, ground: Callable) -> void:
	_rng.seed = hash(seat)
	_next = _rng.randf_range(WAIT.x, WAIT.y)
	var side := Vector3(-water_dir.z, 0, water_dir.x)
	var yaw: float = atan2(water_dir.x, water_dir.z)
	if on_boat:  # (D935: his rowboat under him, across the way he fishes; his creel in it)
		boat = _put("boat_rowboat_a", Vector3(seat.x, water_level - 0.14, seat.z), Callable(), yaw + PI / 2.0, -INF, get_parent() as Node3D)
		if boat != null:
			boat.global_position = Vector3(seat.x, water_level - 0.14, seat.z)
			boat.scale = Vector3.ONE * 1.25
			boat_y = boat.global_position.y
			var creel: Node3D = _put("fish_creel_a", Vector3(-0.9, 0.18, 0.1), Callable(), 0.6, -INF, boat)
			if creel != null:
				creel.scale = Vector3.ONE * 0.7
	else:
		_put("fish_creel_a", seat + side * 0.75 - water_dir * 0.15, ground, yaw + 0.6)
		_put("net_rack_a", seat - water_dir * 3.2 + side * 1.6, ground, yaw)
		var moored: Node3D = _put("boat_rowboat_a", seat + side * 4.2 + water_dir * 2.4, ground, yaw + PI / 2.0, water_level)
		if moored != null:
			moored.scale = Vector3.ONE * 0.9
	_pivot = Node3D.new()
	_pivot.name = "RodPivot"
	add_child(_pivot)
	_rod = _put("fishing_rod_a", Vector3.ZERO, Callable(), PI, -INF, _pivot)  # (the model lies along -z: turned to +z)
	if _rod != null:
		_rod.scale = Vector3(2.0, 2.0, 1.0)  # (a touch thicker than life: seen from the camera's height)
	_float = _put("fishing_float_a", Vector3.ZERO, Callable(), 0.0, -INF, self)
	if _float != null:
		_float.scale = Vector3.ONE * 2.2  # (seen from the camera's height)
	_line = MeshInstance3D.new()
	_line.name = "Line"
	_line.mesh = ImmediateMesh.new()
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(0.92, 0.92, 0.88, 0.8)
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_line.material_override = lm
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	_ring = MeshInstance3D.new()  # (the splash ring where the float lands)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.16
	torus.outer_radius = 0.2
	_ring.mesh = torus
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(1, 1, 1, 0.0)
	_ring.material_override = rm
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_land = seat + water_dir * 4.4
	_land.y = water_level


func _put(model: String, at: Vector3, ground: Callable, yaw: float, floor_y: float = -INF, parent: Node3D = null) -> Node3D:
	var scene := load(W + model + ".glb") as PackedScene
	if scene == null:
		return null
	var n: Node3D = scene.instantiate()
	(parent if parent != null else self).add_child(n)
	var y: float = at.y
	if ground.is_valid():
		y = maxf(float(ground.call(at.x, at.z)), floor_y)
	if parent == null:
		n.global_position = Vector3(at.x, y, at.z)
	else:
		n.position = at
	n.rotation.y = yaw
	ToonMaterials.apply(n)
	return n


func _exit_tree() -> void:
	if boat != null and is_instance_valid(boat):  # (D935: his boat goes with him)
		boat.queue_free()


## D935: his boat to `to` (on the water) over `seconds`, him in it; the rod put away meanwhile.
func row_to(to: Vector3, seconds: float) -> void:
	if boat == null or not is_instance_valid(boat):
		return
	var from: Vector3 = boat.global_position
	var target := Vector3(to.x, boat_y, to.z)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if boat == null or not is_instance_valid(boat):
			return
		var at: Vector3 = from.lerp(target, k)
		boat.global_position = at
		if character != null and is_instance_valid(character) and bool(character.get_meta(&"in_boat", false)):
			character.global_position = Vector3(at.x, boat_y + 0.2, at.z), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_land = target + water_dir * 4.4
	_land.y = water_level


func _process(delta: float) -> void:
	if boat != null and is_instance_valid(boat):  # (D935: rocking on the water)
		boat.global_position.y = boat_y + 0.03 * sin(Time.get_ticks_msec() * 0.0016)
		boat.rotation.z = 0.025 * sin(Time.get_ticks_msec() * 0.0011)
	if character == null or not is_instance_valid(character) or _pivot == null:
		return
	if not character.visible or paused:  # (D656: put away while he walks his catch to a store)
		visible = false
		return
	visible = true
	_t += delta
	if _skeleton == null:
		var found: Array[Node] = character.find_children("*", "Skeleton3D", true, false)
		if not found.is_empty():
			_skeleton = found[0] as Skeleton3D
			_hand = _skeleton.find_bone("hand.r")
	var grip: Vector3 = character.global_position + Vector3(0, 0.55, 0) + water_dir * 0.3
	if _skeleton != null and _hand >= 0:
		grip = _skeleton.global_transform * _skeleton.get_bone_global_pose(_hand).origin
	var pitch: float = 26.0  # (degrees above level)
	var swing: float = 0.0   # (degrees round, for the cast)
	var float_at: Vector3 = _land + Vector3(0, 0.02 * sin(_t * 1.7), 0)
	match _phase:
		&"wait":
			pitch += 1.2 * sin(_t * 0.9)
			if _t >= _next and not idle and _fish == null:
				_go(&"bite")
		&"bite":
			var dip: float = absf(sin(_t * 9.0)) * 0.08
			float_at.y -= dip
			pitch += 2.5 * sin(_t * 14.0)
			if _t >= 1.6:  # (D701: a nibble only: he strikes when a real catch is landed)
				_go(&"wait")
		&"strike":
			var k: float = clampf(_t / 0.6, 0.0, 1.0)
			pitch = lerpf(26.0, 62.0, ease(k, 0.4))
			float_at = _land.lerp(grip + water_dir * 1.4 + Vector3(0, 1.4, 0), ease(k, 0.6))
			if _fish != null:  # (the catch on the line, under the float, swaying)
				_fish.global_position = float_at - Vector3(0, 0.32, 0)
				_fish.rotation.z = PI * 0.5 + 0.35 * sin(_t * 9.0)
			if _t >= (2.2 if _fish != null else 1.2):
				if _fish != null:
					_fish.queue_free()
					_fish = null
				_go(&"cast")
		&"cast":
			var k2: float = clampf(_t / 1.3, 0.0, 1.0)
			pitch = lerpf(70.0, 24.0, ease(k2, 2.2)) if k2 > 0.35 else lerpf(62.0, 80.0, k2 / 0.35)
			swing = 8.0 * sin(k2 * PI)
			var from: Vector3 = grip + water_dir * 1.4 + Vector3(0, 1.4, 0)
			float_at = from.lerp(_land, k2) + Vector3(0, 1.2 * sin(k2 * PI), 0)
			if _t >= 1.3:
				_go(&"wait")
				_splash()
	var yaw: float = atan2(water_dir.x, water_dir.z)
	_pivot.global_position = grip
	_pivot.global_rotation = Vector3(0, yaw + deg_to_rad(swing), 0)
	_pivot.rotate_object_local(Vector3.RIGHT, -deg_to_rad(pitch))  # (the rod out over the water, raised by `pitch`)
	var tip: Vector3 = _rod.global_transform * Vector3(0, 0, -ROD_LENGTH) if _rod != null else grip
	if _float != null:
		_float.global_position = float_at
	var im := _line.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	im.surface_add_vertex(to_local(tip))
	im.surface_add_vertex(to_local(float_at + Vector3(0, 0.12, 0)))
	im.surface_end()
	var rm := _ring.material_override as StandardMaterial3D
	if rm.albedo_color.a > 0.0:
		rm.albedo_color.a = maxf(0.0, rm.albedo_color.a - delta * 0.7)
		_ring.scale = _ring.scale * (1.0 + delta * 1.4)


## D701: a real catch: the strike now, the fish on the line.
func land(tex: Texture2D) -> void:
	if _fish != null:
		_fish.queue_free()
	_fish = Sprite3D.new()
	_fish.texture = tex
	_fish.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_fish.pixel_size = 0.55 / maxf(1.0, float(tex.get_width())) if tex != null else 0.003
	_fish.shaded = false
	_fish.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	add_child(_fish)
	_fish.global_position = _land
	_go(&"strike")
	_splash()


func _go(phase: StringName) -> void:
	_phase = phase
	_t = 0.0
	_lean(phase)
	if phase == &"wait":
		_next = _rng.randf_range(WAIT.x, WAIT.y)


## D413 (the owner: "the fisherman fishes"): his body with the rod: leaning in at a bite, pulling back at the strike,
## settling as he casts and waits.
func _lean(phase: StringName) -> void:
	if character == null or not is_instance_valid(character) or character.model == null:
		return
	var to: float = {&"bite": 0.16, &"strike": -0.22, &"cast": 0.06}.get(phase, 0.0)
	var tw := character.create_tween()
	tw.tween_property(character.model, "rotation:x", to, 0.18 if phase == &"strike" else 0.45).set_trans(Tween.TRANS_SINE)


func _splash() -> void:
	_ring.global_position = _land + Vector3(0, 0.02, 0)
	_ring.scale = Vector3.ONE
	(_ring.material_override as StandardMaterial3D).albedo_color.a = 0.7
