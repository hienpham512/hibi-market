class_name DevAccount
extends Node
## D557 (the owner: "an option on entering the game, a dev account, only in dev, above Continue: full farm factories,
## animal pens, every stall, store and restaurant, everything, so I can test; full staff, full helpers; +99999 coins
## and night coins"). Debug builds only (TitleOverlay shows it then). Its own save folder, so the player's game is
## never touched. Built the first time through the game's own requests (the rules check each), then saved; the game
## then reloads on it. "Dev account (fresh)" deletes it and builds it again.

const SAVE_DIR: String = "user://dev_saves/"
const COINS: int = 99999
const NIGHT_COINS: int = 99999
const STOCK_EACH: int = 60  # (every good and material in the storehouse)
## The kinds of market pieces that sell (one of each is built).
const SELLING: Array[int] = [BuildPieceData.Category.STALL, BuildPieceData.Category.STORE, BuildPieceData.Category.RESTAURANT]

## Playing the dev account (set by the title's button; cleared on the way back to the title).
static var active: bool = false

var places: Places
var _log: Array[String] = []


## Builds everything on the (new) dev save, saves it; true when done.
func run(on: Places) -> bool:
	places = on
	var game: GameState = places.game
	game.tutorial_active = false
	game.tutorial_step = -1
	for ch: int in 60:  # (no story scenes on a test account)
		if not game.story_seen.has(ch):
			game.story_seen.append(ch)
	game.level = _top_level(game)
	game.coins = 100000000  # (enough for every purchase below; set to COINS at the end)
	for id: String in MarketRules.WATERS:
		await _ask(&"open_water", {"water": id})
	game.storehouse_level = 30  # (room for everything)
	for item: Variant in game.items:
		game.storehouse[String(item)] = STOCK_EACH
	game.storehouse["land_deed"] = 200
	# the farm: every building and pen, all its land and paddies
	for id: Variant in MarketRules.FARM_BUILD.keys():
		if not String(id).contains("#") and not game.farm_built.has(String(id)):
			await _ask(&"build_farm", {"id": String(id)})
	for area: Variant in FarmLandRules.AREAS:  # (the east and south meadows: room for the buildings)
		await _ask(&"buy_farm_area", {"area": String(area)})
	_lay_out_farm(game)
	for i: int in 40:
		if not await _ask(&"buy_land", {}, false):
			break
	for i: int in 40:
		if not await _ask(&"buy_paddy", {}, false):
			break
	# the market: all its land, then one of every stall, store and restaurant
	for pass_i: int in 3:  # (some plots open only after others: a few passes)
		for id: Variant in MarketGrid.PLOTS:
			if not game.land_plots.has(String(id)):
				await _ask(&"buy_plot", {"plot": String(id)}, pass_i == 2)
	var centre: Vector2i = _market_centre(game)
	for p: Variant in game.market_pieces:  # (the shops already there count as taken)
		var pd: BuildPieceData = MarketGrid.piece_data(StringName(String((p as Dictionary).get("id", ""))))
		if pd != null and SELLING.has(int(pd.category)):
			_shop_spots.append(Vector2i(int(p.get("x", 0)), int(p.get("z", 0))))
	for d: BuildPieceData in MarketGrid.all_pieces():
		if SELLING.has(int(d.category)) and not d.fixed:
			if not await _place_near(d, centre, 60):
				_log.append("no room for " + String(d.id))
	await _upgrade_shops(game)
	# the staff: one of every kind; the sellers to the shops (one by day, one by night), the helpers to the farm's jobs
	for d: Variant in game.staff_types.values():
		await _ask(&"hire_staff", {"who": String((d as StaffData).id)})
	_assign_staff(game)
	await _assign_pending()
	game.coins = COINS
	game.fox = NIGHT_COINS
	game.save_game()
	print("DEV account built. ", "; ".join(_log) if not _log.is_empty() else "everything placed")
	return true


## D557 (the owner: "all in one place on the farm"): every farm building set out on its own spot, 10 m apart, over the
## meadows (then the base land's free edge), never on water; the craft table keeps its place.
const FARM_SPACING: float = 10.0


func _lay_out_farm(game: GameState) -> void:
	var spots: Array[Vector2] = []
	for area: Variant in FarmLandRules.AREAS:
		var r: Rect2 = FarmLandRules.AREAS[area][0]
		var x: float = r.position.x + 5.0
		while x < r.end.x - 4.0:
			var z: float = r.position.y + 5.0
			while z < r.end.y - 4.0:
				spots.append(Vector2(x, z))
				z += FARM_SPACING
			x += FARM_SPACING
	for z: float in [-26.0, 16.0, 26.0]:  # (the base land's edges, clear of the fields and the house)
		for x: float in [-36.0, -26.0, -16.0, -6.0, 4.0]:
			spots.append(Vector2(x, z))
	var farm := places.places.get(&"farm") as PlaceBase
	var edits: Dictionary = game.place_edits(&"farm")
	var taken: Array[Vector2] = []
	for id: Variant in edits.buildings:
		var v: Array = edits.buildings[id]
		taken.append(Vector2(float(v[0]), float(v[1])))
	var ids: Array = game.farm_built.keys()
	ids.sort()
	for id: Variant in ids:
		if String(id) == "craft_table" or edits.buildings.has(String(id)):
			continue
		for i: int in spots.size():
			var at: Vector2 = spots[i]
			if farm != null and farm.terrain != null and farm.terrain.height(at.x, at.y) < LookDev.WATER_LEVEL + 0.3:
				continue
			if taken.any(func(t: Vector2) -> bool: return t.distance_to(at) < FARM_SPACING - 1.0):
				continue
			edits.buildings[String(id)] = [at.x, at.y, 0.0]
			taken.append(at)
			spots.remove_at(i)
			break


