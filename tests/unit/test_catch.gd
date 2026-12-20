extends "res://tests/test_case.gd"
## D512: a woods animal runs and hides when touched, is caught after a few tries (or gets away), and once caught is kept
## as a pet or sold.

var clock: FixedUtcClock
var game: GameState
var backend: LocalBackend


func _setup() -> void:
	clock = FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.level = 10
	game.coins = 1000
	var rules := MarketRules.new(game)
	backend = LocalBackend.new()
	rules.register(backend)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


func _animal_spot() -> String:
	var layout := load(ForestBase.LAYOUT) as PlaceLayout
	for i: int in layout.pieces.size():
		if layout.pieces[i].kind == PlacePiece.Kind.GATHER and MarketRules.group_of(layout.pieces[i]) == "animal":
			return "gather:forest:%d" % i
	return ""


func test_chase_catch_keep_and_sell() -> void:
	_setup()
	var spot: String = _animal_spot()
	assert_false(spot.is_empty(), "an animal spot in the woods")
	assert_eq(_ask(&"chase", {"spot": spot}).error, &"needs_tool_trap", "the trap first")
	game.farm_items["tool_trap"] = 400
	var uses: int = MarketRules.tool_uses(game, "tool_trap")
	var caught: int = 0
	var fled: int = 0
	var escaped: int = 0
	for k: int in 200:
		clock.time += 30000
		var r: BackendResult = _ask(&"chase", {"spot": spot})
		assert_true(r.accepted, "a try (%s)" % r.error)
		if r.data.has("caught"):
			caught += 1
		elif r.data.has("escaped"):
			escaped += 1
		else:
			fled += 1
			assert_eq(int(game.chases[spot]), int(r.data.tries), "it hid: the tries counted")
	assert_true(caught > 30 and fled > 30 and escaped > 3, "caught %d, ran %d, got away %d" % [caught, fled, escaped])
	assert_eq(MarketRules.tool_uses(game, "tool_trap"), uses - 200, "D1176: every try used the trap once")
	assert_false(CatchRules.uses_meter(spot), "D1342: the forest's animals keep their chance, no meter")
	assert_eq(CatchRules.catch_chance(game, 0, true), 0.0, "D1178: an animal is never caught at its first try")
	assert_true(CatchRules.catch_chance(game, 1, true) < CatchRules.catch_chance(game, 1), "D1178: animals are harder than bugs")
	assert_eq(game.catches.size(), caught, "each caught one waits for a choice")
	var first: String = String(game.catches[0])
	var kept: BackendResult = _ask(&"keep_catch", {"find": first})
	assert_true(kept.accepted and game.pets.has(String(kept.data.pet)), "kept as a pet")
	var coins: int = game.coins
	var sold: BackendResult = _ask(&"sell_catch", {"find": String(game.catches[0])})
	assert_true(sold.accepted and game.coins == coins + int(sold.data.paid), "sold for coins")
	assert_true(int(sold.data.paid) >= 120 and int(sold.data.kokoro) >= 2, "D1182: more coins, and kokorozuke too")
	var pet_id: String = String(kept.data.pet)
	assert_eq(_ask(&"release_pet", {"pet": "a04_cat"}).error, &"bad_request", "D1182: the farm's cat stays")
	assert_true(_ask(&"release_pet", {"pet": pet_id}).accepted and not game.pets.has(pet_id), "D1182: released to the wild")
	game.free()


## D513: a kept animal is fed a crop, petted for hearts, and, fed lately, its day's first pat brings a material.
func test_pet_fed_petted_and_gifts() -> void:
	_setup()
	game.catches.append("wild_hare")
	var kept: BackendResult = _ask(&"keep_catch", {"find": "wild_hare"})
	var id: String = String(kept.data.pet)
	assert_eq(_ask(&"feed_pet", {"pet": id, "item": "daikon"}).error, &"no_food", "nothing to feed it")
	game.add_item(&"daikon", 2)
	assert_true(_ask(&"feed_pet", {"pet": id, "item": "daikon"}).accepted, "fed a daikon")
	assert_eq(game.count(&"daikon"), 1, "one eaten")
	var again: BackendResult = _ask(&"feed_pet", {"pet": id, "item": "daikon"})  # (D1051: a feeding cooldown)
	assert_true(again.error == &"too_soon" and int(again.data.left) > 0, "full: not again at once")
	assert_eq(game.count(&"daikon"), 1, "nothing eaten while full")
	assert_true(_ask(&"feed_pet", {"pet": "a04_cat", "item": "daikon"}).accepted, "the farm's cat eats too")
	game.add_item(&"daikon", 1)
	var pat: BackendResult = _ask(&"pet", {"pet": id})
	assert_true(pat.accepted and int(pat.data.hearts) >= 2, "petted: a heart")
	assert_true(pat.data.has("gift") and String(pat.data.gift.kind) == "item", "fed lately: a material")
	assert_eq(_ask(&"pet", {"pet": id}).error, &"too_soon", "a rest between pats")
	clock.time += 86400
	var hungry: BackendResult = _ask(&"pet", {"pet": id})
	assert_true(hungry.accepted and not hungry.data.has("gift"), "hungry: no gift")
	game.free()


