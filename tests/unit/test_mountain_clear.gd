extends "res://tests/test_case.gd"
## D772: the mountain's clearing: areas covered in objects, swings, the hidden chest, the rare animal, the next area with
## a Mountain permit from the town hall.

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
	game.level = 30
	game.coins = 100000
	game.fox = 100
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)
	for tool: String in ["tool_saw", "tool_pickaxe", "tool_sickle", "tool_shovel", "net", "tool_trap"]:
		game.farm_items[tool] = 999


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _ask(action: StringName, payload: Dictionary) -> BackendResult:
	return backend.submit(BackendRequest.new(action, payload))


## Clears an object by swinging (as a helper would, past the player's pace check).
func _clear(area: int, index: int) -> BackendResult:
	var r: BackendResult = null
	for k: int in 40:
		r = _ask(&"mountain_swing", {"area": area, "index": index, "swings": 9999, "by": "h"})
		if not r.accepted or bool(r.data.cleared):
			return r
	return r


func test_areas_and_objects() -> void:
	_setup()
	for a: int in 9:
		assert_true(MountainClear.objects(a).size() >= 12, "area %d is covered (%d objects)" % [a, MountainClear.objects(a).size()])
	assert_eq(MountainClear.objects(2).size(), MountainClear.objects(2).size(), "the same every time")
	assert_true(MountainClear.is_open(game, MountainClear.FIRST), "the middle area opens with the mountain")
	assert_true(not MountainClear.is_open(game, 0), "the others are closed")
	assert_true(MountainClear.KINDS.big_tree.swings >= 150, "a big tree takes many swings")
	_teardown()


func test_swings_and_clearing() -> void:
	_setup()
	var a: int = MountainClear.FIRST
	var o: Dictionary = MountainClear.objects(a)[0]
	game.farm_items.erase(String(MountainClear.KINDS[String(o.kind)].tool))
	assert_eq(_ask(&"mountain_swing", {"area": a, "index": 0, "swings": 5}).error, &"needs_tool", "its tool first")
	game.farm_items[String(MountainClear.KINDS[String(o.kind)].tool)] = 999
	var tool0: String = String(MountainClear.KINDS[String(o.kind)].tool)
	game.tool_save_carry = 0.0
	var uses0: int = MarketRules.tool_uses(game, tool0)
	var one: BackendResult = _ask(&"mountain_swing", {"area": a, "index": 1, "swings": 1})
	assert_true(one.accepted and int(one.data.hits) == 1, "one swing")
	assert_eq(MarketRules.tool_uses(game, tool0), uses0 - 1, "D1349: one swing, one use of its tool")
	var r: BackendResult = _ask(&"mountain_swing", {"area": a, "index": 0, "swings": 9999})
	assert_true(r.accepted and int(r.data.hits) <= 7, "the player's pace is kept: 9999 swings at once count as 7 at most")
	assert_eq(MountainClear.swings_of(a, 0), maxi(1, ceili(float(MountainClear.KINDS[String(o.kind)].swings) / 10.0)), "D1343: a tenth of its swings, a click each")
	if not bool(r.data.cleared):
		var c: BackendResult = _clear(a, 0)
		assert_true(c.accepted and bool(c.data.cleared), "cleared at last")
	assert_true(MountainClear.is_cleared(game, a, 0), "it stays cleared (nothing grows back)")
	assert_eq(_ask(&"mountain_swing", {"area": 0, "index": 0, "swings": 5, "by": "h"}).error, &"bad_request", "a closed area can't be worked")
	_teardown()


func test_chest_animal_next_area() -> void:
	_setup()
	var a: int = MountainClear.FIRST
	assert_eq(_ask(&"mountain_chest", {"area": a}).error, &"not_ready", "the chest hidden first")
	_clear(a, MountainClear.chest_under(a))
	assert_true(MountainClear.chest_shown(game, a), "the chest shows")
	var wood: int = game.count(&"wood")
	assert_true(_ask(&"mountain_chest", {"area": a}).accepted and game.count(&"wood") > wood, "a lot of materials")
	assert_eq(_ask(&"mountain_chest", {"area": a}).error, &"not_ready", "once")
	assert_eq(_ask(&"mountain_open", {"area": 0}).error, &"bad_request", "the next only beside an open area (D847)")
	assert_true(not MountainClear.openable(game).has(1), "D1070: not until the area beside it is cleared to the end")
	for o: Dictionary in MountainClear.objects(a):
		if not MountainClear.is_cleared(game, a, int(o.i)):
			_clear(a, int(o.i))
		if MountainClear.progress(game, a) >= 0.5 and MountainClear.animal_out(game, a):
			assert_true(_ask(&"mountain_catch", {"area": a}).accepted, "the area's rare animal, caught")
	assert_true(MountainClear.area_done(game, a), "the whole area cleared")
	assert_true(MountainClear.area_complete(game, a), "and its animal caught: complete (D1070)")
	assert_true(MountainClear.openable(game).has(1), "its neighbours can open")
	assert_eq(_ask(&"mountain_open", {"area": 1}).error, &"needs_permit", "a Mountain permit first")
	assert_true(_ask(&"permit_request", {}).accepted, "asked for at the town hall")
	assert_eq(_ask(&"permit_collect", {}).error, &"not_ready", "it takes a while")
	clock.time += MountainClear.PERMIT_WAIT + 1
	assert_true(_ask(&"permit_collect", {}).accepted and game.count(&"mountain_permit") == 1, "sealed")
	assert_true(_ask(&"mountain_open", {"area": 1}).accepted and MountainClear.is_open(game, 1), "the next area opens")
	_teardown()


## D1362 (the owner: "the bee nest shows 100% but asks for a sickle; the area stays at 98%"): hits from before the clicks
## were cut to a tenth (D1343) past what an object needs now: the next swing clears it, with or without its tool.
func test_worn_down_object_clears_without_its_tool() -> void:
	_setup()
	var a: int = MountainClear.FIRST
	var o: Dictionary = MountainClear.objects(a)[2]
	var tool: String = String(MountainClear.KINDS[String(o.kind)].tool)
	game.farm_items.erase(tool)
	MountainClear._m(game).hits["%d:%d" % [a, 2]] = MountainClear.swings_of(a, 2) + 9
	var r: BackendResult = _ask(&"mountain_swing", {"area": a, "index": 2, "swings": 1})
	assert_true(r.accepted and bool(r.data.cleared), "cleared at once (was refused: needs_tool)")
	assert_true(MountainClear.is_cleared(game, a, 2), "it counts for the area")
	assert_eq(int(game.farm_items.get(tool, 0)), 0, "no tool needed or used")
	_teardown()
