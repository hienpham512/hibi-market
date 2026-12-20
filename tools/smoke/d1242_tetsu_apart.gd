extends SceneTree
## D1242 (polish-05 §0; run with -- --no-save): one Old Tetsu per owned market water part, each with his line in his
## own part, no two closer than GamePlay.TETSU_APART.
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
		var owned: int = 0
		for id in pl.play.game.water_plots:
			if not String(id).begins_with("farm_") and load("res://src/features/economy/market_rules.gd").water_plots(mk.terrain).has(String(id)):
				owned += 1
		var seats: Array = []
		for part in pl.play._tetsu:
			var e: Dictionary = pl.play._tetsu[part]
			var seat: Vector3 = e.seat
			seats.append(Vector2(seat.x, seat.z))
			print("TETSU %s seat=%s" % [part, seat.round()])
		var least: float = INF
		for i in seats.size():
			for j in range(i + 1, seats.size()):
				least = minf(least, (seats[i] as Vector2).distance_to(seats[j]))
		for id in pl.play.game.water_plots:
			if not String(id).begins_with("farm_") and not pl.play._tetsu.has(String(id)):
				var wp: Dictionary = load("res://src/features/economy/market_rules.gd").water_plots(mk.terrain)
				print("TETSU no fisherman at ", id, " mapped=", wp.has(String(id)), " info=", wp.get(String(id), {}))
		print("TETSU owned_parts=%d fishermen=%d closest=%.1f m (apart %.1f)" % [owned, seats.size(), least, pl.play.TETSU_APART])
		quit()
	return false
