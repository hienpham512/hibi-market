extends SceneTree
## D1193 (run with -- --no-save): a reward pack's goods and money fly to the storehouse and the counters as it closes.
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
	if frame == 295:
		pl.play.close_all_modals()
	if frame == 300:
		card = load("res://src/ui/game/pack_card.gd").new()
		card.pack = "fine"
		card.coins = 300
		card.kokoro = 12
		card.items = {"stone": 5, "plank": 3, "rice": 8}
		pl.play.add_child(card)
	if frame == 400:
		for n in pl.play.get_tree().get_nodes_in_group(&"modal"):
			if n != card and n.has_method(&"close"):
				n.close()
		card.close()
	if frame == 418:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1193/pack_fly.png")
		quit()
	return false
