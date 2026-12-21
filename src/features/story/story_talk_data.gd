class_name StoryTalkData
extends Resource
## Polish-05 (D1245): a chapter step done by listening (StoryTalks): its lines ("speaker|text"; no speaker: a letter
## read), the chapter it opens with, and whether it is heard on the island. Data: data/story/talk_<id>.tres.

@export var id: StringName = &""
@export var chapter: int = 1
@export var on_island: bool = false
@export var lines: PackedStringArray = PackedStringArray()
