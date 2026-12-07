extends "res://tests/test_case.gd"
## The market base (Phase C): its layout data (data/market/market_base.tres), the world objects it places, the
## store slots' levels and buy spots, and the demo visitors' pick (humans by day, spirits by night).

const LAYOUT: String = "res://data/market/market_base.tres"
const OBJECTS: Array[String] = ["store_vegetable_lv1", "store_vegetable_lv2", "store_vegetable_lv3", "store_vegetable_lv4",
	"store_sweets_lv1", "store_sweets_lv2", "store_sweets_lv3", "store_sweets_lv4", "store_tea_lv1", "store_tea_lv2",
	"store_tea_lv3", "store_tea_lv4", "hero_market_gate", "river_railing_a", "bench_wood_a", "bench_felt_a", "prop_andon_a"]


func test_every_world_object_exists() -> void:
	for id: String in OBJECTS:
		var path: String = "res://assets/models/world/%s.glb" % id
		assert_true(ResourceLoader.exists(path), "%s is built (tools/blender/world_objects.py)" % id)


func test_layout_has_the_three_mvp_stores_with_four_levels() -> void:
	var layout := load(LAYOUT) as MarketLayout
	assert_true(layout != null, "the market layout loads")
	if layout == null:
		return
	var ids: Array[StringName] = []
	for slot: MarketStoreSlot in layout.stores:
		ids.append(slot.id)
		assert_eq(slot.levels.size(), 4, "%s has lv1-lv4" % slot.id)
		for lv: int in range(1, 5):
			assert_true(slot.model_for(lv) != null, "%s lv%d has its model" % [slot.id, lv])
		assert_true(slot.level >= 1 and slot.level <= 4, "%s starts at a real level" % slot.id)
	assert_eq(ids, [&"vegetable", &"sweets", &"tea"] as Array[StringName], "the MVP stores (mvp-roadmap Milestone 2)")
	for piece: MarketPiece in layout.pieces:
		assert_true(piece.model != null, "every placed piece has its model")
	assert_true(layout.pieces_of(MarketPiece.Kind.BENCH).size() >= 3, "benches to sit on")
	assert_eq(layout.pieces_of(MarketPiece.Kind.GATE).size(), 1, "one market gate")


func test_buy_spots_are_in_front_between_the_store_and_the_street() -> void:
	var layout := load(LAYOUT) as MarketLayout
	for slot: MarketStoreSlot in layout.stores:
		for lv: int in range(1, 5):
			var spot: Vector3 = slot.buy_spot(lv)
			assert_true(spot.z > slot.position.z, "%s lv%d: customers stand in front (+Z)" % [slot.id, lv])
			assert_true(spot.z < layout.walk_z, "%s lv%d: the buy spot is off the walking line" % [slot.id, lv])
			assert_true(layout.street.grow(1.6).has_point(Vector2(spot.x, spot.z)), "%s lv%d: next to the street" % [slot.id, lv])


func test_store_levels_clamp() -> void:
	var slot := MarketStoreSlot.new()
	slot.levels = [PackedScene.new(), PackedScene.new(), PackedScene.new(), PackedScene.new()] as Array[PackedScene]
	assert_eq(slot.model_for(0), slot.levels[0], "below lv1 shows lv1")
	assert_eq(slot.model_for(9), slot.levels[3], "above lv4 shows lv4")


func test_visitors_are_humans_by_day_and_spirits_by_night() -> void:
	var v := MarketVisitors.new()
	v.profiles = RarityTest.load_profiles()
	v.rng.seed = 3
	var legendary: int = 0
	for i: int in 300:
		var day: CustomerProfile = v.pick_profile(false)
		var night: CustomerProfile = v.pick_profile(true)
		assert_true(day != null and not day.night, "a day visitor is a human")
		assert_true(night != null and night.night, "a night visitor is a spirit")
		if night != null and int(night.tier.tier) == RarityTier.Tier.LEGENDARY:
			legendary += 1
	assert_true(legendary < 20, "Legendary guests stay rare (%d in 300)" % legendary)
	v.free()
