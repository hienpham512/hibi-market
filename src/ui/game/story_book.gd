class_name StoryBook
extends CanvasLayer
## D497 (the owner: "the character story like a book, with pages that open to the next page"): a cast member's story
## as a small book over the game, in the spirit of the cozy games' journals: an indigo cloth cover with gold edges, two
## cream washi pages either side of a shaded spine. The first spread: their portrait, name and hearts, and the contents
## (each chapter, opened or how many hearts it needs: a tap goes there); then one spread a chapter: its number, a small
## ornament and the things they love on the left, the story on the right (a chapter not open yet: the hearts it
## needs). The page turns (it folds at the spine) with the corner arrows, ← →, or a ribbon bookmark on the right edge.
## ✕, Esc or a click outside closes. A view only: it is given what to show.

signal closed

const PAGE: Vector2 = Vector2(330, 430)  # one page
const INK: Color = Color("4a3520")
const INK_SOFT: Color = Color("7a5a3a")
const PAPER: Color = Color("f4ead2")
const CLOTH: Color = Color("27305a")
const GOLD: Color = Color("d9b56a")
const TURN_SECONDS: float = 0.32

## What to show: name, portrait (Texture2D), hearts (int, out of 10 shown), likes (Array of item ids), chapters:
## [[number, text (translated) or "", hearts needed, open: bool]].
var who_name: String = ""
var portrait: Texture2D
var hearts: int = 0
var likes: Array = []
var chapters: Array = []  # [number, text, hearts, opened, (title: D594)]
## D594: the town's own story (the chapters' book): no hearts on the title page; `book_title` over its contents.
var book_title: String = ""
var start_at: int = 0  # 0: the contents; n: chapter n

var _spread: int = 0
var _book: Control
var _holder: Control
var _left: Control
var _right: Control
var _turning: bool = false
var _prev: Button
var _next: Button
var _ribbons: VBoxContainer


func _ready() -> void:
	layer = 37
	set_meta(&"fits_itself", true)  # (D1212: a full screen sized by itself: ModalFit leaves it be)
	ModalGate.join(self)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.08, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# (D1011, the owner: "a pop-up closes only with its close button or Esc, not a click outside": the shade only
	# blocks the world)
	add_child(shade)
	_holder = Control.new()  # (fitted to the screen; the book inside it opens with its own small animation)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_book = Control.new()
	_book.custom_minimum_size = Vector2(PAGE.x * 2.0 + 36.0, PAGE.y + 36.0)
	_book.size = _book.custom_minimum_size
	_book.mouse_filter = Control.MOUSE_FILTER_STOP
	_holder.add_child(_book)
	var cover := _Cover.new()  # (the cloth, the gold edge, the pages and the spine are drawn)
	cover.size = _book.size
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_child(cover)
	_left = Control.new()
	_left.position = Vector2(18, 18)
	_left.size = PAGE
	_left.clip_contents = true
	_book.add_child(_left)
	_right = Control.new()
	_right.position = Vector2(18 + PAGE.x, 18)
	_right.size = PAGE
	_right.clip_contents = true
	_book.add_child(_right)
	_prev = _corner_button("‹", Vector2(30, PAGE.y - 14), func() -> void: turn(-1))
	_next = _corner_button("›", Vector2(PAGE.x * 2.0 - 26, PAGE.y - 14), func() -> void: turn(1))
	_ribbons = VBoxContainer.new()  # (one ribbon a chapter, on the right edge)
	_ribbons.add_theme_constant_override(&"separation", 6)
	_ribbons.position = Vector2(PAGE.x * 2.0 + 30.0, 40)
	_book.add_child(_ribbons)
	var x: Button = Icons.round_button("close", GameLanguage.t("Close (Esc)"), 32.0)
	x.position = Vector2(PAGE.x * 2.0 + 20.0, -14)
	x.pressed.connect(close)
	_book.add_child(x)
	_spread = clampi(start_at, 0, chapters.size())
	_fill()
	get_viewport().size_changed.connect(_place)
	_place()
	if not UiMotion.is_reduced():  # (it opens: a soft fade and a little growth)
		_book.pivot_offset = _book.size * 0.5
		_book.scale = Vector2.ONE * 0.94
		_book.modulate.a = 0.0
		var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(_book, ^"scale", Vector2.ONE, 0.28)
		t.tween_property(_book, ^"modulate:a", 1.0, 0.2)


