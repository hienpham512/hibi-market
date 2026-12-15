extends "res://tests/test_case.gd"
## D789: tooltips broken into short lines (about 40 letters; 20 where words have no spaces).


func test_wrap() -> void:
	var long: String = "Rocks, ore, mountain herbs, chestnuts and shy serows: the foothills, the first floor of the mountain."
	var w: String = GamePlay.wrap_words(long)
	for line: String in w.split("\n"):
		assert_true(line.length() <= GamePlay.TIP_LINE, "a short line: %s" % line)
	assert_eq(w.replace("\n", " "), long, "no word lost")
	var ja: String = "岩、鉱石、山の薬草、栗、そして内気なカモシカ：山のふもと、山の一階です。とても長い説明です。"
	for line: String in GamePlay.wrap_words(ja).split("\n"):
		assert_true(line.length() <= GamePlay.TIP_LINE_CJK + 1, "a short Japanese line: %s" % line)
	assert_eq(GamePlay.wrap_words("Short"), "Short", "a short one stays")
