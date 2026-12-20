class_name VoyageCard
extends CanvasLayer
## Polish-05 §5 (D1258): the voyage between the port and Hoshimi-jima, a view only (Voyages rules decide). The ship
## crosses a painted sea band for the voyage's time; its event shows on the way: dolphins, a floating crate (click it),
## fog, or pirates: hooks thrown onto the rail, each clicked to cut it before the time runs out, or a toll paid. The
## first voyage plays whole; after that "Skip" arrives at once. `play` sends the requests; `arrived` fires after
## voyage_end is accepted (rule 7).

signal arrived(result: Dictionary)

const PIRATE_SECONDS: float = 8.0

var play: GamePlay
var voyage: Dictionary = {}
var can_skip: bool = false
var _t: float = 0.0
var _secs: float = 45.0
var _ship: TextureRect
var _sea: ColorRect
var _status: Label
var _hooks: Array[Button] = []
var _hook_box: HBoxContainer
var _pirate_t: float = -1.0
var _cut: int = 0
var _ending: bool = false


func _ready() -> void:
	ModalGate.join(self)
	layer = 45
	_secs = maxf(3.0, float(int(voyage.get("ends", 0)) - play.game.now()))
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.08, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(24, 14, 24, 20))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(560, 0)
	add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	card.add_child(col)
	var to_island: bool = bool(voyage.get("to_island", true))
	col.add_child(UiStyle.title(tr("Sailing to Hoshimi-jima") if to_island else tr("Sailing back to the mainland"), 17))
	_sea = ColorRect.new()
	_sea.color = Color(0.16, 0.32, 0.46)
	_sea.custom_minimum_size = Vector2(520, 90)
	_sea.clip_contents = true
	col.add_child(_sea)
	_ship = TextureRect.new()
	_ship.texture = Icons.best("ship")
	_ship.custom_minimum_size = Vector2(48, 48)
	_ship.size = Vector2(48, 48)
	_ship.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ship.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sea.add_child(_ship)
	_status = UiStyle.label("", 12, Color(UiPanel.TEXT, 0.85))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(_status)
	_hook_box = HBoxContainer.new()
	_hook_box.add_theme_constant_override(&"separation", 8)
	col.add_child(_hook_box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(row)
	if can_skip:
		var skip: Button = UiStyle.button(tr("Skip"), 12)
		skip.pressed.connect(func() -> void: _end(true))
		row.add_child(skip)
	_show_event()


func _show_event() -> void:
	match String(voyage.get("event", "calm")):
		"dolphins":
			_status.text = tr("Dolphins race the ship! The passengers are delighted: more tips.")
		"fog":
			_status.text = tr("Fog rolls in: the crossing is slower. The ship's lanterns light the way.")
		"crate":
			_status.text = tr("A crate floats by. Click it to pull it aboard!")
			var b: Button = UiStyle.button(tr("Pull the crate aboard"), 12)
			UiStyle.kind(b, &"primary")
			b.pressed.connect(func() -> void:
				b.disabled = true
				var r: BackendResult = await play.ask(&"voyage_crate", {})
				if r.accepted:
					play.hud.toast(tr("Planks and rope from the sea!")))
			_hook_box.add_child(b)
		"pirates":
			_status.text = tr("Pirates! The cat-eared Kaizoku-neko throw their hooks. Cut every hook before they pull alongside, or pay a toll.")
			_pirate_t = PIRATE_SECONDS
			for i: int in int(voyage.get("hooks", 5)):
				var h: Button = UiStyle.button(tr("Cut"), 12)
				h.icon = Icons.best("rope")
				h.add_theme_constant_override(&"icon_max_width", 32)
				h.custom_minimum_size = Vector2(96, 48)
				h.pressed.connect(func() -> void:
					h.disabled = true
					h.text = tr("Cut!")
					_cut += 1
					if _cut >= _hooks.size():
						_pirates_done(false))
				_hooks.append(h)
				_hook_box.add_child(h)
			var toll: Button = UiStyle.button(tr("Pay a toll"), 12)
			toll.pressed.connect(func() -> void: _pirates_done(true))
			_hook_box.add_child(toll)
		_:
			_status.text = tr("A calm sea. The island's hills rise ahead.")


func _pirates_done(toll: bool) -> void:
	if _pirate_t < 0.0:
		return
	_pirate_t = -1.0
	for c: Node in _hook_box.get_children():
		(c as Button).disabled = true
	var r: BackendResult = await play.ask(&"voyage_pirates", {"cut": _cut, "toll": toll})
	if not r.accepted:
		return
	if bool(r.data.get("won", false)):
		_status.text = tr("The pirates sail off sulking. They dropped a chest!") + "  " + Money.t("+%d銭") % int(r.data.chest)
		play._sound(&"fanfare")
	elif r.data.has("toll"):
		_status.text = tr("The pirates took their toll and left.") + "  " + Money.t("−%d銭") % int(r.data.toll)
	else:
		_status.text = tr("The pirates took a little of the trip's takings. Everyone aboard is safe.") + "  " + Money.t("−%d銭") % int(r.data.lost)


func _process(delta: float) -> void:
	_t += delta
	if _sea != null and _ship != null:
		_ship.size = Vector2(48, 48)
		_ship.position = Vector2(lerpf(4.0, _sea.size.x - 52.0, clampf(_t / _secs, 0.0, 1.0)), 21.0 + 4.0 * sin(_t * 2.0))
	if _pirate_t >= 0.0:
		_pirate_t -= delta
		if _pirate_t < 0.0:
			_pirate_t = 0.0
			_pirates_done(false)
	if _t >= _secs and not _ending:
		_end(false)


func _end(skip: bool) -> void:
	if _ending:
		return
	_ending = true
	if String(voyage.get("event", "")) == "pirates" and _pirate_t >= 0.0:
		await _pirates_done(false)
	var r: BackendResult = await play.ask(&"voyage_end", {"skip": skip})
	if not r.accepted:
		_ending = false
		_t = _secs - 1.0
		return
	arrived.emit(r.data)
	queue_free()
