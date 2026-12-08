class_name OrderRings
extends HBoxContainer
## The taken orders on the HUD (game-flow.md section 3.1): one round chip per order with the first good's picture and
## its patience ring running down (green, then amber, then red), the time left under it; it glows when everything is
## in the storehouse. Click a chip to open the orders. A view only: it reads the game and emits `opened`.

signal opened

const SIZE: float = 46.0
var game: GameState
var _chips: Array[Control] = []
var _key: String = ""


func _ready() -> void:
	add_theme_constant_override(&"separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if game == null:
		return
	var mine: Array = game.taken.filter(func(o: Variant) -> bool: return not (o as Dictionary).has("staff"))  # (sellers' orders: not on the HUD)
	var key: String = ",".join(mine.map(func(o: Variant) -> String: return String((o as Dictionary).id)))
	if key != _key:
		_key = key
		for c: Control in _chips:
			c.queue_free()
		_chips.clear()
		for o: Variant in mine:
			var chip := _Chip.new()
			chip.game = game
			chip.order = o
			chip.custom_minimum_size = Vector2(SIZE + 8.0, SIZE + 20.0)
			chip.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					opened.emit())
			add_child(chip)
			_chips.append(chip)
	for c: Control in _chips:
		c.queue_redraw()


## Colour of a ring with this share of time left.
static func ring_colour(left: float) -> Color:
	if left > 0.5:
		return Color("8fd694")
	if left > 0.2:
		return Color("ffc96b")
	return Color("ff7a6b")


## m:ss.
static func time_text(seconds: int) -> String:
	seconds = maxi(0, seconds)
	return "%d:%02d" % [seconds / 60, seconds % 60]


class _Chip:
	extends Control
	var game: GameState
	var order: Dictionary
	var _icon: Texture2D

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = TranslationServer.translate("Orders")
		var first: String = String((order.items as Dictionary).keys()[0]) if not (order.items as Dictionary).is_empty() else "orders"
		_icon = Icons.best(first)
		if _icon == null:
			_icon = Icons.line_texture("orders")

	func _draw() -> void:
		var r: float = OrderRings.SIZE / 2.0
		var c := Vector2(size.x / 2.0, r + 2.0)
		var left: float = OrderRules.time_left(order, game.now())
		var ready: bool = OrderRules.ready_to_deliver(game, order)
		draw_circle(c, r, Color(0.07, 0.08, 0.16, 0.78))
		if ready:
			draw_circle(c, r + 3.0, Color(1.0, 0.82, 0.45, 0.25 + 0.15 * sin(Time.get_ticks_msec() / 200.0)), false, 4.0, true)
		draw_arc(c, r - 3.0, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 4.0, true)
		draw_arc(c, r - 3.0, -PI / 2.0, -PI / 2.0 + TAU * left, 48, OrderRings.ring_colour(left), 4.0, true)
		if _icon != null:
			var s: float = r * 1.15
			draw_texture_rect(_icon, Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s)), false)
		var font: Font = get_theme_default_font()
		var t: String = OrderRings.time_text(int(order.ends) - game.now())
		var fs: int = 11
		var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(font, Vector2(c.x - w / 2.0, OrderRings.SIZE + 16.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.05, 0.05, 0.1, 0.9))
		draw_string(font, Vector2(c.x - w / 2.0, OrderRings.SIZE + 16.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, OrderRings.ring_colour(left) if not ready else Color("ffd27a"))
