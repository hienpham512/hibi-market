class_name Places
extends Node
## The main scene (world.md 3 and 14): the farm and the market, both kept (each keeps its camera view, its time and
## what is going on), one shown at a time. The switch: the plaques at the top (PlaceSwitch), Tab toggles, F1 the
## farm, F2 the market; a noren curtain sweeps across while the place changes (NorenCurtain).
## (The hidden place is taken out of the tree: no drawing, no processing. Nothing there needs to keep running yet;
## Milestone 2's game systems live outside the places and never pause.)

const FARM: String = "res://src/features/farm/farm_base.tscn"
const MARKET: String = "res://src/features/market/market_base.tscn"
const FOREST: String = "res://src/features/forest/forest_base.tscn"  # (polish-01 item 26)
const MOUNTAIN: String = "res://src/features/mountain/mountain_base.tscn"  # (polish-03 #39)
const ISLAND: String = "res://src/features/island/island_base.tscn"  # (D832)

var places: Dictionary = {}
var current: StringName = &""
## The player's game (the core loop): its state, its rules, the HUD, the interactions and build mode.
var game: GameState
var hud: GameHud
var play: GamePlay
var build: BuildMode
var title: TitleOverlay
## A new game starts straight into play after the scene reloads (no title in between).
static var skip_title: bool = false
## A new game is being started after a reload: show the naming screen.
static var naming: bool = false
var _discard: bool = false
var _menu: TitleOverlay
## How much bigger than real scale people look in the places (game-flow.md section 5).
const WORLD_CHARACTER_SCALE: float = 1.55
## D243 (the owner: "my Mac is so laggy when the game is on"): frames per second while playing, and while another app
## is in front (the game keeps running: timers are real time, the music plays, only drawing slows). A test run passes
## --keep-speed (its window is usually behind).
const PLAY_FPS: int = 60
const BACKGROUND_FPS: int = 10
var switch_ui: PlaceSwitch
var curtain: NorenCurtain
var _switching: bool = false
## D461: the world is built (the loading screen is gone or going). Tools wait for it before they act.
var loaded: bool = false
## D461: how the loading screen's progress is shared out (the files read, then each build step).
const LOAD_FILES_SHARE: float = 0.55
var _loading: LoadingScreen
var _boot: BootLoader


