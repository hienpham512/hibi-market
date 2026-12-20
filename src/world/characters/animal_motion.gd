class_name AnimalMotion
extends Node
## Polish-04 #22 (the owner: "animals and bugs move around on their own with real animations: idle, walk, eat, sleep;
## bugs flutter and hop; animate only what's on screen and use cheap animations for faraway animals"): a model's moving
## parts (AnimalsReal: AnimHead, AnimLeg*, AnimTail, AnimWing*) driven by code: a walk cycle while its body moves, and
## when it stands, a calm life of its own: looking about, eating (grazing, pecking), now and then lying down to sleep.
## Bugs flutter their wings and hop. With a MarketCharacter it follows the character's walking; alone (a wild animal in
## the woods, a bug on a tree) it wanders a little round its home itself.
## Cheap: nothing moves off screen (a VisibleOnScreenNotifier3D) or past NEAR metres from the camera (it stays as it
## stands; a far one is seen too small for its legs to matter).

const NEAR: float = 42.0
const STATES: Array[StringName] = [&"look", &"eat", &"eat", &"look", &"sleep"]

var model: Node3D
var character: MarketCharacter
var bug: bool = false
var roam: float = 0.0              # (alone: how far it wanders from home, metres; 0 stays)
var ground: Callable               # (alone: height of the ground at (x, z), world)
var walk_speed: float = 0.5
## D1176 (the owner: "the animals in the forest and the mountain keep moving, never standing still, until caught"):
## a wild one wanders on from spot to spot with only short looks about, and never naps.
var restless: bool = false
## D1338: where it may go (world x, z; empty: anywhere): a mountain animal stays inside its fenced area.
var bounds: Rect2 = Rect2()
var _sprint: float = 1.0  # (D1178: a restless one sometimes dashes to its next spot: ×3.5)
## D1055 (the owner: "in the forest and on the mountain the animals move about, not just stand; never through each
## other; caught one by one, they run (not teleport), into a cave means it got away; a bug jumps to another tree"):
## how far from the camera it still moves (wild animals: the whole view), and the run and flight the chase uses.
var near: float = NEAR
signal ran                          # (a run or a flight has ended where it was going)
var _run_to: Vector3 = Vector3.INF
var _run_speed: float = 0.0
var _origin: Vector3                # (where it lived first: back there when it returns after being caught)
const GAP: float = 1.6              # (wild animals keep this far apart, metres)
static var _loose: Array = []       # (the wild animals wandering on their own, to keep apart)
var _head: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _rest: Dictionary = {}         # node -> its rest transform
var _home: Vector3
var _target: Vector3
var _state: StringName = &"look"
var _left: float = 2.0
var _t: float = 0.0
var _phase: float = 0.0
var _sleep: float = 0.0            # (0 awake .. 1 lying asleep)
var _model_y: float = 0.0
var _hop: float = 0.0
var _seen: bool = true
var _notifier: VisibleOnScreenNotifier3D
var _player: AnimationPlayer        # (a skinned animal's own actions; then no parts are turned by code)
var _fix: AnimalFix                 # (the owner's size, speed and bone turns for this animal: AnimalFix)
const BLEND: float = 0.45           # (seconds from one action into the next)
const WALK_SPEED_AT_1: float = 0.55 # (m/s its walk action was keyed for; it plays faster or slower with the body)


static func has_parts(root: Node) -> bool:
	return root != null and (root.find_child("AnimLeg*", true, false) != null or root.find_child("AnimWing*", true, false) != null
		or player_of(root) != null)


## The owner, 12 Dec ("the actions need to look real"): an animal drawn with a skeleton (animals_rig.py) brings its own
## keyframed actions: walk, idle, eat, sleep. Its AnimationPlayer, or null.
static func player_of(root: Node) -> AnimationPlayer:
	if root == null:
		return null
	for n: Node in root.find_children("*", "AnimationPlayer", true, false):
		var ap := n as AnimationPlayer
		if ap.has_animation(&"walk") and ap.has_animation(&"idle") and ap.has_animation(&"eat") and ap.has_animation(&"sleep"):
			return ap
	return null


