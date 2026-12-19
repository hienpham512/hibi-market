extends SceneTree
## D1223 (run with -- --no-save): Fill on every order kind: Taken orders, Neighbours (a wish), the board.
var frame: int = 0
var pl
const SHOTS := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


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
	var g = pl.play.game
	if frame == 300:
		g.requests["c21_emi"] = {"item": "daikon", "count": 3, "coins": 60, "told": true}
		pl.play.open_orders(0)
	if frame == 360:
		root.get_viewport().get_texture().get_image().save_png(SHOTS + "fill_taken.png")
		pl.play.close_window()
		pl.play.open_orders(2)
	if frame == 420:
		root.get_viewport().get_texture().get_image().save_png(SHOTS + "fill_wish.png")
		pl.play.close_window()
		pl.play.open_orders(3)
	if frame == 480:
		root.get_viewport().get_texture().get_image().save_png(SHOTS + "fill_board.png")
		quit()
	return false
