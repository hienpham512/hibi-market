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


func test_souvenirs_are_gift_packs_from_the_craft_table() -> void:
	var ids: Array = ["matcha_gift", "senbei_gift", "honey_gift", "yokan_gift"]
	for id: String in ids:
		var it: ItemData = game.items.get(StringName(id)) as ItemData
		assert_true(it != null and it.souvenir, "%s is a souvenir" % id)
		assert_eq(String(it.store), "goods", "%s sells at the goods store" % id)
		var r := load("res://data/recipes/craft_%s.tres" % id) as RecipeData
		assert_true(r != null and String(r.workshop) == "craft_table" and String(r.output) == id, "%s made at the craft table" % id)
		var cost: int = 0
		for k: Variant in r.inputs:
			cost += (game.items[StringName(k)] as ItemData).price * int(r.inputs[k])
		assert_true(it.price > cost, "%s is worth more than what goes in (%d > %d)" % [id, it.price, cost])
	assert_false(TouristLook.is_souvenir(game, "honey"), "plain honey is not a souvenir")


func test_a_tourist_takes_a_souvenir_first() -> void:
	assert_eq(TouristLook.souvenirs_first(game, ["soap", "honey_gift", "candle"]), ["honey_gift", "soap", "candle"], "the gift first")
	game.stock["goods_store"] = {"soap": 3, "honey_gift": 0}
	assert_false(TouristLook.shelf_has_souvenir(game, "goods_store"), "none left on the shelf")
	game.stock["goods_store"]["honey_gift"] = 2
	assert_true(TouristLook.shelf_has_souvenir(game, "goods_store"), "a gift on the shelf")
