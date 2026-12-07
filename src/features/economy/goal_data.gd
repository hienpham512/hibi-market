class_name GoalData
extends Resource
## A goal on the player's list (the guided start and beyond): count something done (GameState.happened kinds) to
## a target, then claim its reward. Data only (data/goals/<id>.tres, written by tools/data/goals_data.py); the list
## shows the first few not yet claimed, in order.

@export var id: StringName = &""
@export var order: int = 0
@export var text: String = ""
@export var kind: StringName = &""
@export var target: int = 1
@export var coins: int = 0
@export var fox: int = 0
@export var xp: int = 0
## The story chapter it belongs to (StoryChapter.number).
@export var chapter: int = 1
## Counted from the game's state rather than from things done: "level", "residents", "atmosphere".
@export var state: bool = false