func setup(m: Node3D, ch: MarketCharacter = null) -> void:
	model = m
	character = ch
	_player = player_of(m)
	_fix = AnimalFix.of(AnimalFix.id_of(m))  # (the owner's tweaks from the Animal Studio, if any)
	if _fix != null:
		m.scale *= _fix.size
		if _player != null and not _fix.bone_turns.is_empty():
			AnimalBoneTurns.attach(m, _fix, _player)
	if _player != null:
		for a: StringName in [&"walk", &"idle", &"eat", &"sleep"]:
			if _player.has_animation(a):
				_player.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		_player.play(&"idle")
		_player.seek(randf() * 3.0, true)  # (a herd never breathes in step)
	_head = m.find_child("AnimHead", true, false) as Node3D
	_tail = m.find_child("AnimTail", true, false) as Node3D
	for n: Node in m.find_children("AnimLeg*", "Node3D", true, false):
		_legs.append(n as Node3D)
	for n: Node in m.find_children("AnimWing*", "Node3D", true, false):
		_wings.append(n as Node3D)
	_legs.sort_custom(func(a: Node3D, b: Node3D) -> bool: return String(a.name) < String(b.name))
	for n: Node3D in [_head, _tail] + _legs + _wings:
		if n != null:
			_rest[n] = n.transform
	bug = _legs.is_empty() and not _wings.is_empty()
	_model_y = m.position.y
	_home = (ch if ch != null else m).global_position if m.is_inside_tree() else m.position
	_origin = _home
	_target = _home
	_t = randf() * 10.0
	_left = randf_range(1.0, 5.0)
	_state = STATES[randi() % STATES.size()] if not bug else &"look"


func _ready() -> void:
	_notifier = VisibleOnScreenNotifier3D.new()
	_notifier.aabb = AABB(Vector3(-1.2, -0.2, -1.2), Vector3(2.4, 2.2, 2.4))
	_notifier.screen_entered.connect(func() -> void: _seen = true)
	_notifier.screen_exited.connect(func() -> void: _seen = false)
	if model != null:
		model.add_child.call_deferred(_notifier)
		if not model.is_inside_tree():
			await model.tree_entered
		_home = (character if character != null else model).global_position
		_origin = _home
	if character == null and roam > 0.0:
		_loose.append(self)
		tree_exiting.connect(func() -> void: _loose.erase(self))


func _process(delta: float) -> void:
	if model == null or not is_instance_valid(model) or not model.is_visible_in_tree():
		return
	var cam: Camera3D = model.get_viewport().get_camera_3d()
	var far: bool = cam != null and cam.global_position.distance_to(model.global_position) > near
	if _player != null:  # (off screen or far: its actions wait, costing nothing)
		_player.speed_scale = 0.0 if (not _seen or far) else _player.speed_scale
	if not _seen and _run_to == Vector3.INF:
		return
	if far and _run_to == Vector3.INF:
		return  # (far: it stands as it is: no part moves; D1346: but a run goes on, seen or not)
	_t += delta
	var moving: bool = false
	if character != null:
		moving = character.state == &"walk"
	elif _run_to != Vector3.INF:  # (D1055: running from the player, or a bug flying to another tree)
		moving = _run(delta)
	elif roam > 0.0:
		moving = _roam(delta)
		_keep_apart(delta)
	if _player != null:
		_act(moving, delta)
		return
	if moving:
		_sleep = move_toward(_sleep, 0.0, delta * 2.0)
		_walk(delta)
	else:
		_left -= delta
		if _left <= 0.0:
			_pick_state()
		_stand(delta)
	_apply_sleep()


## A skinned animal: its keyframed action for what it does now, blended from the last; its walk at its body's pace.
func _act(moving: bool, delta: float) -> void:
	var want: StringName = &"walk"
	var speed: float = 1.0
	if moving:
		var pace: float = _run_speed if _run_to != Vector3.INF else walk_speed * (_sprint if restless else 1.0)
		if character != null and "speed" in character:
			pace = float(character.get("speed"))
		speed = clampf(pace / WALK_SPEED_AT_1, 0.6, 2.2 if _run_to == Vector3.INF and _sprint <= 1.0 else 4.0)
	else:
		_left -= delta
		if _left <= 0.0:
			_pick_state()
		want = {&"eat": &"eat", &"sleep": &"sleep"}.get(_state, &"idle")
	if _player.current_animation != String(want):
		_player.play(want, BLEND)
	_player.speed_scale = speed * (_fix.speed if _fix != null else 1.0)


