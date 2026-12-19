extends SceneTree
## D1233 (run with -- --no-save): the owner's food stalls after a restock (cooked dishes on their shelves), and the
## Priority window's Market tab with Make now on the dishes.
var frame: int = 0
var pl
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _kitchens() -> Dictionary:
	var out: Dictionary = {}
	var g = pl.play.game
	for lot in g.lots:
		var t = g.lot_type(StringName(String(lot)))
		if t != null and load("res://src/features/market/stall_kitchen.gd").is_kitchen(g, t.id):
			out[String(lot)] = (g.stock.get(String(lot), {}) as Dictionary).duplicate()
	return out


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 250:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 260:
		print("KITCHENS before ", _kitchens())
		pl.play._helpers_restock()
	if frame == 400:
		print("KITCHENS after  ", _kitchens())
		pl.play.open_priority(1)
	if frame == 440:
		for f in root.find_children("Search", "LineEdit", true, false):
			if f.is_visible_in_tree():
				f.text = "dango"
				f.text_changed.emit("dango")
	if frame == 470:
		root.get_viewport().get_texture().get_image().save_png(OUT + "priority_market_dishes.png")
		quit()
	return false
