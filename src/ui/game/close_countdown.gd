class_name CloseCountdown
extends Node
## D1281 (the owner: "a countdown on the level-up card: after it the player can click ✕ or press Esc to close; the
## reward card after the pick too, closed by Esc, with about 3 s; the level-up card 5 s"): a ✕ held shut for a few
## seconds, the seconds left shown on it, the ✕ (and the card's Esc) working once they are over. Added as a child of
## the ✕ button: `CloseCountdown.lock(button, seconds)`; `CloseCountdown.open(button)` says whether it may close now.
## D1283 (the owner: "the countdown is for Esc only: clicking ✕ can close any time"): the ✕ always works; the seconds
## shown small under it, and only Esc waits for them.

var button: Button
var left: float = 0.0
var _label: Label


static func lock(b: Button, seconds: float) -> CloseCountdown:
	var c := CloseCountdown.new()
	c.name = "CloseCountdown"
	c.button = b
	c.left = seconds
	b.add_child(c)
	return c


## Whether this ✕ may close now (no countdown, or its countdown over).
static func open(b: Button) -> bool:
	if b == null or not is_instance_valid(b):
		return true
	var c := b.get_node_or_null("CloseCountdown") as CloseCountdown
	return c == null or c.left <= 0.0


func _ready() -> void:
	_label = Label.new()
	_label.name = "Seconds"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.offset_top = 2.0
	_label.offset_bottom = 18.0
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override(&"font_size", 10)
	_label.add_theme_color_override(&"font_color", Color("fff3d6"))
	_label.add_theme_constant_override(&"outline_size", 6)
	_label.add_theme_color_override(&"font_outline_color", Color(0.10, 0.08, 0.16))
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.add_child(_label)
	_show()


func _process(delta: float) -> void:
	if left <= 0.0:
		return
	left -= delta
	if left <= 0.0:
		left = 0.0
		_label.queue_free()
		set_process(false)
		return
	_show()


func _show() -> void:
	_label.text = "Esc %d" % ceili(left)
