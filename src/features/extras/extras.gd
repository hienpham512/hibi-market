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

## id, name, the title it gives (shown on the gate), its test (over the game's state), target, page (D261: the
## achievements book's pages). Steam achievements later map to the same ids.
const PAGES: Array[String] = ["Farm", "Market", "Customers", "Waters", "Town", "Story", "Collections"]
## D793 (the owner: "achievements can also have a reward to claim"): what claiming one gives, by its tier (bronze,
## silver, gold): coins, kokorozuke, and for a gold one some materials.
const CLAIM_REWARDS: Array = [{"coins": 150, "kokoro": 1}, {"coins": 400, "kokoro": 3},
	{"coins": 1000, "kokoro": 6, "items": {"plank": 5, "nail": 5}}]


## An achievement's tier: bronze, silver or gold by where it stands in its chain (the same count, rising targets); one
## that gives a title is gold.
static func tier(a: Array) -> int:
	if not String(a[2]).is_empty():
		return 2
	var chain: Array = []
	for b: Array in ACHIEVEMENTS:
		if String(b[3]) == String(a[3]):
			chain.append(int(b[4]))
	chain.sort()
	if chain.size() <= 1:
		return 1
	return clampi(int(float(chain.find(int(a[4]))) / (chain.size() - 1) * 2.0 + 0.01), 0, 2)


static func reward_of(a: Array) -> Dictionary:
	return CLAIM_REWARDS[tier(a)]


