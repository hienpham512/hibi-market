extends SceneTree
## D1235 (run with -- --no-save): Priority → Crops with Make now…, and its window (daikon).
var frame: int = 0
var pl
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/"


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
	if frame < 250:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 300:
		pl.play.open_priority(3)
	if frame == 360:
		root.get_viewport().get_texture().get_image().save_png(OUT + "priority_crops.png")
		load("res://src/ui/game/grow_picker.gd").open(pl.play, pl.play.game, "daikon", func(_n: int, _s: int) -> void: pass)
	if frame == 420:
		root.get_viewport().get_texture().get_image().save_png(OUT + "grow_make_now.png")
		quit()
	return false
