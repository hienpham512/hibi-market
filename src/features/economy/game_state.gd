class_name GameState
extends Node
## The player's game (Milestone 2's core loop, first playable): the wallet (coins by day, kitsunebi from spirits at
## night), experience and market level, the storehouse (shared by both places, world.md 3.3), the fields' crops, the
## workshops' work, the market stores' stock, the buildings' levels, the decorations owned, and the player's own
## layout changes (moved, added, stored pieces and stalls). Owned by the main scene (not an autoload: rule 3); its
## rules are in MarketRules (every grant or spend is a request to the Backend: rule 6). Saved to the main slot.

signal changed
signal levelled_up(level: int)
## Something the player did was accepted (goals count these): kind (plant, harvest, collect, stock, sell, sell_night,
## upgrade, buy_decor, place_decor, meet, order, level), how many.
signal happened(kind: StringName, amount: int)

const SAVE_EVERY: float = 20.0
const ITEMS: String = "res://data/items"
const RECIPES: String = "res://data/recipes"
const TOWN: String = "res://data/town"
const FARM_ITEMS: String = "res://data/farm_items"
const ORCHARD: String = "res://data/orchard"
const STAFF: String = "res://data/staff"
## A new farm's seed packets (and an old save's, from before the farm store).
const STARTER_SEEDS: Dictionary = {"daikon": 12, "rice": 8, "cabbage": 8}
const STARTER_COINS: int = 1000

var coins: int = 80
## D250: the kokorozuke 心付け wallet (tips from customers). Saved under its old key "fox" (it was kitsunebi before
## D244), so a save's kitsunebi convert 1:1 by themselves. Read and write it as `kokorozuke`.
var fox: int = 0
var prefs: Dictionary = {}
var rare_seeds: Dictionary = {}
var lost_items: Array = []
var story_chapters: Dictionary = {}
var rented: Dictionary = {}
var ships: Dictionary = {}
var house_rooms: Dictionary = {}
var farm_areas: Array = []
var ponds: Array = []
var extra_plots: Array = []
var rotations: Dictionary = {}
var achieved_at: Dictionary = {}
var fishermen: Dictionary = {}
var herbal: Dictionary = {}
var guides_seen: Array = []
var stall_seats: Dictionary = {}
var land_v2: bool = true
var order_season: String = ""
## D656: Old Tetsu at the market's water parts: part -> {at (hired UTC), level 1–3, night, basket {fish: n}, next (UTC)}.
var tetsu: Dictionary = {}
## D668: stores whose seller must keep the player's list as it is (the switch off); absent: the seller may swap a sold-out
## good for another one of theirs in the storehouse.
var seller_fixed: Dictionary = {}
## D1117: the market events' thief now ({} none: ThiefRules) and today's plan of thieves.
var thief: Dictionary = {}
var thief_day: Dictionary = {}
## D1126: the giant spirit visiting now ({} none: GiantRules) and tonight's plan.
var giant: Dictionary = {}
var giant_night: Dictionary = {}
## D1128: stalls frozen by Yuki-nyūdō: store -> until (UTC); they sell slowly until then.
var frozen: Dictionary = {}
## D1139: buildings a giant smashed: lot -> {by, at}; they don't work (sell, house) until repaired.
var damaged: Dictionary = {}
## D1163: each shrine's and the temple's guardian level (uid -> 2 or 3; 1 when absent).
var shrine_levels: Dictionary = {}
## D1124: the caught thieves' bags not opened yet: [{id, post, kind, stolen, manual, by, at}].
var thief_bags: Array = []
## D1108: stores the player has paused: store -> true. A paused store sells nothing and its sellers put nothing out.
var shop_paused: Dictionary = {}
## D671: the orders of the day once the story is over: {day, tasks [{kind, key, item, target, from}], done, claimed}.
var day_orders: Dictionary = {}
## D688: the past days' challenges, newest first: [{day, done (n), of (n), pack ("" none)}], 30 kept.
var day_log: Array = []
## D712: a land deed being drawn up at the town hall: {ready}; {} for none.
var deed_order: Dictionary = {}
## D695: the forest's and the mountain's day: {day, forage [...], digs [...], chest {...}, kodama {...}}.
var wilds: Dictionary = {}
var fishers_refunded: bool = false  # (D656: the old waterside fishermen's hire paid back, once)
var fishers_hired: Dictionary = {}  # plot -> UTC hired: the fishermen hired at the plots by the water (polish-02 #33)
var boat_bought: Dictionary = {}  # cargo ship's away visit -> {fish: bought from the fishing boats} (polish-02 #36)
var boat_requests: Dictionary = {}  # {visit, items: [ids]}: what the player asked the boats to bring next (D766)
var boat_exported: Dictionary = {}  # cargo ship's away visit -> {good: sold to the fishing boats} (D766)
var shop_ask: Dictionary = {}       # a customer at the Import shop asking for a good (D766), {} when none
var shop_ask_next: int = 0          # when the next one may come (UTC)
var mountain: Dictionary = {}       # the mountain's clearing (D772, MountainClear)
var gather_wait: Dictionary = {}  # forest spot -> seconds it takes to grow back after its last find (polish-02 #31)
var goals_seen: Array = []
var field_bought: Array = []
var paddy_bought: Array = []
var land_v3: bool = true
var kokorozuke: int:
	get:
		return fox
	set(v):
		fox = v
