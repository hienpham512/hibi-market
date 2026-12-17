class_name PlaceMenu
extends Node
## A place's small menu (top right): each building's level (a preview: upgrades are gameplay, Milestone 2), the time
## of day, the Customer Book (at the market), and the way to the character tools (the cast test and the character
## viewer). H hides it.

const CAST_TEST: String = "res://src/features/lookdev/cast_test.tscn"
const CAST_VIEWER: String = "res://src/features/lookdev/cast_viewer.tscn"

var place: PlaceBase
var title_text: String = "Market"
var levels_text: String = "Store levels (preview)"
var show_book: bool = true
var layer: CanvasLayer
var _panel: PanelContainer
var _level_labels: Dictionary = {}
var _book: CustomerBook


func _ready() -> void:
	layer = CanvasLayer.new()
	layer.name = "MenuLayer"
	layer.layer = 25  # (the Customer Book opens over the game's HUD and the place switch)
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override(&"panel", UiStyle.window_frame())
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.offset_left = -236
	_panel.offset_right = -12
	_panel.offset_top = 12
	layer.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	_panel.add_child(box)
	box.add_child(UiStyle.title(tr(title_text), 14))
	var others: Array[BuildingSlot] = []
	if place.game == null:  # (the level preview only without a game: in the game, upgrades are paid in each panel)
		box.add_child(UiStyle.label(tr(levels_text), 9, UiStyle.MUTED))
	for slot: BuildingSlot in (place.layout.buildings if place.game == null else [] as Array[BuildingSlot]):
		if slot.in_menu:
			box.add_child(_store_row(slot))
		else:
			others.append(slot)
	if not others.is_empty():  # (the town's many businesses: one row for them all)
		box.add_child(_all_row(others))
	box.add_child(UiStyle.label(tr("Time of day"), 9, UiStyle.MUTED))
	var hours := HFlowContainer.new()
	box.add_child(hours)
	for i: int in MarketBase.HOURS.size():
		var b: Button = UiStyle.button(tr(["Morning", "Golden hour", "Night"][i]), 9)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: place.set_hour(MarketBase.HOURS[i]))
		hours.add_child(b)
	var live: Button = UiStyle.button(tr("Live time"), 9)
	live.focus_mode = Control.FOCUS_NONE
	live.pressed.connect(func() -> void:
		place.preview_hour = -1.0
		place.fast = false)
	hours.add_child(live)
	if show_book:
		var book: Button = UiStyle.button(tr("Customer Book"), 10)
		book.focus_mode = Control.FOCUS_NONE
		book.pressed.connect(open_book)
		box.add_child(book)
	var tools := HFlowContainer.new()
	box.add_child(tools)
	for pair: Array in [[tr("Characters"), CAST_VIEWER], [tr("Cast test"), CAST_TEST]]:
		var b: Button = UiStyle.button(pair[0], 9)
		b.focus_mode = Control.FOCUS_NONE
		var path: String = pair[1]
		b.pressed.connect(func() -> void: get_tree().change_scene_to_file(path))
		tools.add_child(b)
	box.add_child(UiStyle.label(tr("H hides this menu"), 8, UiStyle.MUTED))
	_panel.visible = place.game == null  # (in play this developer menu never shows: D1094)


func _store_row(slot: BuildingSlot) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	var name_label: Label = UiStyle.label(tr(slot.display_name), 10)
	name_label.custom_minimum_size = Vector2(108, 0)
	row.add_child(name_label)
	var down: Button = UiStyle.button("◀", 9)
	var up: Button = UiStyle.button("▶", 9)
	var level: Label = UiStyle.label("", 10, UiStyle.TITLE)
	level.custom_minimum_size = Vector2(44, 0)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_labels[slot.id] = level
	for b: Button in [down, up]:
		b.focus_mode = Control.FOCUS_NONE
	down.pressed.connect(func() -> void: _show_level(slot, slot.level - 1))
	up.pressed.connect(func() -> void: _show_level(slot, slot.level + 1))
	row.add_child(down)
	row.add_child(level)
	row.add_child(up)
	_update_level(slot)
	return row


func _all_row(slots: Array[BuildingSlot]) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	var name_label: Label = UiStyle.label(tr("All other stalls"), 10)
	name_label.custom_minimum_size = Vector2(108, 0)
	row.add_child(name_label)
	var down: Button = UiStyle.button("◀", 9)
	var up: Button = UiStyle.button("▶", 9)
	var level: Label = UiStyle.label("", 10, UiStyle.TITLE)
	level.custom_minimum_size = Vector2(44, 0)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for b: Button in [down, up]:
		b.focus_mode = Control.FOCUS_NONE
	var step := func(by: int) -> void:
		for slot: BuildingSlot in slots:
			place.set_building_level(slot.id, slot.level + by)
		level.text = "%d" % slots.size()
	down.pressed.connect(step.bind(-1))
	up.pressed.connect(step.bind(1))
	level.text = "%d" % slots.size()
	row.add_child(down)
	row.add_child(level)
	row.add_child(up)
	return row


func _show_level(slot: BuildingSlot, at_level: int) -> void:
	place.set_building_level(slot.id, at_level)
	_update_level(slot)


func _update_level(slot: BuildingSlot) -> void:
	(_level_labels[slot.id] as Label).text = tr("Lv %d") % slot.level


## The Customer Book mock-up over the market (a demo of who has been met).
func open_book() -> void:
	if _book != null and is_instance_valid(_book):
		return
	var market := place as MarketBase
	var profiles: Array[CustomerProfile] = market.visitors.profiles if market != null and market.visitors != null \
		else RarityTest.load_profiles()
	var state: CustomerBookState
	if place.game != null:  # (the player's own book: who they have met)
		state = CustomerBookState.new()
		for id: Variant in place.game.met:
			state.meet(StringName(id), int(place.game.met[id]))
	else:
		state = CustomerBookState.demo(profiles)
	var market_place := place as MarketBase
	var hud: GameHud = market_place.play.hud if market_place != null and market_place.play != null else null
	if hud != null:
		hud.close_popups()
	_book = CustomerBook.create(state)
	_book.profiles = profiles
	_book.debug_tools = place.game == null  # (the player's own book has no developer buttons)
	layer.add_child(_book)
	if hud != null:
		var ref: WeakRef = weakref(_book)
		hud.closers.append(func() -> void:
			var book := ref.get_ref() as Node
			if book != null:
				book.queue_free())


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	# (D1094, the owner: "this mustn't show to the player: the day always starts at 7 AM": in play it never opens; H
	# works only in the look-dev scenes, without a game)
	if place != null and place.game != null:
		return
	if key != null and key.pressed and not key.echo and key.keycode == KEY_H:
		_panel.visible = not _panel.visible
