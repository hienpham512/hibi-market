extends SceneTree
## D1197 (run with -- --no-save): a thief's bag opened, then closed: its goods and coins fly home.
var frame: int = 0
var pl
var card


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
	if frame < 200:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 300:
		pl.play.close_all_modals()
		pl.play.game.thief_bags.append({"id": "bag_probe", "post": "", "kind": "pickpocket", "stolen": {"daikon": 3, "mochi": 2}, "manual": true, "by": [], "at": pl.play.game.now()})
		pl.play.open_thief_bag("bag_probe", "Pickpocket", "")
	if frame == 360:
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).get_file() == "thief_bag_card.gd":
				card = n
		card._open_bag()
	if frame == 460:
		print("OPENED ", card._opened, " tiles ", card._tiles.size())
		card.close()
	if frame == 476:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/bag_fly.png")
		quit()
	return false
