class_name FriendStory
extends Resource
## A resident's friendship story (game-flow.md: residents ask for things; each gift a heart): the words they say at 3,
## 6 and 10 hearts (the cast's stories, cast.md). Data only: data/friends/<cast id>.tres (tools/data/friends_data.py);
## residents without one say the general words (FriendStory.GENERAL).

const HEARTS: Array[int] = [3, 6, 10]
const GENERAL: Array[String] = [
	"You remembered what I like! Thank you, it made my day.",  # i18n
	"I tell everyone about your market. It feels like home here.",  # i18n
	"You're my dearest friend in this town. Here, I want you to have this.",  # i18n
]

@export var id: StringName = &""
@export var lines: PackedStringArray = PackedStringArray()  # one per HEARTS step


static func words(cast_id: String, step: int) -> String:
	var path := "res://data/friends/%s.tres" % cast_id
	var story := load(path) as FriendStory if ResourceLoader.exists(path) else null
	if story != null and step < story.lines.size():
		return story.lines[step]
	return GENERAL[clampi(step, 0, GENERAL.size() - 1)]
