extends "res://tests/test_case.gd"
## D709: one pop-up at a time: a new one makes the one showing step aside; when it goes, the one under it shows again;
## one closed by its own code (hidden) is never brought back.


func _layer() -> CanvasLayer:
	var l := CanvasLayer.new()
	tree.root.add_child(l)
	ModalGate.join(l)
	return l


func test_the_mother_steps_aside_and_comes_back() -> void:
	var mother: CanvasLayer = _layer()
	var child: CanvasLayer = _layer()
	assert_false(mother.visible, "the mother steps aside while the child shows")
	assert_true(child.visible, "the child shows")
	child.free()
	assert_true(mother.visible, "the child gone: the mother shows again")
	mother.free()


func test_a_closed_one_is_not_brought_back() -> void:
	var map: CanvasLayer = _layer()
	map.visible = false  # (closed by its own key, kept)
	var card: CanvasLayer = _layer()
	assert_true(card.visible, "the card shows")
	card.free()
	assert_false(map.visible, "the map stays closed")
	map.free()


func test_three_deep() -> void:
	var a: CanvasLayer = _layer()
	var b: CanvasLayer = _layer()
	var c: CanvasLayer = _layer()
	assert_true(not a.visible and not b.visible and c.visible, "only the newest shows")
	c.free()
	assert_true(b.visible and not a.visible, "back one")
	b.free()
	assert_true(a.visible, "back to the first")
	a.free()
