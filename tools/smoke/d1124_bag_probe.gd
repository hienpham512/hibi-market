extends SceneTree
## D1124: the thief's bag. The player catches one by clicks: the bag pop-up (a click outside leaves it), Open and its
## contents, Esc closes it. Then a guard catches one: its bag in the guard's post window, claimed there.
var frame: int = 0
var pl
var ev
var t0: int = 0
var card
var stage: int = 0
var jobs: Dictionary = {}  # (the guards' own posts, put back at the end)


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/events/d1124_%s.png" % n)


func _card():
	for n in root.get_children():
		if n.get_script() != null and String(n.get_script().resource_path).ends_with("thief_bag_card.gd"):
			return n
	for n in pl.play.get_children():
		if n.get_script() != null and String(n.get_script().resource_path).ends_with("thief_bag_card.gd"):
			return n
	return null


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		if t0 == 0:
			frame = 0
		return false
	if frame == 30 and pl.title != null and t0 == 0:
		pl.title.continue_pressed.emit()
	if frame == 120 and t0 == 0:
		pl.play.places.switch_to(&"market")
	var g = pl.play.game if pl.play != null else null
	if frame == 400 and t0 == 0:
		ev = pl.play.get_node_or_null(^"ThiefEvent")
		ev.set_process_unhandled_input(false)
		for w in g.staff.keys():  # (no guards for the first: the player catches it)
			if String(g.staff[w].get("job", "")).begins_with("guard"):
				jobs[w] = String(g.staff[w].job)
				g.staff[w]["job"] = ""
		ev.send_now("pickpocket")
		t0 = frame
	if t0 > 0 and stage == 0 and ev.phase == 3 and not ev._busy and frame % 20 == 0:
		ev._click()
	if t0 > 0 and stage == 0:
		card = _card()
		if card != null:
			stage = 1
			t0 = frame
			print("BAG CARD shown; bags=", g.thief_bags.size())
	if stage == 1 and frame == t0 + 60:
		_shot("card_closed")
		var click := InputEventMouseButton.new()  # (a click outside: the card stays)
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = Vector2(60, 650)
		root.push_input(click)
	if stage == 1 and frame == t0 + 90:
		print("after a click outside, card still there: ", _card() != null)
		_card()._open_bag()
	if stage == 1 and frame == t0 + 150:
		_shot("card_open")
		print("opened; bags=", g.thief_bags.size())
		var esc := InputEventKey.new()
		esc.keycode = KEY_ESCAPE
		esc.pressed = true
		root.push_input(esc)
	if stage == 1 and frame == t0 + 180:
		print("after Esc, card gone: ", _card() == null)
		for w in jobs:  # (every guard back on their own post)
			g.staff[w]["job"] = jobs[w]
		stage = 2
		t0 = frame
		var by: Array = [String(jobs.keys()[0])]
		g.thief = {"kind": "pickpocket", "store": "x", "stolen": {"daikon": 2}, "since": g.now(), "until": g.now() + 30, "clicks": 0, "need": 5, "found": true}
		var r = root.get_node("Backend").submit(BackendRequest.new(&"thief_caught", {"by": by}))
		print("GUARD CATCH ", r.accepted, " bag at ", r.data.get("bag", {}).get("post"), " bags=", g.thief_bags.size())
		pl.play.open_post(String(r.data.bag.post))
	if stage == 2 and frame == t0 + 90:
		_shot("post_bags")
		var w = pl.play._window
		var bag_id: String = String(g.thief_bags[-1].id)
		pl.play.open_thief_bag(bag_id, "Kẻ móc túi", "")
	if stage == 2 and frame == t0 + 150:
		_card()._open_bag()
	if stage == 2 and frame == t0 + 230:
		_shot("post_claim_open")
		_card().close()
	if stage == 2 and frame == t0 + 260:
		var w = pl.play._window
		if w != null:
			w.show_tab(1)
	if stage == 2 and frame == t0 + 300:
		_shot("bansho_guards")
		return true
	return false
