class_name Crowd
extends Node
## D1013 (the owner: "the NPCs and animals mustn't walk through each other, not overlapped"): in a place, the walking
## characters (customers, spirits, staff, the farm's animals and pets: every MarketCharacter shown) keep their room: one
## walking into another's is pushed gently aside, frame by frame (only the walker: one sitting, queueing or serving at
## a counter is never shoved off its spot; two walkers share the push). Each one's room is from its own size (its
## shadow's), so a cow keeps more than a hen. A grid of cells keeps it cheap; the list is gathered twice a second.

const CELL: float = 1.6
const GATHER_SECONDS: float = 0.5

var place: Node3D

var _list: Array[MarketCharacter] = []
var _gather: float = 0.0


func _physics_process(delta: float) -> void:
	if place == null or not is_instance_valid(place) or not place.is_visible_in_tree():
		return
	_gather -= delta
	if _gather <= 0.0:
		_gather = GATHER_SECONDS
		_list.clear()
		for n: Node in place.find_children("*", "MarketCharacter", true, false):
			var c := n as MarketCharacter
			if c != null and c.is_inside_tree() and c.is_visible_in_tree():
				_list.append(c)
	if _list.size() < 2:
		return
	var at: Array[Vector2] = []
	var room: Array[float] = []
	var walking: Array[bool] = []
	var grid: Dictionary = {}
	for i: int in _list.size():
		var c: MarketCharacter = _list[i]
		if not is_instance_valid(c) or not c.is_inside_tree():
			at.append(Vector2.INF)
			room.append(0.0)
			walking.append(false)
			continue
		var p: Vector3 = c.global_position
		var v := Vector2(p.x, p.z)
		at.append(v)
		room.append(clampf(c.shadow_size * 0.5, 0.18, 1.4))
		walking.append(c.state == &"walk")
		var key := Vector2i(floori(v.x / CELL), floori(v.y / CELL))
		if not grid.has(key):
			grid[key] = []
		(grid[key] as Array).append(i)
	var k: float = clampf(delta * 10.0, 0.0, 1.0)
	for i: int in _list.size():
		if not walking[i] or at[i] == Vector2.INF:
			continue
		var push := Vector2.ZERO
		var cell := Vector2i(floori(at[i].x / CELL), floori(at[i].y / CELL))
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				for j: Variant in grid.get(cell + Vector2i(dx, dy), []):
					var jj: int = int(j)
					if jj == i:
						continue
					var d: Vector2 = at[i] - at[jj]
					var need: float = room[i] + room[jj]
					var dist: float = d.length()
					if dist >= need:
						continue
					if dist < 0.001:  # (exactly on each other: apart sideways, the same way each time)
						d = Vector2(1, 0).rotated(float(i) * 2.4)
						dist = 0.001
					var share: float = 0.5 if walking[jj] else 1.0
					push += d / dist * (need - dist) * share
		if push != Vector2.ZERO:
			var c: MarketCharacter = _list[i]
			c.global_position += Vector3(push.x, 0.0, push.y) * k
