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
		return true
	return false
