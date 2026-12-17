extends SceneTree
## D991: the day's pack as three cards: face up, shuffling, the choice, the picked one open and then the others. On a
## COPY of the owner's save (the day's list set done and unclaimed in the copy).
var frame: int = 0
var pl
var card


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame == 200:
		pl.game.day_orders["done"] = true
		pl.game.day_orders["claimed"] = false
		pl.game.next_uid = 1000 + int(OS.get_environment("PACK_SEED")) if OS.has_environment("PACK_SEED") else pl.game.next_uid
		print("DAY ", pl.game.day_orders.keys(), " done ", pl.game.day_orders.get("done"), " claimed ", pl.game.day_orders.get("claimed"))
		pl.play._open_day_pack()
	if frame == 260:
		print("OVERLAY busy ", pl.play._overlay_busy, " claimed now ", pl.game.day_orders.get("claimed"), " pack ", pl.game.day_orders.get("pack"))
	if frame > 200 and card == null:
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("pack_pick.gd"):
				card = n
				set_meta(&"at", frame)
	if card == null:
		return false
	var f: int = frame - int(get_meta(&"at"))
	if f == 60:
		root.get_texture().get_image().save_png("res://docs/screenshots/d991_1_face_up.png")
	if f == 150:
		root.get_texture().get_image().save_png("res://docs/screenshots/d991_2_shuffle.png")
	if f == 330:
		print("PHASE ", card._phase, " pack ", card.pack)
		root.get_texture().get_image().save_png("res://docs/screenshots/d991_3_choose.png")
		card._pick(1)
	if f == 390:
		root.get_texture().get_image().save_png("res://docs/screenshots/d991_4_picked.png")
	if f == 520:
		root.get_texture().get_image().save_png("res://docs/screenshots/d991_5_all_open.png")
		print("SHOT kinds ", card._kind_of, " close shown ", card._close_row.visible)
		return true
	return false
