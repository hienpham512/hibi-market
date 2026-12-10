extends "res://tests/test_case.gd"
## No Japanese text in the game when another language is chosen (the owner, 9 Dec): money amounts use the language's
## word for coins and kokorozuke; Japanese keeps 銭 and 心付け.


func test_money_in_each_language() -> void:
	var was: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	assert_eq(Money.t("+%d銭") % 12, "+12 coins", "English: coins")
	assert_eq(Money.t("%d心付") % 3, "3 kokorozuke", "English: kokorozuke (D250)")
	assert_eq(Money.t("%d狐火") % 3, "3 kokorozuke", "the old kitsunebi mark reads kokorozuke too")
	TranslationServer.set_locale("ja")
	assert_eq(Money.t("+%d銭") % 12, "+12銭", "Japanese keeps 銭")
	assert_eq(Money.t("+%d心付") % 2, "+2心付け", "Japanese: 心付け")
	TranslationServer.set_locale(was)
