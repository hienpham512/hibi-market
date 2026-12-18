extends SceneTree
## D1148: a hungry giant smashes every building and service it reaches (no limit), at its time-up all near it.
## Nothing saved.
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
	var play = pl.play
	play.game.saving = false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		play.get_node(^"EventTest").release_giant("daidarabotchi", 0)
	if frame == 2600:
		print("WALKING smashed ", play.game.damaged.keys())
		play.get_node(^"EventTest").giant_time_up()
	if frame == 2900:
		var names: Array = []
		for uid in play.game.damaged:
			var GR = load("res://src/features/events/giant_rules.gd")
			names.append(uid)
		print("AFTER TIME-UP smashed ", names.size(), " ", names)
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1148_smash_all.png")
		return true
	return false
