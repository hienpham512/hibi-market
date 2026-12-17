class_name FishingCast
extends Node3D
## D665 (the owner: "fishing like Hibi Town, with fish shadows; for the player fishing is the fun part"): the player's
## line in the water, played out in the world:
##   1. the float lands with a ripple and bobs; after a while a dark shadow (its size from cast_line: bigger is rarer
##      more often, any size can be anything) fades in nearby and glides to it,
##   2. it nibbles a few times (a small dip and a ripple: striking then is too early), sometimes tugs and lets go,
##   3. then it bites: the float goes under and "!" shows; click (or Space) within the moment to strike.
## finished(result): "perfect" (struck at once), "good", "early", "late", "cancel" (right-click: the line in) or "quit".
## Display and timing only: what was on the line was chosen by the rules at the cast; the strike goes to them.
## D699 (the owner: "in fishing mode, a Quit button; only quit when it's clicked, otherwise stay, even after a catch";
## "the shadows of different sizes, even giant; the shadow needs a tail; the float looks like it floats in the air"):
## one cast is one round; next_round() casts again with the view kept; leave() gives the view back. The float sits in a
## holder on the water's surface (it bobbed round the cast's own height before); the shadow is a fish (body, fins, a
## forked tail), each a little bigger or smaller than its size, and a giant one for the greatest.

signal finished(result: String)
## D858 (the owner: "it doesn't cast again by itself: the player clicks the water or a button to cast again"): between
## rounds the line waits; true when the player casts again, false when they quit.
signal cast_asked(go: bool)

const SHADOW_SIZE: Dictionary = {"tiny": 0.32, "small": 0.48, "medium": 0.7, "large": 0.98, "huge": 1.35, "giant": 2.2}
const BITE_WINDOW: float = 1.0
const PERFECT_WITHIN: float = 0.35

var stand: Vector3 = Vector3.ZERO      # (where the rod is held from)
var into: Vector3 = Vector3.ZERO       # (where the float lands, on the water)
var shadow_size: String = "small"

var _float: Node3D
var _float_holder: Node3D
var _size_jitter: float = 1.0
var _quit_b: Button
var _line: MeshInstance3D
var _rod_tip: Vector3
var _shadow: MeshInstance3D
var _mark: Label3D
var _hint: Label
var _layer: CanvasLayer
var _phase: String = "wait"            # wait, approach, nibble, bite, done
var _bite_at: float = 0.0
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()
var _done: bool = false
## D694 (the owner: "a better screen for fishing: first person, with the rod, and the fish when it's pulled up"): the
## player's own eyes on the shore, looking down the rod at the float; the view they had comes back when the line is in.
var first_person: bool = true
var _cam: Camera3D
var _was_cam: Camera3D
var _eye: Vector3
var _catch: Sprite3D
var quit_asked: bool = false  # (D699: Quit was pressed, even while a catch was showing)
## D858 (the owner: "in fishing mode the player can move the camera as they like, zoom in and out"): the view turns
## (drag, or the arrow keys) round the eyes and zooms (the wheel, + and -); a click without a drag still strikes.
var _look_dir: Vector3 = Vector3.FORWARD
var _yaw: float = 0.0
var _pitch: float = 0.0
var _pressing: bool = false
var _dragged: bool = false
var _press_at: Vector2 = Vector2.ZERO
var _cast_b: Button
var _said: String = ""
var _bite_tw: Tween
## D873 (the owner: "at night it's too hard to see when fishing: a light glowing on the rod; a real animation to cast
## and to pull up the rod, as in real fishing"): the rod turns at the hand (`_rod_pitch`: raised +, dipped −, tweened);
## a lamp at its tip and the float's glowing top light the water, brighter as night falls.
var _rod_pivot: Node3D
var _rod_rest: Basis
var _rod_len: float = 1.0
var _rod_pitch: float = 0.0
var _tip_light: OmniLight3D
var _float_light: OmniLight3D
var _glow_mat: StandardMaterial3D
var _night: float = 0.0
const LOOK_YAW: float = 1.4     # (radians each way)
const LOOK_PITCH: float = 0.6
const FOV_MIN: float = 28.0
const FOV_MAX: float = 80.0


