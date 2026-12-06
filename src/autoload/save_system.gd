extends Node
## Autoload "SaveSystem": reads and writes local save slots
## (docs/tech-architecture.md, "Saving"). One slot for the main market and
## one per season; the farm is shared (which data goes where is up to the
## features that own it, not this file).
##
## A save is a JSON dictionary {"version": int, "saved_at": int, "data": {...}}.
## Older saves are brought up to date by MIGRATIONS, one step per version,
## never edited once released. Writing goes to a temporary file first and
## then replaces the old one, so a crash mid-write never leaves a broken save.
## Steam Cloud (later) syncs these files; online data lives on the server.
## Note: JSON has one number type, so whole numbers come back as floats;
## features convert with int() when they read their data.

const VERSION: int = 1
const MAIN_SLOT: StringName = &"main"
## Steps that turn a version-n save into version n+1: {n: Callable(data) -> data}.
## Empty until the first change to the save format.
var migrations: Dictionary[int, Callable] = {}
## Folder of the save files. Tests use their own.
var save_dir: String = "user://saves/"


func slot_path(slot: StringName) -> String:
	return save_dir.path_join("%s.json" % slot)


func has_slot(slot: StringName) -> bool:
	return FileAccess.file_exists(slot_path(slot))


## Writes a slot. Returns OK or an error code.
func save_slot(slot: StringName, data: Dictionary) -> Error:
	var made: Error = DirAccess.make_dir_recursive_absolute(save_dir)
	if made != OK and made != ERR_ALREADY_EXISTS:
		return made
	var wrapper: Dictionary = {"version": VERSION, "saved_at": UtcClock.shared().now(), "data": data}
	var path: String = slot_path(slot)
	var temp: String = path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(wrapper, "\t"))
	file.close()
	var moved: Error = DirAccess.rename_absolute(temp, path)
	if moved != OK:
		return moved
	EventBus.game_saved.emit(slot)
	return OK


## Reads a slot and brings it up to the current version. Returns the data
## dictionary, or {} if the slot is missing, unreadable or from a newer game.
func load_slot(slot: StringName) -> Dictionary:
	var path: String = slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	var parsed: Variant = json.data if json.parse(FileAccess.get_file_as_string(path)) == OK else null
	if not parsed is Dictionary or not (parsed as Dictionary).get("data") is Dictionary:
		push_warning("SaveSystem: slot %s is unreadable" % slot)
		return {}
	var wrapper: Dictionary = parsed
	var version: int = int(wrapper.get("version", 0))
	if version > VERSION:
		push_warning("SaveSystem: slot %s is from a newer version (%d)" % [slot, version])
		return {}
	var data: Dictionary = wrapper["data"]
	while version < VERSION:
		if not migrations.has(version):
			push_warning("SaveSystem: no migration from version %d" % version)
			return {}
		data = migrations[version].call(data)
		version += 1
	EventBus.game_loaded.emit(slot)
	return data


func delete_slot(slot: StringName) -> void:
	if has_slot(slot):
		DirAccess.remove_absolute(slot_path(slot))
