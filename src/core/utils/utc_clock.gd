class_name UtcClock
extends RefCounted
## Source of "now" as a UTC Unix timestamp in whole seconds, for every real
## timer (crop growth, production, cooldowns, trades): a timer is
## start + duration, compared with this clock. Never the time of day
## (GameClock), never frame counts (docs/tech-architecture.md, "Production timing").
## Gameplay asks a clock instead of calling Time directly, so tests (and
## later the server's time) can control it.

static var _shared: UtcClock


## The clock the game uses. Tests may replace it with set_shared().
static func shared() -> UtcClock:
	if _shared == null:
		_shared = UtcClock.new()
	return _shared


## Replaces the shared clock (tests: a FixedUtcClock); null restores the real one.
static func set_shared(clock: UtcClock) -> void:
	_shared = clock


## D1053 (the owner: "the game must stop completely while it is closed: every timer and cooldown"): the seconds the
## game has spent closed, summed (GameState.closed_total, set on load). The game's time is the real time less them, so
## every timer (start + duration, compared with now) stands still while the game is closed and goes on after.
static var closed_seconds: int = 0


func now() -> int:
	return int(Time.get_unix_time_from_system()) - closed_seconds


## The real UTC now, not paused (only for measuring how long the game was closed).
static func real_now() -> int:
	return int(Time.get_unix_time_from_system())


## Seconds left until a timer that started at `start` and lasts `duration`
## is done (0 once done).
func seconds_left(start: int, duration: int) -> int:
	return maxi(start + duration - now(), 0)


func is_done(start: int, duration: int) -> bool:
	return now() >= start + duration
