class_name Notifications
extends RefCounted
## D251 (overnight list 2.5): the game's notifications, as data. Something worth telling (a tip, a rare customer, an
## order about to run out, a ship leaving or back, goods ready, a lost item, an achievement, a new resident) is
## `post`ed with a type, a line icon, short words and an optional place to jump to. Same-type notes close together
## merge ("3 tips"). Each type can be turned off, and Do-not-disturb holds them all (they still go in the bell's list).
## A view only shows them (NotificationStack); this keeps no nodes.

signal posted(note: Dictionary)
signal changed

## type -> [line icon, words for the settings]
const TYPES: Dictionary = {
	"tip": ["kokorozuke", "Tips"],
	"rare_customer": ["star", "Rare customers"],
	"order_expiring": ["clock", "Orders running out"],
	"ship": ["ship", "Ships"],
	"ready": ["check", "Goods ready"],
	"lost_item": ["bundle", "Lost items"],
	"achievement": ["medal", "Achievements"],
	"resident": ["house_in", "New residents"],
	"story": ["scroll", "Stories"],
}
const _WORDS: Array = ["Tips", "Rare customers", "Orders running out", "Ships", "Goods ready", "Lost items", "Achievements", "New residents", "Stories"]  # i18n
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
func post(type: String, text: String, target: Variant = null, icon: String = "", merge_text: String = "", now: int = -1) -> Dictionary:
	if not is_on(type):
		return {}
	var at: int = now if now >= 0 else (game.now() if game != null else int(Time.get_unix_time_from_system()))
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
		"text": text, "count": 1, "at": at, "read": false, "target": target, "merge_text": merge_text}
	_next_id += 1
	list.push_front(note)
	if list.size() > KEPT:
		list.resize(KEPT)
	changed.emit()
	if not dnd():
		posted.emit(note)
	return note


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
