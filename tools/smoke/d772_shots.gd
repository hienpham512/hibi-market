extends SceneTree
## D772 and the day's other work, on a COPY of the owner's save: the mountain's clearing (overview, close, holding),
## the town hall's permits, the Port's tabs, a grand reward pack. docs/screenshots/d772_*.png (local only).
var frame: int = 0
var pl
var step: int = 0
const SHOTS: Array = ["mountain_wide", "mountain_close", "mountain_hold", "permits", "port_import", "port_export", "port_requests", "pack_grand", "priority_market"]


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _close_all() -> void:
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and String(s.resource_path).ends_with("pack_card.gd"):
			n.queue_free()
	pl.play.close_window()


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
	var g = pl.game
	if frame == 60:
		for t in ["tool_saw", "tool_pickaxe", "tool_sickle", "tool_shovel", "net"]:
			g.farm_items[t] = 50
		pl.switch_to(&"mountain")
	if frame == 200:
		var mv = pl.play._mountain_view()
		print("MOUNTAIN objects shown: ", mv._nodes.size() if mv != null else -1, "  fps ", Engine.get_frames_per_second())
		var c: Vector2 = load("res://src/features/mountain/mountain_clear_rules.gd").area_rect(4).get_center()
		var p = pl.places[&"mountain"]
		p.camera.target_position = Vector3(c.x, 0, c.y)
		p.camera.target_zoom = 0.85
		p.camera.snap()
	var at: int = frame - 260
	if at < 0 or step >= SHOTS.size():
		return step >= SHOTS.size()
	if at % 90 == 60:
		root.get_texture().get_image().save_png("res://docs/screenshots/d772_%s.png" % SHOTS[step])
		print("SHOT ", SHOTS[step])
		step += 1
		if step >= 3:
			_close_all()
		return false
	if at % 90 != 0:
		return false
	var p2 = pl.places.get(&"mountain")
	match step:
		1:
			var c2: Vector2 = load("res://src/features/mountain/mountain_clear_rules.gd").area_rect(4).get_center()
			p2.camera.target_position = Vector3(c2.x, 0, c2.y)
			p2.camera.target_zoom = 0.3
			p2.camera.snap()
		2:
			var mv2 = pl.play._mountain_view()
			var objs: Array = load("res://src/features/mountain/mountain_clear_rules.gd").objects(4)
			var mid: Vector2 = load("res://src/features/mountain/mountain_clear_rules.gd").area_rect(4).get_center()
			var best: int = 0
			for o in objs:
				if (o.pos as Vector2).distance_to(mid) < (objs[best].pos as Vector2).distance_to(mid):
					best = int(o.i)
			mv2.show_progress(4, best, 0.4)
			print("FPS on the mountain ", Engine.get_frames_per_second())
		3:
			pl.play._hold = {}
			pl.switch_to(&"market")
			pl.play.open_town_hall(1)
		4:
			pl.play.open_port(0)
		5:
			pl.play.open_port(1)
		6:
			pl.play.open_port(2)
		7:
			var card = load("res://src/ui/game/pack_card.gd").new()
			card.pack = "grand"
			card.coins = 3060
			card.kokoro = 90
			card.items = {"clay": 15, "axe": 15, "suzumushi": 15, "saw": 12, "pickaxe": 9, "land_deed": 1, "wood": 30, "stone": 20}
			root.add_child(card)
		8:
			pl.play.open_priority()
			pl.play._window.tab = 1
			pl.play._refresh_window()
	return false
