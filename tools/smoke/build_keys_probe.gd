extends SceneTree
## D571, D572: the build modes: a chosen thing's soft patch under its whole base and the keys' hint; + resizes it; a
## drag picks it up (Sell and Put back over it) (a COPY of the owner's save in user://perf_saves/):
## docs/screenshots/keys_market.png, keys_market_drag.png, keys_farm.png (local only).
var frame: int = 0
var pl
var uid: String


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _key(code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	root.push_input(e)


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
	if frame == 300:
		_key(KEY_EQUAL)
	if frame == 380:
		print("KEYS market size now ", load("res://src/features/economy/market_rules.gd").find_piece(pl.game, uid).get("size", 1.0))
		root.get_texture().get_image().save_png("res://docs/screenshots/keys_market.png")
		pl.play.builder._start_move(uid)
	if frame == 440:
		root.get_texture().get_image().save_png("res://docs/screenshots/keys_market_drag.png")
		pl.play.builder._cancel()
		pl.play.builder.toggle()
		pl.switch_to(&"farm")
	var f = pl.places.get(&"farm")
	if frame == 560:
		var bm = pl.play.build
		bm.start()
		var n: Node3D = f.building_nodes.get(&"chicken_coop")
		var slot = f.layout.building(&"chicken_coop")
		bm._choose({"type": "building", "slot": slot, "node": n})
		if n != null:
			f.camera.target_position = n.global_position
		f.set_hour(11.0)
		f.camera.target_zoom = 0.22
	if frame == 680:
		root.get_texture().get_image().save_png("res://docs/screenshots/keys_farm.png")
		for k in pl.game.orchard:
			if String(k).begins_with("tree:"):
				var holder = pl.play._free_tree_node(f, String(k))
				if holder != null:
					pl.play.build._choose({"type": "tree", "key": String(k), "node": holder})
					f.camera.target_position = holder.global_position
					break
	if frame == 800:
		root.get_texture().get_image().save_png("res://docs/screenshots/keys_tree.png")
		return true
	return false
