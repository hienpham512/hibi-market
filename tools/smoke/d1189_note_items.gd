extends SceneTree
## D1189 (run with -- --no-save): a giant's notice with its liked goods' pictures in the bell list.
var frame: int = 0
var pl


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
		pl.play.event_faces["giant"] = "portrait:e07_daidarabotchi"
		pl.play.notify("giant", "Daidarabotchi may come tonight between 20:18 and 21:48 (Strong night). It loves: Rice (298) ★, Sweet potato (3), Kabocha (0).", null, "", "", "", ["rice", "sweet_potato", "kabocha"])
		pl.play.open_notifications()
	if frame == 360:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1189/note_items.png")
		quit()
	return false
