class_name GamePlay
extends Node
## The first playable's interactions (Milestone 2's core loop): a click on the land picks what is there and opens its
## panel (ActionPanel): a field (plant a crop, watch it grow, harvest), a workshop (start a recipe, collect), one of
## the market's three stores (stock its shelves from the storehouse), any other business (its level, upgrade); the
## storehouse and the shop from the HUD. Labels over fields, workshops and stores show what is going on, and the
## crops' leaves grow in. At the market, customers buy from the stores' shelves (MarketBase.customer_bought).
## Every grant or spend is a Backend request (MarketRules); success effects play only after it is accepted.

const CLICK_PIXELS: float = 7.0

var game: GameState
var hud: GameHud
var places: Places
var build: BuildMode
var catalog: DecorCatalog
var sounds: GameSounds
var goals: Array[GoalData] = []
var _tick: float = 0.0
var _press_at: Vector2 = Vector2.INF
var _labels: Dictionary = {}   # node -> Label3D
const LABEL_NEAR: float = 34.0
const LABEL_FAR: float = 48.0
var _crop_cards: Dictionary = {}  # field node -> Array[Node3D]


func place() -> PlaceBase:
	return places.places.get(places.current) as PlaceBase if places != null else null


func _ready() -> void:
	catalog = load("res://data/catalog/catalog.tres") as DecorCatalog
	hud.storehouse_pressed.connect(open_storehouse)
	hud.shop_pressed.connect(open_shop)
	hud.book_pressed.connect(func() -> void:
		var market := places.places.get(&"market") as MarketBase
		if market != null and market.menu != null:
			market.menu.open_book())
	hud.build_pressed.connect(func() -> void: build.toggle())
	game.levelled_up.connect(func(lv: int) -> void:
		hud.toast(tr("Market level %d!") % lv)
		_sound(&"fanfare"))
	hud.orders_pressed.connect(open_orders)
	for file: String in ResourceLoader.list_directory("res://data/goals"):
		var g := load("res://data/goals".path_join(file)) as GoalData
		if g != null:
			goals.append(g)
	goals.sort_custom(func(a: GoalData, b: GoalData) -> bool: return a.order < b.order)
	game.happened.connect(_on_happened)
	GameClock.period_changed.connect(_on_period)
	_show_goals()


## Dawn: the day's summary (sold, earned), then a new day's counts; night: the spirits come.
func _on_period(period: StringName) -> void:
	if period == &"dawn" and game.sold_today > 0:
		hud.toast(tr("A new day. Yesterday: %d sold, %d銭, %d狐火") % [game.sold_today, game.earned_today, game.fox_today])
		game.sold_today = 0
		game.earned_today = 0
		game.fox_today = 0
		_sound(&"bell")
	elif period == &"omagatoki":
		hud.toast(tr("Dusk: the lanterns are lit, the spirits will come to market soon."))
	elif period == &"night":
		hud.toast(tr("Night: spirits shop now and pay in kitsunebi."))


func _sound(id: StringName) -> void:
	if sounds != null:
		sounds.play(id)


# --- goals ------------------------------------------------------------------------------------------------------------

func _on_happened(kind: StringName, amount: int) -> void:
	for g: GoalData in goals:
		if g.kind != kind or game.goals_done.has(String(g.id)):
			continue
		var have: int = int(game.goal_progress.get(String(g.id), 0))
		game.goal_progress[String(g.id)] = maxi(have, amount) if kind == &"level" else have + amount
	_show_goals()


## The first three goals not yet claimed, on the HUD (claimable ones with their button).
func _show_goals() -> void:
	var shown: Array = []
	for g: GoalData in goals:
		if game.goals_done.has(String(g.id)):
			continue
		var have: int = mini(int(game.goal_progress.get(String(g.id), 0)), g.target)
		shown.append({"text": tr(g.text), "have": have, "target": g.target, "done": have >= g.target,
			"claim": func() -> void: _claim(g)})
		if shown.size() >= 3:
			break
	hud.show_goals(shown)


