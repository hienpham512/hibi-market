class_name FishStartCard
extends CanvasLayer
## D699 (the owner: "clicking the water should show a modal asking to start fishing, not start at once"): which water
## this is, what can be caught there (how many of its catches are in the Fish Book), the rod's uses left; Start fishing,
## or ✕. decided(true) to start.

signal decided(start: bool)
## D1364 (the owner: "how to use the fish trap? clicking the water asks for fishing only"): Set a trap here pressed.
signal trap_chosen

var water_name: String = ""
var found: int = 0
var of: int = 0
var rod_uses: int = 0
## Fish traps in hand (D1364): above 0, a "Set a trap here" button beside Start fishing.
var traps: int = 0
var trap_minutes: int = 0
var traps_out: int = 0  # (D1370: traps on the water now, of traps_most at most)
var traps_most: int = 12
var picture: Texture2D

var _done: bool = false


func _ready() -> void:
	ModalGate.join(self)
	layer = 45
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.04, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel: UiPanel = UiPanel.make(&"small", Vector4(26, 18, 26, 22))
	panel.custom_minimum_size = Vector2(380, 0)
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	panel.add_child(col)
	var top := HBoxContainer.new()
	var head: Label = UiStyle.title(tr("Go fishing?"), 16)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	var x: Button = Icons.round_button("close", tr("Close"), 32.0)
	x.pressed.connect(_decide.bind(false))
	top.add_child(x)
	col.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	var pic := TextureRect.new()
	pic.texture = picture if picture != null else Icons.best("fishing_rod")
	pic.custom_minimum_size = Vector2(72, 72)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(pic)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_child(UiStyle.label(water_name, 13, Color("ffd27a")))
	info.add_child(Icons.amount("book", tr("In your Fish Book: %d of %d") % [found, of], 22.0, UiPanel.TEXT))
	info.add_child(Icons.amount("fishing_rod", tr("Rod: %d uses left") % rod_uses, 22.0, UiPanel.TEXT))
	row.add_child(info)
	col.add_child(row)
	var how: Label = UiStyle.label(tr("Wait for a shadow to bite, then click. You keep fishing after each catch until you press Quit."), 10,
		Color(UiPanel.TEXT, 0.75))
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(how)
	var go: Button = UiStyle.button(tr("Start fishing"), 13)
	go.icon = Icons.best("fishing_rod")
	go.add_theme_constant_override(&"icon_max_width", 26)
	go.custom_minimum_size = Vector2(0, 42)
	go.pressed.connect(_decide.bind(true))
	col.add_child(go)
	if traps > 0:
		var tb: Button = UiStyle.button(tr("Set a trap here (%d in hand)") % traps if traps_out < traps_most
			else tr("All %d traps are out") % traps_most, 12)
		tb.disabled = traps_out >= traps_most
		tb.icon = Icons.best("fish_trap")
		tb.add_theme_constant_override(&"icon_max_width", 24)
		tb.custom_minimum_size = Vector2(0, 38)
		tb.tooltip_text = tr("It catches %d fish by itself in %d minutes: click it then to empty it, or your fisher will.") % [12, trap_minutes]
		tb.pressed.connect(func() -> void:
			if _done:
				return
			trap_chosen.emit()
			_decide(false))
		col.add_child(tb)
	UiMotion.pop_in(panel, 0.94)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_decide(false)
	elif key.keycode in [KEY_ENTER, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		_decide(true)


func _decide(start: bool) -> void:
	if _done:
		return
	_done = true
	decided.emit(start)
	queue_free()
