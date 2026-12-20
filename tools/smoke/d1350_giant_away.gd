extends SceneTree
## D1350 + D1353 (windowed, -- --no-save): a giant's time runs on while the player is on the farm, and it goes when
## its time is up there; a wild pet's wish picture stays over the pet as it walks.
var frame: int = 0
var pl
var menu
var t_away: int = 0
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1350/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _find_button(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text:
		return n
	for c in n.get_children():
		var b := _find_button(c, text)
		if b != null:
			return b
	return null


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	pl.play.game.saving = false
	var game = pl.play.game
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 80:
		pl.play.places.switch_to(&"market")
	if frame == 160:
		pl._open_menu()
		menu = pl._menu
	if frame == 180:
		_find_button(menu, tr("Settings")).pressed.emit()
	if frame == 200:
		_find_button(menu, "Developer").pressed.emit()
	if frame == 220:
		var b := _find_button(menu, "Ōgama")
		print("BUTTON ", b != null)
		if b != null:
			b.pressed.emit()
	if frame == 400:
		print("GIANT here ", not game.giant.is_empty(), " until in ", int(game.giant.get("until", 0)) - game.now(), " s")
		pl.play.places.switch_to(&"farm")
		set_meta(&"until0", int(game.giant.get("until", 0)))
		t_away = Time.get_ticks_msec()
	if frame == 600:
		var secs: float = (Time.get_ticks_msec() - t_away) / 1000.0
		print("AWAY ", snappedf(secs, 0.1), " s: paused ", game.giant.has("paused_at"), ", its time moved by ", int(game.giant.get("until", 0)) - int(get_meta(&"until0")), " s (0 = it ran on)")
		game.giant["until"] = game.now() + 2  # (its time nearly up, while away)
		t_away = Time.get_ticks_msec()
	if frame == 900:
		print("TIME UP while away: visit over ", game.giant.is_empty(), " after ", snappedf((Time.get_ticks_msec() - t_away) / 1000.0, 0.1), " s")
		# the pet's wish
		var fb = pl.play.places.places[&"farm"]
		var pets: Dictionary = pl.play._pet_nodes(fb)
		var off: Array = []
		for pid in pets:
			var pm = pets[pid].get_node_or_null("AnimalMotion")
			if pm == null or pm.model == null:
				continue
			var mk = pl.play._labels.get(pm.model)
			if mk != null and is_instance_valid(mk):
				off.append([String(pid), snappedf(Vector2(mk.global_position.x - pm.model.global_position.x, mk.global_position.z - pm.model.global_position.z).length(), 0.01), mk.visible])
				set_meta(&"pet", pm)
		print("PET wish over the walking pet (id, metres off, shown): ", off)
		if has_meta(&"pet"):
			var m = get_meta(&"pet").model
			fb.camera.target_position = Vector3(m.global_position.x, fb.camera.target_position.y, m.global_position.z)
			fb.camera.target_zoom = 0.25
	if frame == 1050:
		root.get_texture().get_image().save_png(OUT + "pet_wish.png")
		return true
	return false
