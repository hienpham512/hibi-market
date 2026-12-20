extends "res://tests/test_case.gd"
## D1311: the market's touches open with the game's steps, are told once, and are drawn by day and by night.

var clock: FixedUtcClock
var game: GameState
var backend: LocalBackend


func _setup() -> void:
	clock = FixedUtcClock.new()
	clock.time = 1_800_000_000
	UtcClock.set_shared(clock)
	game = GameState.new()
	game.saving = false
	game.load_data()
	game.today = DayRecord.fresh(0)
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func _seen(id: String) -> BackendResult:
	return backend.submit(BackendRequest.new(&"touch_seen", {"id": id}))


func test_touches_open_with_the_steps() -> void:
	_setup()
	game.level = 6
	game.chapter = 5
	assert_true(MarketTouches.open_ids(game).is_empty(), "none at the start")
	assert_eq(_seen("goldfish").error, &"locked", "not before level 7")
	game.level = 7
	assert_eq(MarketTouches.open_ids(game), ["goldfish"] as Array[String], "level 7: the goldfish lanterns")
	game.chapter = 13
	assert_true(MarketTouches.is_open(game, "kites"), "chapter 12 done: festival flags and river lanterns")
	assert_false(MarketTouches.is_open(game, "mountain"), "the mountain chapter not yet done")
	game.chapter = 14
	assert_true(MarketTouches.is_open(game, "mountain"), "the mountain chapter done: hawks and fireflies")
	assert_false(MarketTouches.is_open(game, "harbour"), "no mothership yet")
	game.sea["mothership"] = true
	assert_true(MarketTouches.is_open(game, "harbour"), "the mothership: gulls and fireworks")
	_teardown()


func test_a_touch_is_told_once() -> void:
	_setup()
	game.level = 7
	assert_true(_seen("goldfish").accepted, "told")
	assert_true(MarketTouches.seen(game, "goldfish"), "recorded")
	assert_eq(_seen("goldfish").error, &"already_claimed", "once")
	_teardown()


func test_the_view_draws_day_and_night() -> void:
	var v := MarketTouchesView.new()
	var host := Node3D.new()
	Engine.get_main_loop().root.add_child(host)
	host.add_child(v)
	var all: Array[String] = ["goldfish", "kites", "mountain", "harbour"]
	v.sync(all, false)
	var day_n: int = v.get_child_count()
	assert_true(day_n > 0, "by day: kites, flags, hawks, gulls")
	v._process(0.5)
	v.sync(all, true)
	await Engine.get_main_loop().process_frame
	assert_true(v.get_child_count() > 0, "by night: goldfish, fireflies (no river here)")
	v._sea_at = Vector3.ZERO
	v._firework_in = 0.0
	v._process(0.1)
	assert_true(v.get_children().any(func(c: Node) -> bool: return c is GPUParticles3D), "a firework over the sea")
	host.free()


## D1327 (the owner: "the little lantern festival at level 7: kites by day, lanterns floating by night").
func test_level_seven_kites_by_day_lanterns_by_night() -> void:
	var v := MarketTouchesView.new()
	var host := Node3D.new()
	Engine.get_main_loop().root.add_child(host)
	host.add_child(v)
	var only: Array[String] = ["goldfish"]
	v.sync(only, false)
	var kinds: Array = v._movers.map(func(m: Dictionary) -> String: return String(m.kind))
	assert_true(kinds.has("kite"), "by day: kites")
	assert_false(kinds.has("fish"), "no lanterns by day")
	assert_true(_count(v, "PrismMesh") > 10, "by day: festival flags too (D1332)")
	assert_true(v.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh is PrismMesh).is_empty(),
		"D1359: drawn in one batch, not a node each")
	v.sync(only, true)
	kinds = v._movers.map(func(m: Dictionary) -> String: return String(m.kind))
	assert_true(kinds.has("fish"), "by night: goldfish lanterns floating")
	await Engine.get_main_loop().process_frame
	assert_true(_count(v, "SphereMesh") > 10, "by night: strings of lanterns (D1332)")
	assert_true(v.find_children("*", "OmniLight3D", true, false).size() <= MarketTouchesView.LIGHTS_MOST, "D1359: a few real lights")
	assert_false(kinds.has("kite"), "no kites by night")
	host.free()


## D1329: the other touches are told on a card: its title, words and one "Lovely" button that closes it.
func test_a_touch_card_tells_and_closes() -> void:
	var t: Dictionary = MarketTouches.of("mountain")
	var card := NeedCard.new()
	card.icon_id = String(t.icon)
	card.title_text = "The market celebrates: " + String(t.name)
	card.body = String(t.text)
	card.later_words = "Lovely"
	Engine.get_main_loop().root.add_child(card)
	var texts: Array = card.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.has("The market celebrates: Hawks and fireflies"), "its title")
	var buttons: Array = card.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Lovely")
	assert_eq(buttons.size(), 1, "one Lovely button")
	assert_false(card.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Not now"), "no Not now")
	card.free()



## D1332: the player can turn the touches off (this device's settings).
func test_the_setting_turns_them_off() -> void:
	var before: String = MarketTouches.settings_path
	MarketTouches.settings_path = "user://test_touches_settings.cfg"
	assert_true(MarketTouches.shown(), "on by default")
	MarketTouches.set_shown(false)
	assert_false(MarketTouches.shown(), "off once turned off")
	MarketTouches.set_shown(true)
	assert_true(MarketTouches.shown(), "on again")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MarketTouches.settings_path))
	MarketTouches.settings_path = before


