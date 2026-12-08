class_name DayRecordScroll
extends CanvasLayer
## The day's record (日報, game-flow.md v3 section 5) as a scroll that unrolls: money in and out by kind, the day's
## profit against yesterday, customers by tier, orders delivered and run out, hearts, the best seller, new Customer
## Book pages, harvests, atmosphere, and a word about tomorrow; every seventh day the week with a small chart. One
## click closes it (or, with the setting on, it closes by itself). A view only: it shows what it is given.

signal closed

const AUTO_SECONDS: float = 10.0
const SECTION: String = "display"
const KEY: String = "auto_close_record"
const TIER_STATES: Array[StringName] = [&"common", &"uncommon", &"rare", &"epic", &"mythic", &"legendary"]
const TIER_ICONS: Array[String] = ["tier_common", "tier_uncommon", "tier_rare", "tier_epic", "tier_mythic", "tier_legendary"]
const GOLD: Color = Color("ffd27a")
const UP: Color = Color("8fd694")
const DOWN: Color = Color("ff8a6a")

static var settings_path: String = DeviceSettings.DEFAULT_PATH

var record: Dictionary = {}
var yesterday: Dictionary = {}
var week: Array[int] = []           # the week's profits when this day ends a week
var day_number: int = 1
var tomorrow: String = ""
var item_name: Callable = func(id: String) -> String: return id
var _paper: Control
var _closing: bool = false


static func auto_close() -> bool:
	return bool(DeviceSettings.get_value(settings_path, SECTION, KEY, false))


static func set_auto_close(on: bool) -> void:
	DeviceSettings.set_value(settings_path, SECTION, KEY, on)


func _ready() -> void:
	layer = 41
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.08, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_close())
	add_child(shade)
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override(&"separation", 0)
	holder.anchor_left = 0.5
	holder.anchor_right = 0.5
	holder.anchor_top = 0.5
	holder.anchor_bottom = 0.5
	holder.grow_horizontal = Control.GROW_DIRECTION_BOTH
	holder.grow_vertical = Control.GROW_DIRECTION_BOTH
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	holder.add_child(_rod())
	_paper = Control.new()
	_paper.clip_contents = true
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_paper)
	var sheet: UiPanel = UiPanel.make(&"sheet", Vector4(34, 18, 34, 18))
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_child(sheet)
	sheet.add_child(_contents())
	holder.add_child(_rod())
	await get_tree().process_frame
	var full: Vector2 = sheet.get_combined_minimum_size()
	sheet.size = full
	_paper.custom_minimum_size = Vector2(full.x, 0.0)
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_paper, ^"custom_minimum_size:y", full.y, 0.0 if UiMotion.is_reduced() else 0.7)
	if auto_close():
		get_tree().create_timer(AUTO_SECONDS).timeout.connect(_close)


## A scroll's wooden rod with a warm glow (top and bottom).
func _rod() -> Control:
	var rod := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("3a2418")
	box.border_color = Color(1.0, 0.78, 0.4, 0.75)
	box.set_border_width_all(1)
	box.set_corner_radius_all(7)
	box.shadow_color = Color(1.0, 0.7, 0.3, 0.35)
	box.shadow_size = 8
	box.expand_margin_left = 14
	box.expand_margin_right = 14
	rod.add_theme_stylebox_override(&"panel", box)
	rod.custom_minimum_size = Vector2(0, 14)
	rod.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rod


func _contents() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	col.custom_minimum_size = Vector2(640, 0)
	var head: Label = UiStyle.title(tr("Day %d record") % day_number + "  ·  日報", 18)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	# income and spending side by side
	var money := HBoxContainer.new()
	money.add_theme_constant_override(&"separation", 28)
	col.add_child(money)
	money.add_child(_ledger(tr("Income"), record.get("income", {}), DayRecord.INCOME, DayRecord.INCOME_NAMES, UP, int(record.get("fox_in", 0))))
	money.add_child(_ledger(tr("Spending"), record.get("spending", {}), DayRecord.SPENDING, DayRecord.SPENDING_NAMES, DOWN, int(record.get("fox_out", 0))))
	# the profit, against yesterday
	var profit: int = DayRecord.profit(record)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override(&"separation", 14)
	col.add_child(line)
	line.add_child(UiStyle.label(tr("Profit of the day"), 12, UiPanel.TEXT))
	var profit_text: String = "%+d" % profit + "銭"
	var p: Label = UiStyle.title(profit_text, 22, UP if profit >= 0 else DOWN)
	p.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.add_child(p)
	if not yesterday.is_empty():
		var diff: int = profit - DayRecord.profit(yesterday)
		var d: Label = UiStyle.label(tr("%+d against yesterday") % diff, 10, UP if diff >= 0 else DOWN)
		line.add_child(d)
	col.add_child(HSeparator.new())
	col.add_child(_stats())
	if not week.is_empty():
		col.add_child(HSeparator.new())
		col.add_child(_week())
	if not tomorrow.is_empty():
		var t: Label = UiStyle.label(tr("Tomorrow") + ": " + tomorrow, 10, GOLD)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(t)
	var tap: Label = UiStyle.label(tr("Click to close"), 9, UiStyle.MUTED)
	tap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tap)
	return col


