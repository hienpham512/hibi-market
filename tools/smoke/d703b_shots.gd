extends SceneTree
var frame: int = 0
var pl
var menu


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d703_%s.png" % name)
	print("SHOT ", name)


func _is(n: Node, file: String) -> bool:
	return n.get_script() != null and String(n.get_script().resource_path).ends_with(file)


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "", true, false):
			if _is(n, "story_scene.gd") or _is(n, "day_over_card.gd"):
				n.queue_free()
	var play = pl.play if frame > 40 else null
	match frame:
		150:
			var pick: String = "azuki"
			var f: Dictionary = play.short_fix(pick)
			print("FIX ", pick, " -> ", f.icon)
			f.go.call()
		300:
			shot("fix_store")
			for n in root.find_children("*", "", true, false):
				if _is(n, "catalog_window.gd"):
					n.queue_free()
		320:
			menu = load("res://src/ui/title/title_overlay.gd").new()
			menu.in_game = true
			root.add_child(menu)
		340:
			menu._show_settings(true)
		400:
			shot("settings")
			for b in menu.find_children("*", "Button", true, false):
				if (b as Button).text.contains("▾"):
					(b as Button).pressed.emit()
					break
		460:
			shot("settings_lang")
			return true
	return false