func _kept_in(at: Vector3) -> Vector3:
	if bounds.size == Vector2.ZERO:
		return at
	return Vector3(clampf(at.x, bounds.position.x, bounds.end.x), at.y, clampf(at.z, bounds.position.y, bounds.end.y))


## Alone: a few steps to a spot near home, then a rest there.
func _roam(delta: float) -> bool:
	if _state != &"walk":
		return false
	var at: Vector3 = model.global_position
	var to: Vector3 = Vector3(_target.x - at.x, 0, _target.z - at.z)
	if to.length() < 0.08:
		_state = &"look" if not restless or randf() < 0.6 else &"eat"
		_left = randf_range(2.0, 6.0) if not restless else randf_range(0.4, 1.3)
		return false
	var pace: float = walk_speed * (_sprint if restless else 1.0)  # (D1178: now and then a dash)
	var step: Vector3 = to.normalized() * minf(pace * delta, to.length())
	var p: Vector3 = at + step
	if ground.is_valid():
		p.y = float(ground.call(p.x, p.z))
	model.global_position = p
	var yaw: float = atan2(to.x, to.z)
	_face(yaw, delta, 6.0)
	return true


## D1055: it runs (or a bug flies, in an arc) to `to` at `speed` m/s; `ran` when it is there, which becomes its home.
func run_to(to: Vector3, speed: float) -> void:
	_run_to = to
	_run_speed = speed
	_sleep = 0.0
	_state = &"walk"
	_fly_from = model.global_position
	_fly_t = 0.0


var _path: Array[Vector3] = []  # (D1346: the points still to run through, after _run_to)


## D1346 (the owner: "it keeps running, non-stop, toward the cave, hiding under the trees"): it runs through `points`
## one after another at `speed` without stopping; `ran` at the last.
func run_path(points: Array[Vector3], speed: float) -> void:
	if points.is_empty():
		return
	_path = points.duplicate()
	run_to(_path.pop_front(), speed)


## D1358: a jink aside mid-run: to `at` first, then on along its way.
func dodge(at: Vector3) -> void:
	if _run_to == Vector3.INF:
		return
	_path.push_front(_run_to)
	_fly_from = model.global_position
	_fly_t = 0.0
	_run_to = at


## Stops its run where it is (caught, or gone).
func stop_run() -> void:
	_path.clear()
	if _run_to != Vector3.INF and model != null:
		_home = model.global_position
		_target = _home
	_run_to = Vector3.INF


func running() -> bool:
	return _run_to != Vector3.INF


var _fly_from: Vector3
var _fly_t: float = 0.0


func _run(delta: float) -> bool:
	var at: Vector3 = model.global_position
	if bug:  # (a flight: an arc from tree to tree, wings beating hard)
		var length: float = maxf(0.1, _fly_from.distance_to(_run_to))
		_fly_t = minf(1.0, _fly_t + delta * _run_speed / length)
		var p: Vector3 = _fly_from.lerp(_run_to, _fly_t) + Vector3.UP * sin(_fly_t * PI) * minf(2.5, length * 0.35)
		var dir: Vector3 = Vector3(_run_to.x - _fly_from.x, 0, _run_to.z - _fly_from.z)
		if dir.length() > 0.01:
			_face(atan2(dir.x, dir.z), delta, 8.0)
		model.global_position = p
		_wing_pose(delta, 1.0)
		if _fly_t >= 1.0:
			_arrive()
		return true
	var to: Vector3 = Vector3(_run_to.x - at.x, 0, _run_to.z - at.z)
	if to.length() < 0.15:
		_arrive()
		return false
	var p2: Vector3 = at + to.normalized() * minf(_run_speed * delta, to.length())
	if ground.is_valid():
		p2.y = float(ground.call(p2.x, p2.z))
	model.global_position = p2
	_face(atan2(to.x, to.z), delta, 10.0)
	return true


