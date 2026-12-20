extends "res://tests/test_case.gd"
## D1364 (the owner: "how to use the fish trap? clicking the water asks for fishing only"): the fishing card offers
## "Set a trap here" when traps are in hand, and says so when it is pressed.


func _buttons(card: Node) -> Array:
	return card.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with("Set a trap"))


func test_trap_button_only_with_traps() -> void:
	var none := FishStartCard.new()
	none.water_name = "Stream"
	Engine.get_main_loop().root.add_child(none)
	assert_true(_buttons(none).is_empty(), "no traps: fishing only")
	none.free()
	var card := FishStartCard.new()
	card.water_name = "Stream"
	card.traps = 9
	card.trap_minutes = 20
	Engine.get_main_loop().root.add_child(card)
	var found: Array = _buttons(card)
	assert_eq(found.size(), 1, "traps in hand: Set a trap here")
	var got: Array = [false, true]
	card.trap_chosen.connect(func() -> void: got[0] = true)
	card.decided.connect(func(start: bool) -> void: got[1] = start)
	(found[0] as Button).pressed.emit()
	assert_true(bool(got[0]), "the trap chosen")
	assert_false(bool(got[1]), "and no fishing started")
