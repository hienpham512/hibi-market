extends "res://tests/test_case.gd"
## D484: a right-click takes a skill's point back, unless a skill learned after it still needs it.

var game: GameState
var backend: LocalBackend


func _setup() -> void:
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.level = 30
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()


func _ask(action: StringName, id: String) -> BackendResult:
	return backend.submit(BackendRequest.new(action, {"id": id}))


func test_take_back_a_point() -> void:
	_setup()
	var first: SkillData = null
	for s: SkillData in MarketRules.skill_tree():
		if s.requires_any.is_empty() and s.branch_points == 0:
			first = s
			break
	assert_true(first != null, "a skill open from the start")
	var points: int = game.skill_points()
	assert_true(_ask(&"learn_skill", String(first.id)).accepted, "learned")
	assert_eq(game.skill_points(), points - 1, "a point spent")
	assert_true(_ask(&"unlearn_skill", String(first.id)).accepted, "taken back")
	assert_eq(game.skill_points(), points, "the point is free again")
	assert_false(_ask(&"unlearn_skill", String(first.id)).accepted, "nothing left to take back")
	_teardown()


func test_not_while_needed() -> void:
	_setup()
	var later: SkillData = null
	for s: SkillData in MarketRules.skill_tree():
		if not s.requires_any.is_empty():
			later = s
			break
	assert_true(later != null, "a skill that needs one before it")
	var before: String = String(later.requires_any[0])
	for i: int in 30:  # (its branch's points and the one before it)
		if MarketRules.skill_block(game, later) == &"":
			break
		var need: SkillData = MarketRules.skill(before)
		if MarketRules.skill_block(game, need) == &"":
			_ask(&"learn_skill", before)
		else:
			for s: SkillData in MarketRules.skill_tree():
				if String(s.branch) == String(later.branch) and MarketRules.skill_block(game, s) == &"" and s != later:
					_ask(&"learn_skill", String(s.id))
					break
	assert_true(_ask(&"learn_skill", String(later.id)).accepted, "the later skill learned")
	assert_eq(_ask(&"unlearn_skill", before).error, &"needed_by_others", "the one before it can't go while it is needed")
	assert_true(_ask(&"unlearn_skill", String(later.id)).accepted, "the later one can")
	_teardown()
