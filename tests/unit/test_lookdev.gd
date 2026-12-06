extends "res://tests/test_case.gd"
## The look-dev scene and the day lighting it drives.


func test_merge_points_makes_one_light_per_lantern() -> void:
	var points: Array[Vector3] = [Vector3(0, 1, 0), Vector3(0.2, 1, 0), Vector3(-0.2, 1, 0.1), Vector3(5, 1, 0)]
	var merged: Array[Vector3] = LookDev.merge_points(points, 0.8)
	assert_eq(merged.size(), 2)
	assert_near(merged[0].x, 0.0, 0.001)


func test_crossed_quads_for_grass() -> void:
	var mesh: ArrayMesh = LookDev._crossed_quads(Vector2(1, 1))
	assert_eq(mesh.get_surface_count(), 1)
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_eq(vertices.size(), 12, "two quads, two triangles each")


func test_scene_builds_with_camera_lighting_and_lanterns() -> void:
	var scene := load("res://src/features/lookdev/lookdev.tscn") as PackedScene
	var lookdev: LookDev = scene.instantiate()
	tree.root.add_child(lookdev)
	await tree.process_frame
	assert_true(lookdev.camera != null and lookdev.camera.camera.current)
	assert_true(lookdev.lighting != null)
	assert_eq(lookdev.lighting._lanterns.size(), 3, "the stall's lantern and two stone lanterns")
	assert_true(lookdev.lighting._lanterns.size() <= DayLighting.MAX_LANTERN_LIGHTS)
	assert_true(lookdev.find_child("Grass", true, false) != null)
	lookdev.queue_free()
	await tree.process_frame


func test_day_and_night_lighting_change_the_scene() -> void:
	var scene := load("res://src/features/lookdev/lookdev.tscn") as PackedScene
	var lookdev: LookDev = scene.instantiate()
	tree.root.add_child(lookdev)
	await tree.process_frame
	lookdev.set_hour(13.0)
	var day_energy: float = lookdev.sun.light_energy
	var lantern: OmniLight3D = lookdev.lighting._lanterns[0]
	assert_near(lantern.light_energy, 0.0, 0.01, "lanterns off by day")
	assert_near(lookdev.lighting.current.lantern_glow, 0.0, 0.01, "night glow off")
	lookdev.set_hour(22.0)
	assert_true(lookdev.sun.light_energy < day_energy, "the moon is dimmer than the sun")
	assert_true(lantern.light_energy > 0.5, "lanterns lit at night")
	assert_near(lookdev.lighting.current.lantern_glow, 1.0, 0.01, "night glow on")
	lookdev.queue_free()
	await tree.process_frame


func test_sun_keeps_to_the_top_left_when_the_camera_turns() -> void:
	var lighting := DayLighting.new()
	var sun := DirectionalLight3D.new()
	lighting.sun = sun
	lighting.fixed_hour = 13.0
	tree.root.add_child(sun)
	tree.root.add_child(lighting)
	lighting.camera_yaw = MarketCamera.DEFAULT_YAW
	lighting.apply_now()
	var first: float = sun.rotation.y
	lighting.camera_yaw = MarketCamera.DEFAULT_YAW + PI / 2.0
	lighting.apply_now()
	assert_near(angle_difference(first, sun.rotation.y), PI / 2.0, 0.001, "turned with the camera")
	lighting.follow_camera = false
	lighting.apply_now()
	assert_near(sun.rotation.y, first, 0.001, "fixed in the world when not following")
	lighting.free()
	sun.free()
