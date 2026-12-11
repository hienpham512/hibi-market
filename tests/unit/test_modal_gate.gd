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
