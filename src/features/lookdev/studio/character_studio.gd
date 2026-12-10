class_name CharacterStudio
extends CastViewer
## The Character Studio (D196, the owner 10 Dec: "help me create an app where I can fix the rigs, animation and draw
## face myself"). The cast viewer (pick, turn, zoom, play, expressions, light) with three workshops on its right:
##   Face       paint each layer of the character's face (eyes, iris, lids, brows, mouths, blush, nose) on a big
##              canvas, mirrored, with undo; copy a layer or a whole face from another character; the 3D face updates
##              as you paint. Save writes assets/models/characters/<id>/face_<id>.png (the game uses it at once).
##   Animation  for the clip playing: its speed, and for any bone a turn added at every moment (X, Y, Z degrees) and
##              how much of its own motion it keeps. Saved to data/characters/animation_fixes/<id>.tres; the game
##              applies it on top of the model's clips (CharacterFixes).
##   Rig        the character stands in its rest pose with a dot on every joint: drag the dots to where the
##              shoulders, elbows, wrists, hips, knees and ankles really are (Mirror moves the other side too).
##              Owner brush: click the body to say "this part belongs to that bone" (hair stuck to an arm...).
##              Re-rig runs Blender (tools/blender/rerig_character.py): the joints move, the skin weights are made
##              again, the brushes are applied, the old model is backed up, and the new one is shown here.
## Open src/features/lookdev/studio/character_studio.tscn in the editor and press F6. Every save keeps a backup of
## what it replaces (art_source/characters/<id>/work/). Not gameplay.

const FACE_CELLS: Array[String] = [
	"Eye white", "Iris", "Eyes closed", "Eyes happy", "Brows", "Mouth (rest)", "Mouth open", "Mouth O", "Mouth wavy",
	"Blush", "Nose", "Eyes sleepy", "Eye lid", "Mouth smile",
]
## The expression that shows each cell best while painting it (MarketCharacter.FaceExpression).
const CELL_EXPRESSION: Dictionary = {2: 1, 3: 2, 6: 6, 7: 3, 8: 5, 11: 4, 13: 2}
const UNDO_LIMIT: int = 40
const PANEL_WIDTH: float = 392.0
const BLENDER_PATHS: Array[String] = ["/opt/homebrew/bin/blender", "/Applications/Blender.app/Contents/MacOS/Blender",
	"/usr/local/bin/blender", "C:/Program Files/Blender Foundation/Blender/blender.exe"]
## The Hana-style flag in the atlas (cell 14's top-right corner; face_layers.gdshader).
const WIDE_EYES_FLAG: Rect2i = Rect2i(3 * 256 - 16, 3 * 256, 16, 16)
const JOINT_PICK_PIXELS: float = 14.0

enum Workshop { VIEW, FACE, ANIMATION, RIG }

var workshop: Workshop = Workshop.VIEW
var _tabs: TabContainer
var _status: Label

# face
var _canvas: FaceCanvas
var _undo: Array[Image] = []
var _cell_pick: OptionButton
var _copy_from: OptionButton
var _wide_eyes: CheckBox
var _colour_button: ColorPickerButton
var _tool_buttons: Array[Button] = []
var _face_dirty: bool = false
# face parts (D198): move, space and size a part, or pick another character's
var _part: String = "Eyes"
var _part_pick: OptionButton
var _part_shots: Dictionary = {}  # (the part's cells when the sliders started moving it)
var _part_sliders: Array[HSlider] = []  # (up, spacing, size, width, height)
var _spacing_row: Control
var _style_grid: GridContainer
var _style_note: Label
var _atlas_cache: Dictionary = {}  # id -> Image (every character's face, for the styles)
var _card_size: HSlider  # (the face card on the head: applied by Blender, rerig_character.py "face_card")
var _card_up: HSlider
var _card_side: HSlider

# animation
var fix: CharacterAnimationFix
var _bone_tree: Tree
var _bone: String = ""
var _clip_label: Label
var _clip_speed: HSlider
var _bone_sliders: Array[HSlider] = []  # (offset x, y, z, amount)
var _anim_mirror: CheckBox
var _syncing: bool = false
var _anim_dirty: bool = false

# rig
var joints: Dictionary = {}  # bone -> model-space position (moved or not)
var _rest_joints: Dictionary = {}  # bone -> where it is in the model now
var owners: Array[Dictionary] = []  # {bone, at (model space), radius}
var _joint_dots: Dictionary = {}  # bone -> MeshInstance3D
var _owner_balls: Array[MeshInstance3D] = []
var _picked_joint: String = ""
var _dragging_joint: bool = false
var _rig_mirror: CheckBox
var _owner_mode: CheckBox
var _owner_bone: OptionButton
var _owner_radius: HSlider
var _weights_pick: OptionButton
var _hair_locks: CheckBox
var _rerig_pid: int = -1
var _rerig_id: String = ""
var _rerig_model_time: int = 0  # (the model file's time before the re-rig: unchanged after it = Blender failed)
var _overlay: MeshInstance3D
var _overlay_mesh: ImmediateMesh
var _dot_material: StandardMaterial3D
var _pick_material: StandardMaterial3D


func _ready() -> void:
	heading_text = "Character Studio"
	_build_overlay()  # (first: showing the first character places its joint dots)
	super._ready()
	if not _argument("--studio-demo=").is_empty():
		_demo.call_deferred(_argument("--studio-demo="))


func _build_ui() -> void:
	super._build_ui()
	_right.offset_left = -8.0 - PANEL_WIDTH


func _build_controls_panel() -> void:
	super._build_controls_panel()
	var view: Control = _right.get_child(0)
	_right.remove_child(view)
	var box := VBoxContainer.new()
	_right.add_child(box)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_font_size_override(&"font_size", UiStyle.text_size(10))
	_tabs.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())  # (the cream window shows through: text reads)
	box.add_child(_tabs)
	view.name = "View"
	_tabs.add_child(view)
	_tabs.add_child(_build_face_tab())
	_tabs.add_child(_build_animation_tab())
	_tabs.add_child(_build_rig_tab())
	_tabs.tab_changed.connect(func(i: int) -> void: _enter_workshop(i as Workshop))
	var reload: Button = _small_button("Reload this character from its files (F5)", func() -> void: reload_from_file())
	reload.tooltip_text = "After a re-rig, or a change to the model, face or animation files made outside the studio"
	box.add_child(reload)
	_status = UiStyle.label("", 9, UiStyle.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)


