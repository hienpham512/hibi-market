extends SceneTree
## D1157–D1159: it comes in by the gate; goods thrown count at once (it stands still); a building it smashes shakes,
## lurches and sinks, dust bursting, planks flying. Run with -- --no-save (or in the test copy).
var frame: int = 0
var pl
var smashed_seen: int = 0
var shot: int = 0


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
	var ev = play.get_node(^"GiantEvent")
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		play.get_node(^"EventTest").release_giant("daidarabotchi", 1)
	if frame == 160 and ev.giant != null:
		var gate: Vector3 = play.places.places[&"market"].layout.gate_point
		print("ENTERS at ", ev.giant.position, " gate ", gate, " d=", Vector2(ev.giant.position.x, ev.giant.position.z).distance_to(Vector2(gate.x, gate.z)))
	if frame == 300:
		play.get_node(^"EventTest").giant_goods()
	if frame == 400:
		var liked: Array = load("res://src/features/events/giant_rules.gd").liked_now(play.game, ev.data).keys()
		var before: float = ev._meter
		for i in 3:
			ev.bar.picked.emit(String(liked[1]))
		print("THROWN 3: meter ", before, " -> ", ev._meter, " of ", play.game.giant.get("need"), " (at once)")
	if ev.giant != null and is_instance_valid(ev.giant):
		var m = play.places.places[&"market"]
		m.camera.target_position = Vector3(ev.giant.global_position.x, m.camera.target_position.y, ev.giant.global_position.z)
		m.camera.target_zoom = 0.4
	if play.game.damaged.size() > smashed_seen:
		smashed_seen = play.game.damaged.size()
		shot = frame + 12
	if shot > 0 and frame == shot:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1159_smash_%d.png" % smashed_seen)
		print("SMASH shot ", smashed_seen)
		if smashed_seen >= 2:
			return true
	if frame == 3600:
		return true
	return false