func _claim(g: GoalData) -> void:
	var r: BackendResult = await ask(&"claim_goal", {"goal": String(g.id)})
	if r.accepted:
		_sound(&"fanfare")
		var parts: PackedStringArray = []
		if int(r.data.coins) > 0:
			parts.append("+%d銭" % int(r.data.coins))
		if int(r.data.fox) > 0:
			parts.append("+%d狐火" % int(r.data.fox))
		hud.toast(tr("Goal complete!") + "  " + "  ".join(parts))
		_show_goals()


# --- the merchant boat's orders ---------------------------------------------------------------------------------------

func _refill_orders() -> void:
	if game.orders.size() >= 3 or game.now() < game.next_order_at:
		return
	var pool: Array[ItemData] = []
	for item: ItemData in game.items.values():
		if item.unlock_level <= game.level:
			pool.append(item)
	if pool.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var items: Dictionary = {}
	var value: int = 0
	for i: int in rng.randi_range(1, mini(3, 1 + game.level / 2)):
		var item: ItemData = pool[rng.randi() % pool.size()]
		var n: int = rng.randi_range(2, 4 + game.level) if item.kind == ItemData.Kind.CROP else rng.randi_range(1, 2 + game.level / 2)
		items[String(item.id)] = int(items.get(String(item.id), 0)) + n
		value += item.price * n
	game.orders.append({"id": "o%d" % rng.randi(), "items": items, "coins": int(value * 1.6) + 10,
		"xp": maxi(5, value / 4), "fox": rng.randi_range(1, 3) if rng.randf() < 0.35 else 0})
	game.next_order_at = game.now() + 20
	game.notify()


func _merchant_boat() -> Node3D:
	var market := place() as MarketBase
	if market == null or market.water_life == null:
		return null
	return market.water_life.boat("Merchant")


## A sign over the merchant boat while orders wait (click the boat for them).
func _boat_sign() -> void:
	var boat: Node3D = _merchant_boat()
	if boat == null:
		return
	var sign := boat.get_node_or_null("OrderSign") as Label3D
	if sign == null:
		sign = Label3D.new()
		sign.name = "OrderSign"
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.fixed_size = true
		sign.pixel_size = 0.0009
		sign.font_size = 30
		sign.outline_size = 10
		sign.modulate = Color(1.0, 0.92, 0.6)
		sign.outline_modulate = Color(0.25, 0.15, 0.08)
		sign.no_depth_test = true
		sign.position = Vector3(0, 4.0, 0)
		boat.add_child(sign)
	sign.text = tr("Orders") + " (%d)" % game.orders.size()
	sign.visible = not game.orders.is_empty()


func open_orders() -> void:
	hud.panel.open(tr("Merchant boat orders"), func(panel: ActionPanel) -> void:
		panel.line(tr("The merchant boat buys whole orders for a good price."), UiStyle.MUTED, 9)
		if game.orders.is_empty():
			panel.line(tr("No orders right now: the boat will bring new ones soon."))
		for o: Variant in game.orders:
			var order: Dictionary = o
			var parts: PackedStringArray = []
			var have: bool = true
			for item: Variant in order.items:
				var it: ItemData = game.items.get(StringName(item)) as ItemData
				parts.append("%s %d/%d" % [tr(it.display_name), game.count(StringName(item)), int(order.items[item])])
				have = have and game.count(StringName(item)) >= int(order.items[item])
			var reward := "%d銭" % int(order.coins) + (" + %d狐火" % int(order.fox) if int(order.fox) > 0 else "")
			panel.line(", ".join(parts))
			panel.button(tr("Fill the order: %s") % reward, func() -> void: _fill(order), have))


func _fill(order: Dictionary) -> void:
	var r: BackendResult = await ask(&"fill_order", {"order": String(order.id)})
	if r.accepted:
		_sound(&"bell")
		hud.toast(tr("Order filled!") + "  +%d銭" % int(r.data.coins))


