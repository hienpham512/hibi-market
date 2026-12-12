class_name HouseRules
extends RefCounted
## D260, polish-02 #2 (the owner: "rebuild the farmhouse and its decoration footprints the way Hibi Town's farmhouse is
## made"): the farmhouse is furnished like Hibi Town's house: each piece stands where the player puts it (a 25 cm grid,
## four turns), takes the floor its model needs (its footprint), and can't overlap another piece, the hearth or the
## walls; the room it stands in decides whether it suits (no futon in the kitchen). Rules (a request each):
##   place_furniture {piece, x, z, turn}   from the furniture box (free) or bought; returns its id
##   move_furniture  {id, x, z, turn}      moved or turned
##   clear_furniture {id}                  back into the furniture box
##   undo_furniture  {id}                  a piece placed this session taken back (its coins back if it was bought)
##   sell_furniture  {id}                  polish-03 #8: sold back for half its price
##   destroy_furniture {id}                polish-03 #8: taken away for nothing
## x, z: metres from the house's middle (FarmhouseInterior builds the house round the same numbers).

## Polish-03 #29 (the owner: "make the farmhouse 2× bigger, with more rooms to unlock, like Hibi Town"): a house of
## 20 × 12 m and its engawa (was 14 × 8), nine rooms; it starts with five (the kitchen, the living room, the bedroom,
## the bathroom and the engawa) and opens the others in three steps ("Make it bigger", Hibi Town's house upgrade).
const ROOMS: Array[String] = ["kitchen", "living", "tea_room", "study", "genkan", "bedroom", "bathroom", "guest_room", "storeroom", "engawa"]
const ROOM_NAMES: Dictionary = {"kitchen": "Kitchen", "living": "Living room", "tea_room": "Tea room", "study": "Study",
	"genkan": "Entrance", "bedroom": "Bedroom", "bathroom": "Bathroom", "guest_room": "Guest room", "storeroom": "Storeroom", "engawa": "Engawa"}
const _WORDS: Array = ["Kitchen", "Living room", "Bedroom", "Bathroom", "Engawa", "Tea room", "Study", "Entrance", "Guest room", "Storeroom"]  # i18n
## The rooms on the floor (x, z, width, depth; metres from the house's middle); the engawa is outside the walls.
const RECTS: Dictionary = {
	"kitchen": Rect2(-10.0, -7.0, 5.0, 6.0), "living": Rect2(-5.0, -7.0, 6.0, 6.0), "tea_room": Rect2(1.0, -7.0, 4.5, 6.0),
	"study": Rect2(5.5, -7.0, 4.5, 6.0), "genkan": Rect2(-10.0, -1.0, 4.0, 6.0), "bedroom": Rect2(-6.0, -1.0, 5.0, 6.0),
	"bathroom": Rect2(-1.0, -1.0, 3.5, 6.0), "guest_room": Rect2(2.5, -1.0, 4.0, 6.0), "storeroom": Rect2(6.5, -1.0, 3.5, 6.0),
	"engawa": Rect2(-10.0, 5.0, 20.0, 1.6),
}
## The house size each room opens at (1: from the start).
const ROOM_LEVEL: Dictionary = {"kitchen": 1, "living": 1, "bedroom": 1, "bathroom": 1, "engawa": 1, "genkan": 2, "tea_room": 2,
	"study": 3, "guest_room": 3, "storeroom": 4}
## Each "Make it bigger": [coins, Town level].
const HOUSE_STEPS: Array = [[2000, 4], [5000, 7], [10000, 10]]
## How each room's floor is made (the interior draws it).
const FLOOR_KIND: Dictionary = {"kitchen": "doma", "living": "tatami", "tea_room": "tatami", "study": "tatami", "genkan": "stone",
	"bedroom": "tatami", "bathroom": "slats", "guest_room": "tatami", "storeroom": "planks", "engawa": "engawa"}
## The rooms before polish-03 #29 (an older save's furniture is moved into the same room of the bigger house).
const OLD_RECTS: Dictionary = {"kitchen": Rect2(-7.0, -5.0, 5.0, 8.0), "living": Rect2(-2.0, -5.0, 5.0, 8.0),
	"bedroom": Rect2(3.0, -5.0, 4.0, 4.5), "bathroom": Rect2(3.0, -0.5, 4.0, 3.5), "engawa": Rect2(-7.0, 3.0, 14.0, 1.6)}
