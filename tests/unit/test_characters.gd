extends "res://tests/test_case.gd"
## 3D characters (D21, D22, D36, D39): the round customers and kitsune built from the
## owner's references, the fox form, painted face planes, idle and walk, paths,
## customers by day, spirits by night, shape-shifting.


func _character(path: String, shown: MarketCharacter.Shown = MarketCharacter.Shown.ALWAYS) -> MarketCharacter:
	var character := MarketCharacter.new()
	character.model_scene = load(path) as PackedScene
	character.shown = shown
	tree.root.add_child(character)
	return character


func test_placeholders_are_rigged_with_idle_walk_and_a_face() -> void:
	for path: String in [LookDev.CUSTOMER, LookDev.CUSTOMER_MALE, LookDev.SPIRIT_FOX, LookDev.SPIRIT_FOX_ANIMAL]:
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
	# asset-pipeline 6.2: customer 3-6k, spirit 3-8k. A dressed character counts its
	# whole body (always shown: clothes and hair are worn over it), the biggest hairstyle and the biggest outfit.
	# The dressed base body: 8000 (D41, pending the owner's yes), since the body under the clothes now draws too.
	for entry: Array in [[LookDev.CUSTOMER, 6000], [LookDev.CUSTOMER_MALE, 6000], [LookDev.SPIRIT_FOX, 8000], [LookDev.SPIRIT_FOX_ANIMAL, 8000], [BODY_BASE, 8000]]:
		var model: Node3D = (load(entry[0]) as PackedScene).instantiate()
		var always: int = 0
		var biggest_hair: int = 0
		var body: Dictionary = {}
		var outfits: Dictionary = {}
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var name: String = node.name
			var count: int = _triangles((node as MeshInstance3D).mesh)
			if name.begins_with("Hair_"):
				biggest_hair = maxi(biggest_hair, count)
			elif name.begins_with("Body_"):
				body[name.trim_prefix("Body_")] = count
			elif name.begins_with("Outfit_"):
				outfits[name] = count
			else:
				always += count
		var dressed: int = 0
		for look: String in outfits:
			dressed = maxi(dressed, outfits[look])
		for part: String in body:
			dressed += body[part]
		var triangles: int = always + biggest_hair + dressed
		assert_true(triangles <= entry[1], "%s: %d triangles, budget %d" % [(entry[0] as String).get_file(), triangles, entry[1]])
		model.free()