const ACHIEVEMENTS: Array = [
	["first_harvest", "First harvest", "", "harvest", 1, "Farm"],
	["harvest_25", "Twenty-five harvests", "", "harvest", 25, "Farm"],
	["green_thumb", "Green thumb", "Green-thumbed", "harvest", 100, "Farm"],
	["harvest_500", "Five hundred harvests", "Master farmer", "harvest", 500, "Farm"],
	["planter", "A hundred seeds sown", "", "plant", 100, "Farm"],
	["orchard", "An orchard", "", "plant_tree", 3, "Farm"],
	["animal_friend", "Fed the animals fifty times", "", "feed", 50, "Farm"],
	["maker", "Fifty goods made", "", "collect", 50, "Farm"],
	["maker_500", "Five hundred goods made", "Artisan", "collect", 500, "Farm"],
	["new_plots", "A plot past the fence", "", "extra_plots", 1, "Farm"],
	# D1012 (the owner: "a reward and an achievement for buying 50 crop plots and 12 rice paddies"): the whole field
	# (its 15 first plots and the 35 bought) and every paddy (4 and 8 bought)
	["field_50", "The full field: fifty crop plots", "Master of the fields", "field_plots", 50, "Farm"],
	["paddies_12", "Every rice paddy: twelve", "Rice master", "paddies", 12, "Farm"],
	["pond_keeper", "Three ponds", "", "ponds", 3, "Farm"],
	["farm_grows", "The farm grows", "Landowner", "areas", 1, "Farm"],
	["first_stall", "First goods on a shelf", "", "stock", 1, "Market"],
	["seller_100", "A hundred sold", "", "sell", 100, "Market"],
	["seller_1000", "A thousand sold", "Merchant", "sell", 1000, "Market"],
	["night_market", "Fifty sold to spirits", "Moonlit", "sell_night", 50, "Market"],
	["first_order", "A happy customer", "", "order", 1, "Market"],
	["order_book", "Fifty orders", "Well-loved", "order", 50, "Market"],
	["order_200", "Two hundred orders", "Beloved", "order", 200, "Market"],
	["upgrader", "Ten upgrades", "", "upgrade", 10, "Market"],
	["rich", "Ten thousand coins", "Prosperous", "coins", 10000, "Market"],
	["tips_50", "Fifty kokorozuke", "", "kokorozuke", 50, "Market"],
	["level_10", "Town level 10", "Thriving", "level", 10, "Market"],
	["level_20", "Town level 20", "Renowned", "level", 20, "Market"],
	["friends", "Ten customers met", "", "met", 10, "Customers"],
	["friends_25", "Twenty-five customers met", "", "met", 25, "Customers"],
	["all_met", "Everyone has come", "Legendary", "met", 48, "Customers"],
	["rare_guest", "A rare customer", "", "met_tier_2", 1, "Customers"],
	["epic_guest", "An epic customer", "", "met_tier_3", 1, "Customers"],
	["mythic_guest", "A mythic visitor", "", "met_tier_4", 1, "Customers"],
	["legendary_guest", "A legendary visit", "Blessed", "met_tier_5", 1, "Customers"],
	["every_rare", "Every rare customer", "", "met_tier_2", 8, "Customers"],
	["wishes", "Twenty wishes granted", "", "request", 20, "Customers"],
	["fisher", "Fisher", "Riverside", "fish", 20, "Waters"],
	["fisher_100", "A hundred fish", "Angler", "fish", 100, "Waters"],
	["waters", "All the waters", "Seaside", "waters", 3, "Waters"],
	["every_fish", "Every fish", "", "fish_kinds", 6, "Waters"],
	["cargo", "Ten crates loaded", "", "crate", 10, "Waters"],
	["cargo_100", "A hundred crates", "Shipper", "crate", 100, "Waters"],
	["homes_3", "Three homes", "", "homes", 3, "Town"],
	["homes_10", "Ten homes", "Townbuilder", "homes", 10, "Town"],
	["residents_10", "Ten residents", "", "residents", 10, "Town"],
	["staff", "A town of friends", "Bustling", "staff", 6, "Town"],
	["sets", "Three sets", "Picturesque", "sets", 3, "Town"],
	["lantern_lit", "Lantern-lit", "Lantern-lit", "atmosphere", 200, "Town"],
	["land", "New land", "", "land_plots", 2, "Town"],
	["all_land", "All the land", "Lord of the market", "land_plots", 7, "Town"],
	["lost_found", "Five lost things returned", "Kind-hearted", "lost_returned", 5, "Town"],
	["doctor_help", "Ten remedies for the doctor", "", "herbal", 10, "Town"],
	["first_chapter", "A story begins", "", "chapters", 5, "Story"],
	["storyteller", "Twenty chapters read", "", "chapters", 20, "Story"],
	["all_stories", "Every chapter", "Storyteller", "chapters", 62, "Story"],
	["home_sweet", "A furnished room", "", "rooms", 1, "Story"],
	["home_all", "Every room furnished", "Homemaker", "rooms", 5, "Story"],
	["rare_seed", "A rare seed", "", "rare_seeds", 1, "Collections"],
	["rare_seeds", "Every rare seed", "Collector", "rare_seeds", 7, "Collections"],
	["recipes_20", "Twenty recipes", "", "recipes", 20, "Collections"],
	["recipes_all", "Every recipe", "Gourmet", "recipes", 45, "Collections"],
	["decor_30", "Thirty decorations", "", "place_decor", 30, "Collections"],
	["furniture_10", "Ten pieces of furniture", "", "furniture", 10, "Collections"],
	["level_15", "Town level 15", "Pillar of the town", "level", 15, "Town"],  # (D820, D822)
	["prayers_10", "Ten prayers", "", "prayer", 10, "Town"],  # (D830: prayers at your temples)
	["prayers_200", "Two hundred prayers", "Shrine keeper", "prayer", 200, "Town"],
	["level_top", "The top level", "Master of the market", "level", 20, "Town"],  # (D820; D822: the top level is 20)
	# D819 (the owner: "every time the player unlocks all the land or waters of the market or the farm, the whole
	# mountain, every kind of shop, every animal pen or every factory: a card of congratulations and an achievement"):
	# milestones, each counted against the game's own total (their target is worked out: MILESTONES)
	["all_market_land", "Every plot of the market", "Lord of the land", "all_market_land", 0, "Town"],
	["all_market_water", "All the market's waters", "Keeper of the waters", "all_market_water", 0, "Waters"],
	["all_farm_land", "The whole farm", "Master of the farm", "all_farm_land", 0, "Farm"],
	["all_farm_water", "The farm's whole stream", "Stream keeper", "all_farm_water", 0, "Waters"],
	["all_mountain", "The whole mountain open", "Mountain guardian", "all_mountain", 0, "Farm"],
	["all_shops", "Every kind of shop", "Merchant of every trade", "all_shops", 0, "Market"],
	["all_pens", "Every animal pen", "Friend of every animal", "all_pens", 0, "Farm"],
	["all_factories", "Every factory", "Master maker", "all_factories", 0, "Farm"],
]
const MILESTONES: Array[String] = ["all_market_land", "all_market_water", "all_farm_land", "all_farm_water", "all_mountain",
	"all_shops", "all_pens", "all_factories"]
