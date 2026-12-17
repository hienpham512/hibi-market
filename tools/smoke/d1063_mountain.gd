extends SceneTree
## D1063: a COPY of the owner's save on the mountain: the open area's objects; does a click find them; a swing's answer.
var frame: int = 0
var pl
var out_dir: String = ""


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://load_probe/"
	out_dir = OS.get_environment("SHOT_DIR")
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
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd") or String(s.resource_path).ends_with("need_card.gd") or String(s.resource_path).ends_with("pack_pick.gd") or String(s.resource_path).ends_with("level_up_card.gd")):
			n.queue_free()
	if frame == 100:
		pl.switch_to(&"mountain")
	if frame == 300:
		var MC = load("res://src/features/mountain/mountain_clear_rules.gd")
		var g = pl.play.game
		print("is_open(middle) = ", MC.is_open(g, MC.FIRST))
		print("MOUNTAIN state: ", JSON.stringify(g.mountain).substr(0, 300))
		print("open areas: ", g.mountain.get("open", []), "  openable: ", MC.openable(g), "  level ", g.level, " next needs ", MC.level_for_next(g))
		var objs: Array = MC.objects(MC.FIRST)
		var left: int = 0
		for i in objs.size():
			if not MC.is_cleared(g, MC.FIRST, i):
				left += 1
		print("middle area: ", objs.size(), " objects, ", left, " left; progress ", MC.progress(g, MC.FIRST))
		var tools: Dictionary = {}
		for k in MC.KINDS:
			tools[String(MC.KINDS[k].tool)] = int(g.farm_items.get(String(MC.KINDS[k].tool), 0))
		print("tools: ", tools)
	if frame == 320:
		var MC2 = load("res://src/features/mountain/mountain_clear_rules.gd")
		var objs2: Array = MC2.objects(MC2.FIRST)
		for i in objs2.size():
			if not MC2.is_cleared(pl.play.game, MC2.FIRST, i):
				_swing(i)
				break
	if frame == 400:
		print("DONE")
		return true
	return false


func _swing(i: int) -> void:
	var MC3 = load("res://src/features/mountain/mountain_clear_rules.gd")
	var r = await pl.play.ask(&"mountain_swing", {"area": MC3.FIRST, "index": i, "swings": 1})
	print("SWING object ", i, ": accepted=", r.accepted, " error=", r.error, " data=", r.data)