## Helpers (store level 3 and up) restock the shelves from the storehouse on their own.
func _helpers_restock() -> void:
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.layout == null:
		return
	for slot: BuildingSlot in market.layout.buildings:
		if not slot.in_menu or slot.level < 3 or game.stock_total(slot.id) >= GameState.store_capacity(slot.level):
			continue
		for item: ItemData in game.items.values():
			if String(item.store) == String(slot.id) and game.count(item.id) > 0:
				await Backend.submit(BackendRequest.new(&"stock", {"store": String(slot.id), "item": String(item.id),
					"count": 99, "level": slot.level}))


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_press_at = mb.position
		return
	if _press_at == Vector2.INF or mb.position.distance_to(_press_at) > CLICK_PIXELS:
		_press_at = Vector2.INF
		return
	_press_at = Vector2.INF
	var p: PlaceBase = place()
	if p == null:
		return
	var point: Vector3 = p.ground_point(mb.position)
	if build.active:
		build.click(point)
		return
	var boat: Node3D = _merchant_boat()
	if boat != null and boat.visible and point != Vector3.INF and Vector2(point.x - boat.position.x, point.z - boat.position.z).length() < 5.0:
		open_orders()
		return
	var hit: Dictionary = p.pick_at(point, true)
	if hit.is_empty():
		hud.panel.hide_panel()
		return
	if hit.type == "piece":
		var piece: PlacePiece = hit.piece
		if piece.kind == PlacePiece.Kind.FIELD or piece.kind == PlacePiece.Kind.PADDY:
			open_field(p, int(hit.index), piece)
		return
	var slot: BuildingSlot = hit.slot
	if p is FarmBase:
		open_workshop(p, slot)
	elif slot.in_menu:
		open_store(p, slot)
	else:
		open_business(p, slot)


# --- requests -------------------------------------------------------------------------------------------------------

func ask(action: StringName, payload: Dictionary) -> BackendResult:
	var result: BackendResult = await Backend.submit(BackendRequest.new(action, payload))
	if not result.accepted:
		hud.toast(_reason(result.error))
	return result


func _reason(error: StringName) -> String:
	match error:
		&"not_enough_coins", &"not_enough":
			return tr("Not enough money yet.")
		&"missing_ingredients":
			return tr("Missing ingredients in the storehouse.")
		&"locked":
			return tr("Unlocks at a higher market level.")
		&"no_space_or_goods":
			return tr("No room on the shelves, or nothing to stock.")
		&"max_level":
			return tr("Already at its highest level.")
	return tr("Not possible right now.")


# --- the farm -------------------------------------------------------------------------------------------------------

static func field_key(index: int) -> String:
	return "farm:%d" % index


func open_field(p: PlaceBase, index: int, piece: PlacePiece) -> void:
	var key := field_key(index)
	var paddy: bool = piece.kind == PlacePiece.Kind.PADDY
	hud.panel.open(tr("Rice paddy") if paddy else tr("Field"), func(panel: ActionPanel) -> void:
		var g: float = MarketRules.growth(game, key)
		if g < 0.0:
			panel.line(tr("Choose a crop to plant:"))
			var entries: Array = []
			for item: ItemData in _sorted_items(ItemData.Kind.CROP):
				if item.paddy != paddy:
					continue
				var label: String = "%s  %d銭  %s" % [tr(item.display_name), item.seed_cost, _time(item.grow_seconds)]
				if item.unlock_level > game.level:
					label = "%s  (Lv %d)" % [tr(item.display_name), item.unlock_level]
				entries.append([label, func() -> void: _plant(p, index, item, paddy),
					item.unlock_level <= game.level and game.coins >= item.seed_cost])
			panel.buttons(entries)
		else:
			var crop: ItemData = game.items.get(StringName(game.fields[key].crop)) as ItemData
			if g < 1.0:
				var left: int = int(ceil((1.0 - g) * crop.grow_seconds))
				panel.line(tr("%s is growing.") % tr(crop.display_name))
				panel.bar(g, _time(left))
			else:
				panel.line(tr("%s is ready!") % tr(crop.display_name))
				panel.button(tr("Harvest"), func() -> void: _harvest(p, index)))


