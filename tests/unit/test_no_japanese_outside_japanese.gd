extends "res://tests/test_case.gd"
## No Japanese text in the game when another language is chosen (the owner, 9 Dec): money amounts use the language's
## word for coins and kitsunebi; Japanese keeps 銭 and 狐火.


func test_money_in_each_language() -> void:
	var was: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	assert_eq(Money.t("+%d銭") % 12, "+12 coins", "English: coins")
	assert_eq(Money.t("%d狐火") % 3, "3 kitsunebi", "English: kitsunebi")
	assert_eq(Money.t("+%d狐") % 2, "+2 kitsunebi", "the short fox mark too")
	TranslationServer.set_locale("ja")
	assert_eq(Money.t("+%d銭") % 12, "+12銭", "Japanese keeps 銭")
	TranslationServer.set_locale(was)