## The irori hearth in the living room (nothing stands on it).
const HEARTH: Rect2 = Rect2(-2.6, -4.6, 1.2, 1.2)
const GRID: float = 0.25
const WALL_GAP: float = 0.05
## piece -> [name, coins, the room it suits ("" any), footprint width, depth (m, from its model), what it does: "" a
## piece, "light" it glows and lights the room round it, "anim" something in it moves]
const FURNITURE: Dictionary = {
	"kotatsu": ["Kotatsu table", 180, "living", 0.95, 0.95, ""], "futon": ["Futon", 120, "bedroom", 1.0, 2.0, ""],
	"tansu": ["Tansu chest", 220, "", 1.0, 0.55, ""], "chabudai": ["Low table", 90, "", 0.9, 0.9, ""],
	"zabuton": ["Floor cushions", 40, "", 1.25, 0.55, ""], "kamado": ["Kamado stove", 260, "kitchen", 1.2, 0.74, "light"],
	"ofuro": ["Wooden bath", 300, "bathroom", 1.75, 1.22, ""], "kakejiku": ["Hanging scroll", 110, "", 0.66, 0.11, ""],
	"ikebana": ["Ikebana", 80, "", 0.4, 0.4, ""], "tea_set": ["Tea set", 60, "", 0.5, 0.35, ""],
	"byobu": ["Folding screen", 240, "", 1.78, 0.17, ""], "bookshelf": ["Bookshelf", 150, "", 0.9, 0.35, ""],
	"cat_bed": ["Cat's bed", 70, "", 0.6, 0.6, "anim"],
	# polish-03 #29: more pieces: lights that glow, pieces that move, and everyday things
	"andon": ["Andon lamp", 120, "", 0.4, 0.4, "light"], "chochin": ["Paper lantern stand", 90, "", 0.5, 0.5, "light"],
	"shokudai": ["Candle stand", 80, "", 0.3, 0.3, "light"], "hotaru_kago": ["Firefly cage", 150, "", 0.35, 0.35, "light"],
	"furin": ["Wind chime stand", 70, "", 0.4, 0.4, "anim"], "kingyo_bachi": ["Goldfish bowl", 110, "", 0.5, 0.5, "anim"],
	"hashira_dokei": ["Pendulum clock", 200, "", 0.5, 0.25, "anim"], "maneki_neko": ["Beckoning cat", 160, "", 0.3, 0.3, "anim"],
	"bonsai": ["Bonsai", 130, "", 0.5, 0.4, ""], "go_ban": ["Go board", 140, "", 0.5, 0.5, ""],
	"fuzukue": ["Writing desk", 120, "", 0.9, 0.5, ""], "shamisen": ["Shamisen on its stand", 180, "", 0.5, 0.35, ""],
	"kimono_rack": ["Kimono rack", 220, "", 1.6, 0.4, ""], "kome_bitsu": ["Rice chest", 100, "kitchen", 0.7, 0.5, ""],
}
const _WORDS_F: Array = ["Kotatsu table", "Futon", "Tansu chest", "Low table", "Floor cushions", "Kamado stove", "Wooden bath",  # i18n
	"Hanging scroll", "Ikebana", "Tea set", "Folding screen", "Bookshelf", "Cat's bed"]  # i18n
const _WORDS_F2: Array = ["Andon lamp", "Paper lantern stand", "Candle stand", "Firefly cage", "Wind chime stand", "Goldfish bowl",  # i18n
	"Pendulum clock", "Beckoning cat", "Bonsai", "Go board", "Writing desk", "Shamisen on its stand", "Kimono rack", "Rice chest"]  # i18n

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"place_furniture", &"move_furniture", &"clear_furniture", &"undo_furniture", &"sell_furniture", &"destroy_furniture",
			&"upgrade_house", &"house_lights", &"set_room_look"]:
		backend.register(action, Callable(self, "_" + String(action)))


## What a piece does: "" (a piece), "light" (it glows), "anim" (something in it moves).
static func kind_of(piece: String) -> String:
	var spec: Array = FURNITURE.get(piece, [])
	return String(spec[5]) if spec.size() > 5 else ""


static func suits(piece: String, room: String) -> bool:
	var r: String = String(FURNITURE[piece][2])
	return r.is_empty() or r == room


## The pieces bought but not placed (the furniture box): piece -> count.
static func boxed(state: GameState) -> Dictionary:
	return state.house_rooms.get("_box", {})


## The floor a piece takes standing at x, z turned `turn` quarters.
static func footprint(piece: String, x: float, z: float, turn: int) -> Rect2:
	var spec: Array = FURNITURE[piece]
	var s := Vector2(float(spec[3]), float(spec[4]))
	if turn % 2 == 1:
		s = Vector2(s.y, s.x)
	return Rect2(Vector2(x, z) - s * 0.5, s)


