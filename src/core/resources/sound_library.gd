class_name SoundLibrary
extends Resource
## Which music and ambient loops exist and which file each sound uses.
## Data only (data/audio/sound_library.tres): add a track or a sound by
## adding an entry, no code. Paths (not loaded streams), so a missing file
## is skipped safely instead of breaking the whole library.
## Adapted from Hibi Town's SoundLibrary (docs/music-sound.md, "Technical").

## Music id (e.g. &"market_day") -> music file (streamed .ogg).
@export var music: Dictionary[StringName, String] = {}
## Music ids whose track is a development placeholder, not final music.
@export var placeholder_music: Array[StringName] = []
## Ambient loop id (e.g. &"rain") -> file.
@export var ambient: Dictionary[StringName, String] = {}
## Sound effect id -> file (short .wav). Ids starting with "ui_" play on the UI bus.
@export var sfx: Dictionary[StringName, String] = {}
## Optional per-sound volume adjustment in dB (default 0).
@export var sfx_volume_db: Dictionary[StringName, float] = {}
