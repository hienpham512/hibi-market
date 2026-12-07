class_name Places
extends Node
## The main scene (world.md 3 and 14): the farm and the market, both kept (each keeps its camera view, its time and
## what is going on), one shown at a time. The switch: the plaques at the top (PlaceSwitch), Tab toggles, F1 the
## farm, F2 the market; a noren curtain sweeps across while the place changes (NorenCurtain).
## (The hidden place is taken out of the tree: no drawing, no processing. Nothing there needs to keep running yet;
## Milestone 2's game systems live outside the places and never pause.)

const FARM: String = "res://src/features/farm/farm_base.tscn"
const MARKET: String = "res://src/features/market/market_base.tscn"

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
var _discard: bool = false
var _menu: TitleOverlay
## How much bigger than real scale people look in the places (game-flow.md section 5).
const WORLD_CHARACTER_SCALE: float = 1.55
var switch_ui: PlaceSwitch
var curtain: NorenCurtain
var _switching: bool = false


func _ready() -> void:
	MarketCharacter.world_scale = WORLD_CHARACTER_SCALE
	UiStyle.night = true  # (the game's interface: the lantern-night look, D74)
	game = GameState.new()
	game.name = "GameState"
	add_child(game)
	var args: Array = Array(OS.get_cmdline_user_args())
	var scripted: bool = args.has("--places-capture") or args.any(func(a: String) -> bool: return a.begins_with("--playtest") or a.begins_with("--places-capture") or a.begins_with("--walk-check"))
	if scripted:  # (captures and playtests never touch the player's own save: the test copy shares its folder)
		SaveSystem.save_dir = "user://test_saves/"
	var had_save: bool = SaveSystem.has_slot(SaveSystem.MAIN_SLOT)
	if args.has("--new-game") or scripted or not game.load_game():
		_starter_game()
	if Backend.local() != null:
		MarketRules.new(game).register(Backend.local())
	places[&"farm"] = (load(FARM) as PackedScene).instantiate()
	places[&"market"] = (load(MARKET) as PackedScene).instantiate()
	for p: Node in places.values():
		(p as PlaceBase).game = game
	hud = GameHud.new()
	hud.game = game
	add_child(hud)
	hud.menu_pressed.connect(_open_menu)
	var sounds := GameSounds.new()
	sounds.name = "GameSounds"
	add_child(sounds)
	play = GamePlay.new()
	play.name = "GamePlay"
	play.sounds = sounds
	play.game = game
	play.hud = hud
	play.places = self
	build = BuildMode.new()
	build.name = "BuildMode"
	build.game = game
	build.hud = hud
	build.play = play
	play.build = build
	add_child(play)
	add_child(build)
	(places[&"market"] as MarketBase).play = play
	switch_ui = PlaceSwitch.new()
	switch_ui.switch_requested.connect(switch_to)
	add_child(switch_ui)
	curtain = NorenCurtain.new()
	add_child(curtain)
	var fresh: bool = not scripted and game.goals_done.is_empty() and game.goal_progress.is_empty()
	var first: StringName = &"farm" if OS.get_cmdline_user_args().has("--farm") or fresh else &"market"
	_show(first)
	if not scripted and not skip_title:
		title = TitleOverlay.new()
		title.has_save = had_save
		title.continue_pressed.connect(_start)
		title.new_game_pressed.connect(func() -> void:
			if had_save:
				_discard = true  # (the old game is not saved again on the way out)
				DirAccess.remove_absolute(SaveSystem.slot_path(SaveSystem.MAIN_SLOT))
				skip_title = true
				get_tree().reload_current_scene()
			else:
				_start())
		add_child(title)
		hud.visible = false
		switch_ui.visible = false
	skip_title = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--playtest="):
			var test := Playtest.new()
			add_child(test)
			test.run.call_deferred(self, arg.trim_prefix("--playtest="))
		if arg.begins_with("--walk-check"):
			var check := WalkCheck.new()
			add_child(check)
			check.run.call_deferred(self, 160.0)
		if arg.begins_with("--places-capture="):
			var capture := PlacesCapture.new()
			add_child(capture)
			capture.run.call_deferred(self, arg.trim_prefix("--places-capture="))


