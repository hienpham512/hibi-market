extends SceneTree
## D1183 (run with -- --no-save): the owner: "I don't see the staff sellers in front of the shops anymore, day and
## night": every seller the save has, its node, shown or not, where.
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
	if frame < 200:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	if frame == 700:
		var g = pl.play.game
		print("HOUR ", pl.play.places.places.market.lighting.hour(), " giant ", g.giant.keys())
		for who in g.staff:
			var job := String(g.staff[who].job)
			if job.begins_with("store:"):
				var c = pl.play._seller_nodes.get(who)
				print("STAFF ", who, " ", job, " shift ", g.staff_type(String(who)).shift if g.staff_type(String(who)) else "?", " node ", c != null and is_instance_valid(c),
					" visible ", c.is_visible_in_tree() if c != null and is_instance_valid(c) else false, " vis ", c.visible if c != null and is_instance_valid(c) else false,
					" scale ", c.scale if c != null and is_instance_valid(c) else Vector3.ZERO, " shown_now ", c.get(&"_shown_now") if c != null and is_instance_valid(c) else null)
		var c0 = pl.play._seller_nodes.get("h02_teapot")
		var mk = pl.play.places.places.market
		if c0 != null:
			print("TEAPOT at ", c0.global_position, " store p89 at ", mk.layout.building(&"p89").position, " damaged ", g.damaged.keys())
			mk.camera.target_position = Vector3(c0.global_position.x, mk.camera.target_position.y, c0.global_position.z)
			mk.camera.target_zoom = 0.12
	if frame == 800:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("HOME") + "/Documents/GitHub/games/hibi-market/docs/screenshots/d1183/seller_night.png")
		quit()
	return false
