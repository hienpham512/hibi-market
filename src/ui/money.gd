class_name Money
extends RefCounted
## Amounts of money in the player's language (the owner, 9 Dec: "I don't want Japanese text in the game when Japanese
## isn't the chosen language"). The code writes amounts the Japanese way ("%d銭", "+%d心付"); in Japanese 心付 reads
## 心付け; in every other language 銭 becomes the word for coins and 心付 (or the old 狐火 / 狐) the word for kokorozuke
## (D250: kitsunebi became kokorozuke tips).

static func t(text: String) -> String:
	if GameLanguage.current() == "ja":
		return text.replace("心付け", "心付").replace("心付", "心付け").replace("狐火", "心付け")
	var coins: String = " " + GameLanguage.t("coins")
	var tips: String = " " + GameLanguage.t("kokorozuke")
	return text.replace("心付け", tips).replace("心付", tips).replace("狐火", tips).replace("狐", tips).replace("銭", coins)
