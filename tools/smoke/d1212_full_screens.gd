extends SceneTree
## D1212 (run with -- --no-save): the full-screen views not shrunk by ModalFit: the skill tree; a window, a card still fit.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/" + n)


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
		pl.play.open_skill_tree()
	if frame == 360:
		_shot("skill_tree.png")
		pl.play._skill_screen.queue_free()
		pl.play.open_places_list(0)
	if frame == 420:
		_shot("window_fit.png")
		quit()
	return false
