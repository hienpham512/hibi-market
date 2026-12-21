class_name EndingCard
extends CanvasLayer
## D1309 (the owner: "the end game modal, reward"): the story's end (a view only). A glowing lantern, a few closing
## words, the journey in numbers, and the ending's reward with its Claim; once claimed, "Keep playing" (free play:
## the challenges, the milestones, the festival). Its ✕ or Esc closes it any time; unclaimed, the reward waits on the
## Chapters card.

signal closed
signal claim_pressed

var journey: Dictionary = {}
var coins: int = 0
var kokoro: int = 0
var xp: int = 0
var claimed: bool = false

var _claim_b: Button
var _reward_row: HBoxContainer


func _ready() -> void:
	ModalGate.join(self)
	layer = 41
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.04, 0.08, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(36, 18, 36, 22))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(card)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 8)
	card.add_child(col)
	col.add_child(Icons.close_row(_close))
	var lamp := TextureRect.new()
	lamp.texture = Icons.best("lantern")
	lamp.custom_minimum_size = Vector2(84, 84)
	lamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lamp.material = Icons.glow_material(&"active")
	col.add_child(lamp)
	if not UiMotion.is_reduced():  # (it breathes, as a lantern's light)
		var tw := lamp.create_tween().set_loops()
		tw.tween_property(lamp, ^"modulate", Color(1.15, 1.05, 0.85), 1.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(lamp, ^"modulate", Color(1, 1, 1), 1.4).set_trans(Tween.TRANS_SINE)
	var title: Label = UiStyle.title(tr("The lantern shines again"), 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var words: Label = UiStyle.label(tr("Grandmother's lantern burns over the sea once more. The market, the farm and the island are yours: humans by day, spirits by night, and every season still to come."), 12)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.custom_minimum_size = Vector2(440, 0)
	col.add_child(words)
	col.add_child(HSeparator.new())
	var head: Label = UiStyle.title(tr("Your journey"), 14)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 18)
	grid.add_theme_constant_override(&"v_separation", 6)
	var centre := CenterContainer.new()
	centre.add_child(grid)
	col.add_child(centre)
	for row: Array in [["daynight", tr("Days"), "days"], ["star", tr("Town level"), "level"], ["person", tr("Customers met"), "met"],
			["shop", tr("Goods sold"), "sold"], ["orders", tr("Orders"), "orders"], ["seed_bag", tr("Harvests"), "harvest"],
			["ayu", tr("Fish"), "fish"], ["heart", tr("Talks"), "talks"], ["net", tr("Thieves caught"), "thieves"]]:
		grid.add_child(_stat(String(row[0]), String(row[1]), int(journey.get(String(row[2]), 0))))
	col.add_child(HSeparator.new())
	_reward_row = HBoxContainer.new()
	_reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_reward_row.add_theme_constant_override(&"separation", 16)
	col.add_child(_reward_row)
	_fill_reward()
	_claim_b = UiStyle.button(tr("Keep playing") if claimed else tr("Claim"), 14)
	_claim_b.custom_minimum_size = Vector2(220, 40)
	_claim_b.pressed.connect(func() -> void:
		if claimed:
			_close()
		else:
			_claim_b.disabled = true  # (one claim at a time: the rules answer first)
			claim_pressed.emit())
	var bc := CenterContainer.new()
	bc.add_child(_claim_b)
	col.add_child(bc)
	var after: Label = UiStyle.label(tr("Free play goes on: the day's challenges, the milestones and the Lantern Festival on full moon nights."), 10)
	after.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	after.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	after.custom_minimum_size = Vector2(440, 0)
	col.add_child(after)


## The rules said yes: the reward is given (its look changes now, rule 7), and the button becomes Keep playing.
func show_claimed() -> void:
	claimed = true
	if is_instance_valid(_claim_b):
		_claim_b.disabled = false
		_claim_b.text = tr("Keep playing")
	_fill_reward()
	if not UiMotion.is_reduced() and is_instance_valid(_reward_row):
		_reward_row.pivot_offset = _reward_row.size * 0.5
		var tw := _reward_row.create_tween()
		tw.tween_property(_reward_row, ^"scale", Vector2(1.15, 1.15), 0.15)
		tw.tween_property(_reward_row, ^"scale", Vector2.ONE, 0.2)


## Refused (already claimed elsewhere, or not over): the button can be pressed again.
func show_refused() -> void:
	if is_instance_valid(_claim_b):
		_claim_b.disabled = false


func _fill_reward() -> void:
	for c: Node in _reward_row.get_children():
		c.queue_free()
	var lead: Label = UiStyle.label(tr("Received:") if claimed else tr("Reward:"), 12)
	_reward_row.add_child(lead)
	for r: Array in [["coin", Money.t("%d銭") % coins], ["kokorozuke", Money.t("%d心付") % kokoro], ["star", tr("%d XP") % xp]]:
		var box := HBoxContainer.new()
		box.add_theme_constant_override(&"separation", 4)
		var pic := TextureRect.new()
		pic.texture = Icons.best(String(r[0]))
		pic.custom_minimum_size = Vector2(26, 26)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(pic)
		var n: Label = UiStyle.title(String(r[1]), 14)
		n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		box.add_child(n)
		_reward_row.add_child(box)


func _stat(icon: String, name_text: String, value: int) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon)
	pic.custom_minimum_size = Vector2(20, 20)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(pic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 0)
	var n: Label = UiStyle.title(str(value), 15)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(n)
	v.add_child(UiStyle.label(name_text, 9))
	box.add_child(v)
	return box


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	closed.emit()
	queue_free()
