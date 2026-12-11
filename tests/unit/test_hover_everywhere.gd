extends "res://tests/test_case.gd"
## Polish-01 item 4: everything a click opens lights up under the mouse. The click handler's pieces (by model) must
## all be hover targets, and see-through parts (leaves) get a highlight along their own shape.


func test_every_clicked_piece_is_hovered() -> void:
	var src: String = FileAccess.get_file_as_string("res://src/features/economy/game_play.gd")
	var start: int = src.find("func _unhandled_input(event: InputEvent) -> void:")
	var end: int = src.find("\nfunc ", start + 10)
	var handler: String = src.substr(start, end - start)
	var re := RegEx.new()
	re.compile("resource_path\\.ends_with\\(\"([a-z0-9_]+\\.glb)\"\\)")
	var clicked: PackedStringArray = []
	for m: RegExMatch in re.search_all(handler):
		clicked.append(m.get_string(1))
	assert_true(clicked.size() >= 2, "the click handler opens pieces by model")
	for model: String in clicked:
		assert_true(GamePlay.HOVER_MODELS.has(model), "%s is clicked, so it is hovered too" % model)


func test_leaves_get_their_own_highlight() -> void:
	var play := GamePlay.new()
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	var leaf := StandardMaterial3D.new()
	leaf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaf.albedo_texture = PlaceholderTexture2D.new()
	mi.material_override = leaf
	var glow: Material = play._leaf_glow(mi)
	assert_true(glow is StandardMaterial3D and (glow as StandardMaterial3D).albedo_texture == leaf.albedo_texture,
		"a leaf card brightens along its own picture")
	mi.free()
	play.free()
