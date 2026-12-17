extends SceneTree
## D832 on a COPY of the owner's save: the ticket office window, the ship chartered, the Lighthouse Island seen from
## above, the village up close, a place's restoration card, the place list. docs/screenshots/d838_*.png (local only).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d838_%s.png" % name)
	print("SHOT ", name)


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	var g = pl.game
	var play = pl.play
	var m = pl.places[&"market"]
	if frame == 60:
		play._overlay_busy = false
		g.level = maxi(g.level, 10)
		g.island["ship"] = true
		var have = false
		for p in g.market_pieces:
			if String(p.id) == "ship_ticket_office":
				have = true
		if not have:  # (a ticket office by the water: walk out to the south-east until the sea, step back)
			var at = Vector3.ZERO
			for i in 200:
				var q = Vector3(i * 0.8, 0, i * 0.6)
				if m.terrain.height(q.x, q.z) < -0.75:
					at = q - Vector3(6.4, 0, 4.8)
					break
			print("OFFICE NEAR ", at, " ok ", m.world._seed_near("ship_ticket_office", m.world.grid.cell_of(at), 20))
			m.world.sync()
	if frame == 120:
		print("SHIP ", play._island_ship, " at ", play._island_ship.position if play._island_ship != null else Vector3.INF)
		if play._island_ship != null:
			m.camera.target_position = play._island_ship.position
			m.camera.target_zoom = 0.45
	if frame == 200:
		_shot("ship")
		g.add_item(&"sea_glass", 30)
		play._overlay_busy = false
		play.open_ticket_office()
	if frame == 230:
		_shot("office")
		play._window.show_tab(1)
	if frame == 260:
		_shot("exchange")
		return true
	return false
