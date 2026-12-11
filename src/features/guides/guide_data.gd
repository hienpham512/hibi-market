class_name GuideData
extends Resource
## A first-time guide (D267): shown once, the first time the player meets its thing. Data only
## (data/guides/<id>.tres, written by tools/data/guides_data.py). `text`: its lines, one per line.

@export var id: StringName = &""
@export var icon: String = ""
@export var title: String = ""
@export var text: String = ""
