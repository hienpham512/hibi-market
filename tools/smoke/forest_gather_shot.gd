extends SceneTree
## D511: in the woods (a COPY of the owner's save in user://perf_saves/): a rock with its tool's picture over it (hover),
## the tool at work on it, and the rock gone after: docs/screenshots/gather_{hover,work,after}.png (local only).
var frame: int = 0
var pl
var index: int = -1


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _group() -> String:  # (-- --group=fruit_persimmon: that kind of spot; a rock by default)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--group="):
			return a.trim_prefix("--group=")
	return "rock"


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/gather_%s%s.png" % [name, "" if _group() == "rock" else "_" + _group()])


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
	if frame == 60:
		pl.switch_to(&"forest")
	var f = pl.places.get(&"forest")
	if frame == 260 and f != null:
		var game = pl.game
		for t in ["tool_pickaxe", "tool_saw", "tool_sickle", "tool_basket", "tool_shovel", "net"]:
			game.farm_items[t] = 20
		for k in game.gathered.keys():  # (the probe: every spot back, so the kind asked for is there)
			if String(k).begins_with("gather:forest:"):
				game.gathered.erase(k)
		pl.play._show_orchard(f)
		for i in f.layout.pieces.size():
			var key: String = "gather:forest:%d" % i
			if f.layout.pieces[i].kind == 10 and pl.play._find_at(f, f.piece_nodes[i]) != null and String(pl.play._find_at(f, f.piece_nodes[i]).group) == _group():
				index = i
				break
		print("GATHER spot ", index)
		f.set_hour(11.0)
		f.camera.target_position = f.piece_nodes[index].global_position
		f.camera.target_zoom = 0.3
	if frame == 330 and index >= 0:
		pl.play._tool_hint(f, f.piece_nodes[index], true)
		pl.play.hud.world_tip(pl.play._hover_words(f, f.piece_nodes[index]))
	if frame == 360:
		_shot("hover")
	if frame == 370 and index >= 0:
		pl.play._gather(f, index)
	if frame == 374:
		_shot("work")
	if frame == 470:
		_shot("after")
	return frame >= 480
