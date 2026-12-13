extends SceneTree
## Minimal headless test runner (no external dependencies), from Hibi Town.
## Runs every test_*.gd suite in tests/unit/ and exits with code 1 on failure.
## Any engine or script error raised during a test also fails that test.
## Tests (and before_each/after_each) may `await` frames.
##
## Never run it in the main folder while the Godot editor is open: use
## tools/run_tests.sh, which syncs a copy and runs there (CLAUDE.md, workflow 6).
##   godot --headless --path <copy> -s tests/run_tests.gd
## Only some suites: HIBI_TEST_ONLY=test_game_clock,test_audio
## Timing per test: HIBI_TEST_TIMES=1

const UNIT_DIR: String = "res://tests/unit/"
## Device files tests use instead of the player's own.
const TEST_SETTINGS: String = "user://test_run_settings.cfg"
const TEST_SAVES: String = "user://test_run_saves/"


## Collects errors printed by the engine while a test runs.
class ErrorCollector extends Logger:
	var errors: PackedStringArray = []
	var _mutex: Mutex = Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		errors.append("%s (%s:%d in %s)" % [rationale if rationale else code, file, line, function])
		_mutex.unlock()

	func take() -> PackedStringArray:
		_mutex.lock()
		var taken: PackedStringArray = errors
		errors = PackedStringArray()
		_mutex.unlock()
		return taken


func _initialize() -> void:
	# The root only enters the tree on the first frame; before that, _ready() never runs.
	process_frame.connect(_run_all, CONNECT_ONE_SHOT)


## Points every device file at a test file, so tests never touch the
## player's real settings or saves, and resets shared state.
func isolate() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
	UiMotion.settings_path = TEST_SETTINGS
	UiMotion.load_settings()
	GameLanguage.settings_path = TEST_SETTINGS
	UiStyle._text_loaded = false
	var audio: Node = root.get_node_or_null(^"Audio")
	if audio != null:
		audio.settings_path = TEST_SETTINGS
		audio.load_settings()
		audio.reset_cooldowns()
	var saves: Node = root.get_node_or_null(^"SaveSystem")
	if saves != null:
		saves.save_dir = TEST_SAVES
		saves.migrations.clear()
	var clock: Node = root.get_node_or_null(^"GameClock")
	if clock != null:
		clock.reset()
	UtcClock.set_shared(null)
	# Tests read English texts, whatever this computer's language is.
	TranslationServer.set_locale("en")


## The errors that were not expected, plus a failure for each expected one that never came.
func _unexpected(errors: PackedStringArray, expected: PackedStringArray) -> PackedStringArray:
	var left: PackedStringArray = errors.duplicate()
	var out: PackedStringArray = []
	for part: String in expected:
		var found: int = -1
		for i: int in left.size():
			if left[i].contains(part):
				found = i
				break
		if found >= 0:
			left.remove_at(found)
		else:
			out.append("expected an error containing \"%s\", none came" % part)
	out.append_array(left)
	return out


func _run_all() -> void:
	load("res://src/features/economy/game_state.gd").shifts_on = false  # (D527: no test hangs on the game's hour)
	var collector := ErrorCollector.new()
	OS.add_logger(collector)
	var passed: int = 0
	var failed: int = 0
	var only: PackedStringArray = OS.get_environment("HIBI_TEST_ONLY").split(",", false)
	var timed: bool = OS.get_environment("HIBI_TEST_TIMES") == "1"
	var files: PackedStringArray = DirAccess.get_files_at(UNIT_DIR)
	files.sort()
	for file_name: String in files:
		if not (file_name.begins_with("test_") and file_name.ends_with(".gd")):
			continue
		if not only.is_empty() and not file_name.get_basename() in only:
			continue
		# A suite that fails to load (e.g. a parse error) must fail, not hang the run.
		var script := load(UNIT_DIR + file_name) as GDScript
		if script == null or not script.can_instantiate():
			failed += 1
			print("  FAIL  %s :: <could not load suite>" % file_name)
			for failure: String in collector.take():
				print("        - %s" % failure)
			continue
		var suite: RefCounted = script.new()
		suite.tree = self
		for method: Dictionary in suite.get_method_list():
			var test_name: String = method.name
			if not test_name.begins_with("test_"):
				continue
			suite.failures = PackedStringArray()
			suite.expected_errors = PackedStringArray()
			isolate()
			collector.take()
			var started: int = Time.get_ticks_msec()
			await suite.before_each()
			await suite.call(test_name)
			await suite.after_each()
			suite.failures.append_array(_unexpected(collector.take(), suite.expected_errors))
			if timed:
				print("  TIME  %s :: %s :: %d ms" % [file_name, test_name, Time.get_ticks_msec() - started])
			if suite.failures.is_empty():
				passed += 1
				print("  PASS  %s :: %s" % [file_name, test_name])
			else:
				failed += 1
				print("  FAIL  %s :: %s" % [file_name, test_name])
				for failure: String in suite.failures:
					print("        - %s" % failure)
	isolate()
	OS.remove_logger(collector)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
