extends SceneTree
## D1169: the giant reaches a building, its countdown starts over it, it pounds; at the end the building falls.
var frame: int = 0
var pl
var shot: bool = false
var started: String = ""


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var play = pl.play
	var ev = play.get_node(^"GiantEvent")
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		play.get_node(^"EventTest").release_giant("daidarabotchi", 1)
	if ev.giant != null and is_instance_valid(ev.giant) and frame > 120:
		var m = play.places.places[&"market"]
		m.camera.target_position = Vector3(ev.giant.global_position.x, m.camera.target_position.y, ev.giant.global_position.z)
		m.camera.target_zoom = 0.4
	if ev._cd_store != "" and started == "":
		started = ev._cd_store
		print("COUNTDOWN on ", started, " ", ev._cd_end - play.game.now(), " s, at t=", frame / 60)
	if started != "" and not shot and frame % 60 == 0 and ev._cd_store == started:
		shot = true
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1169_countdown.png")
	if started != "" and play.game.damaged.has(started):
		print("FELL ", started, " at t=", frame / 60, " damaged ", play.game.damaged.size())
		return true
	if frame == 5400:
		print("END damaged ", play.game.damaged.keys())
		return true
	return false
