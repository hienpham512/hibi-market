extends SceneTree
## D514: the woods' lake and the mountain's cave with their trap spots (one set, one ready to check), a COPY of the
## owner's save in user://perf_saves/: docs/screenshots/wtrap_{forest,mountain}.png (local only).
var frame: int = 0
var pl
const PLACES: Array = [&"forest", &"mountain"]
const SITES: Dictionary = {&"forest": Vector2(-44.0, -4.0), &"mountain": Vector2(-14.0, 6.0)}


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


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
	var i: int = (frame - 100) / 220
	if frame >= 100 and i < PLACES.size():
		var place: StringName = PLACES[i]
		var step: int = (frame - 100) % 220
		if step == 0:
			pl.switch_to(place)
		if step == 150:
			var p = pl.places[place]
			var now: int = pl.game.now()
			pl.game.wild_traps["wtrap:%s:0" % place] = {"set": now - 3000, "ready": now - 10}
			pl.game.wild_traps["wtrap:%s:1" % place] = {"set": now, "ready": now + 1200}
			pl.play._show_wild_traps(p)
			p.set_hour(11.0)
			var c: Vector2 = SITES[place]
			p.camera.target_position = Vector3(c.x, p.terrain.height(c.x, c.y) if p.terrain != null else 0.0, c.y + 1.5)
			p.camera.target_zoom = 0.12
		if step == 215:
			root.get_texture().get_image().save_png("res://docs/screenshots/wtrap_%s.png" % place)
	return frame >= 100 + 220 * PLACES.size()
