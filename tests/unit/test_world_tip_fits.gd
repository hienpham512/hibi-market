extends "res://tests/test_case.gd"
## The owner, 12 Dec: "the name still spills out of the NPC's background": the world tip fits its words when a longer
## name replaces a shorter one.


func test_the_tip_grows_with_a_longer_name() -> void:
	var hud := GameHud.new()
	tree.root.add_child(hud)
	await tree.process_frame
	hud.world_tip("Kotaro")
	await tree.process_frame
	hud.world_tip("Grandpa Genzo")
	await tree.process_frame
	var words: float = hud._tip_text.get_minimum_size().x
	assert_true(hud._tip.size.x >= words + 10.0, "the tag is wider than its words (%.0f vs %.0f)" % [hud._tip.size.x, words])
	assert_true(hud._tip_text.size.x >= words - 0.5, "the words are not squeezed")
	hud.free()


## The name plate over a customer: its back is wider than the words it draws, for every tier, short and long names,
## once the fonts have shaped them.
func test_plates_fit_their_names() -> void:
	for tier_name: String in ["common", "uncommon", "rare", "epic", "legendary", "mythic"]:
		var tier := load("res://data/rarity/%s.tres" % tier_name) as RarityTier
		for who: String in ["Kotaro", "Grandpa Genzo", "Hanako the Kitchen Spirit of Ōsaka"]:
			var holder := Node3D.new()
			tree.root.add_child(holder)
			var plate: RarityPlate = RarityPlate.make(tier, who, 1.4)
			holder.add_child(plate)
			await tree.process_frame
			await tree.process_frame
			var words: float = plate.label.get_aabb().size.x
			var back: float = (plate.back.mesh as QuadMesh).size.x
			assert_true(back >= words + 0.02, "%s %s: back %.3f, words %.3f" % [tier_name, who, back, words])
			holder.free()


## The game's fonts set after a plate was made (UiFonts.apply at start or on a language switch): it fits again.
func test_a_plate_fits_again_after_the_font_changes() -> void:
	var tier := load("res://data/rarity/uncommon.tres") as RarityTier
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var plate: RarityPlate = RarityPlate.make(tier, "Grandpa Genzo", 1.4)
	holder.add_child(plate)
	await tree.process_frame
	await tree.process_frame
	var was: float = (plate.back.mesh as QuadMesh).size.x
	UiFonts.apply("zen", "en")
	await tree.process_frame
	await tree.process_frame
	var words: float = plate.label.get_aabb().size.x
	var back: float = (plate.back.mesh as QuadMesh).size.x
	assert_true(back >= words + 0.02, "the back follows the new font (back %.3f, words %.3f, was %.3f)" % [back, words, was])
	UiFonts.apply(UiFonts.DEFAULT_LOOK, "en")
	holder.free()


## A plate over a character scaled to its class height: its words stay inside its back, at the size of every plate.
func test_a_plate_on_a_big_character() -> void:
	var tier := load("res://data/rarity/uncommon.tres") as RarityTier
	var holder := Node3D.new()
	holder.scale = Vector3(1.55, 1.55, 1.55)
	tree.root.add_child(holder)
	var plate: RarityPlate = RarityPlate.make(tier, "Grandpa Genzo", 1.4)
	holder.add_child(plate)
	await tree.process_frame
	await tree.process_frame
	var mat := (plate.back.mesh as QuadMesh).material as StandardMaterial3D
	assert_true(mat.billboard_keep_scale, "the back takes the same scale as its words")
	assert_true(plate.global_transform.basis.get_scale().is_equal_approx(Vector3.ONE), "the plate's own size, not its character's")
	holder.free()
