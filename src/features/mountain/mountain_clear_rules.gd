class_name MountainClear
extends RefCounted
## D772 (the owner: "make the mountain a place to clear, by level: each level a square area cleared with the clearing
## tools; nothing grows back; each area has a chest hidden somewhere; clear all its objects: trees, rocks, bushes,
## caves, bees, ponds… many of them, covering the ground; a big tree takes e.g. 300 swings of the saw (like Hibi Town's
## Wildwood clearing); each area its own rare animal to catch; the chest gives a lot of materials; the goal: the whole
## mountain cleared; the next area needs a permit from the town hall"). Chose: hold to clear (about 5 swings a second,
## one use of the tool an object); 3×3 areas, the next beside a cleared one, with a Mountain permit and a Town level;
## a cleared area gets the old gathering spots back; Gathering helpers chip in, slowly.
##
## Rules only (rule 6). The objects of an area are drawn from its number (the same every time: nothing to save but
## what was swung and cleared). Saved in GameState.mountain: {open: [areas], hits: {"a:i": swings}, cleared: {"a:i":
## true}, chest: {area: true once opened}, caught: {area: day}, permit: {ready_at} while one is drawn up}.
##   mountain_swing {area, index, swings}   swings on an object (the player's rate checked); its last swing clears it:
##                                          one use of its tool, its finds; the chest under it shows
##   mountain_chest {area}                  the area's chest, once its hiding object is cleared
##   mountain_catch {area}                  the area's rare animal (the net), once a game day, once half is cleared
##   mountain_open {area}                   the next area: beside an open one (D847), a permit, the Town level
##   permit_request {} · permit_collect {}  a Mountain permit drawn up at the town hall (coins, kokorozuke,
##                                          materials, a wait), like a land deed

