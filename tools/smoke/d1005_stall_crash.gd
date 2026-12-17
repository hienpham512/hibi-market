extends SceneTree
## D1005: the owner's crash opening a stall's window: a COPY of their save, the market, each stall window opened in
## turn (Setup, then Staff), printing before each step so the last line before a crash names it.
var frame: int = 0
var pl
var slots: Array = []
var i: int = 0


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
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd") or String(s.resource_path).ends_with("need_card.gd")):
			n.queue_free()
	if frame == 200:
		var m = pl.places[&"market"]
		for slot in m.layout.buildings:
			if pl.game.stock.has(String(slot.id)) or String(slot.id).begins_with("p"):
				slots.append(slot)
		print("STALLS ", slots.size(), "  current ", pl.current)
	if frame > 220 and frame % 150 == 0:
		if i >= slots.size():
			print("DONE no crash")
			return true
		var slot = slots[i]
		print("OPEN ", slot.id, "  sellers ", pl.game.sellers_at(String(slot.id), true))
		pl.play.open_store(pl.places[&"market"], slot)
		print("  opened, tab ", pl.play._window.tab if pl.play._window else -1)
		if pl.play._window != null:
			print("  STAFF TAB")
			pl.play._window.show_tab(1)
			print("  shown")
		i += 1
	return false
