extends "res://tests/test_case.gd"
## Glyph coverage (docs/ui-localization.md, "Fonts"): every character of
## every translation can be drawn by the UI fonts, through their fallbacks.
## Japanese, Chinese and Korean use the system's fonts for now (Hiragino /
## Apple SD Gothic Neo on the Mac, Yu Gothic / Microsoft YaHei / Malgun
## Gothic on Windows) until the game ships its own (docs/decisions.md).

const FONTS: Array[String] = ["res://assets/fonts/ui/body_font.tres", "res://assets/fonts/ui/title_font.tres"]


func _covers(font: Font, character: int) -> bool:
	if font.has_char(character):
		return true
	for fallback: Font in font.fallbacks:
		if _covers(fallback, character):
			return true
	return false


func test_every_translated_character_has_a_glyph() -> void:
	for font_path: String in FONTS:
		var font := load(font_path) as Font
		for code: String in GameLanguage.SUPPORTED:
			if code == "en":
				continue
			var translation := load("res://locale/%s.po" % code) as Translation
			var missing: Dictionary = {}
			for id: String in translation.get_message_list():
				for character: String in String(translation.get_message(id)) + id:
					if character.strip_edges().is_empty():
						continue
					if not _covers(font, character.unicode_at(0)):
						missing[character] = true
			assert_true(missing.is_empty(), "%s in %s: no glyph for %s" % [code, font_path.get_file(), "".join(missing.keys())])


func test_language_names_have_glyphs() -> void:
	var font := load(FONTS[0]) as Font
	for code: String in GameLanguage.NAMES:
		for character: String in GameLanguage.NAMES[code]:
			if character != " ":
				assert_true(_covers(font, character.unicode_at(0)), "%s: %s" % [code, character])
