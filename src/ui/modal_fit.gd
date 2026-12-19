class_name ModalFit
extends Node
## D1188 (the owner: "the modal overflows the screen; I don't want to mention this again: make sure no modal overflows
## the screen"): added to every pop-up by ModalGate.join. Each frame, each of the pop-up's own panels (its Controls
## under the layer, not the full-screen shades behind them) larger than the screen (less a margin) is scaled down round
## its middle until it fits, and brought back inside the screen; one that fits is left as it is.

const MARGIN: float = 0.9  # (D1193: room round it: never touching the screen's edges)

var _scaled: Dictionary = {}  # Control -> the scale it was given


func _ready() -> void:
	process_priority = 1000  # (after the pop-up's own code and its pop-in, each frame)


func _process(_delta: float) -> void:
	var host: Node = get_parent()
	if host == null:
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x < 10.0 or view.y < 10.0:
		return
	for c: Control in _panels(host, view):
		_fit(c, view)


## The pop-up's own panels: the Controls right under a layer (or under a full-screen root), never a full-screen shade.
func _panels(host: Node, view: Vector2) -> Array[Control]:
	var out: Array[Control] = []
	var roots: Array[Node] = []
	if host is Control and not _full(host as Control, view):
		out.append(host as Control)
		return out
	roots.append(host)
	for n: Node in host.get_children():  # (a full-screen root holding the panel: look one level in)
		if n is Control and _full(n as Control, view):
			roots.append(n)
	for r: Node in roots:
		for n: Node in r.get_children():
			var c := n as Control
			if c != null and c.visible and not _full(c, view) and not out.has(c):
				out.append(c)
	return out


static func _full(c: Control, view: Vector2) -> bool:
	return c.anchor_left <= 0.0 and c.anchor_top <= 0.0 and c.anchor_right >= 1.0 and c.anchor_bottom >= 1.0 \
		or (c.size.x >= view.x - 1.0 and c.size.y >= view.y - 1.0 and c.position.length() < 1.0)


func _fit(c: Control, view: Vector2) -> void:
	var size: Vector2 = c.size
	if size.x < 1.0 or size.y < 1.0:
		return
	var room: Vector2 = view * MARGIN
	var k: float = minf(1.0, minf(room.x / size.x, room.y / size.y))
	if k >= 0.999:
		if _scaled.has(c):  # (it fits again: its own size back)
			_scaled.erase(c)
			c.scale = Vector2.ONE
		return
	c.pivot_offset = size * 0.5
	if not _scaled.has(c) or absf(c.scale.x - k) > 0.001:
		c.scale = Vector2(k, k)
	_scaled[c] = k
	# (inside the screen: its drawn box moved in if it sticks out)
	var drawn := Rect2(c.global_position + size * 0.5 * (1.0 - k), size * k)
	var shift := Vector2.ZERO
	var lo: Vector2 = view * (1.0 - MARGIN) * 0.5
	if drawn.position.x < lo.x:
		shift.x = lo.x - drawn.position.x
	elif drawn.end.x > view.x - lo.x:
		shift.x = view.x - lo.x - drawn.end.x
	if drawn.position.y < lo.y:
		shift.y = lo.y - drawn.position.y
	elif drawn.end.y > view.y - lo.y:
		shift.y = view.y - lo.y - drawn.end.y
	if shift != Vector2.ZERO:
		c.position += shift
