extends SceneTree
var frame: int = 0
var pl
var done: int = 0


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
	if frame == 100:
		pl.switch_to(&"market")
		pl.places[&"market"].set_hour(11.0)
	if frame > 300 and frame % 30 == 0 and done < 6:
		for c in pl.places[&"market"].find_children("*", "", true, false):
			if c.get_script() == null or not String(c.get_script().resource_path).ends_with("market_character.gd") or c.has_meta(&"probed"):
				continue
			for sp in c.find_children("*", "Sprite3D", true, false):
				if (sp as Sprite3D).texture != null and (sp as Sprite3D).visible and not String(sp.get_path()).contains("Glint"):
					c.set_meta(&"probed", true)
					done += 1
					var sk = c.find_children("*", "Skeleton3D", true, false)
					var bones: Array = []
					if not sk.is_empty():
						for b in ["hand.r", "hand.l", "upperarm.l", "lowerarm.l"]:
							bones.append(b + ":" + str(sk[0].find_bone(b)))
					print("CHAR ", c.name, " sprite at ", c.get_path_to(sp), " rel ", (sp.global_position - c.global_position).snapped(Vector3.ONE * 0.01), " px ", sp.pixel_size, " bones ", bones)
					break
	return frame > 2500 or done >= 6
