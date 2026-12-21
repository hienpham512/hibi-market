class_name GoalGuide
extends RefCounted
## How to do a goal, step by step (the owner, 8 Dec: "for the quest, show a guide when the player clicks in to see the
## details"): each step a picture and a short line, and the place it is done in ("farm", "market" or "" for anywhere),
## so the goals window can say what to do and take the player there. Words only; the rules stay in MarketRules.


## Where a goal is done: "farm", "market" or "".
static func where(g: GoalData) -> String:
	var kind := String(g.kind)
	if kind in ["till", "plant", "plant_rice", "harvest", "build_chicken_coop", "plant_tree", "pens", "farm_plots", "waters", "fish",
			"rush_field", "rush_make", "beauty_farm", "beauty_house"] \
			or kind.begins_with("plant_") or kind.begins_with("grow_") \
			or kind.begins_with("make_") or kind.begins_with("made_at_"):  # (D854)
		return "farm"
	if kind in ["feed", "gather"] or is_farm_building(kind.trim_prefix("build_")):  # (D810)
		return "farm" if kind != "gather" else "forest"
	if kind in ["level", "helpers_day", "helpers_night", "fishers", "sellers"] or kind.begins_with("job_"):  # (D903)
		return ""
	if kind in ["island_visit", "island_collect", "island_trade", "gather_island", "island_restore", "island_projects", "meet_keeper",
			"island_craft", "island_till", "island_wish", "island_festival"] or kind.begins_with("island_places:"):  # (D915; D926; D1378)
		return "island"
	if kind in ["mountain_visit", "clear_mountain", "got_iron_ore", "mountain_animal"]:  # (polish-05 Chapter 13)
		return "mountain"
	if kind in ["letter"]:
		return "farm"
	if kind in ["make_rope", "rumour", "mothership", "crew_ready", "port", "export_line", "boat_buy", "sea_water", "sea_fishers"]:
		return ""  # (polish-05: their own buttons, or anywhere)
	return "market"


## D810: a kind naming a tree of the orchard ("plant_persimmon") or a farm building ("build_duck_house").
static func is_tree(id: String) -> bool:
	return not id.is_empty() and ResourceLoader.exists("res://data/orchard/%s.tres" % id)


static func is_farm_building(id: String) -> bool:
	return not id.is_empty() and ResourceLoader.exists("res://data/farm_buildings/%s.tres" % id)


## The steps, as [icon id, line] (lines already translated).
## D597 (the owner: "a lot of the task instructions are wrong since we changed many things"): every guide written
## again for the game as it is now: the Map button (bottom right, M), farm buildings bought at Tama's farm
## store and placed with Build anywhere on your land, stalls set up from their Setup tab, customers' orders taken and
## delivered from Orders, spirits paying coins and tips.
## D803: true while the game asks for the steps' English words (to know where each one goes, in any language).
static var raw: bool = false


static func _t(words: String) -> String:
	return words if raw else GameLanguage.t(words)


