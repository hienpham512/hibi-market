class_name CatalogWindow
extends CanvasLayer
## A catalogue window like build mode's (the owner, 8 Dec: "every list like the build mode, no long horizontal
## lists"): a title and a close button, the tabs down the left side (icon and name), the chosen tab's things as cards in
## a grid (full art, name, price or count) or as rows; refreshed twice a second while open. A view only: each tab's
## `fill` adds its cards and rows; the cards call what they are given.

signal closed

const CARD: Vector2 = Vector2(150, 160)  # (polish-02 #43: pictures about 1.5× bigger; four to a row)
const COLUMNS: int = 4
const REFRESH: float = 0.5

var title: String = ""
var face: Texture2D = null                 # a portrait beside the title (the shopkeeper)
var head_extra: Control = null             # (polish-04 #8: a small control in the title row, before the ✕)
## D426: the window this one was opened from (kept hidden underneath): a Back button, and closing goes back to it.
var back_to: CatalogWindow = null
## D426: when the player last clicked inside this window's sheet (msec): a window opened just after came from it.
var clicked_at: int = -100000
var _sheet: Control = null
var tabs: Array = []                       # [[icon id, name, fill: Callable(CatalogWindow), notice: Callable -> bool]]
## Polish-03 #31 (the owner: "a section shows a dot when it has something ready to deliver or claim"): each tab's dot.
var _tab_dots: Array = []
var tab: int = 0
## D1224 (the owner: "only the customers talked with: remove the sections, just the list"): no tab strip (one list).
var no_side: bool = false
var tab_width: float = 150.0               # (wider for long names: the goals window)
## D703 (the owner: "clicking the notice goes to the right place and opens the store at the exact section, the card the
## player has to buy blinking"): the card whose name starts with this blinks (a pulsing gold frame), scrolled into view.
var highlight: String = ""
var _highlight_shown: bool = false
var _grid: GridContainer
var _rows: VBoxContainer
## D425: where a refresh builds its new cards and rows, hidden, before comparing them with the ones on screen.
var _stage: Control
var _tab_buttons: Array[Button] = []
var _scroll: ScrollContainer
## D490 (the owner: "the filters should be on top and sticky when scrolling"): what a tab puts in header() stays over
## its list, never scrolling away.
var _head_box: VBoxContainer
var _head: VBoxContainer
var _head_row: HBoxContainer
var _side: Control
var _refresh: float = 0.0


