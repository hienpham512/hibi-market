class_name NpcBudget
extends Node
## Polish-03 #25 (the owner: "the market ×3 bigger; keep performance: NPC count capped by what's on screen"): every
## few frames, the market's people (group "market_character": customers, town folk, spirits) are sorted by what the
## camera sees: one off screen or farther than FAR is not drawn and its animation stops; of those on screen only the
## CAP nearest the camera are drawn. They keep walking (their place in the town is kept), so they are there when the
## camera comes back. Hidden by their meshes' visibility range, never `visible` (the game hides some itself: a
## customer inside a store).

const CAP: int = 36
const FAR: float = 140.0
const EVERY: float = 0.3

var market: Node3D
var _t: float = 0.0
var shown: int = 0  # (tests and the FPS probe: how many are drawn now)
var hidden_count: int = 0


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or market == null:
		return
	_t = EVERY
	var cam: Camera3D = market.get_viewport().get_camera_3d()
	if cam == null:
		return
	var seen: Array = []  # [distance, character]
	var off: Array[Node3D] = []
	for n: Node in market.get_tree().get_nodes_in_group(&"market_character"):
		var ch := n as Node3D
		if ch == null or not ch.is_inside_tree() or not market.is_ancestor_of(ch):
			continue
		var at: Vector3 = ch.global_position + Vector3(0, 0.8, 0)
		var d: float = cam.global_position.distance_to(at)
		if d < FAR and cam.is_position_in_frustum(at):
			seen.append([d, ch])
		else:
			off.append(ch)
	seen.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	shown = 0
	hidden_count = 0
	for k: int in seen.size():
		var keep: bool = k < CAP
		set_drawn(seen[k][1] as Node3D, keep)
		if keep:
			shown += 1
		else:
			hidden_count += 1
	for ch: Node3D in off:
		set_drawn(ch, false)
		hidden_count += 1


## Draws a character or not: its meshes culled by distance (a visibility range beginning far beyond any camera:
## changing render layers instead made the renderer lose its light pairs, an engine bug), its animation's processing.
const HIDE_BEGIN: float = 100000.0


static func set_drawn(ch: Node3D, on: bool) -> void:
	if bool(ch.get_meta(&"budget_hidden", false)) == not on:
		return
	ch.set_meta(&"budget_hidden", not on)
	for g: Node in ch.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if on:
			gi.visibility_range_begin = float(gi.get_meta(&"budget_begin", 0.0))
		else:
			if gi.visibility_range_begin < HIDE_BEGIN:
				gi.set_meta(&"budget_begin", gi.visibility_range_begin)
			gi.visibility_range_begin = HIDE_BEGIN
	for a: Node in ch.find_children("*", "AnimationMixer", true, false):
		a.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
