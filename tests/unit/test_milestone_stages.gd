extends "res://tests/test_case.gd"
## Polish-05 §14 (D1264): milestone stages pay once each; 100% once; they survive a save and reload.

func test_stages_pay_once_and_survive_a_reload() -> void:
	var game := GameState.new()
	game.saving = false
	game.load_data()
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	var ask := func(a: StringName, p: Dictionary) -> BackendResult: return backend.submit(BackendRequest.new(a, p))
	assert_eq(MilestoneStages.all().size(), 6, "six milestones")
	var d: MilestoneData = MilestoneStages.find("farm_landowner")
	var total: int = MilestoneStages.progress(game, d).y
	assert_true(total >= 2, "the farm's land counted from its areas (%d)" % total)
	game.farm_areas = []
	assert_eq((ask.call(&"claim_milestone", {"id": "farm_landowner", "stage": 25}) as BackendResult).error, &"not_ready", "nothing bought")
	for k: Variant in FarmLandRules.AREAS.keys().slice(0, int(ceil(total * 0.5))):
		game.farm_areas.append(String(k))
	assert_eq(MilestoneStages.ready(game, d), [25, 50] as Array[int], "25 and 50% ready")
	var coins: int = game.coins
	assert_true((ask.call(&"claim_milestone", {"id": "farm_landowner", "stage": 25}) as BackendResult).accepted, "25% claimed")
	assert_eq(game.coins, coins + d.stage_coins, "its small reward")
	assert_eq((ask.call(&"claim_milestone", {"id": "farm_landowner", "stage": 25}) as BackendResult).error, &"already_claimed", "once")
	for k: Variant in FarmLandRules.AREAS.keys():
		if not game.farm_areas.has(String(k)):
			game.farm_areas.append(String(k))
	var big: BackendResult = ask.call(&"claim_milestone", {"id": "farm_landowner", "stage": 100})
	assert_true(big.accepted and String(big.data.title) == d.title, "the last plot bought: 100% and its title")
	assert_eq(int(game.lifetime.get("milestone_farm_landowner", 0)), 1, "its achievement counted once")
	assert_eq((ask.call(&"claim_milestone", {"id": "farm_landowner", "stage": 100}) as BackendResult).error, &"already_claimed", "100% once")
	var copy := GameState.new()
	copy.saving = false
	copy.load_data()
	copy.from_dict(JSON.parse_string(JSON.stringify(game.to_dict())))
	assert_eq(MilestoneStages.claimed(copy, "farm_landowner").size(), 2, "the stages claimed survive a reload")
	assert_eq(MilestoneStages.ready(copy, d), [50, 75] as Array[int], "the others still to claim")
	copy.free()
	game.free()


func test_bonus_once_the_big_reward_is_claimed() -> void:
	# D1302: a milestone's lasting bonus is on only once its 100% is claimed
	var g := GameState.new()
	g.saving = false
	assert_false(MilestoneStages.bonus(g, "market_waters"), "not yet")
	g.milestones["market_waters"] = [25, 50, 75]
	assert_false(MilestoneStages.bonus(g, "market_waters"), "stages are not the big reward")
	g.milestones["market_waters"] = [25.0, 50.0, 75.0, 100.0]  # (a JSON save's floats)
	assert_true(MilestoneStages.bonus(g, "market_waters"), "on after 100%")
	g.free()