var xp: int = 0
var level: int = 1
var storehouse: Dictionary = {}       # item id -> count
var fields: Dictionary = {}           # field key -> {crop, planted_at}
var crafting: Dictionary = {}         # workshop id -> {recipe, start, seconds}: the job at the front
var queues: Dictionary = {}           # workshop id -> [{recipe, start, seconds}]: the jobs after it, each starting as the one before ends
var seeds: Dictionary = {}            # crop id -> seed packets (bought at the farm store; one per planting)
var farm_items: Dictionary = {}       # farm item id -> count (fertilizer…; a tool: how many of it)
## Polish-03 #15: a tool's uses left on the one in hand (id -> uses); a fresh one from the stack when it wears out.
var tool_wear: Dictionary = {}
## Polish-03 #24: the skills learned (ids, data/skills); a point a Town level from level 2 (skill_points()).
var skills: Array = []
var bonus_skill_points: int = 0  # (D1132: one from each grand reward pack)
var tool_save_carry: float = 0.0  # (the Careful hands skill: a use saved each time this reaches 1)
var orchard: Dictionary = {}          # orchard plot key -> {tree, planted_at, picked_at} (D89)
var saplings: Dictionary = {}         # tree id -> saplings bought, to plant
var gathered: Dictionary = {}         # gathering spot key -> UTC it was last gathered (it grows back)
var storehouse_level: int = 1         # the storehouse's size (upgraded with wood, bamboo and stone)
var staff: Dictionary = {}            # staff id -> {job, level, xp}: who is hired and what they do (D90)
var field_last: Dictionary = {}       # field key -> the crop last grown there (helpers replant it)
var last_visit: Dictionary = {}       # customer id -> UTC of their last visit (rarity's visit limits: D91)
var gifts_at: Dictionary = {}         # customer id -> UTC of their last tip or gift
var waters_open: Array = []
## D640 (the owner: "the river is divided into several parts, bought like the land"): the market's parts of water bought
## (MarketRules.water_plots: "<water>_<i>_<j>").
var water_plots: Array = []
## D641: whole waters bought before the parts were given their parts (once, both places).
var water_parts_given: bool = false
## D627: the game minutes the player has moved their clock forward (or back), paid in coins (MarketRules shift_time).
var time_shift: int = 0           # the waters opened: river, lake, sea (D92)
var blessing_until: int = 0           # UTC: a Mythic spirit's favour lasts until then (D93)
var firefly_until: int = 0            # UTC: D918's firefly evening (fireflies released at a temple) lasts until then
var achievements: Array = []          # achievement ids earned (Extras.ACHIEVEMENTS)
var achievements_claimed: Array = []  # those whose reward was claimed (D793)
var news_seen: int = -1  # the market day whose town news was last opened (D802: Menu's dot)
var helpers_first: Array = []  # goods the helpers do before anything else (D817)
var chapter_gifts: Array = []  # chapters whose starting gift was given (D1022)
var helpers_first_limit: Dictionary = {}  # good -> how many to make before it stops being first (D1003; 0 none)
var helpers_first_made: Dictionary = {}  # good -> how many gained since it was marked first (D1042)
var gather_renewed: bool = false  # (D1067)
var first_limit_v2: bool = false  # (D1080)
var closed_total: int = 0  # seconds the game has spent closed, summed: its clock stands still then (D1053)
var saved_real: int = 0    # the real UTC of the last save (D1053)
var level_rewards: Array = []  # reward levels (13–20) already claimed (D820)
var sea: Dictionary = {}  # polish-05: the port, trade ship contracts, import requests, liner, tickets, mothership, voyages, crew (D1250+)
var mood: Dictionary = {}  # polish-05 §6: the market mood {value, at, log} (MarketMood)
var milestones: Dictionary = {}  # polish-05 §14: stage rewards claimed {id: [25, 50…]}
var island: Dictionary = {}  # the Lighthouse Island: {restored: [ids], working: {id, ready}} (D823)
var donations: Dictionary = {}  # temple uid -> {coins, kokoro, items, prayers} (D830)
var lifetime: Dictionary = {}         # what was done, all time: harvest, order, fish, plant_tree… (achievements count these)
var fair_prizes: Array = []           # the days whose fair prize was won
var fished: Dictionary = {}           # fishing spot key -> UTC it was last fished
var stock: Dictionary = {}            # store id -> {item id -> count}
var building_levels: Dictionary = {}  # "place:building id" -> level
var decor_owned: Dictionary = {}      # model path -> count
var edits: Dictionary = {}            # place -> {pieces: {index: [x, z, yaw, removed]}, added: [...], buildings: {...}}
var sold_today: int = 0
var earned_today: int = 0
var fox_today: int = 0
var goal_progress: Dictionary = {}    # goal id -> count
var goals_done: Array = []            # claimed goal ids
var met: Dictionary = {}              # customer profile id -> visits
var orders: Array = []                # [{id, items: {item: count}, coins, xp, fox}]
var next_order_at: int = 0            # UTC: when an empty order slot fills again
var prices: Dictionary = {}           # good id -> -1 lower, 1 higher (absent: the suggested price; D102)
var on_sale: Dictionary = {}          # good id -> % off (10..90): sold first, faster (D757)
var untilled: Dictionary = {}         # field key -> true: bare soil after a harvest, to hoe (D136)
## Polish-04 #17 (the owner: "plots start untilled, new plots and the plots at the start of the game"): from this save
## on, a plot is bare soil until it is tilled (`tilled`); older saves keep their own (`untilled`, D136).
var soil_v2: bool = true
var tilled: Dictionary = {}           # field key -> true: hoed, ready for a seed (soil_v2)
var lost_returned: Array = []         # (polish-04 #31) the newest returns at the guard post: {item, owner, at, found}
var factory_steps: Dictionary = {}    # factory id -> its upgrade step (MarketRules.FACTORY_STEPS, D123)
var setups: Dictionary = {}           # store id -> {order: [good ids], qty: {good id -> count}}: its setup card (D111)
var last_setups: Dictionary = {}      # the setups at the last market's close ("Same as last market")
var lots: Dictionary = {}             # market slot id -> town building id (what the player built there)
var place_names: Dictionary = {}      # D468: market slot id -> the name the player gave its stall or store
var residents: Array = []             # customer profile ids who live in the town's homes
var next_move_in: int = 0             # UTC: when the next resident may move in
var farm_land: int = 0                # blocks of the big field bought (each opens 4 more plots)
var paddy_land: int = 0               # blocks of rice paddies bought (D228: each opens two more)
var farm_built: Dictionary = {}       # farm building id -> true (the chicken coop, the cow barn, the feed mill)
## The animals, one by one (D97, Hibi Town's ranch): pen id -> Array of ints, each animal 0 when hungry, else the UTC
## time its product is ready. pen_size: pen id -> its capacity step (0, 1, 2); animals_bought: pen id -> how many bought.
var animals: Dictionary = {}
var daily: Dictionary = {}                 # today's tasks (DailyQuests, D97)
var traps: Dictionary = {}                 # fishing spot -> {water, ready: UTC} (fish traps, D99)
var books_claimed: Dictionary = {}         # "recipes:half" -> true (Books, D98)
var pets: Dictionary = {}                  # the farm cat and dog (D97): id -> {petted: UTC, gift_day, hearts}
var chases: Dictionary = {}                # D512: a woods or mountain animal being chased: spot -> tries so far
var catches: Array = []                    # D512: animals caught, waiting for "keep as a pet" or "sell": find ids
var welcomed: Dictionary = {}             # D526: homes whose newcomers have come: uid -> true
var moved_out: Array = []                 # D526: residents who just moved out (a home put back), for the player to be told; not saved
var wishes: Dictionary = {}               # D517: wishes made at the temple: {day, made}
var wild_traps: Dictionary = {}            # D514: a trap set at the woods' lake or the mountain's cave: spot -> {set, ready}
var pen_size: Dictionary = {}
## D242: what the fish pond raises from now on (MarketRules.POND_FISH), and each fed fish's kind (slot index as
## text -> fish).
var pond_fish: String = "ayu"
var pond_raising: Dictionary = {}
var animals_bought: Dictionary = {}
var chapter: int = 1                  # the story's chapter (StoryChapter.number)
var market_pieces: Array = []         # the market's placed pieces (D75): {uid, id, x, z, turn, bp, paid}
var build_inventory: Dictionary = {}  # piece id -> count: stored or given pieces, placed for free
var land_plots: Array = ["west_town"] # the market's land plots owned (MarketGrid.PLOTS)
var next_uid: int = 1
var town_seeded: bool = false        # the market's old town placed (on its first load: MarketWorld._seed_town)
## Polish-03 #1: the farm's extra plots stand right after the layout's own pieces (before the player's decorations);
## an older save's field keys are moved to those places once (GamePlay._restore_extra_plots).
var extras_first: bool = true
var town_extras: int = 0             # what the town gained later, added once (MarketWorld.TOWN_EXTRAS, D216)
var town_name: String = ""            # the market's and the farm's name (game-flow v3 section 0)
var tutorial_step: int = -1           # the tutorial's step while it runs, -1 when done or skipped
var tutorial_active: bool = false     # (not saved: the old tutorial's quick mode; polish-03 #35: scripts only)
## Polish-03 #35 (the owner: "the chapters are the tutorial; make them go faster: quicker steps early on"): a new
## game's first chapter runs quick (crops, the first jobs and cooking in seconds) until its last goal is claimed.
var quick_start: bool = false
var story_seen: Array = []            # chapters whose opening scene was shown
var atmosphere: int = 0               # the market's atmosphere, as last measured (story goals read it)
var requests: Dictionary = {}         # resident id -> {item, count, coins}: what they asked for
var hearts: Dictionary = {}           # resident id -> friendship hearts (0..10)
var next_request_at: int = 0          # UTC: when a resident may ask for something new
var offers: Dictionary = {}           # customer id -> an order they carry now (not saved: they are walking in town)
var taken: Array = []                 # taken orders: {id, who, items, coins, xp, fox, tier, started, ends} (UTC)
var away_until: Dictionary = {}       # customer id -> UTC: comes less until then (an order of theirs ran out)
var rare_dip_until: int = 0           # UTC: rare visits lower until then (a rare customer's order ran out)
var order_slots: int = OrderRules.SLOTS
var today: Dictionary = {}            # the day's ledger (DayRecord.fresh): income, spending, customers, orders…
var records: Array = []               # closed days, oldest first (the last DayRecord.RECORDS_KEPT)
var saved_at: int = 0                 # UTC of the last save (sales while away are counted from it)
## D997: each finished chapter's reward pack: chapter (as text) -> "waiting" until a card is picked, then "claimed".
var chapter_packs: Dictionary = {}
## D992: when this save was loaded (UTC; not saved). A day that ended before it ended while the game was closed.
var loaded_at: int = 0
var market_open_at: int = 0           # UTC: when the market opened (0: closed). It runs MarketRules.MARKET_SECONDS at most (D102)
var market_days: int = 0              # market days held so far (each closes with its record)
var market_always_open: bool = false  # (not saved: captures and older demos keep the market open, as before D102)

