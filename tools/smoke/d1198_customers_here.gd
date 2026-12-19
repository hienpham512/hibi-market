extends SceneTree
## D1198 (run with -- --no-save): the customers' count clicked: who is in town; a profile's Orders tab.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/" + n)


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 200:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	if frame == 800:
		pl.play.close_all_modals()
		pl.play.hud.customers_pressed.emit()
	if frame == 860:
		_shot("customers_here.png")
		var mk = pl.play.places.places.market
		for c in mk.visitors.walking.keys():
			var w: String = String(mk.visitors.walking[c].profile.id)
			pl.play.game.offers[w] = {"who": w, "items": {"daikon": 2, "cabbage": 1}, "coins": 60, "xp": 4, "fox": 0, "seconds": 600, "tier": 0, "told": true}
			pl.play.close_all_modals()
			pl.play.open_npc_card(w)
			pl.play._window.show_tab(2)
			break
	if frame == 920:
		_shot("profile_orders.png")
		quit()
	return false
