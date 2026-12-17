extends SceneTree
## D776 (the owner: "I don't want to see this kind of UI error again"): opens every main window and each of its tabs on
## a COPY of the owner's save (user://perf_saves/) and reports what spills: a window's sheet outside the screen, a row or
## card list wider than the window's room, a good's picture under 32 px. Prints "SWEEP ok <window>/<tab>" or
## "SWEEP BAD <window>/<tab>: <what>". Untyped on purpose (a -s script can't name the game's classes).

var frame: int = 0
var pl
var openers: Array = []    # [name, Callable]
var at: int = -1           # which window
var tab: int = 0
var wait: int = 0
var bad: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _list() -> void:
	var p = pl.play
	var m = pl.places[&"market"]
	openers = [["storehouse", func(): p.open_storehouse(0)], ["staff", func(): p.open_staff()], ["orders", func(): p.open_orders(0)],
		["books", func(): p.open_books(0)], ["farm_store", func(): p.open_farm_store(0)], ["tool_shop", func(): p.open_tool_shop(true)],
		["temple", func(): p.open_temple()], ["town_hall", func(): p.open_town_hall(0)], ["port", func(): p.open_port(0)],
		["priority", func(): p.open_priority()], ["achievements", func(): p.open_achievements()], ["town", func(): p.open_town()],
		["market_shop", func(): p.builder.open_shop_direct(0)]]
	var seen: Dictionary = {}
	for s in m.layout.buildings:  # (one store of each kind: its tabs)
		var t = pl.game.lot_type(s.id)
		if t == null or seen.has(String(t.id)):
			continue
		seen[String(t.id)] = true
		var slot = s
		openers.append(["store:" + String(t.id), func(): p.open_store(m, slot, 0)])


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_scene.gd") or String(n.get_script().resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame == 60:
		pl.switch_to(&"market")
	if frame < 160:
		return false
	if openers.is_empty():
		_list()
		print("SWEEP windows ", openers.size())
	if wait > 0:
		wait -= 1
		return false
	var w = pl.play._window
	if at >= 0 and w != null and is_instance_valid(w):
		_measure(w, "%s/%d" % [openers[at][0], tab])
		tab += 1
		if tab < w.tabs.size():
			w.show_tab(tab)
			wait = 12
			return false
	pl.play.close_window()
	at += 1
	tab = 0
	if at >= openers.size():
		print("SWEEP done, bad ", bad)
		return true
	(openers[at][1] as Callable).call()
	wait = 20
	return false


func _measure(w, label: String) -> void:
	var view: Vector2 = w.get_viewport().get_visible_rect().size
	var sheet = w._sheet
	var problems: Array = []
	if sheet != null:
		var r: Rect2 = Rect2(sheet.global_position, sheet.size)
		if r.position.x < -1 or r.position.y < -1 or r.end.x > view.x + 1 or r.end.y > view.y + 1:
			problems.append("sheet %s outside %s" % [r, view])
	var room: float = w._scroll.size.x if w._scroll != null else view.x
	for box in [w._rows, w._grid]:
		if box == null or not is_instance_valid(box):
			continue
		var ms: Vector2 = box.get_combined_minimum_size()
		if ms.x > room + 2:
			problems.append("%s %d wide in %d" % [box.get_class(), int(ms.x), int(room)])
	for pic in w.find_children("*", "TextureRect", true, false):
		if not pic.is_visible_in_tree() or pic.texture == null or pic.material != null:
			continue  # (line icons glow with a material and keep their size)
		var sz: Vector2 = pic.size
		if sz.x > 2 and sz.x < 31 and sz.y < 31 and sz.y > 2 and String(pic.texture.resource_path).contains("/art/"):
			problems.append("tiny picture %s %s" % [pic.texture.resource_path.get_file(), sz])
			break
	if problems.is_empty():
		print("SWEEP ok ", label)
	else:
		bad += 1
		print("SWEEP BAD ", label, ": ", "; ".join(problems))
