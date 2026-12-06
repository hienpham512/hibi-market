extends RefCounted
## Base class for test suites run by tests/run_tests.gd (from Hibi Town).
## Test methods are any methods whose name starts with "test_".

var tree: SceneTree
var failures: PackedStringArray = []
## Engine errors and warnings this test expects (parts of their text). The
## runner drops each expected one once; any other error still fails the test,
## and an expected one that never came fails it too.
var expected_errors: PackedStringArray = []


## Declares an error or warning the code under test should report.
func expect_error(part_of_text: String) -> void:
	expected_errors.append(part_of_text)


## Called before each test method.
func before_each() -> void:
	pass


## Called after each test method, even when it failed.
func after_each() -> void:
	pass


func assert_true(condition: bool, message: String = "") -> void:
	if not condition:
		failures.append("expected true. %s" % message)


func assert_false(condition: bool, message: String = "") -> void:
	if condition:
		failures.append("expected false. %s" % message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if typeof(actual) != typeof(expected) and not (_is_number(actual) and _is_number(expected)):
		failures.append("expected %s (%s), got %s (%s). %s" % [expected, type_string(typeof(expected)), actual, type_string(typeof(actual)), message])
	elif actual != expected:
		failures.append("expected %s, got %s. %s" % [expected, actual, message])


func assert_near(actual: float, expected: float, tolerance: float, message: String = "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("expected %s (±%s), got %s. %s" % [expected, tolerance, actual, message])


## Waits frame by frame until `condition` returns true or `timeout_ms` of
## real time pass. Returns whether it came true. (Engine timers are not
## enough in headless runs: one frame can jump a whole timer at once.)
func wait_until(condition: Callable, timeout_ms: int = 2000) -> bool:
	var deadline: int = Time.get_ticks_msec() + timeout_ms
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await tree.process_frame
	return true


func _is_number(value: Variant) -> bool:
	return value is int or value is float
