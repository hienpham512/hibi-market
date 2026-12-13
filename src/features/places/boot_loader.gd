class_name BootLoader
extends RefCounted
## D461 (the owner, 13 Dec: "the game pauses a bit when I click Continue; add a proper loading screen"): before the
## places are built, the models, textures, materials and sounds they will use are read on background threads
## (ResourceLoader.load_threaded_request), so the loading screen moves while the disk works and the build that follows
## finds them ready. Which files: a list written at the end of the last start (every game file that was loaded then,
## user://load_list.txt), or, on the very first start, the list shipped with the game (data/boot/load_list.txt).
## Copy a fresh user://load_list.txt there after big content changes; a missing or stale entry only makes that start
## a little slower, never wrong.
## The files are held only until the world is built (then the places hold what they use), so the smaller copies of
## characters' pictures (TextureBudget, D215) still let the full ones go.

const LIST_PATH: String = "user://load_list.txt"
const DEFAULT_LIST: String = "res://data/boot/load_list.txt"
## Where game files live (scripts are never listed: they load with the classes).
const ROOTS: Array[String] = ["res://assets/", "res://data/", "res://src/"]
const SKIP_EXTENSIONS: Array[String] = ["gd", "uid", "md", "txt", "cfg", "json", "import"]
## A read that never finishes does not hold the start up for ever: the build then loads it itself.
const TIMEOUT_MS: int = 60_000
const POLL_MS: int = 6

var _pending: PackedStringArray = PackedStringArray()
var _held: Array[Resource] = []
var _total: int = 0
var _started_ms: int = 0
var _snapshot_task: int = -1


## Starts reading the list's files (and `extra`) on background threads.
func start(extra: PackedStringArray = PackedStringArray()) -> void:
	_started_ms = Time.get_ticks_msec()
	var paths: PackedStringArray = read_list(LIST_PATH)
	if paths.is_empty():
		paths = read_list(DEFAULT_LIST)
	for p: String in extra:
		if not paths.has(p):
			paths.append(p)
	for p: String in paths:
		if ResourceLoader.has_cached(p) or not ResourceLoader.exists(p):
			continue
		if ResourceLoader.load_threaded_request(p) == OK:
			_pending.append(p)
	_total = _pending.size()


## How far the reading is (0 to 1); collects each finished file. Call once a frame until done(). D462: at most
## POLL_MS a frame (asking after 1,200 files each frame cost 120 ms frames); the rest are asked next frame.
func poll() -> float:
	if _total == 0:
		return 1.0
	var still := PackedStringArray()
	var partial: float = 0.0
	var progress: Array = []
	var until: int = Time.get_ticks_msec() + POLL_MS
	for p: String in _pending:
		if Time.get_ticks_msec() > until:
			still.append(p)
			continue
		progress.clear()
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(p, progress)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			still.append(p)
			partial += float(progress[0]) if not progress.is_empty() else 0.0
		elif status == ResourceLoader.THREAD_LOAD_LOADED:
			var res: Resource = ResourceLoader.load_threaded_get(p)
			if res != null:
				_held.append(res)
	_pending = still
	if Time.get_ticks_msec() - _started_ms > TIMEOUT_MS:
		_pending.clear()
	return clampf((float(_total - _pending.size()) + partial) / float(_total), 0.0, 1.0)


func done() -> bool:
	return _pending.is_empty()


## How many files were sent to be read (0: all were already in memory).
func requested() -> int:
	return _total


## The world is built: the files are let go (the places keep what they use).
func release() -> void:
	_held.clear()


## Writes the list for the next start: every game file loaded now, plus the old list's (so a start in the market and
## one on the farm both stay covered). On a worker thread; wait_snapshot() before quitting.
func save_snapshot() -> void:
	if _snapshot_task >= 0:
		return
	var old: PackedStringArray = read_list(LIST_PATH)
	_snapshot_task = WorkerThreadPool.add_task(func() -> void: _write_snapshot(old), false, "load list")


func wait_snapshot() -> void:
	if _snapshot_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_snapshot_task)
		_snapshot_task = -1


func _write_snapshot(old: PackedStringArray) -> void:
	var keep := {}
	for p: String in old:
		if ResourceLoader.exists(p):
			keep[p] = true
	for root: String in ROOTS:
		for p: String in list_files(root):
			if ResourceLoader.has_cached(p):
				keep[p] = true
	write_list(LIST_PATH, PackedStringArray(keep.keys()))


## Every resource file under `dir` (recursive), as the editor names them (also in an exported game).
static func list_files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for entry: String in ResourceLoader.list_directory(dir):
		if entry.ends_with("/"):
			out.append_array(list_files(dir + entry))
		elif not SKIP_EXTENSIONS.has(entry.get_extension().to_lower()):
			out.append(dir + entry)
	return out


static func read_list(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not FileAccess.file_exists(path):
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	for line: String in f.get_as_text().split("\n", false):
		var p: String = line.strip_edges()
		if p.begins_with("res://"):
			out.append(p)
	return out


static func write_list(path: String, paths: PackedStringArray) -> void:
	var sorted: PackedStringArray = paths.duplicate()
	sorted.sort()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(sorted) + "\n")