static func steps(g: GoalData) -> Array:
	var kind := String(g.kind)
	var to_farm: Array = ["farm", GoalGuide._t("Press M (or the Map button, bottom right) and travel to the farm.")]
	var to_market: Array = ["market", GoalGuide._t("Press M (or the Map button, bottom right) and travel to the market.")]
	if kind == "rush_field":  # (D625)
		return [to_farm,
			["clock", GoalGuide._t("Click a field that is still growing: its bubble shows the time left.")],
			["coin", GoalGuide._t("Press Rush: pay a few coins (or kokorozuke) and it is ready at once.")]]
	if kind == "rush_make":  # (D625)
		return [to_farm,
			["build", GoalGuide._t("Start the recipe at the workshop, then click the workshop while it is making it.")],
			["coin", GoalGuide._t("Press Rush on what is being made: pay a few coins (or kokorozuke) and it is done at once.")]]
	if kind.begins_with("plant_") and is_tree(kind.trim_prefix("plant_")):  # (D810: a tree by name: "Plant a persimmon tree")
		return [to_farm,
			["shop", GoalGuide._t("Buy its sapling at Tama's farm store (Shop in the Toolkit, Trees).")],
			["sapling", GoalGuide._t("Click open grass on your farm land: the sapling in hand is planted there.")],
			["clock", GoalGuide._t("It grows up, then bears fruit again and again: click to pick it.")]]
	if kind.begins_with("build_") and is_farm_building(kind.trim_prefix("build_")):  # (D810: a pen or workshop by name)
		return [to_farm,
			["shop", GoalGuide._t("Tap Shop in the Toolkit: in Tama's farm store, open Animal pens (or Factories) and buy it.")],
			["build", GoalGuide._t("Tap Build (G), open Owned and place it anywhere on your farm land.")],
			["egg", GoalGuide._t("Animals give after each meal; a workshop makes what you choose.")]]
	if kind.begins_with("island_places:"):  # (D926: which places, by name, in order)
		var names: PackedStringArray = PackedStringArray()
		for pid: String in kind.trim_prefix("island_places:").split(","):
			var pd: IslandPlaceData = IslandRules.place(pid)
			names.append(GameLanguage.t(pd.display_name) if pd != null and not raw else (pd.display_name if pd != null else pid))
		return [["ship", GoalGuide._t("Press M (or the Map button) and sail to the Lighthouse Island.")],
			["build", (GoalGuide._t("Restore, in this order: %s.") % ", ".join(names))],
			["star", GoalGuide._t("Click the place on the island: pay what it takes (coins and materials) and Restore; it needs its Town level.")],
			["clock", GoalGuide._t("Come back when it is done and Finish it: its person comes home.")]]
	if kind in ["island_visit", "island_collect", "island_trade", "gather_island"]:  # (D915: the island chapters)
		var sail: Array = ["ship", GoalGuide._t("Sail to the island: click the mothership at the market's port, or the Map.")]
		match kind:
			"island_collect":
				return [sail, ["star", GoalGuide._t("Click a restored place: when its basket is full, Collect.")]]
			"island_trade":
				return [sail, ["coin", GoalGuide._t("The mothership's Sea glass exchange: trade sea glass for the island's goods.")]]
			"gather_island":
				return [sail, ["basket", GoalGuide._t("Click the island's plants, rocks and fishing rocks with the right tool.")]]
		return [sail]
	if kind in ["island_craft", "island_till", "island_wish", "island_festival"]:  # (D1378: Hoshimi-jima's town)
		var sail2: Array = ["ship", GoalGuide._t("Sail to the island: click the mothership at the market's port, or the Map.")]
		match kind:
			"island_craft":
				return [sail2, ["build", GoalGuide._t("Click the souvenir workshop on the shopping street (or the notice board by the quay, Workshop tab) and make souvenirs from island goods.")]]
			"island_till":
				return [sail2, ["shop", GoalGuide._t("Click an island shop: stock its shelves from the storehouse. Tourists buy from them; collect the till.")]]
			"island_wish":
				return [sail2, ["orders", GoalGuide._t("The notice board by the quay: give a tourist what they wish for.")]]
		return [sail2, ["star", GoalGuide._t("Restore every place and make the island famous (4 stars of renown), then hold the festival from the notice board's Town tab.")]]
	if kind.begins_with("job_"):  # (D903: a helper on a job)
		return [["person", GoalGuide._t("Open Staff (the Toolkit): hire a farm helper, or pick one you have.")],
			["star", GoalGuide._t("Give them this job: they do it by themselves from then on.")]]
	if kind.begins_with("made_at_"):  # (D854: "Craft something at the craft table")
		return [to_farm,
			["build", GoalGuide._t("Click the craft table on your farm and choose something to make: wooden things, tools, decorations.")],
			["clock", GoalGuide._t("When it is done, click the craft table again to collect it.")]]
	if kind == "feed":  # (D810)
		return [to_farm,
			["egg", GoalGuide._t("Click a pen whose animals are hungry and choose Feed: it takes their feed from the storehouse.")],
			["build", GoalGuide._t("No feed? Make it at the feed mill, or buy it at Tama's farm store.")]]
	if kind == "gather":  # (D810)
		return [["farm", GoalGuide._t("Press M (or the Map button) and travel to the forest.")],
			["wood", GoalGuide._t("Click a tree, a rock or a plant and gather it with its tool.")],
			["person", GoalGuide._t("A helper on Gathering clears the forest for you (from Town level 8).")]]
	if kind.begins_with("plant_") and kind not in ["plant_rice", "plant_tree"]:  # (D624: a crop by name: "Plant tea leaves")
		return [to_farm,
			["shop", GoalGuide._t("Buy its seeds at Tama's farm store (Shop in the Toolkit, Seeds).")],
			["seed_bag", GoalGuide._t("Click a tilled plot and choose those seeds: they go in your hand.")],
			["seed_bag", GoalGuide._t("Move over the other tilled plots and click: each one is planted.")]]
	if kind.begins_with("grow_"):  # (D624: "Harvest 6 tea leaves")
		return [to_farm,
			["clock", GoalGuide._t("Wait until a crop's picture bounces over its field.")],
			["sickle", GoalGuide._t("Click a ready field and choose Harvest: the sickle comes to hand; move over the other ready fields.")],
			["storehouse", GoalGuide._t("The harvest goes to your storehouse.")]]
	if kind.begins_with("make_"):
		return [to_farm,
			["build", GoalGuide._t("Click the workshop that makes it: its sign shows what it makes.")],
			[kind.trim_prefix("make_"), GoalGuide._t("Choose the recipe: it takes the goods shown under it, from your storehouse.")],
			["clock", GoalGuide._t("When it is done, click the workshop to collect it.")],
			["shop", GoalGuide._t("No workshop yet? Buy it at Tama's farm store (Factories), then place it with Build (G).")]]
	match kind:
		"plant":
			return [to_farm,
				["shop", GoalGuide._t("Tap Shop in the Toolkit: Tama's farm store sells seed packets.")],
				["seed_bag", GoalGuide._t("Click a tilled plot and choose a seed: it goes in your hand.")],
				["seed_bag", GoalGuide._t("Move over the other tilled plots and click: each one is planted.")],
				["close", GoalGuide._t("Right-click or Esc to empty your hand.")]]
		"till":  # (polish-04 #17: plots start as bare soil)
			return [to_farm,
				["hoe", GoalGuide._t("Click a bare plot and choose Till with the hoe.")],
				["seed_bag", GoalGuide._t("A tilled plot is ready for a seed.")]]
		"plant_rice":
			return [to_farm,
				["shop", GoalGuide._t("Buy rice seeds at Tama's farm store (Shop in the Toolkit).")],
				["rice", GoalGuide._t("Click an empty rice paddy (the flooded squares) and choose rice: paddies need no hoe.")]]
		"harvest":
			return [to_farm,
				["clock", GoalGuide._t("Wait until a crop's picture bounces over its field.")],
				["sickle", GoalGuide._t("Click a ready field and choose Harvest: the sickle comes to hand; move over the other ready fields.")],
				["storehouse", GoalGuide._t("The harvest goes to your storehouse.")]]
		"build_chicken_coop":
			return [to_farm,
				["shop", GoalGuide._t("Tap Shop in the Toolkit: in Tama's farm store, open Animal pens and buy the chicken coop.")],
				["build", GoalGuide._t("Tap Build (G), open Owned and place it anywhere on your farm land.")],
				["egg", GoalGuide._t("Feed the hens: eggs come after each meal.")]]
		"stock":
			return [to_market,
				["shop", GoalGuide._t("Click a stall and open Setup: choose goods for its shelves, or Fill shelf.")],
				["storehouse", GoalGuide._t("Goods come from your storehouse: grow and make them at the farm.")]]
		"sell", "collect":
			return [["shop", GoalGuide._t("Stock your stalls: click a stall and open Setup.")],
				["person", GoalGuide._t("Customers walk by and buy what they like: the coins come in by themselves.")],
				["orders", GoalGuide._t("Some customers ask for something: click them, Take the order, then deliver it from Orders.")]]
		"sell_night":
			# D626 (the owner: "if it isn't night yet, tell the player to go to the farm, grow and make things, and prepare
			# to sell when the night comes"): by day, how long until 7 pm, and what to do meanwhile
			var hour: float = GameClock.hour()
			if hour >= 5.0 and hour < 19.0:
				var wait: int = maxi(1, ceili((19.0 - hour) * 60.0 / 60.0))  # (a game hour is a real minute)
				return [["moon", GoalGuide._t("It is still day: night comes at 7 pm, in about %d minutes.") % wait],
					["farm", GoalGuide._t("Meanwhile, go to the farm: grow crops and make goods for the night.")],
					["shop", GoalGuide._t("Stock your stalls before dusk, so they are full when the spirits come.")],
					["clock", GoalGuide._t("In a hurry? Click the time card at the top to move the time to dusk, for coins.")],
					["coin", GoalGuide._t("They pay in coins, and sometimes leave a tip of kokorozuke.")]]
			return [["shop", GoalGuide._t("Keep your stalls stocked after 7 pm: spirits shop at night.")],
				["coin", GoalGuide._t("They pay in coins, and sometimes leave a tip of kokorozuke.")],
				["lantern", GoalGuide._t("Lanterns bring more of them.")]]
		"upgrade", "stall_level":
			return [to_market,
				["shop", GoalGuide._t("Click the stall and open Upgrade.")],
				["wood", GoalGuide._t("Each level takes coins and materials (planks, nails, rope): make them at the craft table.")],
				["star", GoalGuide._t("Bigger stalls hold more and sell faster.")]]
		"buy_decor", "place_decor":
			return [["build", GoalGuide._t("Tap Build (G) in the Toolkit.")],
				["category_decor", GoalGuide._t("Open Decorations and pick one (what you own waits in Owned).")],
				["build", GoalGuide._t("Move it anywhere on land you own and click to place it; Done pays for what you placed.")]]
		"place_lantern":
			return [["build", GoalGuide._t("Tap Build (G) in the Toolkit.")],
				["lantern", GoalGuide._t("Open Decorations and pick a lantern: a chōchin, a tōrō, a lantern post.")],
				["build", GoalGuide._t("Click to place it on land you own; lanterns glow at night and bring spirits.")]]
		"build_home":
			return [["build", GoalGuide._t("At the market, tap Build (G) and open Homes.")],
				["home", GoalGuide._t("Click anywhere on land you own: it stands on its own.")],
				["person", GoalGuide._t("Each home brings citizens (the town holds 24 at most).")]]
		"build_attraction":
			return [["build", GoalGuide._t("At the market, tap Build (G).")],
				["lantern", GoalGuide._t("Pick anything tagged Attraction: the Inari shrine, the bathhouse, the inn or the rest pavilion (Services), or a small shrine, a jizō, a well or a koi pond (Decorations).")],
				["build", GoalGuide._t("Place it: every attraction standing in the town counts, and raises its atmosphere.")]]
		"resident", "residents":
			return [["home", GoalGuide._t("Build homes: each gives room for citizens (24 at most).")],
				["person", GoalGuide._t("New residents move in by themselves when there is room.")],
				["lantern", GoalGuide._t("A nicer town (atmosphere) draws them sooner.")]]
		"beauty_market":  # (D1306)
			return [["lantern", GoalGuide._t("Market beauty grows with the market's atmosphere: decorations, lanterns, trees, benches.")],
				["build", GoalGuide._t("Tap Build (G) at the market and place decorations; the first ones count most.")],
				["star", GoalGuide._t("See every score in Market mood: Why?")]]
		"beauty_farm":
			return [["build", GoalGuide._t("Farm tidiness grows with what you place on the farm: fences, paths, decorations.")],
				["fac_chicken_coop", GoalGuide._t("Farm buildings and pens count double; bought fields count too.")],
				["star", GoalGuide._t("A tidy farm makes the farm helpers a little faster.")]]
		"beauty_house":
			return [["home", GoalGuide._t("Farmhouse coziness grows with furniture in the farmhouse.")],
				["lantern", GoalGuide._t("Lamps, lanterns, plants, flowers and rugs count double.")],
				["star", GoalGuide._t("Each furnished room adds more.")]]
		"atmosphere":
			return [["lantern", GoalGuide._t("Every decoration and attraction adds atmosphere.")],
				["build", GoalGuide._t("Tap Build (G): lanterns, gardens, shrines, sets.")],
				["star", GoalGuide._t("Sets of matching decorations give a bonus.")]]
		"order":
			return [["orders", GoalGuide._t("Every kind of order counts: the order board, customers' orders, neighbours' wishes and ship crates.")],
				["orders", GoalGuide._t("Tap Orders in the Toolkit and open the Order board: the merchant boat's orders.")],
				["storehouse", GoalGuide._t("Have the goods it asks for in your storehouse.")],
				["coin", GoalGuide._t("Tap Fill: you get coins and experience. Customers' orders you deliver count too.")],
				# (D986, the owner: "add a section: hiring an order keeper helps")
				["person", GoalGuide._t("Hire a farm helper in Staff and give them the Order keeper job: they make, gather and deliver what orders ask for, and may rush when you allow it.")]]
		"talk":  # (D1293)
			return [["person", GoalGuide._t("Click the people count at the top right: Customers in town now.")],
				["talk", GoalGuide._t("Click Talk by someone you haven't talked to yet, or click a customer in the market.")],
				["star", GoalGuide._t("Each first talk gives experience, and they tell you their order or wish.")]]
		"meet":
			return [["person", GoalGuide._t("Keep the market open and stocked.")],
				["lantern", GoalGuide._t("Customers come more often for the decorations they like.")]]
		# D606: the new chapters' kinds
		"plant_tree":
			return [to_farm,
				["shop", GoalGuide._t("Buy saplings at Tama's farm store (Shop in the Toolkit, Trees).")],
				["build", GoalGuide._t("Tap Build (G), open Owned and plant them on open grass on your farm land.")],
				["clock", GoalGuide._t("They grow up, then bear fruit again and again: click to pick it.")]]
		"pens":
			return [to_farm,
				["shop", GoalGuide._t("Tap Shop in the Toolkit: in Tama's farm store, open Animal pens and buy one.")],
				["build", GoalGuide._t("Tap Build (G), open Owned and place it anywhere on your farm land.")],
				["egg", GoalGuide._t("Feed the animals: they give after each meal.")]]
		"farm_plots":  # (D944, the owner: "first click the locked plots nearby, then the others": as the game does it)
			return [to_farm,
				["land", GoalGuide._t("Click a greyed-out (locked) plot next to your field: Land for sale opens; buy the next plot (each one makes the next dearer).")],
				["seed_bag", GoalGuide._t("It joins your field at once: till it and plant it.")],
				["plus", GoalGuide._t("Once the whole field is yours, Land for sale has Place plots: more plots anywhere on your farm land.")]]
		"sellers":  # (D1296)
			return [["person", GoalGuide._t("Tap Staff in the Toolkit and open Sellers.")],
				["moon", GoalGuide._t("By day or By night: the tsukumo sellers open first and work from 7 pm to 5 am.")],
				["shop", GoalGuide._t("Hire one and give them a stall: they sell there while you are away.")]]
		"helpers_day", "helpers_night":
			return [["person", GoalGuide._t("Tap Staff in the Toolkit and open Farm helpers.")],
				["moon" if kind == "helpers_night" else "day", GoalGuide._t("Choose By night: the tsukumo work from 7 pm to 5 am.") if kind == "helpers_night"
					else GoalGuide._t("Choose By day: they work from 5 am to 7 pm.")],
				["build", GoalGuide._t("Hire one, then give them a job: fields, animals, orchard, factories, fishing, gathering.")]]
		"fishers":
			return [["person", GoalGuide._t("Tap Staff in the Toolkit and hire a farm helper.")],
				["ayu", GoalGuide._t("Give them the Fishing job: they fish the waters you have opened.")]]
		"waters":
			return [to_farm,
				["shop", GoalGuide._t("Tap Shop in the Toolkit: in Tama's farm store, open Waters.")],
				["coin", GoalGuide._t("Open the river (then the lake and the sea) for coins, once your level allows.")]]
		"fish":
			return [to_farm,
				["ayu", GoalGuide._t("Click a fishing spot on an opened water and catch, or set a fish trap.")],
				["person", GoalGuide._t("A helper on Fishing catches for you.")],
				["ayu", GoalGuide._t("Or hire Old Tetsu at the market's water: with nothing chosen to catch, he fishes slowly (one fish about every 1.5 minutes) and rarely lands a rare one.")]]
		"island_ship":  # (D835)
			return [to_market,
				["ship", GoalGuide._t("Click the mothership at the port: unlock her (from Town level 10).")],
				["person", GoalGuide._t("Then hire the captain and the sailors in her Crew tab.")]]
		"island_restore":  # (D835)
			return [["ship", GoalGuide._t("Press M (or the Map button) and sail to the Lighthouse Island.")],
				["build", GoalGuide._t("Click the next ruined place on the island: pay what it takes and Restore.")],
				["clock", GoalGuide._t("Come back when it is done and Finish it: its person comes home.")]]
		"prayer":  # (D835)
			return [["shop", GoalGuide._t("Build a temple or a shrine in the market (the Inari shrine, a small shrine, a jizō).")],
				["person", GoalGuide._t("Customers stop to pray there after shopping, by day and by night: each prayer counts.")]]
		"market_water":
			return [to_market,
				["deed", GoalGuide._t("Open the land office: in Waters, buy a part of the river.")],
				["build", GoalGuide._t("Your bridge will stand on it: choose a part between two banks.")]]
		"bridges":
			return [to_market,
				["build", GoalGuide._t("Tap Build (G) and open Bridges.")],
				["build", GoalGuide._t("Build it where you bought the water part: its ends on the banks.")]]
		"restaurants":
			return [to_market,
				["build", GoalGuide._t("Tap Build (G) and open Restaurants.")],
				["shop", GoalGuide._t("Place it on land you own, then click it and set its menu.")]]
		"market_land":
			return [to_market,
				["land", GoalGuide._t("Click the land office, or a For sale sign on the land around the town.")],
				["storehouse", GoalGuide._t("Land takes coins and land deeds: deeds turn up now and then as you work.")]]
		"mountain_animal":  # (D1338, the owner's screenshot: it said only "keep playing")
			return [["mountain_permit", GoalGuide._t("Press M (or the Map button) and travel to the mountain. Take traps: Iwao's shop.")],
				["net", GoalGuide._t("Click a wild animal: each click uses one trap and may catch it. Missed, it runs for its cave.")],
				["star", GoalGuide._t("Follow it and click again before it reaches the cave: once inside, it is gone for now.")],
				["land", GoalGuide._t("Each area has its own animals: they come out once that area is opened.")]]
		# (the owner, 20 Dec: "no specific instruction": the sea's, the mountain's and the island's chapters, each step)
		"letter":
			return [["scroll", GoalGuide._t("Press Read the letter below.")]]
		"rumour":
			return [["talk", GoalGuide._t("Press Listen below: a traveller from the mountain tells what he saw at sea.")]]
		"meet_keeper":
			return [["ship", GoalGuide._t("Sail to Hoshimi-jima on the mothership (click her at the port).")],
				["talk", GoalGuide._t("Then press Listen below to meet the lighthouse keeper.")]]
		"mountain_visit":
			return [["mountain_permit", GoalGuide._t("Press M (or the Map button, bottom right) and click the mountain to travel there.")],
				["land", GoalGuide._t("More of it opens with mountain permits: click a gold area on its map.")]]
		"clear_mountain":
			return [["pickaxe", GoalGuide._t("At the mountain, buy a pickaxe at Iwao's shop.")],
				["pickaxe", GoalGuide._t("Click a rock and keep the mouse button down: each swing uses the pickaxe once.")],
				["star", GoalGuide._t("When it breaks, its stone and ore go to your storehouse.")]]
		"got_iron_ore":
			return [["pickaxe", GoalGuide._t("At the mountain, break rocks with a pickaxe (Iwao's shop sells them).")],
				["iron_ore", GoalGuide._t("Rocks often hold iron ore; caves hold the most.")]]
		"sea_water":
			return [to_market,
				["land", GoalGuide._t("Click a For sale board on the sea, or open the land office and its Waters tab.")],
				["coin", GoalGuide._t("Pay its price: the sea's fish and the port come with it.")]]
		"sea_fishers":
			return [to_market,
				["person", GoalGuide._t("Old Tetsu stands on the shore of each sea water you own: click him.")],
				["coin", GoalGuide._t("Press Hire for 30 days: he fishes that water for you.")]]
		"port":
			return [["ship", GoalGuide._t("Press Open the port below, then its Harbour tab.")],
				["plank", GoalGuide._t("The repair takes coins, planks, stone and rope: the Harbour tab shows how many.")],
				["ship", GoalGuide._t("Once repaired, the fishing boats call there and Grandmother's mothership is moored by the jetty.")]]
		"export_line":
			return [["ship", GoalGuide._t("When the fishing boats are in, press Open the port below: its Export tab.")],
				["orders", GoalGuide._t("Sell a good up to what the boats want: a filled line pays night coins too.")]]
		"boat_buy":
			return [["ship", GoalGuide._t("When the fishing boats are in, open the port: its Import tab.")],
				["coin", GoalGuide._t("Buy their sea fish or the goods from other lands.")]]
		"mothership":
			return [["ship", GoalGuide._t("Press Show the mothership below and click her, moored at the port.")],
				["coin", GoalGuide._t("Unlock the mothership with the coins, kokorozuke and goods it shows (Town level 10).")]]
		"crew_ready":
			return [["ship", GoalGuide._t("Click the mothership at the port: its Crew tab.")],
				["person", GoalGuide._t("Hire the captain first, then the sailors. They stay for good.")]]
		"island_projects":
			return [["ship", GoalGuide._t("Sail to Hoshimi-jima on the mothership.")],
				["build", GoalGuide._t("Click Clear the island port and beach there and pay its first stage.")]]
		"level":
			return [["star", GoalGuide._t("Everything you do gives experience: growing, making, selling, orders.")],
				["orders", GoalGuide._t("Merchant boat orders give the most.")],
				["lantern", GoalGuide._t("Each new level opens new crops, shops and decorations.")]]
	if kind.begins_with("build_"):  # (a stall, a store, a restaurant: "build_vegetable_store", "build_tea_store"…)
		return [["build", GoalGuide._t("At the market, tap Build (G) and open Stalls, Stores or Restaurants.")],
			["shop", GoalGuide._t("Pick it and click where you want it on land you own: a path to the road is laid for it.")],
			["storehouse", GoalGuide._t("Then click it and open Setup to stock its shelves.")]]
	return [["goals", GoalGuide._t("Keep playing: grow at the farm, sell at the market.")]]