## D564: every shop raised to its top level (the materials given first), to test the biggest models.
func _upgrade_shops(game: GameState) -> void:
	for lvl: int in 4:
		for id: Variant in Materials.upgrade_items(lvl + 1):
			game.storehouse[String(id)] = 999
	for p: Variant in game.market_pieces.duplicate():
		var d: BuildPieceData = MarketGrid.piece_data(StringName(String((p as Dictionary).get("id", ""))))
		if d == null or not SELLING.has(int(d.category)):
			continue
		var key: String = "market:%s" % String(p.uid)
		for lvl: int in range(1, d.models.size()):
			if not await _ask(&"upgrade", {"key": key, "level": lvl, "max": d.models.size()}):
				break


## The highest level anything opens at (so everything is open).
func _top_level(game: GameState) -> int:
	var top: int = game.level
	for d: Variant in game.staff_types.values():
		top = maxi(top, (d as StaffData).unlock_level)
	for d: BuildPieceData in MarketGrid.all_pieces():
		top = maxi(top, d.unlock_level)
	for id: Variant in MarketRules.FARM_BUILD:
		top = maxi(top, int(MarketRules.FARM_BUILD[id][1]))
	for r: Variant in game.recipes.values():
		top = maxi(top, (r as RecipeData).unlock_level)
	return top


## The middle of the market's built paths (where the shops gather), else the grid's middle.
func _market_centre(game: GameState) -> Vector2i:
	var sum := Vector2i.ZERO
	var n: int = 0
	for p: Variant in game.market_pieces:
		var d: BuildPieceData = MarketGrid.piece_data(StringName(String((p as Dictionary).get("id", ""))))
		if d != null and d.walkable:
			sum += Vector2i(int(p.get("x", 0)), int(p.get("z", 0)))
			n += 1
	return sum / n if n > 0 else MarketGrid.SIZE / 2


## The nearest spot round `near` the rules accept for `d` (facing a path), placed there.
## D557 (the owner: "all the stalls together in one place"): a spot at least SHOP_GAP cells from every shop already
## standing, so they spread out round the market's paths with room between them.
const SHOP_GAP: int = 5
var _shop_spots: Array[Vector2i] = []


func _place_near(d: BuildPieceData, near: Vector2i, radius: int) -> bool:
	var grid: MarketGrid = (places.game.rules as MarketRules).market_grid()
	for dist: int in radius:
		for dy: int in range(-dist, dist + 1):
			for dx: int in range(-dist, dist + 1):
				if maxi(absi(dx), absi(dy)) != dist:
					continue
				var at: Vector2i = near + Vector2i(dx, dy)
				if _shop_spots.any(func(o: Vector2i) -> bool: return maxi(absi(o.x - at.x), absi(o.y - at.y)) < SHOP_GAP):
					continue
				for t: int in 4:
					var why: StringName = grid.check(d, at, t)
					if why == &"" or why == &"no_path":  # (no path yet: the rules lay one to the road)
						if await _ask(&"place_piece", {"id": String(d.id), "x": at.x, "z": at.y, "turn": t}):
							_shop_spots.append(at)
							return true
	return false


var _pending: Array = []  # [who, job]


func _assign_staff(game: GameState) -> void:
	var shops: Array[String] = []
	for lot: Variant in game.lots:
		var t: TownBuildingData = game.lot_type(StringName(String(lot)))
		if t != null and t.kind == TownBuildingData.Kind.SHOP:
			shops.append(String(lot))
	var day_i: int = 0
	var night_i: int = 0
	var job_i: int = 0
	for who: Variant in game.staff:
		var d: StaffData = game.staff_type(String(who))
		if d == null or not d.fixed_job.is_empty():
			continue
		if d.role == StaffData.Role.SELLER:
			var night: bool = d.shift == "night"
			var i: int = night_i if night else day_i
			if i < shops.size():
				_pending.append([String(who), "store:" + shops[i]])
			if night:
				night_i += 1
			else:
				day_i += 1
		else:
			_pending.append([String(who), MarketRules.HELPER_JOBS[job_i % MarketRules.HELPER_JOBS.size()]])
			job_i += 1


func _assign_pending() -> void:
	for p: Array in _pending:
		await _ask(&"assign_staff", {"who": p[0], "job": p[1]})


## A request through the rules; a refusal is noted (and skipped).
func _ask(action: StringName, payload: Dictionary, note: bool = true) -> bool:
	var r: BackendResult = await Backend.submit(BackendRequest.new(action, payload))
	if not r.accepted and note:
		_log.append("%s %s: %s" % [action, payload, r.error])
	return r.accepted
