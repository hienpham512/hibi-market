class_name GoalGuide
extends RefCounted
## How to do a goal, step by step (the owner, 8 Dec: "for the quest, show a guide when the player clicks in to see the
## details"): each step a picture and a short line, and the place it is done in ("farm", "market" or "" for anywhere),
## so the goals window can say what to do and take the player there. Words only; the rules stay in MarketRules.


## Where a goal is done: "farm", "market" or "".
static func where(g: GoalData) -> String:
	var kind := String(g.kind)
	if kind in ["till", "plant", "plant_rice", "harvest", "build_chicken_coop", "plant_tree", "pens", "farm_plots", "waters", "fish",
			"rush_field", "rush_make"] \
			or kind.begins_with("plant_") or kind.begins_with("grow_") \
			or kind.begins_with("make_"):
		return "farm"
	if kind in ["level", "helpers_day", "helpers_night", "fishers"]:
		return ""
	return "market"


## The steps, as [icon id, line] (lines already translated).
## D597 (the owner: "a lot of the task instructions are wrong since we changed many things"): every guide written
## again for the game as it is now: the Map button (bottom right, M), farm buildings bought at Tama's farm
## store and placed with Build anywhere on your land, stalls set up from their Setup tab, customers' orders taken and
## delivered from Orders, spirits paying coins and tips.
static func steps(g: GoalData) -> Array:
	var kind := String(g.kind)
	var to_farm: Array = ["farm", GameLanguage.t("Press M (or the Map button, bottom right) and travel to the farm.")]
	var to_market: Array = ["market", GameLanguage.t("Press M (or the Map button, bottom right) and travel to the market.")]
	if kind == "rush_field":  # (D625)
		return [to_farm,
			["clock", GameLanguage.t("Click a field that is still growing: its bubble shows the time left.")],
			["coin", GameLanguage.t("Press Rush: pay a few coins (or kokorozuke) and it is ready at once.")]]
	if kind == "rush_make":  # (D625)
		return [to_farm,
			["build", GameLanguage.t("Start the recipe at the workshop, then click the workshop while it is making it.")],
			["coin", GameLanguage.t("Press Rush on what is being made: pay a few coins (or kokorozuke) and it is done at once.")]]
	if kind.begins_with("plant_") and kind not in ["plant_rice", "plant_tree"]:  # (D624: a crop by name: "Plant tea leaves")
		return [to_farm,
			["shop", GameLanguage.t("Buy its seeds at Tama's farm store (Shop in the Toolkit, Seeds).")],
			["seed_bag", GameLanguage.t("Click a tilled plot and choose those seeds: they go in your hand.")],
			["seed_bag", GameLanguage.t("Move over the other tilled plots and click: each one is planted.")]]
	if kind.begins_with("grow_"):  # (D624: "Harvest 6 tea leaves")
		return [to_farm,
			["clock", GameLanguage.t("Wait until a crop's picture bounces over its field.")],
			["sickle", GameLanguage.t("Click a ready field and choose Harvest: the sickle comes to hand; move over the other ready fields.")],
			["storehouse", GameLanguage.t("The harvest goes to your storehouse.")]]
	if kind.begins_with("make_"):
		return [to_farm,
			["build", GameLanguage.t("Click the workshop that makes it: its sign shows what it makes.")],
			[kind.trim_prefix("make_"), GameLanguage.t("Choose the recipe: it takes the goods shown under it, from your storehouse.")],
			["clock", GameLanguage.t("When it is done, click the workshop to collect it.")],
			["shop", GameLanguage.t("No workshop yet? Buy it at Tama's farm store (Factories), then place it with Build (G).")]]
	match kind:
		"plant":
			return [to_farm,
				["shop", GameLanguage.t("Tap Shop in the Toolkit: Tama's farm store sells seed packets.")],
				["seed_bag", GameLanguage.t("Click a tilled plot and choose a seed: it goes in your hand.")],
				["seed_bag", GameLanguage.t("Move over the other tilled plots and click: each one is planted.")],
				["close", GameLanguage.t("Right-click or Esc to empty your hand.")]]
		"till":  # (polish-04 #17: plots start as bare soil)
			return [to_farm,
				["hoe", GameLanguage.t("Click a bare plot and choose Till with the hoe.")],
				["seed_bag", GameLanguage.t("A tilled plot is ready for a seed.")]]
		"plant_rice":
			return [to_farm,
				["shop", GameLanguage.t("Buy rice seeds at Tama's farm store (Shop in the Toolkit).")],
				["rice", GameLanguage.t("Click an empty rice paddy (the flooded squares) and choose rice: paddies need no hoe.")]]
		"harvest":
			return [to_farm,
				["clock", GameLanguage.t("Wait until a crop's picture bounces over its field.")],
				["sickle", GameLanguage.t("Click a ready field and choose Harvest: the sickle comes to hand; move over the other ready fields.")],
				["storehouse", GameLanguage.t("The harvest goes to your storehouse.")]]
		"build_chicken_coop":
			return [to_farm,
				["shop", GameLanguage.t("Tap Shop in the Toolkit: in Tama's farm store, open Animal pens and buy the chicken coop.")],
				["build", GameLanguage.t("Tap Build (G), open Owned and place it anywhere on your farm land.")],
				["egg", GameLanguage.t("Feed the hens: eggs come after each meal.")]]
		"stock":
			return [to_market,
				["shop", GameLanguage.t("Click a stall and open Setup: choose goods for its shelves, or Fill shelf.")],
				["storehouse", GameLanguage.t("Goods come from your storehouse: grow and make them at the farm.")]]
		"sell", "collect":
			return [["shop", GameLanguage.t("Stock your stalls: click a stall and open Setup.")],
				["person", GameLanguage.t("Customers walk by and buy what they like: the coins come in by themselves.")],
				["orders", GameLanguage.t("Some customers ask for something: click them, Take the order, then deliver it from Orders.")]]
		"sell_night":
			# D626 (the owner: "if it isn't night yet, tell the player to go to the farm, grow and make things, and prepare
			# to sell when the night comes"): by day, how long until 7 pm, and what to do meanwhile
			var hour: float = GameClock.hour()
			if hour >= 5.0 and hour < 19.0:
				var wait: int = maxi(1, ceili((19.0 - hour) * 60.0 / 60.0))  # (a game hour is a real minute)
				return [["moon", GameLanguage.t("It is still day: night comes at 7 pm, in about %d minutes.") % wait],
					["farm", GameLanguage.t("Meanwhile, go to the farm: grow crops and make goods for the night.")],
					["shop", GameLanguage.t("Stock your stalls before dusk, so they are full when the spirits come.")],
					["coin", GameLanguage.t("They pay in coins, and sometimes leave a tip of kokorozuke.")]]
			return [["shop", GameLanguage.t("Keep your stalls stocked after 7 pm: spirits shop at night.")],
				["coin", GameLanguage.t("They pay in coins, and sometimes leave a tip of kokorozuke.")],
				["lantern", GameLanguage.t("Lanterns bring more of them.")]]
		"upgrade", "stall_level":
			return [to_market,
				["shop", GameLanguage.t("Click the stall and open Upgrade.")],
				["wood", GameLanguage.t("Each level takes coins and materials (planks, nails, rope): make them at the craft table.")],
				["star", GameLanguage.t("Bigger stalls hold more and sell faster.")]]
		"buy_decor", "place_decor":
			return [["build", GameLanguage.t("Tap Build (G) in the Toolkit.")],
				["category_decor", GameLanguage.t("Open Decorations and pick one (what you own waits in Owned).")],
				["build", GameLanguage.t("Move it anywhere on land you own and click to place it; Done pays for what you placed.")]]
		"place_lantern":
			return [["build", GameLanguage.t("Tap Build (G) in the Toolkit.")],
				["lantern", GameLanguage.t("Open Decorations and pick a lantern: a chōchin, a tōrō, a lantern post.")],
				["build", GameLanguage.t("Click to place it on land you own; lanterns glow at night and bring spirits.")]]
		"build_home":
			return [["build", GameLanguage.t("At the market, tap Build (G) and open Homes.")],
				["home", GameLanguage.t("Click anywhere on land you own: it stands on its own.")],
				["person", GameLanguage.t("Each home brings citizens (the town holds 24 at most).")]]
		"build_attraction":
			return [["build", GameLanguage.t("At the market, tap Build (G).")],
				["lantern", GameLanguage.t("Pick anything tagged Attraction: the Inari shrine, the bathhouse, the inn or the rest pavilion (Services), or a small shrine, a jizō, a well or a koi pond (Decorations).")],
				["build", GameLanguage.t("Place it: every attraction standing in the town counts, and raises its atmosphere.")]]
		"resident", "residents":
			return [["home", GameLanguage.t("Build homes: each gives room for citizens (24 at most).")],
				["person", GameLanguage.t("New residents move in by themselves when there is room.")],
				["lantern", GameLanguage.t("A nicer town (atmosphere) draws them sooner.")]]
		"atmosphere":
			return [["lantern", GameLanguage.t("Every decoration and attraction adds atmosphere.")],
				["build", GameLanguage.t("Tap Build (G): lanterns, gardens, shrines, sets.")],
				["star", GameLanguage.t("Sets of matching decorations give a bonus.")]]
		"order":
			return [["orders", GameLanguage.t("Tap Orders in the Toolkit and open the Order board: the merchant boat's orders.")],
				["storehouse", GameLanguage.t("Have the goods it asks for in your storehouse.")],
				["coin", GameLanguage.t("Tap Fill: you get coins and experience. Customers' orders you deliver count too.")]]
		"meet":
			return [["person", GameLanguage.t("Keep the market open and stocked.")],
				["lantern", GameLanguage.t("Customers come more often for the decorations they like.")]]
		# D606: the new chapters' kinds
		"plant_tree":
			return [to_farm,
				["shop", GameLanguage.t("Buy saplings at Tama's farm store (Shop in the Toolkit, Trees).")],
				["build", GameLanguage.t("Tap Build (G), open Owned and plant them on open grass on your farm land.")],
				["clock", GameLanguage.t("They grow up, then bear fruit again and again: click to pick it.")]]
		"pens":
			return [to_farm,
				["shop", GameLanguage.t("Tap Shop in the Toolkit: in Tama's farm store, open Animal pens and buy one.")],
				["build", GameLanguage.t("Tap Build (G), open Owned and place it anywhere on your farm land.")],
				["egg", GameLanguage.t("Feed the animals: they give after each meal.")]]
		"farm_plots":
			return [to_farm,
				["build", GameLanguage.t("Tap Build (G) and open Land: buy a field plot.")],
				["seed_bag", GameLanguage.t("Place it on your farm land, then till and plant it.")]]
		"helpers_day", "helpers_night":
			return [["person", GameLanguage.t("Tap Staff in the Toolkit and open Farm helpers.")],
				["moon" if kind == "helpers_night" else "day", GameLanguage.t("Choose By night: the tsukumo work from 7 pm to 5 am.") if kind == "helpers_night"
					else GameLanguage.t("Choose By day: they work from 5 am to 7 pm.")],
				["build", GameLanguage.t("Hire one, then give them a job: fields, animals, orchard, factories, fishing, gathering.")]]
		"fishers":
			return [["person", GameLanguage.t("Tap Staff in the Toolkit and hire a farm helper.")],
				["ayu", GameLanguage.t("Give them the Fishing job: they fish the waters you have opened.")]]
		"waters":
			return [to_farm,
				["shop", GameLanguage.t("Tap Shop in the Toolkit: in Tama's farm store, open Waters.")],
				["coin", GameLanguage.t("Open the river (then the lake and the sea) for coins, once your level allows.")]]
		"fish":
			return [to_farm,
				["ayu", GameLanguage.t("Click a fishing spot on an opened water and catch, or set a fish trap.")],
				["person", GameLanguage.t("A helper on Fishing catches for you.")]]
		"bridges":
			return [to_market,
				["build", GameLanguage.t("Tap Build (G) and open Bridges.")],
				["build", GameLanguage.t("Place it across the water: its ends on the banks.")]]
		"restaurants":
			return [to_market,
				["build", GameLanguage.t("Tap Build (G) and open Restaurants.")],
				["shop", GameLanguage.t("Place it on land you own, then click it and set its menu.")]]
		"market_land":
			return [to_market,
				["land", GameLanguage.t("Click the land office, or a For rent sign on the land around the town.")],
				["storehouse", GameLanguage.t("Land takes coins and land deeds: deeds turn up now and then as you work.")]]
		"level":
			return [["star", GameLanguage.t("Everything you do gives experience: growing, making, selling, orders.")],
				["orders", GameLanguage.t("Merchant boat orders give the most.")],
				["lantern", GameLanguage.t("Each new level opens new crops, shops and decorations.")]]
	if kind.begins_with("build_"):  # (a stall, a store, a restaurant: "build_vegetable_store", "build_tea_store"…)
		return [["build", GameLanguage.t("At the market, tap Build (G) and open Stalls, Stores or Restaurants.")],
			["shop", GameLanguage.t("Pick it and click where you want it on land you own: a path to the road is laid for it.")],
			["storehouse", GameLanguage.t("Then click it and open Setup to stock its shelves.")]]
	return [["goals", GameLanguage.t("Keep playing: grow at the farm, sell at the market.")]]