var rules: RefCounted                 # its MarketRules (registered on the Backend)
var items: Dictionary = {}            # id -> ItemData
var recipes: Dictionary = {}          # id -> RecipeData
var town_types: Dictionary = {}       # id -> TownBuildingData
var farm_item_types: Dictionary = {}  # id -> FarmItemData
var tree_types: Dictionary = {}       # id -> TreeData
var staff_types: Dictionary = {}      # id -> StaffData
var _save_in: float = SAVE_EVERY
var saving: bool = true


func _ready() -> void:
	load_data()


func load_data() -> void:
	for file: String in ResourceLoader.list_directory(ITEMS):
		var item := load(ITEMS.path_join(file)) as ItemData
		if item != null:
			items[item.id] = item
	for file: String in ResourceLoader.list_directory(TOWN):
		var t := load(TOWN.path_join(file)) as TownBuildingData
		if t != null:
			town_types[t.id] = t
	for file: String in ResourceLoader.list_directory(RECIPES):
		var r := load(RECIPES.path_join(file)) as RecipeData
		if r != null:
			recipes[r.id] = r
	for file: String in ResourceLoader.list_directory(FARM_ITEMS):
		var f := load(FARM_ITEMS.path_join(file)) as FarmItemData
		if f != null:
			farm_item_types[f.id] = f
	for file: String in ResourceLoader.list_directory(ORCHARD):
		var t := load(ORCHARD.path_join(file)) as TreeData
		if t != null:
			tree_types[t.id] = t
	for file: String in ResourceLoader.list_directory(STAFF):
		var sd := load(STAFF.path_join(file)) as StaffData
		if sd != null:
			staff_types[sd.id] = sd
	for id: Variant in items:  # (polish-02 #45: every item icon shows its name: the names the icons use)
		Icons.item_names[String(id)] = (items[id] as ItemData).display_name
	for id: Variant in farm_item_types:
		Icons.item_names[String(id)] = (farm_item_types[id] as FarmItemData).display_name


func _process(delta: float) -> void:
	if not saving:
		return
	_save_in -= delta
	if _save_in <= 0.0:
		_save_in = SAVE_EVERY
		save_game()


func now() -> int:
	return UtcClock.shared().now()


## XP needed to reach the next level (docs/economy.md: 100 × n^1.5, gentler for the first playable).
## Polish-04 #39 (the owner: "slower levelling: planting crops alone must not reach level 2; about 20–30 minutes for
## level 2; later levels slower"): XP from one level to the next, 500 × level^1.6 (rounded to tens).
## D401 made it 200 × level^1.5; D427 (the owner 12 Dec: "still so slow: put it back to the original, but levels 1, 2
## and 3 ×1.5"): 100 × level^1.5, and ×1.5 from level 1, 2 and 3 to the next. Rounded to tens. See economy.md.
## Polish-05 §12.3 (D1261, the overnight balance): a table, from the balance bot's measured XP a minute at each level
## (tools/playtest/run_bot.sh, three styles) × the minutes the pacing targets give that level, so an efficient player
## reaches level 2 in ~20 min, 3 in ~55 min, 5 in ~3 h, 8 in ~12 h, 9 in ~18 h and 10 in ~25 h (a normal player a
## little later, inside the targets). Was 100 × level^1.5 (×1.5 for 1–3): level 10 in under 3 h of play.
## D1278 (the owner, 21 Dec: "level 3 to 4 takes too long; boring doing the same thing again and again"): no level
## takes much longer than the one before: about 20, 30, 35, 45, 55, 70, 85, 105, 125 minutes for levels 2–10 (the bot),
## then 2½–4½ h for the reward levels; D1279 (the owner: "still too long, reduce it by half"): every level's XP halved.
## (Levels 10–19 rise a little each.) D1337 (the owner: "level 7 to 8 takes too long: reduce it to a third"): 3570 → 1190.
const LEVEL_XP: Array[int] = [0, 210, 420, 890, 1190, 1540, 2140, 1190, 5200, 6810, 7900, 8480, 9280, 10070, 10250, 11440, 11750, 12500, 13250, 14000, 15500]


static func xp_for(at_level: int) -> int:
	if at_level >= 1 and at_level < LEVEL_XP.size():
		return LEVEL_XP[at_level]
	return LEVEL_XP.back()


## D423: the plate over a working helper's head: their name (the player's, or the type's), the Common plate's look.
static func staff_plate(game_state: GameState, who: String, height: float) -> RarityPlate:
	var common := load("res://data/rarity/common.tres") as RarityTier
	# (D475, the owner: "the level on top of the helper": their name and level)
	var level: int = int((game_state.staff.get(who, {}) as Dictionary).get("level", 1))
	var plate: RarityPlate = RarityPlate.make(common, "%s · %s" % [game_state.staff_name(who), GameLanguage.t("Lv%d") % level], height)  # (D1098)
	if plate != null:
		plate.name = "RarityPlate"
		plate.staff = true  # (D714: bigger, outlined: staff, not a customer)
	return plate


## D422: every heart a customer has given: their hearts now, and ten for each time they were filled (a full heart
## starts again at 0 with a gift); their story chapters open by this.
func hearts_total(who: String) -> int:
	# (D1220: full once, full for good: no more counting past ten)
	return 10 if int(lifetime.get("hearts_full_" + who, 0)) > 0 else int(hearts.get(who, 0))


## D406 (the owner 12 Dec: "the player can hire the same helper or staff more than once"): a hired one's key is its
## type's id, or "<id>#<n>" for the second, third... hired of that type. Its type, its name, its character: by the id.
static func staff_base(who: String) -> String:
	return who.get_slice("#", 0)


func staff_type(who: String) -> StaffData:
	return staff_types.get(StringName(staff_base(who))) as StaffData


## The key the next one hired of this type gets: its id if none is hired, else the first free "<id>#<n>".
func next_staff_key(base: String) -> String:
	if not staff.has(base):
		return base
	var n: int = 2
	while staff.has("%s#%d" % [base, n]):
		n += 1
	return "%s#%d" % [base, n]


