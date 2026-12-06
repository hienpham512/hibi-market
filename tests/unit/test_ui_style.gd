extends "res://tests/test_case.gd"
## UiStyle and UiMotion: the shared look and the Reduce motion / Large text settings.


func test_window_frame_has_18px_corners_and_cream_inside() -> void:
	var frame: StyleBoxFlat = UiStyle.window_frame()
	assert_eq(frame.corner_radius_top_left, 18)
	assert_eq(frame.bg_color, UiStyle.CREAM)
	assert_eq(frame.border_color, UiStyle.WOOD)
	assert_true(frame.border_width_bottom > frame.border_width_top, "slab-like bottom")


func test_no_pure_white_or_black_in_the_palette() -> void:
	for colour: Color in [UiStyle.TEXT, UiStyle.CREAM, UiStyle.WOOD_DARK, UiStyle.OUTLINE, UiStyle.WORLD_TEXT]:
		assert_true(colour != Color.WHITE and colour != Color.BLACK, str(colour))
	for button_kind: StringName in UiStyle.KINDS:
		for colour: Color in UiStyle.KINDS[button_kind]:
			assert_true(colour != Color.WHITE and colour != Color.BLACK, "%s %s" % [button_kind, colour])


func test_button_kinds_from_words() -> void:
	assert_eq(UiStyle.kind_for("Buy"), &"buy")
	assert_eq(UiStyle.kind_for("Sell"), &"primary")
	assert_eq(UiStyle.kind_for("Cancel"), &"cancel")
	assert_eq(UiStyle.kind_for("Info"), &"info")
	assert_eq(UiStyle.kind_for("Something"), &"default")


func test_button_gets_its_kind_and_states() -> void:
	var node: Button = UiStyle.button("Buy")
	assert_eq(node.get_meta(&"ui_kind"), &"buy")
	var normal := node.get_theme_stylebox(&"normal") as StyleBoxFlat
	var pressed := node.get_theme_stylebox(&"pressed") as StyleBoxFlat
	var disabled := node.get_theme_stylebox(&"disabled") as StyleBoxFlat
	assert_eq(normal.bg_color, UiStyle.KINDS[&"buy"][0])
	assert_true(pressed.border_width_bottom < normal.border_width_bottom, "pressed sinks onto its lip")
	assert_eq(disabled.bg_color, UiStyle.DISABLED_FACE)
	assert_true(node.has_theme_stylebox_override(&"focus"), "keyboard focus ring")
	node.free()


func test_close_button_is_round_and_red() -> void:
	var node: Button = UiStyle.close_button()
	assert_eq(node.get_meta(&"ui_kind"), &"cancel")
	assert_eq(node.text, "✕")
	node.free()


func test_labels_never_cut_text_off() -> void:
	var node: Label = UiStyle.label("A long text")
	assert_eq(node.text_overrun_behavior, TextServer.OVERRUN_NO_TRIMMING)
	node.free()


func test_large_text_scales_sizes_and_is_saved() -> void:
	assert_eq(UiStyle.text_size(20), 20)
	UiStyle.set_large_text(true)
	assert_eq(UiStyle.text_size(20), 23)
	UiStyle._text_loaded = false
	assert_true(UiStyle.is_large_text(), "read back from the device settings")
	UiStyle.set_large_text(false)


func test_theme_install_sets_the_shared_look() -> void:
	UiStyle.install_theme()
	var theme: Theme = ThemeDB.get_default_theme()
	assert_eq(theme.get_color(&"font_color", &"Label"), UiStyle.TEXT)
	assert_true(theme.get_stylebox(&"normal", &"Button") is StyleBoxFlat)


func test_reduce_motion_is_saved_and_stops_motion() -> void:
	assert_false(UiMotion.is_reduced())
	UiMotion.set_reduced(true)
	UiMotion.load_settings()
	assert_true(UiMotion.is_reduced())
	var panel := Control.new()
	tree.root.add_child(panel)
	assert_eq(UiMotion.bump(panel), null, "no bounce with Reduce motion")
	UiMotion.pop_in(panel)
	assert_eq(panel.scale, Vector2.ONE, "no scaling with Reduce motion")
	panel.free()
	UiMotion.set_reduced(false)


func test_motion_plays_normally() -> void:
	var panel := Control.new()
	tree.root.add_child(panel)
	assert_true(UiMotion.bump(panel) != null)
	panel.free()