func _ready() -> void:
	# D1098 (the owner: "a lot is in English though I play in Vietnamese"): the game starts in this scene, never in
	# boot.gd, so the saved language was never applied: everything was built in the computer's language and only what
	# translates itself changed when a language was picked. It is applied first now, before anything is made.
	GameLanguage.apply_saved()
	Controls.apply()  # (D615: the player's own keys)
	MarketCharacter.world_scale = WORLD_CHARACTER_SCALE
	UiStyle.night = true  # (the game's interface: the lantern-night look, D74)
	UiStyle.apply_night_theme()  # (polish-01 item 32: plain buttons, dropdowns, tooltips and fields in it too)
	GraphicsQuality.apply(get_viewport())  # (D195: the 3D drawn smaller and upscaled, Settings > Graphics)
	get_viewport().size_changed.connect(_on_size_changed)  # (D399: its budget; D561 a method: dropped when this is freed)
	TextureBudget.enabled = true  # (D215: characters' pictures at the graphics level's size)
	game = GameState.new()
	if OS.get_cmdline_user_args().has("--no-save"):  # (D1153: probes: nothing ever written, from the first frame)
		game.saving = false
	game.name = "GameState"
	add_child(game)
	game.apply_closed_time()  # (D1053: a new game's clock starts with no closed time; a loaded one sets its own)
	var args: Array = Array(OS.get_cmdline_user_args())
	_keep_speed = args.has("--keep-speed")
	Engine.max_fps = 0 if _keep_speed else PLAY_FPS
	if args.has("--toon-world"):  # (the old toon look on every surface: before/after pictures, D115)
		ToonMaterials.soft_world = false
	var scripted: bool = args.has("--places-capture") or args.any(func(a: String) -> bool: return a.begins_with("--playtest") or a.begins_with("--places-capture") or a.begins_with("--walk-check") or a.begins_with("--build-demo") or a.begins_with("--phase0-demo") or a.begins_with("--orders-demo") or a.begins_with("--day-record-demo") or a.begins_with("--ui-fixes-demo") or a.begins_with("--farm-store-demo") or a.begins_with("--tree-lineup") or a.begins_with("--emblem-lineup") or a.begins_with("--orchard-demo") or a.begins_with("--staff-demo") or a.begins_with("--attraction-demo") or a.begins_with("--waters-demo") or a.begins_with("--extras-demo") or a.begins_with("--playtest-fixes-demo") or a.begins_with("--farm-v2-demo") or a.begins_with("--market-day-demo") or a.begins_with("--live-view-demo") or a.begins_with("--report-demo") or a.begins_with("--cozy-demo") or a.begins_with("--tutorial-demo") or a.begins_with("--session-extras-demo") or a.begins_with("--open-front-demo") or a.begins_with("--soft-street-demo") or a.begins_with("--soft-farm-demo"))
	_scripted = scripted
	if scripted:  # (captures and demos time their own frames: D243's caps stay off)
		_keep_speed = true
		Engine.max_fps = 0
	if scripted:  # (captures and playtests never touch the player's own save: the test copy shares its folder)
		SaveSystem.save_dir = "user://test_saves/"
	elif DevAccount.active:  # (D557: the developer's test account keeps its own save)
		SaveSystem.save_dir = DevAccount.SAVE_DIR
	elif SaveSystem.save_dir == DevAccount.SAVE_DIR:  # (back from it: the player's own game; a probe's folder stays)
		SaveSystem.save_dir = "user://saves/"
	var dev_skipped: bool = skip_title and DevAccount.active
	var had_save: bool = SaveSystem.has_slot(SaveSystem.MAIN_SLOT)
	if args.has("--new-game") or scripted or not game.load_game():
		_starter_game()
	game.market_always_open = scripted and not args.any(func(a: String) -> bool: return a.begins_with("--market-day-demo") or a.begins_with("--live-view-demo") or a.begins_with("--report-demo") or a.begins_with("--cozy-demo") or a.begins_with("--tutorial-demo") or a.begins_with("--session-extras-demo") or a.begins_with("--open-front-demo") or a.begins_with("--soft-street-demo") or a.begins_with("--soft-farm-demo"))
	if Backend.local() != null:
		MarketRules.new(game).register(Backend.local())
	if not scripted:  # (D461: a loading screen while the files are read on threads; captures and demos build at once)
		await _read_files()
	places[&"farm"] = (load(FARM) as PackedScene).instantiate()
	places[&"market"] = (load(MARKET) as PackedScene).instantiate()
	places[&"forest"] = (load(FOREST) as PackedScene).instantiate()
	places[&"mountain"] = (load(MOUNTAIN) as PackedScene).instantiate()
	places[&"island"] = (load(ISLAND) as PackedScene).instantiate()  # (D832: the Lighthouse Island)
	for p: Node in places.values():
		(p as PlaceBase).game = game
	hud = GameHud.new()
	hud.game = game
	add_child(hud)
	hud.menu_pressed.connect(_open_menu)
	hud.turn_pressed.connect(func(direction: int) -> void:
		if places.has(current):
			(places[current] as PlaceBase).camera.turn(direction))
	var sounds := GameSounds.new()
	sounds.name = "GameSounds"
	add_child(sounds)
	var game_audio := GameAudio.new()  # (D231: music, ambient and voices)
	game_audio.name = "GameAudio"
	game_audio.places = self
	add_child(game_audio)
	play = GamePlay.new()
	play.name = "GamePlay"
	play.sounds = sounds
	play.audio = game_audio
	play.game = game
	play.hud = hud
	play.places = self
	build = BuildMode.new()
	build.name = "BuildMode"
	build.game = game
	build.hud = hud
	build.play = play
	play.build = build
	var builder := MarketBuilder.new()
	builder.name = "MarketBuilder"
	builder.play = play
	builder.hud = hud
	builder.game = game
	play.builder = builder
	play.add_child(builder)
	add_child(play)
	add_child(build)
	(places[&"market"] as MarketBase).play = play
	switch_ui = PlaceSwitch.new()
	switch_ui.switch_requested.connect(switch_to)
	switch_ui.map_requested.connect(open_world_map)
	add_child(switch_ui)
	curtain = NorenCurtain.new()
	add_child(curtain)
	var fresh: bool = not scripted and game.goals_done.is_empty() and game.goal_progress.is_empty()
	# (the farm first, to make goods; the market when it is open: D102)
	var first: StringName = &"farm" if OS.get_cmdline_user_args().has("--farm") or fresh or (game.market_open_at <= 0 and not game.market_always_open) else &"market"
	if _loading != null:
		await _loading_step(0.62, tr("Opening the market…") if first == &"market" else tr("Waking the farm…"), 0.8, 3.0)
	await _show(first)
	if _loading != null and first != &"farm":  # (D418's farm, built here behind the loading screen, not on Continue)
		await _loading_step(0.82, tr("Waking the farm…"), 0.95, 3.0)
		await _prewarm(&"farm")
	if not scripted:  # (D237: the spirits' effect shaders compiled now, not when the first one appears)
		var warmup := EffectWarmup.new()
		warmup.place = places[first]
		add_child(warmup)
	if not scripted and not skip_title:
		title = TitleOverlay.new()
		title.has_save = had_save
		title.continue_pressed.connect(_start)
		title.dev_account_pressed.connect(func(fresh_start: bool) -> void:  # (D557)
			DevAccount.active = true
			if fresh_start:
				DirAccess.make_dir_recursive_absolute(DevAccount.SAVE_DIR)
				DirAccess.remove_absolute(DevAccount.SAVE_DIR + SaveSystem.slot_path(SaveSystem.MAIN_SLOT).get_file())
			_discard = true  # (the player's own game is saved as it was, not again)
			skip_title = true
			get_tree().reload_current_scene())
		title.new_game_pressed.connect(func() -> void:
			if had_save:
				_discard = true  # (the old game is not saved again on the way out)
				DirAccess.remove_absolute(SaveSystem.slot_path(SaveSystem.MAIN_SLOT))
				skip_title = true
				naming = true
				get_tree().reload_current_scene()
			else:
				_name_new_game())
		add_child(title)
		hud.visible = false
		switch_ui.visible = false
	skip_title = false
	if _loading != null:
		await _loading_step(0.95, tr("Waking the townsfolk…"))
		await _warm_characters()  # (D960)
		await _loading_step(0.97, tr("Lighting the lanterns…"))
		if game.rules is MarketRules:  # (D575: the rules' market grid read from the land now, 0.7 s once, not on the first build)
			(game.rules as MarketRules).market_grid()
		await BuildBudget.finish()  # (what the builders deferred runs now, on the finished places, one a frame)
		for p: Node in places.values():
			while p is PlaceBase and (p as PlaceBase).land_busy:
				await get_tree().process_frame
		process_mode = Node.PROCESS_MODE_INHERIT  # (the game's first frames run behind the screen, not on the title)
		get_viewport().disable_3d = false  # (drawn again a few frames before the fade: its shaders ready for the title)
		for i: int in 4:
			await get_tree().process_frame
		_loading.finish()
		_boot.release()  # (the places hold what they use now; D215's smaller pictures let the full ones go)
		get_tree().create_timer(2.0).timeout.connect(_boot.save_snapshot)  # (next start's list, once things settle)
	loaded = true
	EventBus.language_changed.connect(_language_changed)  # (D1098)
	if _resume_play and not dev_skipped:
		_start.call_deferred()
	_resume_play = false
	if dev_skipped:  # (D557: the dev account: built the first time, then played)
		if not had_save:
			hud.visible = false
			var dev := DevAccount.new()
			add_child(dev)
			await dev.run(self)
			skip_title = true
			get_tree().reload_current_scene()
			return
		_start.call_deferred()
	if naming and not scripted:  # (a new game after the old one was cleared: name it first)
		naming = false
		hud.visible = false
		switch_ui.visible = false
		_name_new_game.call_deferred()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--playtest="):
			var test := Playtest.new()
			add_child(test)
			test.run.call_deferred(self, arg.trim_prefix("--playtest="))
		if arg.begins_with("--extras-demo="):
			var ed := ExtrasDemo.new()
			add_child(ed)
			ed.run.call_deferred(self, arg.trim_prefix("--extras-demo="))
		if arg.begins_with("--waters-demo="):
			var wd := WatersDemo.new()
			add_child(wd)
			wd.run.call_deferred(self, arg.trim_prefix("--waters-demo="))
		if arg.begins_with("--attraction-demo="):
			var ad := AttractionDemo.new()
			add_child(ad)
			ad.run.call_deferred(self, arg.trim_prefix("--attraction-demo="))
		if arg.begins_with("--staff-demo="):
			var sd2 := StaffDemo.new()
			add_child(sd2)
			sd2.run.call_deferred(self, arg.trim_prefix("--staff-demo="))
		if arg.begins_with("--orchard-demo="):
			var od2 := OrchardDemo.new()
			add_child(od2)
			od2.run.call_deferred(self, arg.trim_prefix("--orchard-demo="))
		if arg.begins_with("--emblem-lineup="):
			var el := TreeLineup.new()
			add_child(el)
			el.run_emblems.call_deferred(self, arg.trim_prefix("--emblem-lineup="))
		if arg.begins_with("--soft-farm-demo="):
			var sf := SoftFarmDemo.new()
			add_child(sf)
			sf.run.call_deferred(self, arg.trim_prefix("--soft-farm-demo="))
		if arg.begins_with("--soft-street-demo="):
			var ss := SoftStreetDemo.new()
			add_child(ss)
			ss.run.call_deferred(self, arg.trim_prefix("--soft-street-demo="))
		if arg.begins_with("--open-front-demo="):
			var of := OpenFrontDemo.new()
			add_child(of)
			of.run.call_deferred(self, arg.trim_prefix("--open-front-demo="))
		if arg.begins_with("--session-extras-demo="):
			var se := SessionExtrasDemo.new()
			add_child(se)
			se.run.call_deferred(self, arg.trim_prefix("--session-extras-demo="))
		if arg.begins_with("--cozy-demo="):
			var cz := CozyDemo.new()
			add_child(cz)
			cz.run.call_deferred(self, arg.trim_prefix("--cozy-demo="))
		if arg.begins_with("--report-demo="):
			var rd := ReportDemo.new()
			add_child(rd)
			rd.run.call_deferred(self, arg.trim_prefix("--report-demo="))
		if arg.begins_with("--live-view-demo="):
			var lv := LiveViewDemo.new()
			add_child(lv)
			lv.run.call_deferred(self, arg.trim_prefix("--live-view-demo="))
		if arg.begins_with("--market-day-demo="):
			var md := MarketDayDemo.new()
			add_child(md)
			md.run.call_deferred(self, arg.trim_prefix("--market-day-demo="))
		if arg.begins_with("--farm-v2-demo="):
			var fv := FarmV2Demo.new()
			add_child(fv)
			fv.run.call_deferred(self, arg.trim_prefix("--farm-v2-demo="))
		if arg.begins_with("--playtest-fixes-demo="):
			var pf := PlaytestFixesDemo.new()
			add_child(pf)
			pf.run.call_deferred(self, arg.trim_prefix("--playtest-fixes-demo="))
		if arg.begins_with("--tree-lineup="):
			var tl := TreeLineup.new()
			add_child(tl)
			tl.run.call_deferred(self, arg.trim_prefix("--tree-lineup="))
		if arg.begins_with("--farm-store-demo="):
			var fs := FarmStoreDemo.new()
			add_child(fs)
			fs.run.call_deferred(self, arg.trim_prefix("--farm-store-demo="))
		if arg.begins_with("--ui-fixes-demo="):
			var uf := UiFixesDemo.new()
			add_child(uf)
			uf.run.call_deferred(self, arg.trim_prefix("--ui-fixes-demo="))
		if arg.begins_with("--day-record-demo="):
			var dd := DayRecordDemo.new()
			add_child(dd)
			dd.run.call_deferred(self, arg.trim_prefix("--day-record-demo="))
		if arg.begins_with("--orders-demo="):
			var od := OrdersDemo.new()
			add_child(od)
			od.run.call_deferred(self, arg.trim_prefix("--orders-demo="))
		if arg.begins_with("--build-demo="):
			var demo := BuildDemo.new()
			add_child(demo)
			demo.run.call_deferred(self, arg.trim_prefix("--build-demo="))
		if arg.begins_with("--walk-check"):
			var check := WalkCheck.new()
			add_child(check)
			check.run.call_deferred(self, 160.0)
		if arg.begins_with("--places-capture="):
			var capture := PlacesCapture.new()
			add_child(capture)
			capture.run.call_deferred(self, arg.trim_prefix("--places-capture="))


