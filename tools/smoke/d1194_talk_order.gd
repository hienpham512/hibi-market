extends SceneTree
## D1194 (run with -- --no-save): an untold order: a speech bubble over the customer; the chat tells it; its card opens.
var frame: int = 0
var pl
var who: String = ""


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1194/" + n)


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
	if frame > 400 and frame < 2400 and who.is_empty() and frame % 30 == 0:
		if frame % 300 == 0:
			print("WALKING ", mk.visitors.walking.size(), " at ", pl.play.places.current)
		for v in mk.visitors.walking.keys():
			var pr = mk.visitors.walking[v].profile
			var w: String = String(pr.id)
			var c = mk.present_ids.get(StringName(w))
			if c != null and c.visible and not pl.play.game.offers.has(w):
				who = w
				pl.play.game.offers[w] = {"who": w, "items": {"daikon": 2, "cabbage": 1}, "coins": 60, "xp": 4, "fox": 0, "seconds": 600, "tier": 0, "told": false}
				mk.camera.target_position = Vector3(c.global_position.x, mk.camera.target_position.y, c.global_position.z)
				mk.camera.target_zoom = 0.12
				print("UNTOLD ", who)
				break
		if who.is_empty():
			return false
		pl.play.close_all_modals()
		set_meta(&"at", frame)
	if not who.is_empty() and has_meta(&"at"):
		var f0: int = int(get_meta(&"at"))
		if frame == f0 + 90:
			_shot("talk_bubble.png")
			pl.play.open_chat(who)
		if frame > f0 + 120 and frame < f0 + 600 and frame % 40 == 0 and is_instance_valid(pl.play._chat):
			pl.play._chat._advance()
			pl.play._chat._advance()
		if frame == f0 + 650:
			var w = pl.play._window
			print("TOLD ", pl.play.game.offers.get(who, {}).get("told", "gone"), " window ", w.title if w != null and is_instance_valid(w) else "-")
			_shot("after_talk.png")
			quit()
	if frame == 2500:
		print("NO OFFER SEEN")
		quit()
	return false
