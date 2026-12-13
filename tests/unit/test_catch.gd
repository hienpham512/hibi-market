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
	game.farm_items["tool_trap"] = 50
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
	assert_eq(game.catches.size(), caught, "each caught one waits for a choice")
	var first: String = String(game.catches[0])
	var kept: BackendResult = _ask(&"keep_catch", {"find": first})
	assert_true(kept.accepted and game.pets.has(String(kept.data.pet)), "kept as a pet")
	var coins: int = game.coins
	var sold: BackendResult = _ask(&"sell_catch", {"find": String(game.catches[0])})
	assert_true(sold.accepted and game.coins == coins + int(sold.data.paid), "sold for coins")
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
	var pat: BackendResult = _ask(&"pet", {"pet": id})
	assert_true(pat.accepted and int(pat.data.hearts) >= 2, "petted: a heart")
	assert_true(pat.data.has("gift") and String(pat.data.gift.kind) == "item", "fed lately: a material")
	assert_eq(_ask(&"pet", {"pet": id}).error, &"too_soon", "a rest between pats")
	clock.time += 86400
	var hungry: BackendResult = _ask(&"pet", {"pet": id})
	assert_true(hungry.accepted and not hungry.data.has("gift"), "hungry: no gift")
	game.free()