func _triangles(mesh: Mesh) -> int:
	var count: int = 0
	for surface: int in mesh.get_surface_count():
		count += (mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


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
	assert_near(character.position.x, character.walk_speed * character.pace * 0.5, 0.001, "moves at walking pace (D402: × its pace)")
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


func test_spirit_turns_into_its_animal_form() -> void:
	var spirit := MarketCharacter.new()
	spirit.model_scene = load(LookDev.SPIRIT_FOX) as PackedScene
	spirit.animal_scene = load(LookDev.SPIRIT_FOX_ANIMAL) as PackedScene
	tree.root.add_child(spirit)
	var human: Node3D = spirit.model
	assert_false(spirit.animal)
	spirit.transform_to(true)
	spirit._process(MarketCharacter.TRANSFORM_SECONDS * 0.25)
	assert_true(spirit.model == human, "still the human form while it shrinks away")
	spirit._process(MarketCharacter.TRANSFORM_SECONDS * 0.5)
	assert_true(spirit.model != human and spirit.animal, "now the fox")
	assert_false(human.visible, "the human form is hidden")
	assert_true(spirit.player.has_animation(&"walk"), "the fox walks too")
	spirit.transform_to(false, true)
	assert_true(spirit.model == human and human.visible, "back to human at once")
	spirit.free()


func test_spirit_walks_as_a_fox_and_stops_as_a_human() -> void:
	var spirit := MarketCharacter.new()
	spirit.model_scene = load(LookDev.SPIRIT_FOX) as PackedScene
	spirit.animal_scene = load(LookDev.SPIRIT_FOX_ANIMAL) as PackedScene
	spirit.walk_as_animal = true
	tree.root.add_child(spirit)
	spirit.position = Vector3.ZERO
	spirit.walk(PackedVector3Array([Vector3(3, 0, 0)]))
	spirit._wait = 0.0
	spirit._process(0.1)
	assert_true(spirit.animal, "walks as the fox")
	for i: int in 40:
		spirit._process(0.25)
	assert_false(spirit.animal, "takes its human shape when it stops")
	spirit.free()


const BODY_BASE: String = "res://assets/models/char_body_base.glb"


func test_body_base_has_hibi_town_actions() -> void:
	var character := _character(BODY_BASE)
	for name: StringName in [&"idle", &"walk", &"sit", &"sit_ground", &"eat", &"drink", &"clap", &"pray", &"wave", &"dance", &"cheer", &"laugh", &"cry"]:
		assert_true(character.player.has_animation(name), "the base body plays %s" % name)
	assert_eq(character._faces.size(), 1, "its painted face")
	character.free()


func test_actions_play_while_standing_and_end_when_walking() -> void:
	var character := _character(BODY_BASE)
	character.play_action(&"wave")
	character._process(0.1)
	assert_eq(character.state, &"wave", "waves")
	assert_eq(character.expression, MarketCharacter.FaceExpression.HAPPY, "with a happy face")
	character.walk_in_place = true
	character._process(0.1)
	assert_eq(character.state, &"walk", "walking wins over the action")
	character.walk_in_place = false
	character.stop_action()
	character._process(0.1)
	assert_eq(character.state, &"idle")
	assert_eq(character.expression, MarketCharacter.FaceExpression.NEUTRAL)
	character.free()


func test_body_base_has_hibi_town_hairstyles() -> void:
	var character := _character(BODY_BASE)
	var styles: PackedStringArray = character.hairstyles()
	assert_true(styles.size() >= 20, "Hibi Town's hairstyles (%d)" % styles.size())
	character.hair = "bob"
	var shown: int = 0
	for node: Node in character.model.find_children("Hair_*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).visible:
			shown += 1
			assert_eq(String(node.name), "Hair_bob")
	assert_eq(shown, 1, "only the hairstyle it wears shows")
	character.free()


func test_body_base_wears_old_japanese_outfits() -> void:
	var character := _character(BODY_BASE)
	var looks: PackedStringArray = character.outfits()
	for name: String in ["kimono", "hakama", "happi"]:
		assert_true(looks.has(name), "wears a %s" % name)
	character.hair = "bun"
	character.outfit = "kimono"
	for node: Node in character.model.find_children("Outfit_*", "MeshInstance3D", true, false):
		assert_eq((node as MeshInstance3D).visible, String(node.name).begins_with("Outfit_kimono__"), "only the kimono shows")
	for node: Node in character.model.find_children("Body_*", "MeshInstance3D", true, false):
		assert_true((node as MeshInstance3D).visible, "the whole body stays under the clothes and hair (%s)" % node.name)
	character.outfit = ""
	character.hair = ""
	for node: Node in character.model.find_children("Body_*", "MeshInstance3D", true, false):
		assert_true((node as MeshInstance3D).visible, "undressed, the whole body shows")
	character.free()


## D238: every character picture is imported at most 512 px (process/size_limit), so a new or re-exported character
## doesn't come back at 1024 (four times the memory, slower to load).
func test_character_textures_import_at_512() -> void:
	var root := "res://assets/models/characters"
	var checked: int = 0
	for folder: String in DirAccess.get_directories_at(root):
		for file: String in DirAccess.get_files_at(root.path_join(folder)):
			if not file.ends_with(".png.import"):
				continue
			var config := ConfigFile.new()
			assert_eq(config.load(root.path_join(folder).path_join(file)), OK, "reads %s" % file)
			assert_eq(int(config.get_value("params", "process/size_limit", 0)), 512, "%s/%s imports at 512 px" % [folder, file])
			checked += 1
	assert_true(checked > 0, "found the characters' pictures")
