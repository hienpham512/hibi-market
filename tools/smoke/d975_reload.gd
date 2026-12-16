extends SceneTree
## D975: the game's scene loaded twice (back to the title and in again): Icons' links must not point at the old game.
var frame: int = 0
var loads: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://d975_probe/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		return false
	if frame == 200 and loads == 0:
		loads = 1
		print("RELOAD")
		change_scene_to_file("res://src/features/places/places.tscn")
	if frame == 500:
		print("SHOT done, links valid: ", load("res://src/ui/icons/icons.gd").has_info.is_valid())
		return true
	return false
