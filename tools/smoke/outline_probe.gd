extends SceneTree
## D571: the outline round a chosen thing's true size, in the market's and the farm's build modes (a COPY of the owner's
## save in user://perf_saves/): docs/screenshots/outline_market.png, outline_farm.png (local only).
var frame: int = 0
var pl
var uid: String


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
		pl.play.builder.toggle()
		pl.play.builder._choose(uid)
		m.set_hour(11.0)
		var n: Node3D = m.world.nodes.get(uid)
		if n != null:
			m.camera.target_position = n.global_position
		m.camera.target_zoom = 0.22
	if frame == 340:
		root.get_texture().get_image().save_png("res://docs/screenshots/outline_market.png")
		pl.play.builder._choose("")
		pl.play.builder.toggle()
		pl.switch_to(&"farm")
	var f = pl.places.get(&"farm")
	if frame == 460:
		var bm = pl.play.build
		bm.start()
		var n: Node3D = f.building_nodes.get(&"chicken_coop")
		if n != null:
			bm._show_ring_at(f, n)
			f.camera.target_position = n.global_position
		f.set_hour(11.0)
		f.camera.target_zoom = 0.22
	if frame == 580:
		root.get_texture().get_image().save_png("res://docs/screenshots/outline_farm.png")
		return true
	return false
