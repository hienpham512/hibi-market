class_name StoryPage
extends Resource
## D256 (overnight list 2.7): one chapter of a cast member's little story, unlocked by hearts. Data only
## (data/stories/<id>_<n>.tres, written by tools/data/story_pages.py): adding a chapter needs no code.

@export var who: StringName = &""
@export var number: int = 1
## Hearts with them it needs (0: from the first meeting).
@export var hearts: int = 0
@export var text: String = ""

static var _cache: Dictionary = {}


## Every chapter of someone's story, in order.
static func pages_for(id: StringName) -> Array[StoryPage]:
	if _cache.has(id):
		return _cache[id]
	var out: Array[StoryPage] = []
	for n: int in range(1, 6):
		var path: String = "res://data/stories/%s_%d.tres" % [id, n]
		if not ResourceLoader.exists(path):
			break
		var page := load(path) as StoryPage
		if page != null:
			out.append(page)
	_cache[id] = out
	return out


## How many chapters are open with this many hearts.
static func open_count(id: StringName, hearts_now: int) -> int:
	var n: int = 0
	for p: StoryPage in pages_for(id):
		if hearts_now >= p.hearts:
			n += 1
	return n
