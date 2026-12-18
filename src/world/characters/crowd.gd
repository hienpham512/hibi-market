class_name Crowd
extends Node
## D1013 (the owner: "the NPCs and animals mustn't walk through each other, not overlapped"): in a place, the walking
## characters (customers, spirits, staff, the farm's animals and pets: every MarketCharacter shown) keep their room: one
## walking into another's is pushed gently aside, frame by frame (only the walker: one sitting, queueing or serving at
## a counter is never shoved off its spot; two walkers share the push). Each one's room is from its own size (its
## shadow's), so a cow keeps more than a hen. A grid of cells keeps it cheap; the list is gathered twice a second.
## D1017 (the owner's screenshot: a crowd stuck head-on on a bridge: "don't let them get stuck on each other: they
## avoid and keep going"): a walker is never pushed back against its way (that part of the push is dropped); it steps
## aside instead: meeting another head-on, each keeps to its own right and they pass; coming up on one, it goes round
## the side the other isn't on. Its way is how it moved since the last frame.

const CELL: float = 1.6
const GATHER_SECONDS: float = 0.5

var place: Node3D

var _list: Array[MarketCharacter] = []
var _gather: float = 0.0
var _last: Dictionary = {}  # character -> where it stood last frame (its way)
## D1027 (the owner's screenshot: one stuck on Tama at her stand): never a deadlock: a walker pushed but getting nowhere
## for STUCK_SECONDS is let through (not pushed) for FREE_SECONDS; and one walking to a spot by another isn't pushed
## off it (it may stand right by them: a helper at Tama's, a customer at a counter).
const STUCK_SECONDS: float = 1.0
const FREE_SECONDS: float = 2.0
var _stuck: Dictionary = {}  # character -> [seconds pushed, where it stood when the pushing began]
var _free: Dictionary = {}   # character -> seconds left let through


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
	var way: Array[Vector2] = []
	var grid: Dictionary = {}
	var seen: Dictionary = {}
	for i: int in _list.size():
		var c: MarketCharacter = _list[i]
		if not is_instance_valid(c) or not c.is_inside_tree():
			at.append(Vector2.INF)
			room.append(0.0)
			walking.append(false)
			way.append(Vector2.ZERO)
			continue
		var p: Vector3 = c.global_position
		var v := Vector2(p.x, p.z)
		var before: Variant = _last.get(c)
		var moved: Vector2 = (v - (before as Vector2)) if before is Vector2 else Vector2.ZERO
		way.append(moved.normalized() if moved.length() > 0.0005 else Vector2.ZERO)
		_last[c] = v
		seen[c] = true
		at.append(v)
		room.append(clampf(c.shadow_size * 0.5, 0.18, 1.4))
		# (D1035, the owner: "the night staff stand too far from their shop": a seller at its counter is never pushed: its
		# idle round (calling out, waving) can read as walking, and each push stayed, so it drifted off; others go round it)
		walking.append(c.state == &"walk" and not c.has_meta(&"store"))
		var key := Vector2i(floori(v.x / CELL), floori(v.y / CELL))
		if not grid.has(key):
			grid[key] = []
		(grid[key] as Array).append(i)
	var k: float = clampf(delta * 10.0, 0.0, 1.0)
	for i: int in _list.size():
		if not walking[i] or at[i] == Vector2.INF:
			continue
		var ci: MarketCharacter = _list[i]
		if float(_free.get(ci, 0.0)) > 0.0:  # (D1027: let through a moment)
			_free[ci] = float(_free[ci]) - delta
			continue
		var goal := Vector2.INF  # (D1027: where it is walking to)
		if not ci.waypoints.is_empty():
			var g3: Vector3 = ci.waypoints[ci.waypoints.size() - 1]
			var g := (ci.get_parent() as Node3D).to_global(g3) if ci.get_parent() is Node3D else g3
			goal = Vector2(g.x, g.z)
		var push := Vector2.ZERO
		var h: Vector2 = way[i]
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
					if goal != Vector2.INF and goal.distance_to(at[jj]) < need + 0.3:
						continue  # (D1027: its way ends by this one: it may come right up to it)
					if dist < 0.001:  # (exactly on each other: apart sideways, the same way each time)
						d = Vector2(1, 0).rotated(float(i) * 2.4)
						dist = 0.001
					var share: float = 0.5 if walking[jj] else 1.0
					var away: Vector2 = d / dist * (need - dist) * share
					if h != Vector2.ZERO:
						var back: float = away.dot(h)
						if back < 0.0:  # (never pushed back against its way: that part dropped)
							away -= h * back
						var right := Vector2(-h.y, h.x)  # (its right, on the ground seen from above)
						var other_side: float = (at[jj] - at[i]).dot(right)
						var head_on: bool = way[jj] != Vector2.ZERO and way[jj].dot(h) < -0.5
						var step: float = (need - dist) * 0.8
						if head_on or absf(other_side) < 0.05:
							away += right * step  # (meeting head-on: each keeps to its right, they pass)
						else:
							away -= right * signf(other_side) * step  # (round the side the other isn't on)
					push += away
		if push != Vector2.ZERO:  # (D1027: pushed a whole second and hardly got anywhere: let through)
			var st: Array = _stuck.get(ci, [0.0, at[i]])
			st[0] = float(st[0]) + delta
			if float(st[0]) > STUCK_SECONDS:
				if at[i].distance_to(st[1] as Vector2) < 0.4:
					_stuck.erase(ci)
					_free[ci] = FREE_SECONDS
					continue
				st = [0.0, at[i]]
			_stuck[ci] = st
		else:
			_stuck.erase(ci)
		if push != Vector2.ZERO:
			var c: MarketCharacter = _list[i]
			c.global_position += Vector3(push.x, 0.0, push.y) * k
			# D1026: a penned animal never pushed out of its fence (its area, in its parent's space)
			var keep: Variant = c.get_meta(&"keep_in") if c.has_meta(&"keep_in") else null  # (has_meta first: no error spam)
			if keep is Rect2:
				var r: Rect2 = keep
				c.position.x = clampf(c.position.x, r.position.x, r.end.x)
				c.position.z = clampf(c.position.z, r.position.y, r.end.y)
			_last[c] = Vector2(c.global_position.x, c.global_position.z)  # (its way is its own walking, not the push)
	if _gather == GATHER_SECONDS:  # (the gone ones forgotten when the list is gathered again)
		for c: Variant in _last.keys():
			if not seen.has(c):
				_last.erase(c)
				_stuck.erase(c)
				_free.erase(c)
