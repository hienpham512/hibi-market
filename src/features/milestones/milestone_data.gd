class_name MilestoneData
extends Resource
## Polish-05 §14 (D1264): a long side goal for completionists (never blocking the story): its progress is one of the
## D819 milestone counts (Extras.milestone) or "mountain_cleared"; a small reward at 25, 50 and 75%, the big one at
## 100% (a unique decoration when its model exists, a title, a small lasting bonus). Data: data/milestones/<id>.tres.

@export var id: StringName = &""
@export var display_name: String = ""
@export var order: int = 0
@export var progress: String = ""          # Extras.milestone kind, or "mountain_cleared"
@export var stage_coins: int = 500
@export var stage_kokoro: int = 5
@export var big_coins: int = 5000
@export var big_kokoro: int = 50
@export var piece: String = ""             # the unique decoration (a build piece id; given once it exists)
@export var title: String = ""
@export var bonus: String = ""             # what the 100% reward does, said on its card
