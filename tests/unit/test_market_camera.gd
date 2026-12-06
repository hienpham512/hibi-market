extends "res://tests/test_case.gd"
## MarketCamera: zoom, 4-corner turns, pan relative to the view, map bounds.

var cam: MarketCamera


func before_each() -> void:
	cam = MarketCamera.new()
	cam.input_enabled = false
	tree.root.add_child(cam)


func after_each() -> void:
	cam.free()


func test_limits_come_from_data() -> void:
	assert_true(cam.limits != null)
	assert_true(cam.limits.min_distance < cam.limits.max_distance)
	assert_near(cam.camera.fov, cam.limits.fov, 0.01)


func test_zoom_is_clamped() -> void:
	cam.zoom_by(-100)
	cam.snap()
	assert_near(cam.zoom(), 0.0, 0.001)
	assert_near(cam.distance(), cam.limits.min_distance, 0.001)
	cam.zoom_by(100)
	cam.snap()
	assert_near(cam.distance(), cam.limits.max_distance, 0.001)


func test_closer_is_a_little_flatter_never_level() -> void:
	cam.target_zoom = 0.0
	cam.snap()
	var near_pitch: float = cam.pitch()
	cam.target_zoom = 1.0
	cam.snap()
	assert_true(near_pitch < cam.pitch())
	assert_true(near_pitch >= 20.0, "never level with the ground")


func test_turns_step_through_four_corners() -> void:
	var seen: Array[int] = []
	cam.turned.connect(func(c: int) -> void: seen.append(c))
	for i: int in 4:
		cam.turn(1)
	assert_eq(seen, [1, 2, 3, 0] as Array[int])
	cam.turn(-1)
	assert_eq(cam.corner, 3)
	cam.snap()
	assert_near(cam.yaw(), MarketCamera.DEFAULT_YAW + 3.0 * PI / 2.0, 0.001)


func test_camera_looks_at_the_pivot_from_its_corner() -> void:
	cam.snap()
	var offset: Vector3 = cam.camera.global_position - cam.global_position
	assert_true(offset.x > 0.0 and offset.z > 0.0 and offset.y > 0.0, "corner 0 sits at +X +Z, above")
	var forward: Vector3 = -cam.camera.global_transform.basis.z
	assert_near(forward.dot(-offset.normalized()), 1.0, 0.001, "looking at the pivot")


func test_pan_follows_the_view_direction() -> void:
	cam.target_position = Vector3.ZERO
	cam.snap()
	cam.pan_by(Vector2(1, 0))  # screen right
	var right: Vector3 = cam.target_position
	var screen_right: Vector3 = cam.camera.global_transform.basis.x
	assert_near(right.normalized().dot(Vector3(screen_right.x, 0, screen_right.z).normalized()), 1.0, 0.001)
	cam.turn(1)
	cam.snap()
	cam.target_position = Vector3.ZERO
	cam.pan_by(Vector2(0, -1))  # screen up = away from the camera
	var away: Vector3 = cam.target_position
	var to_camera: Vector3 = cam.camera.global_position - cam.global_position
	assert_true(away.dot(Vector3(to_camera.x, 0, to_camera.z)) < 0.0, "panning up moves away from the camera")


func test_pan_stays_inside_the_map() -> void:
	cam.pan_by(Vector2(1000, 1000))
	var b: Rect2 = cam.limits.bounds
	assert_true(cam.target_position.x <= b.end.x + 0.001 and cam.target_position.z <= b.end.y + 0.001)
	assert_true(cam.target_position.x >= b.position.x - 0.001 and cam.target_position.z >= b.position.y - 0.001)


func test_easing_moves_toward_the_target() -> void:
	cam.target_zoom = 0.0
	cam.snap()
	cam.target_zoom = 1.0
	cam._process(0.05)
	assert_true(cam.zoom() > 0.0 and cam.zoom() < 1.0, "eased, not jumped: %s" % cam.zoom())


func test_input_actions_are_registered() -> void:
	for action: StringName in MarketCamera.ACTIONS:
		assert_true(InputMap.has_action(action), String(action))