func _ready() -> void:
	ModalGate.join(self)  # (polish-01 item 34: while open, the world gets no input)
	layer = 35
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	# (D494: the world quieter behind a window; D634: the top bar, the coins, left bright above it; D643, the owner:
	# "what is this line? I don't like it" (the dimming's hard edge under the bar): it fades in below the bar instead)
	var shade := TextureRect.new()
	var fade := Gradient.new()
	var dark := Color(0.03, 0.03, 0.08, 0.5)
	var clear_to: float = (TOP_BAR - 4.0) / 540.0
	fade.offsets = PackedFloat32Array([0.0, clear_to, clear_to + 0.09, 1.0])
	fade.colors = PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), dark, dark])
	var tex := GradientTexture2D.new()
	tex.gradient = fade
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 256
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click outside": the shade only
	# blocks the world)
	root.add_child(shade)
	var sheet: UiPanel = UiPanel.make(&"sheet", Vector4(20, 16, 20, 18))
	# D494 (the owner: "improve all the windows, clear and professional"): the sheet nearly solid, so the HUD and the
	# world never show through what the window says
	var sheet_box: StyleBoxFlat = UiPanel.style(&"sheet", Vector4(20, 16, 20, 18))
	sheet_box.bg_color.a = 0.95
	sheet.add_theme_stylebox_override(&"panel", sheet_box)
	sheet.anchor_left = 0.5
	sheet.anchor_right = 0.5
	sheet.anchor_top = 0.5
	sheet.anchor_bottom = 0.5
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	sheet.offset_top = 10
	sheet.offset_bottom = 10
	root.add_child(sheet)
	_sheet = sheet
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	sheet.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 10)
	col.add_child(head)
	_head_row = head
	if back_to != null:  # (D426, the owner 12 Dec: "a second window opened from the first has a Back button")
		var arrow: String = "‹  "
		var back: Button = UiStyle.button(arrow + tr("Back"), 11)
		back.focus_mode = Control.FOCUS_NONE
		back.pressed.connect(close)
		head.add_child(back)
	if face != null:
		var pic := TextureRect.new()
		pic.texture = face
		pic.custom_minimum_size = Vector2(40, 40)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		head.add_child(pic)
	var t: Label = UiStyle.title(title, 18)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(t)
	if head_extra != null:
		head.add_child(head_extra)
	var x: Button = Icons.round_button("close", tr("Close (Esc)"), 30.0)
	x.pressed.connect(close)
	head.add_child(x)
	var rule := ColorRect.new()  # (D494: a thin gold line under the title)
	rule.color = Color(UiPanel.GLOW, 0.28)
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(rule)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 14)
	col.add_child(body)
	var strip := PanelContainer.new()  # (D494: the tabs on a darker strip of their own)
	var strip_box := StyleBoxFlat.new()
	strip_box.bg_color = Color(0, 0, 0, 0.22)
	strip_box.set_corner_radius_all(12)
	strip_box.content_margin_left = 6
	strip_box.content_margin_right = 6
	strip_box.content_margin_top = 6
	strip_box.content_margin_bottom = 6
	strip.add_theme_stylebox_override(&"panel", strip_box)
	strip.size_flags_vertical = Control.SIZE_FILL
	body.add_child(strip)
	var side := VBoxContainer.new()
	side.add_theme_constant_override(&"separation", 3)
	# (D590: many tabs scroll inside their strip, never making the window taller)
	var side_scroll := ScrollContainer.new()
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_scroll.add_child(side)
	strip.add_child(side_scroll)
	_side = strip
	_side_list = side
	strip.visible = not no_side
	for i: int in tabs.size():
		var b := Button.new()
		b.flat = false  # (D494: its own lit background when chosen: a flat button draws none)
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = String(tabs[i][1])
		# (D494, the icon rule: the interface's line icons, tinted cream and gold; a picture only when there is no line icon)
		var line_tex: Texture2D = Icons.line_texture(String(tabs[i][0]))
		b.icon = line_tex if line_tex != null else Icons.best(String(tabs[i][0]))
		b.expand_icon = false
		b.add_theme_constant_override(&"icon_max_width", 22)
		if line_tex != null:
			b.add_theme_color_override(&"icon_normal_color", Color(UiPanel.TEXT, 0.85))
			b.add_theme_color_override(&"icon_hover_color", Color("ffe2b0"))
			b.add_theme_color_override(&"icon_pressed_color", Color("ffd27a"))
			b.add_theme_color_override(&"icon_hover_pressed_color", Color("ffd27a"))
			b.add_theme_color_override(&"icon_focus_color", Color(UiPanel.TEXT, 0.85))
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
			var tb := StyleBoxFlat.new()  # (D494: the chosen tab lit, a gold edge on its left)
			tb.set_corner_radius_all(9)
			tb.content_margin_left = 10
			tb.content_margin_right = 8
			tb.content_margin_top = 4
			tb.content_margin_bottom = 4
			tb.anti_aliasing = true
			tb.bg_color = Color(0, 0, 0, 0)
			if state == &"hover":
				tb.bg_color = Color(UiPanel.GLOW, 0.08)
			elif state in [&"pressed", &"hover_pressed"]:
				tb.bg_color = Color(UiPanel.GLOW, 0.16)
				tb.border_color = Color(UiPanel.GLOW, 0.85)
				tb.border_width_left = 3
			elif state == &"focus":
				tb.draw_center = false
			b.add_theme_stylebox_override(state, tb)
		b.add_theme_constant_override(&"h_separation", 8)
		b.add_theme_font_size_override(&"font_size", UiStyle.text_size(10))
		b.add_theme_color_override(&"font_color", UiPanel.TEXT)
		b.add_theme_color_override(&"font_pressed_color", Color("ffd27a"))
		b.add_theme_color_override(&"font_hover_color", Color("ffe6b0"))
		b.custom_minimum_size = Vector2(tab_width, 34)
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.clip_text = true
		b.tooltip_text = b.text
		var index: int = i
		b.pressed.connect(func() -> void: show_tab(index))
		side.add_child(b)
		_tab_buttons.append(b)
		if tabs[i].size() > 4 and (tabs[i][4] as Callable).is_valid():
			# D1028 (the owner: "why doesn't the stall show the staff's status and number any more?"): a tab's tag, its
			# number and line icons drawn by the tab button itself at its right (no nodes inside it: D1005's crash)
			var tag_of: Callable = tabs[i][4]
			var tab_b: Button = b
			b.draw.connect(func() -> void: _draw_tag(tab_b, tag_of.call()))
		var dot := Panel.new()  # (a small warm dot at the tab's icon: something to deliver or claim there)
		dot.name = "Notice"
		var st := StyleBoxFlat.new()
		st.bg_color = Color("ff7a4a")
		st.border_color = Color(1.0, 0.93, 0.8, 0.9)
		st.set_border_width_all(1)
		st.set_corner_radius_all(6)
		dot.add_theme_stylebox_override(&"panel", st)
		dot.size = Vector2(11, 11)
		dot.position = Vector2(22, 3)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.visible = false
		b.add_child(dot)
		_tab_dots.append(dot)
	_update_dots()
	_scroll = ScrollContainer.new()
	# D465 (the owner's screenshot: the Staff window ran off the screen, its ✕ out of reach): the list is as wide as
	# its rows but never wider than the screen leaves; what is still wider scrolls inside the window (_fit)
	# D505 (the owner: "no horizontal scroll in any window"): never sideways; rows shrink to fit instead (_tidy_row)
	# D919 (the owner: "the window overflows the screen: windows of a type the same fixed size, everything fitting
	# inside"): sideways the list may hold a row wider than the window without growing it (no bar shown: no sideways
	# scroll), so the sheet keeps its one size; a wide row is cut at the window's edge, never past the screen
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.custom_minimum_size = Vector2(CARD.x * COLUMNS + 8 * (COLUMNS - 1) + 16, CARD.y * 2.4)
	var list_col := VBoxContainer.new()  # (D490: the tab's sticky header over its scrolling list)
	list_col.add_theme_constant_override(&"separation", 8)
	body.add_child(list_col)
	_head_box = VBoxContainer.new()
	_head_box.add_theme_constant_override(&"separation", 6)
	list_col.add_child(_head_box)
	list_col.add_child(_scroll)
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", 8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# (D589, the owner: "no space between the content and the scroll bar": a gap on its right)
	var gap := MarginContainer.new()
	gap.add_theme_constant_override(&"margin_right", 16)
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.add_child(content)
	_scroll.add_child(gap)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER  # (D590)
	_grid.add_theme_constant_override(&"h_separation", 8)
	_grid.add_theme_constant_override(&"v_separation", 8)
	content.add_child(_grid)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override(&"separation", 6)
	content.add_child(_rows)
	_stage = VBoxContainer.new()
	_stage.name = "Stage"
	_stage.visible = false
	content.add_child(_stage)
	show_tab(tab)
	UiMotion.pop_in(sheet, 0.94)


