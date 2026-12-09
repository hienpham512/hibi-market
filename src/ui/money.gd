class_name Money
extends RefCounted
## Amounts of money in the player's language (the owner, 9 Dec: "I don't want Japanese text in the game when Japanese
## isn't the chosen language"). The code writes amounts the Japanese way ("%d銭", "+%d狐火"); in Japanese they stay
## as they are, in every other language 銭 becomes the word for coins and 狐火 / 狐 the word for kitsunebi.

static func t(text: String) -> String:
	if GameLanguage.current() == "ja":
		return text
	var coins: String = " " + GameLanguage.t("coins")
	var fox: String = " " + GameLanguage.t("kitsunebi")
	return text.replace("狐火", fox).replace("狐", fox).replace("銭", coins)
