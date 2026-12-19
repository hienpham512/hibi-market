class_name PetCard
extends CanvasLayer
## D518 (the owner's pets, D513: "a pet card: feed them, pet them"; the card was a full window): a small card over the
## farm: the pet's picture, its name (click to rename), its hearts, fed or hungry, Feed · the crop and Pet, a tip on
## circling the mouse to pet. ✕, Esc or a click outside closes it. A view only: the callables ask the rules.

signal closed

var icon_id: String = ""
var name_text: String = ""
var kind_text: String = ""
var hearts: int = 0
var fed_text: String = ""
var fed: bool = false
var feed_text: String = ""
var can_feed: bool = false
var pet_text: String = ""
var can_pet: bool = false
var on_feed: Callable
var on_pet: Callable
var on_rename: Callable  # (new_name: String) -> void
## D1182 (the owner: "in the pet card, the player can release them"): a kept animal's Release; asks once, then lets it go.
var can_release: bool = false
var on_release: Callable


func _ready() -> void:
	ModalGate.join(self)
	layer = 44
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click outside": the shade only
	# blocks the world)
	add_child(shade)
	var card: UiPanel = UiPanel.make(&"sheet", Vector4(22, 14, 22, 18))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(420, 0)
	add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 12)
	col.add_child(top)
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon_id)
	pic.custom_minimum_size = Vector2(96, 96)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(pic)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override(&"separation", 4)
	top.add_child(words)
	var name_edit := LineEdit.new()  # (its name: click to change it, Enter to keep it)
	name_edit.text = name_text
	name_edit.max_length = 16
	name_edit.flat = true
	name_edit.tooltip_text = tr("Click to give it a name")
	name_edit.add_theme_font_size_override(&"font_size", UiStyle.text_size(17))
	name_edit.add_theme_color_override(&"font_color", UiPanel.TEXT)
	name_edit.text_submitted.connect(func(t: String) -> void:
		name_edit.release_focus()
		if on_rename.is_valid() and t.strip_edges() != name_text:
			on_rename.call(t))
	name_edit.focus_exited.connect(func() -> void:
		if on_rename.is_valid() and name_edit.text.strip_edges() != name_text:
			on_rename.call(name_edit.text))
	words.add_child(name_edit)
	if not kind_text.is_empty() and kind_text != name_text:
		var k: Label = UiStyle.label(kind_text, 9, Color(UiPanel.TEXT, 0.65))
		k.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		words.add_child(k)
	words.add_child(Icons.amount("heart", tr("%d hearts") % hearts, 20.0, Color("ff9db0")))
	words.add_child(Icons.amount("clock", fed_text, 20.0, UiPanel.TEXT if fed else Color("ffb070")))
	var x: Button = Icons.round_button("close", tr("Close (Esc)"), 28.0)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(close)
	top.add_child(x)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 10)
	col.add_child(row)
	var feed: Button = UiStyle.button(feed_text, 11)
	feed.disabled = not can_feed
	feed.tooltip_text = tr("It eats one crop from your storehouse.")
	feed.custom_minimum_size = Vector2(150, 38)
	feed.pressed.connect(func() -> void:
		if on_feed.is_valid():
			on_feed.call())
	row.add_child(feed)
	var pat: Button = UiStyle.night_button(pet_text, 11)
	pat.disabled = not can_pet
	pat.custom_minimum_size = Vector2(120, 38)
	pat.pressed.connect(func() -> void:
		if on_pet.is_valid():
			on_pet.call())
	row.add_child(pat)
	if can_release:
		var free_it: Button = UiStyle.button(tr("Release"), 11)
		free_it.tooltip_text = tr("Let it go back to the wild. Its hearts go with it.")
		free_it.custom_minimum_size = Vector2(110, 38)
		var asked: Array[bool] = [false]
		free_it.pressed.connect(func() -> void:
			if not asked[0]:  # (the first press asks: a release can't be undone)
				asked[0] = true
				free_it.text = tr("Sure? Release")
				return
			if on_release.is_valid():
				on_release.call()
			close())
		row.add_child(free_it)
	var tip: Label = UiStyle.label(tr("Tip: move the mouse in a circle over a pet to pet it. Fed lately, its first pat of the day brings a gift."), 9, Color(UiPanel.TEXT, 0.65))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(320, 0)
	col.add_child(tip)
	UiMotion.pop_in(card, 0.92)


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
