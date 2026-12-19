extends SceneTree
## D1225 (run with -- --no-save): the thief's held notice has a ✕ that closes it; a click on its words still opens.
var frame: int = 0
var pl
var opened: int = 0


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
	var hud = pl.play.hud
	if frame == 300:
		hud.toast("A thief is taking goods at the Tea stall! Catch it! Click here to see.", Color(1, 0.4, 0.3), "guard", true, func() -> void: opened += 1)
	if frame == 340:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/toast_x.png")
		print("X visible ", hud._toast_x.visible, " pill ", hud._toast_pill.visible)
		hud._toast_x.pressed.emit()
	if frame == 420:
		print("after ✕: pill ", hud._toast_pill.visible, " opened ", opened)
		quit()
	return false
