extends SceneTree
## D1238 (run with -- --no-save): a pack's claim clicked three times quickly: one reward card, none after it closes.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _cards() -> int:
	var n: int = 0
	for c in root.find_children("*", "CanvasLayer", true, false):
		var sc = c.get_script()
		if sc != null and String(sc.resource_path).get_file() == "pack_pick.gd" and not c.is_queued_for_deletion():
			n += 1
	return n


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
		pl.play.game.chapter_packs["99"] = "waiting"
		for i in 3:
			pl.play._open_chapter_pack(99)
	if frame == 400:
		print("CARDS open after 3 clicks: ", _cards())
		for c in root.find_children("*", "CanvasLayer", true, false):
			var sc = c.get_script()
			if sc != null and String(sc.resource_path).get_file() == "pack_pick.gd":
				c.emit_signal("closed")
				c.queue_free()
	if frame == 520:
		print("CARDS after closing: ", _cards(), "  opening flag ", pl.play._pack_opening)
		quit()
	return false
