extends "res://tests/test_case.gd"
## 3D characters (D21, D22): the CC0 placeholders with our toon look, a painted
## face plane, idle and walk, walking paths, customers by day and spirits by night.


func _character(path: String, shown: MarketCharacter.Shown = MarketCharacter.Shown.ALWAYS) -> MarketCharacter:
	var character := MarketCharacter.new()
	character.model_scene = load(path) as PackedScene
	character.shown = shown
	tree.root.add_child(character)
	return character


func test_placeholders_are_rigged_with_idle_walk_and_a_face() -> void:
	for path: String in [LookDev.CUSTOMER, LookDev.SPIRIT_FOX]:
		var character := _character(path)
		var label: String = path.get_file()
		assert_true(character.model != null, "%s loads" % label)
		assert_eq(character.model.find_children("*", "Skeleton3D", true, false).size(), 1, "%s has a skeleton" % label)
		assert_true(character.player != null and character.animation_tree != null, "%s is animated" % label)
		for animation_name: StringName in [&"idle", &"walk"]:
			assert_true(character.player.has_animation(animation_name), "%s: %s" % [label, animation_name])
			assert_eq(character.player.get_animation(animation_name).loop_mode, Animation.LOOP_LINEAR, "%s loops" % animation_name)
		assert_eq(character._faces.size(), 1, "%s: one painted face plane" % label)
		assert_eq(character._faces[0].cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "the face casts no shadow")
		character.free()


func test_placeholders_within_budget() -> void:
	# asset-pipeline 6.2: customer 3-6k, spirit 3-8k (outline shells not counted)
	for entry: Array in [[LookDev.CUSTOMER, 6000], [LookDev.SPIRIT_FOX, 8000]]:
		var model: Node3D = (load(entry[0]) as PackedScene).instantiate()
		var triangles: int = 0
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (node as MeshInstance3D).mesh
			for surface: int in mesh.get_surface_count():
				var material: Material = mesh.surface_get_material(surface)
				if material != null and ToonMaterials.parse(material.resource_name).outline:
					continue
				triangles += (mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		assert_true(triangles <= entry[1], "%s: %d triangles, budget %d" % [(entry[0] as String).get_file(), triangles, entry[1]])
		model.free()


func test_expressions_and_blinking() -> void:
	var character := _character(LookDev.CUSTOMER)
	var face: MeshInstance3D = character._faces[0]
	character.set_expression(MarketCharacter.FaceExpression.HAPPY)
	assert_eq(int(face.get_instance_shader_parameter(&"expression")), MarketCharacter.FaceExpression.HAPPY)
	character._blink_in = 0.0
	character._update_blink(0.01)
	assert_eq(int(face.get_instance_shader_parameter(&"expression")), MarketCharacter.FaceExpression.BLINK, "blinks")
	character._update_blink(MarketCharacter.BLINK_SECONDS + 0.01)
	assert_eq(int(face.get_instance_shader_parameter(&"expression")), MarketCharacter.FaceExpression.HAPPY, "back to happy")
	assert_true(character._blink_in >= MarketCharacter.BLINK_EVERY.x, "next blink in a few seconds")
	character.free()


func test_walks_its_path_then_waits() -> void:
	var character := _character(LookDev.CUSTOMER)
	character.pause_seconds = 1.0
	character.position = Vector3.ZERO
	character.walk(PackedVector3Array([Vector3(1, 0, 0)]))
	character._wait = 0.0
	character._process(0.5)
	assert_eq(character.state, &"walk")
	assert_near(character.position.x, character.walk_speed * 0.5, 0.001, "moves at walking pace")
	for i: int in 20:
		character._process(0.25)
	assert_near(character.position.x, 1.0, 0.001, "arrives")
	character._process(0.1)
	assert_eq(character.state, &"idle", "waits at the point")
	character.free()


func test_customers_by_day_spirits_by_night() -> void:
	var lighting := DayLighting.new()
	lighting.fixed_hour = 13.0
	tree.root.add_child(lighting)
	var customer := _character(LookDev.CUSTOMER, MarketCharacter.Shown.DAY)
	var spirit := _character(LookDev.SPIRIT_FOX, MarketCharacter.Shown.NIGHT)
	for character: MarketCharacter in [customer, spirit]:
		character.lighting = lighting
		character.snap_presence()
	assert_true(customer.visible and not spirit.visible, "day: the customer, no spirit")
	lighting.fixed_hour = 22.0
	lighting.apply_now()
	for character: MarketCharacter in [customer, spirit]:
		character._process(1.0)
	assert_true(spirit.visible and not customer.visible, "night: the spirit, no customer")
	for node: Node in [customer, spirit, lighting]:
		node.free()


func test_chibi_proportions_scale_the_head() -> void:
	var character := MarketCharacter.new()
	character.model_scene = load(LookDev.CUSTOMER) as PackedScene
	character.proportions = LookDev._placeholder_chibi(&"Head", 1.35, ["thigh_l", "thigh_r"], 0.85, &"pelvis")
	tree.root.add_child(character)
	var skeleton := character.model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var head: int = skeleton.find_bone("Head")
	assert_true(head >= 0, "the placeholder skeleton has a Head bone")
	assert_true(character.proportions.get_parent() == skeleton, "the modifier sits on the skeleton")
	var pelvis: int = skeleton.find_bone("pelvis")
	var hips_before: float = skeleton.get_bone_pose_position(pelvis).length()
	character.proportions._process_modification_with_delta(0.0)
	assert_near(skeleton.get_bone_pose_scale(head).x, 1.35, 0.001, "the head is bigger")
	assert_near(skeleton.get_bone_pose_scale(skeleton.find_bone("thigh_l")).x, 0.85, 0.001, "the legs are shorter")
	assert_true(skeleton.get_bone_pose_position(pelvis).length() != hips_before, "the hips come down with the legs")
	character.free()
