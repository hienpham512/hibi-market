extends SceneTree
## D830 on a COPY of the owner's save: the market runs (time ×4) and its visitors pray at the temples; then the coin
## markers over them and the temple window's Donations tab. docs/screenshots/d830_*.png (local only).
var frame: int = 0
var pl
var start: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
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
	var m = pl.places[&"market"]
	if frame == 60:
		pl.play._overlay_busy = false
		print("TEMPLES ", m.visitors.temples().size())
		start = int(pl.game.lifetime.get("prayer", 0))
		Engine.time_scale = 4.0
	if frame == 3600:
		Engine.time_scale = 1.0
		print("PRAYERS ", int(pl.game.lifetime.get("prayer", 0)) - start, " box ", load("res://src/features/temple/temple_rules.gd").total(pl.game))
		var t: Array = m.visitors.temples()
		if not t.is_empty():
			m.camera.target_position = t[0][1]
			m.camera.target_zoom = 0.35
			m.camera.snap()
		pl.play._temple_markers()
	if frame == 3660:
		root.get_texture().get_image().save_png("res://docs/screenshots/d830_temple.png")
		pl.play.open_temple("", true)
	if frame == 3720:
		root.get_texture().get_image().save_png("res://docs/screenshots/d830_donations.png")
		print("SHOT done")
		return true
	return false
