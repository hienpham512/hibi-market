extends Node
## Autoload "GameClock": the time of day (docs/lighting.md). One real second
## is one game minute: a game hour is a real minute, a day 24 real minutes.
## Adapted from Hibi Town's GameTime (its docs/game_clock.md).
##
## The time is a pure function of the server's time and a fixed epoch, so
## nothing is stored and every player sees the same time. Until a server
## answers (and offline), the device clock is used with the same epoch.
## After a sync, time counts on with the monotonic tick counter (changing
## the device clock changes nothing) and a small correction is eased in
## instead of jumping.
##
## The game clock only drives looks (light, lanterns, music, the HUD clock)
## and which customers come. It is NEVER used for real timers: production,
## growth, quests, cooldowns and trades use UtcClock (CLAUDE.md, rule 5).

## A new part of the day began (lighting, music and customers listen).
signal period_changed(period: StringName)

const MINUTES_PER_REAL_SECOND: float = 1.0
const DAY_MINUTES: int = 1440
## Day 1 began on Monday 2026-01-05 00:00 UTC (same epoch as Hibi Town).
const DEFAULT_EPOCH: int = 1767571200
## The game minute at the epoch (06:00, so day 1 starts in the morning).
const DEFAULT_START_MINUTE: int = 360
## A correction bigger than this (ms) is applied at once (first sync, a long sleep).
const SNAP_MS: float = 120000.0
## Smaller corrections are eased in at this many ms per real second.
const EASE_MS_PER_SECOND: float = 400.0
## How often (real seconds) the clock checks for a new period.
const CHECK_SECONDS: float = 1.0

## Parts of the day (docs/lighting.md, "Period presets"): [from hour, id].
## Ōmagatoki is one game hour (one real minute); the scripted moment
## (20-30 real seconds) plays inside it.
const PERIODS: Array[Array] = [
	[0.0, &"night"], [5.0, &"dawn"], [7.0, &"morning"], [11.0, &"afternoon"],
	[16.0, &"golden_hour"], [18.0, &"omagatoki"], [19.0, &"night"],
]
## Each period's name as shown to the player (English keys, translated with tr()).
const PERIOD_NAMES: Dictionary[StringName, String] = {
	&"dawn": "Dawn", &"morning": "Morning", &"afternoon": "Afternoon",  # i18n
	&"golden_hour": "Golden hour", &"omagatoki": "Ōmagatoki", &"night": "Night",  # i18n
}
## Periods when spirits shop instead of humans (docs/gdd.md, "Customers").
const SPIRIT_PERIODS: Array[StringName] = [&"night"]

var epoch: int = DEFAULT_EPOCH
var start_minute: int = DEFAULT_START_MINUTE
## Testing builds can speed the day up (1.0 = normal).
var speed: float = 1.0
## Tests set these instead of the real clocks (ms); negative = use the real one.
var fake_ticks_ms: float = -1.0
var fake_device_ms: float = -1.0
## The period at the last check.
var current_period: StringName = &""

var _synced: bool = false
var _sync_server_ms: float = 0.0
var _sync_ticks: float = 0.0
## Shown minus true time (ms) right after a re-sync; eased back to 0.
var _correction_ms: float = 0.0
var _eased_ticks: float = 0.0
var _check_left: float = 0.0


func _ready() -> void:
	current_period = period()


func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_SECONDS
	check_period()


## Emits period_changed if the part of the day changed since the last check.
func check_period() -> void:
	var now_period: StringName = period()
	if now_period != current_period:
		current_period = now_period
		period_changed.emit(now_period)


## Takes the server's clock view ({epoch, start_minute, server_ms}).
func sync(view: Dictionary) -> void:
	if view.is_empty():
		return
	epoch = int(view.get("epoch", epoch))
	start_minute = int(view.get("start_minute", start_minute))
	var server_time: float = float(view.get("server_ms", 0))
	if server_time <= 0.0:
		return
	var shown: float = server_ms()
	_sync_server_ms = server_time
	_sync_ticks = _ticks()
	_eased_ticks = _sync_ticks
	_correction_ms = shown - server_time if _synced else 0.0
	if absf(_correction_ms) > SNAP_MS:
		_correction_ms = 0.0
	_synced = true