## Its name as shown: the one the player gave it (D423), else the type's, with its number from the second one on
## ("Hōki 2").
func staff_name(who: String) -> String:
	var own := String((staff.get(who, {}) as Dictionary).get("name", ""))
	if not own.is_empty():
		return own
	var d: StaffData = staff_type(who)
	var base_name: String = tr(d.display_name) if d != null else who
	return base_name if not who.contains("#") else "%s %s" % [base_name, who.get_slice("#", 1)]


## D404 (the owner 12 Dec: "when a helper or seller does the work, it still counts XP for the player"): on while the
## rules run a request made by staff ("by"): the player earns no XP from it (the staff earn their own: _credit).
var xp_off: bool = false


func add_xp(amount: int) -> void:
	if xp_off:
		return
	if amount > 0 and not skills.is_empty():  # (polish-04 #40: the XP skills, decided by the rules' own sum)
		amount = int(round(amount * (1.0 + MarketRules.skill_bonus(self, "xp_bonus"))))
	xp += amount
	while xp >= xp_for(level) and level < LevelTrack.MAX_LEVEL:  # (D820: the cap at 30)
		xp -= xp_for(level)
		level += 1
		lifetime["level_day_%d" % level] = MarketRules.game_day(now()) + 1  # (D1283: the game day each level came, +1)
		levelled_up.emit(level)
		happened.emit(&"level", level)
	while level >= LevelTrack.MAX_LEVEL and xp >= LevelTrack.GIFT_XP:  # (D820: past the cap, XP turns into gifts)
		xp -= LevelTrack.GIFT_XP
		fox += LevelTrack.GIFT_KOKORO
		happened.emit(&"xp_gift", LevelTrack.GIFT_KOKORO)


## Counts something the player did for the goals.
func record(kind: StringName, amount: int = 1) -> void:
	lifetime[String(kind)] = int(lifetime.get(String(kind), 0)) + amount  # (achievements count these: D93)
	happened.emit(kind, amount)


## (All the state's keys are plain Strings: they survive JSON saves unchanged.)
func count(item: StringName) -> int:
	return int(storehouse.get(String(item), 0))


func add_item(item: StringName, n: int) -> void:
	if n > 0 and item == &"iron_ore":  # (polish-05 Chapter 13: "Gather 20 iron ore")
		record(&"got_iron_ore", n)
	var key := String(item)
	if n > 0 and helpers_first.has(key):  # (D1042: a helpers-first good counts what comes in from its marking)
		helpers_first_made[key] = int(helpers_first_made.get(key, 0)) + n
	storehouse[key] = count(item) + n
	if int(storehouse[key]) <= 0:
		storehouse.erase(key)


func building_level(place: StringName, id: StringName, default_level: int) -> int:
	return int(building_levels.get("%s:%s" % [place, id], default_level))


## How full a stall may be at a level: its goods times how many of each (MarketRules.room, D111).
static func store_capacity(at_level: int) -> int:
	var r: Array = MarketRules.SHELF_ROOM[clampi(at_level, 1, MarketRules.SHELF_ROOM.size()) - 1]
	return int(r[0]) * int(r[1])


func stock_total(store: StringName) -> int:
	var total: int = 0
	for n: Variant in (stock.get(String(store), {}) as Dictionary).values():
		total += int(n)
	return total


## What an upgrade to the next level costs: {coins, fox}.
static func upgrade_cost(at_level: int) -> Dictionary:
	# (D250: coins only; polish-01 item 15: dearer to match the bigger shelves: 100·n^1.9, was 60·n^1.8)
	# (D447, the owner 13 Dec: "the upgrade prices ×3")
	return {"coins": int(round(300 * pow(at_level, 1.9) / 10.0)) * 10, "fox": 0}


## What was built on a lot (null: still empty).
func lot_type(slot_id: StringName) -> TownBuildingData:
	return town_types.get(StringName(String(lots.get(String(slot_id), "")))) as TownBuildingData


## A store's family of goods: what its town building sells (the slot's own id for the old stores).
func family_of(store: String) -> String:
	var t: TownBuildingData = lot_type(StringName(store))
	return String(t.sells) if t != null and t.kind == TownBuildingData.Kind.SHOP else store


## How many people the town's homes can house.
## D592 (the owner: "citizens at most 24"): homes beyond that bring no one more.
const MAX_CITIZENS: int = 24


func housing() -> int:
	return mini(housing_built(), MAX_CITIZENS)


## The room every home standing gives, before the town's limit (D592: the builder tells when it is past it).
func housing_built() -> int:
	var total: int = 0
	for slot_id: Variant in lots:
		var t: TownBuildingData = lot_type(StringName(slot_id))
		if t != null and not damaged.has(String(slot_id)):  # (D1139: a smashed home houses no one until repaired)
			total += t.residents_at(building_level(&"market", StringName(slot_id), 1))
	return total


func count_built(type_id: StringName) -> int:
	var n: int = 0
	for v: Variant in lots.values():
		if StringName(v) == type_id:
			n += 1
	return n


## A goal's progress: counted from what was done, or read from the game (level, residents, atmosphere).
## Polish-03 #24: skill points not spent yet. D1132 (the owner: "each level gives 2 skill points; a grand (pink) reward
## pack one more"): two a Town level from level 2, plus the grand packs' (bonus_skill_points). D1182 (the owner: "for
## each level up the player gets 3 skill points instead of 2", then "5 instead of 2"; D1193, "reduce it to 3"): three.
const SKILL_POINTS_A_LEVEL: int = 3
func skill_points() -> int:
	return maxi(0, (level - 1) * SKILL_POINTS_A_LEVEL + bonus_skill_points - skills.size())


## Polish-03 #35: quick timers (the old tutorial's, now the first chapter's).
func quick() -> bool:
	return tutorial_active or (quick_start and chapter <= 1)


## D903 (the owner: "tasks like hiring a helper for a specific role, in the chapters and the challenges"): how many staff
## are on that job now (their job, or the job a tool spirit always does).
func staff_on_job(job: String) -> int:
	var n: int = 0
	for k: Variant in staff:
		var d: StaffData = staff_type(String(k))
		if String((staff[k] as Dictionary).get("job", "")) == job or (d != null and d.fixed_job == job):
			n += 1
	return n


