extends SceneTree
## D1093: a resting gatherer in the forest shows "Resting · m:ss" over his head (owner's save).
var frame: int = 0
var pl
var who: String = ""
var g0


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
	if frame > 60 and frame % 30 == 0:
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.queue_free()
	if frame == 120:
		var g = pl.play.game
		g0 = g
		for k in g.staff.keys():
			if String(g.staff[k].job) == "gather":
				who = String(k)
				break
		print("GATHERER ", who, " now=", g.now())
		var gh = load("res://src/features/forest/gather_helper_rules.gd")
		g.staff[who]["gather_from"] = g.now() - int(gh.WORK) - 2  # (just into his rest)
		pl.switch_to(&"forest")
	if frame == 420:
		var c = pl.play._forest_crew.get(who)
		var tag = c.get_node_or_null(^"RestTag") if c != null else null
		print("NOW ", pl.play.game.now(), " FROM ", pl.play.game.staff[who].get("gather_from"), " same=", pl.play.game == g0, " crew=", pl.play._forest_crew.keys())
		print("TAG ", tag.text if tag != null else "none", " visible=", tag.visible if tag != null else false,
			" status=", load("res://src/features/forest/gather_helper_rules.gd").status(pl.play.game, who))
		root.get_texture().get_image().save_png("res://docs/screenshots/d1093_rest_tag.png")
		return true
	return false
