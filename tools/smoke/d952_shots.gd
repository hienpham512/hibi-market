extends SceneTree
## D952: the day's changes on a COPY of the owner's save (user://perf_saves/): a shop's Setup (rows fit, D929), the
## Priority grow tab (columns, D931), an item's details (its scroll, D938), the sheep fold's banner (D947), Old Tetsu at
## the market's water (D935, D942). docs/screenshots/d952_*.png (local only).  -- --only=shop,prio
var frame: int = 0
var pl
var steps: Array = ["shop", "prio", "info", "fold", "tetsu"]
var at: int = 0
var wait: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			steps = Array(a.trim_prefix("--only=").split(","))
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d952_%s.png" % name)
	print("SHOT ", name)


func _clear() -> void:
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd")
				or String(s.resource_path).ends_with("guide_card.gd") or String(s.resource_path).ends_with("milestone_card.gd")):
			n.queue_free()


func _do(name: String) -> void:
	var p = pl.play
	p.close_window()
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and String(n.get_script().resource_path).ends_with("info_card.gd"):
			n.queue_free()
	match name:
		"shop":
			pl.switch_to(&"market")
			var m = pl.places[&"market"]
			for slot in m.layout.buildings:
				var t = pl.game.lot_type(slot.id)
				if t != null and String(t.id) == "sweets_store":
					p.open_store(m, slot, 0)
					return
		"prio":
			p.open_priority(3)
		"info":
			var it = pl.game.items.get(&"chrysanthemum")
			if it == null:
				it = pl.game.items.values()[0]
			p.open_info(String(it.id), false)
		"fold":
			pl.switch_to(&"farm")
			var f = pl.places[&"farm"]
			for slot in f.layout.buildings:
				if String(slot.id).begins_with("sheep_fold"):
					f.camera.target_position = slot.position
					f.camera.target_zoom = 0.25
					return
		"tetsu":
			p._go_tetsu()


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	_clear()
	if frame < 200:
		return false
	if at >= steps.size():
		return true
	if wait == 0:
		_do(String(steps[at]))
	wait += 1
	if wait == 240:
		_shot(String(steps[at]))
		at += 1
		wait = 0
	return false
