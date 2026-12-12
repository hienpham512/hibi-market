extends "res://tests/test_case.gd"
## D407 (the owner 12 Dec): the crop keeper puts the factories' ingredients first, then the orders, 70 / 30; the
## factory keepers 40 / 60 orders / market; never stuck in a loop: a kind with nothing to do is skipped.


func _run(weights: Dictionary, can: Dictionary, turns: int) -> Dictionary:
	var play := GamePlay.new()
	var done: Dictionary = {}
	for t: int in turns:
		var picked: String = ""
		for kind: Variant in play._weighted_order("h", weights):
			if bool(can.get(kind, true)):
				picked = String(kind)
				break
		play._weighted_done("h", weights, picked)
		if picked != "":
			done[picked] = int(done.get(picked, 0)) + 1
	play.free()
	return done


func test_shares_come_out_as_the_weights() -> void:
	var weights: Dictionary = {"a": 70.0, "b": 30.0}  # (the scheduler itself: D407's 70 / 30)
	var d: Dictionary = _run(weights, {}, 100)
	assert_eq(int(d.get("a", 0)), 70, "70 of 100 turns")
	assert_eq(int(d.get("b", 0)), 30, "30")
	assert_false(GamePlay.CROP_WEIGHTS.has("orders"), "D419: the crop keeper has no orders share")
	assert_false(GamePlay.FACTORY_WEIGHTS.has("orders"), "D419: nor the factory keepers")


func test_never_stuck_when_one_kind_has_nothing() -> void:
	var weights: Dictionary = {"a": 70.0, "b": 30.0}
	var d: Dictionary = _run(weights, {"a": false}, 50)
	assert_eq(int(d.get("b", 0)), 50, "nothing of a: b every turn")
	var e: Dictionary = _run(weights, {"a": false, "b": false}, 20)
	assert_true(e.is_empty(), "nothing to do: nothing done")
