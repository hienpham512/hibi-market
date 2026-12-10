extends "res://tests/test_case.gd"
## The Character Studio's fixes (D196): CharacterFixes (ids, faces, animation fixes on top of the clips), the face
## canvas painting, and the graphics setting.


func _clip() -> Animation:
	var clip := Animation.new()
	clip.length = 1.0
	var t: int = clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.track_set_path(t, NodePath("Skeleton3D:arm"))
	clip.rotation_track_insert_key(t, 0.0, Quaternion.IDENTITY)
	clip.rotation_track_insert_key(t, 0.5, Quaternion(Vector3.FORWARD, 0.8))
	return clip


func _player(clip: Animation) -> AnimationPlayer:
	var player := AnimationPlayer.new()
	var library := AnimationLibrary.new()
	library.add_animation(&"walk", clip)
	player.add_animation_library(&"", library)
	return player


func test_id_comes_from_the_model_folder() -> void:
	var scene := PackedScene.new()
	scene.take_over_path("res://assets/models/characters/c02_kenta/char_customer_c02_kenta.glb")
	assert_eq(CharacterFixes.id_of(scene), "c02_kenta")
	assert_eq(CharacterFixes.id_of(null), "")
	assert_eq(CharacterFixes.face_path("c02_kenta"), "res://assets/models/characters/c02_kenta/face_c02_kenta.png")


func test_amount_scales_the_motion_and_never_adds_up() -> void:
	var clip: Animation = _clip()
	var player: AnimationPlayer = _player(clip)
	var fix := CharacterAnimationFix.new()
	fix.set_bone("walk", "arm", Vector3.ZERO, 0.5)
	CharacterFixes.apply_animation_fix(player, null, fix)  # (no skeleton: the rest is the identity)
	var turned: Quaternion = clip.track_get_key_value(0, 1)
	assert_near(turned.get_angle(), 0.4, 0.001, "half of its own turn")
	CharacterFixes.apply_animation_fix(player, null, fix)
	turned = clip.track_get_key_value(0, 1)
	assert_near(turned.get_angle(), 0.4, 0.001, "applying again starts from the clip as made")
	CharacterFixes.apply_animation_fix(player, null, CharacterAnimationFix.new())
	assert_near((clip.track_get_key_value(0, 1) as Quaternion).get_angle(), 0.8, 0.001, "no fix: as made")
	player.free()


func test_offset_and_speed() -> void:
	var clip: Animation = _clip()
	var player: AnimationPlayer = _player(clip)
	var fix := CharacterAnimationFix.new()
	fix.set_bone("walk", "arm", Vector3(0, 0, 30), 1.0)
	fix.set_speed("walk", 2.0)
	CharacterFixes.apply_animation_fix(player, null, fix)
	assert_near(clip.length, 0.5, 0.0001)
	assert_near(clip.track_get_key_time(0, 1), 0.25, 0.0001)
	assert_near((clip.track_get_key_value(0, 0) as Quaternion).get_angle(), deg_to_rad(30.0), 0.001, "turned at rest too")
	player.free()


func test_a_bone_back_to_as_made_is_dropped() -> void:
	var fix := CharacterAnimationFix.new()
	fix.set_bone("walk", "arm", Vector3(5, 0, 0), 1.0)
	assert_eq(fix.bone("walk", "arm").get("offset"), Vector3(5, 0, 0))
	fix.set_bone("walk", "arm", Vector3.ZERO, 1.0)
	assert_true(fix.bone("walk", "arm").is_empty())


func test_mirror_partner_names() -> void:
	assert_eq(CharacterStudio.partner("upperarm.l"), "upperarm.r")
	assert_eq(CharacterStudio.partner("hand.R"), "hand.L")
	assert_eq(CharacterStudio.partner("spine"), "")


func test_canvas_paints_both_sides_and_erases() -> void:
	var canvas := FaceCanvas.new()
	canvas.size = Vector2(256, 256)
	canvas.setup(Image.create_empty(1024, 1024, false, Image.FORMAT_RGBA8))
	canvas.cell = 4
	canvas.radius = 3.0
	canvas.colour = Color(1, 0, 0)
	canvas._dab_to(Vector2(60, 100))
	var o: Vector2i = canvas.cell_origin(4)
	assert_true(canvas.atlas.get_pixel(o.x + 60, o.y + 100).a > 0.9, "painted where clicked")
	assert_true(canvas.atlas.get_pixel(o.x + 256 - 61, o.y + 100).a > 0.9, "and mirrored")
	assert_true(canvas.atlas.get_pixel(60, 100).a < 0.01, "other cells untouched")
	canvas.tool = FaceCanvas.Tool.ERASER
	canvas._last = Vector2.INF
	canvas._dab_to(Vector2(60, 100))
	assert_true(canvas.atlas.get_pixel(o.x + 60, o.y + 100).a < 0.01, "erased")
	canvas.free()


