extends SceneTree
## Loads every model (.glb), data resource (.tres) and picture under the project and prints each one that fails: a
## missing file a model or a data file needs shows here before it breaks a place in the game (D840: two trees whose
## textures were only in the test copy). Run on a synced copy: godot --headless --path <copy> -s tools/smoke/load_everything.gd

var bad: int = 0
var seen: int = 0


func _walk(dir: String) -> void:
	for d: String in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or d in ["graphify-out", "docs", "art_source", "addons"]:
			continue
		_walk(dir.path_join(d))
	for f: String in DirAccess.get_files_at(dir):
		var ext: String = f.get_extension()
		if ext in ["glb", "tres", "tscn", "png", "svg", "ogg", "wav"]:
			var path: String = dir.path_join(f)
			seen += 1
			var r: Resource = ResourceLoader.load(path)
			if r == null:
				bad += 1
				print("FAILED ", path)


func _initialize() -> void:
	for top: String in ["res://assets", "res://data", "res://src"]:
		_walk(top)
	print("LOADED %d, FAILED %d" % [seen - bad, bad])
	quit()
