extends SceneTree
## The farm's build mode and the farmhouse's (the owner: "no footprint; the build mode the same as the farm's and the
## market's"), and the Orders window with each good's Fill. docs/screenshots/d816_*.png (local only).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d816_%s.png" % name)
	print("SHOT ", name)


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	var play = pl.play
	if frame == 50:
		play._overlay_busy = false
		play.open_orders(2)
	if frame == 90:
		_shot("orders_board")
		play.close_window()
		pl.switch_to(&"farm")
	if frame == 300:
		var farm = pl.places[&"farm"]
		var house: Node3D = farm.building_nodes.get(&"farmhouse") as Node3D
		if house != null:
			farm.camera.target_position = house.global_position
			farm.camera.target_zoom = 0.45
			farm.camera.snap()
	if frame == 330:
		play.build.start()
	if frame == 380:
		_shot("farm_build")
		play.build.finish(false, false)
	if frame == 420:
		play.open_farmhouse(pl.places[&"farm"])
	if frame == 470:
		_shot("house_view")
		play._interior.start_build()
	if frame == 510:
		_shot("house_build")
	if frame == 540:
		play._interior.open_place()
	if frame == 580:
		_shot("house_place")
		return true
	return false
