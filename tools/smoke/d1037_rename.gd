extends SceneTree
## D1037: the owner's crash renaming a shop: a COPY of their save, the first stall's window, its name changed and Rename
## pressed (the real path: the button's signal), printing each step.
var frame: int = 0
var pl
var slot


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://load_probe/"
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
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd") or String(s.resource_path).ends_with("need_card.gd") or String(s.resource_path).ends_with("pack_pick.gd") or String(s.resource_path).ends_with("level_up_card.gd")):
			n.queue_free()
	if frame == 200:
		if pl.current != &"market":
			pl.switch_to(&"market")
	if frame == 420:
		var m = pl.places[&"market"]
		for s2 in m.layout.buildings:
			if s2.in_menu:
				slot = s2
				break
		print("OPEN ", slot.id)
		pl.play.open_store(m, slot, 0)
	if frame == 480:
		var w = pl.play._window
		for le in w.find_children("*", "LineEdit", true, false):
			print("FIELD ", le.text)
			le.text = "Probe shop"
		for b in w.find_children("*", "Button", true, false):
			if String(b.text) == "Rename":
				print("PRESS rename")
				b.pressed.emit()
				break
	if frame == 560:
		print("AFTER title: ", pl.play._window.title if pl.play._window else "none")
	if frame == 700:
		print("DONE no crash")
		return true
	return false
