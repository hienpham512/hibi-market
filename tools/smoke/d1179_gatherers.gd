extends SceneTree
## D1179 (run with -- --no-save, on a town with Iwao): a gatherer at work while the player is in the market (his
## turns clear forest spots and the woods' own trees), then in the forest: he stands where he last worked, and the
## cleared trees are gone.
var frame: int = 0
var pl
var who: String = "f06_iwao"
var busy: bool = false
var turns: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _turn() -> void:
	busy = true
	(pl.play.game.staff[who] as Dictionary)["clear_next"] = 0
	await pl.play._gatherer_turn(who)
	busy = false


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
			n.queue_free()
	if frame == 100:
		var g = pl.play.game
		for t in ["tool_saw", "tool_pickaxe", "tool_sickle", "tool_basket", "tool_shovel"]:
			g.farm_items[t] = 30
		var r = await root.get_node("Backend").submit(BackendRequest.new(&"assign_staff", {"who": who, "job": "gather"}))
		print("ASSIGNED ", r.accepted, " ", r.error, " status '", load("res://src/features/forest/gather_helper_rules.gd").status(g, who), "' at ", pl.current)
		(g.staff[who] as Dictionary)["gather_from"] = g.now()  # (his work shift from now)
	if frame > 120 and frame < 900 and not busy and turns < 140 and frame % 2 == 0:
		turns += 1
		_turn()
	if frame == 900:
		var g = pl.play.game
		var woods: int = 0
		var spots: int = 0
		for k in g.gathered:
			if String(k).begins_with("gather:forest:") and load("res://src/features/economy/market_rules.gd").gather_left(g, k) > 0:
				var i: int = int(String(k).get_slice(":", 2))
				if i >= 104:
					woods += 1
				else:
					spots += 1
		print("CLEARED from the market: spots ", spots, " woods pieces ", woods, " last_spot ", (g.staff[who] as Dictionary).get("last_spot", "-"))
		pl.switch_to(&"forest")
	if frame == 1100:
		var f = pl.places[&"forest"]
		var c = pl.play._forest_crew.get(who)
		var last: String = String((pl.play.game.staff[who] as Dictionary).get("last_spot", ""))
		var li: int = int(last.get_slice(":", 2))
		var hidden: int = 0
		var cleared: int = 0
		for k in pl.play.game.gathered:
			var i2: int = int(String(k).get_slice(":", 2))
			if String(k).begins_with("gather:forest:") and i2 >= 104 and i2 < f.piece_nodes.size() and load("res://src/features/economy/market_rules.gd").gather_left(pl.play.game, k) > 0:
				cleared += 1
				hidden += 0 if f.piece_nodes[i2].visible else 1
		print("IN THE FOREST: crew at ", c.position.round() if c else null, " last spot at ", f.piece_nodes[li].position.round() if li < f.piece_nodes.size() else null, "; woods cleared ", cleared, " hidden ", hidden)
		if c:
			var cam = f.camera
			cam.target_position = Vector3(c.global_position.x, cam.target_position.y, c.global_position.z)
			cam.target_zoom = 0.35
	if frame == 1300:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_DIR").path_join("d1179_crew.png"))
		quit()
	return false
