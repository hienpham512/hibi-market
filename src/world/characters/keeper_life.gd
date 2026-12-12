class_name KeeperLife
extends Node
## D413 (the owner 12 Dec: "in a stall the staff fill the stock and sell to the customers; the land office's and the
## pharmacy's people do the same with their own action in front of their building"): a character at work, standing
## at its place, does something every few seconds (one of `actions` its model has: calling out, its special, a wave,
## looking about), and `perform` plays one now (a sale served, stock put out), each for a moment, then back to idle.
## A child of the character.

var character: MarketCharacter
var actions: Array[StringName] = [&"call_out", &"special", &"wave", &"look"]
var every: Vector2 = Vector2(6.0, 12.0)
var hold: float = 2.4
var _next: float = 0.0
var _left: float = 0.0


static func attach(c: MarketCharacter, some: Array[StringName] = [], gap: Vector2 = Vector2(6.0, 12.0)) -> KeeperLife:
	var life := KeeperLife.new()
	life.name = "KeeperLife"
	life.character = c
	if not some.is_empty():
		life.actions = some
	life.every = gap
	c.add_child(life)
	return life


## The KeeperLife of a character, or null.
static func of(c: Node) -> KeeperLife:
	return c.get_node_or_null(^"KeeperLife") as KeeperLife if c != null else null


func _ready() -> void:
	_next = randf_range(every.x * 0.3, every.y)


## Plays `action` now, for a moment (a sale served: "serve"; stock put out).
func perform(action: StringName, seconds: float = 0.0) -> void:
	if character == null or not is_instance_valid(character):
		return
	character.play_action(action)
	_left = seconds if seconds > 0.0 else hold
	_next = randf_range(every.x, every.y)


func _process(delta: float) -> void:
	if character == null or not is_instance_valid(character) or not character.is_visible_in_tree():
		return
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			character.stop_action()
		return
	_next -= delta
	if _next <= 0.0:
		var have: Array[StringName] = []
		for a: StringName in actions:
			if character.player != null and character.player.has_animation(a):
				have.append(a)
		if not have.is_empty():
			perform(have[randi() % have.size()])
		else:
			_next = randf_range(every.x, every.y)
