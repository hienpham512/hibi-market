extends "res://tests/test_case.gd"
## Polish-01 item 35: a dropdown's list stays open while its window refreshes.


func test_a_window_waits_while_its_dropdown_is_open() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var holder: Array = []
	var w := CatalogWindow.new()
	w.tabs = [["home", "Test", func(win: CatalogWindow) -> void:
		var pick := OptionButton.new()
		pick.add_item("a")
		pick.add_item("b")
		var row := HBoxContainer.new()
		row.add_child(pick)
		var tick := Label.new()
		tick.text = str(Time.get_ticks_usec())  # (changes every rebuild, as a timer does)
		row.add_child(tick)
		win.row(row)
		holder.append(pick)]]
	tree.root.add_child(w)
	var pick: OptionButton = holder.back()
	pick.show_popup()
	assert_true(UiStyle.dropdown_open(w), "its list is open")
	w._rebuild()
	assert_true(is_instance_valid(pick) and pick.is_inside_tree(), "the dropdown is still there")
	assert_true(pick.get_popup().visible, "and its list stays open")
	pick.get_popup().hide()
	w._rebuild()
	assert_true(holder.back() != pick, "closed: the window refreshes again")
	w.free()
