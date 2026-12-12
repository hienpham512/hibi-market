extends "res://tests/test_case.gd"
## D399 (the owner: "the game is very low fps"): on a big or Retina screen the 3D keeps within its level's pixel
## budget; on a small window it keeps the level's own share.


func test_small_window_keeps_the_share() -> void:
	assert_near(GraphicsQuality.scale_for(GraphicsQuality.Level.MEDIUM, Vector2i(1600, 900)), 0.75, 0.001, "Medium at 1600 x 900: 75%")
	assert_near(GraphicsQuality.scale_for(GraphicsQuality.Level.HIGH, Vector2i(1920, 1080)), 1.0, 0.001, "High at 1080p: full size")


func test_big_screen_keeps_the_budget() -> void:
	for level: int in 3:
		var win := Vector2i(3024, 1964)  # (a MacBook's Retina screen, full screen)
		var s: float = GraphicsQuality.scale_for(level as GraphicsQuality.Level, win)
		var drawn: float = win.x * s * win.y * s
		assert_true(drawn <= GraphicsQuality.BUDGETS[level] * 1.01, "level %d draws within its budget (%.0f px)" % [level, drawn])
		assert_true(s >= GraphicsQuality.MIN_SCALE, "never below the floor")


func test_medium_is_lighter_since_d400() -> void:
	assert_near(GraphicsQuality.GRASS[GraphicsQuality.Level.MEDIUM], 0.35, 0.001, "Medium grows 35% of the grass")
	assert_true(GraphicsQuality.GRASS[GraphicsQuality.Level.HIGH] == 1.0, "High keeps all of it")
