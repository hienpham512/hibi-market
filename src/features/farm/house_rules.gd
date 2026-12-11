class_name HouseRules
extends RefCounted
## D260 (overnight list item 11): the farmhouse's rooms and their furniture, as rules.
##   place_furniture {room, slot, piece}   buys the piece (coins) and puts it on that spot of the room
##   clear_furniture {room, slot}          takes it away (back to the furniture box: placed again for free)
## Rooms: kitchen, living room (with the engawa in front), bedroom, bathroom; each has SLOTS spots.

const ROOMS: Array[String] = ["kitchen", "living", "bedroom", "bathroom", "engawa"]
const ROOM_NAMES: Dictionary = {"kitchen": "Kitchen", "living": "Living room", "bedroom": "Bedroom", "bathroom": "Bathroom", "engawa": "Engawa"}
const _WORDS: Array = ["Kitchen", "Living room", "Bedroom", "Bathroom", "Engawa"]  # i18n
const SLOTS: int = 6
## piece -> [name, coins, rooms it suits ("" any)]
const FURNITURE: Dictionary = {
	"kotatsu": ["Kotatsu table", 180, "living"], "futon": ["Futon", 120, "bedroom"], "tansu": ["Tansu chest", 220, ""],
	"chabudai": ["Low table", 90, ""], "zabuton": ["Floor cushions", 40, ""], "kamado": ["Kamado stove", 260, "kitchen"],
	"ofuro": ["Wooden bath", 300, "bathroom"], "kakejiku": ["Hanging scroll", 110, ""], "ikebana": ["Ikebana", 80, ""],
	"tea_set": ["Tea set", 60, ""], "byobu": ["Folding screen", 240, ""], "bookshelf": ["Bookshelf", 150, ""],
	"cat_bed": ["Cat's bed", 70, ""],
}
const _WORDS_F: Array = ["Kotatsu table", "Futon", "Tansu chest", "Low table", "Floor cushions", "Kamado stove", "Wooden bath",  # i18n
	"Hanging scroll", "Ikebana", "Tea set", "Folding screen", "Bookshelf", "Cat's bed"]  # i18n

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	for action: StringName in [&"place_furniture", &"clear_furniture"]:
		backend.register(action, Callable(self, "_" + String(action)))


static func suits(piece: String, room: String) -> bool:
	var r: String = String(FURNITURE[piece][2])
	return r.is_empty() or r == room


## The pieces bought but not placed (the furniture box): piece -> count.
static func boxed(state: GameState) -> Dictionary:
	return state.house_rooms.get("_box", {})


func _place_furniture(r: BackendRequest) -> BackendResult:
	var room := String(r.payload.get("room", ""))
	var slot: int = int(r.payload.get("slot", -1))
	var piece := String(r.payload.get("piece", ""))
	if not ROOMS.has(room) or slot < 0 or slot >= SLOTS or not FURNITURE.has(piece) or not suits(piece, room):
		return BackendResult.refuse("", &"bad_request")
	var placed: Dictionary = game.house_rooms.get(room, {})
	if placed.has(str(slot)):
		return BackendResult.refuse("", &"lot_taken")
	var box: Dictionary = boxed(game)
	if int(box.get(piece, 0)) > 0:  # (from the furniture box: free)
		box[piece] = int(box[piece]) - 1
	else:
		var cost: int = int(FURNITURE[piece][1])
		if game.coins < cost:
			return BackendResult.refuse("", &"not_enough_coins")
		game.coins -= cost
		game.spend("decorations", cost)
	placed[str(slot)] = piece
	game.house_rooms[room] = placed
	game.house_rooms["_box"] = box
	game.record(&"furniture")
	game.notify()
	return BackendResult.accept("", {"piece": piece})


func _clear_furniture(r: BackendRequest) -> BackendResult:
	var room := String(r.payload.get("room", ""))
	var slot := str(int(r.payload.get("slot", -1)))
	var placed: Dictionary = game.house_rooms.get(room, {})
	if not placed.has(slot):
		return BackendResult.refuse("", &"bad_request")
	var piece: String = String(placed[slot])
	placed.erase(slot)
	var box: Dictionary = boxed(game)
	box[piece] = int(box.get(piece, 0)) + 1
	game.house_rooms["_box"] = box
	game.notify()
	return BackendResult.accept("", {"piece": piece})
