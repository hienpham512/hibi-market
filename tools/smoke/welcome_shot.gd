extends SceneTree
## D522: a newcomer welcomed at a home's door (a COPY of the owner's save in user://perf_saves/): waving with the camera
## close, then walking in: docs/screenshots/welcome_{wave,walk}.png (local only).
var frame: int = 0
var pl
var start: int = -1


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
	if frame == 60:
		pl.switch_to(&"market")
	if frame == 200:
		var m = pl.places[&"market"]
		m.set_hour(10.0)
		var home: String = ""
		for p in pl.game.market_pieces:
			var d = m.world.grid.piece_data(StringName(String(p.id)))
			if d != null and int(d.category) == 7 and not bool(p.get("bp", false)):
				home = String(p.uid)
		for k in 4:  # (room for a whole home's newcomers)
			if pl.game.residents.size() > 0:
				pl.game.residents.pop_back()
		pl.game.welcomed.erase(home)
		pl.game.next_move_in = 0
		print("WELCOME home ", home)
		var homes: Array[String] = [home]
		pl.play.welcome_residents(m, homes)
		start = frame
	if start > 0 and frame == start + 130:
		root.get_texture().get_image().save_png("res://docs/screenshots/welcome_wave.png")
	if start > 0 and frame == start + 260:
		root.get_texture().get_image().save_png("res://docs/screenshots/welcome_walk.png")
	return start > 0 and frame >= start + 270
