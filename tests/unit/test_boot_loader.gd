extends "res://tests/test_case.gd"
## D461: the loading screen's list of files to read ahead (written, read back, found under res://).

const PATH: String = "user://test_load_list.txt"


func test_list_round_trip() -> void:
	BootLoader.write_list(PATH, PackedStringArray(["res://b.png", "res://a.glb", "not a path"]))
	var back: PackedStringArray = BootLoader.read_list(PATH)
	assert_eq(Array(back), ["not a path", "res://a.glb", "res://b.png"].filter(func(p: String) -> bool: return p.begins_with("res://")),
		"sorted, and only res:// paths read back")
	DirAccess.remove_absolute(PATH)


func test_missing_list_is_empty() -> void:
	assert_eq(BootLoader.read_list("user://no_such_list.txt").size(), 0, "no list: nothing to read ahead")


func test_list_files_finds_resources_not_scripts() -> void:
	var files: PackedStringArray = BootLoader.list_files("res://src/features/places/")
	assert_true(files.has("res://src/features/places/places.tscn"), "the main scene is found")
	assert_false(Array(files).any(func(p: String) -> bool: return p.ends_with(".gd")), "scripts are never listed")


func test_shipped_list_exists() -> void:
	assert_true(BootLoader.read_list(BootLoader.DEFAULT_LIST).size() > 100, "a first start reads ahead too")
