extends SceneTree
## D1219 (run with -- --no-save): notes with goods' pictures and long words, the list opened: none overlapping.
var frame: int = 0
var pl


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
	if frame == 300:
		for i in 2:
			pl.play.notes.post("giant", "Mikoshi-nyūdō is coming soon! Have its favourite goods ready: Tea leaves (18), Persimmons (0), Mulberries (0), Yuzu (4). Tip: build a shrine or the temple in its way, then ring its bell when the giant is near.", null, "portrait:e08_mikoshi_nyudo", "", -1, "", ["tea_leaves", "persimmon", "mulberry", "yuzu"])
		pl.play.open_notifications()
	if frame == 380:
		var rows: Array = []
		for n in root.find_children("*", "Button", true, false):
			if n.is_visible_in_tree() and n.custom_minimum_size.y >= 52 and n.get_child_count() > 0 and n.get_child(0) is HBoxContainer:
				rows.append(n)
		for i in mini(rows.size(), 4):
			var b: Button = rows[i]
			print("ROW ", i, " y=", b.global_position.y, " h=", b.size.y, " need=", (b.get_child(0) as Control).get_combined_minimum_size().y)
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/notes_fit.png")
		quit()
	return false
