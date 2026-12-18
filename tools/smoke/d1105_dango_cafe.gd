extends SceneTree
## D1105: the dango café's dishes (dango, mitarashi, goma) on the owner's save.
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
	if frame == 90:
		var g = pl.play.game
		var m = pl.places[&"market"]
		for slot in m.layout.buildings:
			var t = g.lot_type(String(slot.id))
			if t != null and String(t.id) == "dango_cafe":
				print("DISHES ", load("res://src/features/market/stall_kitchen.gd").recipes_for(g, t.id).map(func(r): return String(r.id)))
				pl.play.open_store(m, slot)
				break
	if frame == 200:
		root.get_texture().get_image().save_png("res://docs/screenshots/d1105_dango_cafe.png")
		return true
	return false