## D1340 (the owner: "the animals run backwards: they should run forwards"): turned toward `world_yaw` (the way it goes,
## in the world: the models' front is +Z), less the turn of what it stands on: the spot it lives on may be turned, and
## its local turn alone then pointed it another way (half a turn on a spot turned round: backwards).
func _face(world_yaw: float, delta: float, rate: float) -> void:
	var parent := model.get_parent() as Node3D
	var under: float = parent.global_rotation.y if parent != null and parent.is_inside_tree() else 0.0
	model.rotation.y = lerp_angle(model.rotation.y, world_yaw - under, 1.0 - exp(-delta * rate))


func _arrive() -> void:
	if not _path.is_empty():  # (D1346: on to the next point, no stop)
		_fly_from = model.global_position
		_fly_t = 0.0
		_run_to = _path.pop_front()
		return
	_home = _run_to
	_target = _home
	_run_to = Vector3.INF
	_state = &"look"
	_left = randf_range(1.5, 3.0) if not restless else randf_range(0.6, 1.2)
	if bug:
		_model_y = model.position.y
	ran.emit()


## D1055: back where it first lived (a caught or escaped animal returns there when its spot grows back).
func go_home() -> void:
	_run_to = Vector3.INF
	_home = _origin
	_target = _origin
	if model != null and model.is_inside_tree():
		model.global_position = _origin
		if bug:
			_model_y = model.position.y


## D1055 (the owner: "never through each other"): wild animals near one another step apart, and a new wandering spot
## is never right by another.
func _keep_apart(delta: float) -> void:
	var at: Vector3 = model.global_position
	var push := Vector3.ZERO
	for o: Variant in _loose:
		var other := o as AnimalMotion
		if other == null or other == self or not is_instance_valid(other) or other.model == null or not is_instance_valid(other.model) \
				or not other.model.is_visible_in_tree():
			continue
		var d := Vector3(at.x - other.model.global_position.x, 0, at.z - other.model.global_position.z)
		if d.length() < GAP:
			push += (d.normalized() if d.length() > 0.01 else Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()) * (GAP - d.length())
	if push.length() > 0.001:
		var p: Vector3 = at + push.limit_length(1.0) * delta * 2.0
		if ground.is_valid():
			p.y = float(ground.call(p.x, p.z))
		model.global_position = p


func _crowded(p: Vector3) -> bool:
	for o: Variant in _loose:
		var other := o as AnimalMotion
		if other != null and other != self and is_instance_valid(other) and other.model != null and is_instance_valid(other.model):
			if Vector2(p.x - other.model.global_position.x, p.z - other.model.global_position.z).length() < GAP:
				return true
	return false


func _pick_state() -> void:
	if bug:
		_state = [&"look", &"hop", &"look"][randi() % 3]
		_left = randf_range(1.5, 4.0)
		return
	if roam > 0.0 and randf() < (0.92 if restless else 0.75) and _sleep < 0.1:  # (D1055: wandering more often, never onto another; D1061: more)
		for _try: int in 6:
			var a: float = randf() * TAU
			var r: float = randf_range(0.6, roam)
			_target = _kept_in(_home + Vector3(cos(a) * r, 0, sin(a) * r))
			if not _crowded(_target):
				break
		_state = &"walk"
		_sprint = 3.5 if restless and randf() < 0.3 else 1.0
		return
	_state = STATES[randi() % STATES.size()]
	if roam > 0.0 and _state == &"sleep" and (restless or randf() < 0.6):  # (D1061: a wild one in the open rarely naps)
		_state = &"look"
	_left = randf_range(6.0, 14.0) if _state == &"sleep" else randf_range(2.5, 7.0)
	if roam > 0.0:  # (D1061: shorter pauses between its walks)
		_left = randf_range(4.0, 8.0) if _state == &"sleep" else randf_range(1.2, 3.5)
	if restless:
		_left = randf_range(0.4, 1.3)


