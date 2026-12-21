extends "res://tests/test_case.gd"
## Polish-03 #36 (the owner: "task order inside chapters must make sense: 'Put 5 goods in a stall' comes before 'Sell 5
## goods to customers'. Add a check that no step needs something only a later step unlocks"): every chapter's goals,
## in the order they come, each only needing what a new game starts with or what an earlier goal has done; and what a
## goal asks to build opens by the level the town can have reached at that point.

## A goal kind -> the kinds of which one must come before it ("start": a new game has it).
const NEEDS: Dictionary = {
	"till": ["start"], "plant_rice": ["start"], "plant": ["start"], "harvest": ["plant"], "make_mochi": ["start"], "make_green_tea": ["harvest"],
	"build_vegetable_store": ["start"], "build_sweets_store": ["start"], "build_tea_store": ["start"], "build_tofu_shop": ["start"],
	"stock": ["build_vegetable_store", "build_sweets_store", "build_tea_store", "build_shop"],
	"sell": ["stock"], "sell_night": ["sell"], "build_home": ["start"], "resident": ["build_home"],
	"residents": ["resident", "build_home"], "place_decor": ["start"], "talk": ["start"], "beauty_market": ["start"], "beauty_farm": ["start"], "beauty_house": ["start"], "place_lantern": ["start"],
	"atmosphere": ["place_decor", "place_lantern"], "order": ["sell"], "build_chicken_coop": ["start"],
	"level": ["start"], "build_attraction": ["start"], "upgrade": ["start"], "stall_level": ["start"],
	"plant_tree": ["start"], "pens": ["start"], "farm_plots": ["start"], "helpers_day": ["start"], "sellers": ["start"], "helpers_night": ["start"], "job_fields": ["start"], "job_animals": ["pens"], "job_factories": ["start"],  # (D606; D903)
	"plant_tea_leaves": ["start"], "grow_tea_leaves": ["plant_tea_leaves"],  # (D624)
	"rush_field": ["plant", "plant_tea_leaves"], "rush_make": ["make_mochi", "make_green_tea"],  # (D625)
	"fishers": ["start"], "waters": ["start"], "fish": ["waters"], "bridges": ["start"], "restaurants": ["start"], "market_land": ["start"],
	"market_water": ["start"],  # (D801)
	# (D810: a tree or a farm building by name; feeding needs a pen; gathering in the forest)
	"plant_sakura_tree": ["start"], "plant_persimmon": ["start"], "plant_yuzu_tree": ["start"], "plant_mikan": ["start"],
	"plant_chestnut_tree": ["start"], "plant_peach_tree": ["start"], "plant_bamboo_grove": ["start"], "plant_banana_plant": ["start"],
	"build_craft_table": ["start"], "made_at_craft_table": ["start"], "build_duck_house": ["start"], "build_feed_mill": ["start"], "build_cow_barn": ["start"], "build_rabbit_hutch": ["start"],
	"build_goat_shed": ["start"], "build_sheep_fold": ["start"],
	"feed": ["build_chicken_coop", "build_duck_house", "pens"], "gather": ["start"],
	"island_ship": ["start"], "island_restore": ["island_ship", "island_projects"], "prayer": ["start"],  # (D835)
	"island_visit": ["island_ship", "mothership"], "gather_island": ["island_ship"], "island_trade": ["island_ship"], "island_collect": ["island_restore"],  # (D915)
	# polish-05 (D1245): the mountain path, the open sea, Grandmother's lantern
	"mountain_visit": ["start"], "clear_mountain": ["mountain_visit"], "got_iron_ore": ["clear_mountain"],
	"mountain_animal": ["mountain_visit"], "make_rope": ["start"], "rumour": ["mountain_visit"],
	"sea_water": ["start"], "sea_fishers": ["sea_water"], "port": ["sea_water"], "export_line": ["port"],
	"boat_buy": ["port"],
	"letter": ["start"], "mothership": ["port"], "crew_ready": ["mothership"], "meet_keeper": ["island_visit"],
	"island_projects": ["meet_keeper", "island_visit"],
	# D1378: Hoshimi-jima's town: the workshop with the tourists, then the shops and wishes, the festival last
	"island_craft": ["island_restore"], "island_till": ["island_craft"], "island_wish": ["island_craft"],
	"island_festival": ["island_restore"],
}


func _goals() -> Array[GoalData]:
	var out: Array[GoalData] = []
	for f: String in ResourceLoader.list_directory("res://data/goals"):
		var g := load("res://data/goals".path_join(f.trim_suffix(".remap"))) as GoalData if f.contains(".tres") else null
		if g != null:
			out.append(g)
	out.sort_custom(func(a: GoalData, b: GoalData) -> bool: return a.order < b.order)
	return out


func test_no_step_needs_a_later_one() -> void:
	var done: Dictionary = {"start": true}
	var last_chapter: int = 0
	for g: GoalData in _goals():
		assert_true(g.chapter >= last_chapter, "%s: in its chapter's order" % g.id)
		last_chapter = g.chapter
		var kind := String(g.kind)
		if kind.begins_with("island_places:"):  # (D926: named places of the island: a restoration)
			kind = "island_restore"
		assert_true(NEEDS.has(kind), "%s: its kind %s is known to the check" % [g.id, kind])
		var ok: bool = false
		for need: String in NEEDS.get(kind, []):
			ok = ok or done.has(need)
		assert_true(ok, "%s (%s) needs one of %s before it" % [g.id, kind, NEEDS.get(kind, [])])
		done[kind] = true
	assert_true(done.has("stock") and done.has("sell"), "the chapters teach stocking and selling")


func test_stock_before_sell_in_chapter_two() -> void:
	var at: Dictionary = {}
	for g: GoalData in _goals():
		if g.chapter == 2:
			at[String(g.kind)] = g.order
	assert_true(int(at.get("stock", 99)) < int(at.get("sell", -1)), "put goods in a stall before selling them")
	assert_true(int(at.get("build_vegetable_store", 99)) < int(at.get("stock", -1)), "place the stall before stocking it")


## What a goal asks to build opens by the level reachable then: the highest "Reach level N" goal before it, or 1 + the
## chapters played (a level a chapter, as the first chapters go).
func test_buildings_open_in_time() -> void:
	var reachable: int = 1
	for g: GoalData in _goals():
		reachable = maxi(reachable, g.chapter)
		var kind := String(g.kind)
		if kind == "level":
			reachable = maxi(reachable, g.target)
		if kind.begins_with("build_") and not kind in ["build_home", "build_shop", "build_attraction"]:
			var id: String = kind.trim_prefix("build_")
			var town := load("res://data/town/%s.tres" % id) as TownBuildingData if ResourceLoader.exists("res://data/town/%s.tres" % id) else null
			var farm: FarmBuildingData = MarketRules.farm_building(id)
			var lv: int = town.unlock_level if town != null else (farm.unlock_level if farm != null else 1)
			assert_true(lv <= reachable, "%s: %s opens at level %d, reachable %d" % [g.id, id, lv, reachable])
