extends SceneTree
## D1210 (run with -- --no-save): Tetsu walked into the water swims at its surface (chest-deep), not along the bottom.
var frame: int = 0
var pl
var c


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
	var mk = pl.play.places.places.get(&"market")
	if frame == 500:
		for part in pl.play._tetsu:
			var e: Dictionary = pl.play._tetsu[part]
			if not e.node.has_meta(&"in_boat"):
				c = e.node
				c.stop_action()
				var into: Vector3 = e.seat + e.dir * 6.0
				c.walk(PackedVector3Array([into]), true)
				print("WALK ", part, " from ", c.position.round(), " to ", into.round())
				break
	if c != null and frame > 500 and frame % 30 == 0 and frame < 900:
		var ground: float = mk.walk_height(c.global_position.x, c.global_position.z)
		print("y=%.2f ground=%.2f water=%.2f in_water=%s" % [c.global_position.y, ground, c.swims_at, c._in_water])
	if frame == 900:
		quit()
	return false
