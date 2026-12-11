extends "res://tests/test_case.gd"
## The owner (11 Dec): a home built, or residents who moved in, before the goal came up count toward it
## ("Build your first home", "Welcome your first 2 residents").


func test_goals_count_what_was_done_before() -> void:
	var g := GameState.new()
	g.saving = false
	var home := load("res://data/goals/c3_home.tres") as GoalData
	var welcome := load("res://data/goals/c3_residents.tres") as GoalData
	var tea := load("res://data/goals/c4_tea_house.tres") as GoalData
	assert_eq(g.goal_have(home), 0, "nothing built yet")
	g.chapter = 1  # (an earlier chapter: the goals are not counting yet)
	g.record(&"build_home")
	g.record(&"build_tea_store")
	g.residents = ["a", "b", "c"]
	assert_eq(g.goal_have(home), 1, "the home built earlier counts")
	assert_eq(g.goal_have(tea), 1, "so does the tea house")
	assert_true(g.goal_have(welcome) >= 2, "residents who moved in earlier count")
	assert_true(tr(home.text).contains("first"), "the text says it is the first one")


func test_a_coop_standing_already_counts() -> void:  # (polish-02 #9: "Build your first chicken coop" when one exists)
	var g := GameState.new()
	g.saving = false
	g.load_data()
	var goal: GoalData = null
	for f: String in ResourceLoader.list_directory("res://data/goals"):
		var gd := load("res://data/goals".path_join(f)) as GoalData
		if gd != null and gd.kind == &"build_chicken_coop":
			goal = gd
	assert_true(goal != null, "the coop goal")
	assert_eq(g.goal_have(goal), 0, "no coop: not met")
	g.farm_built["chicken_coop"] = true  # (built before the goal came up, never recorded)
	assert_true(g.goal_have(goal) >= goal.target, "a coop standing: met")
	g.free()
