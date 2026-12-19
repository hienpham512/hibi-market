extends SceneTree
## D1214 (run with -- --no-save): the speech bubble over a customer with an untold order, before and after the talk.
var frame: int = 0
var pl
var who: String = ""
var node: Node3D


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _icon() -> String:
	var s = pl.play._labels.get(node)
	if s == null or not is_instance_valid(s) or not s.visible or s.texture == null:
		return "(none)"
	return String(s.texture.resource_path).get_file()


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
	var mk = pl.play.places.places.get(&"market")
	if frame == 600:
		for v in mk.visitors.walking.keys():
			var w: String = String(mk.visitors.walking[v].profile.id)
			var c = mk.present_ids.get(StringName(w))
			if c != null and c.visible and not pl.play.game.offers.has(w) and not pl.play.game.requests.has(w):
				who = w
				node = c
				pl.play.game.offers[w] = {"who": w, "items": {"daikon": 1}, "coins": 30, "xp": 2, "fox": 0, "seconds": 600, "tier": 0, "told": false}
				break
	if frame == 660:
		print("BEFORE talk: ", who, " icon=", _icon())
		pl.play.open_chat(who)
	if frame == 720:
		print("AFTER talk (chat open): told=", pl.play.game.offers[who].get("told"), " icon=", _icon())
		pl.play._chat.close()
	if frame == 760:
		print("AFTER chat closed: icon=", _icon())
		pl.play.open_customers_here()
	if frame == 800:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/here_after_talk.png")
		quit()
	return false