func _place() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var k: float = minf(1.25, minf((vp.x - 120.0) / (_book.size.x + 60.0), (vp.y - 60.0) / _book.size.y))
	_holder.scale = Vector2.ONE * k
	_holder.position = (vp - _book.size * k) * 0.5 - Vector2(20.0 * k, 0)


## One page turned (+1 forward, -1 back) or a jump to spread `to`, with the page folding at the spine.
func turn(step: int, to: int = -1) -> void:
	var target: int = to if to >= 0 else _spread + step
	if _turning or target < 0 or target > chapters.size() or target == _spread:
		return
	var forward: bool = target > _spread
	if UiMotion.is_reduced():
		_spread = target
		_fill()
		return
	_turning = true
	var page: Control = _right if forward else _left
	var leaf := _Leaf.new()  # (the turning page: it narrows into the spine, the next spread shows, it opens out)
	leaf.size = PAGE
	leaf.position = page.position
	leaf.pivot_offset = Vector2(0.0 if forward else PAGE.x, 0.0)
	_book.add_child(leaf)
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(leaf, ^"scale:x", 0.0, TURN_SECONDS * 0.5).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_spread = target
		_fill()
		leaf.position = (_left if forward else _right).position
		leaf.pivot_offset = Vector2(PAGE.x if forward else 0.0, 0.0))
	t.tween_property(leaf, ^"scale:x", 1.0, TURN_SECONDS * 0.5).from(0.0).set_ease(Tween.EASE_OUT)
	t.tween_property(leaf, ^"modulate:a", 0.0, 0.08)
	t.tween_callback(func() -> void:
		leaf.queue_free()
		_turning = false)


## The two pages of the spread shown.
func _fill() -> void:
	for page: Control in [_left, _right]:
		for c: Node in page.get_children():
			c.queue_free()
	if _spread == 0:
		_fill_title()
	else:
		_fill_chapter(chapters[_spread - 1] as Array)
	_prev.visible = _spread > 0
	_next.visible = _spread < chapters.size()
	for c: Node in _ribbons.get_children():
		c.queue_free()
	# (D612, the owner: twelve chapters' ribbons ran off the book: "find a solution when there are many chapters"): the
	# ribbons share the book's height, smaller (and closer) as chapters are added, never past the bottom
	var count: int = chapters.size() + 1
	var room: float = PAGE.y - 40.0
	var gap: int = 6 if count <= 9 else 3
	var tall: float = clampf((room - gap * (count - 1)) / count, 18.0, 34.0)
	_ribbons.add_theme_constant_override(&"separation", gap)
	for i: int in count:
		var r := Button.new()
		r.text = "◆" if i == 0 else str(i)
		r.custom_minimum_size = Vector2(30, tall)
		r.focus_mode = Control.FOCUS_NONE
		r.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
		r.add_theme_font_size_override(&"font_size", 12 if tall >= 28.0 else 10)
		var chosen: bool = i == _spread
		var opened: bool = i == 0 or bool((chapters[i - 1] as Array)[3])
		for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color("c8402a") if chosen else (Color("8e3a2a") if opened else Color("5a4a44"))
			if state == &"hover":
				box.bg_color = box.bg_color.lightened(0.15)
			box.corner_radius_top_right = 8
			box.corner_radius_bottom_right = 8
			box.content_margin_left = 6
			box.content_margin_right = 4
			box.content_margin_top = 0  # (D612: as short as the room needs)
			box.content_margin_bottom = 0
			box.draw_center = state != &"focus"
			r.add_theme_stylebox_override(state, box)
		r.add_theme_color_override(&"font_color", Color("fbeed4") if opened else Color(1, 1, 1, 0.5))
		var go: int = i
		r.pressed.connect(func() -> void: turn(0, go))
		_ribbons.add_child(r)


