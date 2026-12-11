extends "res://tests/test_case.gd"
## Polish-02 #45: every item icon shows the item's name (the shared tile), short and wrapped; currencies never do.


func test_every_item_icon_has_its_name() -> void:
	var g := GameState.new()
	g.saving = false
	g.load_data()
	var missing: Array = []
	for id: Variant in g.items:
		var tile: HBoxContainer = Icons.amount(String(id), "2/5", 36.0)
		var name_label := tile.find_child("ItemName", true, false) as Label
		if name_label == null or name_label.text.is_empty() or not name_label.visible:
			missing.append(String(id))
		elif name_label.max_lines_visible != 2 or name_label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			missing.append(String(id) + " (not wrapped)")
		assert_true(tile.find_child("Amount", true, false) != null, "%s: its amount on the corner" % id)
		tile.free()
	assert_eq(missing, [], "every item tile shows a name")
	var coin: HBoxContainer = Icons.amount("coin", "25", 26.0)
	assert_true(coin.find_child("ItemName", true, false) == null, "a currency: picture only (polish-01 #41)")
	coin.free()
	g.free()
