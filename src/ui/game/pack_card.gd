class_name PackCard
extends CanvasLayer
## D671 (the owner: "finishing the orders of the day gives a pack of rewards: kokorozuke, decorations, materials; sometimes
## a better one, at random"): the pack opened: its kind (a reward pack, a fine one, a grand one: its own colour and,
## for the better ones, turning rays and sparkles), then what was in it, each with its picture. Closes on a click or ✕
## (never by itself); one at a time (GamePlay._show_overlay).

signal closed

const COLOURS: Dictionary = {"normal": Color(1.0, 0.82, 0.48), "fine": Color(0.48, 0.74, 1.0), "grand": Color(1.0, 0.62, 0.86)}
const NAMES: Dictionary = {"normal": "Reward pack", "fine": "Fine reward pack", "grand": "Grand reward pack"}
const _WORDS: Array = ["Reward pack", "Fine reward pack", "Grand reward pack", "Orders of the day: all done!"]  # i18n

var pack: String = "normal"
var coins: int = 0
var kokoro: int = 0
var items: Dictionary = {}
var decor: Array = []   # [[icon id, name]]

var _rays: Control
var _t: float = 0.0


func _ready() -> void:
	ModalGate.join(self)
	layer = 45
	var colour: Color = COLOURS.get(pack, Color.WHITE)
	var better: bool = pack != "normal"
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(_on_click)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(440, 440)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(holder)
	_rays = FishCatchCard._Rays.new()
	_rays.colour = colour
	_rays.count = 18 if better else 12
	_rays.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays.modulate.a = 1.0 if better else 0.6
	holder.add_child(_rays)
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(26, 18, 26, 22))
	panel.custom_minimum_size = Vector2(360, 0)
	panel.position = Vector2(40, 40)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_click)
	var edge := panel.get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat
	if edge != null:
		edge.border_color = colour
		edge.set_border_width_all(3)
		edge.shadow_color = Color(colour, 0.45)
		edge.shadow_size = 22 if better else 10
		panel.add_theme_stylebox_override(&"panel", edge)
	holder.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	panel.add_child(col)
	var top := HBoxContainer.new()
	var sub: Label = UiStyle.label(tr("Orders of the day: all done!"), 10, Color(UiPanel.TEXT, 0.75))
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sub)
	var x: Button = UiStyle.button("✕", 11)
	x.pressed.connect(close)
	top.add_child(x)
	col.add_child(top)
	var head: Label = UiStyle.title(tr({"normal": "Reward pack", "fine": "Fine reward pack", "grand": "Grand reward pack"}.get(pack, "Reward pack")), 18)
	head.add_theme_color_override(&"font_color", colour)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var box := Icons.best("bundle")
	var pic := TextureRect.new()
	pic.texture = box
	pic.custom_minimum_size = Vector2(96, 96)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if Icons.is_line("bundle"):
		pic.material = Icons.glow_material(&"active")
	col.add_child(pic)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 22)
	grid.add_theme_constant_override(&"v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(grid)
	var lines: Array = [["coin", Money.t("%d銭") % coins]]
	if kokoro > 0:
		lines.append(["kokorozuke", Money.t("%d心付") % kokoro])
	for id: Variant in items:
		lines.append([String(id), "×%d" % int(items[id]), ""])
	for d: Variant in decor:  # (D765: a decoration as a tile too, its name under it, like the goods)
		lines.append([String((d as Array)[0]), "", String((d as Array)[1])])
	var k: int = 0
	for l: Array in lines:
		var a: HBoxContainer = Icons.item_tile(String(l[0]), String(l[1]), 52.0, UiPanel.TEXT, String(l[2])) if l.size() > 2 \
			else Icons.amount(String(l[0]), String(l[1]), 26.0, UiPanel.TEXT)
		a.modulate.a = 0.0
		grid.add_child(a)
		var t := a.create_tween()  # (each thing comes out of the pack in turn)
		t.tween_interval(0.25 + 0.12 * k)
		t.tween_property(a, "modulate:a", 1.0, 0.25)
		k += 1
	if better:
		var p := CPUParticles2D.new()
		p.amount = 40 if pack == "grand" else 26
		p.lifetime = 1.8
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 190.0
		p.gravity = Vector2(0, -30)
		p.initial_velocity_min = 10.0
		p.initial_velocity_max = 50.0
		p.scale_amount_min = 2.0
		p.scale_amount_max = 5.0
		p.color = colour.lightened(0.3)
		p.position = Vector2(220, 220)
		holder.add_child(p)
	panel.pivot_offset = Vector2(180, 200)
	panel.scale = Vector2.ONE * 0.3
	var pop := panel.create_tween()
	pop.tween_property(panel, "scale", Vector2.ONE * 1.08, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(panel, "scale", Vector2.ONE, 0.18)


func _process(delta: float) -> void:
	_t += delta
	if _rays != null:
		_rays.pivot_offset = _rays.size * 0.5
		_rays.rotation = _t * 0.3


func _on_click(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and _t > 0.6:
		close()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER] and _t > 0.6:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
