extends SceneTree
## D592: how many customers the town draws (its places, attractions, citizens; at most 48) and how many walk after a
## minute; the citizens' room (at most 24). A COPY of the owner's save in user://perf_saves/.
var frame: int = 0
var pl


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
	if frame == 60:
		pl.switch_to(&"market")
	var m = pl.places.get(&"market")
	if frame == 120:
		print("CROWD draws %d, limit %d; citizens %d of room %d (homes give %d)" % [m.visitors.customers_drawn(), m.visitors.max_visitors(),
			pl.game.residents.size(), pl.game.housing(), pl.game.housing_built()])
	if frame == 120 + 60 * 60:
		print("CROWD after a minute: %d walking (limit %d)" % [m.visitors.walking.size(), m.visitors.max_visitors()])
		return true
	return false
