extends SceneTree
## D1185 (run with -- --no-save): Your places' Shrines and Homes tabs; a shop's line in front of its seller.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1185/" + n)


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
		pl.play.open_places_list(3)
	if frame == 460:
		_shot("places_shrines.png")
		pl.play._window.show_tab(4)
	if frame == 520:
		_shot("places_homes.png")
		pl.play.close_window()
	if frame == 1400:
		var mk = pl.play.places.places.market
		var best = null
		var most: int = -1
		for slot in mk.layout.buildings:
			if slot.has_meta(&"seller_at") and mk.visitors.line_length(String(slot.id)) > most:
				most = mk.visitors.line_length(String(slot.id))
				best = slot
		if best != null:
			print("LINE at ", best.id, " length ", most)
			mk.camera.target_position = Vector3(best.position.x, mk.camera.target_position.y, best.position.z)
			mk.camera.target_zoom = 0.12
	if frame == 1500:
		_shot("line_before_seller.png")
		quit()
	return false
