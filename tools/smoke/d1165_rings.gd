extends SceneTree
## D1165: while a giant visits, the shrines' and the temple's rings glow on the ground, sparkles rising. Nothing saved.
var frame: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var play = pl.play
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 90:  # (one shrine at level 3, in memory only, to see its second ring)
		var GR0 = load("res://src/features/events/giant_rules.gd")
		for e in GR0.placed_defences(play.game):
			if e.def.guardian and String(e.uid) != "f4":
				play.game.shrine_levels[String(e.uid)] = 3
				break
	if frame == 100:
		play.get_node(^"EventTest").release_giant("daidarabotchi", 1)
	if frame == 220:
		var GR = load("res://src/features/events/giant_rules.gd")
		var m = play.places.places[&"market"]
		var ev = play.get_node(^"GiantEvent")
		print("RINGS ", ev._rings.size())
		for e in GR.placed_defences(play.game):
			if e.def.guardian:
				var at: Vector2 = e.at
				m.camera.target_position = Vector3(at.x, m.camera.target_position.y, at.y)
				m.camera.target_zoom = 0.5
				print("LOOK at ", e.uid, " r=", e.radius)
				break
	if frame == 300:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1165_rings.png")
		var GR2 = load("res://src/features/events/giant_rules.gd")
		var m2 = play.places.places[&"market"]
		for e2 in GR2.placed_defences(play.game):
			if e2.def.guardian and int(e2.level) == 3:
				var at2: Vector2 = e2.at
				m2.camera.target_position = Vector3(at2.x, m2.camera.target_position.y, at2.y)
				m2.camera.target_zoom = 0.4
	if frame == 380:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1168_ring_lv3.png")
		return true
	return false
