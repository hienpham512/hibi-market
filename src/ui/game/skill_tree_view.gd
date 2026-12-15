class_name SkillTreeView
extends Control
## Polish-04 #40 (the owner: "a skill tree like Diablo 4: nodes linked by lines; hovering a node shows its name,
## effect, rank, requirements and what it leads to"). D408 (the owner 12 Dec: "hovering a skill point should tell what
## it does; redesign the tree: all of them together in circles, like Path of Exile"): every branch in one round tree.
## A hub in the middle (the points to spend); the six branches as sectors around it, each its own soft colour; a
## skill's tier is its ring (tier 1 nearest the hub), its column its place across the sector; lines from the hub to
## each branch's first skills and from each skill to the ones it opens. A node is learned (gold ring, its rank), ready
## (a warm pulsing ring) or closed (dim). Hovering a node shows its card (name, effect, rank, needs, leads to) by it,
## drawn by the view itself; dragging the empty space pans, the wheel zooms. A click asks to learn a rank
## (`learn_pressed`); the rules decide. A view only.

signal learn_pressed(id: String)
signal unlearn_pressed(id: String)  # (D484: a right-click takes a point back)

const NODE: float = 46.0
const GOLD: Color = Color(1.0, 0.8, 0.42)
const HUB_R: float = 62.0
const RING0: float = 150.0          # (tier 1's ring)
const RING_STEP: float = 92.0        # (each next tier further out)
const NODE_GAP: float = 74.0         # (the arc between two columns of a sector, at most)
## The view's size: the window's room for it (the UI is laid out at the base size: 960 x 540), within these.
const VIEW_MAX: Vector2 = Vector2(900, 560)
const VIEW_MIN: Vector2 = Vector2(300, 200)
const ZOOM_LIMITS: Vector2 = Vector2(0.3, 2.0)  # (D484: further out to see it whole, closer in to read)
## Each branch's soft colour, in SKILL_BRANCHES' order (farming, orchard, animals, market, crafting, gathering).
## D670 (the owner: "redraw the skill tree: keep the nodes and the look, just make it Japanese style"): the branches in
## traditional colours (wakatake young bamboo, sakura, yamabuki, shu vermilion, hanada indigo, kuri chestnut).
const BRANCH_COLOURS: Array[Color] = [Color("86c07a"), Color("f0a8bc"), Color("f2b54c"), Color("e8704e"), Color("6f9fd8"), Color("c09468")]
const SHU: Color = Color(0.78, 0.22, 0.16)
const LACQUER: Color = Color(0.10, 0.05, 0.05)

var skills: Array = []          # SkillData of every branch
var ranks: Dictionary = {}      # id -> rank learned
var open_why: Dictionary = {}   # id -> &"" when a point can go in now, else why not
var names: Callable              # id -> its translated name (for "leads to")
var branches: Array = []        # [[id, translated name, icon], ...] in sector order
var points: int = 0             # the points to spend (the hub)
var zoom: float = 0.4
## D409: filling the space it is given (the full-screen tree) instead of a size of its own.
var fill: bool = false
var pan: Vector2 = Vector2.ZERO
var _canvas: Control
var _buttons: Dictionary = {}   # id -> SkillNodeButton
var _card: PanelContainer
var _card_col: VBoxContainer
var _t: float = 0.0
var _drag: bool = false
var _last_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	if not fill:
		var room: Vector2 = get_viewport_rect().size - Vector2(380, 200)  # (inside a window: its tabs, title, note)
		custom_minimum_size = room.clamp(VIEW_MIN, VIEW_MAX)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (D505, the owner: "zoomed in, the background disappears": the wedges, rings and lines were drawn on the small
	# moving canvas and got culled when it left the screen; the view itself draws them now, under the same transform)
	add_child(_canvas)
	_add_hub()
	for s: SkillData in skills:
		var b := SkillNodeButton.new()
		b.skill = s
		b.rank = int(ranks.get(String(s.id), 0))
		b.why = open_why.get(String(s.id), &"maxed")
		b.size = Vector2(NODE, NODE)
		b.position = centre(s) - Vector2(NODE, NODE) / 2.0
		var id: String = String(s.id)
		b.pressed.connect(func() -> void: learn_pressed.emit(id))
		b.gui_input.connect(func(e: InputEvent) -> void:
			var rb := e as InputEventMouseButton
			if rb != null and rb.pressed and rb.button_index == MOUSE_BUTTON_RIGHT:
				b.accept_event()
				unlearn_pressed.emit(id))
		b.mouse_entered.connect(func() -> void: _show_card(s))
		b.mouse_exited.connect(_hide_card)
		_canvas.add_child(b)
		_buttons[id] = b
	_card = PanelContainer.new()  # (D824: the same paper note as every tooltip)
	_card.add_theme_stylebox_override(&"panel", UiStyle.note_box())
	_card.visible = false
	_card.set_meta(&"no_signature", true)  # (the window keeps this tree while only the card changes: D408)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.z_index = 10
	_card_col = VBoxContainer.new()
	_card_col.add_theme_constant_override(&"separation", 3)
	_card_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_card_col)
	add_child(_card)
	_place_canvas()


