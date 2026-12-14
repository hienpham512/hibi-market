class_name FishCatchCard
extends CanvasLayer
## D665 (the owner: "for the player, fishing like Hibi Town, with an animation celebrating a rare catch or better"): the
## card a catch shows: its picture, name, rarity (its own colour and stars), what it is, how many, "New!" the first time
## and its price. Rare, epic and legendary: turning rays behind it, sparkles, a bigger pop, the rarity's own glow.
## Closes on a click or its ✕ (never by itself); one at a time (GamePlay._show_overlay).

signal closed

const RARITY_COLOURS: Dictionary = {&"common": Color(0.86, 0.86, 0.82), &"uncommon": Color(0.52, 0.86, 0.50),
	&"rare": Color(0.44, 0.70, 1.0), &"epic": Color(0.80, 0.52, 1.0), &"legendary": Color(1.0, 0.80, 0.30)}
const RARITY_NAMES: Dictionary = {&"common": "Common", &"uncommon": "Uncommon", &"rare": "Rare", &"epic": "Epic",
	&"legendary": "Legendary"}
const KIND_NAMES: Dictionary = {&"fish": "Fish", &"creature": "Creature", &"junk": "Junk"}
const _WORDS: Array = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Fish", "Creature", "Junk", "New!",
	"Caught!", "A rare catch!", "An epic catch!", "A legendary catch!"]  # i18n

var item: ItemData
var count: int = 1
var first: bool = false
var picture: Texture2D

var _card: Control
var _rays: Control
var _t: float = 0.0


func _ready() -> void:
	ModalGate.join(self)
	layer = 45
	var rank: int = CatchRoll.rank(item)
	var colour: Color = RARITY_COLOURS.get(item.rarity, Color.WHITE)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.45 if rank >= 2 else 0.25)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(_on_click)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(360, 420)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(holder)
	if rank >= 2:  # (the rays turning behind a rare catch)
		_rays = _Rays.new()
		_rays.colour = colour
		_rays.count = 10 + rank * 2
		_rays.set_anchors_preset(Control.PRESET_FULL_RECT)
		_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(_rays)
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(26, 20, 26, 22))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(300, 0)
	panel.position = Vector2(30, 40)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_click)
	var edge := panel.get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat
	if edge != null:
		edge.border_color = colour
		edge.set_border_width_all(3 if rank >= 2 else 2)
		edge.shadow_color = Color(colour, 0.5 if rank >= 2 else 0.15)
		edge.shadow_size = 24 if rank >= 2 else 8
		panel.add_theme_stylebox_override(&"panel", edge)
	holder.add_child(panel)
	_card = panel
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 6)
	panel.add_child(col)
	var top := HBoxContainer.new()
	var head: Label = UiStyle.title(tr(["Caught!", "Caught!", "A rare catch!", "An epic catch!", "A legendary catch!"][rank]), 14)
	head.add_theme_color_override(&"font_color", colour if rank >= 2 else Color("ffd27a"))
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	var x: Button = UiStyle.button("✕", 11)
	x.pressed.connect(close)
	top.add_child(x)
	col.add_child(top)
	var pic := TextureRect.new()
	pic.texture = picture
	pic.custom_minimum_size = Vector2(150, 150)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var name_l: Label = UiStyle.title(tr(item.display_name) + ("  ×%d" % count if count > 1 else ""), 16)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_l)
	var stars: String = "★".repeat(rank + 1) + "☆".repeat(4 - rank)
	var rare_l: Label = UiStyle.label(stars + "  " + tr(String(RARITY_NAMES.get(item.rarity, "Common"))) + "  ·  "
		+ tr(String(KIND_NAMES.get(item.catch_kind, "Fish"))), 11, colour)
	rare_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(rare_l)
	var worth: HBoxContainer = Icons.amount("coin", Money.t("%d銭") % item.price, 20.0, Color("ffd27a"))
	worth.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(worth)
	if first:
		var ribbon: Label = UiStyle.title(tr("New!"), 12)
		ribbon.add_theme_color_override(&"font_color", Color(1.0, 0.45, 0.35))
		ribbon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(ribbon)
	if rank >= 2:
		_sparkles(holder, colour, 18 + rank * 10)
	# the pop: bigger for the rarer ones
	panel.pivot_offset = Vector2(150, 200)
	panel.scale = Vector2.ONE * (0.3 if rank >= 2 else 0.7)
	var t := panel.create_tween()
	t.tween_property(panel, "scale", Vector2.ONE * (1.12 if rank >= 3 else 1.05), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(panel, "scale", Vector2.ONE, 0.18)


func _process(delta: float) -> void:
	_t += delta
	if _rays != null:
		_rays.rotation = _t * 0.35
		_rays.pivot_offset = _rays.size * 0.5


func _on_click(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and _t > 0.4:
		close()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_E] and _t > 0.4:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()


func _sparkles(parent: Control, colour: Color, n: int) -> void:
	var p := CPUParticles2D.new()
	p.amount = n
	p.lifetime = 1.6
	p.one_shot = false
	p.explosiveness = 0.2
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 150.0
	p.gravity = Vector2(0, -30)
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 50.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = colour.lightened(0.3)
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	p.color_ramp = fade
	p.position = Vector2(180, 210)
	parent.add_child(p)


## The light turning behind a rare catch: soft rays of the rarity's colour.
class _Rays extends Control:
	var colour: Color = Color.WHITE
	var count: int = 12

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = maxf(size.x, size.y) * 0.75
		for i: int in count:
			var a: float = TAU * i / count
			var w: float = TAU / count * 0.28
			draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a - w), sin(a - w)) * r, c + Vector2(cos(a + w), sin(a + w)) * r]),
				Color(colour, 0.16))
		draw_circle(c, r * 0.35, Color(colour, 0.12))