func _plant(p: PlaceBase, index: int, crop: ItemData, paddy: bool) -> void:
	var r: BackendResult = await ask(&"plant", {"field": field_key(index), "crop": String(crop.id), "paddy": paddy})
	if r.accepted:
		p.float_text(p.piece_nodes[index].position + Vector3(0, 1.0, 0), "-%d銭" % crop.seed_cost, Color(0.95, 0.85, 0.7))


func _harvest(p: PlaceBase, index: int) -> void:
	var r: BackendResult = await ask(&"harvest", {"field": field_key(index)})
	if r.accepted:
		var item: ItemData = game.items.get(StringName(r.data.item)) as ItemData
		p.float_text(p.piece_nodes[index].position + Vector3(0, 1.0, 0), "+%d %s" % [int(r.data.count), tr(item.display_name)])
		_sound(&"pop")


func open_workshop(p: PlaceBase, slot: BuildingSlot) -> void:
	var ws := String(slot.id)
	hud.panel.open(tr(slot.display_name), func(panel: ActionPanel) -> void:
		panel.line(tr("Level %d") % slot.level, UiStyle.MUTED, 9)
		var prog: float = MarketRules.craft_progress(game, ws)
		if prog >= 0.0:
			var recipe: RecipeData = game.recipes.get(StringName(game.crafting[ws].recipe)) as RecipeData
			var name := tr((game.items.get(recipe.output) as ItemData).display_name)
			if prog < 1.0:
				panel.line(tr("Making %s…") % name)
				panel.bar(prog, _time(int(ceil((1.0 - prog) * float(game.crafting[ws].seconds)))))
			else:
				panel.line(tr("%s is ready!") % name)
				panel.button(tr("Collect"), func() -> void: _collect(p, slot))
		else:
			panel.line(tr("Choose what to make:"))
			for recipe: RecipeData in _recipes_for(ws):
				var out: ItemData = game.items.get(recipe.output) as ItemData
				var need: PackedStringArray = []
				var have: bool = true
				for item: Variant in recipe.inputs:
					var it: ItemData = game.items.get(StringName(item)) as ItemData
					need.append("%d %s (%d)" % [int(recipe.inputs[item]), tr(it.display_name), game.count(StringName(item))])
					have = have and game.count(StringName(item)) >= int(recipe.inputs[item])
				var locked: bool = recipe.unlock_level > game.level
				var label := "%s ← %s  %s" % [tr(out.display_name), ", ".join(need), _time(MarketRules.craft_seconds(recipe, slot.level))]
				if locked:
					label = "%s  (Lv %d)" % [tr(out.display_name), recipe.unlock_level]
				panel.button(label, func() -> void: _craft(p, slot, recipe), have and not locked)
		_upgrade_button(panel, p, slot))


func _craft(p: PlaceBase, slot: BuildingSlot, recipe: RecipeData) -> void:
	await ask(&"craft", {"workshop": String(slot.id), "recipe": String(recipe.id), "level": slot.level})


func _collect(p: PlaceBase, slot: BuildingSlot) -> void:
	var r: BackendResult = await ask(&"collect", {"workshop": String(slot.id)})
	if r.accepted:
		var item: ItemData = game.items.get(StringName(r.data.item)) as ItemData
		p.float_text((p.building_nodes[slot.id] as Node3D).position + Vector3(0, 3.0, 0), "+%d %s" % [int(r.data.count), tr(item.display_name)])
		_sound(&"pop")


# --- the market -----------------------------------------------------------------------------------------------------

