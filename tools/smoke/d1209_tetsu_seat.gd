extends SceneTree
## D1209 (run with -- --no-save): each Tetsu's seat: owned land, nothing on its cell.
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
		var grid = mk.world.grid
		for part in pl.play._tetsu:
			var e: Dictionary = pl.play._tetsu[part]
			var seat: Vector3 = e.get("dock", e.seat)
			var c: Vector2i = grid.cell_of(seat)
			print("TETSU %s seat=%s owned=%s object=%s half=%s ground=%s" % [part, seat.round(), grid.owned_cell(c), grid.object_at.get(c, ""), grid.half_cells.get(c, []), grid.ground_at.get(c, "")])
		quit()
	return false