func _ready() -> void:
	_rng.randomize()
	var dir: Vector3 = Vector3(into.x - stand.x, 0, into.z - stand.z)
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
	var hand: Vector3 = stand + Vector3(0, 0.8, 0)
	_rod_tip = hand + dir * 1.7 + Vector3(0, 1.2, 0)
	if first_person:  # (the eyes a step back on the shore; the rod from the bottom right of the view out over the water)
		var side: Vector3 = dir.cross(Vector3.UP).normalized()
		# (D699: the eyes above the shore's reeds, as if on the bank, looking down at the float; D990, the owner: "the rod
		# and the float sit oddly: the view a little back, natural": a person's eye height, half a step behind the feet,
		# the rod held low at the right and reaching out, its tip above the water short of the float)
		_eye = stand + Vector3(0, 1.9, 0) - dir * 0.6
		hand = _eye + dir * 0.6 + side * 0.32 - Vector3(0, 0.72, 0)
		var above_float := Vector3(into.x, LookDev.WATER_LEVEL + 1.0, into.z)
		_rod_tip = hand + (above_float - hand) * 0.6 - side * 0.08  # (its tip in view, over the water short of the float)
		_was_cam = get_viewport().get_camera_3d()
		_cam = Camera3D.new()
		_cam.fov = 62.0
		_cam.near = 0.3  # (a reed leaf right by the eyes is not drawn)
		add_child(_cam)
		_cam.global_position = _eye
		_cam.look_at(Vector3(into.x, LookDev.WATER_LEVEL + 0.35, into.z), Vector3.UP)
		_look_dir = -_cam.global_basis.z
		_cam.make_current()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.28, 0.15)
	_make_rod(hand, _rod_tip, 0.016 if first_person else 0.028, wood)
	_float_holder = Node3D.new()
	add_child(_float_holder)
	_float_holder.global_position = Vector3(into.x, LookDev.WATER_LEVEL + 0.03, into.z)
	_float = _make_float()
	_float_holder.add_child(_float)
	_float_light = OmniLight3D.new()  # (D873: the float's glow on the water round it)
	_float_light.light_color = Color(0.75, 1.0, 0.6)
	_float_light.omni_range = 1.6
	_float_light.light_energy = 0.0
	_float_light.shadow_enabled = false
	_float_holder.add_child(_float_light)
	_float_light.position = Vector3(0, 0.9, 0)  # (D896: higher, its light spreading wider on the water)
	_line = MeshInstance3D.new()
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.95, 0.95, 0.9)
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line.material_override = lm
	add_child(_line)
	_mark = Label3D.new()
	_mark.text = "!"
	_mark.font_size = 96
	_mark.outline_size = 18
	_mark.modulate = Color(1.0, 0.86, 0.3)
	_mark.outline_modulate = Color(0.25, 0.08, 0.04)
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.pixel_size = 0.01
	_mark.visible = false
	add_child(_mark)
	_mark.global_position = _float_holder.global_position + Vector3(0, 1.1, 0)
	_make_screen()
	_start_round()