func open_store(p: PlaceBase, slot: BuildingSlot) -> void:
	var store := String(slot.id)
	hud.panel.open(tr(slot.display_name), func(panel: ActionPanel) -> void:
		var cap: int = GameState.store_capacity(slot.level)
		panel.line(tr("Level %d · shelves %d / %d") % [slot.level, game.stock_total(slot.id), cap], UiStyle.MUTED, 9)
		var shelf: Dictionary = game.stock.get(store, {})
		if shelf.is_empty():
			panel.line(tr("The shelves are empty: customers leave without buying."))
		else:
			var parts: PackedStringArray = []
			for key: String in shelf:
				parts.append("%s × %d" % [tr((game.items.get(StringName(key)) as ItemData).display_name), int(shelf[key])])
			panel.line(tr("On sale: ") + ", ".join(parts))
		var entries: Array = []
		for item: ItemData in _sorted_items(-1):
			if String(item.store) != store or game.count(item.id) <= 0:
				continue
			entries.append([tr("Stock %s (%d)") % [tr(item.display_name), game.count(item.id)],
				func() -> void: _stock(slot, item), game.stock_total(slot.id) < cap])
		if entries.is_empty():
			panel.line(tr("Nothing for this store in the storehouse: grow or make some at the farm."), UiStyle.MUTED, 9)
		else:
			panel.buttons(entries)
		var setting: int = int(game.prices.get(store, 0))
		panel.line(tr("Prices:") + " " + [tr("cheap (more buy)"), tr("normal"), tr("dear (more each)")][setting + 1], UiStyle.MUTED, 9)
		panel.buttons([[tr("Cheap"), func() -> void: ask(&"set_price", {"store": store, "setting": -1}), setting != -1],
			[tr("Normal"), func() -> void: ask(&"set_price", {"store": store, "setting": 0}), setting != 0],
			[tr("Dear"), func() -> void: ask(&"set_price", {"store": store, "setting": 1}), setting != 1]])
		if slot.level >= 3:
			panel.line(tr("A helper restocks these shelves from the storehouse."), UiStyle.MUTED, 9)
		else:
			panel.line(tr("At level 3 a helper restocks the shelves for you."), UiStyle.MUTED, 9)
		_upgrade_button(panel, p, slot))


func _stock(slot: BuildingSlot, item: ItemData) -> void:
	await ask(&"stock", {"store": String(slot.id), "item": String(item.id), "count": 99, "level": slot.level})


func open_business(p: PlaceBase, slot: BuildingSlot) -> void:
	hud.panel.open(business_name(slot), func(panel: ActionPanel) -> void:
		panel.line(tr("Level %d") % slot.level, UiStyle.MUTED, 9)
		panel.line(tr("Its visitors leave you a little money; higher levels earn more and look grander."))
		_upgrade_button(panel, p, slot))


func business_name(slot: BuildingSlot) -> String:
	var base := String(slot.id)
	var cut: int = base.rfind("_")
	if cut > 0 and base.substr(cut + 1).is_valid_int():
		base = base.substr(0, cut)
	if base.begins_with("player_"):
		base = base.trim_prefix("player_")
		cut = base.rfind("_")
		if cut > 0 and base.substr(cut + 1).is_valid_int():
			base = base.substr(0, cut)
	var e: Dictionary = catalog.entry(base) if catalog != null else {}
	return tr(String(e.get("name", base.capitalize())))


func _upgrade_button(panel: ActionPanel, p: PlaceBase, slot: BuildingSlot) -> void:
	if slot.level >= slot.levels.size():
		panel.line(tr("Highest level."), UiStyle.MUTED, 9)
		return
	var cost: Dictionary = GameState.upgrade_cost(slot.level)
	var label := tr("Upgrade to level %d: %d銭") % [slot.level + 1, int(cost.coins)]
	if int(cost.fox) > 0:
		label += " + %d狐火" % int(cost.fox)
	panel.button(label, func() -> void: _upgrade(p, slot), game.coins >= int(cost.coins) and game.fox >= int(cost.fox))


func _upgrade(p: PlaceBase, slot: BuildingSlot) -> void:
	var r: BackendResult = await ask(&"upgrade", {"key": "%s:%s" % [p.place_id, slot.id], "level": slot.level,
		"max": slot.levels.size()})
	if r.accepted:
		p.set_building_level(slot.id, slot.level + 1)  # (the light moment plays here: after the accepted answer)
		hud.toast(tr("Upgraded!"))
		_sound(&"chime")


