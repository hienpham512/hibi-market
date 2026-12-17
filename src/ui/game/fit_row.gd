class_name FitRow
extends Container
## D929 (the owner: "no sideways scroll in a window: fit the content inside, in every window"): holds one row. Its
## child is laid out at least as wide as it needs; when that is wider than the room the window gives, the child is
## scaled down to the room's width (smaller words and buttons, never cut, never scrolled). It asks for no width of its
## own, so a wide row never widens the window.

var _scale: float = 1.0


static func wrap(control: Control) -> FitRow:
	var f := FitRow.new()
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for m: StringName in [&"state", &"section", &"no_card"]:
		if control.has_meta(m):
			f.set_meta(m, control.get_meta(m))
	f.add_child(control)
	return f


func _get_minimum_size() -> Vector2:
	var c := _child()
	if c == null:
		return Vector2.ZERO
	return Vector2(0.0, c.get_combined_minimum_size().y * _scale)


func _child() -> Control:
	for n: Node in get_children():
		if n is Control and (n as Control).visible:
			return n as Control
	return null


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var c := _child()
	if c == null:
		return
	var need: Vector2 = c.get_combined_minimum_size()
	var room: float = size.x
	var s: float = 1.0 if room <= 0.0 or need.x <= room else clampf(room / need.x, 0.4, 1.0)
	var w: float = room / s if room > 0.0 else need.x
	fit_child_in_rect(c, Rect2(Vector2.ZERO, Vector2(w, maxf(need.y, size.y / s))))
	c.pivot_offset = Vector2.ZERO
	c.scale = Vector2(s, s)
	# (D1058: the owner's crash, signal 11 in fit_child_in_rect: asking to be measured again from inside the sort could
	# flip the scale back and forth and recurse until the stack ran out; now only a real change, after the sort)
	if absf(s - _scale) > 0.01:
		_scale = s
		update_minimum_size.call_deferred()