## The room a point is in ("" outside the house).
static func room_at(x: float, z: float) -> String:
	for id: String in ROOMS:
		if (RECTS[id] as Rect2).has_point(Vector2(x, z)):
			return id
	return ""


## The placed pieces: [{id, piece, x, z, turn, paid}]. A save from before #2 (pieces on numbered spots) is turned into
## places once, where those spots stood.
static func items(state: GameState) -> Array:
	if state.house_rooms.has("_items") and not state.house_rooms.has("_v2"):  # (polish-03 #29: into the bigger house)
		for it: Variant in state.house_rooms["_items"]:
			var d: Dictionary = it
			for room: String in OLD_RECTS:
				var old: Rect2 = OLD_RECTS[room]
				if old.has_point(Vector2(float(d.x), float(d.z))):
					var nr: Rect2 = RECTS[room]
					var off: Vector2 = Vector2(float(d.x), float(d.z)) - old.position
					var at: Vector2 = nr.position + Vector2(minf(off.x, nr.size.x - 0.5), minf(off.y, nr.size.y - 0.5))
					d.x = _snap(at.x)
					d.z = _snap(at.y)
					break
		state.house_rooms["_v2"] = true
	if not state.house_rooms.has("_items"):
		var out: Array = []
		var n: int = 0
		for room: String in ROOMS:
			var placed: Dictionary = state.house_rooms.get(room, {})
			for slot: Variant in placed:
				var at: Vector2 = old_spot(room, int(slot))
				n += 1
				out.append({"id": "h%d" % n, "piece": String(placed[slot]), "x": at.x, "z": at.y, "turn": 0, "paid": 0})
			state.house_rooms.erase(room)
		state.house_rooms["_items"] = out
		state.house_rooms["_next"] = n + 1
		state.house_rooms["_v2"] = true  # (laid out on the bigger house's rooms already)
	return state.house_rooms["_items"]


## Where a room's numbered spot was before #2 (three along the back, three nearer the front; the engawa's six in a row).
static func old_spot(room: String, s: int) -> Vector2:
	var r: Rect2 = RECTS[room]
	if room == "engawa":
		return Vector2(r.position.x + r.size.x * (float(s) + 0.5) / 6.0, r.get_center().y)
	var col: int = s % 3
	var back: bool = s < 3
	var x: float = r.position.x + r.size.x * (0.2 + 0.3 * col)
	var z: float = r.position.y + (0.75 if back else r.size.y * 0.6)
	if room == "living" and not back and col == 1:
		z += 1.4
	return Vector2(x, z)


## Polish-03 #29: how big the house is now (1..4), and whether a room is open.
static func house_level(state: GameState) -> int:
	return int(state.house_rooms.get("_level", 1))


static func room_open(state: GameState, room: String) -> bool:
	return int(ROOM_LEVEL.get(room, 99)) <= house_level(state)


## Polish-04 #24 (the owner: "change wall and floor designs, like Hibi Town's interior build mode with rooms"): the
## designs a room's floor and walls can take ([name, colour, detail texture, its scale]). Free to change (cozy).
const FLOOR_LOOKS: Dictionary = {
	"tatami": ["Tatami", Color(0.80, 0.76, 0.52), "straw", 1.6], "wood_honey": ["Honey boards", Color(0.70, 0.50, 0.31), "wood", 0.9],
	"wood_dark": ["Dark cedar boards", Color(0.40, 0.27, 0.18), "wood", 0.9], "planks": ["Plain planks", Color(0.56, 0.40, 0.26), "wood", 0.9],
	"stone": ["Flagstones", Color(0.50, 0.48, 0.45), "stone", 0.8], "doma": ["Beaten earth", Color(0.58, 0.47, 0.36), "stone", 0.35],
	"slats": ["Bath slats", Color(0.74, 0.58, 0.40), "wood", 1.2], "carpet_indigo": ["Indigo rug", Color(0.22, 0.28, 0.46), "straw", 2.0],
}
const WALL_LOOKS: Dictionary = {
	"plaster_cream": ["Cream plaster", Color(0.92, 0.88, 0.79), "plaster", 0.6], "plaster_ochre": ["Ochre clay", Color(0.80, 0.62, 0.40), "plaster", 0.6],
	"plaster_rose": ["Sakura plaster", Color(0.90, 0.74, 0.72), "plaster", 0.6], "wood_panel": ["Wood panels", Color(0.52, 0.36, 0.22), "wood", 0.8],
	"indigo_cloth": ["Indigo cloth", Color(0.20, 0.25, 0.42), "paper", 1.0], "bamboo": ["Bamboo screen", Color(0.70, 0.66, 0.40), "straw", 1.2],
}
const _WORDS_LOOKS: Array = ["Tatami", "Honey boards", "Dark cedar boards", "Plain planks", "Flagstones", "Beaten earth", "Bath slats",  # i18n
	"Indigo rug", "Cream plaster", "Ochre clay", "Sakura plaster", "Wood panels", "Indigo cloth", "Bamboo screen"]  # i18n


