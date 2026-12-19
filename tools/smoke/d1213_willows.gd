extends SceneTree
## D1213 (run with -- --no-save): no willow left in the market.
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
	if frame == 400:
		var mk = pl.play.places.places.market
		var n: int = 0
		for node in mk.find_children("*", "Node3D", true, false):
			if String(node.scene_file_path).contains("willow"):
				n += 1
				print("WILLOW ", node.get_path(), " ", node.global_position.round())
		print("WILLOWS IN MARKET: ", n)
		quit()
	return false
