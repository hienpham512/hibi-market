extends "res://tests/test_case.gd"
## Godot's % formatting has no numbered placeholders (%1$d): a translation must keep the English order of %d / %s.


func test_no_numbered_placeholders() -> void:
	var re := RegEx.new()
	re.compile("%[0-9]+\\$")
	for lang: String in ["ja", "zh_CN", "ko", "fr", "de", "es", "it", "ru", "vi"]:
		var text: String = FileAccess.get_file_as_string("res://locale/%s.po" % lang)
		assert_true(re.search(text) == null, "%s.po has no %%1$-style placeholder" % lang)
