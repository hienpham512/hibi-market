class_name QueueSlot
extends PanelContainer
## Polish-01 item 36 (the owner: "factory queue reorder by drag and drop instead of the buttons"; a view only): one
## place of a workshop's queue. A waiting job can be dragged onto another waiting place to make it there; jobs already
## being made don't move and don't take drops. `moved(from, to)` (indices in the queue behind the front job) asks the
## rule (reorder_queue).

signal moved(from: int, to: int)

var queue_index: int = -1   # (-1: not a waiting job)
var picture: Texture2D


func _get_drag_data(_at: Vector2) -> Variant:
	if queue_index < 0:
		return null
	var ghost := TextureRect.new()
	ghost.texture = picture
	ghost.custom_minimum_size = Vector2(48, 48)
	ghost.size = Vector2(48, 48)
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ghost.modulate = Color(1, 1, 1, 0.85)
	var holder := Control.new()  # (the picture centred on the mouse)
	holder.add_child(ghost)
	ghost.position = Vector2(-24, -24)
	set_drag_preview(holder)
	modulate = Color(1, 1, 1, 0.4)
	return {"queue_slot": queue_index}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return queue_index >= 0 and data is Dictionary and (data as Dictionary).has("queue_slot") \
		and int((data as Dictionary).queue_slot) != queue_index


func _drop_data(_at: Vector2, data: Variant) -> void:
	moved.emit(int((data as Dictionary).queue_slot), queue_index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		modulate = Color.WHITE