func show_tab(i: int) -> void:
	var was: int = tab
	tab = clampi(i, 0, maxi(0, tabs.size() - 1))
	for k: int in _tab_buttons.size():
		_tab_buttons[k].button_pressed = k == tab
	if tab != was:  # (the owner, 12 Dec: "the scroll jumps up when I click something in a window": only a new tab
		_scroll.scroll_vertical = 0  # starts at the top; refreshing the same one after a click keeps the place)
		# D843 (the owner: "switching sections in a window, the old section's content stays (buying land and water,
		# achievements)"): the mouse rests on the tab just clicked, and a tab has a tooltip, so D829's hover hold kept
		# the old cards up to four seconds; a field of the old section still typed in stopped the rebuild too. A new
		# section is now always shown at once: the old one cleared, the new one faded in (a short "loading" moment).
		_switching = true
		var focus: Control = get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		if focus != null and is_ancestor_of(focus):
			focus.release_focus()
		for n: Node in _head_box.get_children() + _grid.get_children() + _rows.get_children():
			n.get_parent().remove_child(n)  # (out at once: the rebuild below then puts the new section in whole)
			n.queue_free()
		for box: Control in [_head_box, _scroll]:
			box.modulate.a = 0.0
			box.create_tween().tween_property(box, ^"modulate:a", 1.0, 0.16)
	_rebuild()
	_switching = false


func _process(delta: float) -> void:
	_fit()
	_refresh -= delta
	if _refresh <= 0.0:
		_rebuild()


## Polish-03 #31: each section's dot from its notice (shown while it says true).
## D1028: the tag drawn on its tab: the number in its colour, then its icons, at the tab's right.
func _draw_tag(b: Button, spec: Dictionary) -> void:
	if spec.is_empty():
		return
	var colour: Color = spec.get("colour", Color.WHITE)
	var font: Font = b.get_theme_font(&"font")
	var fs: int = 13
	var x: float = b.size.x - 10.0
	var icons: Array = spec.get("icons", [])
	for k: int in range(icons.size() - 1, -1, -1):
		var tex: Texture2D = Icons.line_texture(String(icons[k]))
		if tex == null:
			continue
		x -= 18.0
		b.draw_texture_rect(tex, Rect2(Vector2(x, (b.size.y - 18.0) * 0.5), Vector2(18, 18)), false, colour)
		x -= 2.0
	var text: String = str(int(spec.get("n", 0)))
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	x -= w + 2.0
	# (D1030: never over the tab's own name: its words end here)
	var words_end: float = 10.0 + 22.0 + 8.0 + font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size(&"font_size")).x
	if x < words_end + 4.0:
		return
	var base: float = (b.size.y + font.get_ascent(fs) - font.get_descent(fs)) * 0.5
	b.draw_string_outline(font, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.08, 0.06, 0.12))
	b.draw_string(font, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, colour)


func _update_dots() -> void:
	for i: int in mini(tabs.size(), _tab_dots.size()):
		var entry: Array = tabs[i]
		(_tab_dots[i] as Control).visible = entry.size() > 3 and (entry[3] as Callable).is_valid() and bool((entry[3] as Callable).call())
		if entry.size() > 4 and (entry[4] as Callable).is_valid() and i < _tab_buttons.size():  # (D1028: its tag again)
			var sig: String = var_to_str((entry[4] as Callable).call())
			var tb: Button = _tab_buttons[i]
			if String(tb.get_meta(&"tag_sig", "")) != sig:
				tb.set_meta(&"tag_sig", sig)
				tb.queue_redraw()


## Rebuilt only when what it shows changed (no blinking: D79's lesson).
## D425 (the owner 12 Dec: "I said the windows would not be affected"): a refresh never touches what is on screen to
## find out what changed. The tab's cards and rows are made again in a hidden stage (their own ready code runs there);
## then: nothing changed, the new ones are dropped; only what they say changed (a timer, a count), the ones on screen
## take the new words in place; only when the window's make-up really changed are the shown ones swapped for the new.
## So a hover, a click under way, a field being typed in, an open list and the scroll are never disturbed by it.
## D829 (the owner: "hovering in a window, the tooltip doesn't show"): a window whose make-up changes (a good in or out
## of the storehouse) swapped all its cards, the one under the mouse too, before its tooltip's delay was over: while
## the mouse rests on something of the window that has a tooltip, the swap waits (at most HOVER_HOLD seconds).
const HOVER_HOLD: float = 4.0
var _held_since: float = -1.0
var _switching: bool = false  # (D843: a new section is being shown: nothing holds the old one)