func show_character(data: CastCharacterData) -> void:
	if (_face_dirty or _anim_dirty) and data != selected:
		_say("Unsaved changes on %s were left (save before switching)." % String(selected.id))
	super.show_character(data)
	_face_dirty = false
	_anim_dirty = false
	_load_face()
	if FileAccess.file_exists(ProjectSettings.globalize_path(CharacterFixes.face_path(String(data.id)))):
		_preview_face()  # (the face file as it is on disk now, even before the editor imports it)
	_load_animation_fix()
	_load_rig()
	_enter_workshop(workshop)


func play_animation(name: StringName) -> void:
	super.play_animation(name)
	_sync_animation_controls()


func _process(delta: float) -> void:
	super._process(delta)
	if workshop == Workshop.RIG and _skeleton() != null:
		_skeleton().reset_bone_poses()  # (the rest pose the joints are placed on)
	_draw_overlay()
	if _rerig_pid > 0 and not OS.is_process_running(_rerig_pid):
		_rerig_pid = -1
		_rerig_finished()


func _say(text: String) -> void:
	if _status != null:
		_status.text = text
	print("[studio] ", text)


func _enter_workshop(value: Workshop) -> void:
	if workshop == Workshop.RIG and value != Workshop.RIG and _joints_moved() > 0 and _rerig_pid <= 0:
		_say("%d joints moved but not applied yet: the model and its animations change only after \"Apply: re-rig in Blender\"." % _joints_moved())
	workshop = value
	var rig: bool = workshop == Workshop.RIG
	if character != null and character.animation_tree != null:
		character.animation_tree.active = not rig
		if rig:
			var skeleton: Skeleton3D = _skeleton()
			if skeleton != null:
				skeleton.reset_bone_poses()
	for dot: MeshInstance3D in _joint_dots.values():
		dot.visible = rig
	for ball: MeshInstance3D in _owner_balls:
		ball.visible = rig
	if rig:
		set_view(VIEW_FRONT)


func _skeleton() -> Skeleton3D:
	if character == null or character.model == null:
		return null
	var found: Array[Node] = character.model.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


