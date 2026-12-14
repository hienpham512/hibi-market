extends SceneTree
## D583: the level-up card with staff first (docs/screenshots/levelup_staff.png), the vegetable stall's top-level goal
## counted, the bamboo grove's bamboo (a COPY of the owner's save in user://perf_saves/).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == 200:
		var g = pl.game
		for goal in pl.play.goals:
			if String(goal.id) == "c7_upgrade":
				print("D583 stall goal: ", g.goal_have(goal), " of ", goal.target)
		var lv: int = 0
		for d in g.staff_types.values():
			if int(d.role) == 1 and d.unlock_level > 1:
				lv = d.unlock_level
				break
		pl.hud.close_popups()
		pl.play._level_card(lv)
		print("D583 level card at ", lv)
		var key: String = ""
		for k in g.orchard:
			if String(g.orchard[k].tree) == "bamboo_grove":
				key = String(k)
		if key.is_empty():
			key = "tree:900:900"
			g.orchard[key] = {"tree": "bamboo_grove", "planted_at": 0, "picked_at": 0}
		g.orchard[key]["planted_at"] = 0
		g.orchard[key]["picked_at"] = 0
		g.orchard[key].erase("care")
		var before: int = int(g.storehouse.get("bamboo", 0))
		var r = await root.get_node("Backend").submit(load("res://src/core/backend/backend_request.gd").new(&"pick_fruit", {"plot": key}))
		print("D583 bamboo pick accepted ", r.accepted, " ", r.data, " bamboo ", before, " -> ", int(g.storehouse.get("bamboo", 0)))
	if frame == 260:
		root.get_texture().get_image().save_png("res://docs/screenshots/levelup_staff.png")
		return true
	return false
