extends "res://tests/test_case.gd"
## The farm base and the place switch (Phase C batch 2, world.md sections 3, 4 and 13): the farm's layout, the farm
## hands' rounds, the plaques showing the place in view.

const LAYOUT: String = "res://data/farm/farm_base.tres"
const OBJECTS: Array[String] = ["farm_farmhouse", "farm_kura_storehouse", "farm_water_wheel", "farm_well", "farm_signpost",
	"farm_paddy_a", "farm_terrace_wall_a", "farm_debris_a", "tree_sakura_a", "tree_pine_a", "nature_bamboo_a",
	"nature_tea_row_a", "nature_rocks_a", "boat_rowboat_a", "boat_lantern_a", "water_floating_lantern_a",
	"water_mooring_post_a"]


func test_every_farm_object_exists() -> void:
	for id: String in OBJECTS:
		assert_true(ResourceLoader.exists("res://assets/models/world/%s.glb" % id), "%s is built" % id)
	for kind: String in ["sweets_kitchen", "tea_roaster", "tofu_press"]:
		for lv: int in range(1, 4):
			assert_true(ResourceLoader.exists("res://assets/models/world/ws_%s_lv%d.glb" % [kind, lv]), "%s lv%d is built" % [kind, lv])


func test_farm_layout_is_the_big_farm() -> void:
	var layout := load(LAYOUT) as PlaceLayout
	assert_true(layout != null, "the farm layout loads")
	if layout == null:
		return
	var ids: Array[StringName] = []
	for slot: BuildingSlot in layout.buildings:
		ids.append(slot.id)
		if not MarketRules.ANIMALS.has(String(slot.id)) and slot.id != &"farm_store":  # (the store: one stand)
			assert_eq(slot.levels.size(), 3, "%s has lv1-lv3 (object-prompts B)" % slot.id)
	assert_eq(ids, [&"sweets_kitchen", &"tea_roaster", &"tofu_press", &"grill", &"sushi_bench", &"feed_mill", &"noodle_stall", &"smokehouse", &"chicken_coop", &"cow_barn", &"farm_store", &"fish_pond"] as Array[StringName],
		"the workshops, the feed mill, the coop, the barn and the fish pond (game-flow.md 3, D97, D127)")
	assert_eq(layout.pieces_of(PlacePiece.Kind.FIELD).size(), 50,
		"the layout keeps its 50 field plots (old saves' indices); the field uses its first 25 (polish-01 item 19)")
	assert_eq(MarketRules.all_plots(), MarketRules.FIELD_PLOTS, "12 open and 13 to buy one at a time")
	assert_eq(layout.pieces_of(PlacePiece.Kind.PADDY).size(), 12, "four rice paddies by the stream, eight more to buy (D228, polish-01 item 20)")
	assert_true(layout.walk_points.size() > 20, "the farm's paths")
	assert_eq(layout.pieces_of(PlacePiece.Kind.WHEEL).size(), 1, "the water wheel on the stream")


func test_farm_hands_have_their_rounds() -> void:
	var farm := FarmBase.new()
	farm.layout = load(LAYOUT) as PlaceLayout
	var life := FarmLife.new()
	life.farm = farm
	assert_eq(life.spots_for("fields").size(), 50, "Hiro's rounds cover every field place of the layout")
	assert_eq(life.spots_for("paddies").size(), 24, "Ume works the paddies from both ends (twelve paddies)")
	assert_eq(life.spots_for("workshops").size(), 12, "Tama goes between the farm's buildings (and her store)")
	assert_true(life.spots_for("debris").size() >= 2, "Iwao clears the debris")
	var spots: Array[Dictionary] = life.spots_for("workshops")
	for i: int in spots.size():  # (the noodle stall and the smokehouse face north, toward the lane: D101)
		var slot: BuildingSlot = farm.layout.buildings[i]
		assert_true(((spots[i].go as Vector3) - (spots[i].face as Vector3)).dot(slot.front()) > 0.0, "%s is worked from its front" % slot.id)
	life.free()
	farm.free()


func test_the_map_button_replaces_the_place_switch() -> void:  # (polish-04 #33)
	var ui := PlaceSwitch.new()
	tree.root.add_child(ui)
	ui.show_place(&"farm")
	var buttons: Array[Node] = ui.find_children("*", "Button", true, false)
	assert_eq(buttons.size(), 1, "one button: the map (no Farm / Market / Forest plaques)")
	var asked: Array = []
	ui.map_requested.connect(func() -> void: asked.append(true))
	(buttons[0] as Button).pressed.emit()
	assert_eq(asked.size(), 1, "it opens the World Map")
	ui.set_farm_ready(3)
	assert_true(ui._ready_badge != null and ui._ready_badge.visible, "the farm's waiting count shows on it")
	ui.queue_free()


func test_fish_pond_like_hibi_town() -> void:
	var layout := load("res://data/farm/farm_base.tres") as PlaceLayout
	assert_true(layout.building(&"fish_pond") != null, "the farm has its fish pond (D127)")
	assert_eq(layout.pieces_of(PlacePiece.Kind.FISHING).size(), 0, "no fishing spots on the farm: its fish come from the pond")
	assert_eq(String(MarketRules.ANIMALS["fish_pond"].product), "ayu", "the pond's fish feed the grill and the sushi bench")
