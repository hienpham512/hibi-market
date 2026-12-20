class_name CatchMeter
extends Node3D
## D1338 (the owner: "the animal keeps running and hiding: it should have the percentage bar as well; the percentage
## goes back down slowly to 0 if the player stops"): the catch meter over a chased animal, the mountain clearing's ring
## with its percent (MountainView), following the animal; it reads the rules' meter (CatchRules.meter), so it falls on
## its own between tries, and goes when it is back at 0.

const HEIGHT: float = 1.7
const RING_PX: float = 44.0  # (the viewport's own pixels: 540 high, shown larger on a big screen)
const TEXT_PX: float = 14.0

var game: GameState
var spot: String = ""
var _ring: Sprite3D
var _label: Label3D
var _pct: int = -1


## The meter on `body` for `spot` (the one already there, or a new one).
static func on(body: Node3D, state: GameState, at_spot: String) -> CatchMeter:
	var m := body.get_node_or_null("CatchMeter") as CatchMeter
	if m == null:
		m = CatchMeter.new()
		m.name = "CatchMeter"
		body.add_child(m)
	m.game = state
	m.spot = at_spot
	m.refresh()
	return m


func _ready() -> void:
	top_level = true  # (its own size and place: the animal's model may be scaled up, which made the ring huge)
	_ring = Sprite3D.new()
	_ring.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_ring.no_depth_test = true
	_ring.fixed_size = false  # (sized each frame from the camera instead: see refresh)
	_ring.pixel_size = 0.0011
	_ring.render_priority = 10
	add_child(_ring)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.fixed_size = false
	_label.pixel_size = 0.0011
	_label.font_size = 26
	_label.outline_size = 8
	_label.render_priority = 11
	_label.outline_render_priority = 10
	add_child(_label)
	refresh()


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	if game == null or _ring == null:
		return
	var parent := get_parent() as Node3D
	if parent != null and parent.is_inside_tree():
		global_transform = Transform3D(Basis(), parent.global_position + Vector3(0, HEIGHT, 0))  # (over the animal as it
		# runs; a clean transform: top_level keeps the animal's scale (×3) otherwise)
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:  # (its size on screen in pixels, whatever the camera's narrow view: RING_PX and TEXT_PX)
		var vh: float = maxf(1.0, get_viewport().get_visible_rect().size.y)
		var per_px: float = cam.size / vh if cam.projection == Camera3D.PROJECTION_ORTHOGONAL \
			else 2.0 * tan(deg_to_rad(cam.fov) * 0.5) * cam.global_position.distance_to(global_position) / vh  # (world metres a screen pixel)
		_ring.pixel_size = RING_PX * per_px / 96.0
		_label.pixel_size = TEXT_PX * per_px / 26.0
	var pct: int = clampi(int(CatchRules.meter(game, spot)), 0, 100)
	if pct <= 0:
		queue_free()
		return
	if pct != _pct:
		_pct = pct
		_ring.texture = MountainView._ring_texture(pct / 100.0)
		_label.text = "%d%%" % pct
