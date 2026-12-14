extends Node
## Autoload "EventBus": global events that many unrelated systems care about.
## Signals are named in the past tense (CLAUDE.md, rule 4). Systems that
## talk to one owner use their own signals instead; only truly global events
## belong here. No state and no gameplay rules live in this file.

## The player's language changed (texts built in code refresh on it).
@warning_ignore("unused_signal")
signal language_changed(code: String)
## A device setting changed (audio volume, Reduce motion, large text...).
@warning_ignore("unused_signal")
signal setting_changed(section: String, key: String, value: Variant)
## A save slot finished writing to disk.
@warning_ignore("unused_signal")
signal game_saved(slot: StringName)
## A save slot was read from disk.
@warning_ignore("unused_signal")
signal game_loaded(slot: StringName)
