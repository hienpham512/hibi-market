extends SceneTree
## D790 (the owner: "ground error, the same in town": flat hard-edged patches under the fish pond and the Inari shrine):
## on a COPY of the owner's save, pictures of the farm's pond and the market's shrine up close, and what is said about
## the ground there: the grass cleared under each (its footprint), and the market's path map at the shrine's cells.
## docs/screenshots/d790_*.png (local only).
var frame: int = 0
var pl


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
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame == 60:
		pl.switch_to(&"farm")
	if frame == 200:
		var f = pl.places[&"farm"]
		var node = f.building_nodes.get(&"fish_pond")
		var foot = load("res://src/features/places/overlap.gd").footprint(node) if node != null and ResourceLoader.exists("res://src/features/places/overlap.gd") else null
		print("POND at ", node.global_position if node != null else null, " hidden grass ", (node.get_meta(&"grass_hidden", []) as Array).size() if node != null else 0, " foot ", foot)
		if node == null:  # (no fish pond on this save: a dug pond plot, else the farmhouse)
			for e in pl.game.extra_plots:
				if String(e.get("kind", "")) == "pond":
					node = Node3D.new()
					f.add_child(node)
					node.global_position = Vector3(float(e.x), 0, float(e.z))
					break
		if node != null:
			f.camera.target_position = node.global_position
			f.camera.target_zoom = 0.12
			f.camera.snap()
	if frame == 260:
		root.get_texture().get_image().save_png("res://docs/screenshots/d790_pond.png")
		pl.switch_to(&"market")
	if frame == 420:
		var m = pl.places[&"market"]
		for s in m.layout.buildings:
			var t = pl.game.lot_type(s.id)
			if t != null and String(t.id).contains("inari"):
				print("SHRINE ", s.id, " at ", s.position)
				m.camera.target_position = s.position
				m.camera.target_zoom = 0.12
				m.camera.snap()
		for p in pl.game.market_pieces:
			if String(p.id).contains("inari"):
				print("SHRINE piece ", p)
				var n = m.world.nodes.get(String(p.uid)) if m.world != null else null
				if n != null:  # (the shrine as built: its own node)
					m.camera.target_position = (n as Node3D).global_position
					m.camera.target_zoom = 0.12
					m.camera.snap()
	if frame == 480:
		root.get_texture().get_image().save_png("res://docs/screenshots/d790_shrine.png")
		return true
	return false
