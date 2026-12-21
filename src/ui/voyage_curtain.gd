class_name VoyageCurtain
extends CanvasLayer
## D1381, D1382 (the owner: "going to the island should have a different loading screen"; "the loading painting should
## look Japanese style like the map"): the sea crossing between the mainland and Hoshimi-jima, its own transition (the
## noren curtain is the land's). A painted sea chart like the world map (assets/ui/art/map/voyage_sea.png, painted by
## tools/paint/paint_voyage.py: washi, ink-wash sea and inked waves, the mainland's port on the left, the island on the
## right, gold kasumi clouds, 星見島航路) fades in; Grandmother's mothership (her model, rendered and painted in) sails
## across it on the swell, a red dotted route drawn in behind her, as the map's roads; tinted by the hour (night
## indigo, dusk warm); a name plate says where to. The place changes behind it (same calls as NorenCurtain:
## `covered`, `hold`, `finished`), then it fades out. About 2.5 s.

signal covered
signal finished

const ART: String = "res://assets/ui/art/map/voyage_sea.png"
const SHIP_R: String = "res://assets/ui/art/map/voyage_ship_r.png"
const SHIP_L: String = "res://assets/ui/art/map/voyage_ship_l.png"
const ART_SIZE: Vector2 = Vector2(2400, 1500)
## The route on the painting (shares of it): the mainland's pier, the open sea, Hoshimi-jima's quay.
const ROUTE: Array[Vector2] = [Vector2(0.19, 0.61), Vector2(0.34, 0.68), Vector2(0.5, 0.67), Vector2(0.64, 0.6), Vector2(0.75, 0.57)]
const MIN_SECONDS: float = 2.3
const FADE_IN: float = 0.35
const FADE_OUT: float = 0.45

var to_island: bool = true
var hold: bool = false
var _root: Control
var _paper: TextureRect
var _route: RouteLine
var _ship: TextureRect
var _plate: PanelContainer
var _label: Label
var _t: float = 0.0
var _running: bool = false


func _ready() -> void:
	layer = 90  # (over the notices too: a crossing is the whole screen)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.modulate.a = 0.0
	_root.visible = false
	add_child(_root)
	var back := ColorRect.new()  # (behind the painting where the screen is wider than it)
	back.color = Color(0.2, 0.17, 0.13)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(back)
	_paper = TextureRect.new()
	_paper.texture = load(ART) as Texture2D
	_paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_paper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_paper)
	_route = RouteLine.new()
	_route.set_anchors_preset(Control.PRESET_FULL_RECT)
	_route.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_route)
	_ship = TextureRect.new()
	_ship.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ship.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_ship.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ship)
	_plate = PanelContainer.new()  # (a washi name plate, as the map's)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f8f0de")
	sb.border_color = Color("784628")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0.2, 0.12, 0.05, 0.35)
	sb.shadow_size = 8
	_plate.add_theme_stylebox_override(&"panel", sb)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_plate)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 28)
	_label.add_theme_color_override(&"font_color", Color("2a1a14"))
	_plate.add_child(_label)


## The painting's point (shares) on the screen (the painting covers the screen, centred).
func _on_screen(p: Vector2) -> Vector2:
	var size: Vector2 = _root.size
	var k: float = maxf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)
	return (size - ART_SIZE * k) * 0.5 + p * ART_SIZE * k


## A point along the route, 0 (the mainland's pier) to 1 (the island's quay): a smooth curve through ROUTE.
static func route_at(f: float) -> Vector2:
	var n: int = ROUTE.size() - 1
	var x: float = clampf(f, 0.0, 1.0) * n
	var i: int = mini(int(x), n - 1)
	var t: float = x - i
	var p0: Vector2 = ROUTE[maxi(i - 1, 0)]
	var p3: Vector2 = ROUTE[mini(i + 2, n)]
	return ROUTE[i].cubic_interpolate(ROUTE[i + 1], p0, p3, t)


func _tint(hour: float) -> Color:
	if hour < 5.0 or hour >= 20.0:
		return Color(0.58, 0.62, 0.86)  # night: the paper under moonlight
	if hour < 7.0 or hour >= 17.5:
		return Color(1.0, 0.88, 0.78)  # dawn, dusk
	return Color.WHITE


func play() -> void:
	_ship.texture = load(SHIP_R if to_island else SHIP_L) as Texture2D
	_paper.modulate = _tint(GameClock.hour())
	_ship.modulate = _paper.modulate.lerp(Color.WHITE, 0.4)
	_label.text = tr("Sailing to Hoshimi-jima…") if to_island else tr("Sailing back to the mainland…")
	_t = 0.0
	_running = true
	_root.visible = true
	_place()
	var fade := create_tween()
	fade.tween_property(_root, ^"modulate:a", 1.0, FADE_IN)
	await fade.finished
	covered.emit()
	var waited: float = 0.0
	while (waited < MIN_SECONDS or hold) and waited < 10.0:  # (the crossing seen whole; never stuck)
		await get_tree().process_frame
		waited += get_process_delta_time()
	hold = false
	await get_tree().process_frame
	var out := create_tween()
	out.tween_property(_root, ^"modulate:a", 0.0, FADE_OUT)
	await out.finished
	_running = false
	_root.visible = false
	finished.emit()


func _process(delta: float) -> void:
	if _running:
		_t += delta
		_place()


## Where everything is this frame: the ship along the route (eased, on the swell), the route drawn up to her.
func _place() -> void:
	var size: Vector2 = _root.size
	var f: float = ease(clampf(_t / (MIN_SECONDS + FADE_IN), 0.0, 1.0), -1.6)  # (slow from the pier, slow into the quay)
	var along: float = f if to_island else 1.0 - f
	var at: Vector2 = _on_screen(route_at(along))
	var h: float = size.y * 0.3
	_ship.size = Vector2(h * 557.0 / 520.0, h)
	_ship.pivot_offset = Vector2(_ship.size.x * 0.5, _ship.size.y * 0.85)
	_ship.position = at - Vector2(_ship.size.x * 0.5, _ship.size.y * 0.85) + Vector2(0, sin(_t * 2.2) * size.y * 0.006)
	_ship.rotation = 0.035 * sin(_t * 2.2 + 0.6)
	_route.points.clear()
	var from: float = 0.0 if to_island else along
	var to: float = along if to_island else 1.0
	var dots: int = int((to - from) * 70.0)
	for k: int in dots + 1:
		_route.points.append(_on_screen(route_at(from + (to - from) * k / maxf(1.0, dots))))
	_route.dot = maxf(3.0, size.y * 0.0045)
	_route.queue_redraw()
	_plate.reset_size()
	_plate.position = Vector2((size.x - _plate.size.x) * 0.5, size.y * 0.8)  # (over open sea, clear of the cartouche)


## The red-brown dotted route, as the map's roads.
class RouteLine:
	extends Control

	var points: Array[Vector2] = []
	var dot: float = 4.0

	func _draw() -> void:
		for p: Vector2 in points:
			draw_circle(p, dot, Color(0.62, 0.24, 0.16, 0.85))
