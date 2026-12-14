extends "res://tests/test_case.gd"
## Polish-02 #16: walkers never step up onto a bridge's railing: the deck under a rail is the deck, not the rail top.


func _quad(p: PlaceBase, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	var pts: Array = []  # (D575: rasterised into a list, then added to the layers)
	p._rasterise(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), pts)
	p._rasterise(Vector3(x0, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), pts)
	for e: Array in pts:
		p._add_layer(e[0], float(e[1]))


func test_the_deck_not_the_rail() -> void:
	var p := PlaceBase.new()
	p._decks.clear()
	p._layers.clear()
	_quad(p, 0.0, 0.0, 4.0, 2.0, 1.0)  # (the deck: 4 m long, 2 m wide, 1 m up)
	_quad(p, 0.0, 1.85, 4.0, 1.95, 1.9)  # (a rail's top along one side, 0.9 m above it)
	p._resolve_layers()
	var rail_cell := Vector2i(floori(2.0 / PlaceBase.DECK_CELL), floori(1.9 / PlaceBase.DECK_CELL))
	var mid_cell := Vector2i(floori(2.0 / PlaceBase.DECK_CELL), floori(1.0 / PlaceBase.DECK_CELL))
	assert_true(absf(float(p._decks[rail_cell]) - 1.0) < 0.01, "under the rail: the deck's height")
	assert_true(absf(float(p._decks[mid_cell]) - 1.0) < 0.01, "the middle: the deck")
	p.free()


func test_a_lanterns_glow_moves_with_it() -> void:  # (polish-02 #5)
	var p := PlaceBase.new()  # (not built: only its glow bookkeeping)
	var lantern := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(lantern)
	lantern.position = Vector3(2, 0, 3)
	p.set_glows(lantern, [Vector3(2, 1.2, 3)] as Array[Vector3])
	lantern.position = Vector3(10, 0, -4)  # (moved in build mode)
	var now: Vector3 = lantern.global_transform * (p.glow_points[lantern] as Array)[0]
	assert_true(now.distance_to(Vector3(10, 1.2, -4)) < 0.001, "its glow point went with it")
	lantern.free()
	p.free()
