class_name BuildBudget
extends RefCounted
## D462 (the owner, 13 Dec: "in the loading screen even the loading bar is stuck; the background should keep moving"):
## while the loading screen is up, building a place gives a frame back to the screen every SLICE_MS: the builders'
## loops call `await BuildBudget.pause()`, which waits for the next frame only when this frame's slice is used up.
## Outside the loading (a place first shown later, build mode, tools) it never waits: everything builds at once, as
## before. What a builder would have called at the end of the frame (call_deferred) waits for the end of the whole
## build instead (defer), so it still finds the place complete.

const SLICE_MS: int = 25

static var active: bool = false
static var _frame: int = -1
static var _since: int = 0
static var _deferred: Array[Callable] = []


static func start() -> void:
	active = true
	_frame = Engine.get_process_frames()
	_since = Time.get_ticks_msec()


## The build is done: what was deferred runs now, in order, one a frame (still in slices, so the loading screen keeps
## moving), then the budget stops.
static func finish() -> void:
	while not _deferred.is_empty():
		var c: Callable = _deferred.pop_front()
		if c.is_valid():
			await c.call()  # (a builder that itself pauses is waited for to the end)
		await (Engine.get_main_loop() as SceneTree).process_frame
	active = false


## This frame's slice is used up (never outside the loading).
static func over() -> bool:
	if not active:
		return false
	var f: int = Engine.get_process_frames()
	if f != _frame:  # (a new frame: a new slice)
		_frame = f
		_since = Time.get_ticks_msec()
		return false
	return Time.get_ticks_msec() - _since >= SLICE_MS


## Waits for the next frame when the slice is used up; otherwise goes straight on.
static func pause() -> void:
	if over():
		await (Engine.get_main_loop() as SceneTree).process_frame


## call_deferred, or (while loading) at the end of the whole build.
static func defer(c: Callable) -> void:
	if active:
		_deferred.append(c)
	else:
		c.call_deferred()
