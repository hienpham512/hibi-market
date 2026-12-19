extends SceneTree
## D1241 (run with -- --no-save): the pharmacy moved away from the town hall; Midori-sensei at its door, not in the hall.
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
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	if frame == 400:
		var g = pl.play.game
		for p in g.market_pieces:
			if String(p.id) in ["pharmacy", "town_hall"]:
				print("PIECE ", p.id, " at ", p.x, ",", p.z, " turn ", p.turn)
		print("EXTRAS ", g.town_extras)
		var mk = pl.play.places.places[&"market"]
		var sensei = mk.present_ids.get(&"c19_midori")
		if sensei != null:
			print("SENSEI at ", sensei.global_position.round())
			mk.camera.target_position = Vector3(sensei.global_position.x, mk.camera.target_position.y, sensei.global_position.z)
	if frame == 480:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/pharmacy_moved.png")
		quit()
	return false
