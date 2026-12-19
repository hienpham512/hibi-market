extends "res://tests/test_case.gd"
## Polish-03 #37: the collection book's sections for the new content: each has pages, each page is found once it has
## happened (planted, bought, caught, found, imported, crafted, placed, met), and half a book pays.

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
	game.coins = 50000
	game.level = 20
	backend = LocalBackend.new()
	MarketRules.new(game).register(backend)


func _teardown() -> void:
	game.free()
	UtcClock.set_shared(null)


func test_every_section_has_pages() -> void:
	_setup()
	for book: String in ["trees", "animals", "forest", "fish", "imports", "crafted", "decor", "rare"]:
		assert_true(Books.ORDER.has(book), "%s in the book" % book)
		var list: Array[Dictionary] = Books.pages(game, book)
		assert_true(list.size() >= 3, "%s has pages (%d)" % [book, list.size()])
		assert_eq(Books.found(game, book), 0, "%s: nothing found in a new game" % book)
	var animals: Array[Dictionary] = Books.pages(game, "animals")
	assert_true(animals.any(func(p: Dictionary) -> bool: return String(p.id) == "duck_house"), "farm animals")
	assert_true(animals.any(func(p: Dictionary) -> bool: return String(p.id).contains("hare")), "and wild ones")
	_teardown()


func test_pages_are_found_when_it_happens() -> void:
	_setup()
	game.saplings["peach_tree"] = 1
	assert_true(backend.submit(BackendRequest.new(&"plant_tree", {"plot": "orchard:1", "tree": "peach_tree"})).accepted, "planted")
	assert_eq(Books.found(game, "trees"), 1, "a tree planted: its page")
	game.record(&"import_silk", 2)
	assert_eq(Books.found(game, "imports"), 1, "silk bought from the trader")
	var rare: Array[Dictionary] = Books.pages(game, "rare")
	game.met[String(rare[0].id)] = 1
	assert_eq(Books.found(game, "rare"), 0, "D1184: met is not yet collected")
	var who: String = String(rare[0].id)
	game.lifetime["talked_" + who] = 1
	game.lifetime["hearts_full_" + who] = 1
	assert_eq(Books.found(game, "rare"), 1, "D1184: talked, delivered (its hearts), hearts filled: collected")
	game.house_rooms = {"_items": [{"id": "h1", "piece": "andon", "x": -2.0, "z": -2.0, "turn": 0, "paid": 0}], "_next": 2, "_v2": true}
	assert_eq(Books.found(game, "decor"), 1, "furniture in the house")
	_teardown()


func test_half_a_new_book_pays() -> void:
	_setup()
	for p: Dictionary in Books.pages(game, "imports"):
		game.record(StringName("import_" + String(p.id)))
	var coins: int = game.coins
	var r: BackendResult = backend.submit(BackendRequest.new(&"claim_book", {"book": "imports", "step": "all"}))
	assert_true(r.accepted, "the whole Imported goods book")
	assert_true(game.coins > coins, "its reward")
	_teardown()