## One side of the ledger: each kind with its amount (kinds with nothing are left out), a total; kitsunebi under it.
func _ledger(title: String, amounts: Dictionary, order: Array[String], names: Dictionary, colour: Color, fox: int) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 3)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiStyle.title(title, 13, GOLD))
	var any: bool = false
	for kind: String in order:
		if int(amounts.get(kind, 0)) == 0:
			continue
		any = true
		col.add_child(_row(tr(String(names.get(kind, kind))), "%d銭" % int(amounts[kind]), UiPanel.TEXT))
	if not any:
		col.add_child(UiStyle.label(tr("Nothing today"), 10, UiStyle.MUTED))
	col.add_child(_row(tr("Total"), "%d銭" % DayRecord.total(amounts), colour))
	if fox > 0:
		col.add_child(_row(tr("Kitsunebi"), "%d狐火" % fox, colour))
	return col


func _row(left: String, right: String, colour: Color) -> Control:
	var row := HBoxContainer.new()
	var l: Label = UiStyle.label(left, 10, UiPanel.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var r: Label = UiStyle.label(right, 10, colour)
	r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(r)
	return row


## Customers by tier, orders, hearts, the best seller, new Book pages, harvests, atmosphere.
func _stats() -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 28)
	grid.add_theme_constant_override(&"v_separation", 6)
	var tiers := HBoxContainer.new()
	tiers.add_theme_constant_override(&"separation", 8)
	tiers.add_child(UiStyle.label(tr("Customers"), 10, UiStyle.MUTED))
	var served: Dictionary = record.get("served", {})
	for t: int in 6:
		var n: int = int(served.get(str(t), 0))
		if n > 0:
			var pic := Icons.line(TIER_ICONS[t], 20.0, TIER_STATES[t])
			tiers.add_child(pic)
			var c: Label = UiStyle.label(str(n), 10, UiPanel.TEXT)
			c.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			tiers.add_child(c)
	if served.is_empty():
		tiers.add_child(UiStyle.label(str(0), 10, UiPanel.TEXT))
	grid.add_child(tiers)
	grid.add_child(_stat("clock", tr("The market was open %d min") % int(record.get("open_minutes", 0))))
	grid.add_child(_stat("orders", tr("Orders: %d delivered, %d ran out") % [int(record.get("delivered", 0)), int(record.get("expired", 0))]))
	grid.add_child(_stat("heart", tr("Hearts: +%d / −%d") % [int(record.get("hearts_won", 0)), int(record.get("hearts_lost", 0))]))
	var best: String = DayRecord.best_seller(record)
	if best.is_empty():
		grid.add_child(_stat("coin", tr("Best seller: none yet")))
	else:
		grid.add_child(_stat(best, tr("Best seller: %s (%d)") % [String(item_name.call(best)), int(record.sold[best])]))
	grid.add_child(_stat("book", tr("New Customer Book pages: %d") % int(record.get("book_new", 0))))
	grid.add_child(_stat("sickle", tr("Harvested: %d") % int(record.get("harvests", 0))))
	grid.add_child(_stat("lantern", tr("Atmosphere: %d") % int(record.get("atmosphere", 0))))
	return grid


func _stat(icon_id: String, text: String) -> Control:
	var row: HBoxContainer = Icons.amount(icon_id, text, 20.0, UiPanel.TEXT)
	(row.get_child(row.get_child_count() - 1) as Label).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return row


## The week: seven bars of daily profit (gold up, coral down) and the week's total.
func _week() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	var total: int = 0
	for v: int in week:
		total += v
	var t: Label = UiStyle.title(tr("This week") + "  %+d銭" % total, 13, GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var chart := _Bars.new()
	chart.values = week
	chart.custom_minimum_size = Vector2(0, 70)
	col.add_child(chart)
	return col


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	queue_free()


class _Bars:
	extends Control
	var values: Array[int] = []

	func _draw() -> void:
		if values.is_empty():
			return
		var most: float = 1.0
		for v: int in values:
			most = maxf(most, absf(v))
		var w: float = size.x / 7.0
		var mid: float = size.y * 0.72
		draw_line(Vector2(0, mid), Vector2(size.x, mid), Color(1, 1, 1, 0.2), 1.0)
		for i: int in values.size():
			var h: float = (size.y * 0.7) * absf(values[i]) / most
			var x: float = i * w + w * 0.3
			var colour: Color = DayRecordScroll.GOLD if values[i] >= 0 else DayRecordScroll.DOWN
			if values[i] >= 0:
				draw_rect(Rect2(x, mid - h, w * 0.4, h), colour)
			else:
				draw_rect(Rect2(x, mid, w * 0.4, minf(h, size.y - mid)), colour)
			var font: Font = get_theme_default_font()
			var label: String = str(i + 1)
			var lw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			draw_string(font, Vector2(x + w * 0.2 - lw / 2.0, size.y - 2.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.55))
