extends SceneTree
## D695: the forest's day (docs/screenshots/wilds_forest.png), on a COPY of the owner's save; picks, digs, opens.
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
	if frame > 60:
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame == 120:
		pl.switch_to(&"forest")
	if frame == 300:
		var g = pl.game
		print("WILDS day=", g.wilds.get("day"), " forage=", g.wilds.get("forage", []).size(), " digs=", g.wilds.get("digs", []).size(),
			" chest=", g.wilds.get("chest"), " kodama=", g.wilds.get("kodama"))
		var wv = pl.places[&"forest"].get_node_or_null("Wilds")
		print("VIEW nodes=", wv._nodes.size() if wv != null else -1)
		var f: Array = g.wilds.get("forage", []).filter(func(e): return e.place == "forest")
		if not f.is_empty():
			var e = f[0]
			var fp = pl.places[&"forest"]
			fp.camera.target_position = Vector3(float(e.x), 0, float(e.z))
			fp.camera.target_zoom = 0.3
			pl.play.hud.visible = false
			var r = pl.play.ask(&"wilds_pick", {"id": String(f[1].id)})
			var d: Array = g.wilds.get("digs", []).filter(func(x): return x.place == "forest")
			print("DIG asked ", String(d[0].id) if not d.is_empty() else "none")
			if not d.is_empty():
				pl.play.ask(&"wilds_dig", {"id": String(d[0].id)})
			pl.play.ask(&"wilds_chest", {})
	if frame == 420:
		print("AFTER forage=", pl.game.wilds.get("forage", []).size(), " digs=", pl.game.wilds.get("digs", []).size(), " chest=", pl.game.wilds.chest.get("opened"))
		root.get_texture().get_image().save_png("res://docs/screenshots/wilds_forest.png")
		return true
	return false
