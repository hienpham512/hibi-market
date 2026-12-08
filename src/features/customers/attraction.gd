class_name Attraction
extends RefCounted
## Decorations draw customers (game-flow.md v3 section 11, rarity.md section 3; D91). The market's pieces carry
## attraction tags (BuildPieceData.tags); each customer likes some (CustomerProfile.likes): the more of them in the
## market, the likelier it comes. Decoration sets (data/sets) once complete add atmosphere and draw their customers
## three times as much. Each district (a land plot) has atmosphere stars from what stands in it. Pure functions over
## the game's state: MarketVisitors weighs visits with them; the build mode and the Customer Book show them.

const SETS: String = "res://data/sets"
## Each liked tag adds this much draw per piece (up to CAP pieces a tag counted).
const PER_PIECE: float = 0.12
const CAP: int = 6
## A complete set's draw for its customers.
const SET_DRAW: float = 3.0
## Atmosphere a district needs for each star (1..5).
const STARS: Array[int] = [8, 20, 40, 65, 100]
const TAG_NAMES: Dictionary = {"lantern": "Lanterns", "water": "Water", "flowers": "Flowers", "shrine": "Shrines", "fox": "Foxes",
	"cats": "Cats", "festive": "Festive", "calm": "Calm", "sweets": "Sweets", "nature": "Nature", "moon": "Moon", "snow": "Snow"}
const _WORDS: Array = ["Lanterns", "Water", "Flowers", "Shrines", "Foxes", "Cats", "Festive", "Calm", "Sweets", "Nature",  # i18n
	"Moon", "Snow"]  # i18n

static var _sets: Array[DecorSetData] = []


static func all_sets() -> Array[DecorSetData]:
	if _sets.is_empty():
		for file: String in ResourceLoader.list_directory(SETS):
			var d := load(SETS.path_join(file)) as DecorSetData
			if d != null:
				_sets.append(d)
		_sets.sort_custom(func(a: DecorSetData, b: DecorSetData) -> bool: return String(a.id) < String(b.id))
	return _sets


## How many built pieces (not blueprints) carry each tag.
static func tag_counts(game: GameState) -> Dictionary:
	var out: Dictionary = {}
	for p: Variant in game.market_pieces:
		if bool((p as Dictionary).get("bp", false)):
			continue
		var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
		if d == null:
			continue
		for t: String in d.tags:
			out[t] = int(out.get(t, 0)) + 1
	return out


## How many of each piece id are built.
static func piece_counts(game: GameState) -> Dictionary:
	var out: Dictionary = {}
	for p: Variant in game.market_pieces:
		if not bool((p as Dictionary).get("bp", false)):
			out[String(p.id)] = int(out.get(String(p.id), 0)) + 1
	return out


static func set_done(s: DecorSetData, counts: Dictionary) -> bool:
	for id: Variant in s.pieces:
		if int(counts.get(String(id), 0)) < int(s.pieces[id]):
			return false
	return true


static func completed_sets(game: GameState) -> Array[DecorSetData]:
	var counts: Dictionary = piece_counts(game)
	return all_sets().filter(func(s: DecorSetData) -> bool: return set_done(s, counts))


static func set_bonus(game: GameState) -> int:
	var n: int = 0
	for s: DecorSetData in completed_sets(game):
		n += s.atmosphere_bonus
	return n


## A customer's draw from the market's decorations: 1 + each liked tag's pieces (capped) × PER_PIECE, ×3 when a
## complete set draws it.
static func draw(profile: CustomerProfile, tags: Dictionary, done: Array) -> float:
	var w: float = 1.0
	for t: String in profile.likes:
		w += mini(int(tags.get(t, 0)), CAP) * PER_PIECE
	for s: Variant in done:
		if (s as DecorSetData).draws.has(String(profile.id)):
			w *= SET_DRAW
	return w


## Each district's atmosphere (what stands inside its land) and its stars (0..5).
static func district_atmosphere(game: GameState) -> Dictionary:
	var out: Dictionary = {}
	for id: String in MarketGrid.PLOTS:
		out[id] = 0
	for p: Variant in game.market_pieces:
		if bool((p as Dictionary).get("bp", false)):
			continue
		var d: BuildPieceData = MarketGrid.piece_data(StringName(p.id))
		if d == null or d.atmosphere <= 0:
			continue
		var at := Vector2(MarketGrid.ORIGIN.x + (int(p.x) + 0.5) * MarketGrid.CELL, MarketGrid.ORIGIN.y + (int(p.z) + 0.5) * MarketGrid.CELL)
		for id: String in MarketGrid.PLOTS:
			if (MarketGrid.PLOTS[id][0] as Rect2).has_point(at):
				out[id] = int(out[id]) + d.atmosphere
				break
	return out


static func stars(atmosphere: int) -> int:
	var n: int = 0
	for need: int in STARS:
		if atmosphere >= need:
			n += 1
	return n


static func stars_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(5 - n)


## The customers a piece's tags draw (who likes any of them), rarer first.
static func drawn_by(tags: PackedStringArray, profiles: Array[CustomerProfile]) -> Array[CustomerProfile]:
	var out: Array[CustomerProfile] = []
	for pr: CustomerProfile in profiles:
		for t: String in tags:
			if pr.likes.has(t):
				out.append(pr)
				break
	out.sort_custom(func(a: CustomerProfile, b: CustomerProfile) -> bool: return int(a.tier.tier) > int(b.tier.tier))
	return out


static func tag_name(t: String) -> String:
	return TranslationServer.translate(String(TAG_NAMES.get(t, t)))
