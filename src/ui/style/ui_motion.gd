class_name UiMotion
extends RefCounted
## Shared UI animations: one place for durations, easings and the Reduce
## motion setting, so every panel, button and popup moves the same gentle
## way (docs/animation.md, "UI animation"). Adapted from Hibi Town's UiMotion.
##
## With Reduce motion on, things still appear, highlight and fade (state is
## never shown by motion alone), but nothing slides, bounces or scales.
## Every tween is bound to the node it animates, so it stops when the node
## leaves the tree.

const FAST: float = 0.12
const NORMAL: float = 0.2
const SLOW: float = 0.3
const SECTION: String = "display"
const KEY: String = "reduce_motion"
## A press squashes the button onto its bottom; release springs back
## (docs/animation.md: soft press, scale 0.95, release bounce).
const PRESS_SCALE: Vector2 = Vector2(1.05, 0.92)
const HOVER_SCALE: Vector2 = Vector2(1.04, 1.04)

## Device settings file (tests point it elsewhere).
static var settings_path: String = DeviceSettings.DEFAULT_PATH
static var reduced: bool = false
static var _loaded: bool = false


static func load_settings() -> void:
	_loaded = true
	reduced = bool(DeviceSettings.get_value(settings_path, SECTION, KEY, false))


static func is_reduced() -> bool:
	if not _loaded:
		load_settings()
	return reduced


static func set_reduced(value: bool) -> void:
	_loaded = true
	if value == reduced:
		return
	reduced = value
	DeviceSettings.set_value(settings_path, SECTION, KEY, value)
	var bus: Node = _event_bus()
	if bus != null:
		bus.setting_changed.emit(SECTION, KEY, value)


## A panel or popup appearing: fade in and settle from slightly small.
static func pop_in(control: Control, from_scale: float = 0.92) -> Tween:
	if not control.is_inside_tree():
		return null
	control.pivot_offset = control.size / 2.0
	control.modulate.a = 0.0
	var tween := control.create_tween().set_parallel()
	tween.tween_property(control, ^"modulate:a", 1.0, FAST)
	if is_reduced():
		control.scale = Vector2.ONE
	else:
		control.scale = Vector2(from_scale, from_scale)
		tween.tween_property(control, ^"scale", Vector2.ONE, NORMAL).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


## A panel sliding in from `offset` (pixels) while fading in (0.2-0.3 s).
static func slide_in(control: Control, offset: Vector2) -> Tween:
	if not control.is_inside_tree():
		return null
	var rest: Vector2 = control.position
	control.modulate.a = 0.0
	var tween := control.create_tween().set_parallel()
	tween.tween_property(control, ^"modulate:a", 1.0, NORMAL)
	if not is_reduced():
		control.position = rest + offset
		tween.tween_property(control, ^"position", rest, SLOW).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	return tween


## Fades a node out (then hides it unless `keep_visible`).
static func fade_out(item: CanvasItem, seconds: float = NORMAL, keep_visible: bool = false) -> Tween:
	if not item.is_inside_tree():
		item.visible = keep_visible
		return null
	var tween := item.create_tween()
	tween.tween_property(item, ^"modulate:a", 0.0, seconds)
	if not keep_visible:
		tween.tween_callback(item.hide)
	return tween


## A small "boing". Nothing when reduced.
static func bump(control: Control, amount: float = 0.08) -> Tween:
	if is_reduced() or not control.is_inside_tree():
		return null
	control.pivot_offset = control.size / 2.0
	var tween := control.create_tween()
	tween.tween_property(control, ^"scale", Vector2.ONE * (1.0 + amount), FAST * 0.6).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, ^"scale", Vector2.ONE, FAST).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


## Gives a button soft hover and press feedback (scale). Colours still come
## from its styles, so the state shows without motion too.
static func attach_button(button: BaseButton) -> void:
	if button.has_meta(&"ui_motion"):
		return
	button.set_meta(&"ui_motion", true)
	button.set_meta(&"ui_motion_born", Time.get_ticks_msec())
	button.mouse_entered.connect(_button_to.bind(button, HOVER_SCALE))
	button.mouse_exited.connect(func() -> void:
		# (polish-02 #15: the mouse moving onto the card's own "i" button is still on the card: shrinking would slide
		# the "i" out from under it, the card would grow again, and so on: the blink)
		var vp: Viewport = button.get_viewport() if button.is_inside_tree() else null
		if not should_unhover(button, vp.gui_get_hovered_control() if vp != null else null):
			return
		_button_to(button, Vector2.ONE))
	button.button_down.connect(_button_to.bind(button, PRESS_SCALE))
	button.button_up.connect(func() -> void:
		_button_to(button, HOVER_SCALE if button.is_hovered() else Vector2.ONE, true))


## Whether a button left by the mouse should lose its hover look: not while the mouse is on one of its own children.
static func should_unhover(button: Control, hovered: Control) -> bool:
	return hovered == null or not button.is_ancestor_of(hovered)


static func _button_to(button: BaseButton, target: Vector2, bounce: bool = false) -> void:
	if not button.is_inside_tree():
		return
	if is_reduced() or button.disabled:
		button.scale = Vector2.ONE
		return
	button.pivot_offset = Vector2(button.size.x / 2.0, button.size.y)
	if Time.get_ticks_msec() - int(button.get_meta(&"ui_motion_born", 0)) < 250:
		button.scale = target  # (a button just rebuilt under the mouse takes its hover size at once: no pop, no blink)
		return
	if button.has_meta(&"ui_motion_tween"):
		var previous: Tween = button.get_meta(&"ui_motion_tween") as Tween
		if previous != null and previous.is_valid():
			previous.kill()
	var tween := button.create_tween()
	if bounce:
		tween.tween_property(button, ^"scale", target, FAST * 2.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		tween.tween_property(button, ^"scale", target, FAST).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	button.set_meta(&"ui_motion_tween", tween)


static func _event_bus() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null(^"EventBus") if tree != null else null
