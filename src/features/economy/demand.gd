class_name Demand
extends RefCounted
## Game flow v5, phase D (D221; the owner: "what customers want depends on the weather and the season, e.g. rain: they
## want umbrellas; the weather tips tell the player what to prepare"). The weather is drawn per real hour from its
## season's odds (Weather.draw), the same for everyone and known in advance, so the next hour can be told.
## While a weather or a season lasts, its wanted goods are picked first by customers, draw more of them to the stalls
## that hold them, and sell for WANT_BONUS more; its businesses (an umbrella shop in the rain, oden in the snow…) earn
## TOWN_BONUS times their tips. Pure functions of UTC (the rules use them; the HUD tells them).

const WANT_BONUS: float = 1.25
const TOWN_BONUS: float = 2.0
## weather kind -> the goods wanted
const BY_WEATHER: Dictionary = {
	Weather.Kind.RAIN: ["udon", "kitsune_udon", "tsukimi_udon", "houtou", "clam_soup", "green_tea", "hojicha"],
	Weather.Kind.SNOW: ["houtou", "udon", "tsukimi_udon", "clam_soup", "hojicha", "imo_yokan", "sweet_potato"],
	Weather.Kind.PETALS: ["dango", "ichigo_daifuku", "matcha", "onigiri", "strawberry", "sesame_tea"],
	Weather.Kind.LEAVES: ["sweet_potato", "imo_yokan", "kabocha", "persimmon", "senbei", "mikan"],
}
## season -> the goods wanted all season long
const BY_SEASON: Dictionary = {
	# (D261: each season's own crops and the stall dishes of the season are wanted too: its little festival)
	"Spring": ["strawberry", "ichigo_daifuku", "dango", "cabbage", "matcha", "bamboo_shoot", "sakura_leaf"],
	"Summer": ["matcha_latte", "grilled_ayu", "ayu", "purin", "tamagoyaki", "onigiri", "edamame", "cucumber", "watermelon", "kakigori"],
	"Autumn": ["sweet_potato", "kabocha", "persimmon", "imo_yokan", "senbei", "carp_kabayaki", "chestnut", "matsutake", "tempura"],
	"Winter": ["daikon", "houtou", "mikan", "clam_soup", "hojicha", "tai_shioyaki", "napa_cabbage", "yuzu", "oden"],
}
## weather kind -> the town's businesses that do better in it ("CLEAR_SUMMER": clear days in summer)
const TOWN_BY_WEATHER: Dictionary = {
	Weather.Kind.RAIN: ["umbrella", "sento", "noodle"],
	Weather.Kind.SNOW: ["oden", "sento", "izakaya", "sake"],
	Weather.Kind.PETALS: ["dango_cafe", "sake", "flowers"],
	Weather.Kind.LEAVES: ["yakitori", "tea_store", "pottery"],
	"CLEAR_SUMMER": ["fans_kites", "goldfish", "masks"],
}
const _WORDS: Array = ["Wanted: %s", "Next hour: %s", "%s sell for more today."]  # i18n


static func weather_at(unix: int) -> int:
	return int(Weather.draw(unix)[0])


## The goods wanted at `unix` (the weather's and the season's).
static func wanted(unix: int) -> Array[String]:
	var out: Array[String] = []
	for id: String in BY_WEATHER.get(weather_at(unix), []):
		out.append(id)
	for id: String in BY_SEASON.get(Weather.season_of(unix), []):
		if not out.has(id):
			out.append(id)
	return out


static func is_wanted(unix: int, item: String) -> bool:
	return wanted(unix).has(item)


## A good's price factor now (WANT_BONUS when wanted).
static func bonus(unix: int, item: String) -> float:
	return WANT_BONUS if is_wanted(unix, item) else 1.0


## The town businesses doing better at `unix`.
static func busy_town(unix: int) -> Array:
	var kind: int = weather_at(unix)
	var out: Array = (TOWN_BY_WEATHER.get(kind, []) as Array).duplicate()
	if kind == Weather.Kind.CLEAR and Weather.season_of(unix) == "Summer":
		out.append_array(TOWN_BY_WEATHER["CLEAR_SUMMER"])
	return out


## A town business's tip factor now.
static func town_bonus(unix: int, town_id: String) -> float:
	return TOWN_BONUS if busy_town(unix).has(town_id) else 1.0


## The weather tip for the HUD: what is wanted now, and the next hour's weather when it changes (what to prepare).
## `name_of` turns a good's id into its shown name.
static func tip(unix: int, name_of: Callable, limit: int = 3) -> String:
	var names: Array[String] = []
	for id: String in wanted(unix).slice(0, limit):
		names.append(String(name_of.call(id)))
	var lines: Array[String] = []
	if not names.is_empty():
		lines.append(TranslationServer.translate("Wanted: %s") % ", ".join(names))
	var next_hour: int = (unix / 3600 + 1) * 3600
	if weather_at(next_hour) != weather_at(unix):
		var next: Array = Weather.draw(next_hour)
		lines.append(TranslationServer.translate("Next hour: %s") % TranslationServer.translate(String(Weather.NAMES[int(next[0])])))
	return "\n".join(lines)