func _hover_hold() -> bool:
	var hovered: Control = get_viewport().gui_get_hovered_control()
	# (D846, the owner: "choosing on this window doesn't show what is chosen": the card just clicked is under the mouse,
	# so the hold kept the old cards (the old ticks) while the count above changed: never right after a click)
	if Time.get_ticks_msec() - clicked_at < int(HOVER_HOLD * 1000.0) + 500:
		_held_since = -1.0
		return false
	if hovered == null or _scroll == null or not _scroll.is_ancestor_of(hovered):  # (D843: only the list's cards hold
		_held_since = -1.0  # it, never the section tabs or the title row)
		return false
	var over: bool = false
	var n: Node = hovered
	while n != null and n != self:
		if n is Control and not (n as Control).tooltip_text.is_empty():
			over = true
		n = n.get_parent()
	if not over or n != self:
		_held_since = -1.0
		return false
	var now: float = Time.get_ticks_msec() / 1000.0
	if _held_since < 0.0:
		_held_since = now
	if now - _held_since > HOVER_HOLD:
		return false
	_refresh = 0.3  # (looked at again soon)
	return true


func _rebuild() -> void:
	_refresh = REFRESH
	_update_dots()
	if tabs.is_empty() or (not _switching and (UiStyle.dropdown_open(self) or _typing())):  # (item 35: never under an open dropdown; D424: nor
		return  # while the player types in one of its fields)
	var shown_grid: GridContainer = _grid
	var shown_rows: VBoxContainer = _rows
	var fresh_grid := GridContainer.new()
	fresh_grid.columns = shown_grid.columns
	fresh_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER  # (D590)
	var fresh_rows := VBoxContainer.new()
	var fresh_head := VBoxContainer.new()
	_stage.add_child(fresh_grid)
	_stage.add_child(fresh_rows)
	_stage.add_child(fresh_head)
	_grid = fresh_grid  # (the tab's fill writes into the stage: card(), row(), note()…)
	_rows = fresh_rows
	_head = fresh_head
	click_hint = ""
	(tabs[tab][2] as Callable).call(self)
	_head = null
	# (D490: the sticky header: swapped only when what it shows changed, so a click on it is never lost)
	var head_now: String = _signature(fresh_head.get_children()) + _states(fresh_head)
	if head_now != _signature(_head_box.get_children()) + _states(_head_box) or fresh_head.get_child_count() != _head_box.get_child_count():
		for n: Node in _head_box.get_children():
			n.queue_free()
		for n: Node in fresh_head.get_children():
			fresh_head.remove_child(n)
			_head_box.add_child(n)
	fresh_head.queue_free()
	_locked_last()
	_grid = shown_grid
	_rows = shown_rows
	var old_cards: Array[Node] = shown_grid.get_children()
	var old_rows: Array[Node] = shown_rows.get_children()
	var new_cards: Array[Node] = fresh_grid.get_children()
	var new_rows: Array[Node] = fresh_rows.get_children()
	var was: String = _signature(old_cards + old_rows)
	var now: String = _signature(new_cards + new_rows)
	var first: bool = old_cards.is_empty() and old_rows.is_empty()
	if not first and now == was:
		pass  # (nothing changed: the ones on screen stay as they are)
	elif not first and _same_shape(old_cards, new_cards) and _same_shape(old_rows, new_rows):
		# (only what they say changed: the ones on screen take it in place, their hover and a click under way kept)
		for k: int in new_cards.size():
			_patch(old_cards[k], new_cards[k])
		for k: int in new_rows.size():
			_patch(old_rows[k], new_rows[k])
	elif not _switching and _hover_hold():  # (D829: the mouse rests on something with a tooltip: the swap waits, a few seconds at most)
		pass
	else:  # (the window's make-up changed: the new ones go on screen, the place in the list kept)
		_held_since = -1.0
		var at: int = _scroll.scroll_vertical
		for n: Node in old_cards + old_rows:
			n.queue_free()
		for n: Node in new_cards:
			fresh_grid.remove_child(n)
			shown_grid.add_child(n)
		for n: Node in new_rows:
			fresh_rows.remove_child(n)
			shown_rows.add_child(n)
		_scroll.set_deferred(&"scroll_vertical", at)
		UiStyle.recheck_hover(self)
	fresh_grid.queue_free()
	fresh_rows.queue_free()


## D424 (the owner 12 Dec: "the name input doesn't work: when I click on it, it doesn't focus"): whether a text field of
## this window has the keyboard now.
func _typing() -> bool:
	var focus: Control = get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	return focus != null and (focus is LineEdit or focus is TextEdit) and is_ancestor_of(focus)


## A connection made for one node (bound to it, like UiMotion's tint): it stays with its own node.
static func _bound_to_node(c: Callable) -> bool:
	for arg: Variant in c.get_bound_arguments():
		if arg is Node:
			return true
	return c.get_object() is Control


## Do the two lists have the same nodes in the same tree (classes and children), whatever they say?
static func _same_shape(a: Array[Node], b: Array[Node]) -> bool:
	if a.size() != b.size():
		return false
	for k: int in a.size():
		if not _same_node_shape(a[k], b[k]):
			return false
	return true


static func _same_node_shape(a: Node, b: Node) -> bool:
	if a.get_class() != b.get_class() or a.get_script() != b.get_script() or a.get_child_count() != b.get_child_count():
		return false
	for k: int in a.get_child_count():
		if not _same_node_shape(a.get_child(k), b.get_child(k)):
			return false
	return true


