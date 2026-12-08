class_name StockDisplay
extends RefCounted
## A stall's goods show how full its shelf is (D106): the cabbages, carrots, dango, fish, tofu, cups... modelled on a
## stall, store or restaurant are its stock. An empty shelf shows an empty stall; as the player restocks, the goods
## come back one by one with a little pop; as customers buy, they go. A look only (the shelf itself is GameState.stock).

const GOODS: Array[String] = ["Cabbage", "Carrot", "Daikon", "eggplant", "tomato", "sweet_potato", "Dango", "Mochi",
	"Sweet", "Skewer", "Fish", "DriedFish", "Bream", "TofuBlock", "FriedTofu", "Cup", "TeaCaddy", "TeaBox", "CharmBag",
	"Wagasa", "Folded", "Finished", "Bottle", "ShavedIce", "Jubako", "Box", "Onigiri", "Bowl", "Sushi", "Noodle"]

static var _parts: Dictionary = {}   # building node id -> Array[MeshInstance3D], in a fixed order
static var _shown: Dictionary = {}   # building node id -> how many shown


static func is_good(n: String) -> bool:
	for g: String in GOODS:
		if n.begins_with(g):
			return true
	return false


## Shows `fraction` (0..1) of a building's goods.
static func show(node: Node3D, fraction: float) -> void:
	var key: int = node.get_instance_id()
	if not _parts.has(key):
		var found: Array = []
		for c: Node in node.find_children("*", "MeshInstance3D", true, false):
			if is_good(String(c.name)):
				found.append(c)
		found.sort_custom(func(a: Node, b: Node) -> bool: return String(a.get_path()) < String(b.get_path()))
		_parts[key] = found
		_shown[key] = found.size()
	var parts: Array = _parts[key]
	if parts.is_empty():
		return
	var want: int = parts.size() if fraction >= 1.0 else int(ceil(clampf(fraction, 0.0, 1.0) * parts.size()))
	var was: int = int(_shown.get(key, parts.size()))
	if want == was:
		return
	_shown[key] = want
	for i: int in parts.size():
		var mi := parts[i] as MeshInstance3D
		if not is_instance_valid(mi):
			continue
		var on: bool = i < want
		if on and not mi.visible:
			mi.visible = true
			var full: Vector3 = mi.scale
			mi.scale = full * 0.2
			mi.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(mi, ^"scale", full, 0.35)
		elif not on:
			mi.visible = false


## Forget a building that was rebuilt (a new level).
static func forget(node: Node3D) -> void:
	_parts.erase(node.get_instance_id())
	_shown.erase(node.get_instance_id())