static func _slider(lo: float, hi: float, step: float, value: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.focus_mode = Control.FOCUS_NONE
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return s


static func _row(label_text: String, control: Control, width: float = 70.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	var name_label: Label = UiStyle.label("", 9)
	name_label.text = label_text
	name_label.custom_minimum_size.x = width
	row.add_child(name_label)
	row.add_child(control)
	return row


## A slider with its name and value: changing it calls on_change(value).
func _slider_row(label_text: String, slider: HSlider, on_change: Callable, fmt: String = "%.2f") -> HBoxContainer:
	var row: HBoxContainer = _row(label_text, slider)
	var shown: Label = UiStyle.label(fmt % slider.value, 9)
	shown.custom_minimum_size.x = 40
	row.add_child(shown)
	slider.value_changed.connect(func(v: float) -> void:
		shown.text = fmt % v
		on_change.call(v))
	return row


static func _scrolled(tab_name: String) -> Array:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", 4)
	scroll.add_child(box)
	return [scroll, box]


static func _backup_folder(id: String) -> String:
	var folder: String = ProjectSettings.globalize_path("res://art_source/characters/%s/work" % id)
	DirAccess.make_dir_recursive_absolute(folder)
	return folder


static func _stamp() -> String:
	return Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")


# ---------------------------------------------------------------- face

func _build_face_tab() -> Control:
	var parts: Array = _scrolled("Face")
	var box: VBoxContainer = parts[1]
	_cell_pick = OptionButton.new()
	for n: String in FACE_CELLS:
		_cell_pick.add_item(n)
	_cell_pick.item_selected.connect(_choose_cell)
	box.add_child(_row("Layer", _cell_pick, 50))
	_canvas = FaceCanvas.new()
	_canvas.custom_minimum_size = Vector2(260, 260)
	_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_canvas.stroke_started.connect(func() -> void:
		_settle_part()
		_push_undo())
	_canvas.painted.connect(func() -> void:
		_face_dirty = true
		_preview_face())
	_canvas.colour_picked.connect(func(c: Color) -> void: _colour_button.color = c)
	box.add_child(_canvas)
	_build_parts(box)
	_build_card(box)
	box.add_child(_heading("Draw by hand"))
	var tools := _flow()
	for entry: Array in [["Brush", FaceCanvas.Tool.BRUSH], ["Eraser", FaceCanvas.Tool.ERASER], ["Pick colour", FaceCanvas.Tool.PICKER]]:
		var t: FaceCanvas.Tool = entry[1]
		var b: Button = _small_button(entry[0], func() -> void: _choose_tool(t))
		_tool_buttons.append(b)
		tools.add_child(b)
	_colour_button = ColorPickerButton.new()
	_colour_button.color = _canvas.colour
	_colour_button.custom_minimum_size = Vector2(44, 22)
	_colour_button.color_changed.connect(func(c: Color) -> void: _canvas.colour = c)
	tools.add_child(_colour_button)
	box.add_child(tools)
	_light_up(_tool_buttons[0], true)
	box.add_child(_slider_row("Size", _slider(0.5, 30.0, 0.5, _canvas.radius), func(v: float) -> void: _canvas.radius = v, "%.1f"))
	box.add_child(_slider_row("Strength", _slider(0.05, 1.0, 0.05, _canvas.strength), func(v: float) -> void: _canvas.strength = v))
	box.add_child(_slider_row("Hardness", _slider(0.0, 1.0, 0.05, _canvas.hardness), func(v: float) -> void: _canvas.hardness = v))
	var checks := _flow()
	var mirror := CheckBox.new()
	mirror.text = "Mirror"
	mirror.button_pressed = true
	mirror.toggled.connect(func(on: bool) -> void: _canvas.mirror = on)
	checks.add_child(mirror)
	var under := CheckBox.new()
	under.text = "Show the face under"
	under.button_pressed = true
	under.toggled.connect(func(on: bool) -> void:
		_canvas.show_underlay = on
		_canvas.queue_redraw())
	checks.add_child(under)
	_wide_eyes = CheckBox.new()
	_wide_eyes.text = "Wide-set eyes (Hana)"
	_wide_eyes.tooltip_text = "The iris moves around the eye centre at 0.265 / 0.735 of the face instead of 0.31 / 0.69"
	_wide_eyes.toggled.connect(_set_wide_eyes)
	checks.add_child(_wide_eyes)
	var skin := ColorPickerButton.new()
	skin.color = _canvas.skin
	skin.custom_minimum_size = Vector2(44, 22)
	skin.tooltip_text = "The canvas background (the skin colour)"
	skin.color_changed.connect(func(c: Color) -> void:
		_canvas.skin = c
		_canvas.queue_redraw())
	checks.add_child(_row("Skin", skin, 30))
	box.add_child(checks)
	var edit := _flow()
	edit.add_child(_small_button("Undo (Ctrl+Z)", _undo_face))
	edit.add_child(_small_button("Clear layer", func() -> void:
		_push_undo()
		var c: int = _canvas.cell_size()
		_canvas.atlas.fill_rect(Rect2i(_canvas.cell_origin(_canvas.cell), Vector2i(c, c)), Color(0, 0, 0, 0))
		_face_changed()))
	box.add_child(edit)
	box.add_child(_heading("Copy from another character"))
	_copy_from = OptionButton.new()
	_copy_from.fit_to_longest_item = false
	box.add_child(_copy_from)
	var copies := _flow()
	copies.add_child(_small_button("This layer", func() -> void: _copy_face(false)))
	copies.add_child(_small_button("Whole face", func() -> void: _copy_face(true)))
	box.add_child(copies)
	box.add_child(_heading("File"))
	var file := _flow()
	file.add_child(_small_button("Save face", _save_face))
	file.add_child(_small_button("Revert", func() -> void:
		_load_face()
		_say("The face as last saved.")))
	box.add_child(file)
	return parts[0]


## The face card itself on the head: bigger, smaller, higher, lower (the parts' sliders only move things inside it).
func _build_card(box: VBoxContainer) -> void:
	box.add_child(_heading("Face on the head"))
	var note: Label = UiStyle.label("", 9, UiStyle.MUTED)
	note.text = "The whole face (the card it is painted on) bigger or smaller on the head, higher or lower. Blender lays it on the head again (about half a minute)."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	_card_size = _slider(0.4, 15.0, 0.05, 1.0)
	box.add_child(_slider_row("Face size", _card_size, func(_v: float) -> void: pass, "%.2fx"))
	_card_up = _slider(-0.08, 0.08, 0.002, 0.0)
	box.add_child(_slider_row("Face up / down", _card_up, func(_v: float) -> void: pass, "%.3f m"))
	_card_side = _slider(-0.08, 0.08, 0.002, 0.0)
	box.add_child(_slider_row("Face left / right", _card_side, func(_v: float) -> void: pass, "%.3f m"))
	box.add_child(_small_button("Apply the face size (Blender)", func() -> void:
		if is_equal_approx(_card_size.value, 1.0) and is_zero_approx(_card_up.value) and is_zero_approx(_card_side.value):
			_say("Move Face size or Face up / down first.")
			return
		_rerig()))


func _build_parts(box: VBoxContainer) -> void:
	box.add_child(_heading("Parts"))
	_part_pick = OptionButton.new()
	for n: String in FaceParts.NAMES:
		_part_pick.add_item(n)
	_part_pick.item_selected.connect(func(i: int) -> void: _choose_part(FaceParts.NAMES[i]))
	box.add_child(_row("Part", _part_pick, 50))
	var entries: Array = [["Up / down", -0.2, 0.2, 0.005, 0.0], ["Spacing", -0.12, 0.12, 0.004, 0.0], ["Size", 0.5, 1.6, 0.02, 1.0],
		["Width", 0.5, 1.6, 0.02, 1.0], ["Height", 0.5, 1.6, 0.02, 1.0]]
	for e: Array in entries:
		var sl: HSlider = _slider(e[1], e[2], e[3], e[4])
		_part_sliders.append(sl)
		var row: HBoxContainer = _slider_row(e[0], sl, func(_v: float) -> void: _move_part(), "%.2fx" if e[0] in ["Size", "Width", "Height"] else "%.2f")
		box.add_child(row)
		if e[0] == "Spacing":
			_spacing_row = row
	var buttons := _flow()
	buttons.add_child(_small_button("Reset sliders", func() -> void:
		if not _part_shots.is_empty():
			_set_part_sliders(0.0, 0.0, 1.0)
			_move_part()))
	buttons.add_child(_small_button("None (remove this part)", func() -> void:
		_settle_part()
		_push_undo()
		FaceParts.clear_part(_canvas.atlas, _part)
		_face_changed()
		_say("Removed the %s (Undo brings them back)." % _part.to_lower())))
	box.add_child(buttons)
	_style_note = UiStyle.label("", 9, UiStyle.MUTED)
	_style_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_style_note)
	_style_grid = GridContainer.new()
	_style_grid.columns = 4
	_style_grid.add_theme_constant_override(&"h_separation", 4)
	_style_grid.add_theme_constant_override(&"v_separation", 4)
	box.add_child(_style_grid)


func _choose_part(part: String) -> void:
	_settle_part()
	_part = part
	_spacing_row.visible = FaceParts.mirrored(part)
	var first: int = FaceParts.PARTS[part][2][0]
	_cell_pick.select(first)
	_choose_cell(first)
	_build_styles()


## The sliders' move becomes part of the face (they start again from 0 for the next move).
func _settle_part() -> void:
	_part_shots.clear()
	_set_part_sliders(0.0, 0.0, 1.0)


func _set_part_sliders(up: float, spacing: float, size: float) -> void:
	_syncing = true
	_part_sliders[0].value = up
	_part_sliders[1].value = spacing
	_part_sliders[2].value = size
	_part_sliders[3].value = 1.0
	_part_sliders[4].value = 1.0
	_syncing = false


func _move_part() -> void:
	if _syncing or _canvas.atlas == null:
		return
	if _part_shots.is_empty():
		_push_undo()
		_part_shots = FaceParts.snapshot(_canvas.atlas, _part)
	FaceParts.place(_canvas.atlas, _part, _part_shots, _part_sliders[0].value, _part_sliders[1].value, _part_sliders[2].value,
		_part_sliders[3].value, _part_sliders[4].value)
	_face_changed()


## Every different drawing of the part in the cast, as buttons: a click puts it on this face.
func _build_styles() -> void:
	for child: Node in _style_grid.get_children():
		child.queue_free()
	if selected == null:
		return
	var seen: Dictionary = {}
	var shown: int = 0
	for data: CastCharacterData in cast:
		var id: String = String(data.id)
		if not _atlas_cache.has(id):
			var path: String = ProjectSettings.globalize_path(CharacterFixes.face_path(id))
			var img: Image = Image.load_from_file(path) if FileAccess.file_exists(path) else null
			if img != null:
				img.convert(Image.FORMAT_RGBA8)
				if img.get_width() != 1024:
					img.resize(1024, 1024)
			_atlas_cache[id] = img
		var atlas: Image = _atlas_cache[id]
		if atlas == null or not FaceParts.has_part(atlas, _part):
			continue
		var k: String = FaceParts.key(atlas, _part)
		if seen.has(k):
			seen[k].tooltip_text += ", " + tr(data.display_name)
			continue
		var b := TextureButton.new()
		b.texture_normal = ImageTexture.create_from_image(FaceParts.thumbnail(atlas, _part, _canvas.skin, 80))
		b.tooltip_text = "From " + tr(data.display_name)
		b.custom_minimum_size = Vector2(80, 80)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		var from: Image = atlas
		var from_name: String = tr(data.display_name)
		b.pressed.connect(func() -> void: _use_style(from, from_name))
		_style_grid.add_child(b)
		seen[k] = b
		shown += 1
	_style_note.text = "%d %s styles in the cast. Click one to use it here (it adds the part if this face has none)." % [shown, _part.to_lower()]


func _use_style(from: Image, from_name: String) -> void:
	_settle_part()
	_push_undo()
	FaceParts.copy_part(_canvas.atlas, from, _part)
	_load_flag_check()
	_face_changed()
	_say("The %s from %s (not saved yet; Undo takes it back)." % [_part.to_lower(), from_name])


func _choose_cell(i: int) -> void:
	_canvas.cell = i
	_canvas.queue_redraw()
	set_expression(int(CELL_EXPRESSION.get(i, 0)) as MarketCharacter.FaceExpression)


func _choose_tool(t: FaceCanvas.Tool) -> void:
	_canvas.tool = t
	for i: int in _tool_buttons.size():
		_light_up(_tool_buttons[i], i == int(t))


func _load_face() -> void:
	if selected == null or _canvas == null:
		return
	var path: String = ProjectSettings.globalize_path(CharacterFixes.face_path(String(selected.id)))
	var image: Image = Image.load_from_file(path) if FileAccess.file_exists(path) else null
	if image == null:
		image = Image.create_empty(1024, 1024, false, Image.FORMAT_RGBA8)
	_canvas.setup(image)
	_undo.clear()
	_load_flag_check()
	if _copy_from.item_count == 0:
		for data: CastCharacterData in cast:
			_copy_from.add_item("%s  (%s)" % [tr(data.display_name), String(data.id)])
			_copy_from.set_item_metadata(_copy_from.item_count - 1, String(data.id))
	_choose_cell(_canvas.cell)
	_part_shots.clear()
	if _style_grid != null:
		_set_part_sliders(0.0, 0.0, 1.0)
		_spacing_row.visible = FaceParts.mirrored(_part)
		_build_styles()
	_face_dirty = false


func _push_undo() -> void:
	_undo.append(_canvas.atlas.duplicate() as Image)
	if _undo.size() > UNDO_LIMIT:
		_undo.pop_front()


func _undo_face() -> void:
	if _undo.is_empty():
		return
	_part_shots.clear()
	_set_part_sliders(0.0, 0.0, 1.0)
	_canvas.setup(_undo.pop_back())
	_face_changed()


func _face_changed() -> void:
	_canvas.texture.update(_canvas.atlas)
	_canvas.queue_redraw()
	_face_dirty = true
	_preview_face()


func _preview_face() -> void:
	if character == null:
		return
	for face: MeshInstance3D in character._faces:
		var material := face.get_active_material(0) as ShaderMaterial
		if material != null and material.shader == ToonMaterials.FACE_LAYERS_SHADER:
			material.set_shader_parameter(&"atlas", _canvas.texture)


func _set_wide_eyes(on: bool) -> void:
	if _syncing or _canvas.atlas == null:
		return
	_push_undo()
	var scale: int = _canvas.cell_size() / 256
	var r := Rect2i(WIDE_EYES_FLAG.position * scale, WIDE_EYES_FLAG.size * scale)
	_canvas.atlas.fill_rect(r, Color(1, 1, 1, 1) if on else Color(0, 0, 0, 0))
	_face_changed()


func _copy_face(whole: bool) -> void:
	_settle_part()
	var from_id: String = str(_copy_from.get_item_metadata(_copy_from.selected)) if _copy_from.selected >= 0 else ""
	var path: String = ProjectSettings.globalize_path(CharacterFixes.face_path(from_id))
	if from_id.is_empty() or not FileAccess.file_exists(path):
		_say("%s has no painted face to copy." % from_id)
		return
	var other: Image = Image.load_from_file(path)
	other.convert(Image.FORMAT_RGBA8)
	if other.get_size() != _canvas.atlas.get_size():
		other.resize(_canvas.atlas.get_width(), _canvas.atlas.get_height())
	_push_undo()
	if whole:
		_canvas.atlas.copy_from(other)
	else:
		var c: int = _canvas.cell_size()
		var at: Vector2i = _canvas.cell_origin(_canvas.cell)
		_canvas.atlas.blit_rect(other, Rect2i(at, Vector2i(c, c)), at)
	_load_flag_check()
	_face_changed()
	_say("Copied %s from %s (not saved yet)." % ["the whole face" if whole else FACE_CELLS[_canvas.cell], from_id])


func _load_flag_check() -> void:
	_syncing = true
	var scale: int = _canvas.cell_size() / 256
	_wide_eyes.button_pressed = _canvas.atlas.get_pixelv((WIDE_EYES_FLAG.position + Vector2i(8, 4)) * scale).a > 0.5
	_syncing = false


func _save_face() -> void:
	if selected == null:
		return
	var id: String = String(selected.id)
	var path: String = ProjectSettings.globalize_path(CharacterFixes.face_path(id))
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, _backup_folder(id).path_join("face_%s.before_%s.png" % [id, _stamp()]))
	_settle_part()
	var err: Error = _canvas.atlas.save_png(path)
	_atlas_cache[id] = _canvas.atlas.duplicate()
	_face_dirty = err != OK
	_say("Saved %s's face (the old one is in art_source/characters/%s/work)." % [id, id] if err == OK else "Could not save: %s" % error_string(err))


