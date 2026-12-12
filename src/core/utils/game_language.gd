class_name GameLanguage
extends RefCounted
## The game's language (docs/ui-localization.md). Adapted from Hibi Town's
## GameLanguage. Texts are translated by Godot's TranslationServer from
## gettext files in res://locale/ (one <code>.po per language, keyed by the
## English text itself; listed in project.godot), so any Label or Button
## whose text is an English source string shows in the chosen language.
## Texts with values use tr("You have %d · %s") % [...]; translations keep
## the same placeholders (tests/unit/test_language.gd checks).
##
## The choice is saved on this device. Until the player chooses (or after
## choosing Automatic), the computer's language is used if the game has it,
## else English.

## The 10 launch languages, English first (the source language).
const SUPPORTED: Array[String] = ["en", "ja", "zh_CN", "ko", "fr", "de", "es", "it", "ru", "vi"]
## Each language by its own name, in its own letters (never translated).
const NAMES: Dictionary[String, String] = {
	"en": "English", "ja": "日本語", "zh_CN": "简体中文", "ko": "한국어", "fr": "Français",
	"de": "Deutsch", "es": "Español", "it": "Italiano", "ru": "Русский", "vi": "Tiếng Việt",
}
const SECTION: String = "display"
const KEY: String = "language"
const LOCALE_DIR: String = "res://locale/"

## Device settings file (tests point it elsewhere).
static var settings_path: String = DeviceSettings.DEFAULT_PATH


## The language in use (one of SUPPORTED).
static func current() -> String:
	var locale: String = TranslationServer.get_locale()
	return locale if locale in SUPPORTED else pick([locale])


## Applies the saved language, or the computer's when none is saved.
static func apply_saved() -> void:
	var saved: String = str(DeviceSettings.get_value(settings_path, SECTION, KEY, ""))
	set_language(saved if saved in SUPPORTED else device_default(), false)


## The computer's language when the game has it, else English.
static func device_default() -> String:
	return pick([OS.get_locale()])


## The first supported language among locale codes ("vi_VN", "fr-CA", "en"), else English.
static func pick(codes: Array) -> String:
	for code: Variant in codes:
		var found: String = match_code(str(code))
		if not found.is_empty():
			return found
	return "en"


## The game's language for one locale code ("zh-Hans-CN" -> "zh_CN",
## "es_MX" -> "es", "de_AT" -> "de"), "" if the game doesn't have it.
## Traditional Chinese is not offered yet, so it gets "" (English), not
## Simplified Chinese.
static func match_code(code: String) -> String:
	var lower: String = code.strip_edges().to_lower().replace("-", "_")
	var short: String = lower.substr(0, 2)
	if short == "zh":
		var traditional: bool = lower.contains("tw") or lower.contains("hk") or lower.contains("mo") or lower.contains("hant")
		return "" if traditional else "zh_CN"
	return short if short in SUPPORTED else ""


## No language chosen: the computer's is used.
static func is_automatic() -> bool:
	return str(DeviceSettings.get_value(settings_path, SECTION, KEY, "")) not in SUPPORTED


## Forgets the chosen language and follows the computer again.
static func use_automatic() -> void:
	DeviceSettings.erase_value(settings_path, SECTION, KEY)
	set_language(device_default(), false)


## Switches the language now; `save` keeps it on this device.
static func set_language(code: String, save: bool = true) -> void:
	if code not in SUPPORTED:
		code = "en"
	var changed_now: bool = TranslationServer.get_locale() != code
	TranslationServer.set_locale(code)
	if changed_now and Engine.get_main_loop() != null:
		UiFonts.apply("", code)  # (polish-04 #7: Chinese and Korean take their own base font)
	if save:
		DeviceSettings.set_value(settings_path, SECTION, KEY, code)
	if changed_now:
		var tree := Engine.get_main_loop() as SceneTree
		var bus: Node = tree.root.get_node_or_null(^"EventBus") if tree != null else null
		if bus != null:
			bus.language_changed.emit(code)


## Translates a text outside a Node (static code); in nodes use tr().
static func t(text: String) -> String:
	return TranslationServer.translate(text)