## Where a branch's sector points (radians; the first branch straight up, then clockwise).
func sector_angle(branch: int) -> float:
	return -PI / 2.0 + TAU * float(branch) / float(maxi(1, branches.size()))


func branch_index(s: SkillData) -> int:
	for i: int in branches.size():
		if String(branches[i][0]) == String(s.branch):
			return i
	return 0


## A skill's place in the round tree (the hub at 0, 0): its tier's ring, its column across its branch's sector.
func centre(s: SkillData) -> Vector2:
	var r: float = RING0 + float(s.grid.y) * RING_STEP
	var half_sector: float = PI / float(maxi(1, branches.size())) * 0.78
	var step: float = minf(NODE_GAP / r, half_sector)
	var a: float = sector_angle(branch_index(s)) + (float(s.grid.x) - 1.0) * step
	return Vector2(cos(a), sin(a)) * r


func _place_canvas() -> void:
	_canvas.scale = Vector2.ONE * zoom
	_canvas.position = (size if size != Vector2.ZERO else custom_minimum_size) / 2.0 + pan
	queue_redraw()


func _draw() -> void:
	if _canvas == null:
		return
	# (D670: a faint seigaiha, the wave pattern, behind it all, still as the tree pans)
	draw_texture_rect(_seigaiha(), Rect2(Vector2.ZERO, size), true, Color(1, 1, 1, 0.05))
	draw_set_transform(_canvas.position, 0.0, _canvas.scale)
	_draw_tree()
	draw_set_transform(Vector2.ZERO)


static var _wave_tex: ImageTexture


## D670: one tile of seigaiha (overlapping half rings), white lines on clear.
static func _seigaiha() -> ImageTexture:
	if _wave_tex != null:
		return _wave_tex
	var w: int = 64
	var h: int = 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var centres: Array[Vector2] = [Vector2(0, 32), Vector2(64, 32), Vector2(32, 16), Vector2(0, 0), Vector2(64, 0), Vector2(32, 48)]
	for y: int in h:
		for x: int in w:
			var a: float = 0.0
			for c: Vector2 in centres:  # (the nearest wave in front decides)
				var d: float = Vector2(x, y).distance_to(c)
				if d < 32.0 and y <= c.y:
					var ring: float = fmod(d, 8.0)
					a = 1.0 if ring < 1.4 else 0.0
					break
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_wave_tex = ImageTexture.create_from_image(img)
	return _wave_tex


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _canvas != null:
		_place_canvas()


func _process(delta: float) -> void:
	_t += delta
	if size != _last_size:  # (the window lays the view out after it is made: the hub kept in its middle)
		_last_size = size
		_place_canvas()
	queue_redraw()
	var m: Vector2 = get_local_mouse_position()
	if _card.visible and Rect2(Vector2.ZERO, size).has_point(m):  # (the card follows the mouse, inside the view)
		_place_card(m + Vector2(22, 18))


func _place_card(at: Vector2) -> void:
	at.x = clampf(at.x, 6.0, size.x - _card.size.x - 6.0)
	at.y = clampf(at.y, 6.0, size.y - _card.size.y - 6.0)
	_card.position = at