func test_graphics_levels() -> void:
	GraphicsQuality.settings_path = "user://test_graphics.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GraphicsQuality.settings_path))
	assert_eq(GraphicsQuality.current(), GraphicsQuality.Level.MEDIUM, "medium by default")
	var viewport := SubViewport.new()
	GraphicsQuality.set_level(GraphicsQuality.Level.LOW, viewport)
	assert_near(viewport.scaling_3d_scale, 0.6, 0.001)
	assert_eq(GraphicsQuality.current(), GraphicsQuality.Level.LOW)
	GraphicsQuality.set_level(GraphicsQuality.Level.HIGH, viewport)
	assert_near(viewport.scaling_3d_scale, 1.0, 0.001)
	viewport.free()
	GraphicsQuality.settings_path = DeviceSettings.DEFAULT_PATH


func test_face_part_moves_spaces_and_sizes_from_its_snapshot() -> void:
	var atlas := Image.create_empty(1024, 1024, false, Image.FORMAT_RGBA8)
	var brows: Rect2i = FaceParts.cell_rect(atlas, 4)
	atlas.fill_rect(Rect2i(brows.position + Vector2i(60, 100), Vector2i(20, 10)), Color.BLACK)  # (the right brow)
	atlas.fill_rect(Rect2i(brows.position + Vector2i(176, 100), Vector2i(20, 10)), Color.BLACK)  # (the left brow)
	var shots: Dictionary = FaceParts.snapshot(atlas, "Brows")
	FaceParts.place(atlas, "Brows", shots, 0.1, 0.05, 1.0)
	var used: Rect2i = atlas.get_region(brows).get_used_rect()
	assert_near(float(used.position.y), 100.0 - 25.6, 1.5, "moved up a tenth of the cell")
	assert_near(float(used.position.x), 60.0 - 12.8, 1.5, "and spaced apart")
	FaceParts.place(atlas, "Brows", shots, 0.0, 0.0, 1.0)
	assert_eq(atlas.get_region(brows).get_used_rect(), Rect2i(60, 100, 136, 10), "back from the snapshot, never drifting")
	FaceParts.place(atlas, "Brows", shots, 0.0, 0.0, 1.5)
	assert_near(float(atlas.get_region(brows).get_used_rect().size.y), 15.0, 1.0, "bigger")


func test_face_part_copy_and_clear() -> void:
	var atlas := Image.create_empty(1024, 1024, false, Image.FORMAT_RGBA8)
	var other := Image.create_empty(1024, 1024, false, Image.FORMAT_RGBA8)
	other.fill_rect(FaceParts.cell_rect(other, 10), Color.RED)
	assert_false(FaceParts.has_part(atlas, "Nose"))
	FaceParts.copy_part(atlas, other, "Nose")
	assert_true(FaceParts.has_part(atlas, "Nose"), "a missing part added")
	assert_eq(FaceParts.key(atlas, "Nose"), FaceParts.key(other, "Nose"))
	FaceParts.clear_part(atlas, "Nose")
	assert_false(FaceParts.has_part(atlas, "Nose"))


func test_texture_budget_shrinks_only_in_play() -> void:
	GraphicsQuality.settings_path = "user://test_graphics.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GraphicsQuality.settings_path))
	var big := ImageTexture.create_from_image(Image.create_empty(1024, 1024, false, Image.FORMAT_RGBA8))
	TextureBudget.enabled = false
	assert_eq(TextureBudget.fit(big).get_width(), 1024, "off: as it is")
	TextureBudget.enabled = true
	var small: Texture2D = TextureBudget.fit(big)
	assert_eq(small.get_width(), 512, "Medium: 512 px")
	assert_true(small == big, "a model's own picture is made smaller in place")
	var tiny := ImageTexture.create_from_image(Image.create_empty(128, 128, false, Image.FORMAT_RGBA8))
	assert_true(TextureBudget.fit(tiny) == tiny, "small ones untouched")
	TextureBudget.enabled = false
	TextureBudget.clear()
	GraphicsQuality.settings_path = DeviceSettings.DEFAULT_PATH
