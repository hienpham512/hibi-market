extends SceneTree
## D988: the catch card for a first catch (the green 新 seal beside its name) and a long name, side by side. On a COPY
## of the owner's save.
var frame: int = 0
var pl
var card


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _show(id: String, first: bool) -> void:
	if card != null and is_instance_valid(card):
		card.queue_free()
	var item = pl.game.items.get(StringName(id))
	card = load("res://src/ui/game/fish_catch_card.gd").new()
	card.item = item
	card.count = 1
	card.first = first
	card.picture = load("res://src/ui/icons/icons.gd").best(id)
	pl.play.add_child(card)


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
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame == 200:
		var longest: String = ""
		for id in pl.game.items:
			var it = pl.game.items[id]
			if String(it.get("catch_kind")) != "" and it.catch_kind != null and String(it.catch_kind) != "" and (longest.is_empty() or String(it.display_name).length() > String(pl.game.items[StringName(longest)].display_name).length()):
				longest = String(id)
		print("LONGEST ", longest)
		set_meta(&"longest", longest)
		_show("ayu", true)
	if frame == 260:
		root.get_texture().get_image().save_png("res://docs/screenshots/d988_new_ayu.png")
		_show(String(get_meta(&"longest")), true)
	if frame == 320:
		root.get_texture().get_image().save_png("res://docs/screenshots/d988_new_long.png")
		print("SHOT done")
		return true
	return false
