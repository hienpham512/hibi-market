extends SceneTree
## D693: the catch card, a common and a legendary (docs/screenshots/catch_card_<id>.png).
var frame: int = 0
var pl
var card


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	for spec in [[20, "maguro", true], [120, "ugui", false]]:
		if frame == spec[0]:
			if pl.title != null:
				pl.title.visible = false
			if card != null:
				card.queue_free()
			card = load("res://src/ui/game/fish_catch_card.gd").new()
			card.item = pl.game.items[StringName(spec[1])]
			card.count = 1
			card.first = spec[2]
			card.picture = load("res://src/ui/icons/icons.gd").best(spec[1])
			root.add_child(card)
		if frame == spec[0] + 70:
			root.get_texture().get_image().save_png("res://docs/screenshots/catch_card_%s.png" % spec[1])
	return frame > 200
