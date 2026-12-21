class_name DayRecordScroll
extends CanvasLayer
## The market report (市の報告, game-flow v4 section 6, D102) as a scroll that unrolls when a market session ends: money
## in and out since the last report, the market day's profit against the last one; the highlight (a front view of the
## busiest place at its busiest moment) beside each place's sales and when it sold out; customers served by tier,
## walk-aways, requests, hearts, the best seller and best place, Book pages, atmosphere stars; the next market
## (weather, moon, a fair, the special, the ship, a new face); every seventh market day the week's chart. One click
## closes it (or, with the setting on, it closes by itself). A view only: it shows what it is given.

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

var _x: Button  # (D1295: its ✕, for the Esc countdown)
var record: Dictionary = {}
var yesterday: Dictionary = {}
var week: Array[int] = []           # the week's profits when this day ends a week
var day_number: int = 1
var tomorrow: String = ""
## The next market: [[icon id, words]].
var next_market: Array = []
## The market's places: id -> name.
var place_names: Dictionary = {}
## The highlight's picture and its words (none: left out).
var highlight: Texture2D
var highlight_caption: String = ""
var item_name: Callable = func(id: String) -> String: return id
var _paper: Control
var _closing: bool = false


static func auto_close() -> bool:
	return bool(DeviceSettings.get_value(settings_path, SECTION, KEY, false))


static func set_auto_close(on: bool) -> void:
	DeviceSettings.set_value(settings_path, SECTION, KEY, on)


func _ready() -> void:
	set_meta(&"fits_itself", true)  # (D1198: it scales itself to the screen: ModalFit leaves it be)
	ModalGate.join(self)  # (polish-01 item 34: while open, the world gets no input)
	layer = 41
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.08, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click outside": the shade only
	# blocks the world)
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
	var room: Vector2 = get_viewport().get_visible_rect().size - Vector2(40, 70)
	var fit: float = minf(1.0, minf(room.x / full.x, room.y / (full.y + 28.0)))
	if fit < 1.0:  # (a long report on a small screen: the whole scroll a little smaller)
		holder.pivot_offset = Vector2(full.x, full.y + 28.0) / 2.0
		holder.scale = Vector2(fit, fit)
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
	col.add_theme_constant_override(&"separation", 7)
	col.custom_minimum_size = Vector2(1080, 0)
	var head: Label = UiStyle.title(tr("Market day %d report") % day_number + ("  ·  市の報告" if GameLanguage.current() == "ja" else ""), 18)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var since: Label = UiStyle.label(tr("The whole day, midnight to midnight: money in and out"), 9, UiStyle.MUTED)
	since.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	since.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(since)
	# the money (and the profit) beside the highlight
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 26)
	col.add_child(top)
	var left := VBoxContainer.new()
	left.add_theme_constant_override(&"separation", 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(left)
	var money := HBoxContainer.new()
	money.add_theme_constant_override(&"separation", 26)
	left.add_child(money)
	money.add_child(_ledger(tr("Income"), record.get("income", {}), DayRecord.INCOME, DayRecord.INCOME_NAMES, UP, int(record.get("fox_in", 0))))
	money.add_child(_ledger(tr("Spending"), record.get("spending", {}), DayRecord.SPENDING, DayRecord.SPENDING_NAMES, DOWN, int(record.get("fox_out", 0))))
	var profit: int = DayRecord.profit(record)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override(&"separation", 14)
	left.add_child(line)
	line.add_child(UiStyle.label(tr("Profit of the day"), 12, UiPanel.TEXT))
	var profit_text: String = "%+d" % profit + Money.t("銭")
	var p: Label = UiStyle.title(profit_text, 22, UP if profit >= 0 else DOWN)
	p.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.add_child(p)
	if not yesterday.is_empty():
		var diff: int = profit - DayRecord.profit(yesterday)
		var d: Label = UiStyle.label(tr("%+d against the day before") % diff, 10, UP if diff >= 0 else DOWN)
		d.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.add_child(d)
	if highlight != null:
		top.add_child(_highlight())
	col.add_child(HSeparator.new())
	# each place beside the day's numbers
	var mid := HBoxContainer.new()
	mid.add_theme_constant_override(&"separation", 30)
	col.add_child(mid)
	var places_col: Control = _places()
	places_col.custom_minimum_size = Vector2(380, 0)
	mid.add_child(places_col)
	mid.add_child(_stats())
	# the next market beside the last seven
	if not next_market.is_empty() or not week.is_empty():
		col.add_child(HSeparator.new())
		var bottom := HBoxContainer.new()
		bottom.add_theme_constant_override(&"separation", 30)
		col.add_child(bottom)
		if not next_market.is_empty():
			var nm: Control = _next()
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bottom.add_child(nm)
		if not week.is_empty():
			var wk: Control = _week()
			wk.custom_minimum_size = Vector2(420, 0)
			bottom.add_child(wk)
	elif not tomorrow.is_empty():
		var t: Label = UiStyle.label(tr("Tomorrow") + ": " + tomorrow, 10, GOLD)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(t)
	var x: HBoxContainer = Icons.close_row(_close)  # (11 Dec: every pop-up has its ✕)
	col.add_child(x)
	col.move_child(x, 0)
	_x = x.get_node("Close") as Button
	CloseCountdown.lock(_x, 3.0)  # (D1295: ✕ any time, Esc after 3 s)
	return col


## The busiest place at its busiest moment, seen from the front (a picture taken then), and the words under it.
func _highlight() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	var frame := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0.3)
	box.border_color = GOLD
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	frame.add_theme_stylebox_override(&"panel", box)
	col.add_child(frame)
	var pic := TextureRect.new()
	pic.texture = highlight
	pic.custom_minimum_size = Vector2(288, 162)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(pic)
	var words: Label = UiStyle.label(highlight_caption, 9, GOLD)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(288, 0)
	col.add_child(words)
	return col