## D461: the loading screen comes up and the files the places use are read on background threads (BootLoader), the
## screen moving all the while.
func _read_files() -> void:
	_loading = LoadingScreen.new()
	_loading.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_loading)
	# D462: while the places are half built, the game's own nodes wait (only the loading screen moves); the builders
	# give the screen a frame every BuildBudget.SLICE_MS
	process_mode = Node.PROCESS_MODE_DISABLED
	get_viewport().disable_3d = true  # (the world is not drawn behind the screen while it is built: smoother frames)
	BuildBudget.start()
	_loading.set_status(tr("Gathering the goods…"))
	await get_tree().process_frame  # (the screen is drawn before the disk work starts)
	_boot = BootLoader.new()
	_boot.start(PackedStringArray([FARM, MARKET, FOREST, MOUNTAIN]))
	while not _boot.done():
		_loading.set_progress(_boot.poll() * LOAD_FILES_SHARE)
		await get_tree().process_frame
	_loading.set_progress(LOAD_FILES_SHARE)


## D461: one build step's progress and words, drawn before the step (which may take a moment) starts.
## D960 (the owner: "run it again", the editor closed): the first seconds after Continue stalled 50–500 ms at a time:
## each person's first build (their face, their animation fixes, their textures fitted, their materials made, all kept
## after) came as they first walked in. Behind the loading screen now: every cast member built once, hidden, a few a
## frame, then freed; and the milestones' totals (the waters read from the land, ~0.3 s the first time) counted once.
func _warm_characters() -> void:
	var market := places.get(&"market") as Node3D
	if market == null or not market.is_inside_tree():
		market = places.get(current) as Node3D
	if market == null:
		return
	var holder := Node3D.new()
	holder.name = "WarmCast"
	holder.visible = false
	market.add_child(holder)
	var n: int = 0
	for file: String in ResourceLoader.list_directory("res://data/characters"):
		if not file.contains(".tres"):
			continue
		var data := load("res://data/characters".path_join(file.trim_suffix(".remap"))) as CastCharacterData
		if data == null or data.model == null:
			continue
		var c := MarketCharacter.new()
		c.model_scene = data.model
		c.colour_texture = data.colour_texture
		holder.add_child(c)
		n += 1
		if n % 6 == 0:
			await get_tree().process_frame
	holder.queue_free()
	if game != null:
		for k: String in Extras.MILESTONES:
			Extras.milestone(game, k)
	await get_tree().process_frame