## A customer finished buying at a building (MarketVisitors): one of the three stores sells from its shelf; any other
## business earns a little.
func customer_bought(p: MarketBase, slot: BuildingSlot, profile: CustomerProfile, c: MarketCharacter) -> void:
	var night: bool = p.is_night()
	var spend: float = profile.tier.spend_multiplier if profile != null and profile.tier != null else 1.0
	var r: BackendResult
	if slot.in_menu:
		var setting: int = int(game.prices.get(String(slot.id), 0))
		if game.stock_total(slot.id) <= 0 or randf() > MarketRules.PRICE_BUY_CHANCE[setting + 1]:
			p.float_text(c.position + Vector3(0, 1.6, 0), "…", Color(0.8, 0.8, 0.8))
			return
		r = await Backend.submit(BackendRequest.new(&"sell", {"store": String(slot.id), "night": night, "spend": spend}))
	else:
		r = await Backend.submit(BackendRequest.new(&"tip", {"night": night, "spend": spend, "level": slot.level}))
	if r.accepted and is_instance_valid(c):
		_sound(&"coin")
		var paid: int = int(r.data.paid)
		p.float_text(c.position + Vector3(0, 1.7, 0), ("+%d狐火" if night else "+%d銭") % paid,
			Color(0.7, 0.85, 1.0) if night else Color(1.0, 0.9, 0.5))


# --- the storehouse and the shop ------------------------------------------------------------------------------------

func open_storehouse() -> void:
	hud.panel.open(tr("Storehouse"), func(panel: ActionPanel) -> void:
		if game.storehouse.is_empty():
			panel.line(tr("Empty. Plant crops on the farm's fields, then make products in the workshops."))
		var parts: PackedStringArray = []
		for item: ItemData in _sorted_items(-1):
			if game.count(item.id) > 0:
				parts.append("%s × %d" % [tr(item.display_name), game.count(item.id)])
		if not parts.is_empty():
			panel.line(", ".join(parts))
		if not game.decor_owned.is_empty():
			panel.line(tr("Decorations to place:"), UiStyle.MUTED, 9)
			var entries: Array = []
			for key: String in game.decor_owned:
				var e: Dictionary = _entry_for_key(key)
				if e.is_empty():
					continue
				entries.append(["%s × %d" % [tr(String(e.name)), int(game.decor_owned[key])], func() -> void:
					hud.panel.hide_panel()
					build.start_placing(e)])
			panel.buttons(entries))


func open_shop() -> void:
	hud.panel.open(tr("Shop"), func(panel: ActionPanel) -> void:
		panel.line(tr("Decorations add atmosphere: more, and rarer, visitors come. New stalls earn from their visitors."), UiStyle.MUTED, 9)
		for kind: String in ["decor", "stall"]:
			var entries: Array = []
			for e: Dictionary in catalog.entries:
				if String(e.kind) != kind:
					continue
				var locked: bool = int(e.unlock) > game.level
				var label := "%s %d銭" % [tr(String(e.name)), int(e.cost)]
				if locked:
					label = "%s (Lv %d)" % [tr(String(e.name)), int(e.unlock)]
				entries.append([label, func() -> void: _buy(e), not locked and game.coins >= int(e.cost)])
			panel.line(tr("Decorations") if kind == "decor" else tr("Stalls"), UiStyle.TITLE, 10)
			panel.buttons(entries))


static func entry_key(e: Dictionary) -> String:
	return String(e.model) if String(e.kind) == "decor" else "stall:" + String(e.id)


func _entry_for_key(key: String) -> Dictionary:
	for e: Dictionary in catalog.entries:
		if entry_key(e) == key:
			return e
	return {}


func _buy(e: Dictionary) -> void:
	var r: BackendResult = await ask(&"buy_decor", {"model": entry_key(e), "cost": int(e.cost)})
	if r.accepted:
		hud.panel.hide_panel()
		build.start_placing(e)