func _start_round() -> void:
	_done = false
	_phase = "wait"
	_size_jitter = _rng.randf_range(0.85, 1.2)
	if _shadow != null:
		_shadow.queue_free()
	_shadow = _make_shadow()
	add_child(_shadow)
	_shadow.visible = false
	if _catch != null:
		_catch.queue_free()
		_catch = null
	if _bite_tw != null and _bite_tw.is_valid():
		_bite_tw.kill()
	_mark.visible = false
	if _cast_b != null:
		_cast_b.visible = false
	if _hint != null:
		_hint.text = tr("Wait for the bite, then click!  (right-click: reel in)")
	# (D858: the float flies out from the rod's tip in an arc and lands with a splash; D873: the rod swung back over the
	# shoulder, then whipped forward, the float leaving on the whip, the rod settling as it lands)
	_float.position = _rod_tip - _float_holder.global_position
	var swing := create_tween()
	swing.tween_property(self, "_rod_pitch", 1.0, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	swing.tween_property(self, "_rod_pitch", -0.2, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	swing.tween_property(self, "_rod_pitch", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var hold_on_tip := func(_f: float) -> void:  # (the float rides the tip while the rod goes back)
		_float.position = _rod_tip - _float_holder.global_position
	var arc := func(f: float) -> void:
		var from: Vector3 = _rod_tip - _float_holder.global_position
		_float.position = from.lerp(Vector3.ZERO, f) + Vector3(0, sin(f * PI) * 0.9, 0)
	var land := func() -> void:
		_ripple(_float_holder.global_position, 0.9)
		_drops(_float_holder.global_position, 5, 0.6)
	var fly := create_tween()
	fly.tween_method(hold_on_tip, 0.0, 1.0, 0.42)
	fly.tween_method(arc, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	fly.tween_callback(land)
	_wait_then(_rng.randf_range(2.2, 4.6), _approach)


## D699: cast again (the view kept): the next fish's shadow size.
func next_round(size: String) -> void:
	shadow_size = size
	_start_round()


## D699: a word on the screen between rounds ("Too early: it swam off.").
func say(text: String) -> void:
	_said = text
	if _hint != null:
		_hint.text = text


## D858: the round is over: the line waits until the player casts again (a click on the water, Cast or Space) or
## quits. True: cast.
func ask_cast() -> bool:
	if quit_asked or not is_inside_tree():
		return false
	_phase = "idle"
	_mark.visible = false
	if _cast_b != null:
		_cast_b.visible = true
	if _hint != null:
		_hint.text = (_said + "\n" if not _said.is_empty() else "") + tr("Click the water (or Cast) to cast again.")
	_said = ""
	var go: bool = await cast_asked
	return go


func _cast_now() -> void:
	if _phase == "idle":
		_phase = "casting"
		cast_asked.emit(true)


## D874 (the owner: "wherever the player clicks on the water, the rod and the float go there in fishing mode"): the
## water under the click (within the rod's reach) becomes where the float lands, the rod turned toward it; a click on
## land says so.
const CAST_NEAR: float = 2.5
const CAST_FAR: float = 16.0


func _cast_at_screen(at: Vector2) -> void:
	var cam: Camera3D = _cam if _cam != null else get_viewport().get_camera_3d()
	var pl := get_parent() as PlaceBase
	if cam == null:
		_cast_now()
		return
	var origin: Vector3 = cam.project_ray_origin(at)
	var dir: Vector3 = cam.project_ray_normal(at)
	var water_y: float = LookDev.WATER_LEVEL + 0.03
	if absf(dir.y) < 0.001 or (water_y - origin.y) / dir.y <= 0.0:
		say(tr("Cast onto the water."))
		_phase = "idle"
		return
	var hit: Vector3 = origin + dir * ((water_y - origin.y) / dir.y)
	var reach: float = Vector2(hit.x - stand.x, hit.z - stand.z).length()
	var wet: bool = pl == null or pl.terrain == null or pl.terrain.height(hit.x, hit.z) < LookDev.WATER_LEVEL - 0.08
	if not wet or reach < CAST_NEAR or reach > CAST_FAR:
		if _hint != null:
			_hint.text = tr("Cast onto the water.") if not wet else (tr("Too far for the rod.") if reach > CAST_FAR else tr("Too close: cast further out."))
		return
	into = Vector3(hit.x, water_y, hit.z)
	_float_holder.global_position = Vector3(into.x, LookDev.WATER_LEVEL + 0.03, into.z)
	_mark.global_position = _float_holder.global_position + Vector3(0, 1.1, 0)
	_aim_rod(into)
	_cast_now()


## D874: the rod's rest turned toward a new spot on the water (its height and length kept).
func _aim_rod(target: Vector3) -> void:
	if _rod_pivot == null:
		return
	var hand: Vector3 = _rod_pivot.global_position
	var rest_dir: Vector3 = -_rod_rest.z
	var flat := Vector3(target.x - hand.x, 0, target.z - hand.z)
	if flat.length() < 0.1:
		return
	var horiz: float = Vector2(rest_dir.x, rest_dir.z).length()
	var new_dir: Vector3 = flat.normalized() * horiz + Vector3(0, rest_dir.y, 0)
	_rod_rest = Basis.looking_at(new_dir.normalized(), Vector3.UP)


func _process(delta: float) -> void:
	_t += delta
	_pose_rod()
	_keys_look(delta)
	if _float != null and _phase in ["wait", "approach", "nibble"]:
		_float.position.y = sin(_t * 2.4) * 0.025
	_draw_line()
	if _phase == "bite" and _t - _bite_at > BITE_WINDOW:
		_end("late")
	_swim(delta)


## D1001: the shadow swims: how fast it moves sets its beat (quick strokes on its way, slow fins hovering at the bait)
## and how wide its tail sweeps; a sudden dash (a lunge, a bite) beats hardest.
const TURN_MOST: float = deg_to_rad(420.0)  # (D1091: the fastest it turns, a second)


func _swim(delta: float) -> void:
	if _shadow == null or not _shadow.visible or delta <= 0.0:
		_swim_last = Vector3.INF
		return
	var at: Vector3 = _shadow.global_position
	# (D1044, the owner: "the fish shadow's movement looks weird": it turns round smoothly, never in one frame, and only
	# swimming head first beats the tail: drifting back or aside is the slow hovering beat)
	# (D1091, checked frame by frame: it snapped round up to 20° a frame: now a turn eases in and out and never goes
	# faster than TURN_MOST; turning beats the tail too, as a fish turns with a flick of it)
	var turning: float = 0.0
	if not is_nan(_yaw_goal):
		var left: float = angle_difference(_shadow.rotation.y, _yaw_goal)
		var step: float = clampf(left * minf(1.0, delta * 6.0), -TURN_MOST * delta, TURN_MOST * delta)
		_shadow.rotation.y += step
		turning = absf(step) / delta / TURN_MOST
	var head: Vector3 = -_shadow.global_transform.basis.z.normalized()
	var speed: float = 0.0 if _swim_last == Vector3.INF else maxf(0.0, (at - _swim_last).dot(head)) / delta
	_swim_last = at
	_swim_speed = lerpf(_swim_speed, speed, minf(1.0, delta * 6.0))
	var k: float = maxf(0.2, _scale())
	var pace: float = maxf(clampf(_swim_speed / (k * 2.5), 0.0, 1.0), turning * 0.7)  # (0 hovering, 1 swimming hard)
	_swim_phase = fmod(_swim_phase + delta * lerpf(4.0, 15.0, pace), TAU * 100.0)
	var mat := _shadow.material_override as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter(&"phase", _swim_phase)
		mat.set_shader_parameter(&"amp", lerpf(0.035, 0.1, pace))


# --- the fish ---------------------------------------------------------------------------------------------------------

func _approach() -> void:
	if _done:
		return
	_phase = "approach"
	var a: float = _rng.randf() * TAU
	var start: Vector3 = _float.global_position + Vector3(cos(a), 0, sin(a)) * 2.6
	_shadow.global_position = Vector3(start.x, LookDev.WATER_LEVEL + 0.012, start.z)
	_face(_float.global_position, true)
	_shadow.visible = true
	var mat := _shadow.material_override as ShaderMaterial
	mat.set_shader_parameter(&"alpha", 0.0)
	var t := create_tween()
	t.tween_property(mat, "shader_parameter/alpha", lerpf(0.5, 0.85, _night), 0.8)  # (D896: darker at night, against the lit water)
	# (D858: it swims in on a curve, round the bait, its head along its way, then turns to it)
	var centre: Vector3 = _float_holder.global_position
	var sweep: float = _rng.randf_range(0.7, 1.4) * (1.0 if _rng.randf() < 0.5 else -1.0)
	var near_r: float = _scale() * 0.6
	var y: float = _shadow.global_position.y
	# (D1091: its head along its real way (the same curve a moment on): before, the point ahead was on another curve
	# and near the end it slid backwards half a second; the last bit it turns to the bait as it slows)
	var on_curve := func(f: float) -> Vector3:
		var ang: float = a + sweep * f
		var r: float = lerpf(2.6, near_r, f * f * (3.0 - 2.0 * f))
		return centre + Vector3(cos(ang), 0, sin(ang)) * r
	var swim := func(f: float) -> void:
		var at: Vector3 = on_curve.call(f)
		_shadow.global_position = Vector3(at.x, y, at.z)
		_face(on_curve.call(minf(1.0, f + 0.03)) as Vector3 if f < 0.85 else centre)
	var glide := create_tween()
	glide.tween_method(swim, 0.0, 1.0, 2.4)
	glide.finished.connect(func() -> void: _nibble(_rng.randi_range(2, 4), _rng.randf() < 0.35))


func _nibble(left: int, tug: bool) -> void:
	if _done:
		return
	_phase = "nibble"
	if left <= 0:
		_wait_then(_rng.randf_range(0.5, 1.4), _bite)
		return
	# (D1091: each peck waits for the one before to end: two at once fought over the shadow, jumping it 0.8 m a frame)
	var took: float = _peck(0.05)
	_wait_then(took + _rng.randf_range(0.1, 0.6), func() -> void:
		if tug:  # (it grabs the bait and lets go: no "!")
			var took2: float = _peck(0.12)
			_wait_then(took2 + _rng.randf_range(0.2, 0.7), func() -> void: _nibble(left - 1, false))
		else:
			_nibble(left - 1, false))


func _bite() -> void:
	if _done:
		return
	_phase = "bite"
	_bite_at = _t
	_yaw_goal = NAN  # (D1044: the thrashing below turns it itself)
	# (D858: it lunges and takes it: the float yanked under and dragged about, the shadow thrashing, splashes)
	var mouth: Vector3 = _float_holder.global_position
	var lunge := create_tween()
	lunge.tween_property(_shadow, "global_position", Vector3(mouth.x, _shadow.global_position.y, mouth.z), 0.1)
	var t := create_tween()
	t.tween_property(_float, "position:y", -0.3, 0.08)
	_ripple(_float_holder.global_position, 1.3)
	_drops(_float_holder.global_position, 7, 0.8)
	_bite_tw = create_tween().set_loops()
	for k: int in 4:
		var off := Vector3(_rng.randf_range(-0.09, 0.09), -0.3 + _rng.randf_range(-0.05, 0.03), _rng.randf_range(-0.09, 0.09))
		_bite_tw.tween_property(_float, "position", off, 0.09)
		_bite_tw.parallel().tween_property(self, "_rod_pitch", -0.16 + _rng.randf_range(-0.05, 0.05), 0.09)  # (D873: pulled down, jerking)
		_bite_tw.parallel().tween_property(_shadow, "rotation:y", _shadow.rotation.y + (0.25 if k % 2 == 0 else -0.25), 0.09)
	_bite_tw.tween_callback(func() -> void: _ripple(_float_holder.global_position, 0.8))
	_mark.visible = true
	_mark.scale = Vector3.ONE * 0.4
	create_tween().tween_property(_mark, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK)
	if _hint != null:
		_hint.text = tr("Now! Click!")


## D858 (the owner: "the shadow swims in and out when it bites the bait"): it darts in to the bait (the float dips),
## then backs off a little way to one side, and comes round again for the next.
func _peck(depth: float) -> float:
	var centre: Vector3 = _float_holder.global_position
	var y: float = _shadow.global_position.y
	var from_dir: Vector3 = Vector3(_shadow.global_position.x - centre.x, 0, _shadow.global_position.z - centre.z).normalized()
	if from_dir.length() < 0.1:
		from_dir = Vector3.BACK
	var mouth: Vector3 = centre + from_dir * _scale() * 0.32
	var out_dir: Vector3 = from_dir.rotated(Vector3.UP, _rng.randf_range(-0.7, 0.7))
	var out: Vector3 = centre + out_dir * (_scale() * 0.6 + _rng.randf_range(0.35, 0.9))
	var t := create_tween()
	t.tween_property(_shadow, "global_position", Vector3(mouth.x, y, mouth.z), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_float, "position:y", -depth, 0.1)
	t.parallel().tween_property(self, "_rod_pitch", -depth * 0.6, 0.1)  # (D873: the tip nods)
	t.tween_callback(func() -> void:
		_ripple(centre, 0.5)
		_face(out))  # (D1044: it turns away and swims off head first, not backwards)
	t.tween_property(_float, "position:y", 0.0, 0.45)  # (D1091: it turns round first (it slid sideways out as it turned))
	t.parallel().tween_property(self, "_rod_pitch", 0.0, 0.3)
	t.tween_property(_shadow, "global_position", Vector3(out.x, y, out.z), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: _face(centre))  # (and turns back round to the bait)
	return 0.2 + 0.45 + 0.6 + 0.45  # (and its turn back)


# --- the strike -------------------------------------------------------------------------------------------------------

func _strike() -> void:
	if _done:
		return
	if _phase != "bite":
		_end("early")
		return
	_end("perfect" if _t - _bite_at <= PERFECT_WITHIN else "good")


func _end(result: String) -> void:
	if result == "quit":
		quit_asked = true
		if _phase == "idle":  # (D858: waiting to cast: the waiting ends)
			cast_asked.emit(false)
			return
	if _done and result != "quit":
		return
	if _bite_tw != null and _bite_tw.is_valid():
		_bite_tw.kill()
	_done = true
	_phase = "done"
	_mark.visible = false
	if result in ["early", "late", "cancel", "quit"] and _shadow != null and _shadow.visible:  # (it swims off)
		var away: Vector3 = _shadow.global_position + (_shadow.global_position - _float.global_position).normalized() * 3.0
		_face(away)  # (D1091: it swam off backwards, facing the float: now it turns round and goes head first, fading)
		var t := create_tween()
		t.tween_interval(0.25)
		t.tween_property(_shadow, "global_position", Vector3(away.x, _shadow.global_position.y, away.z), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(_shadow.material_override, "shader_parameter/alpha", 0.0, 0.7)
	if result in ["perfect", "good"]:  # (D873: the rod yanked up and held high, the fish fighting, then let down)
		var pull := create_tween()
		pull.tween_property(self, "_rod_pitch", 0.85, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		for k: int in 4:
			pull.tween_property(self, "_rod_pitch", 0.7 if k % 2 == 0 else 0.85, 0.12)
		pull.tween_interval(1.0)
		pull.tween_property(self, "_rod_pitch", 0.15, 0.6).set_trans(Tween.TRANS_SINE)
	elif result in ["early", "late", "cancel"]:
		# (D896, the owner: "when the fish gets away, pull the rod up": the rod lifted high, the line out of the water,
		# the float hanging under its tip until the next cast)
		var lift := create_tween()
		lift.tween_property(self, "_rod_pitch", 0.8, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var from: Vector3 = _float.position
		var reel := func(f: float) -> void:
			var hang: Vector3 = _rod_tip - _float_holder.global_position + Vector3(0, -0.7, 0)
			_float.position = from.lerp(hang, f) + Vector3(0, sin(f * PI) * 0.5, 0)
		var up := create_tween()
		up.tween_method(reel, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_ripple(_float_holder.global_position, 0.8)
		_drops(_float_holder.global_position, 4, 0.5)
	if result in ["perfect", "good"]:
		_ripple(_float_holder.global_position, 1.6)
		_drops(_float_holder.global_position, 8, 0.9)
		_float.position = Vector3(0, -0.3, 0)  # (held under, the fish fighting, until it comes up)
		var fight := create_tween().set_loops(4)
		fight.tween_property(_float, "position:x", 0.08, 0.07)
		fight.tween_property(_float, "position:x", -0.08, 0.07)
		_shadow.visible = false
	if _hint != null:
		_hint.text = "…"
	if not first_person and result != "quit":  # (no view of its own: one round, then gone)
		if _layer != null:
			_layer.visible = false
	finished.emit(result)


## D694: what was on the line comes up out of the water toward the player, hanging from the line under the float,
## swaying, a splash under it.
func show_catch(tex: Texture2D) -> void:
	if not is_inside_tree():
		return
	_catch = Sprite3D.new()
	_catch.texture = tex
	_catch.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_catch.pixel_size = 0.75 / maxf(1.0, float(tex.get_width())) if tex != null else 0.003
	_catch.shaded = false
	_catch.rotation.z = PI * 0.5  # (hung by its mouth: head up)
	add_child(_catch)
	# (D858, the owner: "an animation for the bait and the fish when the player pulls"): a big splash, the fish bursts
	# out of the water, leaps up high, wriggling, and swings in on the line toward the player, the float above it
	var water: Vector3 = _float_holder.global_position
	_catch.global_position = water + Vector3(0, -0.2, 0)
	var lift: Vector3 = _eye.lerp(water, 0.45) + Vector3(0, 0.25, 0) if first_person else water + Vector3(0, 1.0, 0)
	var peak: Vector3 = water.lerp(lift, 0.35) + Vector3(0, 1.4, 0)
	var start: Vector3 = _catch.global_position
	var leap := func(f: float) -> void:  # (along a curve: out of the water, over the top, down to the line's end)
		var a: Vector3 = start.lerp(peak, f)
		var b: Vector3 = peak.lerp(lift, f)
		var at: Vector3 = a.lerp(b, f)
		if _catch != null and is_instance_valid(_catch):
			_catch.global_position = at
		_float.global_position = at + Vector3(0, 0.45, 0)
	var t := create_tween()
	t.tween_method(leap, 0.0, 1.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var wriggle := _catch.create_tween().set_loops(8)
	wriggle.tween_property(_catch, "rotation:z", PI * 0.5 + 0.45, 0.11)
	wriggle.tween_property(_catch, "rotation:z", PI * 0.5 - 0.45, 0.11)
	_ripple(water, 1.8)
	_ripple(water, 1.1)
	_drops(water, 14, 1.3)


## D694: the catch shown (a cast with no view of its own: gone).
func done_showing(after: float = 0.4) -> void:
	if not first_person:
		_leave(after)


## D699: the player pressed Quit (or the rod is spent): the view given back.
func leave() -> void:
	if _layer != null:
		_layer.queue_free()
		_layer = null
	_leave(0.3)


func _leave(after: float) -> void:
	var bye := create_tween()
	bye.tween_interval(after)
	bye.tween_callback(func() -> void:
		if _cam != null and is_instance_valid(_was_cam) and _was_cam.is_inside_tree():
			_was_cam.make_current()
		queue_free())


# --- input: the whole screen is the strike button while the line is in ---------------------------------------------

func _make_screen() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 40
	add_child(_layer)
	var catcher := Control.new()
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(_screen_input)
	_layer.add_child(catcher)
	var panel: UiPanel = UiPanel.make(&"small", Vector4(18, 8, 18, 8))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.position = Vector2(-200, -150)
	panel.custom_minimum_size = Vector2(400, 0)
	_hint = UiStyle.label(tr("Wait for the bite, then click!  (right-click: reel in)"), 11, UiPanel.TEXT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_hint)
	_layer.add_child(panel)
	# D699: Quit, at the top right: the only way out of fishing (Esc too)
	_quit_b = UiStyle.button(tr("Quit fishing"), 12)
	_quit_b.icon = Icons.best("close")
	_quit_b.add_theme_constant_override(&"icon_max_width", 20)
	_quit_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_quit_b.offset_left = -190
	_quit_b.offset_top = 24
	_quit_b.offset_right = -24
	_quit_b.offset_bottom = 68
	_quit_b.pressed.connect(func() -> void: _end("quit"))
	_layer.add_child(_quit_b)
	# D858: Cast (again), at the bottom middle, while the line waits between rounds
	_cast_b = UiStyle.button(tr("Cast"), 13)
	UiStyle.kind(_cast_b, &"primary")
	_cast_b.icon = Icons.best("tool_rod")
	_cast_b.add_theme_constant_override(&"icon_max_width", 22)
	_cast_b.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cast_b.offset_left = -80
	_cast_b.offset_right = 80
	_cast_b.offset_top = -92
	_cast_b.offset_bottom = -52
	_cast_b.visible = false
	_cast_b.pressed.connect(_cast_now)
	_layer.add_child(_cast_b)
	var tip: Label = UiStyle.label(tr("Drag to look around · wheel or pinch to zoom"), 9, Color(UiPanel.TEXT, 0.6))
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tip.position = Vector2(24, 30)
	tip.visible = first_person
	_layer.add_child(tip)


## D858: a click (pressed and let go without moving) strikes, or casts while the line waits; a drag turns the view;
## the wheel zooms; right-click reels in. A bite is struck at the press (its moment counts).
func _screen_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null:
		if mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom(-4.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 4.0)
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _phase == "bite":
					_strike()
					_pressing = false
					return
				_pressing = true
				_dragged = false
				_press_at = mb.position
			elif _pressing:
				_pressing = false
				if not _dragged:
					if _phase == "idle":
						_cast_at_screen(mb.position)  # (D874: where the player clicks on the water)
					elif _phase in ["wait", "approach", "nibble"]:
						_strike()  # (too early)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and _phase in ["wait", "approach", "nibble", "bite"]:
			_end("cancel")
		return
	if e is InputEventMagnifyGesture:  # (D873: a laptop's trackpad: pinch zooms)
		_zoom((1.0 - (e as InputEventMagnifyGesture).factor) * 40.0)
		return
	if e is InputEventPanGesture:  # (D877: two fingers move the view, as the keys do; the pinch zooms)
		var pg := e as InputEventPanGesture
		_turn(-pg.delta.x * 0.03, -pg.delta.y * 0.02)
		return
	var mm := e as InputEventMouseMotion
	if mm != null and (_pressing or (mm.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0):
		if _pressing and not _dragged and mm.position.distance_to(_press_at) < 6.0:
			return
		_dragged = true
		_turn(-mm.relative.x * 0.004, -mm.relative.y * 0.004)


func _turn(d_yaw: float, d_pitch: float) -> void:
	if _cam == null:
		return
	_yaw = clampf(_yaw + d_yaw, -LOOK_YAW, LOOK_YAW)
	_pitch = clampf(_pitch + d_pitch, -LOOK_PITCH, LOOK_PITCH)
	var flat := Vector3(_look_dir.x, 0, _look_dir.z).normalized()
	var down: float = asin(clampf(_look_dir.y, -1.0, 1.0))
	var dir: Vector3 = flat.rotated(Vector3.UP, _yaw)
	var side: Vector3 = dir.cross(Vector3.UP).normalized()
	dir = dir.rotated(side, clampf(down + _pitch, -1.35, 0.6))
	_cam.look_at(_cam.global_position + dir, Vector3.UP)


func _zoom(step: float) -> void:
	if _cam != null:
		_cam.fov = clampf(_cam.fov + step, FOV_MIN, FOV_MAX)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_SPACE:  # (D874: E turns the view now, with Q)
		if _phase == "idle":
			_cast_now()
		else:
			_strike()
		get_viewport().set_input_as_handled()
	elif key.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S, KEY_Q, KEY_E]:
		get_viewport().set_input_as_handled()  # (D874: held, they turn the view: _keys_look)
	elif key.keycode in [KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
		_zoom(-4.0 if key.keycode in [KEY_EQUAL, KEY_KP_ADD] else 4.0)
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ESCAPE:
		_end("quit")
		get_viewport().set_input_as_handled()


# --- pieces -----------------------------------------------------------------------------------------------------------

func _wait_then(seconds: float, then: Callable) -> void:
	var t := create_tween()
	t.tween_interval(seconds)
	t.tween_callback(then)


func _scale() -> float:
	return float(SHADOW_SIZE.get(shadow_size, 0.5)) * _size_jitter


func _face(at: Vector3, now: bool = false) -> void:
	var d: Vector3 = at - _shadow.global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	_yaw_goal = atan2(d.x, d.z) + PI  # (its head, the image's top, is the plane's -Z: turned to face the float)
	if now:  # (D1044: else _swim turns it there smoothly)
		_shadow.rotation.y = _yaw_goal


func _make_shadow() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()  # (D1001: in thin strips along it, so it bends as it swims)
	var k: float = _scale()
	q.size = Vector2(k * 0.6, k * 1.95)  # (long along its swimming way: its body, then its tail)
	q.subdivide_depth = 18
	q.subdivide_width = 2
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = SHADOW_SHADER
	mat.set_shader_parameter(&"shape", _fish_shape())
	mat.set_shader_parameter(&"alpha", 0.0)
	mat.set_shader_parameter(&"half_width", k * 0.3)
	mat.render_priority = 2
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static var _fish: ImageTexture
const SHADOW_SHADER: Shader = preload("res://src/features/waters/fish_shadow.gdshader")
var _swim_phase: float = 0.0
var _swim_speed: float = 0.0
var _swim_last: Vector3 = Vector3.INF
var _yaw_goal: float = NAN  # (D1044: where its head is turning to; NAN: left alone)


## D711 (the owner: "the shadow before looked fine: just add a tail, blurry so it looks real"): the old soft oval (a
## narrower back end), and a forked tail behind it, the whole blurred as a fish seen through water (the head at the
## image's top).
static func _fish_shape() -> ImageTexture:
	if _fish != null:
		return _fish
	var w: int = 64
	var h: int = 128
	var a := PackedFloat32Array()
	a.resize(w * h)
	for y: int in h:
		for x: int in w:
			var u: float = (x - (w - 1) * 0.5) / ((w - 1) * 0.5)
			var v: float = float(y) / (h - 1)
			# (the oval: as before, from the nose to three quarters down, narrower toward its back)
			var bv: float = (v - 0.37) / 0.37
			var tail_end: float = 0.8 if bv > 0.3 else 1.0
			var d: float = Vector2(u / (0.62 * tail_end), bv).length()
			var body: float = clampf(1.0 - smoothstep(0.55, 1.0, d), 0.0, 1.0)
			# (the tail: a fan from the oval's end, forked in the middle)
			var tail: float = 0.0
			if v > 0.68:
				var t: float = (v - 0.68) / 0.32
				var half: float = lerpf(0.1, 0.55, t)
				var notch: float = 0.35 * maxf(0.0, t - 0.4) / 0.6
				if absf(u) < half and absf(u) > notch * (1.0 - absf(u) / maxf(0.01, half)) * 1.4:
					tail = 0.85 * (1.0 - smoothstep(0.75, 1.0, t))
			a[y * w + x] = maxf(body, tail)
	for _pass: int in 2:  # (blurred twice: soft, as through the water)
		var b2 := PackedFloat32Array()
		b2.resize(w * h)
		for y: int in h:
			for x: int in w:
				var sum: float = 0.0
				var n: int = 0
				for dy: int in range(-3, 4):
					for dx: int in range(-3, 4):
						var xx: int = x + dx
						var yy: int = y + dy
						if xx >= 0 and xx < w and yy >= 0 and yy < h:
							sum += a[yy * w + xx]
							n += 1
				b2[y * w + x] = sum / n
		a = b2
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		for x: int in w:
			img.set_pixel(x, y, Color(1, 1, 1, a[y * w + x]))
	_fish = ImageTexture.create_from_image(img)
	return _fish


func _make_float() -> Node3D:
	var root := Node3D.new()
	root.name = "Float"
	for part: Array in [[Color(0.86, 0.16, 0.12), 0.07, 0.0], [Color(0.96, 0.96, 0.92), 0.045, 0.06]]:
		var m := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = float(part[1])
		ball.height = float(part[1]) * 2.0
		m.mesh = ball
		var mat := StandardMaterial3D.new()
		mat.albedo_color = part[0]
		if float(part[2]) > 0.0:  # (D873: its top glows, as a night float's light stick: seen in the dark)
			mat.albedo_color = Color(0.8, 1.0, 0.55)
			mat.emission_enabled = true
			mat.emission = Color(0.6, 1.0, 0.4)
			mat.emission_energy_multiplier = 1.6
		m.material_override = mat
		m.position.y = float(part[2])
		root.add_child(m)
	return root


func _draw_line() -> void:
	if _line == null or _float == null:
		return
	var a: Vector3 = _rod_tip
	var b: Vector3 = _float.global_position + Vector3(0, 0.06, 0)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var prev: Vector3 = a
	for i: int in range(1, 13):  # (a slight sag)
		var f: float = i / 12.0
		var p: Vector3 = a.lerp(b, f) - Vector3(0, sin(f * PI) * 0.35, 0)
		im.surface_add_vertex(prev - global_position)
		im.surface_add_vertex(p - global_position)
		prev = p
	im.surface_end()
	_line.mesh = im


## D873: the rod at the hand: its butt (a darker grip), its tapering length out to the tip, a small lamp at the tip.
func _make_rod(hand: Vector3, tip: Vector3, radius: float, wood: Material) -> void:
	_rod_pivot = Node3D.new()
	add_child(_rod_pivot)
	_rod_pivot.global_position = hand
	_rod_pivot.look_at(tip, Vector3.UP)
	_rod_rest = _rod_pivot.global_basis
	_rod_len = hand.distance_to(tip)
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.35  # (the tip end: thin)
	cyl.bottom_radius = radius
	cyl.height = _rod_len
	body.mesh = cyl
	body.material_override = wood
	body.rotation.x = -PI * 0.5  # (its length along -Z, toward the tip)
	body.position = Vector3(0, 0, -_rod_len * 0.5)
	_rod_pivot.add_child(body)
	var grip := MeshInstance3D.new()
	var gc := CylinderMesh.new()
	gc.top_radius = radius * 1.5
	gc.bottom_radius = radius * 1.6
	gc.height = _rod_len * 0.18
	grip.mesh = gc
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.16, 0.1, 0.07)
	grip.material_override = gm
	grip.rotation.x = -PI * 0.5
	grip.position = Vector3(0, 0, -_rod_len * 0.09)
	_rod_pivot.add_child(grip)
	var lamp := MeshInstance3D.new()  # (a little glowing lamp at the tip, as night anglers clip on)
	var ball := SphereMesh.new()
	ball.radius = radius * 1.4
	ball.height = radius * 2.8
	lamp.mesh = ball
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.albedo_color = Color(1.0, 0.9, 0.55)
	_glow_mat.emission_enabled = true
	_glow_mat.emission = Color(1.0, 0.85, 0.45)
	_glow_mat.emission_energy_multiplier = 2.0
	lamp.material_override = _glow_mat
	lamp.position = Vector3(0, 0, -_rod_len)
	_rod_pivot.add_child(lamp)
	_tip_light = OmniLight3D.new()
	_tip_light.light_color = Color(1.0, 0.82, 0.55)
	_tip_light.omni_range = 4.5
	_tip_light.light_energy = 0.0
	_tip_light.shadow_enabled = false
	_tip_light.position = Vector3(0, 0.05, -_rod_len)
	_rod_pivot.add_child(_tip_light)


## D873: the rod's pose (its rest, raised or dipped by `_rod_pitch`), the tip where the line starts, the lights by the
## night (night_glow: 0 by day, 1 at night).
func _pose_rod() -> void:
	if _rod_pivot == null:
		return
	var side: Vector3 = _rod_rest.x.normalized()
	_rod_pivot.global_basis = _rod_rest.rotated(side, _rod_pitch)
	_rod_tip = _rod_pivot.global_transform * Vector3(0, 0, -_rod_len)
	var night: float = 0.0  # (the place's lights: 0 by day, 1 at night, as the lanterns see it)
	var pl := get_parent() as PlaceBase
	if pl != null and pl.lighting != null and pl.lighting.current != null:
		night = clampf(pl.lighting.current.lantern_glow, 0.0, 1.0)
	# D1000 (the owner: "I don't like this white light fishing at night: it hurts my eyes"): a soft, warm lantern glow
	# instead of a bright white-green one: the float's pool still wide enough for the shadows, much dimmer, amber, and
	# no shine on the water (specular off); the rod tip's light and glow lower too
	if _tip_light != null:
		_tip_light.light_energy = lerpf(0.15, 0.7, night)
		_tip_light.light_specular = 0.0
	if _float_light != null:  # (D896, the owner: "the light clearer on the water so the fish's shadow shows": a wide pool)
		_float_light.light_energy = lerpf(0.0, 0.9, night)
		_float_light.omni_range = lerpf(1.6, 4.2, night)
		_float_light.light_color = Color(1.0, 0.8, 0.55)
		_float_light.light_specular = 0.0
	_night = night
	if _glow_mat != null:
		_glow_mat.emission_energy_multiplier = lerpf(0.6, 1.3, night)


## D874 (the owner: "the keys that move the camera should work too"): held, A / D / Q / E and the arrows turn the
## view, W / S tilt it, as the world's camera keys do.
func _keys_look(delta: float) -> void:
	if _cam == null:
		return
	var turn: float = 0.0
	var tilt: float = 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_Q) or Input.is_physical_key_pressed(KEY_LEFT):
		turn += 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_RIGHT):
		turn -= 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		tilt += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		tilt -= 1.0
	if turn != 0.0 or tilt != 0.0:
		_turn(turn * 1.3 * delta, tilt * 0.8 * delta)


## D873: the rod swung to `pitch` (radians: + raised), over `time`.
func _rod_to(pitch: float, time: float, trans: Tween.TransitionType = Tween.TRANS_SINE) -> Tween:
	var tw := create_tween()
	tw.tween_property(self, "_rod_pitch", pitch, time).set_trans(trans).set_ease(Tween.EASE_OUT)
	return tw


func _stick(a: Vector3, b: Vector3, radius: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.5
	cyl.bottom_radius = radius
	cyl.height = a.distance_to(b)
	m.mesh = cyl
	m.material_override = mat
	add_child(m)
	m.global_position = (a + b) * 0.5
	var up: Vector3 = (b - a).normalized()
	var side: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	m.global_basis = Basis(side, up, side.cross(up)).orthonormalized()


## D858: water drops thrown up from a splash, falling back.
func _drops(at: Vector3, n: int, power: float) -> void:
	if not is_inside_tree():
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.93, 1.0, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ball := SphereMesh.new()
	ball.radius = 0.035
	ball.height = 0.07
	ball.radial_segments = 6
	ball.rings = 3
	for k: int in n:
		var d := MeshInstance3D.new()
		d.mesh = ball
		d.material_override = mat
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(d)
		var base := Vector3(at.x, LookDev.WATER_LEVEL + 0.02, at.z)
		d.global_position = base
		var ang: float = _rng.randf() * TAU
		var out: Vector3 = Vector3(cos(ang), 0, sin(ang)) * _rng.randf_range(0.15, 0.55) * power
		var up: float = _rng.randf_range(0.35, 0.9) * power
		var time: float = _rng.randf_range(0.45, 0.7)
		var fall := func(f: float) -> void:
			d.global_position = base + out * f + Vector3(0, up * 4.0 * f * (1.0 - f), 0)
		var tw := d.create_tween()
		tw.tween_method(fall, 0.0, 1.0, time)
		tw.tween_callback(d.queue_free)


func _ripple(at: Vector3, size: float) -> void:
	var m := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.0
	m.mesh = ring
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	add_child(m)
	m.global_position = Vector3(at.x, LookDev.WATER_LEVEL + 0.02, at.z)
	m.scale = Vector3(0.1, 0.02, 0.1)
	var t := m.create_tween()
	t.tween_property(m, "scale", Vector3(size, 0.02, size), 0.9).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.9)
	t.tween_callback(m.queue_free)
