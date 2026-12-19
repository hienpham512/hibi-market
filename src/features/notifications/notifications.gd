class_name Notifications
extends RefCounted
## D251 (overnight list 2.5), polish-01 item 9: the game's notifications, as data. Only what matters (a tip, a rare
## customer, a rare find, a stall out of stock, an order about to run out, a ship leaving or back, a lost item, an
## achievement, a new resident, a story chapter; never crops or goods ready: the Farm button counts those) is
## `post`ed with a type, a line icon, short words and an optional place to jump to. Same-type notes close together
## merge ("3 tips"). Each type can be turned off, and Do-not-disturb holds them all (they still go in the bell's list).
## A view only shows them (NotificationStack); this keeps no nodes.

signal posted(note: Dictionary)
signal changed

## type -> [line icon, words for the settings]
const TYPES: Dictionary = {
	"tip": ["kokorozuke", "Tips"],
	"order_expiring": ["clock", "Orders running out"],
	"ship": ["ship", "Ships"],
	"out_of_stock": ["shop", "Stalls out of stock"],
	"rare_find": ["seed_bag", "Rare finds"],
	"lost_item": ["bundle", "Lost items"],
	"achievement": ["medal", "Achievements"],
	"resident": ["house_in", "New residents"],
	"story": ["scroll", "Stories"],
	"find": ["wood", "Finds"],  # (D471: materials found on the farm, gathered in the forest and on the mountain)
	"ready": ["star", "Ready to collect"],  # (D629: a workshop's goods, a pen's animals)
	"staff_left": ["person", "Staff who left"],  # (D936: unpaid at the day's end)
	"keeper_rush": ["coin", "Order keeper's rush limit"],  # (D983: the rushes allowed used up)
	"thief": ["guard", "Thieves"],  # (D1117: a thief at a stall, caught or got away)
	"giant": ["moon", "Giant spirits"],  # (D1126: tonight's giant, its warning, its visit)
}
const _WORDS: Array = ["Tips", "Orders running out", "Ships", "Stalls out of stock", "Rare finds", "Lost items", "Achievements", "New residents", "Stories", "Finds", "Ready to collect", "Staff who left", "Order keeper's rush limit", "Thieves", "Giant spirits"]  # i18n
## D471 (the owner: "remove these cards; the player checks the bell. They are for farming materials found, a nail,
## or the forest and mountain"): only these kinds also pop up on screen (NotificationStack); every kind is in the bell.
const POP_UP: Array[String] = ["find", "staff_left", "giant"]  # (D1172: the thief's only in the middle of the screen)  # (D1117: a thief pops up at once)  # (D936: someone leaving shows at once too)
## D943 (the owner: "the helper-left notification should be in the notification list too"): these pop up and are kept in
## the bell's list as well.
const LISTED_TOO: Array[String] = ["staff_left", "giant"]  # (D1170: the thieves and giants kept in the bell too)
## Polish-01 item 11: a note deletes itself after this many real seconds (one game day, 24 minutes); none outlive
## the game (they are never saved).
const LIFETIME: int = 24 * 60
## Notes of one type this close together (seconds) merge into one.
const MERGE_SECONDS: int = 20
const KEPT: int = 40

var game: GameState
## Newest first: {id, type, icon, text, count, at, read, target (Callable or null), merge_text}
var list: Array = []
var _next_id: int = 1


func _init(for_game: GameState = null) -> void:
	game = for_game


func settings() -> Dictionary:
	if game == null:
		return {}
	if not game.prefs.has("notify"):
		game.prefs["notify"] = {}
	return game.prefs["notify"]


func is_on(type: String) -> bool:
	return bool(settings().get(type, true))


func set_on(type: String, on: bool) -> void:
	settings()[type] = on
	changed.emit()


func dnd() -> bool:
	return bool(settings().get("dnd", false))


func set_dnd(on: bool) -> void:
	settings()["dnd"] = on
	changed.emit()


## Background alerts (the Dock icon bounces) for ships and ready goods: off by default.
func os_alerts() -> bool:
	return bool(settings().get("os", false))


func set_os_alerts(on: bool) -> void:
	settings()["os"] = on
	changed.emit()


## Tell something. `merge_text` is the words for several at once ("%d tips"); `target` is called when it is tapped.
## Returns the note (merged into an earlier one when close in time), or {} when its type is off.
## `icon2` (D598): a second picture beside the first (a customer's face, then what they left).
## `items` (D1189): goods the words name (item ids): shown as their pictures, with how many the player has.
func post(type: String, text: String, target: Variant = null, icon: String = "", merge_text: String = "", now: int = -1, icon2: String = "",
		items: Array = []) -> Dictionary:
	if not is_on(type):
		return {}
	var at: int = now if now >= 0 else (game.now() if game != null else int(Time.get_unix_time_from_system()))
	if POP_UP.has(type) and not LISTED_TOO.has(type):
		# D598 (the owner: "not '10 things found': a pushed notice each time something is found, at most 3 on the
		# screen; and take them out of the notification list"): a find pops up on its own, never merged, never listed
		var pop: Dictionary = {"id": _next_id, "type": type, "icon": icon if not icon.is_empty() else String(TYPES.get(type, ["bell"])[0]),
			"text": text, "count": 1, "at": at, "read": true, "target": target, "merge_text": "", "icon2": icon2, "items": items}
		_next_id += 1
		if not dnd():
			posted.emit(pop)
		return pop
	if not merge_text.is_empty() and not list.is_empty():
		var last: Dictionary = list[0]
		if String(last.type) == type and not bool(last.read) and at - int(last.at) <= MERGE_SECONDS:
			last.count = int(last.count) + 1
			last.text = merge_text % int(last.count)
			last.at = at
			if target != null:
				last.target = target
			changed.emit()
			if not dnd():
				posted.emit(last)
			return last
	var note: Dictionary = {"id": _next_id, "type": type, "icon": icon if not icon.is_empty() else String(TYPES.get(type, ["bell"])[0]),
		"text": text, "count": 1, "at": at, "read": false, "target": target, "merge_text": merge_text, "icon2": icon2, "items": items}
	_next_id += 1
	list.push_front(note)
	if list.size() > KEPT:
		list.resize(KEPT)
	changed.emit()
	if not dnd():
		posted.emit(note)
	return note


## Polish-01 items 10–11: delete them all; drop the ones older than LIFETIME.
func delete_all() -> void:
	list.clear()
	changed.emit()


func prune(now: int) -> void:
	var before: int = list.size()
	list = list.filter(func(n: Dictionary) -> bool: return now - int(n.at) < LIFETIME)
	if list.size() != before:
		changed.emit()


func unread() -> int:
	var n: int = 0
	for note: Dictionary in list:
		if not bool(note.read):
			n += 1
	return n


func mark_all_read() -> void:
	for note: Dictionary in list:
		note.read = true
	changed.emit()


func open(note: Dictionary) -> void:
	note.read = true
	changed.emit()
	var t: Variant = note.get("target")
	if t is Callable and (t as Callable).is_valid():
		(t as Callable).call()
