class_name Money
extends RefCounted
## Amounts of money. The code writes amounts the Japanese way ("%d銭", "+%d心付", D250: kitsunebi became kokorozuke);
## Money.t turns the marks into the currencies' pictures, first, in every language (polish-01 item 41).

static func t(text: String) -> String:
	# Polish-01 item 41 (the owner: "currencies always shown as icons, never as words"): in every language the
	# amount is the currency's picture then the number ("◯ 120", the pictures are font characters: CurrencyGlyphs).
	var out: String = _AMOUNT.sub(text, "$2\u0001$1", true) if _AMOUNT != null else text
	out = out.replace("銭\u0001", CurrencyGlyphs.COIN + "\u2009")
	for mark: String in ["心付け", "心付", "狐火", "狐"]:
		out = out.replace(mark + "\u0001", CurrencyGlyphs.TIP + "\u2009")
	out = out.replace("心付け", CurrencyGlyphs.TIP).replace("心付", CurrencyGlyphs.TIP).replace("狐火", CurrencyGlyphs.TIP)
	out = out.replace("銭", CurrencyGlyphs.COIN)
	return _GAP.sub(out, "$1 $2", true) if _GAP != null else out  # (two amounts in a row: "120 ◯ +3")


static var _GAP: RegEx = _gap_re()


static func _gap_re() -> RegEx:
	var re := RegEx.new()
	re.compile("([0-9d])([\\x{e000}\\x{e001}])")
	return re


## An amount and its currency mark written after it ("120銭", "+%d心付"): rewritten picture first.
static var _AMOUNT: RegEx = _amount_re()


static func _amount_re() -> RegEx:
	var re := RegEx.new()
	re.compile("([+\\-]?(?:%d|[0-9][0-9,]*))\\s*(銭|心付け|心付|狐火|狐)")
	return re
