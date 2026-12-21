extends SceneTree
## D1263 (run with -- --no-save): how long GamePlay._show_fishers and the sea tick take on the owner's save.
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
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	if frame == 500:
		var mk = pl.play.places.places.market
		for i in 5:
			var t0: int = Time.get_ticks_usec()
			pl.play._show_fishers(mk)
			print("COST _show_fishers %.2f ms (fishermen %d)" % [(Time.get_ticks_usec() - t0) / 1000.0, pl.play._tetsu.size()])
		for i in 3:
			var t1: int = Time.get_ticks_usec()
			pl.play._services_tick()
			print("COST _services_tick %.2f ms" % [(Time.get_ticks_usec() - t1) / 1000.0])
		quit()
	return false
