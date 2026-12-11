extends "res://tests/test_case.gd"
## No Japanese text in the game when another language is chosen (the owner, 9 Dec): money amounts use the language's
## word for coins and kokorozuke; Japanese keeps 銭 and 心付け.


func test_money_in_each_language() -> void:
	var was: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	# polish-01 item 41: the currencies are pictures in every language (no word, no Japanese mark)
	var C: String = CurrencyGlyphs.COIN
	var T: String = CurrencyGlyphs.TIP
	assert_eq(Money.t("+%d銭") % 12, C + "\u2009+12", "English: the coin's picture")
	assert_eq(Money.t("%d心付") % 3, T + "\u2009" + "3", "the kokorozuke picture (D250)")
	assert_eq(Money.t("%d狐火") % 3, T + "\u2009" + "3", "the old kitsunebi mark too")
	TranslationServer.set_locale("ja")
	assert_eq(Money.t("+%d銭") % 12, C + "\u2009+12", "Japanese: the same picture, no 銭")
	assert_eq(Money.t("+%d心付") % 2, T + "\u2009+2", "Japanese: the kokorozuke picture")
	TranslationServer.set_locale(was)
