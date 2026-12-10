class_name FaceCanvas
extends Control
## The Character Studio's face painter (D196): one cell of a character's layered face atlas (face_layers.gdshader,
## 4 x 4 cells), shown big over the skin colour with the rest of the face faint beneath, painted with the mouse.
## Left button paints with the chosen tool, right button always erases; Mirror paints both sides at once (the cell's
## left half is the character's right eye, and the other way round). Every stroke can be undone.

signal painted  # (after each dab: the 3D preview updates)
signal stroke_started  # (before a stroke changes anything: the studio keeps an undo copy)
signal colour_picked(colour: Color)

enum Tool { BRUSH, ERASER, PICKER }

const GRID: int = 4
## Cells shown faint under the painted one (a neutral face): eye white, iris, lid, brows, mouth, blush, nose.
const UNDERLAY: Array[int] = [0, 1, 12, 4, 5, 9, 10]

var atlas: Image
var texture: ImageTexture
var cell: int = 0
var tool: Tool = Tool.BRUSH
var colour: Color = Color(0.17, 0.12, 0.12)
## Brush radius in atlas pixels and how solid it is (0-1); hardness 1 = a crisp edge, 0 = soft all the way.
var radius: float = 4.0
var strength: float = 1.0
var hardness: float = 0.7
var mirror: bool = true
var skin: Color = Color(0.98, 0.86, 0.76)
var show_underlay: bool = true
var _last: Vector2 = Vector2.INF
var _erasing: bool = false


func setup(image: Image) -> void:
	atlas = image
	if atlas.get_format() != Image.FORMAT_RGBA8:
		atlas.convert(Image.FORMAT_RGBA8)
	texture = ImageTexture.create_from_image(atlas)
	queue_redraw()


func cell_size() -> int:
	return atlas.get_width() / GRID if atlas != null else 256


func cell_origin(index: int) -> Vector2i:
	return Vector2i(index % GRID, index / GRID) * cell_size()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area, skin)
	if atlas == null:
		return
	var c: float = float(cell_size())
	if show_underlay:
		for i: int in UNDERLAY:
			if i != cell:
				draw_texture_rect_region(texture, area, Rect2(Vector2(cell_origin(i)), Vector2(c, c)), Color(1, 1, 1, 0.3))
	draw_texture_rect_region(texture, area, Rect2(Vector2(cell_origin(cell)), Vector2(c, c)))
	var guide := Color(0.2, 0.3, 0.5, 0.25)
	draw_line(Vector2(size.x / 2.0, 0), Vector2(size.x / 2.0, size.y), guide)
	draw_line(Vector2(0, size.y / 2.0), Vector2(size.x, size.y / 2.0), guide)
	var mouse: Vector2 = get_local_mouse_position()
	if area.has_point(mouse):
		var r: float = radius * size.x / c
		draw_arc(mouse, r, 0, TAU, 32, Color(1, 1, 1, 0.8), 1.0)
		if mirror:
			draw_arc(Vector2(size.x - mouse.x, mouse.y), r, 0, TAU, 32, Color(1, 1, 1, 0.4), 1.0)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if button.pressed:
			_erasing = button.button_index == MOUSE_BUTTON_RIGHT
			if tool == Tool.PICKER and not _erasing:
				_pick(button.position)
				return
			stroke_started.emit()
			_last = Vector2.INF
			_dab_to(button.position)
		else:
			_last = Vector2.INF
		accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		queue_redraw()
		if motion.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT) and _last != Vector2.INF:
			_dab_to(motion.position)
			accept_event()


func _to_atlas(at: Vector2) -> Vector2:
	var c: float = float(cell_size())
	return Vector2(cell_origin(cell)) + at / size * c


func _pick(at: Vector2) -> void:
	var p: Vector2i = Vector2i(_to_atlas(at))
	var picked: Color = atlas.get_pixelv(p)
	if picked.a > 0.05:
		colour = Color(picked, 1.0)
		colour_picked.emit(colour)


## Dabs from the last point to this one (spaced a quarter of the brush apart).
func _dab_to(at: Vector2) -> void:
	var to: Vector2 = _to_atlas(at)
	var from: Vector2 = _to_atlas(_last) if _last != Vector2.INF else to
	var steps: int = maxi(1, ceili(from.distance_to(to) / maxf(radius * 0.25, 0.5)))
	for s: int in steps:
		var p: Vector2 = from.lerp(to, float(s + 1) / float(steps)) if _last != Vector2.INF else to
		_dab(p)
		if mirror:
			var o: Vector2 = Vector2(cell_origin(cell))
			_dab(Vector2(o.x + float(cell_size()) - (p.x - o.x), p.y))
	_last = at
	texture.update(atlas)
	queue_redraw()
	painted.emit()


func _dab(centre: Vector2) -> void:
	var o: Vector2i = cell_origin(cell)
	var c: int = cell_size()
	var r: int = ceili(radius)
	var erase: bool = _erasing or tool == Tool.ERASER
	for y: int in range(maxi(o.y, int(centre.y) - r), mini(o.y + c, int(centre.y) + r + 1)):
		for x: int in range(maxi(o.x, int(centre.x) - r), mini(o.x + c, int(centre.x) + r + 1)):
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(centre) / maxf(radius, 0.5)
			if d > 1.0:
				continue
			var a: float = strength * (1.0 if d <= hardness else 1.0 - (d - hardness) / maxf(1.0 - hardness, 0.001))
			if a <= 0.0:
				continue
			var under: Color = atlas.get_pixel(x, y)
			if erase:
				under.a = maxf(0.0, under.a - a)
				atlas.set_pixel(x, y, under)
			else:
				var out_a: float = a + under.a * (1.0 - a)
				var rgb: Color = (colour * a + under * under.a * (1.0 - a)) / maxf(out_a, 0.0001)
				atlas.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, out_a))
