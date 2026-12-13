extends "res://tests/test_case.gd"
## D423 (the owner 12 Dec): the player names their helpers (so they don't mix them up); the name is over their head.


func test_rename_and_plate() -> void:
	var game := GameState.new()
	game.saving = false
	game.load_data()
	game.level = 20
	game.coins = 5000
	game.today = DayRecord.fresh(0)
	var backend := LocalBackend.new()
	MarketRules.new(game).register(backend)
	backend.submit(BackendRequest.new(&"hire_staff", {"who": "f01_hiro"}))
	backend.submit(BackendRequest.new(&"hire_staff", {"who": "f01_hiro"}))
	assert_true(game.staff_name("f01_hiro#2").ends_with(" 2"), "before: the type's name and its number")
	var r: BackendResult = backend.submit(BackendRequest.new(&"rename_staff", {"who": "f01_hiro#2", "name": "  Rice boy  "}))
	assert_true(r.accepted and game.staff_name("f01_hiro#2") == "Rice boy", "named (spaces trimmed)")
	assert_eq(backend.submit(BackendRequest.new(&"rename_staff", {"who": "f01_hiro", "name": "x".repeat(17)})).error, &"too_long", "16 characters at most")
	var plate: RarityPlate = GameState.staff_plate(game, "f01_hiro#2", 1.3)
	var lv: int = int((game.staff.get("f01_hiro#2", {}) as Dictionary).get("level", 1))
	assert_true(plate != null and plate.display_name == "Rice boy · Lv%d" % lv, "the plate over them says it, with their level (D475)")
	plate.free()
	backend.submit(BackendRequest.new(&"rename_staff", {"who": "f01_hiro#2", "name": ""}))
	assert_true(game.staff_name("f01_hiro#2").ends_with(" 2"), "an empty name gives back the type's")
	game.free()