# ---------------------------------------------------------------- animation

func _build_animation_tab() -> Control:
	var parts: Array = _scrolled("Animation")
	var box: VBoxContainer = parts[1]
	var help: Label = UiStyle.label("", 9, UiStyle.MUTED)
	help.text = "Play a clip in View (or below), pick a bone, then turn it or change how much it moves. The bone you pick shows yellow."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(help)
	var clips := _flow()
	for clip_name: StringName in [&"idle", &"walk", &"wave", &"buy", &"look", &"sit", &"special"]:
		var n: StringName = clip_name
		clips.add_child(_small_button(String(n).capitalize(), func() -> void:
			if animations.has(String(n)):
				play_animation(n)))
	box.add_child(clips)
	_clip_label = UiStyle.title("", 12)
	box.add_child(_clip_label)
	_clip_speed = _slider(0.25, 2.0, 0.05, 1.0)
	box.add_child(_slider_row("Clip speed", _clip_speed, func(v: float) -> void:
		if _syncing or fix == null:
			return
		fix.set_speed(String(animation), v)
		_apply_fix()))
	_bone_tree = Tree.new()
	_bone_tree.hide_root = true
	_bone_tree.custom_minimum_size = Vector2(0, 200)
	_bone_tree.allow_search = false
	_style_tree(_bone_tree)
	_bone_tree.item_selected.connect(func() -> void:
		var item: TreeItem = _bone_tree.get_selected()
		_bone = item.get_text(0) if item != null else ""
		_sync_animation_controls())
	box.add_child(_bone_tree)
	for entry: Array in [["Turn X", -90.0, 90.0, 1.0], ["Turn Y", -90.0, 90.0, 1.0], ["Turn Z", -90.0, 90.0, 1.0], ["Its motion", 0.0, 2.0, 0.05]]:
		var s: HSlider = _slider(entry[1], entry[2], entry[3], 1.0 if entry[0] == "Its motion" else 0.0)
		_bone_sliders.append(s)
		box.add_child(_slider_row(entry[0], s, func(_v: float) -> void: _bone_changed(), "%.0f°" if entry[0] != "Its motion" else "%.2fx"))
	_anim_mirror = CheckBox.new()
	_anim_mirror.text = "Mirror to the other side (.l / .r)"
	_anim_mirror.button_pressed = true
	box.add_child(_anim_mirror)
	var edit := _flow()
	edit.add_child(_small_button("Reset bone", func() -> void:
		_syncing = true
		for i: int in 3:
			_bone_sliders[i].value = 0.0
		_bone_sliders[3].value = 1.0
		_syncing = false
		_bone_changed()))
	edit.add_child(_small_button("Reset clip", func() -> void:
		if fix != null:
			fix.clips.erase(String(animation))
			_apply_fix()
			_sync_animation_controls()))
	edit.add_child(_small_button("Save animation", _save_animation_fix))
	box.add_child(edit)
	return parts[0]


