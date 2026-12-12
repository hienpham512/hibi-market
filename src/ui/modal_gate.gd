class_name ModalGate
extends RefCounted
## Polish-01 item 34 (the owner: "scrolling or clicking inside a modal also moves or zooms the map behind it"): one
## gate for the world's input. While any pop-up is open (a node in the "modal" group: windows, cards, the orders panel,
## the book…) or the mouse is over any interface control, the camera and the world get no mouse, wheel, gesture or
## pan keys. Pop-ups join the group in their _ready (ModalGate.join(self)).

const GROUP: StringName = &"modal"


static func join(node: Node) -> void:
	node.add_to_group(GROUP)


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
