extends SceneTree
## The owner 12 Dec: "make sure the farm helpers keep working when the player is not there". On a COPY of the owner's
## save (user://perf_saves/): continue, go to the market without ever showing the farm, 90 s; the farm work counted
## (harvests, plantings, collections, feedings, crafts, picks) before and after; script errors shown by Godot.

var frame: int = 0
var t: float = 0.0
var before: Dictionary = {}
const KEYS: Array = ["harvest", "plant", "collect", "feed", "craft", "pick", "care", "till"]


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _counts(game) -> Dictionary:
	var out: Dictionary = {}
	for k in KEYS:
		out[k] = int(game.lifetime.get(k, 0))
	return out


func _process(delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60 and pl.current != &"market":
		pl.switch_to(&"market")
	if frame == 120:
		before = _counts(pl.game)
		print("AWAYHELP in ", pl.current, ", farm built in this run: ", pl.places[&"farm"].is_inside_tree(), "  before ", before)
	if frame > 120:
		t += delta
		if t > 90.0:
			var after: Dictionary = _counts(pl.game)
			var done: int = 0
			for k in KEYS:
				done += after[k] - before[k]
			print("AWAYHELP after ", after)
			print("AWAYHELP ", "PASS" if done > 0 else "FAIL", " farm work while away: ", done)
			return true
	return false