const TERRACE: Rect2 = Rect2(-50.0, -40.0, 100.0, 78.0)
const GRID: Vector2i = Vector2i(3, 3)
const FIRST: int = 4                       # (the middle area opens with the mountain)
const LAYOUT: String = "res://data/mountain/mountain_base.tres"
const CELL: float = 3.3                    # (one object a cell, jittered; a few cells left bare: the ground covered)
const BARE: float = 0.1
const KEEP_CLEAR: float = 2.2              # (away from the mountain's paths, signs, lanterns and shrine)
## The mountain's own pieces that stay where they are (the rest of its scenery, rocks, trees and grass, gives way to the
## objects of an area being cleared and comes back once it is: MountainView).
const MAN_MADE: Array[String] = ["lawn_stone", "lantern", "signpost", "hokora", "jizo"]
## The Town level each further area needs: the 2nd, the 3rd, … area opened.
const AREA_LEVELS: Array[int] = [0, 8, 9, 9, 10, 10, 11, 11, 12]  # (polish-05 §2, D1244: the mountain opens at 8)  # (D822, the owner: "unlock everything sooner, don't make the game too long": was up to 20)
const SWINGS_A_SECOND: float = 5.0
## D1343 (the owner: "chopping, picking rocks: once a click, not going on while held"; chose "about 10× fewer"): each
## click one swing, and every object needs a tenth of its KINDS swings (at least 1); a helper's turn a tenth too.
const CLICK_SCALE: float = 10.0
const HELPER_SWINGS: int = 3               # (a Gathering helper's turn: was 25 of the old swings)
## What covers the mountain: model, tool, swings, finds [[good, from, to, chance]], scale, weight.
# (21 Dec, the owner: "the time to chop and pick everything is too long, half it": every swings count halved)
const KINDS: Dictionary = {
	"big_tree": {"models": ["res://assets/models/world/tree_pine_a.glb"], "tool": "tool_saw", "swings": 150, "scale": 1.0,
		"weight": 14.0, "finds": [["wood", 6, 10, 1.0], ["plank", 1, 2, 0.3], ["koke", 1, 2, 0.3]]},
	"tree": {"models": ["res://assets/models/world/tree_maple_a.glb", "res://assets/models/world/tree_ginkgo_a.glb",
		"res://assets/models/world/tree_small_round_a.glb"], "tool": "tool_saw", "swings": 60, "scale": 0.85, "weight": 20.0,
		"finds": [["wood", 3, 5, 1.0], ["koke", 1, 1, 0.2]]},
	"rock": {"models": ["res://assets/models/world/nature_rocks_a.glb"], "tool": "tool_pickaxe", "swings": 80, "scale": 1.7,
		"weight": 18.0, "finds": [["stone", 4, 7, 1.0], ["iron_ore", 1, 2, 0.35], ["clay", 1, 2, 0.25]]},
	"bush": {"models": ["res://assets/models/world/azalea_bush_a.glb", "res://assets/models/world/bush_kuwa_a.glb",
		"res://assets/models/world/hydrangea_bush_a.glb"], "tool": "tool_sickle", "swings": 20, "scale": 1.4, "weight": 24.0,
		"finds": [["yomogi", 1, 3, 0.7], ["koke", 1, 2, 0.4], ["bamboo", 1, 2, 0.3]]},
	"bees": {"models": ["res://assets/models/world/wild_bee_nest_a.glb"], "tool": "tool_sickle", "swings": 40, "scale": 1.0,
		"weight": 5.0, "finds": [["honey", 2, 4, 1.0], ["beeswax", 1, 2, 0.6], ["honeycomb", 1, 1, 0.25]]},
	"cave": {"models": ["res://assets/models/world/cave_a.glb"], "tool": "tool_pickaxe", "swings": 200, "scale": 0.7,
		"weight": 3.0, "finds": [["iron_ore", 4, 8, 1.0], ["stone", 6, 10, 1.0], ["clay", 2, 4, 0.6], ["koban", 1, 1, 0.08]]},
	"pond": {"models": ["res://assets/models/world/koi_pond_a.glb"], "tool": "tool_shovel", "swings": 75, "scale": 0.6,
		"weight": 4.0, "finds": [["clay", 4, 7, 1.0], ["koke", 2, 3, 0.6], ["iwana", 1, 2, 0.4]]},
}
## Each area's rare animal (the net): a find of the mountain's (data/mountain/finds) or a good.
const ANIMALS: Array[String] = ["white_hare", "serow", "macaque", "boar_piglet", "white_hare", "macaque", "serow", "boar_piglet", "macaque"]
const ANIMAL_GOODS: Dictionary = {"white_hare": "hare", "serow": "wool", "macaque": "honeycomb", "boar_piglet": "matsutake"}
## The chest: a lot of materials, coins, kokorozuke; now and then a land deed or a gold koban.
const CHEST_GOODS: Array = [["wood", 15, 30], ["stone", 15, 30], ["plank", 6, 12], ["nail", 6, 12], ["rope", 6, 12],
	["iron_ore", 6, 12], ["clay", 8, 16]]
## A Mountain permit at the town hall (like a land deed: D712).
const HAUL: float = 1.5  # (D1073: a cleared object's haul, half as much again: nearer the forest's rate)
const PERMIT_COINS: int = 1500
const PERMIT_KOKORO: int = 6
const PERMIT_ITEMS: Dictionary = {"plank": 10, "rope": 6, "stone": 12}
const PERMIT_WAIT: int = 300  # (5 minutes; D805: was 15)

var game: GameState
static var _blocked: PackedVector2Array = PackedVector2Array()
static var _objects: Dictionary = {}  # area -> [{i, kind, model, pos: Vector2, yaw, scale}]


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"mountain_swing", &"mountain_chest", &"mountain_catch", &"mountain_open", &"permit_request",
			&"permit_collect"]:
		backend.register(action, Callable(self, "_" + String(action)))


# --- the areas and what covers them ------------------------------------------------------------------------------------

static func area_rect(area: int) -> Rect2:
	var w: float = TERRACE.size.x / GRID.x
	var h: float = TERRACE.size.y / GRID.y
	return Rect2(TERRACE.position + Vector2((area % GRID.x) * w, (area / GRID.x) * h), Vector2(w, h))


static func area_at(p: Vector2) -> int:
	if not TERRACE.has_point(p):
		return -1
	var x: int = clampi(int((p.x - TERRACE.position.x) / (TERRACE.size.x / GRID.x)), 0, GRID.x - 1)
	var y: int = clampi(int((p.y - TERRACE.position.y) / (TERRACE.size.y / GRID.y)), 0, GRID.y - 1)
	return y * GRID.x + x


