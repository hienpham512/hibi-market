class_name StoryChapter
extends Resource
## One chapter of the Lantern Market's story (docs/game-flow.md section 1): its title, the scene that opens it and the
## words that close it (lines "speaker id|text"; the speaker's portrait from assets/textures/portraits), and its goals
## (GoalData with this chapter's number). Data only: data/story/chapter_<n>.tres, written by tools/data/story_data.py.

@export var number: int = 1
@export var title: String = ""
@export var intro: PackedStringArray = PackedStringArray()
@export var outro: PackedStringArray = PackedStringArray()
## D606 (the owner: "the chapters' book with details: characters and decorations"): who is in it (character ids) and
## what it is about (icon ids), shown on its page.
@export var people: PackedStringArray = PackedStringArray()
@export var pictures: PackedStringArray = PackedStringArray()