func _walk(delta: float) -> void:
	_phase += delta * (9.0 if _legs.size() <= 2 else 7.0)
	var swing: float = sin(_phase)
	for i: int in _legs.size():
		var leg: Node3D = _legs[i]
		var name_s: String = String(leg.name)
		# (FL and BR together, FR and BL together; a bird's L and R in turn)
		var s: float = 1.0 if name_s.ends_with("FL") or name_s.ends_with("BR") or name_s.ends_with("L") and _legs.size() == 2 else -1.0
		_pose(leg, Basis(Vector3.RIGHT, swing * 0.45 * s))
	if _head != null:
		_pose(_head, Basis(Vector3.RIGHT, 0.06 * sin(_phase * 2.0) + (0.15 if _legs.size() == 2 else 0.0) * maxf(0.0, sin(_phase))))
	if _tail != null:
		_pose(_tail, Basis(Vector3.UP, 0.25 * sin(_phase * 0.5)))
	_wing_pose(delta, 0.0)


func _stand(delta: float) -> void:
	for leg: Node3D in _legs:
		_pose(leg, Basis(), delta * 6.0)
	match _state:
		&"eat":  # (head down: grazing, or a bird pecking)
			var nib: float = 0.08 * sin(_t * (14.0 if _legs.size() == 2 else 5.0))
			if _head != null:
				_pose(_head, Basis(Vector3.RIGHT, (1.0 if _legs.size() == 2 else 0.75) + nib), delta * 5.0)
		&"sleep":
			if _head != null:
				_pose(_head, Basis(Vector3.RIGHT, 0.45) * Basis(Vector3.UP, 0.5), delta * 2.0)
		_:  # (looking about)
			if _head != null:
				_pose(_head, Basis(Vector3.UP, 0.6 * sin(_t * 0.6)) * Basis(Vector3.RIGHT, -0.1 + 0.05 * sin(_t * 1.3)), delta * 3.0)
	if _tail != null:
		_pose(_tail, Basis(Vector3.UP, 0.18 * sin(_t * 1.6)), delta * 4.0)
	_sleep = move_toward(_sleep, 1.0 if _state == &"sleep" and not bug else 0.0, delta * 0.8)
	if bug:
		_wing_pose(delta, 1.0 if _state != &"hop" else 0.4)
		if _state == &"hop":
			_hop += delta * 7.0
			model.position.y = _model_y + absf(sin(_hop)) * 0.05
		else:
			model.position.y = lerpf(model.position.y, _model_y, delta * 8.0)
	else:
		_wing_pose(delta, 0.0)


## Wings: a bug's flutter (fast, `beat` 0..1), a bird's folded (a small shuffle now and then).
func _wing_pose(_delta: float, beat: float) -> void:
	for w: Node3D in _wings:
		var side: float = -1.0 if String(w.name).ends_with("L") else 1.0
		var a: float
		if bug:
			a = (0.25 + 0.75 * beat) * (0.5 + 0.5 * sin(_t * 26.0)) * 1.1
		else:
			a = 0.05 * maxf(0.0, sin(_t * 0.9)) ** 6.0
		_pose(w, Basis(Vector3.BACK, -side * a))


## Lying down to sleep: the body sinks, the legs fold under it, breathing slows.
func _apply_sleep() -> void:
	if bug or _legs.is_empty():
		return
	if character == null:  # (a character's model is sized by the character itself: no breathing on its scale)
		var breath: float = 1.0 + 0.015 * sin(_t * (1.2 if _sleep > 0.5 else 2.4))
		model.scale.y = model.scale.x * breath if not is_zero_approx(model.scale.x) else breath
	if _sleep <= 0.001:
		model.position.y = lerpf(model.position.y, _model_y, 0.2)
		return
	var lie: float = _sleep * _sleep * (3.0 - 2.0 * _sleep)
	var height: float = 0.0
	for leg: Node3D in _legs:
		height = maxf(height, leg.position.y)
	model.position.y = _model_y - height * 0.55 * lie * model.scale.x
	for leg: Node3D in _legs:
		var front: bool = String(leg.name).contains("F") or _legs.size() == 2
		var base: Transform3D = _rest[leg]
		leg.transform = base * Transform3D(Basis(Vector3.RIGHT, (-1.3 if front else 1.3) * lie), Vector3.ZERO)


func _pose(n: Node3D, turn: Basis, rate: float = 1000.0) -> void:
	if n == null or not _rest.has(n):
		return
	var base: Transform3D = _rest[n]
	var want := Transform3D(base.basis * turn, base.origin)
	n.transform = want if rate >= 999.0 else n.transform.interpolate_with(want, clampf(rate, 0.0, 1.0))