func _load_animation_fix() -> void:
	if selected == null:
		return
	fix = CharacterFixes.animation_fix(String(selected.id))
	var saved: CharacterAnimationFix = fix
	fix = CharacterAnimationFix.new()
	if saved != null:
		fix.clips = saved.clips.duplicate(true)  # (edited here; the saved one stays as it is until Save)
	fix.id = selected.id
	_bone_tree.clear()
	var skeleton: Skeleton3D = _skeleton()
	if skeleton != null:
		var root: TreeItem = _bone_tree.create_item()
		var items: Dictionary = {}
		for b: int in skeleton.get_bone_count():
			var parent: int = skeleton.get_bone_parent(b)
			var item: TreeItem = _bone_tree.create_item(items.get(parent, root))
			item.set_text(0, skeleton.get_bone_name(b))
			items[b] = item
	_bone = ""
	_sync_animation_controls()


func _sync_animation_controls() -> void:
	if _clip_label == null or fix == null:
		return
	_syncing = true
	_clip_label.text = "Clip: %s%s" % [String(animation), "  ·  bone: " + _bone if not _bone.is_empty() else ""]
	_clip_speed.value = fix.speed(String(animation))
	var b: Dictionary = fix.bone(String(animation), _bone)
	var offset: Vector3 = b.get("offset", Vector3.ZERO)
	_bone_sliders[0].value = offset.x
	_bone_sliders[1].value = offset.y
	_bone_sliders[2].value = offset.z
	_bone_sliders[3].value = float(b.get("amount", 1.0))
	_syncing = false


static func partner(bone_name: String) -> String:
	for pair: Array in [[".l", ".r"], [".r", ".l"], [".L", ".R"], [".R", ".L"], ["_l", "_r"], ["_r", "_l"]]:
		if bone_name.ends_with(pair[0]):
			return bone_name.trim_suffix(pair[0]) + pair[1]
	return ""


func _bone_changed() -> void:
	if _syncing or fix == null or _bone.is_empty():
		return
	var offset := Vector3(_bone_sliders[0].value, _bone_sliders[1].value, _bone_sliders[2].value)
	var amount: float = _bone_sliders[3].value
	fix.set_bone(String(animation), _bone, offset, amount)
	var other: String = partner(_bone)
	if _anim_mirror.button_pressed and not other.is_empty():
		fix.set_bone(String(animation), other, Vector3(offset.x, -offset.y, -offset.z), amount)
	_apply_fix()


func _apply_fix() -> void:
	_anim_dirty = true
	if character != null:
		CharacterFixes.apply_animation_fix(character.player, _skeleton(), fix)


func _save_animation_fix() -> void:
	if fix == null or selected == null:
		return
	var path: String = CharacterFixes.animation_fix_path(String(selected.id))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CharacterFixes.ANIMATION_FIXES))
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path),
			_backup_folder(String(selected.id)).path_join("animation_fix.before_%s.tres" % _stamp()))
	var err: Error = ResourceSaver.save(fix, path)
	if err == OK:
		var saved: CharacterAnimationFix = CharacterAnimationFix.new()
		saved.id = fix.id
		saved.clips = fix.clips.duplicate(true)
		saved.take_over_path(path)  # (the game's next load gets this one)
	_anim_dirty = err != OK
	_say("Saved %s's animation fixes." % String(selected.id) if err == OK else "Could not save: %s" % error_string(err))


# ---------------------------------------------------------------- rig

