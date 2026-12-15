extends SceneTree
## A level-3 Tetsu with a full bag walks round (log); a shop's seats close (docs/screenshots/d733_seats.png).
var frame: int = 0
var pl
var part: String = ""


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
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
				n.queue_free()
	var play = pl.play if frame > 40 else null
	var m = pl.places.get(&"market")
	match frame:
		100:
			pl.switch_to(&"market")
			m.set_hour(11.0)
		300:
			var g = pl.game
			var fish: String = ""
			for it in g.items.values():
				if it.kind == 4 and play._tetsu_places(m, [String(it.id)]).size() > 0:
					fish = String(it.id)
					break
			print("FISH taken by places: ", fish, " places ", play._tetsu_places(m, [fish]).map(func(s): return String(s.id)))
			if g.tetsu.is_empty() or fish.is_empty():
				return true
			part = String(g.tetsu.keys()[0])
			var t: Dictionary = g.tetsu[part]
			t["level"] = 3
			t["until"] = g.now() + 99999
			t["basket"] = {fish: 12}
			g.tetsu[part] = t
			play._tetsu[part].next_round = 0
		600, 1200, 1800, 2400, 3000:
			var e: Dictionary = play._tetsu.get(part, {})
			var c = e.get("node")
			print("T", frame, " busy=", e.get("busy"), " pos=", (c.position.snapped(Vector3.ONE * 0.1) if c != null else null), " bag=", pl.game.tetsu[part].basket)
		3050:
			var holder = null
			for n in m.get_children():
				if String(n.name).begins_with("Seats_") and n.get_child_count() > 0:
					holder = n
					break
			if holder != null:
				var mid := Vector3.ZERO
				for ch in holder.get_children():
					mid += (ch as Node3D).global_position
				m.camera.target_position = mid / holder.get_child_count()
				m.camera.target_zoom = 0.13
			play.hud.visible = false
			print("SEATS ", holder.name if holder != null else "none")
		3180:
			root.get_texture().get_image().save_png("res://docs/screenshots/d733_seats.png")
			return true
	return false