func _loading_step(progress: float, text: String, next: float = -1.0, seconds: float = 0.0) -> void:
	_loading.set_progress(progress)
	_loading.set_status(text)
	if next > progress:
		_loading.creep(next, seconds)
	await get_tree().process_frame
	await get_tree().process_frame


## D462: waits until a place is built (at once outside the loading, where nothing pauses).
func _built(place: Node) -> void:
	while place is PlaceBase and not (place as PlaceBase).is_built and is_instance_valid(place):
		await get_tree().process_frame


## Shows a place, with the curtain (nothing happens if it is already shown or a switch is under way).
## D418 (the owner 12 Dec: "make sure the farm helpers keep working when the player is not there"): a place is built
## the first time it is shown; the farm's helpers work from its fields, trees and buildings, so if the game starts
## elsewhere the farm is built once now (in for a frame, out again) and the place on screen keeps its camera.
func _prewarm(place: StringName) -> void:
	var n: Node = places.get(place)
	if n == null or n.is_inside_tree() or (n is PlaceBase and (n as PlaceBase).layout != null):
		return
	add_child(n)
	move_child(n, 0)
	await _built(n)
	if BuildBudget.active:  # (D462: what the builders deferred runs while the farm is still in the tree)
		await BuildBudget.finish()
	await get_tree().process_frame
	if current != place and n.is_inside_tree():
		remove_child(n)
		var here := places.get(current) as PlaceBase
		if here != null and here.is_inside_tree():
			for cam: Node in here.find_children("*", "Camera3D", true, false):  # (its camera rig's own camera)
				(cam as Camera3D).make_current()
				break


