extends "res://tests/test_case.gd"
## Localization: 10 languages, every text translated, placeholders kept,
## the device's language picked, the player's choice saved.

const PLACEHOLDER: String = "%[-+0-9.]*[sd]"


func test_ten_launch_languages() -> void:
	assert_eq(GameLanguage.SUPPORTED.size(), 10)
	assert_eq(GameLanguage.SUPPORTED[0], "en")
	for code: String in GameLanguage.SUPPORTED:
		assert_true(GameLanguage.NAMES.has(code), "name for %s" % code)


func test_project_lists_every_translation() -> void:
	var listed: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations")
	for code: String in GameLanguage.SUPPORTED:
		if code == "en":
			continue
		assert_true("res://locale/%s.po" % code in listed, "%s.po in project.godot" % code)


func test_every_text_is_translated_with_the_same_placeholders() -> void:
	var holes := RegEx.create_from_string(PLACEHOLDER)
	var reference: PackedStringArray = []
	for code: String in GameLanguage.SUPPORTED:
		if code == "en":
			continue
		var translation := load("res://locale/%s.po" % code) as Translation
		assert_true(translation != null, "%s.po loads" % code)
		if translation == null:
			continue
		var ids: PackedStringArray = translation.get_message_list()
		ids.sort()
		if reference.is_empty():
			reference = ids
		assert_eq(ids, reference, "%s has the same texts as the others" % code)
		for id: String in ids:
			var text: String = String(translation.get_message(id))
			assert_false(text.is_empty(), "%s: \"%s\" is translated" % [code, id])
			var wanted: Array = holes.search_all(id).map(func(m: RegExMatch) -> String: return m.get_string())
			var got: Array = holes.search_all(text).map(func(m: RegExMatch) -> String: return m.get_string())
			wanted.sort()
			got.sort()
			assert_eq(got, wanted, "%s: placeholders of \"%s\"" % [code, id])


func test_texts_show_in_the_chosen_language() -> void:
	GameLanguage.set_language("ja", false)
	assert_eq(GameLanguage.t("Night"), "夜")
	assert_eq(GameLanguage.t("Day %d") % 3, "3日目")
	GameLanguage.set_language("fr", false)
	assert_eq(GameLanguage.t("Night"), "Nuit")
	GameLanguage.set_language("en", false)
	assert_eq(GameLanguage.t("Night"), "Night")


func test_device_locale_codes_map_to_game_languages() -> void:
	var cases: Dictionary = {"vi_VN": "vi", "fr-CA": "fr", "de_AT": "de", "es_MX": "es", "pt_BR": "", "zh_CN": "zh_CN",
		"zh-Hans": "zh_CN", "zh_TW": "", "zh-Hant-HK": "", "ja_JP": "ja", "ko-KR": "ko", "ru": "ru", "it_IT": "it", "": ""}
	for code: String in cases:
		assert_eq(GameLanguage.match_code(code), cases[code], "for '%s'" % code)
	assert_eq(GameLanguage.pick(["pt_BR", "it"]), "it")
	assert_eq(GameLanguage.pick(["xx"]), "en")


func test_choice_is_saved_and_automatic_forgets_it() -> void:
	assert_true(GameLanguage.is_automatic())
	GameLanguage.set_language("ko")
	assert_false(GameLanguage.is_automatic())
	TranslationServer.set_locale("en")
	GameLanguage.apply_saved()
	assert_eq(GameLanguage.current(), "ko")
	GameLanguage.use_automatic()
	assert_true(GameLanguage.is_automatic())
	assert_eq(GameLanguage.current(), GameLanguage.device_default())


func test_unsupported_choice_falls_back_to_english() -> void:
	GameLanguage.set_language("xx", false)
	assert_eq(GameLanguage.current(), "en")


func test_language_change_is_announced() -> void:
	var bus: Node = tree.root.get_node(^"EventBus")
	var seen: Array[String] = []
	var listener: Callable = func(code: String) -> void: seen.append(code)
	bus.language_changed.connect(listener)
	GameLanguage.set_language("de", false)
	GameLanguage.set_language("de", false)  # no change, no event
	bus.language_changed.disconnect(listener)
	assert_eq(seen, ["de"] as Array[String])
