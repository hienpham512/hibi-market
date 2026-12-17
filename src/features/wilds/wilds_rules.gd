class_name WildsRules
extends RefCounted
## D695 (the owner: "make the forest and the mountain more interesting to play; look at what draws players back in
## Stardew Valley"): what makes Stardew's woods and hills worth a visit every day is that they are never the same: new
## forage lying about each morning by the season, artifact spots wriggling in the dirt, a chest someone hid, a shy
## spirit to meet. So each game day (24 minutes) the forest and the mountain get:
##   forage   8 wild things lying about a place (its season's: bamboo shoots and mugwort in spring, berries in summer,
##            matsutake and persimmons in autumn, yuzu in winter; moss and honey any time); picked by hand, 1–2 each;
##            now and then a rare one (ancient tea on the mountain, a whole wild honeycomb);
##   digs     3 small mounds that twitch: dug with a shovel (one use) they give clay, iron, stone, moss, a lost hairpin,
##            and rarely a gold koban or a land deed;
##   chest    one, hidden in the forest or on the mountain: coins, kokorozuke and materials, once;
##   kodama   a tree spirit, sometimes (2 days in 3), somewhere in the forest: found, it leaves kokorozuke and a gift.
## Rules only: WildsView shows them; GamePlay asks.

const PLACES: Dictionary = {"forest": ["res://data/terrain/forest_world.tres", Rect2(-56.0, -44.0, 112.0, 86.0)],
	"mountain": ["res://data/terrain/mountain_world.tres", Rect2(-46.0, -36.0, 92.0, 70.0)]}
const FORAGE_A_PLACE: int = 8
const DIGS_A_PLACE: int = 3
const SEASON_FORAGE: Dictionary = {"spring": ["bamboo_shoot", "yomogi", "ume"], "summer": ["blueberry", "yusura", "kuwa"],
	"autumn": ["matsutake", "persimmon", "chestnut", "kiku"], "winter": ["yuzu", "koke"]}
const ANY_FORAGE: Array[String] = ["koke", "honey"]
const RARE_FORAGE: Dictionary = {"forest": "honeycomb", "mountain": "ancient_tea"}
const DIG_LOOT: Array = [["clay", 30.0, 2, 4], ["iron_ore", 20.0, 1, 3], ["stone", 25.0, 2, 5], ["koke", 12.0, 1, 3],
	["lost_kanzashi", 7.0, 1, 1], ["koban", 3.0, 1, 1], ["land_deed", 1.0, 1, 1]]

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"wilds_new", &"wilds_pick", &"wilds_dig", &"wilds_chest", &"wilds_kodama"]:
		backend.register(action, Callable(self, "_" + String(action)))


static func today(state: GameState) -> int:
	return MarketRules.game_day(state.now())


## The day's wilds made (once a game day): positions on dry, gentle ground inside each place.
func _wilds_new(_r: BackendRequest) -> BackendResult:
	var day: int = today(game)
	if int(game.wilds.get("day", -1)) == day:
		return BackendResult.refuse("", &"already")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("wilds" + str(day))
	var season: String = Weather.season_of(game.now())
	var out: Dictionary = {"day": day, "forage": [], "digs": [], "chest": {}, "kodama": {}}
	var uid: int = 0
	for place: String in PLACES:
		var spots: Array = _dry_spots(place, rng, FORAGE_A_PLACE + DIGS_A_PLACE + 2)
		var pool: Array = (SEASON_FORAGE.get(season, []) as Array) + ANY_FORAGE
		for k: int in mini(FORAGE_A_PLACE, spots.size()):
			var item: String = String(pool[rng.randi() % pool.size()])
			var rare: bool = rng.randf() < 0.08
			if rare:
				item = String(RARE_FORAGE.get(place, item))
			if not game.items.has(StringName(item)):
				continue
			uid += 1
			(out.forage as Array).append({"id": "f%d" % uid, "place": place, "x": spots[k].x, "z": spots[k].y, "item": item,
				"rare": rare})
		for k: int in range(FORAGE_A_PLACE, mini(FORAGE_A_PLACE + DIGS_A_PLACE, spots.size())):
			uid += 1
			(out.digs as Array).append({"id": "d%d" % uid, "place": place, "x": spots[k].x, "z": spots[k].y})
	var chest_place: String = "forest" if rng.randf() < 0.5 else "mountain"
	var hide: Array = _dry_spots(chest_place, rng, 1)
	if not hide.is_empty():
		out["chest"] = {"place": chest_place, "x": hide[0].x, "z": hide[0].y, "opened": false}
	if rng.randf() < 0.67:
		var meet: Array = _dry_spots("forest", rng, 1)
		if not meet.is_empty():
			out["kodama"] = {"place": "forest", "x": meet[0].x, "z": meet[0].y, "met": false}
	game.wilds = out
	game.notify()
	return BackendResult.accept("", {})


