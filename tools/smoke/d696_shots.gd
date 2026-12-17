extends SceneTree
## D696–D701 captures on a COPY of the owner's save (docs/screenshots/d696_*.png).
var frame: int = 0
var pl
var step: int = 0
var wait_to: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://docs/screenshots/d696_%s.png" % name)
	print("SHOT ", name)


func close_windows() -> void:
	for n in root.find_children("*", "", true, false):
		if _is(n, "catalog_window.gd") or _is(n, "fish_catch_card.gd"):
			n.queue_free()


func _is(n: Node, file: String) -> bool:
	return n.get_script() != null and String(n.get_script().resource_path).ends_with(file)


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	var play = pl.play if frame > 40 else null
	match frame:
		200:
			pl.switch_to(&"market")
		300:
			for n in root.find_children("*", "", true, false):
				if _is(n, "day_over_card.gd"):
					n._close()
		330:
			shot("card")
		340:
			play.open_day_task_guide(0)
		420:
			shot("guide")
			close_windows()
		440:
			play.open_challenges_book(2)
		520:
			shot("packs")
			close_windows()
		540:
			var m = pl.places[&"market"]
			var n: int = 0
			var at := Vector3.ZERO
			for slot in m.layout.buildings:
				if pl.game.lot_type(slot.id) != null and m.building_nodes.has(slot.id):
					at += (m.building_nodes[slot.id] as Node3D).global_position
					n += 1
					if n >= 4:
						break
			if n > 0:
				m.camera.target_position = at / n
				m.camera.target_zoom = 0.25
			play.hud.visible = false
		700:
			shot("signs")
		710:
			var m2 = pl.places[&"market"]
			m2.camera.target_zoom = 0.12
		820:
			shot("signs_close")
			play.hud.visible = true
		830:
			var card = load("res://src/ui/game/fish_catch_card.gd").new()
			card.item = pl.game.items[&"maguro"]
			card.first = true
			card.picture = load("res://src/ui/icons/icons.gd").best("maguro")
			root.add_child(card)
		900:
			shot("catch_card")
			close_windows()
		920:
			pl.switch_to(&"farm")
		1060:
			var farm = pl.places[&"farm"]
			var parts: Dictionary = load("res://src/features/economy/market_rules.gd").farm_water_plots(farm.terrain)
			var owned: Array = parts.keys().filter(func(k): return pl.game.water_plots.has(String(k)))
			print("OWNED parts ", owned.size(), " rod ", load("res://src/features/economy/market_rules.gd").tool_uses(pl.game, "tool_rod"))
			if pl.game.farm_items.get("tool_rod", 0) <= 0:
				pl.game.farm_items["tool_rod"] = 2
			var part: String = String(owned[0]) if not owned.is_empty() else String(parts.keys()[0])
			if not pl.game.water_plots.has(part):
				pl.game.water_plots.append(part)
			play._fish_part(farm, part)
		1100:
			shot("go_fishing")
			for n in root.find_children("*", "", true, false):
				if _is(n, "fish_start_card.gd"):
					n._decide(true)
		1400:
			shot("fpp_wait")
		1520:
			shot("fpp_later")
			return true
	return false
