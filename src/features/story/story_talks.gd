class_name StoryTalks
extends RefCounted
## Polish-05 (D1245): the chapter steps done by listening: the mountain traveller's rumour (Chapter 13), Grandmother's
## letter in the farmhouse and the lighthouse keeper on the island (Chapter 15) (data/story/talk_<id>.tres). The game
## shows the lines, then `story_talk {talk}` records it (its goal's kind), once its chapter is open and, for one heard
## on the island, once the island can be reached.


static func talk(id: String) -> StoryTalkData:
	var path := "res://data/story/talk_%s.tres" % id
	return load(path) as StoryTalkData if ResourceLoader.exists(path) else null


static func lines(id: String) -> PackedStringArray:
	var t: StoryTalkData = talk(id)
	return t.lines if t != null else PackedStringArray()


static func can_hear(state: GameState, id: String) -> String:
	var t: StoryTalkData = talk(id)
	if t == null:
		return "bad_request"
	if state.chapter < t.chapter:
		return "locked"
	if t.on_island and not Voyages.on_island(state) and not IslandRules.can_go(state):
		return "locked"
	return ""


var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(backend: LocalBackend) -> void:
	backend.register(&"story_talk", Callable(self, "_story_talk"))


func _story_talk(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("talk", ""))
	var why: String = can_hear(game, id)
	if not why.is_empty():
		return BackendResult.refuse("", StringName(why))
	game.record(StringName(id))
	game.notify()
	return BackendResult.accept("", {"talk": id, "lines": lines(id)})
