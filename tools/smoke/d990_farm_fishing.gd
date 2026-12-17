extends SceneTree
## D990: fishing on the farm's stream, first person: the eyes, the rod and the float. On a COPY of the owner's save (a
## farm water part owned in the copy if none is).
var frame: int = 0
var pl
var part: String = ""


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
		if s != null and String(s.resource_path).ends_with("fish_start_card.gd") and not n.has_meta(&"ok"):
			n.set_meta(&"ok", true)
			n.decided.emit(true)
	if frame == 60:
		pl.switch_to(&"farm")
	if frame == 400:
		var farm = pl.places[&"farm"]
		var parts: Dictionary = pl.play.parts_of(farm)
		var smallest: String = ""
		for id in parts:  # (the narrowest water: the stream)
			if String(parts[id].water) == "river":
				smallest = String(id)
		for id in parts:
			if pl.game.water_plots.has(String(id)) and String(parts[id].water) == "river":
				smallest = String(id)
		part = smallest
		if not pl.game.water_plots.has(part):
			pl.game.water_plots.append(part)
		pl.game.farm_items["tool_rod"] = 5
		print("PART ", part, " ", parts[part].water)
		pl.play._fish_part(farm, part)
	if frame == 460:
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("fish_start_card.gd"):
				n.queue_free()
	if frame == 470:
		root.get_texture().get_image().save_png("res://docs/screenshots/d990_farm_fishing.png")
		var cast = pl.find_children("*", "", true, false).filter(func(n): return n.get_script() != null and String(n.get_script().resource_path).ends_with("fishing_cast.gd"))
		if not cast.is_empty():
			var c = cast[0]
			print("SHOT eye ", c._eye, " stand ", c.stand, " into ", c.into, " eye->float ", snappedf(Vector2(c.into.x - c._eye.x, c.into.z - c._eye.z).length(), 0.1))
		else:
			print("SHOT no cast")
		return true
	return false