## D1335: the decorations cover all the land the player owns: buying a plot redraws them, more of them, some on it.
func test_bought_land_gets_decorations_too() -> void:
	var v := MarketTouchesView.new()
	var mk := MarketBase.new()
	mk.world = MarketWorld.new()
	mk.world.grid = MarketGrid.new()
	mk.world.grid.owned = ["west_town"]
	v.market = mk
	var host := Node3D.new()
	Engine.get_main_loop().root.add_child(host)
	host.add_child(v)
	var only: Array[String] = ["goldfish"]
	v.sync(only, false)
	var kites: Array = v._movers.filter(func(m: Dictionary) -> bool: return m.kind == "kite")
	var before: int = kites.size()
	assert_true(before >= MarketTouchesView.KITE_COUNT, "kites on the first plot")
	mk.world.grid.owned = ["west_town", "west_fields"]
	v.sync(only, false)  # (the same touch, the same day: redrawn because the land changed)
	kites = v._movers.filter(func(m: Dictionary) -> bool: return m.kind == "kite")
	assert_true(kites.size() > before, "more kites once more land is owned")
	var far: Rect2 = MarketGrid.PLOTS["west_fields"][0]
	assert_true(kites.any(func(m: Dictionary) -> bool: return far.has_point(Vector2(m.anchor.x, m.anchor.z))),
		"some fly over the new plot")
	v.sync(only, true)
	var fish: Array = v._movers.filter(func(m: Dictionary) -> bool: return m.kind == "fish")
	assert_true(fish.any(func(m: Dictionary) -> bool: return far.has_point(Vector2(m.c.x, m.c.z))), "goldfish lanterns there by night")
	host.free()
	mk.world.free()
	mk.free()


## D1336 (the owner: "the kites and lanterns should not be affected by the weather"): no snow or rain on them.
func test_kites_and_lanterns_take_no_weather() -> void:
	var v := MarketTouchesView.new()
	var host := Node3D.new()
	Engine.get_main_loop().root.add_child(host)
	host.add_child(v)
	var was: bool = ToonMaterials.soft_world
	ToonMaterials.soft_world = true  # (the game's look: headless runs use the toon one, which takes no snow anyway)
	for path: String in MarketTouchesView.KITES + [MarketTouchesView.GOLDFISH, MarketTouchesView.SKY_LANTERN]:
		var n: Node3D = v._model(path)
		var takes: int = 0
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for s: int in m.mesh.get_surface_count():
				var mat := m.get_active_material(s) as ShaderMaterial
				var take: Variant = mat.get_shader_parameter(&"snow_take") if mat != null else 0.0
				if mat != null and (take == null or float(take) > 0.0):  # (unset: the shader's 1.0)
					takes += 1
		assert_eq(takes, 0, "%s: no part takes snow or rain" % path.get_file())
	ToonMaterials.soft_world = was
	host.free()


## D1339 (the owner: "the lantern and flag strings are on the tiles: a building placed, its tiles appear, a string on
## them too"): strings only over path tiles, and drawn again when tiles are laid.
func test_strings_follow_the_tiles() -> void:
	var v := MarketTouchesView.new()
	var mk := MarketBase.new()
	mk.world = MarketWorld.new()
	var grid := MarketGrid.new()
	mk.world.grid = grid
	grid.owned = ["west_town"]
	v.market = mk
	var host := Node3D.new()
	Engine.get_main_loop().root.add_child(host)
	host.add_child(v)
	var only: Array[String] = ["goldfish"]
	v.sync(only, true)
	assert_eq(v._runs.size(), 0, "no tiles: no strings (none over the grass)")
	var path: BuildPieceData = MarketGrid.piece_data(&"dirt_path")
	var start: Vector2i = grid.cell_of(Vector3(-20, 0, -20))
	for k: int in 2:  # (a building's short path: two tiles)
		grid.add("p%d" % k, path, start + Vector2i(k, 0), 0)
	v.sync(only, true)  # (the same touch and night: drawn again because tiles came)
	assert_eq(v._runs.size(), 1, "the new tiles got their string")
	var mid: Vector3 = (v._runs[0][0] + v._runs[0][1]) * 0.5
	var c0: Vector2 = grid.center(start)
	var c1: Vector2 = grid.center(start + Vector2i(1, 0))
	assert_true(Vector2(mid.x, mid.z).distance_to((c0 + c1) * 0.5) < 0.1, "right over the tiles")
	host.free()
	mk.world.free()
	mk.free()


## D1359: how many of the view's flags or lanterns (MultiMesh instances of that mesh kind, and any single ones).
func _count(v: Node, mesh_class: String) -> int:
	var n: int = 0
	for mi: Node in v.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = (mi as MultiMeshInstance3D).multimesh
		if mm != null and mm.mesh != null and mm.mesh.is_class(mesh_class):
			n += mm.instance_count
	for m: Node in v.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).mesh != null and (m as MeshInstance3D).mesh.is_class(mesh_class):
			n += 1
	return n
