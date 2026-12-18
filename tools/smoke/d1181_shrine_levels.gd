extends SceneTree
## D1181 (run with -- --no-save): a shrine at level 1, then 2 (the upgrade moment mid-way), then 3: shots of each.
var frame: int = 0
var pl
var uid: String = "p114"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_DIR").path_join(name))


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 240:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	var m = pl.places[&"market"]
	if frame == 200:
		if pl.play._window != null and is_instance_valid(pl.play._window):
			pl.play._window.queue_free()
		pl.play.game.shrine_levels[uid] = 1
		pl.play._dress_guardians()
		m.focus_upgrade(m.world.nodes[uid])
	if frame == 330:
		_shot("d1181_lv1.png")
		pl.play.game.shrine_levels[uid] = 2
		pl.play._dress_guardians()
		pl.play._guardian_upgrade_fx(uid)
	if frame == 390:
		_shot("d1181_lv2_moment.png")
	if frame == 560:
		_shot("d1181_lv2.png")
		pl.play.game.shrine_levels[uid] = 3
		pl.play._dress_guardians()
		pl.play._guardian_upgrade_fx(uid)
	if frame == 760:
		_shot("d1181_lv3.png")
		quit()
	return false
