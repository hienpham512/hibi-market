class_name ArrivalToast
extends CanvasLayer
## A toast at the top of the screen (a view only): "A legendary guest has arrived: <name>" (docs/rarity.md section 1),
## a cream popup in a tier-coloured frame with its badge, popping in, staying a few seconds, fading out, then freeing
## itself. It never takes a click.

const LAYER: int = 40
const SHOW_SECONDS: float = 3.6
const FADE_SECONDS: float = 0.5
const TOP_MARGIN: float = 28.0

var text: String = ""
var badge: String = ""
var colour: Color = UiStyle.HONEY
var panel: PanelContainer
var _time: float = 0.0
var _fading: bool = false


## The Legendary toast's text, translated.
static func legendary_text(guest_name: String) -> String:
	return GameLanguage.t("A legendary guest has arrived: %s") % GameLanguage.t(guest_name)


## Shows a toast under `parent` (the tier gives the frame colour and badge).
static func show_for(message: String, tier: RarityTier, parent: Node) -> ArrivalToast:
	var toast := ArrivalToast.new()
	toast.name = "ArrivalToast"
	toast.text = message
	if tier != null:
		toast.badge = tier.badge if GameLanguage.current() == "ja" else GameLanguage.t(tier.display_name)
		toast.colour = tier.colour
	parent.add_child(toast)
	return toast


func _ready() -> void:
	layer = LAYER
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	panel = PanelContainer.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame: StyleBoxFlat = UiStyle.popup_frame(10.0)
	frame.border_color = colour.darkened(0.15)
	frame.shadow_color = Color(colour, 0.45)  # a soft glow in the tier colour
	frame.shadow_size = 12
	frame.shadow_offset = Vector2.ZERO
	panel.add_theme_stylebox_override(&"panel", frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	if not badge.is_empty():
		var seal := PanelContainer.new()
		seal.add_theme_stylebox_override(&"panel", UiStyle.ribbon(colour.darkened(0.1)))
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mark: Label = UiStyle.title(badge, 14, UiStyle.CREAM)
		mark.name = "Badge"
		mark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		seal.add_child(mark)
		row.add_child(seal)
	var line: Label = UiStyle.title(text, 14)
	line.name = "Text"
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # (already translated)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(line)
	holder.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.position.y = TOP_MARGIN
	panel.resized.connect(_center)
	_center.call_deferred()
	_pop.call_deferred()


func _pop() -> void:
	UiMotion.pop_in(panel)


func _center() -> void:
	if panel != null and panel.get_parent() is Control:
		panel.position = Vector2(((panel.get_parent() as Control).size.x - panel.size.x) / 2.0, TOP_MARGIN)


func _process(delta: float) -> void:
	_time += delta
	if not _fading and _time >= SHOW_SECONDS:
		_fading = true
		var tween: Tween = UiMotion.fade_out(panel, FADE_SECONDS)
		if tween == null:
			queue_free()
		else:
			tween.finished.connect(queue_free)
