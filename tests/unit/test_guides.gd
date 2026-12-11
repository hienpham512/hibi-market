extends "res://tests/test_case.gd"
## D267: first-time guides: each loads, has words, is shown once.


func test_every_guide_loads() -> void:
	for id: String in ["farm_plots", "lost_item", "guard_post", "workshop", "stall", "orders", "first_level"]:
		var g: GuideData = Guides.get_guide(id)
		assert_true(g != null and not g.title.is_empty() and not g.text.is_empty(), "%s has a title and words" % id)


func test_shown_once() -> void:
	var game := GameState.new()
	game.saving = false
	assert_true(Guides.pending(game, "lost_item"), "not seen yet")
	game.guides_seen.append("lost_item")
	assert_false(Guides.pending(game, "lost_item"), "seen: never again")
	assert_false(Guides.pending(game, "no_such_guide"), "an unknown one never shows")
	assert_true(game.to_dict().has("guides_seen"), "saved with the game")


func test_card_builds() -> void:
	var card := GuideCard.new()
	card.icon_id = "lost_fan"
	card.title_text = "Something lost"
	card.lines = PackedStringArray(["a", "b"])
	assert_eq(card.lines.size(), 2, "its lines")
	card.free()
