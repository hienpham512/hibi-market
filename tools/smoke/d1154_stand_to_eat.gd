extends SceneTree
## D1154: goods thrown at a walking giant: it stops and eats them all, then walks on. Run with -- --no-save.
var frame: int = 0
var pl
var at0: Vector3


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
	if frame == 300:
		play.get_node(^"EventTest").giant_goods()
	if frame == 400:
		var liked: Array = load("res://src/features/events/giant_rules.gd").liked_now(play.game, ev.data).keys()
		for i in 5:
			ev.bar.picked.emit(String(liked[0]))
		at0 = ev.giant.position
		print("THROWN 5, queue ", ev._queue.size(), " walking ", not ev.giant.waypoints.is_empty())
	if frame == 520:
		print("2 s later: moved ", ev.giant.position.distance_to(at0), " m, queue ", ev._queue.size(), " walking ", not ev.giant.waypoints.is_empty())
	if frame == 800:
		print("after eating: moved ", ev.giant.position.distance_to(at0), " m, queue ", ev._queue.size(), " walking ", not ev.giant.waypoints.is_empty(), " meter ", ev._meter)
		return true
	return false
