extends SceneTree
## D1220 (run with -- --no-save): the thief's bag (from the guard post) and a giant's pack: opened, then closed by a
## real click on their ✕.
var frame: int = 0
var pl
var card: Node
var _open_at := Vector2.ZERO


func _layer_of(n: Node) -> int:
	while n != null:
		if n is CanvasLayer:
			return n.layer
		n = n.get_parent()
	return 0


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)


func _at(c: Control) -> Vector2:
	return root.get_final_transform() * (c.get_global_transform_with_canvas() * (c.size * 0.5))


func _x_of(n: Node) -> Button:
	for b in n.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.tooltip_text.to_lower().contains("close"):
			return b
	return null


func _cards() -> Array:
	var out: Array = []
	for n in root.find_children("*", "CanvasLayer", true, false):
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).get_file() in ["thief_bag_card.gd", "pack_card.gd"] and not n.is_queued_for_deletion():
			out.append(n)
	return out


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	var g = pl.play.game
	if frame == 400:
		var post: String = pl.play.ThiefRules.post_of(g, "guard") if false else String(load("res://src/features/events/thief_rules.gd").post_of(g, "guard"))
		print("POST ", post)
		g.thief_bags.append({"id": "bagtest", "post": post, "kind": "pickpocket", "stolen": {"daikon": 2}, "manual": true, "by": [], "at": g.now()})
		pl.play.open_post(post)
	if frame == 460:
		var w = pl.play._window
		print("WINDOW ", w != null and is_instance_valid(w), " tab ", w.tab if w else -1)
		for b in root.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and b.text == tr("Claim"):
				b.pressed.emit()
				break
	if frame == 540:
		var cs: Array = _cards()
		print("CARDS after claim: ", cs.size())
		if not cs.is_empty():
			card = cs[0]
			for b in card.find_children("*", "Button", true, false):
				if b.is_visible_in_tree() and b.text != "" :
					print("  button ", b.text)
			for b in card.find_children("*", "Button", true, false):
				if b.is_visible_in_tree() and b.text == tr("Open"):
					var m := InputEventMouseMotion.new()
					m.position = _at(b)
					m.global_position = m.position
					Input.parse_input_event(m)
					_open_at = m.position
					b.pressed.emit()
	if frame == 560:
		var h = root.gui_get_hovered_control()
		print("HOVERED at ", _open_at, ": ", h, " ", h.get_path() if h else "", " layer ", _layer_of(h))
		if h:
			var sc = h.get_script()
			print("  script ", sc.resource_path if sc else "")
	if frame == 640:
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/bag_opened.png")
		var x := _x_of(card) if card != null and is_instance_valid(card) else null
		print("X at ", x.get_global_rect() if x else "none")
		if x:
			_click(_at(x))
	if frame == 700:
		print("CARDS after ✕: ", _cards().size())
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/bag_closed.png")
		pl.play.close_window()
		var gi = pl.play.get_node_or_null(^"GiantEvent")
		print("GIANT EVENT ", gi)
		if gi != null:
			gi._reward_pack([["coins", "coin", 300], ["item", "daikon", 4]], "Test giant", "grand")
	if frame == 800:
		var cs: Array = _cards()
		print("PACK CARDS: ", cs.size())
		root.get_viewport().get_texture().get_image().save_png("/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/pack_open.png")
		if not cs.is_empty():
			var x := _x_of(cs[0])
			print("X at ", x.get_global_rect() if x else "none")
			if x:
				_click(_at(x))
	if frame == 860:
		print("PACK CARDS after ✕: ", _cards().size())
		quit()
	return false
