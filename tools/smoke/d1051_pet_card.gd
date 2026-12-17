extends SceneTree
## D1051: the farm's cat: its marker, its card (Feed, Pet), fed (Full), and no flying.
var frame: int = 0
var pl
var farm
var out_dir: String = ""


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://load_probe/"
	out_dir = OS.get_environment("SHOT_DIR")
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd") or String(s.resource_path).ends_with("need_card.gd") or String(s.resource_path).ends_with("pack_pick.gd") or String(s.resource_path).ends_with("level_up_card.gd")):
			n.queue_free()
	if frame == 100:
		pl.switch_to(&"farm")
	if frame == 300:
		farm = pl.places[&"farm"]
		var cat = farm.life.pet_node("a04_cat")
		print("CAT ", cat != null, " at ", cat.global_position.round() if cat != null else "-")
		if cat != null:
			var cam = farm.camera
			cam.target_position = Vector3(cat.global_position.x, cam.target_position.y, cat.global_position.z)
			cam.target_zoom = 0.1
		pl.play.game.add_item(&"daikon", 5)
	if frame == 420:
		var cat2 = farm.life.pet_node("a04_cat")
		var mark = pl.play._labels.get(cat2)
		print("MARKER over the cat: ", mark != null and mark.visible, " ", mark.texture.resource_path if mark != null and mark.texture != null else "-")
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1051_cat_marker.png"))
		pl.play.open_pet(farm, "a04_cat")
	if frame == 480:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1051_cat_card.png"))
		pl.play._pet_card.on_feed.call()
	if frame == 560:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1051_cat_fed.png"))
		var y0: float = farm.life.pet_node("a04_cat").position.y
		for k in 5:
			pl.play._pet_card.on_feed.call()
		print("FEED again while full: card says '", pl.play._pet_card.feed_text, "' can_feed=", pl.play._pet_card.can_feed)
		set_meta("y0", y0)
	if frame == 640:
		print("CAT height change after repeated feeding: ", snappedf(farm.life.pet_node("a04_cat").position.y - float(get_meta("y0")), 0.01))
		print("DONE")
		return true
	return false