## Each place's market day: what it sold, for how much, when it sold out; the best place marked.
func _places() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiStyle.title(tr("By place"), 13, GOLD))
	var places: Dictionary = DayRecord.by_place(record)
	var best: String = DayRecord.best_place(record)
	var out_at: Dictionary = record.get("sold_out_at", {})
	var walked: Dictionary = record.get("walked_at", {})
	if places.is_empty():
		col.add_child(UiStyle.label(tr("Nothing sold this time"), 10, UiStyle.MUTED))
		return col
	var ids: Array = places.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(places[a].coins) > int(places[b].coins))
	for id: Variant in ids:
		var d: Dictionary = places[id]
		var name_text: String = String(place_names.get(String(id), String(id)))
		var right: String = tr("%d sold") % int(d.sold) + Money.t("  ·  %d銭") % int(d.coins)
		if int(d.fox) > 0:
			right += Money.t("  ·  %d心付") % int(d.fox)
		col.add_child(_row(("★ " if String(id) == best else "") + name_text, right, GOLD if String(id) == best else UiPanel.TEXT))
		var notes: Array[String] = []
		if out_at.has(id):
			notes.append(tr("sold out at %s") % GameClock.clock_text((float(out_at[id]) / 60.0) * 60.0, GameLanguage.current()))
		if int(walked.get(id, 0)) > 0:
			notes.append(tr("%d walked away") % int(walked[id]))
		if not notes.is_empty():
			var note_text: String = "    " + "  ·  ".join(notes)
			var n: Label = UiStyle.label(note_text, 9, UiStyle.MUTED)
			n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			col.add_child(n)
	return col


## The next market: a row of pictures with words.
func _next() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	col.add_child(UiStyle.title(tr("Tomorrow"), 13, GOLD))
	var grid := GridContainer.new()
	grid.columns = 1 if not week.is_empty() else 2
	grid.add_theme_constant_override(&"h_separation", 28)
	grid.add_theme_constant_override(&"v_separation", 4)
	col.add_child(grid)
	for e: Array in next_market:
		grid.add_child(_stat(String(e[0]), String(e[1])))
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
		col.add_child(_row(tr(String(names.get(kind, kind))), Money.t("%d銭") % int(amounts[kind]), UiPanel.TEXT))
	if not any:
		col.add_child(UiStyle.label(tr("Nothing today"), 10, UiStyle.MUTED))
	col.add_child(_row(tr("Total"), Money.t("%d銭") % DayRecord.total(amounts), colour))
	if fox > 0:
		col.add_child(_row(tr("Kokorozuke"), Money.t("%d心付") % fox, colour))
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


## Customers served by tier, walk-aways, special requests, hearts, the best seller and place, new Book pages,
## harvests, atmosphere stars.
func _stats() -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 28)
	grid.add_theme_constant_override(&"v_separation", 6)
	var tiers := HBoxContainer.new()
	tiers.add_theme_constant_override(&"separation", 8)
	tiers.add_child(UiStyle.label(tr("Customers served"), 10, UiStyle.MUTED))
	var served: Dictionary = DayRecord.served_by_tier(record)
	for t: int in 6:
		var n: int = int(served.get(t, 0))
		if n > 0:
			var pic := Icons.line(TIER_ICONS[t], 20.0, TIER_STATES[t])
			tiers.add_child(pic)
			var c: Label = UiStyle.label(str(n), 10, UiPanel.TEXT)
			c.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			tiers.add_child(c)
	if served.is_empty():
		var none: Label = UiStyle.label(str(0), 10, UiPanel.TEXT)
		none.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tiers.add_child(none)
	grid.add_child(tiers)
	grid.add_child(_stat("person", tr("Walked away from a line: %d") % int(record.get("walked_away", 0))))
	grid.add_child(_stat("orders", tr("Special requests: %d delivered, %d ran out") % [int(record.get("delivered", 0)), int(record.get("expired", 0))]))
	grid.add_child(_stat("heart", tr("Hearts: +%d / −%d") % [int(record.get("hearts_won", 0)), int(record.get("hearts_lost", 0))]))
	var best: String = DayRecord.best_seller(record)
	if best.is_empty():
		grid.add_child(_stat("coin", tr("Best seller: none yet")))
	else:
		grid.add_child(_stat(best, tr("Best seller: %s (%d)") % [String(item_name.call(best)), int(record.sold[best])]))
	var place: String = DayRecord.best_place(record)
	grid.add_child(_stat("shop", tr("Best place: %s") % String(place_names.get(place, place)) if not place.is_empty() else tr("Best place: none yet")))
	grid.add_child(_stat("book", tr("New Customer Book pages: %d") % int(record.get("book_new", 0))))
	grid.add_child(_stat("sickle", tr("Harvested: %d") % int(record.get("harvests", 0))))
	var stars: int = clampi(int(record.get("atmosphere", 0)) / 20, 0, 5)
	grid.add_child(_stat("lantern", tr("Atmosphere") + "  " + "★".repeat(stars) + "☆".repeat(5 - stars)))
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
	var t: Label = UiStyle.title(tr("The last seven markets") + Money.t("  %+d銭") % total, 13, GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var chart := _Bars.new()
	chart.values = week
	chart.custom_minimum_size = Vector2(0, 70)
	col.add_child(chart)
	return col


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:  # (D1011: Esc only, not any key)
		get_viewport().set_input_as_handled()
		if _x == null or CloseCountdown.open(_x):  # (D1295)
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
