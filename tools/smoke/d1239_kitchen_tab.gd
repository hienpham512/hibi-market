extends SceneTree
## D1239 (run with -- --no-save): the dango café's Ingredients tab: each dish ready/most, stored, what the ingredients
## make more, Load for the stored ones.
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
	if frame < 250:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 300:
		if pl.play.places.current != &"market":
			pl.play.places.switch_to(&"market")
		var mk = pl.play.places.places[&"market"]
		pl.play.game.add_item(&"mitarashi_dango", 3)
		for s2 in mk.layout.buildings:
			if String(s2.id) == "p144":
				pl.play.open_store(mk, s2, 0)
	if frame == 380:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/kitchen_tab.png")
		quit()
	return false