func switch_to(place: StringName) -> void:
	if place == current or _switching or not places.has(place):
		switch_ui.show_place(current)
		return
	# (polish-05 §5, D1258: Hoshimi-jima is reached only on the mothership, and left only on it: leaving asks first)
	if play != null and game != null and play.sea_ui != null and Voyages.mothership(game):
		if place == &"island" and not Voyages.on_island(game):
			switch_ui.show_place(current)
			if Voyages.ready(game):
				play.sea_ui.sail(true)  # (D1381: from wherever the player is: the sea crossing's own screen)
			else:
				play.sea_ui.open_mothership()  # (D1375: the crew to hire first)
			return
		if place != &"island" and Voyages.on_island(game):
			switch_ui.show_place(current)
			if place_list != null and is_instance_valid(place_list):  # (D1381: the Map closed first: the question on top)
				place_list.queue_free()
				place_list = null
			if await play.sea_ui.ask_leave():
				play.sea_ui.sail(false, place)  # (back to the place chosen, not always the market)
			return
	await _go(place, curtain)


## D1381: the sea crossing to Hoshimi-jima or back (the rules already agreed: Voyages' travel), from wherever the
## player is, to `place`, behind the voyage's own screen (VoyageCurtain), not the land's noren.
func voyage(place: StringName, to_island: bool) -> void:
	if _switching or not places.has(place):
		return
	if voyage_curtain == null:
		voyage_curtain = VoyageCurtain.new()
		add_child(voyage_curtain)
	voyage_curtain.to_island = to_island
	if place == current:  # (already there: the crossing shown all the same)
		voyage_curtain.play()
		await voyage_curtain.finished
		return
	await _go(place, voyage_curtain)


