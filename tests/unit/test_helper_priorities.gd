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
	var d: Dictionary = _run(GamePlay.CROP_WEIGHTS, {}, 100)
	assert_eq(int(d.get("factory", 0)), 70, "70 of 100 turns for the factories' ingredients")
	assert_eq(int(d.get("orders", 0)), 30, "30 for the orders")
	var f: Dictionary = _run(GamePlay.FACTORY_WEIGHTS, {}, 100)
	assert_eq(int(f.get("orders", 0)), 40, "factory keepers: 40 for orders")
	assert_eq(int(f.get("market", 0)), 60, "60 for the market")


func test_never_stuck_when_one_kind_has_nothing() -> void:
	var d: Dictionary = _run(GamePlay.CROP_WEIGHTS, {"factory": false}, 50)
	assert_eq(int(d.get("orders", 0)), 50, "no factory work: the orders every turn")
	var e: Dictionary = _run(GamePlay.CROP_WEIGHTS, {"factory": false, "orders": false}, 20)
	assert_true(e.is_empty(), "nothing to do: nothing done")
	var back: Dictionary = _run(GamePlay.CROP_WEIGHTS, {}, 10)
	assert_eq(int(back.get("factory", 0)) + int(back.get("orders", 0)), 10, "after idle turns it shares again at once")
