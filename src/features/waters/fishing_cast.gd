class_name FishingCast
extends Node3D
## D665 (the owner: "fishing like Hibi Town, with fish shadows; for the player fishing is the fun part"): the player's
## line in the water, played out in the world:
##   1. the float lands with a ripple and bobs; after a while a dark shadow (its size from cast_line: bigger is rarer
##      more often, any size can be anything) fades in nearby and glides to it,
##   2. it nibbles a few times (a small dip and a ripple: striking then is too early), sometimes tugs and lets go,
##   3. then it bites: the float goes under and "!" shows; click (or Space / E) within the moment to strike.
## finished(result): "perfect" (struck at once), "good", "early", "late", "cancel" (right-click: the line in) or "quit".
## Display and timing only: what was on the line was chosen by the rules at the cast; the strike goes to them.
## D699 (the owner: "in fishing mode, a Quit button; only quit when it's clicked, otherwise stay, even after a catch";
## "the shadows of different sizes, even giant; the shadow needs a tail; the float looks like it floats in the air"):
## one cast is one round; next_round() casts again with the view kept; leave() gives the view back. The float sits in a
## holder on the water's surface (it bobbed round the cast's own height before); the shadow is a fish (body, fins, a
## forked tail), each a little bigger or smaller than its size, and a giant one for the greatest.

signal finished(result: String)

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


func _ready() -> void:
	_rng.randomize()
	var dir: Vector3 = Vector3(into.x - stand.x, 0, into.z - stand.z)
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
	var hand: Vector3 = stand + Vector3(0, 0.8, 0)
	_rod_tip = hand + dir * 1.7 + Vector3(0, 1.2, 0)
	if first_person:  # (the eyes a step back on the shore; the rod from the bottom right of the view out over the water)
		var side: Vector3 = dir.cross(Vector3.UP).normalized()
		# (D699: the eyes above the shore's reeds, as if on the bank, looking down at the float)
		_eye = stand + Vector3(0, 2.3, 0) - dir * 0.2
		hand = _eye + dir * 0.55 + side * 0.3 - Vector3(0, 0.6, 0)
		_rod_tip = hand + dir * 1.9 - side * 0.12 + Vector3(0, 0.35, 0)  # (its tip in view, above the float)
		_was_cam = get_viewport().get_camera_3d()
		_cam = Camera3D.new()
		_cam.fov = 62.0
		_cam.near = 0.3  # (a reed leaf right by the eyes is not drawn)
		add_child(_cam)
		_cam.global_position = _eye
		_cam.look_at(Vector3(into.x, LookDev.WATER_LEVEL + 0.35, into.z), Vector3.UP)
		_cam.make_current()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.28, 0.15)
	_stick(hand, _rod_tip, 0.016 if first_person else 0.028, wood)
	_float_holder = Node3D.new()
	add_child(_float_holder)
	_float_holder.global_position = Vector3(into.x, LookDev.WATER_LEVEL + 0.03, into.z)
	_float = _make_float()
	_float_holder.add_child(_float)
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
	_float.position = Vector3.ZERO
	_mark.visible = false
	if _hint != null:
		_hint.text = tr("Wait for the bite, then click!  (right-click: reel in)")
	_ripple(_float_holder.global_position, 0.9)
	_wait_then(_rng.randf_range(1.6, 4.0), _approach)


## D699: cast again (the view kept): the next fish's shadow size.
func next_round(size: String) -> void:
	shadow_size = size
	_start_round()


## D699: a word on the screen between rounds ("Too early: it swam off.").
func say(text: String) -> void:
	if _hint != null:
		_hint.text = text


func _process(delta: float) -> void:
	_t += delta
	if _float != null and _phase in ["wait", "approach", "nibble"]:
		_float.position.y = sin(_t * 2.4) * 0.025
	_draw_line()
	if _phase == "bite" and _t - _bite_at > BITE_WINDOW:
		_end("late")
	if _shadow != null and _shadow.visible and _phase in ["approach", "nibble"]:  # (its tail sways as it swims)
		_shadow.rotation.y += sin(_t * 7.0) * 0.004


# --- the fish ---------------------------------------------------------------------------------------------------------