var voyage_curtain: VoyageCurtain


## A place change behind a curtain (the noren, or the voyage's).
func _go(place: StringName, by: Node) -> void:
	_switching = true
	hud.close_popups()
	if play != null:
		play.empty_hands()
		# (polish-03: leaving a place closes its build mode: what was done is kept, the unpaid cart is not bought)
		if play.builder != null and play.builder.active:
			await play.builder.finish(true, false)
		if play.build != null and play.build.active:
			await play.build.finish(true, false)
	by.set(&"hold", true)  # (D961: across until the place is built and shown)
	by.connect(&"covered", func() -> void:
		await _show(place)
		by.set(&"hold", false), CONNECT_ONE_SHOT)
	by.call(&"play")
	await Signal(by, &"finished")
	_switching = false


func _show(place: StringName) -> void:
	if current != &"" and (places[current] as Node).is_inside_tree():
		remove_child(places[current])
	current = place
	add_child(places[place])
	move_child(places[place], 0)
	await _built(places[place])
	if place == &"mountain" and play != null:  # (D961: its clearing's objects built behind the curtain, not after it)
		play._mountain_view()
	switch_ui.show_place(place)
	if hud != null:
		hud.set_place(place)
		hud.atmosphere = (places[&"market"] as PlaceBase).atmosphere() if (places[&"market"] as PlaceBase).layout != null else 0
		hud.panel.hide_panel()
	if place == &"forest" and play != null:
		play.guide("forest")  # (its first visit: what grows here)
	if place == &"island" and game != null:  # (D915: "Sail to the island", a chapter's goal)
		game.record(&"island_visit")
	if place == &"mountain" and game != null:  # (polish-05 Chapter 13: "Open the mountain on the World Map")
		game.record(&"mountain_visit")


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not loaded or key == null or not key.pressed or key.echo:
		return
	# (D615: the player's own keys: Controls)
	if Controls.pressed(event, &"hibi_go_farm"):
		switch_to(&"farm")
	elif Controls.pressed(event, &"hibi_go_market"):
		switch_to(&"market")
	elif Controls.pressed(event, &"hibi_go_forest"):
		switch_to(&"forest")
	elif Controls.pressed(event, &"hibi_map"):  # (the list of places: the owner, 12 Dec)
		open_world_map()
	elif Controls.pressed(event, &"hibi_skills"):  # (D608, the owner: "a shortcut key for the skill tree")
		if play != null and title == null:
			play.open_skill_tree()
	elif key.keycode == KEY_TAB:  # (the Toolkit takes Tab first when it is shown; else Tab swaps the farm and the market)
		switch_to(&"market" if current != &"market" else &"farm")
	elif key.keycode == KEY_ESCAPE:
		# (D1288, the owner: "Esc during a reward card's countdown opened the Settings menu"): the menu never opens while a
		# pop-up is on screen; Esc belongs to the pop-up
		for n: Node in get_tree().get_nodes_in_group(ModalGate.GROUP):
			if n.is_inside_tree() and not n.is_queued_for_deletion() and ModalGate._shown(n) and not n.has_meta(&"modal_aside"):
				return
		_open_menu()


