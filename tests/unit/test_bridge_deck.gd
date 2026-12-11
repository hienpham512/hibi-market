extends "res://tests/test_case.gd"
## Polish-02 #16: walkers never step up onto a bridge's railing: the deck under a rail is the deck, not the rail top.


func _quad(p: PlaceBase, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	p._rasterise(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1))
	p._rasterise(Vector3(x0, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1))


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
