class_name MilestoneCard
extends CanvasLayer
## D819 (the owner: "every time the player unlocks all the land, the waters, the whole mountain, every kind of shop,
## pen or factory: a card of congratulations, and an achievement"): over a celebration (OmedetoEffect, gold), the
## milestone's crest (AchievementBadge, gold, turning gently), "Congratulations!", what was done, the title it gives,
## its reward, and Claim (the reward now) or Later. Closes on the ✕ or Esc; one at a time (GamePlay._show_overlay).

signal closed

var picture: Texture2D
var page: String = ""
var name_text: String = ""
var title_text: String = ""
var reward_text: String = ""
var on_claim: Callable
var _t: float = 0.0


func _ready() -> void:
	ModalGate.join(self)
	layer = 45
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var fx := OmedetoEffect.new()
	fx.level = 2
	add_child(fx)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var panel: UiPanel = UiPanel.make(&"sheet", Vector4(28, 18, 28, 22))
	panel.custom_minimum_size = Vector2(440, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	panel.add_child(col)
	var top := HBoxContainer.new()
	var sub: Label = UiStyle.label(tr("A milestone!"), 10, Color(UiPanel.TEXT, 0.75))
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sub)
	var x: Button = UiStyle.close_button()
	x.pressed.connect(close)
	top.add_child(x)
	col.add_child(top)
	var badge := AchievementBadge.new()
	badge.picture = picture
	badge.tier = 2
	badge.progress = 1.0
	badge.done = true
	badge.titled = not title_text.is_empty()
	badge.page = page
	badge.custom_minimum_size = Vector2(150, 150)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(badge)
	var hi: Label = UiStyle.title(tr("Congratulations!"), 20)
	hi.add_theme_color_override(&"font_color", Color("ffd27a"))
	hi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hi)
	var what: Label = UiStyle.title(name_text, 14)
	what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	what.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(what)
	if not title_text.is_empty():
		var t: Label = UiStyle.label(tr("New title: %s") % title_text, 11, Color("ffd27a"))
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		col.add_child(t)
	if not reward_text.is_empty():
		var r: Label = UiStyle.label(reward_text, 12, UiPanel.TEXT)
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		col.add_child(r)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 12)
	var later: Button = UiStyle.button(tr("Later"), 12)
	later.pressed.connect(close)
	row.add_child(later)
	if on_claim.is_valid():
		var claim: Button = UiStyle.button(tr("Claim"), 13)
		UiStyle.kind(claim, &"primary")
		claim.pressed.connect(func() -> void:
			var c: Callable = on_claim  # (D895: the claim asked first, then the card goes)
			c.call()
			close())
		row.add_child(claim)
	col.add_child(row)
	panel.pivot_offset = Vector2(220, 260)
	panel.scale = Vector2.ONE * 0.4
	var pop := panel.create_tween()
	pop.tween_property(panel, "scale", Vector2.ONE * 1.05, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(panel, "scale", Vector2.ONE, 0.16)


func _process(delta: float) -> void:
	_t += delta


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE and _t > 0.6:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