static func neighbours(area: int) -> Array[int]:
	var out: Array[int] = []
	var x: int = area % GRID.x
	var y: int = area / GRID.x
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var ny: int = y + d.y
		if nx >= 0 and ny >= 0 and nx < GRID.x and ny < GRID.y:
			out.append(ny * GRID.x + nx)
	return out


## Where the mountain's own scenery, signs and paths stand (kept clear): the layout's pieces (not its gathering spots)
## and buildings.
static func blocked() -> PackedVector2Array:
	if not _blocked.is_empty():
		return _blocked
	var layout: PlaceLayout = load(LAYOUT) as PlaceLayout
	if layout != null:
		for p: PlacePiece in layout.pieces:
			if is_man_made(p):
				_blocked.append(Vector2(p.position.x, p.position.z))
		for b: BuildingSlot in layout.buildings:
			_blocked.append(Vector2(b.position.x, b.position.z))
	if _blocked.is_empty():
		_blocked.append(Vector2(99999, 99999))
	return _blocked


## Whether one of the mountain's gathering spots ("gather:mountain:<piece>") is out: outside the areas, or its area
## cleared.
static func spot_open(state: GameState, spot: String) -> bool:
	var layout: PlaceLayout = load(LAYOUT) as PlaceLayout
	var i: int = int(spot.get_slice(":", 2))
	if layout == null or i < 0 or i >= layout.pieces.size():
		return true
	var p: Vector3 = layout.pieces[i].position
	var area: int = area_at(Vector2(p.x, p.z))
	return area < 0 or area_done(state, area)


## D1347 (the owner: "each area has its own animals"): the mountain's animal spots by area (1–2 each); the areas with
## three give one to an area with none (the layout's spot number -> the area it lives in).
const ANIMAL_HOMES: Dictionary = {436: 6, 442: 3}


## The area the animal at layout spot `index` (standing at `at`) lives in.
static func animal_area(index: int, at: Vector3) -> int:
	return int(ANIMAL_HOMES.get(index, area_at(Vector2(at.x, at.z))))


## Whether the mountain animal at `spot` can be seen and caught: its area is open.
static func animal_open(state: GameState, spot: String) -> bool:
	var layout: PlaceLayout = load(LAYOUT) as PlaceLayout
	var i: int = int(spot.get_slice(":", 2))
	if layout == null or i < 0 or i >= layout.pieces.size():
		return false
	var area: int = animal_area(i, layout.pieces[i].position)
	return area >= 0 and is_open(state, area)


static func is_man_made(p: PlacePiece) -> bool:
	var path: String = p.model.resource_path if p.model != null else ""
	for word: String in MAN_MADE:
		if path.contains(word):
			return true
	return false


## The objects covering an area (the same every time): [{i, kind, model, pos, yaw, scale}].
static func objects(area: int) -> Array:
	if _objects.has(area):
		return _objects[area]
	var out: Array = []
	var r: Rect2 = area_rect(area)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("mountain_area_%d" % area)
	var kinds: Array = KINDS.keys()
	kinds.sort()
	var total: float = 0.0
	for k: Variant in kinds:
		total += float(KINDS[k].weight)
	var stops: PackedVector2Array = blocked()
	var layout: PlaceLayout = load(LAYOUT) as PlaceLayout
	var paths: Array[Rect2] = []  # (the mountain's paths stay walkable)
	if layout != null:
		for st: Rect2 in layout.streets:
			paths.append(st.grow(1.2))
		if layout.street.size != Vector2.ZERO:
			paths.append(layout.street.grow(1.2))
	var nx: int = int(r.size.x / CELL)
	var ny: int = int(r.size.y / CELL)
	for gy: int in ny:
		for gx: int in nx:
			if rng.randf() < BARE:
				continue
			var at := r.position + Vector2((gx + 0.5) * r.size.x / nx, (gy + 0.5) * r.size.y / ny) \
				+ Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
			var near: bool = paths.any(func(pr: Rect2) -> bool: return pr.has_point(at))
			for s: Vector2 in stops:
				if s.distance_to(at) < KEEP_CLEAR:
					near = true
					break
			if near:
				continue
			var roll: float = rng.randf() * total
			var kind: String = String(kinds[0])
			for k: Variant in kinds:
				roll -= float(KINDS[k].weight)
				if roll <= 0.0:
					kind = String(k)
					break
			var spec: Dictionary = KINDS[kind]
			var models: Array = spec.models
			out.append({"i": out.size(), "kind": kind, "model": String(models[rng.randi() % models.size()]), "pos": at,
				"yaw": rng.randf_range(0.0, 360.0), "scale": float(spec.scale) * rng.randf_range(0.85, 1.15)})
	_objects[area] = out
	return out


