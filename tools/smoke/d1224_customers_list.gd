extends SceneTree
## D1224 (run with -- --no-save): the Customers window: one list (talked with), no tab strip; a profile with Talk.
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
		pl.play.open_customers_met()
	if frame == 360:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/customers_list.png")
		pl.play.close_window()
		pl.play.open_npc_card("c03_mio")
	if frame == 420:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/profile_talk.png")
		quit()
	return false
