extends SceneTree
## D1189 (run with -- --no-save, a small window): the giant's pack with its face; an item's "From" as pictures.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1189/" + n)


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
		var gev = pl.play.get_node(^"GiantEvent")
		gev.data = load("res://src/features/events/giant_rules.gd").giant_of("daidarabotchi")
		gev._reward_pack([["coins", "", 2461], ["kokorozuke", "", 97], ["item", "stone", 14], ["item", "plank", 6], ["item", "rice", 8]], "Daidarabotchi", "grand")
	if frame == 360:
		_shot("giant_pack.png")
		pl.play.close_all_modals()
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).get_file() == "pack_card.gd":
				n.queue_free()
		pl.play.open_info("miso_soup" if pl.play.game.items.has(&"miso_soup") else "mochi")
	if frame == 420:
		_shot("info_from.png")
		quit()
	return false