func _approach() -> void:
	if _done:
		return
	_phase = "approach"
	var a: float = _rng.randf() * TAU
	var start: Vector3 = _float.global_position + Vector3(cos(a), 0, sin(a)) * 2.6
	_shadow.global_position = Vector3(start.x, LookDev.WATER_LEVEL + 0.012, start.z)
	_face(_float.global_position)
	_shadow.visible = true
	var mat := _shadow.material_override as StandardMaterial3D
	mat.albedo_color.a = 0.0
	var t := create_tween()
	t.tween_property(mat, "albedo_color:a", 0.5, 0.8)
	var near: Vector3 = _float.global_position + (start - _float.global_position).normalized() * _scale() * 0.55
	var glide := create_tween()
	glide.tween_property(_shadow, "global_position", Vector3(near.x, _shadow.global_position.y, near.z), 2.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	glide.finished.connect(func() -> void: _nibble(_rng.randi_range(1, 3), _rng.randf() < 0.3))


func _nibble(left: int, tug: bool) -> void:
	if _done:
		return
	_phase = "nibble"
	if left <= 0:
		_wait_then(_rng.randf_range(0.5, 1.4), _bite)
		return
	_peck(0.05)
	_wait_then(_rng.randf_range(0.7, 1.4), func() -> void:
		if tug:  # (it grabs the bait and lets go: no "!")
			_peck(0.12)
			_wait_then(_rng.randf_range(0.9, 1.5), func() -> void: _nibble(left - 1, false))
		else:
			_nibble(left - 1, false))


func _bite() -> void:
	if _done:
		return
	_phase = "bite"
	_bite_at = _t
	var t := create_tween()
	t.tween_property(_float, "position:y", -0.22, 0.08)
	_ripple(_float.global_position, 1.3)
	_mark.visible = true
	_mark.scale = Vector3.ONE * 0.4
	create_tween().tween_property(_mark, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK)
	if _hint != null:
		_hint.text = tr("Now! Click!")


func _peck(depth: float) -> void:
	var mouth: Vector3 = _float.global_position + (_shadow.global_position - _float.global_position).normalized() * _scale() * 0.35
	var back: Vector3 = _shadow.global_position
	var t := create_tween()
	t.tween_property(_shadow, "global_position", Vector3(mouth.x, back.y, mouth.z), 0.12)
	t.parallel().tween_property(_float, "position:y", -depth, 0.1)
	t.tween_property(_shadow, "global_position", back, 0.35).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(_float, "position:y", 0.0, 0.3)
	_ripple(_float.global_position, 0.5)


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
	if _done and result != "quit":
		return
	_done = true
	_phase = "done"
	_mark.visible = false
	if result in ["early", "late", "cancel", "quit"] and _shadow != null and _shadow.visible:  # (it swims off)
		var away: Vector3 = _shadow.global_position + (_shadow.global_position - _float.global_position).normalized() * 3.0
		var t := create_tween()
		t.tween_property(_shadow, "global_position", Vector3(away.x, _shadow.global_position.y, away.z), 0.6)
		t.parallel().tween_property(_shadow.material_override, "albedo_color:a", 0.0, 0.6)
	elif result in ["perfect", "good"]:
		_ripple(_float.global_position, 1.6)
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
	_catch.global_position = _float.global_position
	var lift: Vector3 = _eye.lerp(_float.global_position, 0.45) + Vector3(0, 0.25, 0) if first_person else _float.global_position + Vector3(0, 1.0, 0)
	var t := create_tween()
	t.tween_property(_catch, "global_position", lift, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_float, "global_position", lift + Vector3(0, 0.45, 0), 0.7)
	var sway := _catch.create_tween().set_loops(5)
	sway.tween_property(_catch, "rotation:z", PI * 0.5 + 0.3, 0.22)
	sway.tween_property(_catch, "rotation:z", PI * 0.5 - 0.3, 0.22)
	_ripple(_float_holder.global_position, 1.8)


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
	catcher.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_strike()
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				_end("cancel"))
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


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode in [KEY_SPACE, KEY_E]:
		_strike()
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


func _face(at: Vector3) -> void:
	var d: Vector3 = at - _shadow.global_position
	_shadow.rotation.y = atan2(d.x, d.z) + PI  # (its head, the image's top, is the plane's -Z: turned to face the float)


func _make_shadow() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	var k: float = _scale()
	q.size = Vector2(k * 0.6, k * 1.95)  # (long along its swimming way: its body, then its tail)
	q.orientation = PlaneMesh.FACE_Y
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _fish_shape()
	mat.albedo_color = Color(0.03, 0.08, 0.12, 0.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.render_priority = 2
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static var _fish: ImageTexture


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
