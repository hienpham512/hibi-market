extends "res://tests/test_case.gd"
## Project setup: renderer, autoloads, main scene.

const AUTOLOADS: Array[String] = ["EventBus", "GameClock", "SaveSystem", "Audio", "Backend"]


func test_forward_plus_renderer() -> void:
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "forward_plus")


func test_only_the_planned_autoloads_exist() -> void:
	var found: Array[String] = []
	for property: Dictionary in ProjectSettings.get_property_list():
		var key: String = property.name
		if key.begins_with("autoload/"):
			found.append(key.trim_prefix("autoload/"))
	assert_eq(found, AUTOLOADS, "few small autoloads (CLAUDE.md, rule 3)")
	for name: String in AUTOLOADS:
		assert_true(tree.root.has_node(NodePath(name)), "%s is running" % name)


func test_event_bus_signals_are_past_tense() -> void:
	var bus: Node = tree.root.get_node(^"EventBus")
	var own: Array = bus.get_script().get_script_signal_list()
	assert_true(own.size() > 0)
	for entry: Dictionary in own:
		assert_true(String(entry.name).ends_with("ed"), "%s is named in the past tense" % entry.name)


## The boot scene (Play opens the cast test for now, the owner's request during the cast test, 6 Dec; the boot
## scene comes back as the main scene with the core loop).
const BOOT_SCENE: String = "res://src/main/boot.tscn"


func test_boot_scene_shows_the_title_card_and_clock() -> void:
	GameLanguage.set_language("en")  # (saved in the test settings, so the boot screen's apply_saved() keeps English)
	var scene := load(BOOT_SCENE) as PackedScene
	assert_true(scene != null)
	var boot: Control = scene.instantiate()
	tree.root.add_child(boot)
	await tree.process_frame
	assert_true(boot.find_child("TitleCard", true, false) != null)
	var clock_label := boot.find_child("Clock", true, false) as Label
	assert_true(clock_label != null and clock_label.text.begins_with("Day "), "clock: %s" % (clock_label.text if clock_label else "missing"))
	boot.queue_free()
	await tree.process_frame
