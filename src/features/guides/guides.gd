class_name Guides
extends RefCounted
## First-time guides (D267, the owner 11 Dec: "the game is missing guidance when something new comes up, e.g. the first
## click on a lost item should show a card saying what to do, with a close button"): one short card the first time the
## player meets each thing, never again (GameState.guides_seen). The words are data (data/guides); GamePlay shows them
## in a GuideCard.

const FOLDER: String = "res://data/guides"
static var _all: Dictionary = {}


static func get_guide(id: String) -> GuideData:
	if _all.is_empty():
		for file: String in ResourceLoader.list_directory(FOLDER):
			var g := load(FOLDER + "/" + file.trim_suffix(".remap")) as GuideData
			if g != null:
				_all[String(g.id)] = g
	return _all.get(id) as GuideData


## Whether this guide still waits to be shown (it exists and hasn't been).
static func pending(game: GameState, id: String) -> bool:
	return get_guide(id) != null and not game.guides_seen.has(id)
