extends SceneTree
## D1178 (run with -- --no-save): what each forest / mountain animal spot holds (its children, which are seen), and
## which finds come there.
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
	if frame == 100:
		pl.switch_to(&"forest")
	if frame == 300:
		pl.switch_to(&"mountain")
	if frame == 500:
		var mr = load("res://src/features/economy/market_rules.gd")
		for place in [&"forest", &"mountain"]:
			var p = pl.places.get(place)
			if p == null or p.layout == null:
				print(place, ": not loaded")
				continue
			var n_animal: int = 0
			for i in p.layout.pieces.size():
				var g: String = mr.forest_group(i, String(place))
				if g != "animal":
					continue
				n_animal += 1
				var node = p.piece_nodes[i] if i < p.piece_nodes.size() else null
				if node == null:
					continue
				var f = mr.forest_find(pl.play.game, pl.play.gather_key(i, place))
				var kids: Array = []
				for c in node.get_children():
					kids.append("%s:%s%s" % [c.name, c.get_class(), "" if (not c is Node3D or c.visible) else "(hidden)"])
				print(place, " #", i, " model ", p.layout.pieces[i].model.resource_path.get_file() if p.layout.pieces[i].model else "-", " find ", f.id if f else "-", " fmodel ", (f.model.get_file() if f and f.model != "" else "-"), " at ", Vector2(node.global_position.x, node.global_position.z).round(), " kids ", kids)
			print(place, " animal spots: ", n_animal)
		quit()
	return false
