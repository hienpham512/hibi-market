extends SceneTree
## D570: a market stall at XL and a farm building at XL through the rules, then drawn (a COPY of the owner's save in
## user://perf_saves/): docs/screenshots/look_market.png, look_farm.png (local only).
var frame: int = 0
var pl
var uid: String
var at: Vector3


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		pl.switch_to(&"market")
	var m = pl.places.get(&"market")
	if frame == 220:
		for p in pl.game.market_pieces:
			var d = load("res://src/features/market_build/market_grid.gd").piece_data(StringName(String(p.id)))
			if d != null and int(d.category) == 3:
				uid = String(p.uid)
				break
		var b = root.get_node("Backend")
		var r = await b.submit(load("res://src/core/backend/backend_request.gd").new(&"set_piece_look", {"uid": uid, "size": 1.5}))
		print("LOOK market ", uid, " ", r.accepted)
		m.world.sync()
		var n: Node3D = m.world.nodes.get(uid)
		print("LOOK market node scale ", n.scale if n != null else "none")
		at = n.global_position if n != null else Vector3.ZERO
		m.set_hour(11.0)
		m.camera.target_position = at
		m.camera.target_zoom = 0.25
	if frame == 360:
		root.get_texture().get_image().save_png("res://docs/screenshots/look_market.png")
		pl.switch_to(&"farm")
	var f = pl.places.get(&"farm")
	if frame == 480:
		var b = root.get_node("Backend")
		var r = await b.submit(load("res://src/core/backend/backend_request.gd").new(&"set_piece_look", {"key": "building:cow_barn", "size": 1.5}))
		var n: Node3D = f.building_nodes.get(&"cow_barn")
		f.apply_look(n, "building:cow_barn")
		print("LOOK farm ", r.accepted, " scale ", n.scale if n != null else "none")
		f.set_hour(11.0)
		if n != null:
			f.camera.target_position = n.global_position
		f.camera.target_zoom = 0.3
	if frame == 620:
		root.get_texture().get_image().save_png("res://docs/screenshots/look_farm.png")
		return true
	return false