## D484: zoom in or out a step about the middle (the screen's + and − buttons, the keys).
func zoom_step(steps: int) -> void:
	var before: float = zoom
	zoom = clampf(zoom * pow(1.2, steps), ZOOM_LIMITS.x, ZOOM_LIMITS.y)
	pan *= zoom / before
	_place_canvas()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and mb.pressed:
			var before: float = zoom
			zoom = clampf(zoom * (1.1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1), ZOOM_LIMITS.x, ZOOM_LIMITS.y)
			var m: Vector2 = mb.position - size / 2.0  # (zoom about the mouse)
			pan = m - (m - pan) * (zoom / before)
			_place_canvas()
			accept_event()
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_drag = mb.pressed
			accept_event()
	elif event is InputEventMouseMotion and _drag:
		pan += (event as InputEventMouseMotion).relative
		_place_canvas()
		accept_event()


func _draw_tree() -> void:
	var c: CanvasItem = self
	var outer: float = RING0 + 4.0 * RING_STEP + 60.0
	# (D670: an ensō, a brushed ink circle, round the whole tree)
	for k: int in 3:
		c.draw_arc(Vector2.ZERO, outer + 14.0 + k * 3.0, 0.3 + k * 0.4, TAU - 0.2 + k * 0.1, 96, Color(0, 0, 0, 0.22 - k * 0.05), 9.0 - k * 2.0, true)
	c.draw_arc(Vector2.ZERO, outer + 14.0, 0.4, TAU - 0.3, 96, Color(GOLD, 0.25), 2.0, true)
	for i: int in branches.size():  # (each branch's sector: an ink wash of its colour, a thin gold edge)
		var col: Color = BRANCH_COLOURS[i % BRANCH_COLOURS.size()]
		var a: float = sector_angle(i)
		var half: float = PI / float(branches.size()) * 0.9
		var poly: PackedVector2Array = [Vector2(cos(a - half), sin(a - half)) * (HUB_R + 10.0)]
		for k: int in 17:
			var aa: float = a - half + 2.0 * half * float(k) / 16.0
			poly.append(Vector2(cos(aa), sin(aa)) * outer)
		poly.append(Vector2(cos(a + half), sin(a + half)) * (HUB_R + 10.0))
		c.draw_colored_polygon(poly, Color(col, 0.08))
		for edge: float in [a - half, a + half]:
			c.draw_line(Vector2(cos(edge), sin(edge)) * (HUB_R + 14.0), Vector2(cos(edge), sin(edge)) * outer, Color(GOLD, 0.12), 1.0, true)
		for tier: int in 5:  # (the rings: a row of small gold beads)
			var r: float = RING0 + tier * RING_STEP
			var beads: int = int(2.0 * half * r / 14.0)
			for k: int in beads + 1:
				var aa: float = a - half + 2.0 * half * float(k) / maxf(beads, 1)
				c.draw_circle(Vector2(cos(aa), sin(aa)) * r, 1.6, Color(col.lerp(GOLD, 0.5), 0.35))
	for s: SkillData in skills:  # (links: brush strokes, ink under, gold when learned)
		var to: Vector2 = centre(s)
		var col: Color = BRANCH_COLOURS[branch_index(s) % BRANCH_COLOURS.size()]
		var froms: Array = []
		if s.requires_any.is_empty():
			froms.append([to.normalized() * HUB_R, int(ranks.get(String(s.id), 0)) > 0])
		for q: StringName in s.requires_any:
			var from: SkillData = _find(String(q))
			if from != null:
				froms.append([centre(from), int(ranks.get(String(q), 0)) > 0])
		for f: Array in froms:
			var a: Vector2 = f[0]
			var lit: bool = f[1]
			_brush(c, a, to, 8.0, Color(0, 0, 0, 0.45))
			_brush(c, a, to, 4.0 if lit else 2.6, Color(GOLD, 0.95) if lit else Color(col, 0.4))
	for s: SkillData in skills:  # (a soft glow under nodes ready for a point)
		if open_why.get(String(s.id), &"x") == &"":
			var pulse: float = 0.5 + 0.5 * sin(_t * 3.0)
			c.draw_circle(centre(s), NODE * 0.62 + pulse * 4.0, Color(GOLD, 0.12 + 0.12 * pulse))
	# (the hub: a lacquered crest, a vermilion ring, a gold double rim, eight cherry petals round it)
	c.draw_circle(Vector2.ZERO, HUB_R + 14.0, Color(0, 0, 0, 0.35))
	for k: int in 8:
		var pa: float = TAU * k / 8.0 + PI / 8.0
		_petal(c, Vector2(cos(pa), sin(pa)) * (HUB_R + 15.0), pa, Color(BRANCH_COLOURS[1], 0.85))
	c.draw_circle(Vector2.ZERO, HUB_R + 6.0, SHU)
	c.draw_circle(Vector2.ZERO, HUB_R, LACQUER)
	c.draw_arc(Vector2.ZERO, HUB_R + 6.0, 0.0, TAU, 64, Color(GOLD, 0.9 if points > 0 else 0.5), 2.0, true)
	c.draw_arc(Vector2.ZERO, HUB_R - 3.0, 0.0, TAU, 64, Color(GOLD, 0.9 if points > 0 else 0.45), 2.5, true)