## The on-screen node takes what the fresh one says and does: texts, pictures, colours, enabled, tooltip, and its
## buttons' actions (the fresh closures, with the fresh state).
static func _patch(old: Node, fresh: Node) -> void:
	if old is LandMap and fresh is LandMap:  # (D652: the map shows what was just bought and picked)
		(old as LandMap).patch_from(fresh as LandMap)
	if old is CanvasItem:
		(old as CanvasItem).modulate = (fresh as CanvasItem).modulate
		(old as CanvasItem).visible = (fresh as CanvasItem).visible
	if old is Control:
		var oc := old as Control
		var fc := fresh as Control
		# (D824, the owner: "hovering in a window, the tooltip doesn't show": the plain words came back here each refresh
		# and were wrapped again (D789) the next frame; a tooltip's text changing under the mouse starts it over, so it
		# never showed: only words that really changed are put back)
		if oc.tooltip_text != fc.tooltip_text and String(oc.get_meta(&"tip_done", "")) != GamePlay.wrap_words(fc.tooltip_text):
			oc.tooltip_text = fc.tooltip_text
		oc.custom_minimum_size = fc.custom_minimum_size
		for c: StringName in [&"font_color", &"font_hover_color", &"font_disabled_color"]:
			if fc.has_theme_color_override(c):
				oc.add_theme_color_override(c, fc.get_theme_color(c))
	if old is Label:
		(old as Label).text = (fresh as Label).text
	elif old is RichTextLabel:
		(old as RichTextLabel).text = (fresh as RichTextLabel).text
	elif old is TextureRect:
		(old as TextureRect).texture = (fresh as TextureRect).texture
	elif old is Range:
		(old as Range).max_value = (fresh as Range).max_value
		(old as Range).value = (fresh as Range).value
		if old is SpinBox:  # (D603, the owner: "can't type the amount": a box opened locked stayed locked)
			(old as SpinBox).editable = (fresh as SpinBox).editable
	elif old is LineEdit:
		(old as LineEdit).editable = (fresh as LineEdit).editable
	if old is BaseButton:
		var ob := old as BaseButton
		var fb := fresh as BaseButton
		ob.disabled = fb.disabled
		if ob is Button:
			(ob as Button).text = (fb as Button).text
			(ob as Button).icon = (fb as Button).icon
		if ob.toggle_mode and ob.button_pressed != fb.button_pressed:  # (D603: a switch shows what it is now)
			ob.set_pressed_no_signal(fb.button_pressed)
		for sig: StringName in [&"pressed", &"toggled"]:  # (what it does; its hover and press look stay its own)
			for c: Dictionary in ob.get_signal_connection_list(sig):
				if not _bound_to_node(c.callable):
					ob.disconnect(sig, c.callable)
			for c: Dictionary in fb.get_signal_connection_list(sig):
				if not _bound_to_node(c.callable):
					ob.connect(sig, c.callable)
	for k: int in old.get_child_count():
		if k < fresh.get_child_count():
			_patch(old.get_child(k), fresh.get_child(k))
	# D977: the card to buy's blinking frame (an extra child on the fresh card) carried over to the card on screen; it was
	# dropped here, so the highlight showed for a moment and the scroll to it found nothing
	var ring: Node = fresh.get_node_or_null(^"Blink")
	if ring != null and old.get_node_or_null(^"Blink") == null:
		fresh.remove_child(ring)
		old.add_child(ring)


## Polish-02 #27 (the owner: "stores list the items available at the player's level first, locked items after"):
## the cards still waiting for a level (their line says "Level n") go to the end, in their order.
func _locked_last() -> void:
	var late: Array[Node] = []
	for c: Node in _grid.get_children():
		if bool(c.get_meta(&"locked", false)):
			late.append(c)
	for c: Node in late:
		_grid.move_child(c, _grid.get_child_count() - 1)


static var _level_words: RegEx = null
static var _level_locale: String = ""


## Is this card's line a level it waits for ("Level 5" in the player's language)?
static func _is_level_line(sub: String) -> bool:
	if _level_words == null or _level_locale != TranslationServer.get_locale():
		_level_locale = TranslationServer.get_locale()
		_level_words = RegEx.new()
		_level_words.compile("^" + TranslationServer.translate("Level %d").replace("%d", "\\d+") + "$")
	return _level_words.search(sub.strip_edges()) != null


static func _signature(nodes: Array[Node]) -> String:
	var parts: PackedStringArray = []
	for n: Node in nodes:
		parts.append("%s{%s}" % [n.get_class(), UiStyle.signature(n)])
	return "/".join(parts)


## A card: the full art, its name, a line under it (price, count, level), dim when it can't be chosen.
## Polish-01 item 38: when set, every card whose picture is a known thing gets a small "i" in its corner that opens
## its details (info_for(icon id) returns false for ids it doesn't know: no "i" then).
var info_for: Callable
## D846 (the owner: "hovering something clickable shows a tooltip: click to see details; in Tama's store, click to
## buy"): what a click on this section's cards does, under each enabled card's name in its tooltip ("" none). Set by
## the section's fill (reset before each fill). A card with no action of its own (Callable()) and details opens its
## details when clicked, its tooltip saying so.
var click_hint: String = ""