const _WORDS_MILESTONES: Array = ["Every plot of the market", "Lord of the land", "All the market's waters",  # i18n
	"Keeper of the waters", "The whole farm", "Master of the farm", "The farm's whole stream", "Stream keeper",  # i18n
	"The whole mountain open", "Mountain guardian", "Every kind of shop", "Merchant of every trade", "Every animal pen",  # i18n
	"Friend of every animal", "Every factory", "Master maker", "Town level 15", "Pillar of the town", "The top level",  # i18n
	"Master of the market", "Ten prayers", "Two hundred prayers", "Shrine keeper"]  # i18n


## D819: a milestone's [have, total] from the game's own content: the market's plots and water parts, the farm's
## meadows and stream parts, the mountain's areas, the kinds of shop, pen and factory there are.
static var _farm_kinds: Array[FarmBuildingData] = []


static func milestone(game: GameState, kind: String) -> Vector2i:
	match kind:
		"all_market_land":
			return Vector2i(MarketGrid.PLOTS.keys().filter(func(k: Variant) -> bool: return game.land_plots.has(String(k))).size(), MarketGrid.PLOTS.size())
		"all_market_water":
			var parts: Dictionary = MarketRules.water_plots((load(MarketRules.MARKET_TERRAIN) as WorldTerrain))
			return Vector2i(parts.keys().filter(func(k: Variant) -> bool: return game.water_plots.has(String(k))).size(), parts.size())
		"all_farm_land":
			return Vector2i(FarmLandRules.AREAS.keys().filter(func(k: Variant) -> bool: return game.farm_areas.has(String(k))).size(), FarmLandRules.AREAS.size())
		"all_farm_water":
			var fparts: Dictionary = MarketRules.farm_water_plots(load(FarmBase.TERRAIN) as WorldTerrain)
			return Vector2i(fparts.keys().filter(func(k: Variant) -> bool: return game.water_plots.has(String(k))).size(), fparts.size())
		"all_mountain":
			return Vector2i((game.mountain.get("open", [MountainClear.FIRST]) as Array).size(), MountainClear.GRID.x * MountainClear.GRID.y)
		"all_shops":
			var kinds: Dictionary = {}
			for d: BuildPieceData in MarketGrid.all_pieces():
				var t: TownBuildingData = game.town_types.get(d.town) as TownBuildingData if d.town != &"" else null
				if t != null and t.kind == TownBuildingData.Kind.SHOP and not d.fixed:
					kinds[String(t.id)] = true
			var have: int = 0
			for v: Variant in game.lots.values():
				if kinds.has(String(v)):
					kinds[String(v)] = false
			for k: Variant in kinds:
				if kinds[k] == false:
					have += 1
			return Vector2i(have, kinds.size())
		"all_pens", "all_factories":
			var want: String = "pen" if kind == "all_pens" else "workshop"
			var total: int = 0
			var built: int = 0
			if _farm_kinds.is_empty():  # (D953: read from disk once)
				for f: String in ResourceLoader.list_directory("res://data/farm_buildings"):
					var fb0 := load("res://data/farm_buildings".path_join(f.trim_suffix(".remap"))) as FarmBuildingData if f.contains(".tres") else null
					if fb0 != null:
						_farm_kinds.append(fb0)
			for fb: FarmBuildingData in _farm_kinds:
				if String(fb.kind) != want:
					continue
				total += 1
				if game.farm_built.keys().any(func(k: Variant) -> bool: return MarketRules.base_of(String(k)) == String(fb.id)):
					built += 1
			return Vector2i(built, total)
	return Vector2i(0, 1)
