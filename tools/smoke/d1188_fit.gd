extends SceneTree
## D1188 (run with -- --no-save, a small window): pop-ups never larger than the screen.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1188/" + n)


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
		pl.play.game.thief_bags.append({"id": "bag_probe", "post": "", "kind": "pickpocket", "stolen": {}})
		pl.play.open_thief_bag("bag_probe", "Pickpocket", "")
	if frame == 360:
		_shot("bag_small.png")
		pl.play.close_all_modals()
		pl.play.open_chat("c04_fumi")
	if frame == 420:
		_shot("chat_small.png")
		pl.play.close_all_modals()
		pl.play.open_places_list(3)
	if frame == 470:
		_shot("places_small.png")
		pl.play.close_all_modals()
		pl.play.open_books(9)
	if frame == 520:
		_shot("books_small.png")
		print("MODALS left after close_all: ", pl.play.get_tree().get_nodes_in_group(&"modal").size())
		quit()
	return false
