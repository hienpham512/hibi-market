extends SceneTree
## D513: a caught animal kept on the farm (a COPY of the owner's save in user://perf_saves/): it in the yard, then its
## card: docs/screenshots/pet_{farm,card}.png (local only).
var frame: int = 0
var pl
var id: String = ""


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _keep() -> void:
	if pl.game.catches.is_empty():
		pl.game.catches.append("squirrel")
	var r = await root.get_node("Backend").submit(load("res://src/core/backend/backend_request.gd").new(&"keep_catch", {"find": String(pl.game.catches[0])}))
	print("PET kept ", r.accepted, " ", r.error, " ", r.data)
	if r.accepted:
		id = String(r.data.pet)
	pl.places[&"farm"].life.refresh_pets()


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == 60:
		pl.switch_to(&"farm")
	var f = pl.places.get(&"farm")
	if frame == 200:
		_keep()
	if frame == 260 and not id.is_empty():
		var node: Node3D = f.life.wild.get(id)
		print("PET node ", node)
		f.set_hour(11.0)
		f.camera.target_position = node.global_position
		f.camera.target_zoom = 0.12
	if frame == 330:
		root.get_texture().get_image().save_png("res://docs/screenshots/pet_farm.png")
		pl.play.open_pet(f, id)
	if frame == 360:
		root.get_texture().get_image().save_png("res://docs/screenshots/pet_card.png")
	return frame >= 370
