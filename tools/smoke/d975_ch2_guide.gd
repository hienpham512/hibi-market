extends SceneTree
## D975: the owner's crash, their way: a new game, chapter 2, the card's ? pressed, then whatever the Coach points at
## clicked, and the buy popup's Buy pressed, until the vegetable stall is bought. Errors show in the output.
var frame: int = 0
var pl
var step: int = 0
var wait: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://d975_probe/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 20 and pl.title != null:
		pl._starter_game()
		pl.game.town_name = "Probe"
		pl.game.guides_seen.append("camera_lesson")
		pl._start()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and String(s.resource_path).ends_with("story_scene.gd") and not n.has_meta(&"skipped"):
			n.set_meta(&"skipped", true)
			n.finished.emit()
			n.queue_free()
	if frame == 150:
		var p = pl.play
		var g = pl.game
		for goal in p.goals:
			if goal.chapter == 1 and not g.goals_done.has(String(goal.id)):
				g.goals_done.append(String(goal.id))
		g.chapter = 2
		g.story_seen.append(2)
		p._show_goals()
	if frame == 220:
		pl.play.show_chapter_hint()
		print("HINT pressed")
	if frame < 260:
		return false
	wait += 1
	if wait < 70:
		return false
	wait = 0
	step += 1
	if pl.game.build_inventory.get("vegetable_stall", 0) > 0 or step > 14:
		root.get_texture().get_image().save_png("res://docs/screenshots/d975_end.png")
		print("SHOT stalls owned: ", pl.game.build_inventory.get("vegetable_stall", 0), "  steps: ", step)
		return true
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and String(n.get_script().resource_path).ends_with("buy_popup.gd") and not n.is_queued_for_deletion():
			print("STEP %d: Buy in the popup" % step)
			n._buy.pressed.emit()
			return false
	var coach = pl.play.get_node_or_null("Coach")
	var ptr = coach._pointer if coach != null else null
	if ptr != null and is_instance_valid(ptr) and ptr.target is BaseButton:
		var t = ptr.target
		var label := String(t.text) if "text" in t else ""
		for l in t.find_children("*", "Label", true, false):
			label += " " + l.text
		print("STEP %d: pointer on %s '%s'" % [step, t.name, label.strip_edges().left(40)])
		t.pressed.emit()
	elif ptr != null and is_instance_valid(ptr) and ptr.target != null:
		print("STEP %d: pointer on a %s %s (not a button)" % [step, ptr.target.get_class(), ptr.target.name])
		if pl.place_list != null and is_instance_valid(pl.place_list):
			pl.place_list.chosen.emit(&"market") if pl.place_list.has_signal(&"chosen") else pl.switch_to(&"market")
	else:
		print("STEP %d: no pointer (place %s, map %s, guided %s, bubble %s)" % [step, pl.current, pl.place_list != null and is_instance_valid(pl.place_list), coach._guided, coach._line.text if coach._bubble.visible else "-"])
	return false
