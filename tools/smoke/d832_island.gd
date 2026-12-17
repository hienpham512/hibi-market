extends SceneTree
## D832 on a COPY of the owner's save: the ticket office window, the ship chartered, the Lighthouse Island seen from
## above, the village up close, a place's restoration card, the place list. docs/screenshots/d832_*.png (local only).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d832_%s.png" % name)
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
	if frame == 60:
		play._overlay_busy = false
		g.level = maxi(g.level, 10)
		g.coins += 10000
		for id in ["plank", "rope", "nail"]:
			g.add_item(StringName(id), 40)
		play.open_ticket_office()
	if frame == 110:
		_shot("ticket_office")
		play.close_window()
		g.island["ship"] = true  # (as the charter does: the request itself is tested in test_island_rules)
		g.island["restored"] = ["landing", "salt_house", "drying_racks"]  # (D834: their people, and three islanders)
		g.island["yields"] = {"landing": 0, "salt_house": 0}  # (D836: their baskets full)
		print("CHARTER ", g.island)
		load("res://src/ui/game/place_list.gd").island_ship = true
		pl.switch_to(&"island")
	if frame == 420:
		var p = pl.places[&"island"]
		p.camera.target_position = Vector3(0, 0, 4)
		p.camera.target_zoom = 1.0
		p.camera.snap()
	if frame == 470:
		_shot("overview")
		print("ISLANDERS ", pl.places[&"island"].view._people.keys())
		var p2 = pl.places[&"island"]
		p2.camera.target_position = Vector3(-16, 0, 30)
		p2.camera.target_zoom = 0.4
		p2.camera.snap()
	if frame == 520:
		_shot("landing")
		play.open_island_place(pl.places[&"island"], "landing")
	if frame == 560:
		_shot("landing_card")
		play.hud.bubble.close()
		var p3 = pl.places[&"island"]
		p3.camera.target_position = Vector3(36, 0, -30)
		p3.camera.target_zoom = 0.45
		p3.camera.snap()
	if frame == 610:
		_shot("lighthouse")
		load("res://src/ui/game/place_list.gd").open(play, &"island", g.level, func(_p): pass)
	if frame == 650:
		_shot("places")
		return true
	return false