## Back to the defaults (tests, signing out).
func reset() -> void:
	epoch = DEFAULT_EPOCH
	start_minute = DEFAULT_START_MINUTE
	speed = 1.0
	dev_offset_minutes = 0.0
	fake_ticks_ms = -1.0
	fake_device_ms = -1.0
	_synced = false
	_sync_server_ms = 0.0
	_sync_ticks = 0.0
	_correction_ms = 0.0
	_eased_ticks = 0.0
	current_period = period()


func is_synced() -> bool:
	return _synced


## The server's time now (ms). Before the first sync: this device's clock.
func server_ms() -> float:
	if not _synced:
		return fake_device_ms if fake_device_ms >= 0.0 else Time.get_unix_time_from_system() * 1000.0
	var ticks: float = _ticks()
	if _correction_ms != 0.0:
		var step: float = maxf(ticks - _eased_ticks, 0.0) / 1000.0 * EASE_MS_PER_SECOND
		_correction_ms = move_toward(_correction_ms, 0.0, step)
	_eased_ticks = ticks
	return _sync_server_ms + (ticks - _sync_ticks) + _correction_ms


## Game minutes since day 1, 00:00 (fractional: it moves smoothly).
func total_minutes() -> float:
	return (server_ms() / 1000.0 - closed_seconds - epoch) * MINUTES_PER_REAL_SECOND * speed + start_minute + dev_offset_minutes + player_offset_minutes


## D537 (the owner: "a dev-only setting to set the weather and the time to test in the game"): game minutes added
## to the clock (debug builds' Developer settings only; never saved: a restart is back to the real hour).
var dev_offset_minutes: float = 0.0
## D627 (the owner: "the player can move the time forward or back by clicking the time card, paying coins"): the game
## minutes this player has moved their clock (GameState.time_shift; the market's days move with it: MarketRules).
var player_offset_minutes: float = 0.0
## D1053: the seconds the game has spent closed (GameState.closed_total): the time of day stands still then too.
var closed_seconds: float = 0.0


## D537: jumps the time of day to `at_hour` (today); it runs on from there.
func set_dev_hour(at_hour: float) -> void:
	dev_offset_minutes += fposmod(at_hour * 60.0 - minute_of_day(), DAY_MINUTES)
	check_period()


## D537: how fast game time runs (1: normal), the hour kept where it is.
func set_dev_speed(k: float) -> void:
	var before: float = total_minutes()
	speed = k
	dev_offset_minutes += before - total_minutes()
	check_period()


## D537: back to the real hour and speed.
func clear_dev_time() -> void:
	dev_offset_minutes = 0.0
	speed = 1.0
	check_period()


## Day number, starting at 1.
func day() -> int:
	return int(floorf(total_minutes() / DAY_MINUTES)) + 1


## Minute of the day, 0..1439.99.
func minute_of_day() -> float:
	return fposmod(total_minutes(), DAY_MINUTES)


## Hour of the day, 0..23.99 (lighting blends on this).
func hour() -> float:
	return minute_of_day() / 60.0


func period() -> StringName:
	return period_at(hour())


static func period_at(at_hour: float) -> StringName:
	var found: StringName = PERIODS[0][1]
	for entry: Array in PERIODS:
		if at_hour >= float(entry[0]):
			found = entry[1]
	return found


## Whether spirits (not humans) are the customers at this hour.
static func is_spirit_time(at_hour: float) -> bool:
	return period_at(at_hour) in SPIRIT_PERIODS


## "14:05", or "2:05 PM" in English.
static func clock_text(minute: float, language: String) -> String:
	var m: int = int(minute) % DAY_MINUTES
	var h: int = m / 60
	if language == "en":
		return "%d:%02d %s" % [12 if h % 12 == 0 else h % 12, m % 60, "AM" if h < 12 else "PM"]
	return "%02d:%02d" % [h, m % 60]


func _ticks() -> float:
	return fake_ticks_ms if fake_ticks_ms >= 0.0 else float(Time.get_ticks_msec())