func _fill_title() -> void:
	var col := _page_column(_left)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var pic := TextureRect.new()
	pic.texture = portrait
	pic.custom_minimum_size = Vector2(170, 170)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	col.add_child(_text(who_name, 22, INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	if hearts >= 0:  # (D594: the chapters' book has none)
		col.add_child(_text("♥".repeat(clampi(hearts, 0, 10)) + "♡".repeat(maxi(0, 10 - hearts)), 16, Color("c8402a"), false,
			HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_ornament())
	var right := _page_column(_right)
	right.add_child(_text(book_title if not book_title.is_empty() else GameLanguage.t("Story"), 20, INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	right.add_child(_ornament())
	var list: VBoxContainer = _scroll_in(right)  # (D618)
	for c: Array in chapters:
		var line := Button.new()
		line.flat = true
		line.alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.focus_mode = Control.FOCUS_NONE
		var opened: bool = bool(c[3])
		line.text = "%s %d   ·   %s" % [GameLanguage.t("Chapter"), int(c[0]),
			(String(c[4]) if c.size() > 4 else GameLanguage.t("Read")) if opened
			else (String(c[7]) if c.size() > 7 else GameLanguage.t("Opens at %d hearts") % int(c[2]))]
		# (D594: a chapter's title may be long; D658, the owner: "text truncated, it should wrap": on two lines, never cut)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_theme_font_override(&"font", UiStyle.BODY_FONT)
		line.add_theme_font_size_override(&"font_size", 13)
		for k: StringName in [&"font_color", &"font_focus_color", &"font_pressed_color"]:
			line.add_theme_color_override(k, INK if opened else Color(INK_SOFT, 0.6))
		line.add_theme_color_override(&"font_hover_color", Color("c8402a"))
		var go: int = int(c[0])
		line.pressed.connect(func() -> void: turn(0, go))
		list.add_child(line)


func _fill_chapter(c: Array) -> void:
	var opened: bool = bool(c[3])
	var col := _page_column(_left)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_text(GameLanguage.t("Chapter"), 16, INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_text("第%s章" % _kanji_number(int(c[0])), 44, INK, true, HORIZONTAL_ALIGNMENT_CENTER))  # (a lone 一 read as a dash)
	if c.size() > 4:  # (D594: the chapter's title)
		var title: Label = _text(String(c[4]), 18, INK, true, HORIZONTAL_ALIGNMENT_CENTER)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(title)
	col.add_child(_ornament())
	var things := HBoxContainer.new()
	things.alignment = BoxContainer.ALIGNMENT_CENTER
	things.add_theme_constant_override(&"separation", 10)
	if c.size() <= 4 and portrait != null:  # (D899: their portrait, painted in a brush circle)
		var enso := _Enso.new()
		enso.custom_minimum_size = Vector2(150, 150)
		enso.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var face := TextureRect.new()
		face.texture = portrait
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.set_anchors_preset(Control.PRESET_FULL_RECT)
		face.offset_left = 22
		face.offset_top = 22
		face.offset_right = -22
		face.offset_bottom = -22
		face.modulate = Color.WHITE if opened else Color(1, 1, 1, 0.35)
		enso.add_child(face)
		col.add_child(enso)
	if c.size() > 6:  # (D606: the chapter's people, their faces)
		var faces := HBoxContainer.new()
		faces.alignment = BoxContainer.ALIGNMENT_CENTER
		faces.add_theme_constant_override(&"separation", 6)
		for who: Variant in (c[5] as PackedStringArray).slice(0, 4):
			var f := TextureRect.new()
			f.texture = CustomerBook.portrait(StringName(String(who)))
			f.custom_minimum_size = Vector2(58, 58)
			f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			f.modulate = Color.WHITE if opened else Color(1, 1, 1, 0.35)
			faces.add_child(f)
		col.add_child(faces)
	var shown: Array = []  # (D609, the owner: "no outline icons in anyone's story book": full pictures only)
	for id: Variant in ((c[6] as PackedStringArray) if c.size() > 6 else PackedStringArray(likes)):
		if Icons.get_icon(String(id)) != null and not Icons.is_line(String(id)) and shown.size() < 4:
			shown.append(String(id))
	for id: Variant in shown:
		var p := TextureRect.new()
		p.texture = Icons.get_icon(String(id))
		p.custom_minimum_size = Vector2(54, 54)
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p.modulate = Color.WHITE if opened else Color(1, 1, 1, 0.35)
		things.add_child(p)
	col.add_child(things)
	var right := _page_column(_right)
	if opened:
		var inner: VBoxContainer = _scroll_in(right)
		if c.size() > 8 and not (c[8] as Array).is_empty():  # (D899: the chapter told as its people say it)
			for line: Variant in c[8]:
				inner.add_child(_said(String(line[0]), String(line[1]), String(line[2])))
			if c.size() > 9 and not String(c[9]).is_empty():
				inner.add_child(_ornament())
				var tasks: Label = _text(String(c[9]), 11, INK_SOFT, false, HORIZONTAL_ALIGNMENT_LEFT)
				tasks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				tasks.custom_minimum_size.x = PAGE.x - 70.0
				inner.add_child(tasks)
		else:
			if c.size() <= 4 and portrait != null:  # (D899: who tells it, small, over their story)
				inner.add_child(_said_head(portrait, who_name))
			inner.add_child(_drop_cap(String(c[1]), 15 if c.size() <= 4 else 12))
	elif c.size() > 7:  # (D606: a chapter not reached yet)
		right.alignment = BoxContainer.ALIGNMENT_CENTER
		right.add_child(_text("◇", 40, INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER))
		right.add_child(_text(String(c[7]), 15, INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		right.alignment = BoxContainer.ALIGNMENT_CENTER
		right.add_child(_text("♡", 48, Color("c8402a"), false, HORIZONTAL_ALIGNMENT_CENTER))
		right.add_child(_text(GameLanguage.t("Opens at %d hearts") % int(c[2]), 15, INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER))
		right.add_child(_text(GameLanguage.t("Hearts come from delivered orders and wishes given."), 12, INK_SOFT, false,
			HORIZONTAL_ALIGNMENT_CENTER))
	var folio: Label = _text("— %d —" % int(c[0]), 11, INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER)
	# (D646, the owner: "the whole page before it scrolls": with the scrolling text the folio takes only its line, so
	# the text fills the page; on the other pages it still sits at the bottom)
	folio.size_flags_vertical = Control.SIZE_SHRINK_END if opened else Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	var foot := HBoxContainer.new()  # (D899: the folio, and a red seal with the chapter's number)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.size_flags_vertical = folio.size_flags_vertical
	folio.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(folio)
	if opened:
		var seal := _Seal.new()
		seal.mark = _kanji_number(int(c[0]))
		seal.custom_minimum_size = Vector2(30, 30)
		seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(seal)
	right.add_child(foot)


## D899 (the owner: "a small avatar of the people, more like painting: make the books interesting to read, not
## boring"): one line of the chapter as said: a small round face, the speaker's name in ink, the words beside.
func _said(who: String, name_text: String, words: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	var face := TextureRect.new()
	face.texture = CustomerBook.portrait(StringName(who)) if not who.is_empty() else null
	face.custom_minimum_size = Vector2(38, 38)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(face)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	if not name_text.is_empty():
		col.add_child(_text(name_text, 10, Color("a0402a"), true, HORIZONTAL_ALIGNMENT_LEFT))
	var w: Label = _text(words, 12, INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w.add_theme_constant_override(&"line_spacing", 4)
	w.custom_minimum_size.x = PAGE.x - 120.0
	col.add_child(w)
	return row


## D899: who tells a story, over it: their small face and name.
func _said_head(tex: Texture2D, name_text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var face := TextureRect.new()
	face.texture = tex
	face.custom_minimum_size = Vector2(34, 34)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(face)
	var n: Label = _text(name_text, 11, Color("a0402a"), true, HORIZONTAL_ALIGNMENT_LEFT)
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(n)
	return row


## D899: a story's words with a big first letter in vermilion ink, as an old storybook's.
func _drop_cap(words: String, size: int) -> Control:
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rt.custom_minimum_size.x = PAGE.x - 70.0
	rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	rt.add_theme_font_override(&"normal_font", UiStyle.BODY_FONT)
	rt.add_theme_font_override(&"bold_font", UiStyle.TITLE_FONT)
	rt.add_theme_font_size_override(&"normal_font_size", UiStyle.text_size(size))
	rt.add_theme_font_size_override(&"bold_font_size", UiStyle.text_size(size * 2 + 6))
	rt.add_theme_color_override(&"default_color", INK)
	rt.add_theme_constant_override(&"line_separation", 6)
	var clean: String = words.replace("[", "(").replace("]", ")")
	if clean.length() > 1:
		rt.text = "[b][color=#a0402a]%s[/color][/b]%s" % [clean.substr(0, 1), clean.substr(1)]
	else:
		rt.text = clean
	return rt


## A page's column: margins like a printed page.
func _page_column(page: Control) -> VBoxContainer:
	if page.get_node_or_null("Wash") == null:  # (D899: a soft watercolour wash on every page, its own colours)
		var wash := _Wash.new()
		wash.name = "Wash"
		wash.seed_n = hash(str(_spread) + page.name)
		wash.set_anchors_preset(Control.PRESET_FULL_RECT)
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(wash)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: StringName in [&"margin_left", &"margin_right"]:
		m.add_theme_constant_override(side, 30)
	m.add_theme_constant_override(&"margin_top", 30)
	m.add_theme_constant_override(&"margin_bottom", 34)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(m)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	m.add_child(col)
	return col


## D618 (the owner, the chapters' contents cut off at chapter 8: "it should scroll"): a part of a page that scrolls
## up and down when it holds more than the page (the contents, a long chapter), the rest of the page staying.
func _scroll_in(col: VBoxContainer) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override(&"separation", 6)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inner)
	return inner


## Words in ink on the paper (not the night interface's colours).
func _text(words: String, size: int, colour: Color, title: bool, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = words
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = align
	l.add_theme_font_override(&"font", UiStyle.TITLE_FONT if title else UiStyle.BODY_FONT)
	l.add_theme_font_size_override(&"font_size", UiStyle.text_size(size))
	l.add_theme_color_override(&"font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _ornament() -> Control:
	var o := _Ornament.new()
	o.custom_minimum_size = Vector2(0, 14)
	return o


func _corner_button(text: String, at: Vector2, do: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = at
	b.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
	b.add_theme_font_size_override(&"font_size", 30)
	b.add_theme_color_override(&"font_color", INK_SOFT)
	b.add_theme_color_override(&"font_hover_color", Color("c8402a"))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(do)
	_book.add_child(b)
	return b


static func _kanji_number(n: int) -> String:
	var k: Array[String] = ["〇", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
	return k[n] if n >= 0 and n < k.size() else str(n)


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE:
			close()
		KEY_LEFT, KEY_A:
			turn(-1)
		KEY_RIGHT, KEY_D:
			turn(1)
		_:
			return
	get_viewport().set_input_as_handled()


## The book's body: the indigo cloth with its gold edge, the two pages (cream, darker at the edges) and the spine.
class _Cover extends Control:
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.35))  # (its shadow)
		var cloth := StyleBoxFlat.new()
		cloth.bg_color = StoryBook.CLOTH
		cloth.set_corner_radius_all(14)
		cloth.border_color = StoryBook.GOLD
		cloth.set_border_width_all(3)
		draw_style_box(cloth, r)
		var pages := Rect2(Vector2(18, 18), Vector2(StoryBook.PAGE.x * 2.0, StoryBook.PAGE.y))
		var paper := StyleBoxFlat.new()
		paper.bg_color = StoryBook.PAPER
		paper.set_corner_radius_all(6)
		paper.border_color = Color("cdb184")
		paper.set_border_width_all(2)
		draw_style_box(paper, pages)
		var mid: float = pages.position.x + StoryBook.PAGE.x
		for i: int in 14:  # (the spine's soft shadow, both sides)
			var a: float = 0.16 * (1.0 - float(i) / 14.0)
			draw_rect(Rect2(mid - i - 1, pages.position.y + 2, 1, pages.size.y - 4), Color(0.35, 0.22, 0.1, a))
			draw_rect(Rect2(mid + i, pages.position.y + 2, 1, pages.size.y - 4), Color(0.35, 0.22, 0.1, a))
		draw_line(Vector2(mid, pages.position.y + 2), Vector2(mid, pages.end.y - 2), Color(0.35, 0.22, 0.1, 0.45), 1.5)


## D899: a page's soft watercolour: a few pale washes of colour at its edges (sakura, indigo, leaf), the same each time.
class _Wash extends Control:
	var seed_n: int = 0
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_n
		var tints: Array[Color] = [Color(0.95, 0.62, 0.68), Color(0.45, 0.55, 0.8), Color(0.55, 0.72, 0.45), Color(0.95, 0.78, 0.45)]
		for i: int in 3:
			var c: Color = tints[rng.randi() % tints.size()]
			var corner := Vector2(size.x * (0.1 if rng.randf() < 0.5 else 0.9), size.y * (0.08 if rng.randf() < 0.5 else 0.92))
			var r: float = rng.randf_range(50.0, 95.0)
			for k: int in 7:  # (soft: rings of fading colour)
				draw_circle(corner + Vector2(rng.randf_range(-12, 12), rng.randf_range(-12, 12)), r * (1.0 - k * 0.11), Color(c, 0.035))


## D899: an ensō, the brush's circle, round a portrait: thick and thin, open at the top right.
class _Enso extends Control:
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.44
		var steps: int = 64
		for i: int in steps:
			var a0: float = -0.6 + float(i) / steps * TAU * 0.92
			var a1: float = -0.6 + float(i + 1) / steps * TAU * 0.92
			var t: float = float(i) / steps
			var w: float = lerpf(9.0, 2.0, t) * (0.85 + 0.15 * sin(t * 19.0))
			draw_line(c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r, Color(0.16, 0.12, 0.1, 0.82), w, true)
		draw_circle(c, r - 8.0, Color(1.0, 0.97, 0.9, 0.55))


## D899: a red seal (hanko) with a mark in it.
class _Seal extends Control:
	var mark: String = ""
	func _draw() -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.72, 0.16, 0.12, 0.85)
		box.set_corner_radius_all(4)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		var f: Font = UiStyle.TITLE_FONT
		var fs: int = int(size.y * 0.55 / maxf(1.0, mark.length() * 0.75))  # (two kanji: smaller)
		var w: float = f.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2((size.x - w) * 0.5, size.y * 0.72), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.94, 0.86))


## The turning page: plain paper with its shadowed edge.
class _Leaf extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), StoryBook.PAPER)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.35, 0.22, 0.1, 0.12))
		draw_rect(Rect2(Vector2.ZERO, size), Color("cdb184"), false, 2.0)


## A small ornament: a gold line with a diamond in the middle.
class _Ornament extends Control:
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		var w: float = minf(120.0, size.x * 0.4)
		draw_line(c - Vector2(w, 0), c - Vector2(8, 0), Color(StoryBook.GOLD, 0.9), 1.2, true)
		draw_line(c + Vector2(8, 0), c + Vector2(w, 0), Color(StoryBook.GOLD, 0.9), 1.2, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)]),
			StoryBook.GOLD)
