extends "res://tests/test_case.gd"
## The owner, 12 Dec: a dev-only Animal Studio, opened from Settings like the character one. Settings shows the
## developer tools in a dev build; an animal's tweaks read back per action and for every action.


func test_settings_lists_the_studios_in_a_dev_build() -> void:
	var menu := TitleOverlay.new()
	menu.in_game = true
	tree.root.add_child(menu)
	await tree.process_frame
	if OS.is_debug_build():  # (D692: the settings in sections: the Developer one, last)
		menu._tab_buttons[menu._tab_buttons.size() - 1].pressed.emit()
		await tree.process_frame
	var names: Array = menu.find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
	if OS.is_debug_build():
		assert_true(names.has("Animal Studio") and names.has("Character Studio"), "Settings, Developer: both studios")
	else:
		assert_false(names.has("Animal Studio"), "never in a release build")
	menu.free()


func test_animal_fix_turns_per_action_and_for_all() -> void:
	var fix := AnimalFix.new()
	fix.bone_turns["eat/Head"] = Vector3(10, 0, 0)
	fix.bone_turns["*/Head"] = Vector3(0, 5, 0)
	assert_eq(fix.turn_for("eat", "Head"), Vector3(10, 5, 0), "eat: its own turn plus the one for every action")
	assert_eq(fix.turn_for("walk", "Head"), Vector3(0, 5, 0), "walk: only the one for every action")
	assert_false(fix.is_empty(), "a fix with turns is not empty")
	assert_true(AnimalFix.new().is_empty(), "a new fix changes nothing")
