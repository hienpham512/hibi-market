class_name DecorCatalog
extends Resource
## What the player can buy in the shop and place in build mode (data/catalog/catalog.tres, written by
## tools/data/catalog_data.py from the models that exist): decorations (with what they add to atmosphere) and new
## stalls (they arrive at level 1 and upgrade like the others). Each entry: {id, name, kind ("decor" or "stall"),
## model (decor) or levels (stall: model paths lv1..lv3), cost, atmosphere, piece_kind, unlock}.

@export var entries: Array[Dictionary] = []


func entry(id: String) -> Dictionary:
	for e: Dictionary in entries:
		if String(e.id) == id:
			return e
	return {}