## The object the area's chest lies hidden under.
static func chest_under(area: int) -> int:
	var list: Array = objects(area)
	if list.is_empty():
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("mountain_chest_%d" % area)
	return rng.randi() % list.size()


static func _m(state: GameState) -> Dictionary:
	if state.mountain.is_empty():
		state.mountain = {"open": [FIRST], "hits": {}, "cleared": {}, "chest": {}, "caught": {}}
	return state.mountain


static func is_open(state: GameState, area: int) -> bool:
	# (D1063: by value: a save's numbers come back as 4.0, and [4.0].has(4) is false)
	return (_m(state).get("open", []) as Array).any(func(v: Variant) -> bool: return int(v) == area)


static func is_cleared(state: GameState, area: int, index: int) -> bool:
	return (_m(state).get("cleared", {}) as Dictionary).has("%d:%d" % [area, index])


static func hits(state: GameState, area: int, index: int) -> int:
	return int((_m(state).get("hits", {}) as Dictionary).get("%d:%d" % [area, index], 0))


static func swings_of(area: int, index: int) -> int:
	var list: Array = objects(area)
	return need_of(KINDS[String(list[index].kind)]) if index >= 0 and index < list.size() else 0


## The clicks an object of `spec` needs (D1343: a tenth of its swings).
static func need_of(spec: Dictionary) -> int:
	return maxi(1, int(ceil(float(spec.swings) / CLICK_SCALE)))


## How much of an area is cleared (0..1).
static func progress(state: GameState, area: int) -> float:
	var list: Array = objects(area)
	if list.is_empty():
		return 1.0
	var n: int = 0
	for o: Dictionary in list:
		if is_cleared(state, area, int(o.i)):
			n += 1
	return float(n) / list.size()


static func area_done(state: GameState, area: int) -> bool:
	return progress(state, area) >= 1.0


## D1070 (the owner: "only open the next area of the mountain when the one before is fully cleared: rocks, trees,
## animals, brush, herbs, clay…"; D847 had let any area beside an open one open): every object of it cleared and its
## animal caught (once).
static func area_complete(state: GameState, area: int) -> bool:
	return area_done(state, area) and (_m(state).get("caught", {}) as Dictionary).has(str(area))


static func chest_shown(state: GameState, area: int) -> bool:
	return is_cleared(state, area, chest_under(area)) and not (_m(state).get("chest", {}) as Dictionary).has(str(area))


## Whether the area's rare animal is out (half cleared, not caught this game day).
static func animal_out(state: GameState, area: int) -> bool:
	return is_open(state, area) and progress(state, area) >= 0.5 \
		and int((_m(state).get("caught", {}) as Dictionary).get(str(area), -1)) != int(state.today.get("day", 0))


## The areas that can be opened next: beside an open one, not open.
## D847 (the owner: "got the permit but still can't clear the mountain"): the next area needed the one beside it
## cleared to the last object first (hundreds of swings), which the permit's card never made clear: the permit and the
## Town level are the gate now; any area beside an open one can be opened.
static func openable(state: GameState) -> Array[int]:
	var out: Array[int] = []
	for a: Variant in _m(state).get("open", []):
		if not area_complete(state, int(a)):  # (D1070: only beside an area cleared to the end)
			continue
		for n: int in neighbours(int(a)):
			if not is_open(state, n) and not out.has(n):
				out.append(n)
	return out


static func level_for_next(state: GameState) -> int:
	return AREA_LEVELS[clampi((_m(state).get("open", []) as Array).size(), 0, AREA_LEVELS.size() - 1)]


static func whole_done(state: GameState) -> bool:
	for a: int in GRID.x * GRID.y:
		if not area_done(state, a):
			return false
	return true


# --- requests -----------------------------------------------------------------------------------------------------------