## A room's floor or wall design (its default when none was chosen).
static func room_look(state: GameState, room: String, part: String) -> String:
	var looks: Dictionary = state.house_rooms.get("_looks", {})
	var mine: Dictionary = looks.get(room, {})
	if mine.has(part):
		return String(mine[part])
	if part == "floor":
		return {"engawa": "engawa"}.get(room, String(FLOOR_KIND.get(room, "tatami")))
	return "plaster_cream"


##   set_room_look {room, floor?, wall?}: an open room's floor and/or walls in one of the designs.
func _set_room_look(r: BackendRequest) -> BackendResult:
	var room := String(r.payload.get("room", ""))
	if not ROOMS.has(room) or room == "engawa":
		return BackendResult.refuse("", &"bad_request")
	if not room_open(game, room):
		return BackendResult.refuse("", &"room_closed")
	var f := String(r.payload.get("floor", ""))
	var w := String(r.payload.get("wall", ""))
	if (not f.is_empty() and not FLOOR_LOOKS.has(f)) or (not w.is_empty() and not WALL_LOOKS.has(w)) or (f.is_empty() and w.is_empty()):
		return BackendResult.refuse("", &"bad_request")
	var looks: Dictionary = game.house_rooms.get("_looks", {})
	var mine: Dictionary = looks.get(room, {})
	if not f.is_empty():
		mine["floor"] = f
	if not w.is_empty():
		mine["wall"] = w
	looks[room] = mine
	game.house_rooms["_looks"] = looks
	game.notify()
	return BackendResult.accept("", {"room": room, "floor": room_look(game, room, "floor"), "wall": room_look(game, room, "wall")})


## The lights inside on or off (the player's switch).
static func lights_on(state: GameState) -> bool:
	return bool(state.house_rooms.get("_lights", true))


## Can this piece stand here? "" or why not: out_of_house, wrong_room, room_closed, occupied.
static func fits(state: GameState, piece: String, x: float, z: float, turn: int, ignore_id: String = "") -> StringName:
	var rect: Rect2 = footprint(piece, x, z, turn)
	var room: String = room_at(x, z)
	if room.is_empty() or not (RECTS[room] as Rect2).grow(-WALL_GAP).encloses(rect):
		return &"out_of_house"  # (wholly inside one room: walls and partitions stay clear)
	if not room_open(state, room):
		return &"room_closed"  # (polish-03 #29: opened by making the house bigger)
	if not suits(piece, room):
		return &"wrong_room"
	if rect.grow(-0.02).intersects(HEARTH):
		return &"occupied"
	for it: Variant in items(state):
		if String(it.id) == ignore_id:
			continue
		if rect.grow(-0.02).intersects(footprint(String(it.piece), float(it.x), float(it.z), int(it.turn))):
			return &"occupied"
	return &""


static func _snap(v: float) -> float:
	return snappedf(v, GRID)


func _place_furniture(r: BackendRequest) -> BackendResult:
	var piece := String(r.payload.get("piece", ""))
	if not FURNITURE.has(piece):
		return BackendResult.refuse("", &"bad_request")
	var x: float = _snap(float(r.payload.get("x", 0.0)))
	var z: float = _snap(float(r.payload.get("z", 0.0)))
	var turn: int = posmod(int(r.payload.get("turn", 0)), 4)
	var why: StringName = fits(game, piece, x, z, turn)
	if why != &"":
		return BackendResult.refuse("", why)
	var box: Dictionary = boxed(game)
	var paid: int = 0
	if int(box.get(piece, 0)) > 0:  # (from the furniture box: free)
		box[piece] = int(box[piece]) - 1
	elif bool(r.payload.get("owned_only", false)):
		return BackendResult.refuse("", &"none_owned")  # (polish-03 #5: build mode places only what is in the box)
	else:
		var cost: int = int(FURNITURE[piece][1])
		if game.coins < cost:
			return BackendResult.refuse("", &"not_enough_coins")
		game.coins -= cost
		game.spend("decorations", cost)
		paid = cost
	var list: Array = items(game)
	var n: int = int(game.house_rooms.get("_next", list.size() + 1))
	var id := "h%d" % n
	game.house_rooms["_next"] = n + 1
	list.append({"id": id, "piece": piece, "x": x, "z": z, "turn": turn, "paid": paid})
	game.house_rooms["_box"] = box
	game.record(&"furniture")
	game.record(StringName("furnish_" + piece))  # (polish-03 #37: the Decorations book)
	game.notify()
	return BackendResult.accept("", {"piece": piece, "id": id})