func _build_rig_tab() -> Control:
	var parts: Array = _scrolled("Rig")
	var box: VBoxContainer = parts[1]
	var help: Label = UiStyle.label("", 9, UiStyle.MUTED)
	help.text = "The character stands in its rest pose. Drag a dot to where that joint really is (turn the camera with the right button to check from the side). Then Re-rig: Blender moves the joints and makes the skin weights again."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(help)
	var guide: Label = UiStyle.label("", 9)
	guide.text = "Each dot is where that bone turns:\n  head: top of the neck, just under the chin (not the middle of the head)\n  chest: middle of the back   ·   hips: the belt\n  upperarm: the shoulder   ·   lowerarm: the elbow   ·   wrist / hand: the wrist, the palm\n  upperleg: the hip joint   ·   lowerleg: the knee   ·   foot: the ankle   ·   toes: the ball of the foot"
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(guide)
	_rig_mirror = CheckBox.new()
	_rig_mirror.text = "Mirror: move the other side too"
	_rig_mirror.button_pressed = true
	box.add_child(_rig_mirror)
	var views := _flow()
	views.add_child(_small_button("Front", func() -> void: set_view(VIEW_FRONT)))
	views.add_child(_small_button("Side", func() -> void: set_view(Vector3(90.0, 6.0, 0.0))))
	views.add_child(_small_button("Back", func() -> void: set_view(Vector3(180.0, 10.0, 0.0))))
	views.add_child(_small_button("Reset joints", func() -> void:
		joints = _rest_joints.duplicate()
		_place_dots()
		_say("Joints back where the model has them.")))
	box.add_child(views)
	box.add_child(_heading("Owner brush"))
	var owner_help: Label = UiStyle.label("", 9, UiStyle.MUTED)
	owner_help.text = "On: a left click on the body paints a ball; the skin inside moves with the chosen bone (e.g. long hair with the chest, not the arm)."
	owner_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(owner_help)
	_owner_mode = CheckBox.new()
	_owner_mode.text = "Paint owner balls"
	box.add_child(_owner_mode)
	_owner_bone = OptionButton.new()
	box.add_child(_row("Bone", _owner_bone, 50))
	_owner_radius = _slider(0.01, 0.15, 0.005, 0.04)
	box.add_child(_slider_row("Ball size", _owner_radius, func(_v: float) -> void: pass, "%.3f m"))
	var balls := _flow()
	balls.add_child(_small_button("Undo ball", func() -> void:
		if not owners.is_empty():
			owners.pop_back()
			_place_owner_balls()))
	balls.add_child(_small_button("Clear balls", func() -> void:
		owners.clear()
		_place_owner_balls()))
	box.add_child(balls)
	box.add_child(_heading("Re-rig"))
	_weights_pick = OptionButton.new()
	_weights_pick.add_item("Make the skin weights again (auto)")
	_weights_pick.add_item("Keep the skin weights (move joints only)")
	box.add_child(_weights_pick)
	_hair_locks = CheckBox.new()
	_hair_locks.text = "Long hair follows the body, not the arms (front and back: braids, long locks)"
	_hair_locks.tooltip_text = "Hair-coloured parts hanging below the neck, in front or down the back, move with the chest, not the arms"
	box.add_child(_hair_locks)
	var go := _flow()
	var apply: Button = _small_button("Apply: re-rig in Blender", _rerig)
	apply.tooltip_text = "Saves the joints and balls, then rebuilds the model with them (about half a minute)"
	go.add_child(apply)
	var only_save: Button = _small_button("Only save (no re-rig yet)", func() -> void: _save_rig())
	only_save.tooltip_text = "Keeps the joints and balls for later; the model and its animations do not change"
	go.add_child(only_save)
	box.add_child(go)
	return parts[0]


func _build_overlay() -> void:
	_overlay_mesh = ImmediateMesh.new()
	_overlay = MeshInstance3D.new()
	_overlay.name = "BoneOverlay"
	_overlay.mesh = _overlay_mesh
	_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var line := StandardMaterial3D.new()
	line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.no_depth_test = true
	line.vertex_color_use_as_albedo = true
	line.render_priority = 10
	_overlay.material_override = line
	add_child(_overlay)
	_dot_material = StandardMaterial3D.new()
	_dot_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dot_material.no_depth_test = true
	_dot_material.albedo_color = Color(0.35, 0.85, 1.0)
	_dot_material.render_priority = 11
	_pick_material = _dot_material.duplicate() as StandardMaterial3D
	_pick_material.albedo_color = Color(1.0, 0.85, 0.2)


func _model_to_world(p: Vector3) -> Vector3:
	return character.model.global_transform * p


func _world_to_model(p: Vector3) -> Vector3:
	return character.model.global_transform.affine_inverse() * p


func _load_rig() -> void:
	for dot: MeshInstance3D in _joint_dots.values():
		dot.queue_free()
	_joint_dots.clear()
	joints.clear()
	_rest_joints.clear()
	owners.clear()
	_picked_joint = ""
	var skeleton: Skeleton3D = _skeleton()
	_owner_bone.clear()
	if skeleton == null:
		_place_owner_balls()
		return
	for b: int in skeleton.get_bone_count():
		var bone_name: String = skeleton.get_bone_name(b)
		var at: Vector3 = _world_to_model(skeleton.global_transform * skeleton.get_bone_global_rest(b).origin)
		_rest_joints[bone_name] = at
		_owner_bone.add_item(bone_name)
		var dot := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.012 * selected.height_m
		sphere.height = sphere.radius * 2.0
		dot.mesh = sphere
		dot.material_override = _dot_material
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)
		_joint_dots[bone_name] = dot
	joints = _rest_joints.duplicate()
	var _pending_joints: Dictionary = {}
	_hair_locks.button_pressed = false
	var path: String = ProjectSettings.globalize_path("res://art_source/characters/%s/rig_fix.json" % String(selected.id))
	if FileAccess.file_exists(path):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if saved is Dictionary:
			for o: Variant in (saved as Dictionary).get("owners", []):
				var d: Dictionary = o
				var at: Array = d.get("at", [0, 0, 0])
				owners.append({"bone": str(d.get("bone", "")), "at": Vector3(at[0], at[1], at[2]), "radius": float(d.get("radius", 0.04))})
			_weights_pick.select(1 if str((saved as Dictionary).get("weights", "auto")) == "keep" else 0)
			_hair_locks.button_pressed = bool((saved as Dictionary).get("hair_locks", false))
			var saved_joints: Dictionary = (saved as Dictionary).get("joints", {})
			for bone_name: String in saved_joints:  # (saved but maybe not applied yet: shown where they were left)
				var at: Array = saved_joints[bone_name]
				if joints.has(bone_name) or _rest_joints.has(bone_name):
					_pending_joints[bone_name] = Vector3(at[0], at[1], at[2])
	for bone_name: String in _pending_joints:
		joints[bone_name] = _pending_joints[bone_name]
	if _joints_moved() > 0:
		_say("%d saved joints are not applied to the model yet (Apply: re-rig in Blender)." % _joints_moved())
	_place_dots()
	_place_owner_balls()


