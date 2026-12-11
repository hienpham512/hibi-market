extends "res://tests/test_case.gd"
## Polish-01 items 6–7: a purchase is previewed on a copy (the real rule, nothing kept), and a claim's reward listed.


func test_a_dry_run_changes_nothing_and_shows_the_price() -> void:
	var g := GameState.new()
	g.saving = false
	g.load_data()
	g.coins = 500
	var crop: ItemData = g.items[&"daikon"]
	var pv: Dictionary = StateDiff.dry_run(g, &"buy_seeds", {"crop": "daikon", "count": 5})
	assert_true((pv.result as BackendResult).accepted, "the rule accepts it on the copy")
	assert_eq(g.coins, 500, "the real game is untouched")
	assert_eq(int(pv.coins_after), 500 - crop.seed_cost * 5, "the money after")
	var spent: bool = (pv.changes as Array).any(func(c: Array) -> bool: return c[0] == "coins" and int(c[2]) == -crop.seed_cost * 5)
	var got: bool = (pv.changes as Array).any(func(c: Array) -> bool: return c[0] == "seed" and c[1] == "daikon" and int(c[2]) == 5)
	assert_true(spent and got, "what goes and what comes")
	assert_true(StateDiff.spends(pv.changes), "worth confirming")
	g.free()


func test_a_reward_lists_what_came() -> void:
	var before: Dictionary = {"coins": 10, "kokorozuke": 0, "item": {"rice": 1}}
	var after: Dictionary = {"coins": 70, "kokorozuke": 2, "item": {"rice": 4}}
	var got: Array = StateDiff.between(before, after)
	assert_eq(got.size(), 3, "coins, kokorozuke and the rice")
	assert_false(StateDiff.spends(got), "a reward spends nothing")
