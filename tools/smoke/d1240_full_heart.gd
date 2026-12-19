extends SceneTree
## D1240 (run with -- --no-save): a customer with full hearts: the red heart on their name plate and in the lists.
var frame: int = 0
var pl
var who: String = ""
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/"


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
	var mk = pl.play.places.places[&"market"]
	if frame == 500:
		for cid in mk.present_ids:
			var n = mk.present_ids[cid]
			if pl.play._is_customer(String(cid)) and n != null and is_instance_valid(n) and n.visible and n.get_node_or_null("RarityPlate") != null:
				who = String(cid)
				break
		pl.play.game.hearts[who] = 10
		pl.play.game.lifetime["talked_" + who] = 1
		print("FULL ", who)
	if frame == 560:
		var n = mk.present_ids.get(StringName(who))
		mk.camera.target_position = Vector3(n.global_position.x, mk.camera.target_position.y, n.global_position.z)
		print("PLATE HEART ", n.get_node("RarityPlate").get_node_or_null("FullHeart") != null)
	if frame == 640:
		root.get_viewport().get_texture().get_image().save_png(OUT + "full_heart_plate.png")
		pl.play.open_customers_met()
	if frame == 700:
		root.get_viewport().get_texture().get_image().save_png(OUT + "full_heart_list.png")
		quit()
	return false
