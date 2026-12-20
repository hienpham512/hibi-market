class_name ShipMotion
extends Node
## Polish-05 §5 (D1266): the mothership moving at its mooring, a view only. Added as a child of the ship's model; each
## frame (only while the ship is on screen) the ship bobs, rolls and pitches a little on the swell, its chochin swing on
## their cords, and its sail breathes in the wind (scaled out from its yard). The sail's parts are gathered under a
## pivot at the yard once, so it can also unfurl downwards when the ship is repaired (`unfurl`). `sail_out` glides the
## ship out to sea (the voyage's start), `moored` puts it back.

const BOB: float = 0.06
const ROLL: float = 0.018
const PITCH: float = 0.008
const SWAY: float = 0.12

var ship: Node3D
var base: Vector3
var base_yaw: float = 0.0
var _phase: float = 0.0
var _lanterns: Array[Node3D] = []
var _sail: Node3D = null
var _sailing: Tween = null


func _ready() -> void:
	ship = get_parent() as Node3D
	base = ship.position
	base_yaw = ship.rotation.y
	_phase = randf() * TAU
	var sail_parts: Array[Node3D] = []
	var lantern_parts: Array[MeshInstance3D] = []
	var box := AABB()
	for n: Node in ship.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var nm := String(m.name)
		if nm.begins_with("PaperLantern") or nm.begins_with("LacquerCap"):
			lantern_parts.append(m)
		elif nm.begins_with("Sail") or nm.begins_with("BoltRope"):
			var b: AABB = m.global_transform * m.get_aabb()
			box = b if sail_parts.is_empty() else box.merge(b)
			sail_parts.append(m)
	# (each lantern's body and caps together under a pivot at its cord's end, so it swings from there)
	var groups: Array = []  # [AABB, [parts]]
	for m: MeshInstance3D in lantern_parts:
		var b: AABB = m.global_transform * m.get_aabb()
		var found: Array = []
		for g: Array in groups:
			var gc: Vector3 = (g[0] as AABB).get_center()
			if Vector2(gc.x, gc.z).distance_to(Vector2(b.get_center().x, b.get_center().z)) < 0.3:
				found = g
		if found.is_empty():
			groups.append([b, [m]])
		else:
			found[0] = (found[0] as AABB).merge(b)
			(found[1] as Array).append(m)
	for g: Array in groups:
		var piv := Node3D.new()
		piv.name = "LanternPivot"
		var holder: Node3D = (g[1][0] as Node3D).get_parent() as Node3D
		holder.add_child(piv)
		var gb: AABB = g[0]
		piv.global_position = Vector3(gb.get_center().x, gb.end.y + 0.02, gb.get_center().z)
		for p: Node3D in g[1]:
			var tr3: Transform3D = p.global_transform
			p.get_parent().remove_child(p)
			piv.add_child(p)
			p.global_transform = tr3
		_lanterns.append(piv)
	if not sail_parts.is_empty():  # (a pivot at the yard: the sail hangs from it)
		_sail = Node3D.new()
		_sail.name = "SailPivot"
		var owner_node: Node3D = sail_parts[0].get_parent() as Node3D
		owner_node.add_child(_sail)
		var c: Vector3 = box.get_center()
		_sail.global_position = Vector3(c.x, box.end.y, c.z)  # (the yard: the top of the sail, over its middle)
		for p: Node3D in sail_parts:
			var g: Transform3D = p.global_transform
			p.get_parent().remove_child(p)
			_sail.add_child(p)
			p.global_transform = g


func _process(delta: float) -> void:
	if ship == null or not ship.is_visible_in_tree():
		return
	_phase += delta
	var t: float = _phase
	if _sailing == null or not _sailing.is_running():
		ship.position.y = base.y + BOB * sin(t * 0.7)
	ship.rotation.z = ROLL * sin(t * 0.55)
	ship.rotation.x = PITCH * sin(t * 0.43 + 1.0)
	for i: int in _lanterns.size():  # (each lantern its own swing)
		_lanterns[i].rotation.x = SWAY * sin(t * 1.3 + i * 0.9)
		_lanterns[i].rotation.z = SWAY * 0.6 * sin(t * 1.1 + i * 1.7)
	if _sail != null and _sail.scale.y > 0.99:
		_sail.scale.x = 1.0 + 0.035 * sin(t * 0.9) + 0.015 * sin(t * 2.3)


## The sail drops from its yard and fills (the repair's last moment), over `seconds`.
func unfurl(seconds: float = 2.4) -> void:
	if _sail == null:
		return
	_sail.scale = Vector3(1.0, 0.05, 1.0)
	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sail, "scale", Vector3.ONE, seconds)


## The ship glides out of the harbour along its bow (+X of the model) and fades from sight; returns when done.
func sail_out(seconds: float = 3.0, distance: float = 40.0) -> void:
	if _sailing != null and _sailing.is_running():
		return
	var ahead: Vector3 = ship.global_transform.basis.x.normalized()
	_sailing = create_tween()
	_sailing.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_sailing.tween_property(ship, "position", ship.position + ahead * distance, seconds)
	await _sailing.finished
	ship.visible = false


## Back at its mooring (after a voyage), at once.
func moored() -> void:
	if _sailing != null:
		_sailing.kill()
	ship.position = base
	ship.visible = true
