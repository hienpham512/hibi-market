class_name SkillTreeView
extends Control
## Polish-04 #40 (the owner: "a skill tree like Diablo 4: a visual tree of nodes linked by lines; hovering a node shows
## a tooltip with its name, effect, rank, requirements and what it leads to"): one branch's tree, its nodes on a grid
## (three columns, five rows), lines from each node to the ones it opens. A node is learned (gold ring, its rank),
## ready (a warm pulsing ring) or closed (dim). A click asks to learn a rank (`learn_pressed`); the rules decide.
## A view only.

signal learn_pressed(id: String)

const CELL: Vector2 = Vector2(200, 98)
const NODE: float = 46.0
const GOLD: Color = Color(1.0, 0.8, 0.42)

var skills: Array = []          # SkillData of one branch
var ranks: Dictionary = {}      # id -> rank learned
var open_why: Dictionary = {}   # id -> &"" when a point can go in now, else why not
var names: Callable              # id -> its translated name (for "leads to")
var _buttons: Dictionary = {}   # id -> SkillNodeButton
var _t: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(CELL.x * 3, CELL.y * 4 + NODE + 40.0)
	mouse_filter = Control.MOUSE_FILTER_PASS
	for s: SkillData in skills:
		var b := SkillNodeButton.new()
		b.skill = s
		b.rank = int(ranks.get(String(s.id), 0))
		b.why = open_why.get(String(s.id), &"maxed")
		b.lines = tip_lines(s)
		b.size = Vector2(NODE, NODE)
		b.position = centre(s) - Vector2(NODE, NODE) / 2.0
		var id: String = String(s.id)
		b.pressed.connect(func() -> void: learn_pressed.emit(id))
		add_child(b)
		_buttons[id] = b


func centre(s: SkillData) -> Vector2:
	return Vector2((float(s.grid.x) + 0.5) * CELL.x, float(s.grid.y) * CELL.y + NODE / 2.0 + 4.0)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	for s: SkillData in skills:
		for q: StringName in s.requires_any:
			var from: SkillData = _find(String(q))
			if from == null:
				continue
			var lit: bool = int(ranks.get(String(q), 0)) > 0
			var a: Vector2 = centre(from)
			var b: Vector2 = centre(s)
			draw_line(a, b, Color(0, 0, 0, 0.45), 7.0, true)
			draw_line(a, b, Color(GOLD, 0.95) if lit else Color(1, 1, 1, 0.16), 3.0 if lit else 2.0, true)
	for s: SkillData in skills:  # (a soft glow under nodes ready for a point)
		if open_why.get(String(s.id), &"x") == &"":
			var pulse: float = 0.5 + 0.5 * sin(_t * 3.0)
			draw_circle(centre(s), NODE * 0.62 + pulse * 4.0, Color(GOLD, 0.12 + 0.12 * pulse))


func _find(id: String) -> SkillData:
	for s: SkillData in skills:
		if String(s.id) == id:
			return s
	return null


## The tooltip's lines: name, effect, rank, what it needs, what it leads to.
func tip_lines(s: SkillData) -> Array:
	var out: Array = [[tr(s.display_name), 13, GOLD], [tr(s.description), 10, UiPanel.TEXT],
		[tr("Rank %d / %d") % [int(ranks.get(String(s.id), 0)), s.max_rank], 10, Color("a6e3a0")]]
	var needs: PackedStringArray = []
	if not s.requires_any.is_empty():
		var any: PackedStringArray = []
		for q: StringName in s.requires_any:
			any.append(String(names.call(String(q))) if names.is_valid() else String(q))
		needs.append(" / ".join(any))
	if s.branch_points > 0:
		needs.append(tr("%d points in this branch") % s.branch_points)
	out.append([tr("Needs: %s") % (", ".join(needs) if not needs.is_empty() else tr("nothing")), 9, Color(UiPanel.TEXT, 0.75)])
	var leads: PackedStringArray = []
	for o: SkillData in skills:
		if o.requires_any.has(s.id):
			leads.append(String(names.call(String(o.id))) if names.is_valid() else String(o.id))
	out.append([tr("Leads to: %s") % (", ".join(leads) if not leads.is_empty() else tr("the end of the branch")), 9, Color(UiPanel.TEXT, 0.75)])
	return out


## One node: a round button with the effect's picture and its rank under it; a rich tooltip.
class SkillNodeButton:
	extends Button

	const EFFECT_ICONS: Dictionary = {"crop_speed": "sickle", "fruit_speed": "sapling", "animal_speed": "egg",
		"craft_speed": "build", "patience": "clock", "serve_speed": "shop", "gather_yield": "pickaxe", "tool_save": "hoe",
		"sell_bonus": "coin", "order_bonus": "orders", "rush_discount": "rush", "tip_bonus": "kokorozuke", "xp_bonus": "star"}

	var skill: SkillData
	var rank: int = 0
	var why: StringName = &""
	var lines: Array = []

	func _ready() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = " "  # (the custom tooltip below)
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
		n.position = Vector2(-60, SkillTreeView.NODE + 13)
		n.size = Vector2(SkillTreeView.NODE + 120, 16)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(n)
		UiMotion.attach_button(self)

	func _make_custom_tooltip(_for_text: String) -> Object:
		var panel: UiPanel = UiPanel.make(&"small", Vector4(12, 8, 12, 10))
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", 3)
		panel.add_child(col)
		for line: Array in lines:
			var l: Label = UiStyle.label(String(line[0]), int(line[1]), line[2] as Color)
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(260, 0)
			col.add_child(l)
		return panel
