extends SceneTree
## D1231 (run with -- --no-save): the Make now window (matcha), and the Neighbours' wishes guide link's section.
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
		var rc = load("res://src/features/economy/priority_rules.gd").recipe_for(pl.play.game, "matcha")
		load("res://src/ui/game/make_picker.gd").open(pl.play, pl.play.game, rc, func(_n: int, _s: int) -> void: pass, "Tea house")
	if frame == 360:
		root.get_viewport().get_texture().get_image().save_png(OUT + "make_now.png")
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("make_picker.gd"):
				n.queue_free()
		pl.play.open_orders(pl.play.ORDERS_NEIGHBOURS)
	if frame == 420:
		print("ORDERS TAB ", pl.play._window.tab, " = ", pl.play._window.tabs[pl.play._window.tab][1])
		quit()
	return false