func _mountain_swing(r: BackendRequest) -> BackendResult:
	var area: int = int(r.payload.get("area", -1))
	var index: int = int(r.payload.get("index", -1))
	var by := String(r.payload.get("by", ""))
	var list: Array = objects(area)
	if area < 0 or index < 0 or index >= list.size() or not is_open(game, area):
		return BackendResult.refuse("", &"bad_request")
	if is_cleared(game, area, index):
		return BackendResult.refuse("", &"not_ready")
	var spec: Dictionary = KINDS[String(list[index].kind)]
	var tool: String = String(spec.tool)
	# (D1362, the owner: "the bee nest shows 100% but asks for a sickle; the area stays at 98%": hits made before D1343
	# cut the clicks to a tenth can reach past what it needs now; such an object is done: it clears with no tool)
	var worn_down: bool = hits(game, area, index) >= need_of(spec)
	if int(game.farm_items.get(tool, 0)) <= 0 and not worn_down:
		return BackendResult.refuse("", &"needs_tool")
	var m: Dictionary = _m(game)
	var n: int = maxi(1, int(r.payload.get("swings", 1)))
	if by.is_empty():  # (the player's own pace: about 5 a second, counted from their last swing)
		var since: float = float(game.now() - int(m.get("swung_at", game.now() - 2)))
		n = mini(n, int(ceil(maxf(since, 1.0) * SWINGS_A_SECOND)) + 2)
		m["swung_at"] = game.now()
	else:
		n = mini(n, HELPER_SWINGS)
	var key: String = "%d:%d" % [area, index]
	var was_hits: int = int((m.hits as Dictionary).get(key, 0))
	var need: int = need_of(spec)
	if worn_down:
		n = 0
	elif by.is_empty():  # (D1349, the owner: "each click on the object counts as one tool use": a use a swing, the
		# swings past its last use not made)
		n = mini(n, need - was_hits)
		var made: int = 0
		while made < n and MarketRules.use_tool(game, tool):
			made += 1
		if made == 0:
			return BackendResult.refuse("", &"needs_tool")
		n = made
	var now_hits: int = was_hits + n
	# D1073 (the owner: "it drops materials while clearing the mountain, but much less than the forest"): bits of its
	# main good fall as it gives way, at a quarter, half and three quarters (1-2 each), on top of the haul at the end
	var bits: Dictionary = {}
	var main: String = String((spec.finds[0] as Array)[0])
	for q: float in [0.25, 0.5, 0.75]:
		var mark: int = int(ceil(need * q))
		if was_hits < mark and now_hits >= mark and game.items.has(StringName(main)):
			var k0: int = 1 + absi(hash(key + str(q))) % 2
			game.add_item(StringName(main), k0)
			bits[main] = int(bits.get(main, 0)) + k0
	if now_hits < need:
		m.hits[key] = now_hits
		if not bits.is_empty():
			game.notify()
		return BackendResult.accept("", {"hits": now_hits, "need": need, "cleared": false, "bits": bits})
	(m.hits as Dictionary).erase(key)
	m.cleared[key] = true
	if not by.is_empty() and not worn_down:  # (a helper's: one use for the whole object, as before)
		MarketRules.use_tool(game, tool)
	var got: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key + str(game.now()))
	for f: Variant in spec.finds:
		var fa: Array = f
		if rng.randf() <= float(fa[3]) and game.items.has(StringName(String(fa[0]))):
			var k: int = int(round(rng.randi_range(int(fa[1]), int(fa[2])) * HAUL))  # (D1073: half as much again)
			game.add_item(StringName(String(fa[0])), k)
			got[String(fa[0])] = int(got.get(String(fa[0]), 0)) + k
	game.add_xp(maxi(1, int(spec.swings) / 40))  # (by its old swings: the same experience as before D1343)
	game.record(&"gather")
	game.record(&"clear_mountain")
	var done: bool = area_done(game, area)
	if done:
		game.add_xp(60)
	game.notify()
	return BackendResult.accept("", {"hits": need, "need": need, "cleared": true, "got": got, "chest": index == chest_under(area), "area": area,
		"area_done": done, "whole": done and whole_done(game)})