## D514: a trap at the woods' lake: set with a trap, checked after its time: sometimes empty, else an animal (to keep or
## sell) or what the water gives.
func test_wild_traps_at_the_lake() -> void:
	_setup()
	var spot: String = WildTrapRules.key("forest", 0)
	assert_eq(_ask(&"set_wild_trap", {"spot": spot}).error, &"needs_tool_trap", "a trap first")
	game.farm_items["tool_trap"] = 300
	var empty: int = 0
	var animals: int = 0
	var goods: int = 0
	for k: int in 120:
		assert_true(_ask(&"set_wild_trap", {"spot": spot}).accepted, "set")
		assert_eq(_ask(&"check_wild_trap", {"spot": spot}).error, &"not_ready", "not yet")
		clock.time += WildTrapRules.TRAP_SECONDS + 1
		var r: BackendResult = _ask(&"check_wild_trap", {"spot": spot})
		assert_true(r.accepted, "checked")
		if r.data.has("empty"):
			empty += 1
		elif r.data.has("find"):
			animals += 1
		else:
			goods += 1
	assert_true(empty > 20 and animals > 5 and goods > 30, "empty %d, animals %d, goods %d" % [empty, animals, goods])
	assert_eq(_ask(&"set_wild_trap", {"spot": "wtrap:forest:9"}).error, &"bad_request", "only its three spots")
	game.free()


## D517: at the temple, kokorozuke buy a wish for exactly the thing chosen; three a day; never what is not open yet.
func test_wishes_at_the_temple() -> void:
	_setup()
	game.kokorozuke = 1000
	var item: ItemData = game.items.get(&"daikon") as ItemData
	var r: BackendResult = _ask(&"make_wish", {"item": "daikon", "count": 4})
	assert_true(r.accepted, "a wish (%s)" % r.error)
	assert_eq(game.count(&"daikon"), 4, "exactly what was wished for")
	assert_eq(game.kokorozuke, 1000 - WishRules.price(item) * 4, "paid in kokorozuke")
	assert_true(_ask(&"make_wish", {"item": "daikon", "count": 1}).accepted and _ask(&"make_wish", {"item": "daikon", "count": 1}).accepted, "three a day")
	assert_eq(_ask(&"make_wish", {"item": "daikon", "count": 1}).error, &"no_wishes_left", "not a fourth")
	clock.time += 86400
	assert_eq(WishRules.wishes_left(game), WishRules.WISHES_A_DAY, "three again tomorrow")
	assert_eq(_ask(&"make_wish", {"item": "daikon", "count": 11}).error, &"bad_request", "ten at most")
	game.level = 1
	var later: ItemData = null
	for it: ItemData in game.items.values():
		if it.unlock_level > 1 and it.kind in WishRules.KINDS and not it.rare and it.price > 0:
			later = it
	assert_eq(_ask(&"make_wish", {"item": String(later.id), "count": 1}).error, &"bad_request", "not before its level")
	game.free()


## D518: a kept pet can be given its own name (16 letters at most; empty gives back its kind's name).
func test_pet_name() -> void:
	_setup()
	game.catches.append("squirrel")
	var id: String = String(_ask(&"keep_catch", {"find": "squirrel"}).data.pet)
	assert_true(_ask(&"rename_pet", {"pet": id, "name": "  Kuri  "}).accepted, "named")
	assert_eq(String(game.pets[id].name), "Kuri", "its name, trimmed")
	assert_eq(_ask(&"rename_pet", {"pet": id, "name": "A name far too long here"}).error, &"too_long", "16 letters at most")
	assert_true(_ask(&"rename_pet", {"pet": id, "name": ""}).accepted and not game.pets[id].has("name"), "back to its kind's name")
	game.free()


## D1338: a mountain animal is caught by a meter, no luck: each click (one trap use) adds 100 / (4 + tier) percent; it
## never gets away; left alone it falls back to 0.
func test_a_mountain_animal_fills_a_meter() -> void:
	_setup()
	var layout := load(MountainBase.MOUNTAIN_LAYOUT) as PlaceLayout
	var spot: String = ""
	for i: int in layout.pieces.size():
		if layout.pieces[i].kind == PlacePiece.Kind.GATHER and MarketRules.forest_group(i, "mountain") == "animal":
			spot = "gather:mountain:%d" % i
			break
	assert_false(spot.is_empty(), "an animal on the mountain")
	assert_true(CatchRules.uses_meter(spot), "the mountain's use the meter")
	game.farm_items["tool_trap"] = 400
	var uses: int = MarketRules.tool_uses(game, "tool_trap")
	var find: ForestFindData = MarketRules.forest_find(game, spot)
	var need: int = CatchRules.METER_TRIES + int(find.tier)
	var caught: int = 0
	var clicks: int = 0
	for round_n: int in 3:
		for k: int in need:
			clock.time += 1
			var r: BackendResult = _ask(&"chase", {"spot": spot})
			clicks += 1
			assert_true(r.accepted, "a try (%s)" % r.error)
			assert_false(r.data.has("escaped"), "D1338: an animal never gets away")
			if k < need - 1:
				assert_true(r.data.has("fled"), "it runs and hides (%d of %d)" % [k + 1, need])
				assert_true(CatchRules.meter(game, spot) > 0.0, "the meter shows")
			else:
				assert_true(r.data.has("caught"), "caught at %d tries" % need)
				caught += 1
		clock.time += find.respawn_seconds + 10
		game.gather_wait.clear()
		game.gathered.clear()
	assert_eq(MarketRules.tool_uses(game, "tool_trap"), uses - clicks, "D1176: every try used the trap once")
	_ask(&"chase", {"spot": spot})
	var one: float = CatchRules.meter(game, spot)
	clock.time += 10
	assert_near(CatchRules.meter(game, spot), one - (10 - CatchRules.METER_REST) * CatchRules.METER_FALL, 0.01, "D1338: it falls slowly once left alone")
	clock.time += 3600
	assert_eq(CatchRules.meter(game, spot), 0.0, "back to 0")
	assert_true(_ask(&"chase", {"spot": spot}).data.has("fled"), "left too long: from the start again")
	assert_eq(game.catches.size(), caught, "each caught one waits for a choice")
	game.free()