## D670: a brush stroke from a to b: thin at its ends, full in its middle.
func _brush(c: CanvasItem, a: Vector2, b: Vector2, width: float, colour: Color) -> void:
	var d: Vector2 = b - a
	if d.length() < 1.0:
		return
	var n: Vector2 = Vector2(-d.y, d.x).normalized()
	var pts := PackedVector2Array()
	var back := PackedVector2Array()
	for k: int in 9:
		var f: float = k / 8.0
		var w: float = width * (0.45 + 0.55 * sin(f * PI)) * 0.5
		pts.append(a + d * f + n * w)
		back.append(a + d * f - n * w)
	back.reverse()
	pts.append_array(back)
	c.draw_colored_polygon(pts, colour)


## D670: one cherry petal, its notch outward.
func _petal(c: CanvasItem, at: Vector2, angle: float, colour: Color) -> void:
	var out := Vector2(cos(angle), sin(angle))
	var side := Vector2(-out.y, out.x)
	c.draw_colored_polygon(PackedVector2Array([at - out * 7.0, at + side * 5.0, at + out * 6.0 + side * 2.5, at + out * 4.0,
		at + out * 6.0 - side * 2.5, at - side * 5.0]), colour)


func _add_hub() -> void:
	var n: Label = UiStyle.label(str(points), 22, GOLD)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.size = Vector2(HUB_R * 2.0, 30)
	n.position = Vector2(-HUB_R, -26)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(n)
	var w: Label = UiStyle.label(tr("Skill points"), 9, Color(UiPanel.TEXT, 0.8))
	w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w.size = Vector2(HUB_R * 2.0, 16)
	w.position = Vector2(-HUB_R, 6)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(w)
	for i: int in branches.size():  # (each branch's name and picture beyond its outer ring)
		var a: float = sector_angle(i)
		var at: Vector2 = Vector2(cos(a), sin(a)) * (RING0 + 4.0 * RING_STEP + 72.0)
		var tag := PanelContainer.new()  # (D670: on a vermilion seal tag, a gold edge)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var seal := StyleBoxFlat.new()
		seal.bg_color = Color(SHU, 0.92)
		seal.border_color = Color(GOLD, 0.8)
		seal.set_border_width_all(1)
		seal.set_corner_radius_all(4)
		seal.content_margin_left = 10
		seal.content_margin_right = 12
		seal.content_margin_top = 3
		seal.content_margin_bottom = 3
		tag.add_theme_stylebox_override(&"panel", seal)
		var box := HBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override(&"separation", 6)
		tag.add_child(box)
		var pic := TextureRect.new()
		pic.texture = Icons.best(String(branches[i][2]))
		pic.custom_minimum_size = Vector2(26, 26)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(pic)
		var l: Label = UiStyle.label(String(branches[i][1]), 13, Color(1.0, 0.95, 0.86))
		l.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)
		_canvas.add_child(tag)
		tag.reset_size()
		tag.position = at - tag.get_combined_minimum_size() / 2.0


func _find(id: String) -> SkillData:
	for s: SkillData in skills:
		if String(s.id) == id:
			return s
	return null


func _show_card(s: SkillData) -> void:
	for ch: Node in _card_col.get_children():
		ch.queue_free()
	for line: Array in tip_lines(s):
		var l: Label = UiStyle.note_label(String(line[0]), int(line[1]), line[2] as Color)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(260, 0)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card_col.add_child(l)
	_card.visible = true
	_card.reset_size()
	var b: Control = _buttons.get(String(s.id)) as Control  # (first beside the skill itself)
	if b != null:
		_place_card(_canvas.position + (b.position + Vector2(NODE + 10.0, 0)) * zoom)


func _hide_card() -> void:
	_card.visible = false


