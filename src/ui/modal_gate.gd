class_name ModalGate
extends RefCounted
## Polish-01 item 34 (the owner: "scrolling or clicking inside a modal also moves or zooms the map behind it"): one
## gate for the world's input. While any pop-up is open (a node in the "modal" group: windows, cards, the orders panel,
## the book…) or the mouse is over any interface control, the camera and the world get no mouse, wheel, gesture or
## pan keys. Pop-ups join the group in their _ready (ModalGate.join(self)).

const GROUP: StringName = &"modal"


## D709 (the owner: "only one modal open at a time: while one is open, no other shows over it; when a child modal
## closes, the one it came from opens again; check it for the whole game"): every pop-up joins a stack. A new one makes
## the one showing step aside (hidden, remembered); when it goes, the one under it shows again. A pop-up that was
## already hidden by its own code (a map toggled off) is never brought back by the stack.
static var _stack: Array[WeakRef] = []


static func join(node: Node) -> void:
	node.add_to_group(GROUP)
	if node.get_node_or_null(^"ModalFit") == null:  # (D1188: never larger than the screen)
		var fit := ModalFit.new()
		fit.name = "ModalFit"
		node.add_child.call_deferred(fit)
	if node.has_meta(&"modal_free"):  # (shown alongside others: never stacked)
		return
	var top: Node = _top()
	if top != null and top != node:
		_step_aside(top)
	var ref: WeakRef = weakref(node)  # (one ref: the stack and the signals compare the same one)
	_stack.append(ref)
	node.tree_exiting.connect(_gone.bind(ref), CONNECT_ONE_SHOT)
	if node.has_signal(&"visibility_changed"):
		node.connect(&"visibility_changed", _toggled.bind(ref))


## D1331: whether any pop-up or window is showing now.
static func any_open() -> bool:
	return _top() != null


## The pop-up showing now: the newest one still here that is visible, or stepped aside by the stack.
static func _top() -> Node:
	for i: int in range(_stack.size() - 1, -1, -1):
		var n: Node = _stack[i].get_ref() as Node
		if n == null or not n.is_inside_tree() or n.is_queued_for_deletion():
			continue
		if n.has_meta(&"modal_aside") or _shown(n):
			return n
	return null


static func _shown(n: Node) -> bool:
	if n is CanvasLayer:
		return (n as CanvasLayer).visible
	if n is CanvasItem:
		return (n as CanvasItem).visible
	return true


static func _set_shown(n: Node, on: bool) -> void:
	if n is CanvasLayer:
		(n as CanvasLayer).visible = on
	elif n is CanvasItem:
		(n as CanvasItem).visible = on


static func _step_aside(n: Node) -> void:
	if not _shown(n):
		return
	n.set_meta(&"modal_aside", true)
	_set_shown(n, false)


static func _gone(ref: WeakRef) -> void:
	var was_top: bool = not _stack.is_empty() and _stack[_stack.size() - 1] == ref
	_stack = _stack.filter(func(r: WeakRef) -> bool: return r != ref and r.get_ref() != null)
	if not was_top:
		return
	var under: Node = _top()
	if under != null and under.has_meta(&"modal_aside"):  # (the one it came from shows again)
		under.remove_meta(&"modal_aside")
		_set_shown(under, true)


## A pop-up hidden by its own code while on top (a map closed with its key): the one under it shows again too.
static func _toggled(ref: WeakRef) -> void:
	var n: Node = ref.get_ref() as Node
	if n == null or n.has_meta(&"modal_aside") or _shown(n):
		return
	if _stack.is_empty() or _stack[_stack.size() - 1] != ref:
		return
	_stack.erase(ref)
	_stack.append(ref)  # (kept, at the top, for when it shows again)
	var under: Node = null
	for i: int in range(_stack.size() - 2, -1, -1):
		var m: Node = _stack[i].get_ref() as Node
		if m != null and m.is_inside_tree() and m.has_meta(&"modal_aside"):
			under = m
			break
	if under != null:
		under.remove_meta(&"modal_aside")
		_set_shown(under, true)


## Polish-04 #1 (the owner: "while the mouse is over a modal, only the modal gets hover, click and scroll"): whether the
## mouse is on the interface: on any control that takes the mouse, or anywhere inside a visible pop-up's rectangle (its
## labels, pictures and gaps between buttons ignore the mouse, so the hovered control alone misses them: the world's
## hover glow and tooltip then blinked on and off as the mouse crossed a pop-up). The one test for every world hover.
static func pointer_over_ui(viewport: Viewport) -> bool:
	if viewport == null:
		return false
	if viewport.gui_get_hovered_control() != null:
		return true
	return over_modal(viewport, viewport.get_mouse_position())


## Whether `at` (viewport pixels) is inside a visible pop-up of the "modal" group (a Control, or any Control directly
## under a CanvasLayer in the group).
static func over_modal(viewport: Viewport, at: Vector2) -> bool:
	if viewport == null:
		return false
	for n: Node in viewport.get_tree().get_nodes_in_group(GROUP):
		if not n.is_inside_tree():
			continue
		if n is Control:
			var c := n as Control
			if c.is_visible_in_tree() and c.get_global_rect().has_point(at):
				return true
		elif n is CanvasLayer and (n as CanvasLayer).visible:
			for child: Node in n.get_children():
				var cc := child as Control
				if cc != null and cc.is_visible_in_tree() and cc.mouse_filter != Control.MOUSE_FILTER_IGNORE \
						and cc.get_global_rect().has_point(at):
					return true
	return false


## Whether the world should ignore input now.
static func blocking(viewport: Viewport) -> bool:
	if viewport == null:
		return false
	for n: Node in viewport.get_tree().get_nodes_in_group(GROUP):
		if n.is_inside_tree() and (not (n is CanvasItem) or (n as CanvasItem).is_visible_in_tree()) \
				and (not (n is CanvasLayer) or (n as CanvasLayer).visible):
			return true
	return viewport.gui_get_hovered_control() != null
