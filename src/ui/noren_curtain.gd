class_name NorenCurtain
extends CanvasLayer
## The place switch's transition (world.md 3.1): a noren curtain sweeps across the screen, the place changes behind
## it, and it sweeps on; about one second. With reduced motion, a plain fade.

signal covered
signal finished

const NOREN: String = "res://assets/textures/cards/noren_indigo.png"
const SWEEP_SECONDS: float = 0.45

var _cloth: TextureRect
var _fade: ColorRect
## D961: while true the curtain stays across (the place behind it still being built or shown), then sweeps on.
var hold: bool = false


func _ready() -> void:
	layer = 50
	_cloth = TextureRect.new()
	_cloth.texture = load(NOREN) as Texture2D
	_cloth.stretch_mode = TextureRect.STRETCH_SCALE
	_cloth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cloth.mouse_filter = Control.MOUSE_FILTER_STOP
	_cloth.visible = false
	add_child(_cloth)
	_fade = ColorRect.new()
	_fade.color = Color(0.13, 0.15, 0.22, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


## D961: until the place behind is ready (at most a few seconds: never stuck across the screen).
func _wait_hold() -> void:
	var waited: float = 0.0
	while hold and waited < 8.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	hold = false
	await get_tree().process_frame  # (one more frame drawn behind it: the new place's first, often the slowest)


## Covers the screen (emits covered), waits for `swap` to be done by the caller, then uncovers (emits finished).
func play() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	if UiMotion.is_reduced():
		var fade_t := create_tween()
		fade_t.tween_property(_fade, ^"color:a", 1.0, 0.25)
		await fade_t.finished
		covered.emit()
		await get_tree().process_frame
		await get_tree().process_frame
		await _wait_hold()
		var back := create_tween()
		back.tween_property(_fade, ^"color:a", 0.0, 0.3)
		await back.finished
		finished.emit()
		return
	_cloth.size = size * Vector2(1.08, 1.0)
	_cloth.position = Vector2(-_cloth.size.x, 0)
	_cloth.visible = true
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(_cloth, ^"position:x", -size.x * 0.04, SWEEP_SECONDS)
	await t.finished
	covered.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	await _wait_hold()
	var on := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	on.tween_property(_cloth, ^"position:x", size.x * 1.02, SWEEP_SECONDS)
	await on.finished
	_cloth.visible = false
	finished.emit()