## The Map button (or M): D496 (the owner chose an illustrated ezu map): the painted map with a pin on each place
## (WorldMap; the places and their rules are PlaceList's); a place chosen there is travelled to (the noren curtain,
## like every place switch).
var place_list: Node


func open_world_map() -> void:
	if title != null or (place_list != null and is_instance_valid(place_list) and not place_list.is_queued_for_deletion()):
		return
	hud.close_popups()
	play.close_window()
	var map := WorldMap.new()
	map.current = current
	map.level = game.level
	map.on_travel = func(place: StringName) -> void:
		if PlaceList.is_open_place(place, game.level) and places.has(place):
			switch_to(place)
	add_child(map)
	place_list = map


## Esc in play (nothing else took it): the game menu.
func _open_menu() -> void:
	if title != null or is_instance_valid(_menu):
		return
	get_viewport().set_input_as_handled()
	hud.close_popups()
	_menu = TitleOverlay.new()
	_menu.in_game = true
	_menu.achievements_pressed.connect(func() -> void:
		_menu.queue_free()
		play.open_achievements())
	_menu.to_title_pressed.connect(func() -> void:
		game.save_game()
		DevAccount.active = false  # (D557: the title shows the player's own game again)
		get_tree().reload_current_scene())
	_menu.dev_scene_pressed.connect(func(path: String) -> void:  # (Settings, Developer: saved first, then the tool)
		game.save_game()
		get_tree().change_scene_to_file(path))
	add_child(_menu)


## D1098: another language chosen (on the title or in Settings): many words are put in once when made (captions,
## cards), so the whole game is made again in it: the scene reloads (the game saved on the way out), straight back into
## play when it was under way.
func _language_changed(_code: String) -> void:
	if not loaded or _reloading_for_language or _scripted:  # (captures switch languages themselves)
		return
	_reloading_for_language = true
	skip_title = title == null
	_resume_play = title == null
	get_tree().reload_current_scene.call_deferred()


var _reloading_for_language: bool = false
var _scripted: bool = false
static var _resume_play: bool = false  # (D1098: reloaded for a language while playing: play goes on at once)


