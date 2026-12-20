extends "res://tests/test_case.gd"
## Polish-01 item 34: while a pop-up is open the world (camera, clicks) gets no input.


func test_an_open_window_blocks_the_world() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var vp: Viewport = tree.root
	assert_false(ModalGate.blocking(vp), "nothing open: the world gets input")
	var w := CatalogWindow.new()
	w.title = "Test"
	tree.root.add_child(w)
	assert_true(ModalGate.blocking(vp), "a window open: the world gets none")
	w.free()
	assert_false(ModalGate.blocking(vp), "closed again: the world gets input")
	var card := GuideCard.new()
	card.title_text = "x"
	tree.root.add_child(card)
	assert_true(ModalGate.blocking(vp), "a card too")
	card.free()


func test_the_camera_ignores_the_wheel_under_a_window() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var cam := MarketCamera.new()
	tree.root.add_child(cam)
	var before: float = cam.target_zoom
	var w := CatalogWindow.new()
	tree.root.add_child(w)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	cam._unhandled_input(wheel)
	assert_eq(cam.target_zoom, before, "the wheel over a window doesn't zoom the map")
	w.free()
	cam._unhandled_input(wheel)
	assert_true(cam.target_zoom != before or before >= 1.0, "with the window gone, it zooms")
	cam.free()


func test_a_card_keeps_its_hover_over_its_own_button() -> void:  # (polish-02 #15: the "i" on an item card)
	var card := Button.new()
	var info := Button.new()
	card.add_child(info)
	var other := Button.new()
	assert_false(UiMotion.should_unhover(card, info), "over its own i button: still hovered (no shrink, no blink)")
	assert_true(UiMotion.should_unhover(card, other), "over something else: it lets go")
	assert_true(UiMotion.should_unhover(card, null), "over nothing: it lets go")
	card.free()
	other.free()


func test_the_world_gets_no_hover_anywhere_over_a_pop_up() -> void:  # (polish-04 #1: the hover blinking)
	var tree := Engine.get_main_loop() as SceneTree
	var vp: Viewport = tree.root
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE  # (like a card's labels and gaps: the hovered control misses them)
	card.position = Vector2(100, 100)
	card.size = Vector2(200, 120)
	var words := Label.new()
	words.text = "words"
	card.add_child(words)
	ModalGate.join(card)
	tree.root.add_child(card)
	assert_true(ModalGate.over_modal(vp, Vector2(150, 150)), "over the card's words: the card has the mouse")
	assert_true(ModalGate.over_modal(vp, Vector2(299, 219)), "its corner too")
	assert_false(ModalGate.over_modal(vp, Vector2(20, 20)), "beside it: the world")
	card.visible = false
	assert_false(ModalGate.over_modal(vp, Vector2(150, 150)), "hidden: the world")
	card.free()


func test_buttons_never_change_size_on_hover() -> void:  # (polish-04 #6)
	var tree := Engine.get_main_loop() as SceneTree
	var b := UiStyle.close_button()
	tree.root.add_child(b)
	b.mouse_entered.emit()
	assert_eq(b.scale, Vector2.ONE, "hover: the same size")
	assert_true(b.self_modulate != Color.WHITE, "hover: a glow instead")
	b.button_down.emit()
	assert_eq(b.scale, Vector2.ONE, "pressed: the same size")
	b.mouse_exited.emit()
	assert_eq(b.self_modulate, Color.WHITE, "left: its own colours")
	b.free()


func test_any_open_tells_a_pop_up_is_showing() -> void:  # (D1331: the held notice steps aside under it)
	assert_false(ModalGate.any_open(), "nothing open")
	var card := NeedCard.new()
	card.title_text = "x"
	card.later_words = "Lovely"
	Engine.get_main_loop().root.add_child(card)
	assert_true(ModalGate.any_open(), "a card open")
	card.free()
	assert_false(ModalGate.any_open(), "closed again")
