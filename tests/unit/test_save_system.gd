extends "res://tests/test_case.gd"
## SaveSystem: versioned slots, safe writes, migrations.

var saves: Node


func before_each() -> void:
	saves = tree.root.get_node(^"SaveSystem")
	for slot: StringName in [&"main", &"season_1"]:
		saves.delete_slot(slot)


func after_each() -> void:
	for slot: StringName in [&"main", &"season_1"]:
		saves.delete_slot(slot)


func test_save_and_load_round_trip() -> void:
	assert_eq(saves.save_slot(&"main", {"coins": 12, "name": "test"}), OK)
	assert_true(saves.has_slot(&"main"))
	var data: Dictionary = saves.load_slot(&"main")
	assert_eq(int(data["coins"]), 12)
	assert_eq(data["name"], "test")


func test_slots_are_separate() -> void:
	saves.save_slot(&"main", {"which": "main"})
	saves.save_slot(&"season_1", {"which": "season"})
	assert_eq(saves.load_slot(&"main")["which"], "main")
	assert_eq(saves.load_slot(&"season_1")["which"], "season")


func test_missing_slot_is_empty() -> void:
	assert_eq(saves.load_slot(&"main"), {})


func test_no_temporary_file_left_after_saving() -> void:
	saves.save_slot(&"main", {"a": 1})
	assert_false(FileAccess.file_exists(saves.slot_path(&"main") + ".tmp"))


func test_save_records_version_and_utc_time() -> void:
	UtcClock.set_shared(FixedUtcClock.new(1234567))
	saves.save_slot(&"main", {})
	var wrapper: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(saves.slot_path(&"main")))
	assert_eq(int(wrapper["version"]), saves.VERSION)
	assert_eq(int(wrapper["saved_at"]), 1234567)


func test_unreadable_slot_is_empty() -> void:
	DirAccess.make_dir_recursive_absolute(saves.save_dir)
	var file := FileAccess.open(saves.slot_path(&"main"), FileAccess.WRITE)
	file.store_string("not json {")
	file.close()
	expect_error("unreadable")
	assert_eq(saves.load_slot(&"main"), {})


func test_save_from_a_newer_game_is_not_loaded() -> void:
	_write_raw({"version": saves.VERSION + 1, "data": {"a": 1}})
	expect_error("newer version")
	assert_eq(saves.load_slot(&"main"), {})


func test_old_save_is_migrated_step_by_step() -> void:
	_write_raw({"version": saves.VERSION - 1, "data": {"gold": 5}})
	saves.migrations[saves.VERSION - 1] = func(data: Dictionary) -> Dictionary:
		return {"coins": data["gold"]}
	assert_eq(int(saves.load_slot(&"main")["coins"]), 5)


func test_old_save_without_migration_is_not_loaded() -> void:
	_write_raw({"version": saves.VERSION - 1, "data": {"gold": 5}})
	expect_error("no migration")
	assert_eq(saves.load_slot(&"main"), {})


func test_saving_and_loading_emit_events() -> void:
	var bus: Node = tree.root.get_node(^"EventBus")
	var seen: Array[String] = []
	var on_saved: Callable = func(slot: StringName) -> void: seen.append("saved:" + slot)
	var on_loaded: Callable = func(slot: StringName) -> void: seen.append("loaded:" + slot)
	bus.game_saved.connect(on_saved)
	bus.game_loaded.connect(on_loaded)
	saves.save_slot(&"main", {})
	saves.load_slot(&"main")
	bus.game_saved.disconnect(on_saved)
	bus.game_loaded.disconnect(on_loaded)
	assert_eq(seen, ["saved:main", "loaded:main"] as Array[String])


func _write_raw(wrapper: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(saves.save_dir)
	var file := FileAccess.open(saves.slot_path(&"main"), FileAccess.WRITE)
	file.store_string(JSON.stringify(wrapper))
	file.close()
