class_name FarmKit
extends HBoxContainer
## The farm's tool bar (D136, Hibi Town's hotbar: Tools, Seeds, Trees): round picture buttons above the dock, shown
## on the farm only: the hoe and the sickle, then each seed packet owned, then each sapling owned, with how many. The
## one in hand glows. A view only: `entries` comes from GamePlay, `picked` goes back to it.

signal picked(id: String)

var _shown: String = ""


## entries: [[id, icon, tip, count text, in hand], ...]; a [] entry puts a small gap (between the sections).
func show_entries(entries: Array) -> void:
	var sig: String = str(entries)
	if sig == _shown:
		return
	_shown = sig
	for c: Node in get_children():
		c.queue_free()
	add_theme_constant_override(&"separation", 8)
	for e: Variant in entries:
		var entry: Array = e
		if entry.is_empty():
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(10, 0)
			add_child(gap)
			continue
		var id := String(entry[0])
		var b: Button = Icons.round_button(String(entry[1]), String(entry[2]), 44.0, &"primary" if bool(entry[4]) else &"default",
			String(entry[3]), "", true)
		b.pressed.connect(func() -> void: picked.emit(id))
		add_child(Icons.captioned(b, String(entry[2]), 54.0))