## Play begins: the title goes, the HUD and the place switch come.
func _start() -> void:
	if title != null:
		title.queue_free()
		title = null
	_prewarm(&"farm")  # (D418: the farm's helpers work from the first minute; D461: already built while loading)
	hud.visible = true
	switch_ui.visible = true
	_show_names.call_deferred()
	# (D418, the owner: "everything stops when the game is quit or closed": no sales while it was closed; the market
	# sells while the game runs, wherever the player is: D405)
	game.tutorial_step = -1  # (polish-03 #35: the chapters are the tutorial; an older save's tutorial is over)
	# D962: a new game first learns the camera (the Coach), then its first chapter's scene; a game under way goes on
	if game.story_seen.is_empty() and not game.guides_seen.has("camera_lesson") and not _keep_speed:
		pass  # (the Coach plays the intro once the lesson is done)
	else:
		if not game.guides_seen.has("camera_lesson"):
			game.guides_seen.append("camera_lesson")
		play.play_intro()  # (the story: the current chapter's opening scene, once)


## A new game: name the market and farm, choose the tutorial, then play.
func _name_new_game() -> void:
	if title != null:
		title.visible = false
	var screen := NameScreen.new()
	add_child(screen)
	screen.chosen.connect(func(town_name: String, _with_tutorial: bool) -> void:
		game.town_name = town_name
		game.tutorial_step = -1
		game.quick_start = true  # (polish-03 #35: the first chapter goes quickly)
		_show_names()
		game.save_game()
		_start())


## The market's and the farm's name on their signs.
func _show_names() -> void:
	for p: Node in places.values():
		if p.has_method(&"show_name"):
			p.show_name(game.town_name)


func _process(delta: float) -> void:
	if title != null and places.has(current):  # (the market turns slowly behind the title)
		(places[current] as PlaceBase).camera.yaw_offset += delta * 0.05


## A new player's start: enough coins to build the first shops and stock them (the owner, 8 Dec: "too little money,
## can not do anything"), seeds, rice and daikon to begin with.
func _starter_game() -> void:
	game.quick_start = true  # (polish-03 #35: the first chapter goes quickly)
	game.coins = GameState.STARTER_COINS
	game.storehouse = {"rice": 10, "daikon": 6}
	# D962 (the owner: "on first entering it should be the start of the day"): the clock set to 7 in the morning
	game.time_shift = 0
	game.apply_time_shift()
	var now_min: float = (get_node("/root/GameClock") as Node).call(&"minute_of_day") if has_node("/root/GameClock") else 0.0
	game.time_shift = int(round(fposmod(7.0 * 60.0 - now_min, 1440.0)))
	game.apply_time_shift()
	game.market_open_at = MarketRules.day_start(MarketRules.game_day(game.now()))  # (its first day: today, as the clock now reads)
	game.today = {}
	game.seeds = GameState.STARTER_SEEDS.duplicate()
	# the market built from scratch (D75): the story's ruins and the old road, the first pieces to place for free
	MarketWorld.seed_new_game(game)
	game.residents = ["c04_fumi", "c01_hana"]


var _keep_speed: bool = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and game != null and not _discard:
		game.save_game()
	if not _keep_speed and what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Engine.max_fps = BACKGROUND_FPS
	elif not _keep_speed and what == NOTIFICATION_APPLICATION_FOCUS_IN:
		Engine.max_fps = PLAY_FPS


func _exit_tree() -> void:
	if _boot != null:
		_boot.wait_snapshot()
	MeshMerge.finish_writes()
	Engine.max_fps = 0
	MarketCharacter.world_scale = 1.0
	UiStyle.night = false
	if game != null and not _discard and not OS.get_cmdline_user_args().has("--new-game"):
		game.save_game()
	for place: Node in places.values():  # (the hidden place is not in the tree: free it too)
		if is_instance_valid(place) and not place.is_inside_tree():
			place.free()


## D399: the window's size changed: the render scale's budget again. (D561: a method, not a lambda holding this node:
## the window outlives a reload, and the old Places' lambda raised "Lambda capture was freed".)
func _on_size_changed() -> void:
	GraphicsQuality.apply_scale(get_viewport())