## D451 (the owner 13 Dec: "in the store, every item card needs a details button"): `details`, when given, is what
## the card's "i" opens (a factory, a pen, a helper…), else the details of its picture's thing, when known.
func card(icon_id: String, name_text: String, sub: String, enabled: bool, action: Callable, sub_colour: Color = Color("ffd27a"),
		details: Callable = Callable()) -> Button:
	var b := Button.new()
	if not enabled and _is_level_line(sub):
		b.set_meta(&"locked", true)
	var has_details: bool = details.is_valid() or (info_for.is_valid() and bool(info_for.call(icon_id, true)))
	var hint: String = click_hint
	if not action.is_valid():  # (D846: no action of its own: a click opens its details, when it has any)
		if has_details:
			action = func() -> void:
				if details.is_valid():
					details.call()
				else:
					info_for.call(icon_id, false)
			hint = tr("Click to see details")
		else:
			action = func() -> void: pass
			hint = ""
	if has_details:
		var i := Button.new()
		i.text = "i"
		i.tooltip_text = tr("Click to see details")
		i.focus_mode = Control.FOCUS_NONE
		i.custom_minimum_size = Vector2(22, 22)
		i.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
		i.add_theme_font_size_override(&"font_size", UiStyle.text_size(11))
		var dot := StyleBoxFlat.new()
		dot.bg_color = Color(0.12, 0.13, 0.25, 0.9)
		dot.border_color = Color(1.0, 0.82, 0.48, 0.8)
		dot.set_border_width_all(1)
		dot.set_corner_radius_all(11)
		for st: String in ["normal", "hover", "pressed"]:
			i.add_theme_stylebox_override(st, dot)
		i.position = Vector2(CARD.x - 28, 6)
		i.z_index = 2
		i.pressed.connect(func() -> void:
			if details.is_valid():
				details.call()
			else:
				info_for.call(icon_id, false))
		b.add_child(i)
	b.custom_minimum_size = CARD
	b.tooltip_text = name_text + ("\n" + hint if enabled and not hint.is_empty() else "")
	b.disabled = not enabled
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.1, 0.1, 0.2, 0.55 if state != "hover" else 0.8)
		box.border_color = Color(1.0, 0.8, 0.45, 0.85 if state == "hover" else 0.25)
		box.set_border_width_all(2 if state == "hover" else 1)
		box.set_corner_radius_all(12)
		box.draw_center = state != "focus"
		b.add_theme_stylebox_override(state, box)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_top = 6
	col.offset_bottom = -6
	col.alignment = BoxContainer.ALIGNMENT_BEGIN  # (polish-04 #5: the picture at a fixed place on every card)
	col.add_theme_constant_override(&"separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var pic := TextureRect.new()
	pic.texture = (load(icon_id) as Texture2D if ResourceLoader.exists(icon_id) else null) if icon_id.begins_with("res://") else Icons.best(icon_id)  # (a portrait)
	pic.custom_minimum_size = Vector2(0, 88)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not icon_id.begins_with("res://") and Icons.is_line(icon_id):
		pic.material = Icons.glow_material(&"default")
	if not enabled:
		pic.modulate = Color(1, 1, 1, 0.4)
	col.add_child(pic)
	var n: Label = UiStyle.label(name_text, 9, UiPanel.TEXT)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Icons.fit_caption(n, CARD.x - 12)  # (polish-04 #5: a name area two lines high; long names shrink, never move the picture)
	col.add_child(n)
	var s: Label = UiStyle.label(sub, 9, sub_colour if enabled else Color(UiPanel.TEXT, 0.5))  # (always there: one layout)
	s.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	s.clip_text = true
	s.custom_minimum_size = Vector2(CARD.x - 12, 0)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(s)
	b.pressed.connect(func() -> void:
		action.call()
		_refresh = 0.1)
	_grid.add_child(b)
	if not highlight.is_empty() and name_text.begins_with(highlight):
		_blink(b)
	return b


func _blink(b: Control) -> void:
	var ring := Panel.new()
	ring.name = "Blink"
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.offset_left = -3
	ring.offset_top = -3
	ring.offset_right = 3
	ring.offset_bottom = 3
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Color(1.0, 0.82, 0.3)
	box.set_border_width_all(4)
	box.set_corner_radius_all(14)
	box.shadow_color = Color(1.0, 0.7, 0.2, 0.6)
	box.shadow_size = 14
	ring.add_theme_stylebox_override(&"panel", box)
	b.add_child(ring)
	var t := ring.create_tween().set_loops()
	t.tween_property(ring, ^"modulate:a", 0.15, 0.45).set_trans(Tween.TRANS_SINE)
	t.tween_property(ring, ^"modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	if not _highlight_shown:
		_highlight_shown = true
		_scroll_to.call_deferred(b)


## D748: once the window has laid its cards out (two frames), the blinking card scrolled into view.
func _scroll_to(b: Control) -> void:
	# D977 (the owner: "the button opens the right window and section, scrolled to the item, blinking"): a section still
	# loading (D843's fade-in) or being rebuilt has no laid-out card at three frames: tried for up to half a second, until
	# the blinking card is on the list with its size, then scrolled to (once more a frame later, the layout settled)
	var target: Control = null
	for _i: int in 30:
		await get_tree().process_frame
		if not is_inside_tree() or _scroll == null:
			return
		target = b if is_instance_valid(b) and b.is_inside_tree() and (_grid.is_ancestor_of(b) or _rows.is_ancestor_of(b)) else null
		if target == null:  # (the card on screen may be the one patched in its place: the blinking one by its frame)
			for c: Node in _grid.get_children() + _rows.get_children():
				if (c as Node).get_node_or_null("Blink") != null:
					target = c as Control
					break
		if target != null and target.size.y > 0.0:
			break
	if target == null:
		return
	_scroll.ensure_control_visible(target)
	await get_tree().process_frame
	if is_instance_valid(target) and target.is_inside_tree() and _scroll != null:
		_scroll.ensure_control_visible(target)


## A full-width row under the cards (a note, or a line built by the caller: selling, a queue).
## D465: the sheet always inside the screen: the list as wide as its widest row (at least the card grid) and as tall as
## the cards want, but never more than the screen has room for beside the tabs and under the title.
const SCREEN_MARGIN: float = 16.0


func _fit() -> void:
	if _scroll == null or _sheet == null or _scroll.get_child_count() == 0:
		return
	var vp: Vector2 = _sheet.get_viewport_rect().size
	var pad: Vector2 = _sheet.get_theme_stylebox(&"panel").get_minimum_size()
	var side_w: float = (_side.get_combined_minimum_size().x + 14.0) if _side.visible else 0.0
	var head_h: float = _head_row.get_combined_minimum_size().y + 21.0
	# D590 (the owner: "every window the same size, everything fitting inside, no sideways scroll, professional"): one
	# sheet size for all (SHEET, less on a small screen); the list fills what is left inside it
	var sheet_size := Vector2(minf(SHEET.x, vp.x - SCREEN_MARGIN * 2.0), minf(SHEET.y, vp.y - SCREEN_MARGIN * 2.0 - TOP_BAR))
	var room := Vector2(sheet_size.x - pad.x - side_w, sheet_size.y - pad.y - head_h - 20.0
		- (_head_box.get_combined_minimum_size().y + 8.0 if _head_box != null and _head_box.get_child_count() > 0 else 0.0))
	var want := Vector2(maxf(room.x, 200.0), maxf(room.y, 160.0))
	# (D590: the tab strip as wide as its tabs; then the whole sheet exactly sheet_size tall: the list takes what the
	# title, the header and the rest leave, measured as laid out)
	(_side.get_child(0) as Control).custom_minimum_size.x = _side_list.get_combined_minimum_size().x
	var others: float = _sheet.get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	want.y = maxf(sheet_size.y - others, 120.0)
	if not want.is_equal_approx(_scroll.custom_minimum_size):
		_scroll.custom_minimum_size = want
	# (D590: as many card columns as the list's width holds, the grid centred: no empty strip on the right)
	var cols: int = clampi(int((want.x - 16.0 - 18.0 + 8.0) / (CARD.x + 8.0)), 1, 8)
	if _grid != null and _grid.columns != cols:
		_grid.columns = cols
	var m: Vector2 = sheet_size  # (D919: the one size, whatever the list holds; the tabs and title fit it as laid out)
	_sheet.clip_contents = true
	if not is_equal_approx(_sheet.offset_right - _sheet.offset_left, m.x) or not is_equal_approx(_sheet.offset_bottom - _sheet.offset_top, m.y):
		_sheet.offset_left = -m.x * 0.5
		_sheet.offset_right = m.x * 0.5
		_sheet.offset_top = -m.y * 0.5 + TOP_BAR * 0.5
		_sheet.offset_bottom = m.y * 0.5 + TOP_BAR * 0.5


const BASE_WIDTH: float = CARD.x * COLUMNS + 8 * (COLUMNS - 1) + 16
## D590: every window's sheet (a smaller screen: as much as it has).
const SHEET: Vector2 = Vector2(900.0, 448.0)  # (the interface's own 960 x 540: every window this, whatever it holds)
## D634 (the owner: "make the window smaller so the currency card shows: the player sees the coins change"): the top
## bar's height kept clear above every window (the window sits under it).
const TOP_BAR: float = 54.0
var _side_list: VBoxContainer


## D490: a header's own state (its meta "state": which filter is chosen) for the comparison.
static func _states(box: Node) -> String:
	var out: String = ""
	for n: Node in box.get_children():
		out += "|" + str(n.get_meta(&"state", ""))
	return out


## D490: a control kept over the tab's list (filters, a search): it never scrolls away.
func header(control: Control) -> void:
	if control is BoxContainer and not control is VBoxContainer:  # (D929: a wide header row shrinks to fit)
		control = FitRow.wrap(control)
	if _head != null:
		_head.add_child(control)
	else:
		_head_box.add_child(control)


func row(control: Control) -> void:
	_tidy_row(control)
	# D494: a list row with a picture (a person, a good) sits on a soft card of its own, so each reads as one thing
	if control is HBoxContainer and not control.has_meta(&"no_card") and _has_picture(control):
		var card := PanelContainer.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1.0, 0.85, 0.6, 0.045)
		box.border_color = Color(1.0, 0.85, 0.6, 0.1)
		box.set_border_width_all(1)
		box.set_corner_radius_all(10)
		box.content_margin_left = 10
		box.content_margin_right = 10
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		box.anti_aliasing = true
		card.add_theme_stylebox_override(&"panel", box)
		card.add_child(FitRow.wrap(control))  # (D929: shrunk to the window's width when wider, never cut)
		_rows.add_child(card)
		_maybe_blink(card, control)
		return
	if control is HBoxContainer and not control.has_meta(&"section"):
		var fit := FitRow.wrap(control)  # (D929)
		_rows.add_child(fit)
		_maybe_blink(fit, control)
		return
	_rows.add_child(control)
	_maybe_blink(control, control)


## D882 (the owner: "clicking it should open the right window and section, scrolled to the item, blinking"): a row
## about the highlighted thing (its words hold the name) blinks and is scrolled to, as a card does (D703).
func _maybe_blink(holder: Control, content: Control) -> void:
	if highlight.is_empty() or content.has_meta(&"section") or not _all_text(content).contains(highlight):
		return
	_blink(holder)


## D505 (the owner: "the buttons and selectors scale when they should not"): in a row, buttons and selectors keep
## their own height (centred, never stretched to a tall row), a selector clips long words instead of widening the row,
## and wrapping words can shrink, so a row fits the window with no sideways scroll.
static func _tidy_row(n: Node) -> void:
	for c: Node in n.get_children():
		if c is Button:
			var b := c as Button
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.custom_minimum_size.y = minf(b.custom_minimum_size.y, 34.0)
			if b is OptionButton:
				(b as OptionButton).fit_to_longest_item = false
				b.clip_text = true
				b.custom_minimum_size.x = clampf(b.custom_minimum_size.x, 110.0, 150.0)
		elif c is TextureRect or c is Panel or (c is PanelContainer and n is HBoxContainer):
			# (D505, the owner's screenshot: a round face stretched to an oval in a tall Sales row: pictures and
			# their rings keep their shape, centred)
			# (the owner: "the avatar at the top left of the card": pictures sit at the row's top)
			(c as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			if c is PanelContainer:
				_tidy_row(c)
		elif c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
			(c as Label).custom_minimum_size.x = minf((c as Label).custom_minimum_size.x, 120.0)
		elif c is BoxContainer or c is PanelContainer or c is MarginContainer:
			if c is BoxContainer and (c as Control).custom_minimum_size.x > 120.0:
				(c as Control).custom_minimum_size.x = 120.0
			_tidy_row(c)


static func _has_picture(row_node: Control) -> bool:
	for c: Node in row_node.get_children():
		if c is TextureRect and (c as TextureRect).custom_minimum_size.y >= 32.0:
			return true
	return false


## D768 (the owner: "all of these should have a search box; make sure typing in it works"): a search field on top of
## the tab (kept while the list scrolls). Typing hides the rows, cards and section titles that don't match, in place
## (the field keeps the keyboard: the window never rebuilds under it while it has it); the words are kept for the tab
## while the window is open. A section title is a row with the meta "section".
func search_box(placeholder: String = "") -> LineEdit:
	var meta := StringName("search_%d" % tab)
	var field := LineEdit.new()
	field.name = "Search"
	field.placeholder_text = placeholder if not placeholder.is_empty() else GameLanguage.t("Search")
	field.text = String(get_meta(meta, ""))
	field.clear_button_enabled = true
	field.custom_minimum_size = Vector2(260, 32)
	field.add_theme_font_size_override(&"font_size", UiStyle.text_size(11))
	field.text_changed.connect(func(t: String) -> void:
		set_meta(meta, t)
		apply_search(t))
	field.gui_input.connect(func(e: InputEvent) -> void:  # (Esc leaves the field, not the window)
		var k := e as InputEventKey
		if k != null and k.pressed and k.keycode == KEY_ESCAPE:
			field.release_focus()
			field.accept_event())
	header(field)
	(func() -> void: apply_search(field.text)).call_deferred()
	return field


## Shows only what matches `words` (every word, anywhere in a row's or card's text), and the section titles above them.
func apply_search(words: String) -> void:
	var q: PackedStringArray = words.strip_edges().to_lower().split(" ", false)
	for box: Node in [_rows, _grid]:
		if box == null or not is_instance_valid(box):
			continue
		var title: Control = null
		var title_has: bool = false
		for c: Node in box.get_children():
			var ctl := c as Control
			if ctl == null:
				continue
			if ctl.has_meta(&"section"):
				if title != null:
					title.visible = q.is_empty() or title_has
				title = ctl
				title_has = false
				continue
			if ctl is Label and not ctl.has_meta(&"section"):  # (a note stays)
				continue
			var text: String = _all_text(ctl).to_lower()
			var hit: bool = true
			for w: String in q:
				hit = hit and text.contains(w)
			ctl.visible = hit
			title_has = title_has or hit
		if title != null:
			title.visible = q.is_empty() or title_has


static func _all_text(n: Node) -> String:
	var out: String = ""
	if n is Label:
		out += (n as Label).text + " "
	elif n is Button:
		out += (n as Button).text + " "
	for c: Node in n.get_children():
		out += _all_text(c)
	return out


func note(text: String) -> void:
	var l: Label = UiStyle.label(text, 9, Color(UiPanel.TEXT, 0.7))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(CARD.x * COLUMNS, 0)
	_rows.add_child(l)


func _input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and visible and _sheet != null and _sheet.get_global_rect().has_point(mb.position):
		clicked_at = Time.get_ticks_msec()


## D426: opened from this window: a click inside it in the last few seconds (a button's answer can take a moment).
func clicked_recently() -> bool:
	return Time.get_ticks_msec() - clicked_at < 4000


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	# (D1286, the owner: "the staff's welcome card must close with Esc too": a window stepped aside under a card (hidden by
	# ModalGate) took the Esc meant for the card and closed itself; only the window on screen answers Esc)
	if key != null and key.pressed and key.keycode == KEY_ESCAPE and visible and not has_meta(&"modal_aside"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
