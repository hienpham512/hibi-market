extends SceneTree
## D1152: the tray with no Feed or bell (a click on a good feeds it), and the glowing bell over a shrine or the temple
## once the giant is near it (moved there for the shot). Nothing saved.
var frame: int = 0
var pl
var shrine_at: Vector2 = Vector2.INF


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var play = pl.play
	play.game.saving = false
	var ev = play.get_node(^"GiantEvent")
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		play.get_node(^"EventTest").release_giant("daidarabotchi", 1)
	if frame == 300:
		play.get_node(^"EventTest").giant_goods()
		var GR = load("res://src/features/events/giant_rules.gd")
		for e in GR.placed_defences(play.game):
			if e.def.bell:
				shrine_at = e.at
		print("BELL PLACES ", GR.placed_defences(play.game).filter(func(e): return e.def.bell).size())
	if frame == 360:
		var liked: Array = load("res://src/features/events/giant_rules.gd").liked_now(play.game, ev.data).keys()
		ev.bar.picked.emit(String(liked[0]))  # (a click on the first good's tile)
		print("THROWN ", ev._thrown)
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1152_tray.png")
	if frame == 420 and shrine_at != Vector2.INF and ev.giant != null:
		ev.giant.walk(PackedVector3Array())
		ev.giant.position = Vector3(shrine_at.x + 8.0, 0, shrine_at.y + 8.0)  # (near it, for the shot)
		var m = play.places.places[&"market"]
		m.camera.target_position = Vector3(shrine_at.x, m.camera.target_position.y, shrine_at.y)
		m.camera.target_zoom = 0.35
	if frame == 560:
		print("NEAR ", ev._near_bells(), " signs ", ev._bells.size())
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1152_bell.png")
		return true
	return false