func goal_have(g: GoalData) -> int:
	if g.state and String(g.kind).begins_with("island_places:"):  # (D926: those places of the island restored)
		var n: int = 0
		for pid: String in String(g.kind).trim_prefix("island_places:").split(","):
			if IslandRules.restored(self, pid):
				n += 1
		return n
	if g.state and String(g.kind).begins_with("job_"):  # (D903: a helper on that job)
		return staff_on_job(String(g.kind).trim_prefix("job_"))
	if g.state:
		match String(g.kind):
			"level":
				return level
			"residents":
				return residents.size()
			"atmosphere":
				return atmosphere
			"stall_level":  # (D583: the vegetable stall's level, the highest of them)
				return top_level_of(&"vegetable_store", &"vegetable_stall")
			# D606 (the owner: "more chapters: animal pens, plots, day and night farm helpers, a restaurant, more land, a
			# bridge, a fisherman"): what the town has now
			"pens":
				return farm_built.keys().filter(func(k: Variant) -> bool: return MarketRules.ANIMALS.has(MarketRules.base_of(String(k)))).size()
			"farm_plots":  # (D610, the owner: "however I buy it, it counts": a locked plot or paddy clicked and bought,
				# or a plot or paddy bought in Build and set down; not ponds)
				return field_bought.size() + paddy_bought.size() \
					+ extra_plots.filter(func(e: Variant) -> bool: return String((e as Dictionary).get("kind", "plot")) != "pond").size()
			"helpers_day", "helpers_night":
				var night: bool = g.kind == &"helpers_night"
				return staff.keys().filter(func(k: Variant) -> bool:
					var d: StaffData = staff_type(String(k))
					return d != null and d.role == StaffData.Role.HELPER and (d.shift == "night") == night).size()
			"beauty_market":  # (polish-05 §11, D1306: the beauty scores, as they stand)
				return Beauty.market(self)
			"beauty_farm":
				return Beauty.farm(self)
			"beauty_house":
				return Beauty.house(self)
			"sellers":  # (D1296: sellers hired, by day or night)
				return staff.keys().filter(func(k: Variant) -> bool:
					var d: StaffData = staff_type(String(k))
					return d != null and d.role == StaffData.Role.SELLER).size()
			"fishers":  # (D610: on the Fishing job, or a tool spirit whose own job is fishing)
				return staff.keys().filter(func(k: Variant) -> bool:
					var d: StaffData = staff_type(String(k))
					return String((staff[k] as Dictionary).get("job", "")) == "fishing" or (d != null and d.fixed_job == "fishing")).size() \
					+ tetsu.size()  # (D656: Old Tetsu hired at the market's water counts too)
			"waters":
				return waters_open.size()
			"market_land":
				return land_plots.size()
			"island_ship":  # (D835: the island's ship chartered)
				return 1 if IslandRules.ship(self) else 0
			# polish-05 (D1245): the level 8–10 chapters' state goals
			"sea_water":
				return water_plots.filter(func(w: Variant) -> bool: return String(w).begins_with("sea")).size()
			"sea_fishers":
				return tetsu.keys().filter(func(k: Variant) -> bool:
					return String(k).begins_with("sea") and TownServices.tetsu_hired(self, tetsu[k])).size()
			"port":
				return 1 if SeaTrade.port_ready(self) else 0
			"mothership":
				return 1 if Voyages.mothership(self) else 0
			"crew_ready":  # (D1375: the captain and the sailors aboard)
				return 1 if Voyages.ready(self) else 0
			"island_projects":
				return IslandRules.started(self)
			"island_restore":  # (D835: the island's places restored, all told)
				return (island.get("restored", []) as Array).size()
			"market_water":  # (D801: water parts bought at the market, for a bridge to stand on)
				return water_plots.filter(func(w: Variant) -> bool: return not String(w).begins_with("farm_")).size()
			"bridges", "restaurants":
				# (D616, the owner: "they must build it themselves; the town's own don't count": what the player placed,
				# from their placements' record: the town's starting bridges are set down without one)
				var want_bridge: bool = g.kind == &"bridges"
				var n: int = 0
				for d: BuildPieceData in MarketGrid.all_pieces():
					if (d.bridge if want_bridge else d.category == BuildPieceData.Category.RESTAURANT):
						n += int(lifetime.get("place_" + String(d.id), 0))
				return n
	var have: int = int(goal_progress.get(String(g.id), 0))
	if g.chapter >= 13:  # (polish-05, polish-02 #9: a step already done counts at once: the whole game's count)
		have = maxi(have, int(lifetime.get(String(g.kind), 0)))
	# the owner (11 Dec): a home built, or residents who moved in, before the goal came up count too ("Build your
	# first X", "Welcome your first 2 residents"): everything ever done of that kind
	if String(g.kind).begins_with("build_") or g.kind == &"resident" or g.kind == &"talk":  # (D1293: talks before count)
		have = maxi(have, int(lifetime.get(String(g.kind), 0)))
	if String(g.kind).begins_with("build_"):
		# D1294 (the owner: "a Build task should count only once the player places it and keeps it; placed and taken
		# back with ✕ it still counted"): a build task counts what stands now, kept (paid, not a cart's blueprint), and
		# nothing taken back, sold or stored (polish-02 #9: however it got there)
		have = built_now(String(g.kind).trim_prefix("build_"))
	if g.kind == &"resident":
		have = maxi(have, residents.size())
	return have


## Polish-02 #9: how many of a kind stand now: a farm building (chicken_coop, cow_barn…), a town building type
## (sweets_store…), or a family of them (shop, home, attraction).
## D583: the highest level of a kind of shop in the market (by its town type or its piece id); 0 if none stands.
func top_level_of(town_type: StringName, piece_id: StringName) -> int:
	var slots: Array[String] = []
	for slot: Variant in lots:
		if String(lots[slot]) == String(town_type):
			slots.append(String(slot))
	for p: Variant in market_pieces:
		if String((p as Dictionary).get("id", "")) == String(piece_id) and not bool((p as Dictionary).get("bp", false)):
			slots.append(String((p as Dictionary).get("uid", "")))
	var top: int = 0
	for slot: String in slots:
		top = maxi(top, int(building_levels.get("market:" + slot, 1)))
	return top


func built_now(what: String) -> int:
	if farm_built.keys().any(func(k: Variant) -> bool: return MarketRules.base_of(String(k)) == what):  # (D1294: any copy)
		return 1
	var n: int = 0
	var types: Array = []
	for v: Variant in lots.values():
		types.append(String(v))
	for p: Variant in market_pieces:
		if bool((p as Dictionary).get("bp", false)):
			continue
		var d: BuildPieceData = MarketGrid.piece_data(StringName(String((p as Dictionary).get("id", ""))))
		if d != null and what == "attraction" and MarketRules.ATTRACTION_PIECES.has(String(d.id)) \
				and not (d.town != &"" and town_types.has(d.town) and (town_types[d.town] as TownBuildingData).kind == TownBuildingData.Kind.ATTRACTION):
			n += 1  # (D520: a shrine, the inn, a koi pond… standing now)
		if d != null and d.town != &"":
			types.append(String(d.town))
	for t: String in types:
		if t == what:
			n += 1
			continue
		var td: TownBuildingData = town_types.get(StringName(t)) as TownBuildingData
		if td != null and ["shop", "home", "attraction"][td.kind] == what:
			n += 1
	return n


func place_edits(place: StringName) -> Dictionary:
	if not edits.has(place):
		edits[place] = {"pieces": {}, "added": [], "buildings": {}, "stalls": []}
	return edits[place]


## Today's ledger (DayRecord): money in and out and what happened, written by accepted requests.
func earn(kind: String, coins: int, fox: int = 0) -> void:
	DayRecord.earn(_today(), kind, coins, fox)


func spend(kind: String, coins: int, fox: int = 0) -> void:
	DayRecord.spend(_today(), kind, coins, fox)


func tally(key: String, n: int = 1) -> void:
	DayRecord.count(_today(), key, n)


func tally_in(key: String, sub: String, n: int = 1) -> void:
	DayRecord.count_in(_today(), key, sub, n)


func _today() -> Dictionary:
	if today.is_empty():
		today = DayRecord.fresh(market_days)
	return today


## The day closes: today's ledger goes to the records (the atmosphere measured now); a fresh one for `next_day`.
func close_day(next_day: int = -1) -> Dictionary:
	var done: Dictionary = _today()
	market_days += 1
	if next_day < 0:
		next_day = market_days
	done["atmosphere"] = atmosphere
	records.append(done)
	if records.size() > DayRecord.RECORDS_KEPT:
		records = records.slice(records.size() - DayRecord.RECORDS_KEPT)
	today = DayRecord.fresh(next_day)
	sold_today = 0
	earned_today = 0
	fox_today = 0
	return done


## The storehouse's room (D89; 1000 to start, the owner 8 Dec: "100 is too small, can not do anything"): it grows with
## each upgrade.
static func storehouse_capacity(at_level: int) -> int:
	return 1000 + 250 * (at_level - 1)


