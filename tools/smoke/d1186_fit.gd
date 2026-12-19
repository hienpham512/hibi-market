extends SceneTree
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
		pl.play.open_chat(OS.get_environment("WHO") if OS.get_environment("WHO") != "" else "y16_chochin")
	if frame in [305, 320, 360]:
		var a = pl.play._chat._actor
		print("F", frame, " actor ", a.global_position, " scale ", a.scale, " cam ", pl.play._chat._cam.position)
		for m in a.find_children("*", "MeshInstance3D", true, false):
			print("   ", m.name, " vis ", m.is_visible_in_tree(), " aabb ", m.global_transform * m.get_aabb(), " skin ", m.skin != null)
	if frame == 362:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1186/chat_chochin_fit.png")
	if frame == 363:
		quit()
	return false