# --- labels over things ------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 4.0
		_refill_orders()
		_helpers_restock()
		_boat_sign()
	var p: PlaceBase = place()
	if p == null or p.layout == null:
		return
	if p is FarmBase:
		for i: int in p.layout.pieces.size():
			var piece: PlacePiece = p.layout.pieces[i]
			if (piece.kind != PlacePiece.Kind.FIELD and piece.kind != PlacePiece.Kind.PADDY) or i >= p.piece_nodes.size():
				continue
			var node: Node3D = p.piece_nodes[i]
			if node == null:
				continue
			var g: float = MarketRules.growth(game, field_key(i))
			_grow_cards(node, g)
			var text := ""
			if g >= 1.0:
				text = tr("Ready!")
			elif g >= 0.0:
				var crop: ItemData = game.items.get(StringName(game.fields[field_key(i)].crop)) as ItemData
				text = "%s %s" % [tr(crop.display_name), _time(int(ceil((1.0 - g) * crop.grow_seconds)))]
			else:
				text = tr("Plant")
			_label(node, text, 1.1, g >= 1.0)
		for slot: BuildingSlot in p.layout.buildings:
			var node: Node3D = p.building_nodes.get(slot.id) as Node3D
			if node == null:
				continue
			var prog: float = MarketRules.craft_progress(game, String(slot.id))
			_label(node, tr("Ready!") if prog >= 1.0 else (_time(int(ceil((1.0 - prog) * float(game.crafting[String(slot.id)].seconds)))) if prog >= 0.0 else ""), 3.4, prog >= 1.0)
	else:
		for slot: BuildingSlot in p.layout.buildings:
			if not slot.in_menu:
				continue
			var node: Node3D = p.building_nodes.get(slot.id) as Node3D
			if node != null:
				var n: int = game.stock_total(slot.id)
				_label(node, tr("Sold out") if n == 0 else tr("Stock %d") % n, 3.6, n == 0)


func _label(node: Node3D, text: String, height: float, alert: bool) -> void:
	var label: Label3D = _labels.get(node) as Label3D
	if label == null or not is_instance_valid(label):
		label = Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.fixed_size = true  # (readable at any zoom)
		label.pixel_size = 0.0009
		label.font_size = 30
		label.outline_size = 10
		label.outline_modulate = Color(0.25, 0.14, 0.08)
		label.no_depth_test = true
		node.add_child(label)
		_labels[node] = label
	label.position = Vector3(0, height + (0.08 * sin(Time.get_ticks_msec() / 250.0) if alert else 0.0), 0)
	label.text = text
	label.modulate = Color(1.0, 0.85, 0.4) if alert else Color(1, 1, 1)
	# (near the camera's view centre only: far labels fade out instead of piling up across the town)
	var p: PlaceBase = place()
	var far: float = 0.0
	if p != null and p.camera != null:
		var cam: Camera3D = p.get_viewport().get_camera_3d()
		var d: float = cam.global_position.distance_to(node.global_position) if cam != null else 0.0
		far = smoothstep(LABEL_NEAR, LABEL_FAR, d)
	label.modulate.a = 1.0 - far
	label.outline_modulate.a = 1.0 - far
	label.visible = not text.is_empty() and far < 0.99


## The crop cards in a field grow with the crop (hidden when empty).
func _grow_cards(node: Node3D, g: float) -> void:
	if not _crop_cards.has(node):
		var cards: Array[Node3D] = []
		for c: Node in node.find_children("*", "Node3D", true, false):
			var n := String(c.name)
			if (n.begins_with("Daikon") or n.begins_with("Rice")) and c is MeshInstance3D:
				cards.append(c as Node3D)
		_crop_cards[node] = cards
	for c: Node3D in _crop_cards[node]:
		c.visible = g >= 0.0
		if g >= 0.0:
			var s: float = lerpf(0.25, 1.0, g)
			c.scale = Vector3(s, s, s)


# --- helpers -----------------------------------------------------------------------------------------------------------

func _sorted_items(kind: int) -> Array[ItemData]:
	var out: Array[ItemData] = []
	for item: ItemData in game.items.values():
		if kind < 0 or int(item.kind) == kind:
			out.append(item)
	out.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		return a.unlock_level < b.unlock_level if a.unlock_level != b.unlock_level else a.price < b.price)
	return out


func _recipes_for(ws: String) -> Array[RecipeData]:
	var out: Array[RecipeData] = []
	for r: RecipeData in game.recipes.values():
		if String(r.workshop) == ws:
			out.append(r)
	out.sort_custom(func(a: RecipeData, b: RecipeData) -> bool: return a.unlock_level < b.unlock_level)
	return out


static func _time(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]
