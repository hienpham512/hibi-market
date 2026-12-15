extends SceneTree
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
	if frame == 150:
		for o in pl.game.taken:
			print("ORDER ", o.get("who"), " ", o.get("items"), " -> ", pl.play.order_short_reason(o))
		print("WHY matcha_latte: ", pl.play.why_short("matcha_latte"))
		for who in pl.game.staff:
			if String(pl.game.staff[who].get("job", "")) == "orders":
				print("KEEPER ", who, " rush=", pl.game.staff[who].get("rush", false))
		return true
	return false
