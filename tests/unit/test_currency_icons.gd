extends "res://tests/test_case.gd"
## Polish-01 item 41: currencies always as their pictures, never words, next to a number, in every language. Amounts
## are written with the marks (銭, 心付) and Money.t turns them into the pictures (CurrencyGlyphs).

const WORDS: Array[String] = ["coins?", "kokorozuke", "tips?", "mon", "硬币", "铜钱", "코인", "동전", "Münzen?",
	"monedas?", "monete", "монет[аы]?", "xu", "đồng", "円", "文"]


func test_no_currency_words_by_numbers() -> void:
	var words: String = "(" + "|".join(WORDS) + ")"
	var re := RegEx.new()
	re.compile("(%d|\\b[0-9]+)\\s*" + words + "\\b|\\b" + words + "\\s*(%d|[0-9]+)")
	for lang: String in ["ja", "zh_CN", "ko", "fr", "de", "es", "it", "ru", "vi"]:
		var text: String = FileAccess.get_file_as_string("res://locale/%s.po" % lang)
		var bad: PackedStringArray = []
		for line: String in text.split("\n"):
			if (line.begins_with("msgid \"") or line.begins_with("msgstr \"")) and re.search(line) != null:
				bad.append(line.left(90))
		assert_true(bad.is_empty(), "%s: a number with a currency word: %s" % [lang, " | ".join(bad)])


func test_amounts_become_pictures() -> void:
	var out: String = Money.t("Upgrade  120銭+3心付")
	assert_true(out.contains(CurrencyGlyphs.COIN) and out.contains(CurrencyGlyphs.TIP), "both pictures")
	assert_false(out.contains("銭") or out.contains("心付"), "no marks left")
	assert_true(out.find(CurrencyGlyphs.COIN) < out.find("120"), "the picture first, then the number")
	assert_true(CurrencyGlyphs.font().has_char(0xE000) and CurrencyGlyphs.font().has_char(0xE001), "the font holds both pictures")
