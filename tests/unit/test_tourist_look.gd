extends "res://tests/test_case.gd"
## D1317: while the liner is in port, its extra share of the day's crowd are tourists, a camera in the left hand.

var clock: FixedUtcClock
var game: GameState


func before_each() -> void:
	clock = FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()


func after_each() -> void:
	game.free()
	UtcClock.set_shared(null)


## The clock moved to a moment the liner is docked (or not).
func _liner(docked: bool) -> void:
	for step: int in range(0, SeaTrade.LINER_CYCLE, 60):
		clock.time = 1_800_000_000 + step
		if bool(SeaTrade.liner_phase(game.now()).docked) == docked:
			return


func test_no_tourists_without_the_liner() -> void:
	assert_eq(TouristLook.share(game), 0.0, "no port: no tourists")
	game.waters_open.append("sea")
	game.sea["port"] = true
	_liner(false)
	assert_eq(TouristLook.share(game), 0.0, "the liner away: no tourists")
	assert_false(TouristLook.picks(game, false, 0.0), "nobody is picked")


func test_the_liner_in_port_brings_tourists_by_day() -> void:
	game.waters_open.append("sea")
	game.sea["port"] = true
	_liner(true)
	assert_true(SeaTrade.liner_in(game), "the liner is in port")
	var s: float = TouristLook.share(game)
	assert_true(s > 0.0 and s < 0.5, "a share of the crowd, not all of it (%.2f)" % s)
	assert_true(TouristLook.picks(game, false, 0.0), "a day customer can be a tourist")
	assert_false(TouristLook.picks(game, true, 0.0), "never a night customer")


func test_a_tourist_holds_the_camera_in_the_left_hand() -> void:
	var data := load("res://data/characters/c01_hana.tres") as CastCharacterData
	var c := MarketCharacter.new()
	c.model_scene = data.model
	(Engine.get_main_loop() as SceneTree).root.add_child(c)
	var look: TouristLook = TouristLook.dress(c)
	assert_true(look != null, "dressed")
	assert_true(bool(c.get_meta(&"tourist", false)), "marked a tourist")
	var left: HandHold = HandHold.of(c, c.model, "l")
	assert_true(left != null and left.held() != null, "the camera is in the left hand")
	var right: HandHold = HandHold.of(c, c.model, "r")
	assert_true(right == null or right.held() == null, "the right hand stays free for what they buy")
	look.snap()
	assert_true(look._flash != null and look._flash.visible, "a photo: the flash")
	c.queue_free()