## The storehouse's room now: its level's, plus what a rice-bale helper packs in (D90).
func storehouse_room() -> int:
	return storehouse_capacity(storehouse_level) + staff_bonus("storehouse")


## What the tsukumogami doing one job add: atmosphere (6 a level each), storehouse room (100 a level each).
func staff_bonus(job: String) -> int:
	var n: int = 0
	for who: Variant in staff:
		var s: Dictionary = staff[who]
		if String(s.job) == job:
			n += (6 if job == "atmosphere" else 100) * int(s.level)
	return n


## Who sells at a store (its uid).
## The sellers at a place working now (D527: on their shift: the day's by day, the spirits by night); `all`: every
## one put there, whatever the hour.
func sellers_at(store: String, all: bool = false) -> Array[String]:
	var out: Array[String] = []
	for who: Variant in staff:
		if String(staff[who].job) == "store:" + store and (all or on_shift(String(who))):
			out.append(String(who))
	return out


## D527: day staff work 5:00–19:00 (the game's clock), the night spirits 19:00–5:00, the tsukumogami always.
const DAY_FROM: float = 5.0
const DAY_TO: float = 19.0


static func is_day_hour(h: float) -> bool:
	return h >= DAY_FROM and h < DAY_TO


## Tests switch the shifts off (every staff member at work whatever the hour), so they never hang on the clock.
static var shifts_on: bool = true


func on_shift(who: String) -> bool:
	var d: StaffData = staff_type(who)
	if d == null or d.shift == "all" or not shifts_on:
		return true
	return is_day_hour(GameClock.hour()) == (d.shift != "night")


func wages() -> int:
	var n: int = 0
	for who: Variant in staff:
		var d: StaffData = staff_type(String(who))
		if d != null:
			n += d.wage
	return n


func storehouse_used() -> int:
	var n: int = 0
	for id: Variant in storehouse:
		n += int(storehouse[id])
	return n


func notify() -> void:
	changed.emit()


# --- saving -------------------------------------------------------------------------------------------------------

## D247 onward (the overnight list): newer state, saved by name, each with its default for older saves.
## The plots each old land block opened (before polish-01 item 19), to read old saves.
const OLD_LAND_BLOCKS: Array[int] = [6, 6, 5, 10, 10]
const EXTRA_DEFAULTS: Dictionary = {
	"prefs": {},            # player preferences kept with the game (notification settings…)
	"rare_seeds": {},       # rare seed or sapling id -> count (D254)
	"lost_items": [],       # [{id, owner, item, x, z, place, at}] belongings dropped on the map (D258)
	"story_chapters": {},   # cast id -> chapters read (D256)
	"rented": {},           # land office plot id -> {since, rent} (D257)
	"ships": {},            # ship id -> {state, until} (D259)
	"house_rooms": {},      # farmhouse room id -> [{piece, x, z, r}] (D260)
	"farm_areas": [],       # farm land areas bought (D260)
	"ponds": [],            # extra ponds placed on the farm [{x, z, r}] (D260)
	"extra_plots": [],      # field plots bought past the fenced 25, placed freely [{x, z, r}] (D252)
	"rotations": {},        # placed piece key -> its turn in degrees (D252)
	"achieved_at": {},      # achievement id -> UTC (D261)
	"fishermen": {},        # fisherman id -> {fish, count, until} today's catch for sale (D258)
	"herbal": {},           # the pharmacy's herbal request {item, count, until} (D258)
	"guides_seen": [],      # first-time guides already shown (D267)
	"stall_seats": {},      # store -> seats bought beside it (polish-01 item 13, D284)
	"land_v2": true,        # farm_land counts single plots (polish-01 item 19, D288)
	"fishers_hired": {},    # plot -> when its fisherman was hired (polish-02 #33)
	"tetsu": {},            # market water part -> Old Tetsu hired there (D656)
	"seller_fixed": {},     # store -> true: its seller keeps the list as set (D668)
	"thief": {},            # the thief now: kind, store, stolen, until, clicks (D1117)
	"thief_day": {},        # today's planned thieves: day, times, kinds, used (D1117)
	"thief_bags": [],       # caught thieves' bags, to open or claim at a guard post (D1124)
	"giant": {},            # the giant spirit visiting now (D1126)
	"giant_night": {},      # tonight's giant: day, giant, from, to, strength, came (D1126)
	"frozen": {},           # stalls frozen by Yuki-nyūdō: store -> until (D1128)
	"damaged": {},          # buildings a giant smashed, until repaired (D1139)
	"shrine_levels": {},    # shrines' and the temple's guardian levels (D1163)
	"shop_paused": {},      # store -> true: paused by the player, no selling or restocking (D1108)
	"day_orders": {},       # the orders of the day after the story (D671)
	"day_log": [],          # the past days' challenges (D688)
	"wilds": {},            # the forest's and mountain's day: forage, digs, a chest, a kodama (D695)
	"deed_order": {},       # a land deed being drawn up at the town hall (D712)
	"fishers_refunded": false,  # (D656)
	"boat_bought": {},      # what was bought from the fishing boats this time (polish-02 #36)
	"boat_requests": {},    # what the boats are asked to bring next (D766)
	"boat_exported": {},    # what was sold to the boats this time (D766)
	"shop_ask": {},         # a customer at the Import shop asking for a good (D766)
	"shop_ask_next": 0,     # when the next may come (D766)
	"mountain": {},         # the mountain's clearing: open areas, swings, cleared objects, chests (D772)
	"achievements_claimed": [],  # achievements whose reward was claimed (D793)
	"news_seen": -1,        # the market day whose town news was last opened (D802)
	"helpers_first": [],    # goods the helpers do first: plant, feed, make, pick (D817)
	"helpers_first_limit": {},  # a marked good's "until": how many made since marked ends it (D1003, D1042)
	"helpers_first_made": {},   # a marked good: how many gained since it was marked (D1042)
	"first_limit_v2": false,  # D1080: goods marked first with no Until given the default (once)
	"gather_renewed": false,  # D1067: gatherers whose old one-day contract had run out put back on the job (once)
	"closed_total": 0,      # seconds the game has spent closed, summed: the game's clock stands still then (D1053)
	"saved_real": 0,        # the real UTC of the last save (how long it was closed is measured from it) (D1053)
	"chapter_gifts": [],    # chapters whose starting gift was given (D1022)
	"level_rewards": [],    # reward levels 13–20 claimed (D820)
	"island": {},           # the Lighthouse Island's restoration (D823)
	"sea": {},              # polish-05: port, trade, imports, liner, tickets, mothership, voyages, crew
	"mood": {},             # polish-05 §6: the market mood
	"milestones": {},       # polish-05 §14: milestone stages claimed
	"donations": {},        # the temples' donation boxes (D830)
	"gather_wait": {},      # forest spot -> its grow-back seconds (polish-02 #31)
	"order_season": "",     # the season the open orders were made for (polish-02 #40, D305)
	"goals_seen": [],       # goals already shown once (polish-02 #9: met when first shown → claimed at once)
	"field_bought": [],     # field plot ordinals bought (polish-02 #14, D306)
	"paddy_bought": [],     # paddy ordinals bought (polish-02 #14, D306)
	"land_v3": true,        # plots and paddies kept by which (polish-02 #14)
}


func to_dict() -> Dictionary:
	saved_real = UtcClock.real_now()  # (D1053)
	var d: Dictionary = _base_dict()
	for k: String in EXTRA_DEFAULTS:
		d[k] = get(k)
	return d