## Shows a place, with the curtain (nothing happens if it is already shown or a switch is under way).
func switch_to(place: StringName) -> void:
	if place == current or _switching or not places.has(place):
		switch_ui.show_place(current)
		return
	_switching = true
	curtain.covered.connect(func() -> void: _show(place), CONNECT_ONE_SHOT)
	curtain.play()
	await curtain.finished
	_switching = false


func _show(place: StringName) -> void:
	if current != &"" and (places[current] as Node).is_inside_tree():
		remove_child(places[current])
	current = place
	add_child(places[place])
	move_child(places[place], 0)
	switch_ui.show_place(place)
	if hud != null:
		hud.atmosphere = (places[&"market"] as PlaceBase).atmosphere() if (places[&"market"] as PlaceBase).layout != null else 0
		hud.panel.hide_panel()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_TAB:
			switch_to(&"market" if current == &"farm" else &"farm")
		KEY_F1:
			switch_to(&"farm")
		KEY_F2:
			switch_to(&"market")
		KEY_ESCAPE:
			_open_menu()


## Esc in play (nothing else took it): the game menu.
func _open_menu() -> void:
	if title != null or is_instance_valid(_menu):
		return
	get_viewport().set_input_as_handled()
	_menu = TitleOverlay.new()
	_menu.in_game = true
	_menu.to_title_pressed.connect(func() -> void:
		game.save_game()
		get_tree().reload_current_scene())
	add_child(_menu)


## Play begins: the title goes, the HUD and the place switch come.
func _start() -> void:
	if title != null:
		title.queue_free()
		title = null
	hud.visible = true
	switch_ui.visible = true
	if game.saved_at > 0:  # (a game continued: what the shelves sold while it was closed)
		var away: BackendResult = await play.ask(&"away_sales", {})
		if away.accepted and int(away.data.sold) > 0:
			hud.toast(tr("While you were away: %d sold, +%d銭") % [int(away.data.sold), int(away.data.earned)])
	play.play_intro()  # (the story: the current chapter's opening scene, once)


func _process(delta: float) -> void:
	if title != null and places.has(current):  # (the market turns slowly behind the title)
		(places[current] as PlaceBase).camera.yaw_offset += delta * 0.05


## A new player's start: some coins, a few seeds' worth, rice and daikon to begin with.
func _starter_game() -> void:
	game.coins = 120
	game.storehouse = {"rice": 6, "daikon": 3}
	# the quiet town: Okane-san's vegetable store and two old homes still lived in (Grandma Fumi and Hana); every other
	# business spot an empty lot (game-flow.md, chapter 2)
	game.lots = {"vegetable": "vegetable_store"}
	var layout := load(MarketBase.LAYOUT) as PlaceLayout
	var near: Array = []
	for slot: BuildingSlot in layout.buildings:
		if not ["vegetable", "sweets", "tea"].has(String(slot.id)):
			near.append(slot)
	near.sort_custom(func(a: BuildingSlot, b: BuildingSlot) -> bool: return a.position.length() < b.position.length())
	for i: int in mini(2, near.size()):
		game.lots[String((near[i] as BuildingSlot).id)] = "home_machiya_a" if i == 0 else "home_machiya_b"
	game.residents = ["c04_fumi", "c01_hana"]


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and game != null and not _discard:
		game.save_game()


func _exit_tree() -> void:
	MarketCharacter.world_scale = 1.0
	UiStyle.night = false
	if game != null and not _discard and not OS.get_cmdline_user_args().has("--new-game"):
		game.save_game()
	for place: Node in places.values():  # (the hidden place is not in the tree: free it too)
		if is_instance_valid(place) and not place.is_inside_tree():
			place.free()