## D628 (the owner: "add tips for players, in every task"): a short tip for the goal's kind, "" for none.
static func tip(g: GoalData) -> String:
	var kind := String(g.kind)
	if kind.begins_with("make_"):
		return GameLanguage.t("A workshop works through its line by itself: queue several before you go.")
	if kind.begins_with("plant_") and kind not in ["plant_rice", "plant_tree"]:
		return GameLanguage.t("Each seed packet sows one plot. A crop out of its season can't be sown: its card says when.")
	if kind.begins_with("grow_") or kind == "harvest":
		return GameLanguage.t("Harvesting now and then turns up planks, nails or rope: keep them for upgrades.")
	if kind.begins_with("build_") and kind not in ["build_home", "build_attraction", "build_chicken_coop"]:
		return GameLanguage.t("A new place needs a way to the road: a dirt path is laid for it when there is one.")
	match kind:
		"till":
			return GameLanguage.t("Once you hire a crop keeper (Staff), they till, plant and harvest for you.")
		"plant":
			return GameLanguage.t("Each seed packet sows one plot. A crop out of its season can't be sown: its card says when.")
		"plant_rice":
			return GameLanguage.t("Paddies grow rice only. More paddies: Build at the farm, then Land.")
		"stock":
			return GameLanguage.t("Fill shelf puts out everything the place sells, the most of each, the specials first.")
		"sell", "collect":
			return GameLanguage.t("Today's specials sell for more: look for the ×2 or ×3 on the top bar.")
		"sell_night":
			return GameLanguage.t("Lanterns near your stalls bring more spirits at night.")
		"build_home", "resident", "residents":
			return GameLanguage.t("The town holds 24 citizens at most, and every citizen is also a customer.")
		"place_decor", "place_lantern", "atmosphere", "build_attraction", "buy_decor":
			return GameLanguage.t("Matching decorations make a set and give a bonus: see Decoration sets in Build's More menu at the market.")
		"order":
			return GameLanguage.t("An order of goods out of their season pays half as much again.")
		"upgrade", "stall_level":
			return GameLanguage.t("The craft table makes planks, nails and rope; they also turn up now and then as you work.")
		"level":
			return GameLanguage.t("Orders, upgrades and harvests give the most experience.")
		"plant_tree":
			return GameLanguage.t("A tree bears again and again for as long as it stands: plant early.")
		"pens", "build_chicken_coop":
			return GameLanguage.t("The animals eat feed from the storehouse: have some before you fill the pen.")
		"farm_plots":
			return GameLanguage.t("The locked plots beside your field can be clicked and bought too.")
		"helpers_day", "helpers_night":
			return GameLanguage.t("Each helper has a favourite job (★): give it to them.")
		"fishers":
			return GameLanguage.t("A fisherman fishes only the waters you have bought.")
		"waters":
			return GameLanguage.t("A water you buy may also have things placed on it, on the farm and at the market.")
		"fish":
			return GameLanguage.t("A fish trap catches by itself: empty it when you pass by.")
		"market_water":
			return GameLanguage.t("A water part you own may hold a bridge, a boat or decorations.")
		"bridges":
			return GameLanguage.t("A bridge stands on water you bought: build it there.")
		"restaurants":
			return GameLanguage.t("A restaurant cooks from its ingredients: keep them in the storehouse.")
		"market_land":
			return GameLanguage.t("Keep the land deeds you find: buying land takes them.")
		"rush_field", "rush_make":
			return GameLanguage.t("The less time is left, the less a rush costs.")
		"meet":
			return GameLanguage.t("Customers come more often for the decorations they like.")
	return ""