func _place_dots() -> void:
	if character == null:
		return
	for bone_name: String in _joint_dots:
		var dot: MeshInstance3D = _joint_dots[bone_name]
		dot.global_position = _model_to_world(joints[bone_name])
		dot.material_override = _pick_material if bone_name == _picked_joint else _dot_material
		dot.visible = workshop == Workshop.RIG


func _place_owner_balls() -> void:
	for ball: MeshInstance3D in _owner_balls:
		ball.queue_free()
	_owner_balls.clear()
	if character == null:
		return
	for o: Dictionary in owners:
		var ball := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = float(o["radius"]) * character.model.global_transform.basis.get_scale().x
		sphere.height = sphere.radius * 2.0
		ball.mesh = sphere
		var shade := StandardMaterial3D.new()
		shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shade.albedo_color = Color.from_hsv(fposmod(float(String(o["bone"]).hash() % 360) / 360.0, 1.0), 0.6, 1.0, 0.45)
		ball.material_override = shade
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ball)
		ball.global_position = _model_to_world(o["at"])
		ball.visible = workshop == Workshop.RIG
		_owner_balls.append(ball)


func _draw_overlay() -> void:
	_overlay_mesh.clear_surfaces()
	if character == null or workshop not in [Workshop.ANIMATION, Workshop.RIG]:
		return
	var skeleton: Skeleton3D = _skeleton()
	if skeleton == null or skeleton.get_bone_count() < 2:
		return
	_overlay_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for b: int in skeleton.get_bone_count():
		var parent: int = skeleton.get_bone_parent(b)
		if parent < 0:
			continue
		var bone_name: String = skeleton.get_bone_name(b)
		var a: Vector3
		var c: Vector3
		if workshop == Workshop.RIG:
			a = _model_to_world(joints[skeleton.get_bone_name(parent)])
			c = _model_to_world(joints[bone_name])
		else:
			a = skeleton.global_transform * skeleton.get_bone_global_pose(parent).origin
			c = skeleton.global_transform * skeleton.get_bone_global_pose(b).origin
		var picked: bool = bone_name == _bone or bone_name == _picked_joint
		var colour := Color(1.0, 0.85, 0.2) if picked else Color(0.35, 0.85, 1.0, 0.9)
		_overlay_mesh.surface_set_color(colour)
		_overlay_mesh.surface_add_vertex(a)
		_overlay_mesh.surface_set_color(colour)
		_overlay_mesh.surface_add_vertex(c)
	_overlay_mesh.surface_end()


func _nearest_joint(screen: Vector2) -> String:
	var best: String = ""
	var best_d: float = JOINT_PICK_PIXELS
	for bone_name: String in joints:
		var world: Vector3 = _model_to_world(joints[bone_name])
		if camera.is_position_behind(world):
			continue
		var d: float = camera.unproject_position(world).distance_to(screen)
		if d < best_d:
			best_d = d
			best = bone_name
	return best


## Where the mouse ray meets the body (model space), INF when it misses.
func _hit_body(screen: Vector2) -> Vector3:
	var origin: Vector3 = camera.project_ray_origin(screen)
	var direction: Vector3 = camera.project_ray_normal(screen)
	var best: Vector3 = Vector3.INF
	var best_d: float = INF
	for node: Node in character.model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if character._faces.has(mi) or mi.mesh == null:
			continue
		var tri: TriangleMesh = mi.mesh.generate_triangle_mesh()
		var inv: Transform3D = mi.global_transform.affine_inverse()
		var hit: Dictionary = tri.intersect_ray(inv * origin, (inv.basis * direction).normalized())
		if hit.is_empty():
			continue
		var world: Vector3 = mi.global_transform * (hit["position"] as Vector3)
		var d: float = world.distance_to(origin)
		if d < best_d:
			best_d = d
			best = world
	return _world_to_model(best) if best != Vector3.INF else Vector3.INF


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if workshop == Workshop.RIG and character != null and button != null and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		if _owner_mode.button_pressed:
			var at: Vector3 = _hit_body(button.position)
			if at != Vector3.INF and _owner_bone.selected >= 0:
				var scale: float = character.model.global_transform.basis.get_scale().x
				owners.append({"bone": _owner_bone.get_item_text(_owner_bone.selected), "at": at, "radius": _owner_radius.value / scale})
				_place_owner_balls()
				get_viewport().set_input_as_handled()
				return
		else:
			var bone_name: String = _nearest_joint(button.position)
			if not bone_name.is_empty():
				_picked_joint = bone_name
				_dragging_joint = true
				var item: int = -1
				for i: int in _owner_bone.item_count:
					if _owner_bone.get_item_text(i) == bone_name:
						item = i
				if item >= 0:
					_owner_bone.select(item)
				_place_dots()
				_say("%s at %s" % [bone_name, _fmt(joints[bone_name])])
				get_viewport().set_input_as_handled()
				return
	super._unhandled_input(event)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F5:
		reload_from_file()
		get_viewport().set_input_as_handled()
		return
	if key != null and key.pressed and not key.echo and key.keycode == KEY_Z and (key.ctrl_pressed or key.meta_pressed):
		if workshop == Workshop.FACE:
			_undo_face()
			get_viewport().set_input_as_handled()
			return
	if _dragging_joint:
		var button := event as InputEventMouseButton
		if button != null and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
			_dragging_joint = false
			get_viewport().set_input_as_handled()
			return
		var motion := event as InputEventMouseMotion
		if motion != null:
			_drag_joint(motion.position)
			get_viewport().set_input_as_handled()
			return
	super._input(event)


## Moves the picked joint along the plane facing the camera through it (and its mirror twin across the middle).
func _drag_joint(screen: Vector2) -> void:
	var world: Vector3 = _model_to_world(joints[_picked_joint])
	var plane := Plane(-camera.global_transform.basis.z, world)
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if hit == null:
		return
	var at: Vector3 = _world_to_model(hit as Vector3)
	joints[_picked_joint] = at
	var other: String = partner(_picked_joint)
	if _rig_mirror.button_pressed and joints.has(other):
		joints[other] = Vector3(-at.x, at.y, at.z)
	_place_dots()
	_say("%s at %s (moved %.1f cm)" % [_picked_joint, _fmt(at), (at - (_rest_joints[_picked_joint] as Vector3)).length() * 100.0])


## How many joints are away from where the model has them.
func _joints_moved() -> int:
	var n: int = 0
	for bone_name: String in joints:
		if (joints[bone_name] as Vector3).distance_to(_rest_joints.get(bone_name, joints[bone_name])) > 0.0005:
			n += 1
	return n


static func _fmt(v: Vector3) -> String:
	return "(%.3f, %.3f, %.3f)" % [v.x, v.y, v.z]


