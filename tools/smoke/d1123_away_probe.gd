extends SceneTree
## D1123: a thief while the player is at the farm: the theft and its notice, the notice clicked (to the market), the
## thief shown running there with its time started, the plates. Screenshots in docs/screenshots/events/.
var frame: int = 0
var pl
var ev
var t0: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		if t0 == 0:
			frame = 0
		return false
	if frame == 30 and pl.title != null and t0 == 0:
		pl.title.continue_pressed.emit()
	if frame == 120 and t0 == 0:
		pl.play.places.switch_to(&"farm")
	if frame == 400 and t0 == 0:
		ev = pl.play.get_node_or_null(^"ThiefEvent")
		ev.set_process_unhandled_input(false)
		print("AT ", pl.play.places.current, " thief before ", pl.play.game.thief)
		ev.send_now("pickpocket")
		t0 = frame
	if t0 > 0 and frame == t0 + 180:
		var g = pl.play.game
		print("AWAY THEFT ", {"store": g.thief.get("store"), "away": g.thief.get("away"), "left": int(g.thief.get("until", 0)) - g.now(), "stolen": g.thief.get("stolen")})
		print("NOTES ", pl.play.notes.call("list_of", "thief") if pl.play.notes != null and pl.play.notes.has_method("list_of") else "-")
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1123_away_notice.png")
		ev._go_to_thief()  # (as a click on the notice)
	if t0 > 0 and frame == t0 + 600:
		var g = pl.play.game
		print("BACK AT ", pl.play.places.current, " phase=", ev.phase, " thief node=", ev.thief != null, " away=", g.thief.get("away"), " left=", int(g.thief.get("until", 0)) - g.now())
		if ev.thief != null:
			var m = pl.play.places.places[&"market"]
			m.camera.target_zoom = 0.15
			print("PLATE ", ev.thief.get_node_or_null(^"RarityPlate") != null)
	if t0 > 0 and frame == t0 + 700:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1123_back_at_market.png")
		return true
	return false
