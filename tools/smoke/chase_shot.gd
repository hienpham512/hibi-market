extends SceneTree
## D512: in the woods (a COPY of the owner's save in user://perf_saves/): an animal (3x bigger), chased until caught,
## and the catch card: docs/screenshots/chase_{animal,card}.png (local only).
var frame: int = 0
var pl
var index: int = -1
var carded: bool = false


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/chase_%s.png" % name)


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
		pl.switch_to(&"forest")
	var f = pl.places.get(&"forest")
	if frame == 260 and f != null:
		pl.game.farm_items["tool_trap"] = 30
		for i in f.layout.pieces.size():
			var key: String = "gather:forest:%d" % i
			if f.layout.pieces[i].kind == 10 and pl.game.rules.forest_group(i, "forest") == "animal" and pl.game.rules.gather_left(pl.game, key) <= 0:
				index = i
				break
		print("CHASE spot ", index)
		f.set_hour(11.0)
		f.camera.target_position = f.piece_nodes[index].global_position
		f.camera.target_zoom = 0.25
	if frame == 330:
		_shot("animal")
	if frame >= 340 and frame % 30 == 0 and index >= 0 and not carded and frame < 1200:
		for n in pl.play.get_children():
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("catch_card.gd"):
				carded = true
		if not carded:
			pl.game.gathered.erase("gather:forest:%d" % index)  # (the probe: always there to chase)
			pl.play._chase(f, index)
	if carded and frame % 30 == 15:
		_shot("card")
		return true
	return frame >= 1250
