extends SceneTree
## 11 Dec: a ripe plot clicked (tap_field) must harvest. Untyped (a -s script).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://test_saves_probe/"  # (polish-03: never the player's own save)
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30:
		if pl.title != null:
			pl.title.queue_free()
		pl.game.tutorial_active = false
		pl.game.story_seen.append(pl.game.chapter)
		pl._start()
	if frame == 60:
		pl.switch_to(&"farm")
	if frame == 200:
		_try()
	return frame > 320


func _try() -> void:
	var play = pl.play
	var f = pl.places[&"farm"]
	var g = pl.game
	for i in f.layout.pieces.size():
		var piece = f.layout.pieces[i]
		if piece.kind != 6 or f.piece_nodes[i] == null:
			continue
		var key: String = play.field_key(i)
		if not g.fields.has(key):
			continue
		g.fields[key]["at"] = 0
		g.fields[key]["planted_at"] = 0
		print("PROBE field ", key, " ", g.fields[key], " growth ", play.MarketRules.growth(g, key) if false else 0)
		play.tap_field(f, i, piece)
		await create_timer(1.0).timeout
		print("PROBE after: held=", play.held, " still there=", g.fields.has(key))
		return
	print("PROBE no planted field")
