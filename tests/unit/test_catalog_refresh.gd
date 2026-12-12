extends "res://tests/test_case.gd"
## The owner, 12 Dec: "hovering a card or a button in a window blinks, sometimes a click does nothing, and the list
## jumps up when I click something": a window's refresh updates its cards in place when only what they say changed,
## and a refresh of the same tab keeps the scroll.

var _holder: Node


func _window(counter: Array, pressed: Array) -> CatalogWindow:
	_holder = Node.new()
	tree.root.add_child(_holder)
	var w := CatalogWindow.new()
	w.tabs = [["shop", "Things", func(win: CatalogWindow) -> void:
		var n: int = int(counter[0])
		for k: int in 12:
			win.card("coin", "Thing %d" % k, "ready in %ds" % n, true, func() -> void: pressed.append(n))]]
	_holder.add_child(w)
	return w


func test_cards_stay_while_their_words_change() -> void:
	var counter: Array = [5]
	var pressed: Array = []
	var w := _window(counter, pressed)
	await tree.process_frame
	var first: Button = w._grid.get_child(0) as Button
	counter[0] = 4
	w._rebuild()
	await tree.process_frame
	assert_true(w._grid.get_child(0) == first, "the same card on screen (its hover kept)")
	assert_eq(w._grid.get_child_count(), 12, "no extra cards")
	var words: Array = first.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	assert_true(words.has("ready in 4s"), "its line says the new time")
	first.pressed.emit()
	assert_eq(pressed, [4], "a click runs the newest action, once")
	_holder.free()


func test_same_tab_keeps_the_scroll() -> void:
	var counter: Array = [5]
	var pressed: Array = []
	var w := _window(counter, pressed)
	await tree.process_frame
	await tree.process_frame
	w._scroll.scroll_vertical = 120
	var kept: int = w._scroll.scroll_vertical
	w.show_tab(0)
	await tree.process_frame
	assert_eq(w._scroll.scroll_vertical, kept, "refreshing the tab the player is on keeps the place")
	_holder.free()


func test_a_field_being_typed_in_keeps_its_focus() -> void:  # (D424)
	_holder = Node.new()
	tree.root.add_child(_holder)
	var counter: Array = [5]
	var w := CatalogWindow.new()
	var field_ref: Array = []
	w.tabs = [["shop", "Things", func(win: CatalogWindow) -> void:
		var f := LineEdit.new()
		f.text = "Hiro"
		field_ref.clear()
		field_ref.append(f)
		win.row(f)
		win.note("left %d" % counter[0])]]
	_holder.add_child(w)
	await tree.process_frame
	var field: LineEdit = field_ref[0]
	field.grab_focus()
	counter[0] = 4  # (the window's words change: it would refresh)
	w._rebuild()
	await tree.process_frame
	assert_true(field.has_focus(), "the field keeps the keyboard while typing")
	assert_true(field.is_inside_tree(), "the same field on screen")
	_holder.free()
