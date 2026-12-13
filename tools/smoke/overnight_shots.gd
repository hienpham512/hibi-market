extends SceneTree
## D247: pictures for the overnight list (tools/overnight_shots.sh): a new game, then each named scene set up and
## saved to docs/screenshots/overnight/<name>.jpg. Untyped on purpose (a -s script can't name the game's classes).
##   -- --out=<dir> --only=hud_market,hud_farm

var frame: int = 0
var out: String = ""
var only: Array = []
var shots: Array = []
var idx: int = -1
var wait: int = 0
var pl


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	shots = ["hud_market", "hud_hidden", "hud_farm", "notifications", "plate", "farm_ground", "farm_land", "farm_plots", "bridge_a", "bridge_b", "bridge_c", "bridge_d", "level_card", "bubble", "tree_hover", "paddies", "town", "farm_store", "confirm", "info", "staff", "pen", "sits_on", "build_farm", "forest", "forest_finds", "river", "river_b", "boats", "tool_shop", "tool_shop_farm", "fishermen", "foot_farm", "quarters", "hug", "grass_base", "grass_farm", "markers", "hud_menus", "helper_work", "helper_card", "weather_tips", "decor_info", "today_tasks", "orders_tabs", "land_sale", "home_people", "water_light", "water_light_off", "guide", "workshop", "sale_bar",
		"stall_recipes", "seasonal", "market_night", "home_card", "npc_card", "land_office", "lost_item", "ships", "farmhouse", "farmhouse_back",
		"achievements", "news", "rush_card", "rush_card_de", "rush_card_ru", "rush_card_ja", "rush_card_vi",
		"b3_farm_hold", "b3_pill", "b3_place", "b3_shop", "b3_confirm", "b3_market_hold", "b5_market_place", "b5_market_after", "b5_market_move", "b5_market_none", "b5_market_sell", "b5_stall_front", "b5_plate_genzo", "b3_house", "f3_factories", "f3_pens", "f3_plants", "g3_skills", "g3_stats", "i3_house", "i3_house_dark", "i3_house_new", "j3_gate", "j3_gate_far", "j3_land_office", "j3_office_building", "j3_market_far", "j3_market_west", "j3_market_north", "k3_book_animals", "k3_book_decor", "k3_book_rare", "l3_world_map", "l3_map_card", "l3_map_locked", "l3_mountain", "l3_mountain_close",
		"a4_menu", "a4_level", "a4_hint", "a4_hint_farm", "a4_make",
		"f4_ship", "f4_temple", "f4_market_far", "f4_guard", "f4_unowned", "f4_forest_store", "g4_house_room", "g4_house_build",
		"h4_font_maru", "h4_font_kiwi", "h4_font_zen", "h4_lang_ja", "h4_lang_zh_CN", "h4_lang_ko", "h4_lang_ru", "h4_lang_vi", "h4_lang_de",
		"i4_pens", "i4_cows", "i4_hens", "i4_ship_night", "i4_ship_day", "i4_wild", "i4_bug", "i4_gallery", "i4_gallery_wild"]
	if not only.is_empty():
		shots = shots.filter(func(s): return only.has(s))
	# (polish-03: the test copy shares the game's user folder: its own saves, a new game each run, never the player's)
	var saves = root.get_node("SaveSystem")
	saves.save_dir = "user://test_saves_shots/"
	saves.delete_slot(saves.MAIN_SLOT)
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30:
		if pl.title != null:
			pl.title.queue_free()
		pl.game.tutorial_active = false
		pl.game.story_seen.append(pl.game.chapter)  # (no intro scene over the pictures)
		pl._start()
	if frame < 200:
		return false
	if wait > 0:
		wait -= 1
		if wait == 0:
			_save(shots[idx])
		return false
	idx += 1
	if idx >= shots.size():
		print("SHOTS done")
		return true
	_setup(shots[idx])
	wait = 300 if shots[idx].begins_with("f3_") or shots[idx].begins_with("i3_") or shots[idx].begins_with("j3_") or shots[idx].begins_with("k3_") or shots[idx].begins_with("l3_") or shots[idx].begins_with("a4_") or shots[idx].begins_with("f4_") or shots[idx].begins_with("g4_") or shots[idx].begins_with("h4_") or shots[idx].begins_with("i4_") else 240 if shots[idx].begins_with("b3_") or shots[idx].begins_with("b5_") else 420 if shots[idx] in ["forest_finds", "river", "river_b", "boats", "fishermen"] else 600 if shots[idx] == "helper_work" else 700 if shots[idx] == "helper_card" else 300 if shots[idx] == "markers" else 560 if shots[idx] == "sale_bar" else (900 if shots[idx] == "plate" else (240 if shots[idx] == "tree_hover" else 90))
	return false


func _setup(name: String) -> void:
	var hud = pl.hud
	hud.close_popups()
	if hud.hidden_ui:
		hud.set_hidden_ui(false)
	var play = pl.play
	match name:
		"hud_market":
			pl.switch_to(&"market")
		"hud_hidden":
			hud.set_hidden_ui(true)
		"hud_farm":
			pl.switch_to(&"farm")
		_:
			if play.has_method("overnight_shot"):
				play.overnight_shot(name)


func _save(name: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_jpg(out.path_join(name + ".jpg"), 0.85)
	print("SHOT ", name)
