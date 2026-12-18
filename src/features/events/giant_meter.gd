class_name GiantMeter
extends Node3D
## D1138 (the owner: "I don't like the bar of feeding the giant; it should have a health bar to know when it is done"):
## the giant's satisfaction as a bar over its head, like a health bar: it fills as it eats, red to orange to green,
## its words "Satisfied 60%" and "Full!" at the top. Always facing the camera, drawn over the world, above its name
## plate; it moves, grows and floats with the giant (a child of it). A view only: GiantEvent sets the value.

const WIDTH_PX: int = 300
const HEIGHT_PX: int = 34
const PIXEL_SIZE: float = 0.013  # (about 4 m wide over a giant twice its size: read at a glance)
const PRIORITY: int = 4
const EMPTY: Color = Color(0.86, 0.3, 0.24)
const HALF: Color = Color(1.0, 0.7, 0.3)
const FULL: Color = Color(0.46, 0.84, 0.42)

## Where it sits over the giant's root (metres): set before it enters the tree.
var height: float = 3.0
var _bar: Sprite3D
var _words: Label3D
var _shown: float = 0.0
var _target: float = 0.0
var _need: float = 1.0


func _ready() -> void:
	name = "GiantMeter"
	position = Vector3(0, height, 0)
	_bar = Sprite3D.new()
	_bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bar.no_depth_test = true
	_bar.render_priority = PRIORITY
	_bar.pixel_size = PIXEL_SIZE
	_bar.shaded = false
	add_child(_bar)
	_words = Label3D.new()
	_words.font = UiStyle.BODY_FONT
	_words.font_size = 40
	_words.pixel_size = 0.0075
	_words.outline_size = 10
	_words.outline_modulate = Color(0.08, 0.05, 0.1, 0.9)
	_words.modulate = Color(1.0, 0.97, 0.9)
	_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_words.no_depth_test = true
	_words.render_priority = PRIORITY + 1
	_words.position = Vector3(0, 0.52, 0)
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(_words)
	_draw(0.0)


## Its satisfaction now (it eases there).
func set_value(value: float, need: float) -> void:
	_need = maxf(need, 0.001)
	_target = clampf(value / _need, 0.0, 1.0)


func _process(delta: float) -> void:
	if absf(_shown - _target) < 0.002:
		return
	_shown = move_toward(_shown, _target, delta * 0.8)
	_draw(_shown)


func _draw(share: float) -> void:
	var img := Image.create_empty(WIDTH_PX, HEIGHT_PX, false, Image.FORMAT_RGBA8)
	var fill: Color = EMPTY.lerp(HALF, share * 2.0) if share < 0.5 else HALF.lerp(FULL, (share - 0.5) * 2.0)
	var r: float = HEIGHT_PX * 0.5
	var edge: int = int(round(share * (WIDTH_PX - 8))) + 4
	for y: int in HEIGHT_PX:
		for x: int in WIDTH_PX:
			var dx: float = maxf(0.0, maxf(r - x, x - (WIDTH_PX - 1 - r)))
			var dy: float = y - r + 0.5
			var d: float = sqrt(dx * dx + dy * dy)
			if d > r:
				continue
			var c: Color = Color(0.1, 0.07, 0.13, 0.85)  # (the dark track)
			if d > r - 3.0:
				c = Color(1.0, 0.86, 0.55, 0.95)  # (a warm rim)
			elif x < edge and d < r - 4.0:
				c = fill.lightened(0.18) if y < HEIGHT_PX * 0.45 else fill  # (a lighter top: a little shine)
			img.set_pixel(x, y, c)
	_bar.texture = ImageTexture.create_from_image(img)
	var pct: int = int(round(share * 100.0))
	_words.text = GameLanguage.t("Full!") if pct >= 100 else GameLanguage.t("Satisfied %d%%") % pct
