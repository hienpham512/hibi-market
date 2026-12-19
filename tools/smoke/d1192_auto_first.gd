extends SceneTree
## D1192 (run with -- --no-save): the empty shops with a seller on shift: what the helpers do first.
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
	if frame == 300:
		var g = pl.play.game
		var mk = pl.play.places.places.market
		for slot in mk.layout.buildings:
			var t = g.lot_type(slot.id)
			if t != null and t.kind == 0 or true:
				if g.lot_type(slot.id) != null and slot.in_menu:
					print("SHOP ", slot.id, " ", g.lot_type(slot.id).id, " stock=", g.stock_total(slot.id), " on_shift=", g.sellers_at(String(slot.id)), " all=", g.sellers_at(String(slot.id), true))
		print("PLAYER FIRST ", pl.play.PriorityRules.active_first(g) if false else g.helpers_first)
		print("AUTO ", pl.play._auto_first())
		# empty the vegetable stall to see it asked for
		for slot in mk.layout.buildings:
			if not g.sellers_at(String(slot.id)).is_empty() and g.stock_total(slot.id) > 0:
				g.stock[String(slot.id)] = {}
				print("EMPTIED ", slot.id)
				break
		print("AUTO after ", pl.play._auto_first())
		print("TURN ", pl.play._first_in_turn())
		quit()
	return false
