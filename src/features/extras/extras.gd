class_name Extras
extends RefCounted
## The fun extras (game-flow.md v3 section 13; D93): today's special (one good sells for double), the weekly market
## fair (every 7th day: more customers, a prize for 30 sales), rush hours (lunch and dusk: more customers), a Mythic
## spirit's favour (a blessing until the next morning: crops grow faster, fish bite sooner), and achievements with
## titles shown on the market's gate. Pure rules over the game's state; the grants are requests in MarketRules.

const RUSH_HOURS: Array[Vector2] = [Vector2(11.5, 13.5), Vector2(17.5, 19.5)]
const RUSH_FACTOR: float = 1.6
const FAIR_FACTOR: float = 1.7
const FAIR_PRIZE_SALES: int = 30
const FAIR_PRIZE: String = "decor_nobori_banner_c"
const BLESSING_GROWTH: float = 1.5
const BLESSING_SECONDS: int = 1440

## id, name, the title it gives (shown on the gate), its test (over the game's state).
const ACHIEVEMENTS: Array = [
	["first_harvest", "First harvest", "", "harvest", 1],
	["green_thumb", "Green thumb", "Green-thumbed", "harvest", 100],
	["first_order", "A happy customer", "", "order", 1],
	["order_book", "Fifty orders", "Well-loved", "order", 50],
	["friends", "Ten customers met", "", "met", 10],
	["all_met", "Everyone has come", "Legendary", "met", 48],
	["orchard", "An orchard", "", "plant_tree", 3],
	["fisher", "Fisher", "Riverside", "fish", 20],
	["waters", "All the waters", "Seaside", "waters", 3],
	["staff", "A town of friends", "Bustling", "staff", 6],
	["sets", "Three sets", "Picturesque", "sets", 3],
	["lantern_lit", "Lantern-lit", "Lantern-lit", "atmosphere", 200],
	["rich", "Ten thousand coins", "Prosperous", "coins", 10000],
	["level_10", "Market level 10", "Thriving", "level", 10],
]
const _WORDS: Array = ["First harvest", "Green thumb", "Green-thumbed", "A happy customer", "Fifty orders", "Well-loved",  # i18n
	"Ten customers met", "Everyone has come", "Legendary", "An orchard", "Fisher", "Riverside", "All the waters", "Seaside",  # i18n
	"A town of friends", "Bustling", "Three sets", "Picturesque", "Lantern-lit", "Ten thousand coins", "Prosperous",  # i18n
	"Market level 10", "Thriving"]  # i18n


## Today's special: one good the player can make, chosen from the day's number (the same all day).
static func special_for(game: GameState, day: int) -> String:
	var pool: Array[String] = []
	for item: ItemData in game.items.values():
		if item.kind != ItemData.Kind.MATERIAL and OrderRules.can_make(game, item):
			pool.append(String(item.id))
	if pool.is_empty():
		return ""
	pool.sort()
	return pool[posmod(day * 7919, pool.size())]


static func is_fair(day: int) -> bool:
	return posmod(day + 1, 7) == 0


static func rush(hour: float) -> bool:
	for r: Vector2 in RUSH_HOURS:
		if hour >= r.x and hour < r.y:
			return true
	return false


static func blessed(game: GameState) -> bool:
	return game.blessing_until > game.now()


## How far an achievement has got (have, target).
static func progress(game: GameState, a: Array) -> Vector2i:
	var target: int = int(a[4])
	var have: int = 0
	match String(a[3]):
		"met":
			have = game.met.size()
		"waters":
			have = game.waters_open.size()
		"staff":
			have = game.staff.size()
		"sets":
			have = Attraction.completed_sets(game).size()
		"atmosphere":
			have = game.atmosphere
		"coins":
			have = game.coins
		"level":
			have = game.level
		_:
			have = int(game.lifetime.get(String(a[3]), 0))
	return Vector2i(mini(have, target), target)


## The best title earned (the last one in the list), "" none.
static func title(game: GameState) -> String:
	var best: String = ""
	for a: Array in ACHIEVEMENTS:
		if game.achievements.has(String(a[0])) and not String(a[2]).is_empty():
			best = String(a[2])
	return best
