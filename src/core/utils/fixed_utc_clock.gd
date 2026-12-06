class_name FixedUtcClock
extends UtcClock
## A clock that only moves when told to (tests, previews).

var time: int = 0


func _init(start: int = 0) -> void:
	time = start


func now() -> int:
	return time


func advance(seconds: int) -> void:
	time += seconds