func _base_dict() -> Dictionary:
	return {"coins": coins, "fox": fox, "xp": xp, "level": level, "storehouse": storehouse, "fields": fields,
		"crafting": crafting, "queues": queues, "seeds": seeds, "farm_items": farm_items, "tool_wear": tool_wear, "skills": skills, "bonus_skill_points": bonus_skill_points, "tool_save_carry": tool_save_carry, "orchard": orchard, "saplings": saplings, "gathered": gathered,
		"storehouse_level": storehouse_level, "staff": staff, "field_last": field_last, "last_visit": last_visit, "gifts_at": gifts_at, "waters_open": waters_open, "water_plots": water_plots, "water_parts_given": water_parts_given, "time_shift": time_shift, "fished": fished, "blessing_until": blessing_until, "firefly_until": firefly_until,
		"achievements": achievements, "lifetime": lifetime, "fair_prizes": fair_prizes, "stock": stock, "building_levels": building_levels, "decor_owned": decor_owned,
		"edits": edits, "goal_progress": goal_progress, "goals_done": goals_done, "met": met, "orders": orders,
		"next_order_at": next_order_at, "prices": prices, "on_sale": on_sale, "setups": setups, "factory_steps": factory_steps, "untilled": untilled, "soil_v2": soil_v2, "tilled": tilled, "lost_returned": lost_returned, "last_setups": last_setups, "saved_at": now(), "lots": lots, "place_names": place_names, "residents": residents,
		"next_move_in": next_move_in, "farm_land": farm_land, "paddy_land": paddy_land, "farm_built": farm_built,
		"animals": animals, "pen_size": pen_size, "pond_fish": pond_fish, "pond_raising": pond_raising, "animals_bought": animals_bought, "daily": daily, "pets": pets, "chases": chases, "catches": catches, "wild_traps": wild_traps, "wishes": wishes, "welcomed": welcomed, "books_claimed": books_claimed, "traps": traps,
		"chapter": chapter, "chapter_packs": chapter_packs, "story_seen": story_seen, "market_pieces": market_pieces, "build_inventory": build_inventory,
		"land_plots": land_plots, "next_uid": next_uid, "town_name": town_name, "tutorial_step": tutorial_step, "quick_start": quick_start, "town_seeded": town_seeded, "extras_first": extras_first, "town_extras": town_extras, "requests": requests, "hearts": hearts,
		"next_request_at": next_request_at, "taken": taken, "away_until": away_until, "rare_dip_until": rare_dip_until,
		"order_slots": order_slots, "today": today, "records": records,
		"market_open_at": market_open_at, "market_days": market_days}