## The card's lines: name, effect, rank, what it needs, what it leads to.
func tip_lines(s: SkillData) -> Array:
	var out: Array = [[tr(s.display_name), 13, UiStyle.NOTE_RED], [tr(s.description), 10, UiStyle.NOTE_INK],
		[tr("Rank %d / %d") % [int(ranks.get(String(s.id), 0)), s.max_rank], 10, UiStyle.NOTE_GREEN]]  # (D824: the note's inks)
	var needs: PackedStringArray = []
	if not s.requires_any.is_empty():
		var any: PackedStringArray = []
		for q: StringName in s.requires_any:
			any.append(String(names.call(String(q))) if names.is_valid() else String(q))
		needs.append(" / ".join(any))
	if s.branch_points > 0:
		needs.append(tr("%d points in this branch") % s.branch_points)
	out.append([tr("Needs: %s") % (", ".join(needs) if not needs.is_empty() else tr("nothing")), 9, Color(UiStyle.NOTE_INK, 0.75)])
	var leads: PackedStringArray = []
	for o: SkillData in skills:
		if o.requires_any.has(s.id):
			leads.append(String(names.call(String(o.id))) if names.is_valid() else String(o.id))
	out.append([tr("Leads to: %s") % (", ".join(leads) if not leads.is_empty() else tr("the end of the branch")), 9, Color(UiStyle.NOTE_INK, 0.75)])
	return out


## One node: a round button with the effect's picture, its rank and name under it.
class SkillNodeButton:
	extends Button

	const EFFECT_ICONS: Dictionary = {"crop_speed": "sickle", "fruit_speed": "sapling", "animal_speed": "egg",
		"craft_speed": "build", "patience": "clock", "serve_speed": "shop", "gather_yield": "pickaxe", "tool_save": "hoe",
		"sell_bonus": "coin", "order_bonus": "orders", "rush_discount": "rush", "tip_bonus": "kokorozuke", "xp_bonus": "star"}

	var skill: SkillData
	var rank: int = 0
	var why: StringName = &""

	func _ready() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var learned: bool = rank > 0
		var open: bool = why == &""
		for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
			var box := StyleBoxFlat.new()
			box.set_corner_radius_all(int(SkillTreeView.NODE))
			box.anti_aliasing = true
			box.bg_color = Color(0.08, 0.08, 0.16, 0.92)
			box.border_color = SkillTreeView.GOLD if learned else (Color(1.0, 0.65, 0.35) if open else Color(1, 1, 1, 0.2))
			box.set_border_width_all(3 if learned or open else 2)
			box.shadow_color = Color(SkillTreeView.GOLD, 0.35 if learned else 0.0)
			box.shadow_size = 8 if learned else 0
			if state == &"hover":
				box.bg_color = Color(0.14, 0.13, 0.24, 0.95)
				box.shadow_color = Color(SkillTreeView.GOLD, 0.5)
				box.shadow_size = 10
			if state == &"focus":
				box.draw_center = false
				box.set_border_width_all(0)
			add_theme_stylebox_override(state, box)
		var pic := TextureRect.new()
		pic.texture = Icons.best(String(EFFECT_ICONS.get(String(skill.effect), skill.icon)))
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.offset_left = 8
		pic.offset_top = 8
		pic.offset_right = -8
		pic.offset_bottom = -8
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if Icons.is_line(String(EFFECT_ICONS.get(String(skill.effect), skill.icon))):
			pic.material = Icons.glow_material(&"active" if learned else &"default")
		pic.modulate = Color.WHITE if learned or open else Color(1, 1, 1, 0.4)
		add_child(pic)
		var r: Label = UiStyle.label("%d/%d" % [rank, skill.max_rank], 8, SkillTreeView.GOLD if learned else Color(UiPanel.TEXT, 0.7))
		r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r.position = Vector2(-20, SkillTreeView.NODE + 1)
		r.size = Vector2(SkillTreeView.NODE + 40, 14)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		var n: Label = UiStyle.label(tr(skill.display_name), 8, UiPanel.TEXT if learned or open else Color(UiPanel.TEXT, 0.5))
		n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		n.clip_text = true
		n.position = Vector2(-40, SkillTreeView.NODE + 13)
		n.size = Vector2(SkillTreeView.NODE + 80, 16)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(n)
		UiMotion.attach_button(self)