const _WORDS: Array = ["Farm", "Market", "Customers", "Waters", "Town", "Story", "Collections",  # i18n
	"First harvest", "Twenty-five harvests", "Green thumb", "Green-thumbed", "Five hundred harvests", "Master farmer",  # i18n
	"The full field: fifty crop plots", "Master of the fields", "Every rice paddy: twelve", "Rice master",  # i18n
	"A hundred seeds sown", "An orchard", "Fed the animals fifty times", "Fifty goods made", "Five hundred goods made", "Artisan",  # i18n
	"A plot past the fence", "Three ponds", "The farm grows", "Landowner", "First goods on a shelf", "A hundred sold",  # i18n
	"A thousand sold", "Merchant", "Fifty sold to spirits", "Moonlit", "A happy customer", "Fifty orders", "Well-loved",  # i18n
	"Two hundred orders", "Beloved", "Ten upgrades", "Ten thousand coins", "Prosperous", "Fifty kokorozuke", "Town level 10",  # i18n
	"Thriving", "Town level 20", "Renowned", "Ten customers met", "Twenty-five customers met", "Everyone has come", "Legendary",  # i18n
	"A rare customer", "An epic customer", "A mythic visitor", "A legendary visit", "Blessed", "Every rare customer",  # i18n
	"Twenty wishes granted", "Fisher", "Riverside", "A hundred fish", "Angler", "All the waters", "Seaside", "Every fish",  # i18n
	"Ten crates loaded", "A hundred crates", "Shipper", "Three homes", "Ten homes", "Townbuilder", "Ten residents",  # i18n
	"A town of friends", "Bustling", "Three sets", "Picturesque", "Lantern-lit", "New land", "All the land", "Lord of the market",  # i18n
	"Five lost things returned", "Kind-hearted", "Ten remedies for the doctor", "A story begins", "Twenty chapters read",  # i18n
	"Every chapter", "Storyteller", "A furnished room", "Every room furnished", "Homemaker", "A rare seed", "Every rare seed",  # i18n
	"Collector", "Twenty recipes", "Every recipe", "Gourmet", "Thirty decorations", "Ten pieces of furniture"]  # i18n


## Today's special: one good the player can make, chosen from the day's number (the same all day).
static func special_for(game: GameState, day: int) -> String:
	var pool: Array[String] = []
	for item: ItemData in game.items.values():
		if item.kind != ItemData.Kind.MATERIAL and OrderRules.can_make(game, item) and OrderRules.in_season(game, item):  # (D467: a dish may be the special)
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
	if MILESTONES.has(String(a[3])):  # (D819: against the game's own total)
		var m: Vector2i = milestone(game, String(a[3]))
		return Vector2i(mini(m.x, m.y), maxi(1, m.y))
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
		"kokorozuke":
			have = game.kokorozuke
		"extra_plots":
			have = game.extra_plots.filter(func(e: Dictionary) -> bool: return FarmLandRules.kind_of(e) != "pond").size()
		"field_plots":  # (D1012: the field's plots open: its first ones and each bought)
			have = MarketRules.open_plots(game)
		"paddies":  # (D1012: the paddies open: the first ones and each bought)
			have = MarketRules.PADDIES_OPEN + game.paddy_bought.filter(func(o: Variant) -> bool: return int(o) >= MarketRules.PADDIES_OPEN).size()
		"ponds":
			have = FarmLandRules.extra_count(game, false, "pond")
		"areas":
			have = game.farm_areas.size()
		"homes":
			have = game.lots.values().filter(func(t: Variant) -> bool: return String(t).begins_with("home_") or String(t) == "ryokan").size()
		"residents":
			have = game.residents.size()
		"land_plots":
			have = game.land_plots.size()
		"chapters":
			for v: Variant in game.story_chapters.values():
				have += int(v)
		"rooms":
			var furnished: Dictionary = {}  # (polish-02 #2: the rooms with a piece standing in them)
			for it: Variant in HouseRules.items(game):
				furnished[HouseRules.room_at(float(it.x), float(it.z))] = true
			furnished.erase("")
			have = furnished.size()
		"rare_seeds":
			have = game.rare_seeds.size()
		"recipes":
			have = Books.found(game, "recipes")
		"fish_kinds":
			for k: Variant in game.lifetime:
				have += 1 if String(k).begins_with("catch_") else 0
		_:
			if String(a[3]).begins_with("met_tier_"):
				var tier: int = int(String(a[3]).trim_prefix("met_tier_"))
				for who: Variant in game.met:
					have += 1 if _tier_of(String(who)) >= tier else 0
			else:
				have = int(game.lifetime.get(String(a[3]), 0))
	return Vector2i(mini(have, target), target)


static var _tiers: Dictionary = {}


static func _tier_of(who: String) -> int:
	if not _tiers.has(who):
		var path := "res://data/customers/%s.tres" % who
		var pr := load(path) as CustomerProfile if ResourceLoader.exists(path) else null
		_tiers[who] = int(pr.tier.tier) if pr != null and pr.tier != null else 0
	return int(_tiers[who])


## An achievement's page (D261); older entries without one go to Market.
static func page_of(a: Array) -> String:
	return String(a[5]) if a.size() > 5 else "Market"


## The best title earned (the last one in the list), "" none.
static func title(game: GameState) -> String:
	var best: String = ""
	for a: Array in ACHIEVEMENTS:
		if game.achievements.has(String(a[0])) and not String(a[2]).is_empty():
			best = String(a[2])
	return best
