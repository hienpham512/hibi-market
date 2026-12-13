class_name GoalGuide
extends RefCounted
## How to do a goal, step by step (the owner, 8 Dec: "for the quest, show a guide when the player clicks in to see the
## details"): each step a picture and a short line, and the place it is done in ("farm", "market" or "" for anywhere),
## so the goals window can say what to do and take the player there. Words only; the rules stay in MarketRules.


## Where a goal is done: "farm", "market" or "".
static func where(g: GoalData) -> String:
	var kind := String(g.kind)
	if kind in ["till", "plant", "plant_rice", "harvest", "build_chicken_coop"] or kind.begins_with("make_"):
		return "farm"
	if kind in ["level"]:
		return ""
	return "market"


## The steps, as [icon id, line] (lines already translated).
static func steps(g: GoalData) -> Array:
	var kind := String(g.kind)
	if kind.begins_with("make_"):
		return [["farm", GameLanguage.t("Open the map (bottom left) and travel to the farm.")],
			["build", GameLanguage.t("Tap the workshop that makes it (its sign shows what it makes).")],
			[kind.trim_prefix("make_"), GameLanguage.t("Choose the recipe: it needs the goods shown under it, from your storehouse.")],
			["clock", GameLanguage.t("Wait for it to finish, then tap the workshop to collect.")]]
	match kind:
		"plant":
			return [["farm", GameLanguage.t("Open the map (bottom left) and travel to the farm.")],
				["shop", GameLanguage.t("Tap Shop and buy seeds at Tama's farm store: they go in your hand.")],
				["seed_bag", GameLanguage.t("Move over the empty fields and click: each one is planted.")],
				["close", GameLanguage.t("Right-click or Esc to empty your hand.")]]
		"till":  # (polish-04 #17: plots start as bare soil)
			return [["farm", GameLanguage.t("Open the map (bottom left) and travel to the farm.")],
				["hoe", GameLanguage.t("Click a bare plot: the hoe comes to hand and tills it.")],
				["seed_bag", GameLanguage.t("A tilled plot is ready for a seed.")]]
		"plant_rice":
			return [["farm", GameLanguage.t("Open the map (bottom left) and travel to the farm.")],
				["shop", GameLanguage.t("Buy rice seedlings at Tama's farm store.")],
				["rice", GameLanguage.t("Click a rice paddy (the flooded squares) to plant them: paddies need no hoe.")]]
		"harvest":
			return [["farm", GameLanguage.t("Open the map (bottom left) and travel to the farm.")],
				["clock", GameLanguage.t("Wait until a crop's picture bounces over its field.")],
				["sickle", GameLanguage.t("Tap a ready field and take the sickle, then move over the ready fields.")],
				["storehouse", GameLanguage.t("The harvest goes to your storehouse.")]]
		"build_chicken_coop":
			return [["farm", GameLanguage.t("Open the map (bottom left) and travel to the farm.")],
				["egg", GameLanguage.t("Tap the empty coop plot beside the fields and build it.")],
				["coin", GameLanguage.t("It costs coins: sell goods at the market to earn them.")]]
		"stock":
			return [["market", GameLanguage.t("Open the map (bottom left) and travel to the market.")],
				["shop", GameLanguage.t("Tap a stall and choose goods to put on its shelves.")],
				["storehouse", GameLanguage.t("Goods come from your storehouse: grow and make them at the farm.")]]
		"sell", "collect":
			return [["shop", GameLanguage.t("Put goods on your stalls' shelves.")],
				["person", GameLanguage.t("Customers walk by and buy what they like.")],
				["coin", GameLanguage.t("Coins come in by themselves; some customers ask for a thing: tap them to give it.")]]
		"sell_night":
			return [["shop", GameLanguage.t("Keep your stalls stocked into the evening.")],
				["kokorozuke", GameLanguage.t("Customers sometimes leave kokorozuke, a tip: rarer guests and night spirits more often.")],
				["lantern", GameLanguage.t("Lanterns bring more of them.")]]
		"upgrade":
			return [["market", GameLanguage.t("Open the map (bottom left) and travel to the market.")],
				["shop", GameLanguage.t("Tap a stall and choose Upgrade.")],
				["star", GameLanguage.t("Bigger stalls hold more and sell faster.")]]
		"buy_decor", "place_decor":
			return [["build", GameLanguage.t("Tap Build (G) on the dock.")],
				["lantern", GameLanguage.t("Pick a decoration from the catalogue.")],
				["build", GameLanguage.t("Move it where you like and click to place it.")]]
		"place_lantern":
			return [["build", GameLanguage.t("Tap Build (G) on the dock.")],
				["lantern", GameLanguage.t("Open the lanterns tab and pick one.")],
				["build", GameLanguage.t("Click to place it; lanterns glow at night and bring spirits.")]]
		"build_home":
			return [["build", GameLanguage.t("Tap Build (G) on the dock.")],
				["home", GameLanguage.t("Open the homes tab and pick a home.")],
				["build", GameLanguage.t("Click where you want it: it stands on its own, no lot needed.")]]
		"build_shop", "build_sweets_store", "build_tea_store":
			return [["build", GameLanguage.t("Tap Build (G) on the dock.")],
				["shop", GameLanguage.t("Open the shops tab and pick the shop.")],
				["build", GameLanguage.t("Click where you want it, then stock its shelves.")]]
		"build_attraction":
			return [["build", GameLanguage.t("Tap Build (G) on the dock.")],
				["lantern", GameLanguage.t("Pick anything tagged Attraction: the Inari shrine, the bathhouse, the inn or the rest pavilion (Services), a small shrine, a jizō, a well or a koi pond (Decorations), or a charm, fortune, mask or goldfish stall.")],
				["build", GameLanguage.t("Place it: every attraction standing in the town counts, and raises its atmosphere.")]]
		"resident", "residents":
			return [["home", GameLanguage.t("Build homes: each gives room for new residents.")],
				["person", GameLanguage.t("New residents move in by themselves when there is room.")],
				["lantern", GameLanguage.t("A nicer town (atmosphere) draws them sooner.")]]
		"atmosphere":
			return [["lantern", GameLanguage.t("Every decoration and attraction adds atmosphere.")],
				["build", GameLanguage.t("Tap Build (G): lanterns, gardens, shrines, sets.")],
				["star", GameLanguage.t("Sets of matching decorations give a bonus.")]]
		"order":
			return [["orders", GameLanguage.t("Tap Orders on the dock to see the merchant boat's orders.")],
				["storehouse", GameLanguage.t("Have the goods it asks for in your storehouse.")],
				["coin", GameLanguage.t("Tap Fill: you get coins and experience.")]]
		"meet":
			return [["person", GameLanguage.t("Keep the market open and stocked.")],
				["lantern", GameLanguage.t("Customers come more often for the decorations they like.")]]
		"level":
			return [["star", GameLanguage.t("Everything you do gives experience: growing, making, selling, orders.")],
				["orders", GameLanguage.t("Merchant boat orders give the most.")],
				["lantern", GameLanguage.t("Each new level opens new crops, shops and decorations.")]]
	return [["goals", GameLanguage.t("Keep playing: grow at the farm, sell at the market.")]]