## Writes art_source/characters/<id>/rig_fix.json (the joints that moved, the owner balls, the weights choice).
func _save_rig() -> bool:
	if selected == null:
		return false
	var moved: Dictionary = {}
	for bone_name: String in joints:
		var at: Vector3 = joints[bone_name]
		if at.distance_to(_rest_joints[bone_name]) > 0.0005:
			moved[bone_name] = [at.x, at.y, at.z]
	var balls: Array = []
	for o: Dictionary in owners:
		var at: Vector3 = o["at"]
		balls.append({"bone": o["bone"], "at": [at.x, at.y, at.z], "radius": o["radius"]})
	var out: Dictionary = {"joints": moved, "weights": "keep" if _weights_pick.selected == 1 else "auto", "owners": balls,
		"hair_locks": _hair_locks.button_pressed}
	if _card_size != null and (not is_equal_approx(_card_size.value, 1.0) or not is_zero_approx(_card_up.value)
			or not is_zero_approx(_card_side.value)):
		out["face_card"] = {"scale": _card_size.value, "up": _card_up.value, "side": _card_side.value}  # (used once by the re-rig)
	var folder: String = ProjectSettings.globalize_path("res://art_source/characters/%s" % String(selected.id))
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join("rig_fix.json"), FileAccess.WRITE)
	if file == null:
		_say("Could not write the rig fix.")
		return false
	file.store_string(JSON.stringify(out, "  "))
	file.close()
	_say("Saved the rig fix: %d joints moved, %d owner balls." % [moved.size(), balls.size()])
	return true


static func blender_path() -> String:
	for p: String in BLENDER_PATHS:
		if FileAccess.file_exists(p):
			return p
	return ""


func _rerig() -> void:
	if _rerig_pid > 0:
		_say("A re-rig is already running.")
		return
	if not _save_rig():
		return
	var blender: String = blender_path()
	if blender.is_empty():
		_say("Blender was not found (looked in %s)." % ", ".join(BLENDER_PATHS))
		return
	_rerig_id = String(selected.id)
	var script: String = ProjectSettings.globalize_path("res://tools/blender/rerig_character.py")
	_rerig_model_time = FileAccess.get_modified_time(ProjectSettings.globalize_path(selected.model.resource_path))
	_rerig_pid = OS.create_process(blender, ["-b", "--factory-startup", "--python", script, "--", _rerig_id])
	_say("Re-rigging %s in Blender… (about half a minute)" % _rerig_id if _rerig_pid > 0 else "Could not start Blender.")


## Shows the re-rigged model straight from its new file (the editor imports it again when it gets the focus).
func _rerig_finished() -> void:
	if _card_size != null:  # (the card is now that size: the sliders start again from it)
		_card_size.value = 1.0
		_card_up.value = 0.0
		_card_side.value = 0.0
	for d: CastCharacterData in cast:
		if String(d.id) == _rerig_id and FileAccess.get_modified_time(ProjectSettings.globalize_path(d.model.resource_path)) == _rerig_model_time:
			_say("The re-rig of %s failed (the model did not change). Run it in a terminal to see why:\nblender -b --factory-startup --python tools/blender/rerig_character.py -- %s" % [_rerig_id, _rerig_id])
			return
	for d: CastCharacterData in cast:
		if String(d.id) == _rerig_id:
			if reload_from_file(d):
				_say("Re-rigged %s. The old model is in art_source/characters/%s/work. Click into the Godot editor so it imports the new file." % [_rerig_id, _rerig_id])


## Reload (F5, the Reload button): the shown character again from its files on disk: its model (read straight from
## the .glb, so a re-rig or a change made outside shows without restarting), its face and its animation fixes.
func reload_from_file(data: CastCharacterData = null) -> bool:
	data = data if data != null else selected
	if data == null or data.model == null:
		return false
	var path: String = data.model.resource_path
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err: Error = doc.append_from_file(ProjectSettings.globalize_path(path), state)
	if err != OK:
		_say("Could not read %s (%s)." % [path, error_string(err)])
		return false
	var root: Node = doc.generate_scene(state)
	for n: Node in root.find_children("*", "", true, false):
		n.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	scene.take_over_path(path)
	data.model = scene
	var fix_path: String = CharacterFixes.animation_fix_path(String(data.id))
	if ResourceLoader.exists(fix_path):
		ResourceLoader.load(fix_path, "", ResourceLoader.CACHE_MODE_REPLACE)
	_face_dirty = false
	_anim_dirty = false
	show_character(data)
	_say("Reloaded %s from its files." % String(data.id))
	return true

## Checks the layout from a synced copy (never the main folder while the editor is open), nothing saved:
##   godot --path <copy> res://src/features/lookdev/studio/character_studio.tscn -- --studio-demo=<folder> [--viewer-id=c01_hana]
## shows each workshop with a little done in it, saves <folder>/studio_<n>_<workshop>.png and quits.
func _demo(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var id: String = _argument("--viewer-id=")
	for data: CastCharacterData in cast:
		if String(data.id) == id:
			show_character(data)
	var steps: Array[Array] = [
		["face", func() -> void:
			_tabs.current_tab = Workshop.FACE
			_cell_pick.select(4)
			_choose_cell(4)
			set_view(VIEW_FACE)],
		["parts", func() -> void:
			_tabs.current_tab = Workshop.FACE
			_part_pick.select(0)
			_choose_part("Eyes")
			_part_sliders[1].value = 0.04
			_part_sliders[2].value = 1.15],
		["animation", func() -> void:
			_tabs.current_tab = Workshop.ANIMATION
			play_animation(&"walk")
			set_view(VIEW_RESET)
			var item: TreeItem = _bone_tree.get_root()
			while item != null and item.get_text(0) != "upperarm.l":
				item = item.get_next_in_tree()
			if item != null:
				item.select(0)
			_bone_sliders[2].value = 30.0],
		["rig", func() -> void:
			_tabs.current_tab = Workshop.RIG
			if joints.has("lowerarm.l"):
				_picked_joint = "lowerarm.l"
				joints["lowerarm.l"] = (joints["lowerarm.l"] as Vector3) + Vector3(0.0, -0.05, 0.0)
				_place_dots()],
	]
	for n: int in steps.size():
		(steps[n][1] as Callable).call()
		for i: int in 45:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path: String = folder.path_join("studio_%d_%s.png" % [n + 1, steps[n][0]])
		get_viewport().get_texture().get_image().save_png(path)
		print("captured ", path)
	get_tree().quit()
