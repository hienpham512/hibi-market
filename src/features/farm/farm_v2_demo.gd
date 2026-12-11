class_name FarmV2Demo
extends Playtest
## The farm brought up to Hibi Town's (the owner, 8 Dec: "the farm is not on the level of HIBI Town yet, add HIBI Town
## farm features"; D97): run with -- --farm-v2-demo=<dir> --new-game. The coop, the barn and the feed mill built; the
## animals fed one by one, what each wants over it; collected; more animals; the pen's bubble; the store's animals.
## Screenshots; then quits.

func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	clock = FixedUtcClock.new(UtcClock.shared().now())
	UtcClock.set_shared(clock)
	var game: GameState = places.game
	var play: GamePlay = places.play
	game.coins = 20000
	game.level = 6
	game.add_item(&"rice", 20)
	game.add_item(&"cabbage", 12)
	game.add_item(&"daikon", 6)
	await _wait(1.0)
	for scene: Node in play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	places.switch_to(&"farm")
	await places.curtain.finished
	var farm := places.places[&"farm"] as FarmBase
	farm.set_hour(10.0)
	for id: String in ["chicken_coop", "cow_barn", "feed_mill"]:
		var slot: BuildingSlot = farm.layout.building(StringName(id))
		await play._build_farm(farm, slot)
	await _wait(1.0)
	await _view(farm, Vector3(22, 0, -4), 0.55, 0)
	await _wait(1.2)
	await _shot("v01_pens_built_animals_hungry")
	# the feed mill grinds cow feed
	var r: BackendResult = await play.ask(&"craft", {"workshop": "feed_mill", "recipe": "cow_feed", "level": 1})
	_log("cow feed queued: %s" % r.accepted)
	clock.advance(130)
	r = await play.ask(&"collect", {"workshop": "feed_mill"})
	_log("cow feed collected: %s (%d)" % [r.accepted, game.count(&"cow_feed")])
	# feed one chicken by clicking it, then the rest from the coop's bubble
	await play.click_animal(farm, "chicken_coop", 0)
	await play._feed_animal(farm, "chicken_coop", -1)
	await play._feed_animal(farm, "cow_barn", 0)
	await _wait(0.6)
	await _shot("v02_fed_some_still_hungry")
	clock.advance(500)
	await _wait(0.8)
	await _view(farm, Vector3(22, 0, -12), 0.3, 0)
	await _wait(0.8)
	await _shot("v03_eggs_ready_over_the_chickens")
	play.open_pen(farm, farm.layout.building(&"chicken_coop"))
	await _wait(0.6)
	await _shot("v04_coop_bubble")
	play.hud.bubble.close()
	await play._collect_animal(farm, "chicken_coop", -1)
	await play._expand_pen("chicken_coop")
	await play._buy_animal("chicken_coop")
	await play._buy_animal("chicken_coop")
	await _wait(1.0)
	_log("coop: %d chickens, eggs %d" % [MarketRules.pen(game, "chicken_coop").size(), game.count(&"egg")])
	await _shot("v05_more_chickens")
	await _view(farm, Vector3(-4, 0, 9), 0.4, 0)
	await _wait(0.8)
	await _shot("v06_feed_mill")
	play.open_farm_buildings(1)  # (polish-02 #26: animals are built from the farm's build mode)
	await _wait(0.6)
	await _shot("v07_store_animals_tab")
	play.close_window()
	# the charcoal grill (D98): tamagoyaki from the eggs
	await play._build_farm(farm, farm.layout.building(&"grill"))
	game.add_item(&"egg", 6)
	var cooked: BackendResult = await play.ask(&"craft", {"workshop": "grill", "recipe": "tamagoyaki", "level": 1})
	clock.advance(160)
	await play.ask(&"collect", {"workshop": "grill"})
	_log("grill: %s, tamagoyaki %d" % [cooked.accepted, game.count(&"tamagoyaki")])
	await _view(farm, Vector3(-37, 0, 9), 0.32, 0)
	await _wait(0.8)
	await _shot("v07b_charcoal_grill")
	play.open_workshop(farm, farm.layout.building(&"grill"))
	await _wait(0.6)
	await _shot("v07c_grill_recipes")
	play.hud.bubble.close()
	# fish traps and the sushi bench (D99)
	await play.ask(&"open_water", {"water": "river"})
	game.farm_items["fish_trap"] = 3
	var river := -1
	for i: int in farm.layout.pieces.size():
		if farm.layout.pieces[i].kind == PlacePiece.Kind.FISHING and GamePlay.water_of(farm.layout.pieces[i]) == "river":
			river = i
	play.hold("fish_trap")
	await play.use_held(farm, river)
	play.empty_hands()
	await _view(farm, farm.piece_nodes[river].position, 0.3, 0)
	await _wait(0.8)
	await _shot("v07f_trap_set")
	clock.advance(1300)
	await _wait(0.8)
	await _shot("v07g_trap_full")
	await play._fishing(farm, river)
	_log("trap emptied: ayu %d" % game.count(&"ayu"))
	await play._build_farm(farm, farm.layout.building(&"sushi_bench"))
	await _view(farm, Vector3(5.6, 0, 9), 0.32, 0)
	await _wait(1.0)
	await _shot("v07h_sushi_bench")
	# the noodle stall and the smokehouse (D101), south of the lower lane
	game.level = 9
	game.add_item(&"wheat", 6)
	game.add_item(&"egg", 6)
	await play._build_farm(farm, farm.layout.building(&"noodle_stall"))
	await play._build_farm(farm, farm.layout.building(&"smokehouse"))
	var noodles: BackendResult = await play.ask(&"craft", {"workshop": "noodle_stall", "recipe": "tsukimi_udon", "level": 1})
	var smoked: BackendResult = await play.ask(&"craft", {"workshop": "smokehouse", "recipe": "kunsei_tamago", "level": 1})
	_log("noodles %s, smokehouse %s" % [noodles.accepted, smoked.accepted])
	await _view(farm, Vector3(-17, 0, 22), 0.36, 0)
	await _wait(1.0)
	await _shot("v07i_noodles_smokehouse")
	await _view(farm, Vector3(-17, 0, 22), 0.36, 2)
	await _wait(1.0)
	await _shot("v07j_noodles_smokehouse_front")
	play.open_workshop(farm, farm.layout.building(&"noodle_stall"))
	await _wait(0.6)
	await _shot("v07k_noodle_recipes")
	play.hud.bubble.close()
	play.open_workshop(farm, farm.layout.building(&"smokehouse"))
	await _wait(0.6)
	await _shot("v07l_smokehouse_recipes")
	play.hud.bubble.close()
	# the books (D98)
	play.open_books(1)
	await _wait(0.6)
	await _shot("v07d_recipe_book")
	play._window.show_tab(3)
	await _wait(0.4)
	await _shot("v07e_harvest_book")
	play.close_window()
	# today's tasks
	play.open_today()
	await _wait(0.6)
	await _shot("v08_todays_tasks")
	play.close_window()
	# the farm cat and dog
	var cat: MarketCharacter = farm.life.pet_node("a04_cat")
	if cat != null:
		await _view(farm, cat.position, 0.22, 0)
		await _wait(0.6)
		await play._pet(farm, "a04_cat")
		await _wait(0.4)
		await _shot("v09_petting_the_cat")
		_log("cat petted: %s" % str(game.pets.get("a04_cat", {})))
	# seasons and weather (a look only): each kind forced for a shot
	await _view(farm, Vector3(-18, 0, -6), 0.5, 0)
	for k: Array in [[Weather.Kind.SNOW, "v10_weather_snow"], [Weather.Kind.RAIN, "v11_weather_rain"], [Weather.Kind.PETALS, "v12_weather_petals"],
			[Weather.Kind.LEAVES, "v13_weather_leaves"]]:
		farm.weather.forced = int(k[0])
		farm.weather._check = 0.0
		await _wait(1.6)
		await _shot(String(k[1]))
	_log("weather now: %s" % Weather.label(game.now()))
	farm.weather.forced = Weather.Kind.CLEAR
	farm.weather._check = 0.0
	# the timing catch (D100): its bar, then a "perfect" through the rules
	var catch_ui := FishingCatch.new()
	play.add_child(catch_ui)
	await _wait(0.9)
	await _shot("v14_timing_catch")
	catch_ui._finish("perfect")
	# photo mode (D100): no interface, dusk light, a photo saved
	await _view(farm, Vector3(-20, 0, -14), 0.45, 1)
	play.open_photo()
	play.photo.folder = folder  # (the demo's folder, never the player's photos)
	await _wait(0.4)
	play.photo.place.set_hour(18.2)
	await _wait(0.8)
	var saved: String = await play.photo.take_photo()
	await _wait(0.5)
	await _shot("v15_photo_mode_dusk")
	_log("photo saved: %s (%s)" % [saved, FileAccess.file_exists(saved)])
	play.photo.close()
	get_tree().quit()
