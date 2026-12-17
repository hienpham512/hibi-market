extends SceneTree
## D1060: a COPY of the owner's save in the forest: each gatherer's cycle (walk, work with the tool, gathered, the next
## nearest spot, rest), logged every second, with shots while working.
var frame: int = 0
var pl
var shots: int = 0
var out_dir: String = ""
var last: Dictionary = {}


func _initialize() -> void:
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
	if frame == 200:
		pl.switch_to(&"forest")
	if frame > 220 and frame % 60 == 0:
		for who in pl.play._forest_crew:
			var c = pl.play._forest_crew[who]
			if not is_instance_valid(c):
				continue
			c.shown = 0
			var w = c.get_node_or_null("GatherWork")
			var line: String = "%s %s act=%s work=%s busy=%s rest=%s" % [who, c.state, c.action, (w.kind if w != null else "-"), pl.play._crew_busy.has(who), c.has_meta(&"resting")]
			if line != String(last.get(who, "")):
				print("t=", frame / 60, " ", line, " at ", Vector2(c.position.x, c.position.z).round())
				last[who] = line
			if w != null and shots < 3 and frame % 300 == 0:
				var cam = pl.places[&"forest"].camera
				cam.target_position = Vector3(c.global_position.x, cam.target_position.y, c.global_position.z)
				cam.target_zoom = 0.12
			if w != null and shots < 3 and frame % 300 == 120:
				shots += 1
				get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("d1060_cycle_%d.png" % shots))
	if frame > 300 and frame % 20 == 0:  # (D1089: the player's tool pictures over the spots while they work)
		var f = pl.places[&"forest"]
		var n: int = 0
		for sp in f.find_children("*", "Sprite3D", true, false):
			if sp.get_parent() != null and sp.get_parent().get_parent() == f and sp.texture != null:
				n += 1
		if n > int(get_meta("tools_seen", 0)):
			set_meta("tools_seen", n)
	if frame == 5400:
		print("TOOL pictures seen at once over the spots: ", get_meta("tools_seen", 0))
		print("DONE")
		return true
	return false