func _find(id: String) -> Dictionary:
	for it: Variant in items(game):
		if String(it.id) == id:
			return it
	return {}


func _move_furniture(r: BackendRequest) -> BackendResult:
	var it: Dictionary = _find(String(r.payload.get("id", "")))
	if it.is_empty():
		return BackendResult.refuse("", &"bad_request")
	var x: float = _snap(float(r.payload.get("x", 0.0)))
	var z: float = _snap(float(r.payload.get("z", 0.0)))
	var turn: int = posmod(int(r.payload.get("turn", 0)), 4)
	var why: StringName = fits(game, String(it.piece), x, z, turn, String(it.id))
	if why != &"":
		return BackendResult.refuse("", why)
	it.x = x
	it.z = z
	it.turn = turn
	game.notify()
	return BackendResult.accept("", {"id": String(it.id)})


func _clear_furniture(r: BackendRequest) -> BackendResult:
	var it: Dictionary = _find(String(r.payload.get("id", "")))
	if it.is_empty():
		return BackendResult.refuse("", &"bad_request")
	items(game).erase(it)
	var box: Dictionary = boxed(game)
	box[String(it.piece)] = int(box.get(String(it.piece), 0)) + 1
	game.house_rooms["_box"] = box
	game.notify()
	return BackendResult.accept("", {"piece": String(it.piece)})


## Polish-03 #29 (Hibi Town's "Make it bigger · coins, from level N"): the next step of the house: its rooms open.
##   upgrade_house {}
func _upgrade_house(_r: BackendRequest) -> BackendResult:
	var lv: int = house_level(game)
	if lv - 1 >= HOUSE_STEPS.size():
		return BackendResult.refuse("", &"top_level")
	var step: Array = HOUSE_STEPS[lv - 1]
	if game.level < int(step[1]):
		return BackendResult.refuse("", &"locked")
	if game.coins < int(step[0]):
		return BackendResult.refuse("", &"not_enough_coins")
	game.coins -= int(step[0])
	game.spend("upgrades", int(step[0]))
	game.house_rooms["_level"] = lv + 1
	game.add_xp(30)
	game.record(&"upgrade")
	game.notify()
	return BackendResult.accept("", {"level": lv + 1})


## The lights inside, on or off (nothing is paid or given: the player's switch, kept in the save).
##   house_lights {on}
func _house_lights(r: BackendRequest) -> BackendResult:
	game.house_rooms["_lights"] = bool(r.payload.get("on", true))
	game.notify()
	return BackendResult.accept("", {"on": lights_on(game)})


func _sell_furniture(r: BackendRequest) -> BackendResult:
	var it: Dictionary = _find(String(r.payload.get("id", "")))
	if it.is_empty():
		return BackendResult.refuse("", &"bad_request")
	items(game).erase(it)
	var back: int = int(FURNITURE[String(it.piece)][1]) / 2
	game.coins += back
	game.earn("resale", back)
	game.notify()
	return BackendResult.accept("", {"coins": back})


func _destroy_furniture(r: BackendRequest) -> BackendResult:
	var it: Dictionary = _find(String(r.payload.get("id", "")))
	if it.is_empty():
		return BackendResult.refuse("", &"bad_request")
	items(game).erase(it)
	game.notify()
	return BackendResult.accept("", {})


## Cancel in the house's build mode: a piece placed this session goes back where it came from (coins or the box).
func _undo_furniture(r: BackendRequest) -> BackendResult:
	var it: Dictionary = _find(String(r.payload.get("id", "")))
	if it.is_empty():
		return BackendResult.refuse("", &"bad_request")
	items(game).erase(it)
	if int(it.get("paid", 0)) > 0:
		game.coins += int(it.paid)
		game.spend("decorations", -int(it.paid))
	else:
		var box: Dictionary = boxed(game)
		box[String(it.piece)] = int(box.get(String(it.piece), 0)) + 1
		game.house_rooms["_box"] = box
	game.notify()
	return BackendResult.accept("", {"piece": String(it.piece)})
