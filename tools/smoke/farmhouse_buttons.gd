extends SceneTree
## The owner: "the farmhouse still crashes the game on any button: check all of them". On a COPY of the owner's save:
## at the farm, into the farmhouse; every button shown is pressed in turn (the view bar, Build, the build bar, the
## rooms panel, the shop's cards, the things in hand), the house re-entered whenever a press left it; every press is
## named before it runs, so an error printed after it belongs to it. Pictures: docs/screenshots/farmhouse_*.png.
var frame: int = 0
var pl
var queue: Array = []        # node paths still to press
var pressed: Dictionary = {} # path -> true
var wait: int = 0
var phase: int = 0
var shots: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _interior():
	var it = pl.play._interior
	return it if it != null and is_instance_valid(it) else null


func _buttons(under: Node) -> Array:
	var out: Array = []
	for n in under.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if b.is_visible_in_tree() and not b.disabled:
			out.append(b)
	return out


func _collect() -> void:
	var roots: Array = []
	var it = _interior()
	if it != null:
		roots.append(it)
	if pl.play._window != null and is_instance_valid(pl.play._window):
		roots.append(pl.play._window)
	for r in roots:
		for b in _buttons(r):
			var p: int = b.get_instance_id()
			var label: String = String(b.name)
			if label.contains("Leave") or label.contains("Close") or b.tooltip_text.begins_with("Close") or pressed.has(p) or queue.has(p):
				continue
			if label in ["Discard", "Done"] and phase < 3:
				continue  # (they end build mode: last)
			if phase == 0 and label == "HouseBuild":
				continue  # (the view bar first; Build hides it)
			queue.append(p)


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
	var play = pl.play
	if frame == 60:
		play._overlay_busy = false
		pl.switch_to(&"farm")
		return false
	if frame < 260:
		return false
	if frame == 260:
		play.open_farmhouse(pl.places[&"farm"])
		return false
	if frame > 4000:
		print("DONE (time) pressed ", pressed.size())
		return true
	if wait > 0:
		wait -= 1
		return false
	if _interior() == null:
		print("-- re-entering the farmhouse")
		play._overlay_busy = false
		play.open_farmhouse(pl.places[&"farm"])
		wait = 30
		return false
	if shots < 4 and frame % 400 == 0:
		root.get_texture().get_image().save_png("res://docs/screenshots/farmhouse_%d.png" % shots)
		shots += 1
	_collect()
	if queue.is_empty():
		phase += 1
		if phase == 1:  # (then in build mode, everything there)
			print("-- into build mode")
			_interior().start_build()
			wait = 20
			return false
		if phase == 2:  # (the shop, and a thing taken in hand)
			print("-- the shop")
			_interior().open_shop()
			wait = 20
			return false
		if phase == 3:  # (Save, then Done, then the view bar again)
			print("-- the end of build mode")
			if play._window != null and is_instance_valid(play._window):
				play.close_window()
			wait = 10
			return false
		root.get_texture().get_image().save_png("res://docs/screenshots/farmhouse_end.png")
		print("DONE pressed ", pressed.size())
		return true
	if phase < 2 and play._window != null and is_instance_valid(play._window) and play._window.visible:
		print("   (closing the window a press opened)")
		play.close_window()
		wait = 10
		return false
	var path: int = queue.pop_front()
	pressed[path] = true
	var b := instance_from_id(path) as BaseButton if is_instance_id_valid(path) else null
	if b == null or not b.is_visible_in_tree() or b.disabled:
		print("SKIP ", "gone" if b == null else ("%s hidden=%s disabled=%s" % [b.name, not b.is_visible_in_tree(), b.disabled]))
		return false
	if phase < 2 and play._window != null and is_instance_valid(play._window) and not play._window.is_ancestor_of(b):
		play.close_window()  # (a window a press opened: closed before the next)
	for n in root.find_children("*", "CanvasLayer", true, false):
		if n.get_script() != null and String(n.get_script().resource_path).ends_with("buy_popup.gd"):
			print("   (a buy pop-up: its first button)")
			for bb in _buttons(n):
				print("   PRESS popup ", bb.text)
				bb.pressed.emit()
				break
	print("PRESS ", b.name, " in ", b.get_parent().name, "  [", b.tooltip_text.left(40), "] ", b.text.left(30))
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	b.pressed.emit()
	wait = 12
	return false
