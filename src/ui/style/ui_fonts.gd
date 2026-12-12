class_name UiFonts
extends RefCounted
## Polish-04 #7 (the owner: "change the game font to one with a Japanese feel: an open-licence font (SIL OFL), brush or
## soft-gothic, for titles and body; all 10 languages; matching fallbacks; show 2–3 options first; keep numbers
## readable"): the game's fonts, all shipped (no language borrows the computer's), set on the two shared fonts
## (UiStyle.BODY_FONT, TITLE_FONT) so every label follows.
## Looks: "maru" (M PLUS Rounded 1c: soft round gothic, body and titles; chosen), "kiwi" (Kiwi Maru titles: a soft
## round mincho; M PLUS body), "zen" (Zen Maru Gothic body and titles). Each covers Latin with every Vietnamese
## diacritic and Cyrillic through M PLUS (Kiwi and Zen fall back to it); Chinese takes Noto Sans SC and Korean Gowun
## Dodum as their base (matching weights), so a hanzi never shows in a Japanese shape and Hangul is soft.

const DIR: String = "res://assets/fonts/ui/"
const LOOKS: Dictionary = {
	"maru": ["MPLUSRounded1c-Medium.ttf", "MPLUSRounded1c-ExtraBold.ttf"],
	"kiwi": ["MPLUSRounded1c-Medium.ttf", "KiwiMaru-Medium.ttf"],
	"zen": ["ZenMaruGothic-Medium.ttf", "ZenMaruGothic-Bold.ttf"],
}
const DEFAULT_LOOK: String = "maru"
const CHINESE: String = "NotoSansSC-hibi.ttf"
const KOREAN: String = "GowunDodum-hibi.ttf"
const LATIN: String = "MPLUSRounded1c-Medium.ttf"  # (every look's last resort for Vietnamese and Cyrillic)
const SETTINGS_SECTION: String = "display"
const SETTINGS_KEY: String = "font_look"

static var look: String = ""
static var _files: Dictionary = {}


static func file(name: String) -> FontFile:
	if not _files.has(name):
		_files[name] = load(DIR + name) as FontFile
	return _files[name]


## The look saved on this device (or the default).
static func saved_look() -> String:
	var v: String = String(DeviceSettings.get_value(DeviceSettings.DEFAULT_PATH, SETTINGS_SECTION, SETTINGS_KEY, DEFAULT_LOOK))
	return v if LOOKS.has(v) else DEFAULT_LOOK


## The two shared fonts as this class sets them (tests read them here).
static func body() -> FontVariation:
	return UiStyle.BODY_FONT


static func title() -> FontVariation:
	return UiStyle.TITLE_FONT


## Sets the two shared fonts for a look and the language shown (`locale`, TranslationServer's).
static func apply(look_id: String = "", locale: String = "") -> void:
	look = look_id if LOOKS.has(look_id) else (look if LOOKS.has(look) else saved_look())
	if locale.is_empty():
		locale = TranslationServer.get_locale()
	var lang: String = locale.get_slice("_", 0)
	var spec: Array = LOOKS[look]
	_set_font(UiStyle.BODY_FONT, String(spec[0]), lang, false)
	_set_font(UiStyle.TITLE_FONT, String(spec[1]), lang, true)


static func _set_font(target: FontVariation, base_name: String, lang: String, title: bool) -> void:
	if target == null:
		return
	var base: FontFile = file(base_name)
	var chain: Array[String] = [LATIN, KOREAN, CHINESE]
	if lang == "zh":  # (Chinese: its own font first, so shared hanzi take the Chinese shapes)
		base = file(CHINESE)
		chain = [base_name, LATIN, KOREAN]
	elif lang == "ko":
		base = file(KOREAN)
		chain = [base_name, LATIN, CHINESE]
	if base == null:
		return
	target.base_font = base
	var fb: Array[Font] = []
	if CurrencyGlyphs.font() != null:
		fb.append(CurrencyGlyphs.font())  # (polish-01 item 41: the coin and kokorozuke pictures first)
	for n: String in chain:
		var f: FontFile = file(n)
		if f != null and f != base and not fb.has(f):
			fb.append(f)
	target.fallbacks = fb
	target.variation_opentype = {}
	# (titles in Chinese and Korean: their fonts have one weight here: a touch of embolden makes them titles)
	target.variation_embolden = 0.55 if title and lang in ["zh", "ko"] else 0.0
