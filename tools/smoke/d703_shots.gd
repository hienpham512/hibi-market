extends SceneTree
## D703–D715 captures on a COPY of the owner's save (docs/screenshots/d703_*.png).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d703_%s.png" % name)
	print("SHOT ", name)


func _is(n: Node, file: String) -> bool:
	return n.get_script() != null and String(n.get_script().resource_path).ends_with(file)


func close_all() -> void:
	for n in root.find_children("*", "", true, false):
		if _is(n, "catalog_window.gd") or _is(n, "card_picker.gd") or _is(n, "info_card.gd"):
			n.queue_free()


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "", true, false):
			if _is(n, "story_scene.gd") or _is(n, "day_over_card.gd"):
				n.queue_free()
	var play = pl.play if frame > 40 else null
	match frame:
		150:
			pl.switch_to(&"market")
		300:
			var m = pl.places[&"market"]
			for slot in m.layout.buildings:
				var t = pl.game.lot_type(slot.id)
				if t != null and String(t.id) == "vegetable_store":
					m.camera.target_position = m.building_nodes[slot.id].global_position
					m.camera.target_zoom = 0.1
			play.hud.visible = false
		420:
			shot("sign_veg")
			play.hud.visible = true
		430:
			play.open_town_hall()
		500:
			shot("town_hall")
			close_all()
		520:  # (the store from an order's fix: a crop the player lacks)
			var f: Dictionary = play.short_fix("tomato")
			print("FIX tomato ", f.icon)
			f.go.call()
		640:
			shot("fix_store")
			close_all()
		660:
			pl.switch_to(&"market")
		760:
			pl.title.visible = true
			pl.title._show_settings(true)
		820:
			shot("settings")
			for b in pl.title.find_children("*", "Button", true, false):
				if (b as Button).text.contains("English") or (b as Button).text.contains("▾"):
					(b as Button).pressed.emit()
					break
		880:
			shot("settings_lang")
			close_all()
			pl.title._show_settings(false)
			pl.title.visible = false
		900:  # (the stack: a window, then an info card over it, then closed)
			play.open_storehouse()
		960:
			var w = null
			for n in root.find_children("*", "", true, false):
				if _is(n, "catalog_window.gd"):
					w = n
			play.open_info("tomato") if play.has_method("open_info") else null
		1020:
			shot("stack_child")
			for n in root.find_children("*", "", true, false):
				if _is(n, "info_card.gd") or (n is CanvasLayer and n.has_method("close") and not _is(n, "catalog_window.gd") and n.is_in_group(&"modal")):
					n.close()
		1080:
			shot("stack_back")
			close_all()
		1100:
			var m2 = pl.places[&"market"]
			var best: Node3D = null
			for c in m2.find_children("*", "", true, false):
				if c.get_script() != null and String(c.get_script().resource_path).ends_with("market_character.gd") and (c as Node3D).visible:
					if c.find_child("HeldBy_r", true, false) != null or c.find_child("HeldBy_l", true, false) != null:
						best = c
						break
			if best == null:
				for c in m2.find_children("*", "", true, false):
					if c.get_script() != null and String(c.get_script().resource_path).ends_with("market_character.gd") and (c as Node3D).visible:
						best = c
						break
			if best != null:
				m2.camera.target_position = best.global_position
				m2.camera.target_zoom = 0.05
			play.hud.visible = false
		1200:
			shot("hands")
			return true
	return false
