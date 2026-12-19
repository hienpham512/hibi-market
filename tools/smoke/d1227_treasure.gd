extends SceneTree
## D1227 (run with -- --no-save): the sunken treasure chest's card has Open; opened, its pack's card.
var frame: int = 0
var pl
const SHOTS := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/"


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
		if pl.play.game.count(&"treasure_box") <= 0:
			pl.play.game.add_item(&"treasure_box", 1)
		pl.play.open_info("treasure_box")
	if frame == 340:
		root.get_viewport().get_texture().get_image().save_png(SHOTS + "treasure_card.png")
		pl.play._open_treasure()
	if frame == 480:
		root.get_viewport().get_texture().get_image().save_png(SHOTS + "treasure_open.png")
		print("chests left ", pl.play.game.count(&"treasure_box"))
		quit()
	return false
