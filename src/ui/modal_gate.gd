class_name ModalGate
extends RefCounted
## Polish-01 item 34 (the owner: "scrolling or clicking inside a modal also moves or zooms the map behind it"): one
## gate for the world's input. While any pop-up is open (a node in the "modal" group: windows, cards, the orders panel,
## the book…) or the mouse is over any interface control, the camera and the world get no mouse, wheel, gesture or
## pan keys. Pop-ups join the group in their _ready (ModalGate.join(self)).

const GROUP: StringName = &"modal"


static func join(node: Node) -> void:
	node.add_to_group(GROUP)


## Whether the world should ignore input now.
static func blocking(viewport: Viewport) -> bool:
	if viewport == null:
		return false
	for n: Node in viewport.get_tree().get_nodes_in_group(GROUP):
		if n.is_inside_tree() and (not (n is CanvasItem) or (n as CanvasItem).is_visible_in_tree()) \
				and (not (n is CanvasLayer) or (n as CanvasLayer).visible):
			return true
	return viewport.gui_get_hovered_control() != null
