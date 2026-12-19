class_name NorenCurtain
extends CanvasLayer
## The place switch's transition (world.md 3.1): a noren curtain sweeps across the screen, the place changes behind
## it, and it sweeps on; about one second. With reduced motion, a plain fade.

signal covered
signal finished

## D1182 (the owner: "this loading picture looks stretched"): the square noren picture was stretched over the wide
## screen, its round crest an oval; now the cloth alone stretches (its folds run up and down) and the crest is its own
## picture, kept round, on the middle panel.
const NOREN: String = "res://assets/textures/cards/noren_indigo_cloth.png"
const CREST: String = "res://assets/textures/cards/noren_crest.png"
## The middle panel and the crest's place in the 512 px cloth picture (x from, x to; the crest's middle and size, y).
const MIDDLE_PANEL: Vector2 = Vector2(174.0, 338.0)
const CREST_Y: float = 245.5
const CREST_SIZE: float = 183.0
const SWEEP_SECONDS: float = 0.45

var _cloth: TextureRect
var _crest: TextureRect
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
	_crest = TextureRect.new()
	_crest.texture = load(CREST) as Texture2D
	_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloth.add_child(_crest)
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
	# (the crest: as tall as it was in the picture, at most the middle panel's width, round whatever the screen)
	var panel_w: float = _cloth.size.x * (MIDDLE_PANEL.y - MIDDLE_PANEL.x) / 512.0
	var side: float = minf(_cloth.size.y * CREST_SIZE / 512.0, panel_w * 0.9)
	var mid := Vector2(_cloth.size.x * (MIDDLE_PANEL.x + MIDDLE_PANEL.y) * 0.5 / 512.0, _cloth.size.y * CREST_Y / 512.0)
	_crest.size = Vector2(side, side)
	_crest.position = mid - _crest.size * 0.5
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
