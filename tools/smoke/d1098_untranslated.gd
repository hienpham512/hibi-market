extends SceneTree
## D1098: every visible text in Vietnamese play (the owner's save; their language setting) that is still English: the
## main windows opened one by one, each text gathered (Label, Button, RichTextLabel, Label3D). A text with no letter
## beyond ASCII and an English word of 3+ letters is listed, once, with where it is.
var frame: int = 0
var pl
var seen: Dictionary = {}
var step: int = 0
const STEP_FRAMES: int = 150
var steps: Array = []
var word := RegEx.create_from_string("[A-Za-z]{3,}")


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _collect(tag: String) -> void:
	for n in root.find_children("*", "", true, false):
		var t: String = ""
		if n is Label or n is Button or n is Label3D:
			t = n.text
		elif n is RichTextLabel:
			t = n.get_parsed_text()
		else:
			continue
		if n is CanvasItem and not n.is_visible_in_tree():
			continue
		if n is Node3D and not n.is_visible_in_tree():
			continue
		if n.can_auto_translate() and n.atr(t) != t:  # (shown translated: the node translates its own text)
			continue
		t = t.strip_edges()
		if t.is_empty() or word.search(t) == null:
			continue
		var ascii: bool = true
		for i in t.length():
			if t.unicode_at(i) > 127 and not t.substr(i, 1) in ["·", "…", "—", "–", "×", "’", "“", "”", "→", "←", "%"]:
				ascii = false
				break
		if not ascii:
			continue
		var key: String = t.left(90)
		if seen.has(key):
			continue
		var s = n.get_script()
		var p = n.get_parent()
		while s == null and p != null:
			s = p.get_script()
			p = p.get_parent()
		seen[key] = true
		print("EN [%s] %s   <%s %s>" % [tag, key.replace("\n", " / "), n.get_class(), String(s.resource_path).get_file() if s != null else "-"])


func _esc() -> void:
	for i in 3:
		var e := InputEventAction.new()
		e.action = &"ui_cancel"
		e.pressed = true
		Input.parse_input_event(e)
		var k := InputEventKey.new()
		k.keycode = KEY_ESCAPE
		k.pressed = true
		root.push_input(k)


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 5:
		print("LOCALE ", TranslationServer.get_locale())
		_collect("title")
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		var hud = pl.hud
		var play = pl.play
		steps = [
			["hud", func(): pass],
			["toolkit", func(): hud.toggle_kit()],
			["orders", func(): hud.orders_pressed.emit()],
			["shop", func(): play.open_shop()],
			["storehouse", func(): hud.storehouse_pressed.emit()],
			["staff", func(): hud.staff_pressed.emit()],
			["priority", func(): hud.priority_pressed.emit()],
			["places", func(): play.open_places_list()],
			["town_hall", func(): play.open_town_hall()],
			["permits", func(): play.open_town_hall(1)],
			["notifications", func(): play.open_notifications()],
			["today", func(): play.open_today()],
			["time", func(): play.open_time()],
			["town", func(): play.open_town()],
			["skills", func(): play.open_skill_tree()],
			["sets", func(): play.open_sets()],
			["waters", func(): play.open_waters()],
			["boats", func(): play.open_boats()],
			["news", func(): play.open_news()],
			["pharmacy", func(): play.open_pharmacy()],
			["menu", func(): hud.menu_pressed.emit()],
			["book", func(): hud.book_pressed.emit()],
			["achievements", func(): hud.achievements_pressed.emit()],
			["chapters", func(): hud.chapters_book_pressed.emit()],
			["challenges", func(): hud.challenges_book_pressed.emit()],
			["map", func(): hud.map_pressed.emit()],
			["farm", func(): pl.switch_to(&"farm")],
			["farm_kit", func(): hud.toggle_kit()],
			["forest", func(): pl.switch_to(&"forest")],
		]
	if frame >= 120 and step < steps.size():
		var at: int = frame - 120 - step * STEP_FRAMES
		if at == 0:
			_esc()
		if at == 20:
			var e: Array = steps[step]
			(e[1] as Callable).call()
		if at == STEP_FRAMES - 10:
			_collect(String(steps[step][0]))
		if at == STEP_FRAMES - 1:
			step += 1
	if step >= steps.size() and steps.size() > 0:
		print("DONE ", seen.size(), " English texts")
		return true
	return false
