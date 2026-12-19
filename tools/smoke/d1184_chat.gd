extends SceneTree
## D1184 (run with -- --no-save): a customer's chat (their model talking) and the customers' collection page.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1184/" + n)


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
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	if frame == 400:
		pl.play.open_chat("c04_fumi")
	if frame == 430:
		_shot("chat_talking.png")
	if frame == 520:
		_shot("chat_line1.png")
		pl.play._chat._advance()
	if frame == 640:
		_shot("chat_line2.png")
		pl.play._chat.close()
		pl.play.open_books(9)
	if frame == 720:
		_shot("book_customers.png")
		quit()
	return false