## Points on dry, gentle ground in a place (its terrain's heights, a little above the water), spread apart.
func _dry_spots(place: String, rng: RandomNumberGenerator, n: int) -> Array:
	var spec: Array = PLACES[place]
	var terrain := load(String(spec[0])) as WorldTerrain
	var area: Rect2 = spec[1]
	var out: Array = []
	var tries: int = 0
	while out.size() < n and tries < n * 40:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if terrain != null:
			var h: float = terrain.height(p.x, p.y)
			if h < LookDev.WATER_LEVEL + 0.15:
				continue
			var slope: float = absf(terrain.height(p.x + 1.0, p.y) - h) + absf(terrain.height(p.x, p.y + 1.0) - h)
			if slope > 0.6:
				continue
		if out.any(func(q: Vector2) -> bool: return q.distance_to(p) < 6.0):
			continue
		out.append(p)
	return out


func _find(list_key: String, id: String) -> Dictionary:
	for e: Variant in game.wilds.get(list_key, []):
		if String((e as Dictionary).id) == id:
			return e
	return {}


func _wilds_pick(r: BackendRequest) -> BackendResult:
	var e: Dictionary = _find("forage", String(r.payload.get("id", "")))
	if e.is_empty():
		return BackendResult.refuse("", &"bad_request")
	(game.wilds.forage as Array).erase(e)
	var n: int = 1 if bool(e.get("rare", false)) else 1 + (hash(String(e.id)) % 2)
	game.add_item(StringName(String(e.item)), n)
	game.record(&"forage")
	game.record(&"gather")
	game.notify()
	return BackendResult.accept("", {"item": String(e.item), "count": n, "rare": bool(e.get("rare", false))})


func _wilds_dig(r: BackendRequest) -> BackendResult:
	var e: Dictionary = _find("digs", String(r.payload.get("id", "")))
	if e.is_empty():
		return BackendResult.refuse("", &"bad_request")
	if not MarketRules.use_tool(game, "tool_shovel"):
		return BackendResult.refuse("", &"no_tool")
	(game.wilds.digs as Array).erase(e)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(e.id) + str(game.now()))
	var total: float = 0.0
	for l: Array in DIG_LOOT:
		total += float(l[1])
	var pick: float = rng.randf() * total
	var got: Array = DIG_LOOT[0]
	for l: Array in DIG_LOOT:
		if pick < float(l[1]):
			got = l
			break
		pick -= float(l[1])
	var n: int = rng.randi_range(int(got[2]), int(got[3]))
	game.add_item(StringName(String(got[0])), n)
	game.record(&"dig")
	game.record(&"gather")
	game.notify()
	return BackendResult.accept("", {"item": String(got[0]), "count": n, "rare": float(got[1]) <= 3.0})


func _wilds_chest(_r: BackendRequest) -> BackendResult:
	var c: Dictionary = game.wilds.get("chest", {})
	if c.is_empty() or bool(c.get("opened", false)):
		return BackendResult.refuse("", &"bad_request")
	c["opened"] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("chest" + str(game.wilds.day))
	var coins: int = 200 + rng.randi_range(0, 8) * 50 + game.level * 20
	var kokoro: int = rng.randi_range(5, 15)
	game.coins += coins
	game.fox += kokoro
	game.earn("chest", coins, kokoro)
	var items: Dictionary = {}
	for id: String in ["plank", "rope", "iron_ore", "clay", "koke"].slice(0, 5):
		if rng.randf() < 0.45 and game.items.has(StringName(id)):
			items[id] = rng.randi_range(2, 5)
	for id: Variant in items:
		game.add_item(StringName(String(id)), int(items[id]))
	game.record(&"chest")
	game.notify()
	return BackendResult.accept("", {"coins": coins, "kokoro": kokoro, "items": items})


func _wilds_kodama(_r: BackendRequest) -> BackendResult:
	var k: Dictionary = game.wilds.get("kodama", {})
	if k.is_empty() or bool(k.get("met", false)):
		return BackendResult.refuse("", &"bad_request")
	k["met"] = true
	var kokoro: int = 8 + (hash(str(game.wilds.day)) % 8)
	game.fox += kokoro
	var season: String = Weather.season_of(game.now())
	var pool: Array = (SEASON_FORAGE.get(season, ["koke"]) as Array)
	var gift: String = String(pool[hash(str(game.wilds.day) + "k") % pool.size()])
	if game.items.has(StringName(gift)):
		game.add_item(StringName(gift), 3)
	game.record(&"kodama")
	game.notify()
	return BackendResult.accept("", {"kokoro": kokoro, "item": gift, "count": 3})
