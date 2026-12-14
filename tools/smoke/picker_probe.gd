extends SceneTree
## D563: a job chosen in the picker (the window refreshes, the field is rebuilt), then the picker opened again: no
## errors (a COPY of the owner's save in user://perf_saves/).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _field() -> Button:
	for b in root.find_children("*", "Button", true, false):
		if String(b.text).ends_with("▾") and b.is_visible_in_tree():
			return b
	return null


func _picker() -> Node:
	for n in root.get_children():
		if n.get_script() != null and String(n.get_script().resource_path).ends_with("card_picker.gd"):
			return n
	return null


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 120:
		pl.play.open_staff()
	for round_i in 2:
		var base: int = 160 + round_i * 90
		if frame == base:
			var f := _field()
			print("PICK field ", f != null)
			if f != null:
				f.pressed.emit()
		if frame == base + 20:
			var p := _picker()
			print("PICK picker open ", p != null)
			if p != null:
				var cards: Array = p.find_children("*", "Button", true, false).filter(func(x): return x.custom_minimum_size == Vector2(132, 92))
				print("PICK cards ", cards.size())
				if cards.size() > 2:
					cards[2 + round_i].pressed.emit()
	if frame == 360:
		print("PICK done")
		return true
	return false