func from_dict(d: Dictionary) -> void:
	for k: String in EXTRA_DEFAULTS:
		var dv: Variant = EXTRA_DEFAULTS[k]
		set(k, d[k] if d.has(k) else (dv.duplicate(true) if dv is Array or dv is Dictionary else dv))
	# D1053 (the owner: "the game must stop completely every time the player closes or quits: every cooldown"): the
	# time since the last save (it was closed) is added to the closed total, and the game's clock leaves it out: every
	# timer, cooldown, order, crop, staff contract and the time of day go on from where they were. A save from before
	# this measures from its saved_at (the real time then).
	var last_real: int = saved_real if saved_real > 0 else int(d.get("saved_at", 0)) + closed_total
	var real: int = UtcClock.real_now()
	if last_real > 1_500_000_000 and real > last_real:  # (a real time: tests' fixed clocks count small numbers)
		closed_total += real - last_real
	saved_real = real
	apply_closed_time()
	coins = int(d.get("coins", coins))
	fox = int(d.get("fox", fox))
	xp = int(d.get("xp", xp))
	level = int(d.get("level", level))
	storehouse = _ints(d.get("storehouse", {}))
	fields = d.get("fields", {})
	crafting = d.get("crafting", {})
	queues = d.get("queues", {})
	for pen: String in ["chicken_coop", "cow_barn"]:  # (the animals were workshops before D97: their old jobs go)
		crafting.erase(pen)
		queues.erase(pen)
	seeds = _ints(d.get("seeds", STARTER_SEEDS))  # (a save from before the farm store: a starter pack)
	farm_items = _ints(d.get("farm_items", {}))
	tool_wear = _ints(d.get("tool_wear", {}))
	skills = Array(d.get("skills", []))
	bonus_skill_points = int(d.get("bonus_skill_points", 0))
	tool_save_carry = float(d.get("tool_save_carry", 0.0))
	orchard = d.get("orchard", {})
	saplings = _ints(d.get("saplings", {}))
	gathered = _ints(d.get("gathered", {}))
	storehouse_level = int(d.get("storehouse_level", 1))
	staff = d.get("staff", {})
	field_last = d.get("field_last", {})
	last_visit = _ints(d.get("last_visit", {}))
	gifts_at = _ints(d.get("gifts_at", {}))
	waters_open = d.get("waters_open", [])
	water_plots = d.get("water_plots", [])
	water_parts_given = bool(d.get("water_parts_given", false))
	time_shift = int(d.get("time_shift", 0))
	apply_time_shift()
	blessing_until = int(d.get("blessing_until", 0))
	firefly_until = int(d.get("firefly_until", 0))
	achievements = d.get("achievements", [])
	lifetime = _ints(d.get("lifetime", {}))
	fair_prizes = d.get("fair_prizes", [])
	fished = _ints(d.get("fished", {}))
	stock = {}
	for store: String in (d.get("stock", {}) as Dictionary):
		stock[store] = _ints(d.stock[store])
	building_levels = _ints(d.get("building_levels", {}))
	decor_owned = _ints(d.get("decor_owned", {}))
	edits = d.get("edits", {})
	goal_progress = _ints(d.get("goal_progress", {}))
	goals_done = d.get("goals_done", [])
	met = _ints(d.get("met", {}))
	orders = d.get("orders", [])
	next_order_at = int(d.get("next_order_at", 0))
	prices = _ints(d.get("prices", {}))
	on_sale = _ints(d.get("on_sale", {}))
	setups = d.get("setups", {})
	factory_steps = _ints(d.get("factory_steps", {}))
	untilled = d.get("untilled", {})
	soil_v2 = bool(d.get("soil_v2", false))  # (an older save: its plots as they were)
	tilled = d.get("tilled", {})
	lost_returned = d.get("lost_returned", [])
	if not d.has("factory_steps"):  # (before D123: a factory's look level 1-3 becomes its upgrade step 1, 3, 6)
		for ws: String in MarketRules.FACTORY_PRICE:
			var lv: int = int(building_levels.get("farm:" + ws, 1))
			if lv > 1:
				factory_steps[ws] = [1, 1, 3, 6][clampi(lv, 1, 3)]
	last_setups = d.get("last_setups", {})
	for k: Variant in prices.keys():  # (prices were set per store before D102: those go)
		if not items.is_empty() and not items.has(StringName(k)):
			prices.erase(k)
	saved_at = int(d.get("saved_at", 0))
	chapter_packs = d.get("chapter_packs", {})
	loaded_at = now()
	# D992 (the owner: "closing the game, everything stops: why does the staff's time still run, and they leave?"): a
	# gatherer's contract still running when the game was closed keeps the time it had left (the time away added)
	if saved_at > 0 and loaded_at > saved_at:
		for who: Variant in staff:
			var s: Dictionary = staff[who]
			if s.has("gather_until") and int(s.gather_until) > saved_at:
				s["gather_until"] = int(s.gather_until) + (loaded_at - saved_at)
	lots = d.get("lots", lots)
	place_names = d.get("place_names", {})
	residents = d.get("residents", residents)
	next_move_in = int(d.get("next_move_in", 0))
	farm_land = int(d.get("farm_land", 0))
	if not d.has("land_v2") and d.has("farm_land"):  # (polish-01 item 19: blocks of plots became single plots)
		var old_open: int = 13
		for b: int in mini(int(d.farm_land), OLD_LAND_BLOCKS.size()):
			old_open += int(OLD_LAND_BLOCKS[b])
		farm_land = clampi(old_open - 12, 0, 13)
	paddy_land = int(d.get("paddy_land", 0))
	if not d.has("land_v3"):  # (polish-02 #14: the counts become which plots and paddies, the same ones open as before)
		field_bought = []
		for k: int in clampi(farm_land, 0, 13):
			field_bought.append(12 + k)
		var singles: int = clampi(paddy_land * 2, 0, 8)  # (the paddies were bought two at a time)
		paddy_bought = []
		for k: int in singles:
			paddy_bought.append(4 + k)
		paddy_land = singles
	field_bought = field_bought.map(func(v: Variant) -> int: return int(v))  # (a save's numbers come back as floats)
	paddy_bought = paddy_bought.map(func(v: Variant) -> int: return int(v))
	farm_built = d.get("farm_built", {})
	animals = {}
	for pen: Variant in d.get("animals", {}):
		var list: Array = []
		for v: Variant in (d.animals[pen] as Array):
			list.append(int(v))
		animals[String(pen)] = list
	pen_size = _ints(d.get("pen_size", {}))
	pond_fish = String(d.get("pond_fish", "ayu"))
	if not MarketRules.POND_FISH.has(pond_fish):  # (polish-02 #35: a sea fish set before: the pond is fresh water)
		pond_fish = "ayu"
	pond_raising = (d.get("pond_raising", {}) as Dictionary).duplicate()
	daily = d.get("daily", {})
	pets = d.get("pets", {})
	chases = d.get("chases", {})
	catches = d.get("catches", [])
	wild_traps = d.get("wild_traps", {})
	wishes = d.get("wishes", {})
	welcomed = d.get("welcomed", {})
	books_claimed = d.get("books_claimed", {})
	traps = d.get("traps", {})
	animals_bought = _ints(d.get("animals_bought", {}))
	chapter = int(d.get("chapter", 1))
	story_seen = []  # (D557: whole numbers again: JSON gives 1.0, and story_seen.has(1) missed it, so a scene came back)
	for c: Variant in d.get("story_seen", []):
		story_seen.append(int(c))
	# D1063 (the owner: "the mountain permit granted, but I still can't do anything on the mountain"): the same with the
	# mountain's open areas ([4.0].has(4) is false: no area counted as open after a load), the chapters' gifts and the
	# level rewards (they could have been given again)
	chapter_gifts = chapter_gifts.map(func(v: Variant) -> int: return int(v))
	level_rewards = level_rewards.map(func(v: Variant) -> int: return int(v))
	if mountain.has("open"):
		mountain["open"] = (mountain.open as Array).map(func(v: Variant) -> int: return int(v))
	# D1067 (the owner: "the gathering contract renews itself like the other helpers'"): a gatherer the old one-day
	# contract had taken off the job (no job, the contract on record) is back on it, once
	if not first_limit_v2:  # (D1080: "Until 0" means off the list now: one marked with none waits for 5 made)
		first_limit_v2 = true
		for id: Variant in helpers_first:
			if int(helpers_first_limit.get(String(id), 0)) <= 0:
				helpers_first_limit[String(id)] = PriorityRules.FIRST_LIMIT_DEFAULT
	if not gather_renewed:
		gather_renewed = true
		for who: Variant in staff:
			var st: Dictionary = staff[who]
			if String(st.get("job", "")) == "" and st.has("gather_until"):
				st["job"] = "gather"
	market_pieces = d.get("market_pieces", market_pieces)
	market_pieces = market_pieces.filter(func(mp: Variant) -> bool:  # (polish-01: the market's obstacles are gone)
		return not (mp is Dictionary and String((mp as Dictionary).get("id", "")).begins_with("obstacle_")))
	build_inventory = _ints(d.get("build_inventory", build_inventory))
	land_plots = d.get("land_plots", land_plots)
	next_uid = int(d.get("next_uid", next_uid))
	town_name = String(d.get("town_name", town_name))
	town_seeded = bool(d.get("town_seeded", true))
	extras_first = bool(d.get("extras_first", false))
	town_extras = int(d.get("town_extras", 0))
	tutorial_step = int(d.get("tutorial_step", -1))
	quick_start = bool(d.get("quick_start", false))
	requests = d.get("requests", {})
	hearts = _ints(d.get("hearts", {}))
	next_request_at = int(d.get("next_request_at", 0))
	taken = d.get("taken", [])
	away_until = _ints(d.get("away_until", {}))
	rare_dip_until = int(d.get("rare_dip_until", 0))
	order_slots = int(d.get("order_slots", OrderRules.SLOTS))
	today = d.get("today", {})
	records = d.get("records", [])
	market_open_at = int(d.get("market_open_at", 0))
	if d.has("market_days"):
		market_days = int(d.market_days)
	else:  # (a save from before market days, D102: its days are counted again from its records)
		market_days = records.size()
		if not today.is_empty():
			today["day"] = market_days
	# D1220 (the owner: "once full, their hearts stay full, not reset like before"): a customer whose hearts filled
	# before (and went back to 0 then, D422) is full again, for good
	for k: Variant in lifetime.keys():
		if String(k).begins_with("hearts_full_") and int(lifetime[k]) > 0:
			hearts[String(k).trim_prefix("hearts_full_")] = 10


static func _ints(d: Variant) -> Dictionary:
	var out: Dictionary = {}
	if d is Dictionary:
		for k: Variant in d:
			out[str(k)] = int(d[k])
	return out


## D1216: a save within SAVE_SOON seconds (a player's action: never lost to a quit before the 20 s autosave); at most
## one save a SAVE_SOON however many actions.
const SAVE_SOON: float = 1.0


func save_soon() -> void:
	_save_in = minf(_save_in, SAVE_SOON)


func save_game() -> void:
	if not saving:  # (D1135: a dry-run copy, a test, a probe: never written over the player's save)
		return
	SaveSystem.save_slot(SaveSystem.MAIN_SLOT, to_dict())


func load_game() -> bool:
	var d: Dictionary = SaveSystem.load_slot(SaveSystem.MAIN_SLOT)
	if d.is_empty():
		return false
	from_dict(d)
	return true


## Polish-04 #17: is this plot bare soil (to till before planting)?
func is_untilled(key: String) -> bool:
	return not tilled.has(key) if soil_v2 else untilled.has(key)


## Polish-04 #17: a plot tilled (true) or bare again after a harvest (false).
func set_tilled(key: String, on: bool) -> void:
	if soil_v2:
		if on:
			tilled[key] = true
		else:
			tilled.erase(key)
	elif on:
		untilled.erase(key)
	else:
		untilled[key] = true


## D1053: the game's clocks (UtcClock for every timer, GameClock for the time of day) leave out the time it was closed.
func apply_closed_time() -> void:
	UtcClock.closed_seconds = closed_total
	var clock: Node = Engine.get_main_loop().root.get_node_or_null("GameClock") if Engine.get_main_loop() is SceneTree else null
	if clock != null:
		clock.set(&"closed_seconds", float(closed_total))


## D627: the clock and the market's days follow the player's moved time.
func apply_time_shift() -> void:
	MarketRules.time_shift = time_shift
	var clock: Node = Engine.get_main_loop().root.get_node_or_null("GameClock") if Engine.get_main_loop() is SceneTree else null
	if clock != null:
		clock.set(&"player_offset_minutes", float(time_shift))