func _mountain_chest(r: BackendRequest) -> BackendResult:
	var area: int = int(r.payload.get("area", -1))
	if not chest_shown(game, area):
		return BackendResult.refuse("", &"not_ready")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("chest_open_%d_%d" % [area, game.now()])
	var got: Dictionary = {}
	for g: Variant in CHEST_GOODS:
		var ga: Array = g
		var k: int = rng.randi_range(int(ga[1]), int(ga[2])) + area
		game.add_item(StringName(String(ga[0])), k)
		got[String(ga[0])] = k
	for rare: Array in [["land_deed", 0.35], ["koban", 0.25]]:
		if rng.randf() < float(rare[1]) and game.items.has(StringName(String(rare[0]))):
			game.add_item(StringName(String(rare[0])), 1)
			got[String(rare[0])] = 1
	var coins: int = 400 + area * 150
	var kokoro: int = 3 + area
	game.coins += coins
	game.fox += kokoro
	game.earn("chests", coins, kokoro)
	_m(game).chest[str(area)] = true
	game.notify()
	return BackendResult.accept("", {"items": got, "coins": coins, "kokoro": kokoro})


func _mountain_catch(r: BackendRequest) -> BackendResult:
	var area: int = int(r.payload.get("area", -1))
	if area < 0 or area >= ANIMALS.size() or not animal_out(game, area):
		return BackendResult.refuse("", &"not_ready")
	if not MarketRules.use_tool(game, "tool_trap"):  # (D1347, the owner: "to catch it needs tools, no feed": the trap;
		return BackendResult.refuse("", &"needs_tool_trap")  # the net is the bugs')
	var animal: String = ANIMALS[area]
	var good: String = String(ANIMAL_GOODS.get(animal, "hare"))
	var n: int = 1 + area / 3
	if game.items.has(StringName(good)):
		game.add_item(StringName(good), n)
	game.record(StringName("catch_" + animal))
	game.record(&"wild_catch")
	game.record(&"mountain_animal")  # (polish-05 Chapter 13)
	game.add_xp(20)
	_m(game).caught[str(area)] = int(game.today.get("day", 0))
	game.notify()
	return BackendResult.accept("", {"animal": animal, "item": good, "count": n})


func _mountain_open(r: BackendRequest) -> BackendResult:
	var area: int = int(r.payload.get("area", -1))
	if not openable(game).has(area):
		return BackendResult.refuse("", &"bad_request")
	if game.level < level_for_next(game):
		return BackendResult.refuse("", &"locked")
	if game.count(&"mountain_permit") < 1:
		return BackendResult.refuse("", &"needs_permit")
	game.add_item(&"mountain_permit", -1)
	(_m(game).open as Array).append(area)
	game.notify()
	return BackendResult.accept("", {"area": area})


func _permit_request(_r: BackendRequest) -> BackendResult:
	var m: Dictionary = _m(game)
	if m.has("permit"):
		return BackendResult.refuse("", &"queue_full")
	if game.coins < PERMIT_COINS:
		return BackendResult.refuse("", &"not_enough_coins")
	if game.fox < PERMIT_KOKORO:
		return BackendResult.refuse("", &"not_enough_fox")
	for id: Variant in PERMIT_ITEMS:
		if game.count(StringName(String(id))) < int(PERMIT_ITEMS[id]):
			return BackendResult.refuse("", &"not_enough_materials")
	game.coins -= PERMIT_COINS
	game.fox -= PERMIT_KOKORO
	game.spend("permits", PERMIT_COINS, PERMIT_KOKORO)
	for id: Variant in PERMIT_ITEMS:
		game.add_item(StringName(String(id)), -int(PERMIT_ITEMS[id]))
	m["permit"] = {"ready_at": game.now() + (8 if game.quick() else PERMIT_WAIT)}
	game.notify()
	return BackendResult.accept("", m.permit.duplicate())


func _permit_collect(_r: BackendRequest) -> BackendResult:
	var m: Dictionary = _m(game)
	if not m.has("permit") or game.now() < int((m.permit as Dictionary).get("ready_at", 0)):
		return BackendResult.refuse("", &"not_ready")
	m.erase("permit")
	game.add_item(&"mountain_permit", 1)
	game.notify()
	return BackendResult.accept("", {"item": "mountain_permit"})
