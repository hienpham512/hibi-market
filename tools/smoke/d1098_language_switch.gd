extends SceneTree
## D1098: the language changed while playing: the game reloads straight into play, its toolkit captions in the new
## language; then back to Vietnamese (the owner's setting kept).
var frame: int = 0
var phase: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _caption() -> String:
	for n in root.find_children("*", "Label", true, false):
		if n.text in ["Orders", "Đơn hàng", "注文"] or n.text.begins_with("注文"):
			return n.text
	return "?"


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if phase == 0 and frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if phase == 0 and frame == 120:
		print("BEFORE locale=", TranslationServer.get_locale(), " caption=", _caption())
		GameLanguage.set_language("ja")
		phase = 1
		frame = 0
		return false
	if phase == 1 and frame == 120:
		print("AFTER locale=", TranslationServer.get_locale(), " title=", pl.title, " hud=", pl.hud.visible, " caption=", _caption())
		GameLanguage.set_language("vi")
		phase = 2
		frame = 0
		return false
	if phase == 2 and frame == 120:
		print("BACK locale=", TranslationServer.get_locale(), " hud=", pl.hud.visible, " caption=", _caption())
		return true
	return false
