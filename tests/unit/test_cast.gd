extends "res://tests/test_case.gd"
## The fixed cast's character data (data/characters/<id>.tres, written by tools/blender/cast_character.py).

## docs/cast.md proportion classes: game height in metres.
const CLASS_HEIGHTS: Dictionary = {&"small_child": 0.85, &"child": 1.0, &"teen": 1.2, &"adult": 1.35,
	&"big_adult": 1.45, &"tall": 1.5, &"elder": 1.2, &"tall_elder": 1.3, &"helper": 0.55, &"pet": 0.6, &"animal": 0.85}


func test_every_day_customer_has_data() -> void:
	var cast: Array[CastCharacterData] = CastTest.load_cast()
	var day: int = 0
	for data: CastCharacterData in cast:
		if String(data.id).begins_with("c"):
			day += 1
	assert_eq(day, 24, "the 24 day customers (docs/cast.md)")


func test_data_is_complete_and_at_its_class_height() -> void:
	for data: CastCharacterData in CastTest.load_cast():
		var id := String(data.id)
		assert_true(data.model != null, "%s has a model" % id)
		assert_true(data.face_atlas != null or data.keeps_model_face, "%s has its own face" % id)
		assert_true(not data.display_name.is_empty(), "%s has a name" % id)
		if data.proportion_class == &"object":  # (an object spirit: its own height, OBJECTS in cast_character.py)
			assert_true(data.height_m >= 0.2 and data.height_m < 2.0, "%s has a sane height" % id)
		else:
			assert_true(CLASS_HEIGHTS.has(data.proportion_class), "%s has a known class" % id)
			assert_true(is_equal_approx(data.height_m, CLASS_HEIGHTS.get(data.proportion_class, -1.0)),
				"%s is its class height" % id)
		assert_true(data.head_scale >= 0.849 and data.head_scale <= 1.151, "%s head within +-15%%" % id)
		assert_true(data.walk_speed_m_s > 0.2 and data.walk_speed_m_s < 1.2, "%s walks at a sane speed" % id)


func test_models_carry_the_shared_animations() -> void:
	for data: CastCharacterData in CastTest.load_cast():
		var model: Node = data.model.instantiate()
		if AnimalMotion.player_of(model) != null:  # (the owner, 12 Dec: a skinned animal with its own keyed actions)
			var ap: AnimationPlayer = AnimalMotion.player_of(model)
			for anim: String in ["idle", "walk", "eat", "sleep"]:
				assert_true(ap.has_animation(anim), "%s has %s" % [data.id, anim])
			assert_true(not model.find_children("*", "Skeleton3D", true, false).is_empty(), "%s has a skeleton" % data.id)
			model.free()
			continue
		if AnimalMotion.has_parts(model):  # (polish-04 #22: a realistic animal moves by its parts: AnimalMotion)
			assert_true(model.find_child("AnimHead", true, false) != null, "%s has a head that moves" % data.id)
			model.free()
			continue
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		assert_true(player != null, "%s has an AnimationPlayer" % data.id)
		if player != null:
			for anim: String in ["idle", "walk", "look", "buy", "wave", "sit"]:
				assert_true(player.has_animation(anim), "%s has %s" % [data.id, anim])
		model.free()
