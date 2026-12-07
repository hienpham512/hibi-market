extends "res://tests/test_case.gd"
## The cast viewer (src/features/lookdev/cast_viewer.tscn): its list filter, the animations it offers, and a smoke
## test of the scene with a few characters.


func _data(id: String, display_name: String, role: String) -> CastCharacterData:
	var data := CastCharacterData.new()
	data.id = StringName(id)
	data.display_name = display_name
	data.role = role
	data.proportion_class = &"adult"
	return data


func _sample() -> Array[CastCharacterData]:
	return [_data("c01_hana", "Hana", "Day customer"), _data("s05_ryo", "Ryo", "Fish seller"),
		_data("y01_kitsune_lady", "Lady Byakko", "Night customer"), _data("y03_tanuki", "Ponta", "Night customer"),
		_data("a03_shiba", "Kuri", "Farm dog")]


func _ids(list: Array[CastCharacterData]) -> PackedStringArray:
	var out := PackedStringArray()
	for data: CastCharacterData in list:
		out.append(String(data.id))
	return out


func test_empty_search_keeps_everyone_in_order() -> void:
	assert_eq(_ids(CastViewer.filter_cast(_sample(), "")), PackedStringArray(
		["c01_hana", "s05_ryo", "y01_kitsune_lady", "y03_tanuki", "a03_shiba"]))


func test_search_matches_name_id_and_role_in_any_case() -> void:
	assert_eq(_ids(CastViewer.filter_cast(_sample(), "hAnA")), PackedStringArray(["c01_hana"]))
	assert_eq(_ids(CastViewer.filter_cast(_sample(), "y03")), PackedStringArray(["y03_tanuki"]))
	assert_eq(_ids(CastViewer.filter_cast(_sample(), "fish")), PackedStringArray(["s05_ryo"]))
	assert_eq(_ids(CastViewer.filter_cast(_sample(), "  night   lady ")), PackedStringArray(["y01_kitsune_lady"]),
		"every word must match")
	assert_eq(CastViewer.filter_cast(_sample(), "nobody").size(), 0)


func test_group_letters_narrow_the_list() -> void:
	assert_eq(_ids(CastViewer.filter_cast(_sample(), "", "y")), PackedStringArray(["y01_kitsune_lady", "y03_tanuki"]))
	assert_eq(_ids(CastViewer.filter_cast(_sample(), "", "ca")), PackedStringArray(["c01_hana", "a03_shiba"]))
	assert_eq(_ids(CastViewer.filter_cast(_sample(), "ponta", "c")), PackedStringArray(), "search and group together")
	assert_eq(CastViewer.group_name("y"), "Spirits")
	assert_eq(CastViewer.group_name("q"), "Other")


func test_list_order_follows_the_groups() -> void:
	assert_eq(_ids(CastViewer.in_group_order(_sample())), PackedStringArray(
		["c01_hana", "s05_ryo", "y01_kitsune_lady", "y03_tanuki", "a03_shiba"]))
	var shuffled: Array[CastCharacterData] = [_data("a01_chicken", "Chickens", ""), _data("y02_kit", "Kit", ""),
		_data("c02_kenta", "Kenta", ""), _data("c01_hana", "Hana", "")]
	assert_eq(_ids(CastViewer.in_group_order(shuffled)), PackedStringArray(
		["c01_hana", "c02_kenta", "y02_kit", "a01_chicken"]))


func test_animation_names_shared_first_then_alphabetical_without_reset() -> void:
	var list := PackedStringArray(["work", "RESET", "wave", "idle", "_hidden", "celebrate", "walk", "special", "buy",
		"look", "sit"])
	assert_eq(CastViewer.animation_names(list), PackedStringArray(
		["idle", "walk", "look", "buy", "wave", "sit", "special", "celebrate", "work"]))
	assert_eq(CastViewer.animation_names(PackedStringArray()).size(), 0)


func test_animation_names_of_a_real_model() -> void:
	var data := load("res://data/characters/c01_hana.tres") as CastCharacterData
	var model: Node = data.model.instantiate()
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var names: PackedStringArray = CastViewer.animation_names(player.get_animation_list())
	assert_eq(names[0], "idle")
	for shared: String in ["walk", "look", "buy", "wave", "sit"]:
		assert_true(names.has(shared), "offers %s" % shared)
	assert_false(names.has("RESET"))
	assert_true(CastViewer.triangle_count(model) > 100, "counts its triangles")
	model.free()


func test_viewer_shows_a_character_and_plays_its_animations() -> void:
	var viewer := (load("res://src/features/lookdev/cast_viewer.tscn") as PackedScene).instantiate() as CastViewer
	viewer.groups = "x"  # (the six special characters: quick to load)
	tree.root.add_child(viewer)
	await tree.process_frame
	assert_eq(viewer.cast.size(), 6)
	assert_true(viewer.character != null and viewer.selected == viewer.cast[0], "the first character is shown")
	assert_eq(viewer._animation_buttons.size(), viewer.animations.size(), "a button per animation")
	viewer.play_animation(&"walk")
	assert_true(viewer.character.walk_in_place, "walk plays in place")
	viewer.play_animation(&"wave")
	assert_false(viewer.character.walk_in_place)
	assert_eq(viewer.character.action, &"wave")
	viewer.show_character(viewer.cast[1])
	await tree.process_frame
	assert_eq(viewer.animation, &"idle", "a new character starts idle")
	viewer.query = String(viewer.cast[2].id)
	viewer._rebuild_list()
	assert_eq(viewer._count.text, "1 of 6 characters")
	viewer.set_hour(21.5)
	assert_true(viewer.lighting.current.lantern_glow > MarketCharacter.NIGHT_GLOW, "night")
	viewer.queue_free()
	await tree.process_frame
