extends "res://tests/test_case.gd"
## The Customer Book mock-up (src/features/customers/book/): completion per tier, cards in tier then id order,
## undiscovered cards hiding the name and face behind a silhouette and showing the hint, and the detail page.

var _tiers: Array[RarityTier] = []


func before_each() -> void:
	super.before_each()
	_tiers.clear()
	var names: Array[String] = ["Common", "Uncommon", "Rare", "Epic", "Mythic", "Legendary"]
	var badges: Array[String] = ["並", "稀", "珍", "秘", "幻", "伝説"]
	for i: int in names.size():
		var tier := RarityTier.new()
		tier.tier = i as RarityTier.Tier
		tier.display_name = names[i]
		tier.badge = badges[i]
		_tiers.append(tier)


func _profile(id: String, display_name: String, tier: int, night: bool = false, regular: bool = false,
		goods: PackedStringArray = PackedStringArray(["tea", "green_tea"])) -> CustomerProfile:
	var data := CastCharacterData.new()
	data.id = StringName(id)
	data.display_name = display_name
	var profile := CustomerProfile.new()
	profile.character = data
	profile.tier = _tiers[tier]
	profile.night = night
	profile.regular = regular
	profile.favourite_goods = goods
	profile.book_hint = "Comes on rainy afternoons"
	return profile


func _sample() -> Array[CustomerProfile]:
	return [
		_profile("c05_genzo", "Grandpa Genzo", 2, false, true),
		_profile("c02_kenta", "Kenta", 0),
		_profile("c01_hana", "Hana", 1),
		_profile("c03_mio", "Mio", 0),
		_profile("c24_yoshi", "Yoshi", 4, false, true),
		_profile("y13_kappa", "Kappa-kun", 0, true),
		_profile("y06_tsuru", "Tsuru", 3, true),
		_profile("y24_nurarihyon", "Nurarihyon", 5, true),
	]


func _ids(list: Array[CustomerProfile]) -> PackedStringArray:
	var out := PackedStringArray()
	for profile: CustomerProfile in list:
		out.append(String(profile.id))
	return out


func test_cards_sorted_by_tier_then_id_per_tab() -> void:
	assert_eq(_ids(CustomerBook.page(_sample(), false)),
		PackedStringArray(["c02_kenta", "c03_mio", "c01_hana", "c05_genzo", "c24_yoshi"]))
	assert_eq(_ids(CustomerBook.page(_sample(), true)),
		PackedStringArray(["y13_kappa", "y06_tsuru", "y24_nurarihyon"]))


func test_completion_counts_per_tier_and_overall() -> void:
	var state := CustomerBookState.new()
	state.meet(&"c02_kenta")
	state.meet(&"c05_genzo", 4)
	state.meet(&"y24_nurarihyon")
	var day: Array[CustomerProfile] = CustomerBook.page(_sample(), false)
	var counts: Dictionary[int, Vector2i] = CustomerBook.completion(day, state)
	assert_eq(counts.keys(), [0, 1, 2, 4], "only the tiers with day customers, Common first")
	assert_eq(counts[0], Vector2i(1, 2), "Common 1/2")
	assert_eq(counts[1], Vector2i(0, 1), "Uncommon 0/1")
	assert_eq(counts[2], Vector2i(1, 1), "Rare 1/1")
	assert_eq(counts[4], Vector2i(0, 1), "Mythic 0/1")
	assert_eq(CustomerBook.total(_sample(), state), Vector2i(3, 8))
	assert_eq(CustomerBook.tier_line(_tiers[0], counts[0]), "Common 1/2", "no kanji outside Japanese")
	state.reset()
	assert_eq(CustomerBook.total(_sample(), state), Vector2i(0, 8), "reset empties the Book")
	assert_eq(CustomerBook.total(_sample(), CustomerBookState.everyone(_sample())), Vector2i(8, 8), "discover all")


func test_undiscovered_card_hides_name_and_face_and_shows_the_hint() -> void:
	var hana: CustomerProfile = _profile("c01_hana", "Hana", 1)
	var state := CustomerBookState.new()
	var view: Dictionary = CustomerBook.card_view(hana, state)
	assert_eq(view[&"name"], CustomerBook.UNKNOWN)
	assert_eq(view[&"hint"], "Comes on rainy afternoons")
	assert_false(view[&"discovered"])
	var card := CustomerBookCard.new()
	card.setup(hana, view, null)
	assert_eq(card.name_label.text, "???", "no name")
	assert_true(not card.name_label.text.contains("Hana"))
	assert_true(card.hint_label.visible, "the hint shows")
	assert_eq(card.hint_label.text, "Comes on rainy afternoons")
	assert_true(card.portrait.material is ShaderMaterial, "the portrait is a silhouette")
	assert_eq((card.portrait.material as ShaderMaterial).shader, CustomerBookCard.SILHOUETTE)
	assert_eq(card.badge_label.text, "Uncommon", "the tier still shows (its name outside Japanese)")
	card.free()

	state.meet(&"c01_hana")
	view = CustomerBook.card_view(hana, state)
	var met := CustomerBookCard.new()
	met.setup(hana, view, null)
	assert_eq(met.name_label.text, "Hana")
	assert_false(met.hint_label.visible, "no hint once met")
	assert_true(met.portrait.material == null, "the face shows")
	met.free()


func test_card_colours_follow_the_tier() -> void:
	var mythic := CustomerBook.card_style(Color(0.84, 0.3, 0.2), Color(0.92, 0.76, 0.36), false)
	assert_eq(mythic.border_color, Color(0.92, 0.76, 0.36), "Mythic: a gold edge")
	var legendary := CustomerBook.card_style(Color(0.93, 0.78, 0.36), Color(0, 0, 0, 0), true)
	assert_true(legendary.shadow_size >= 6 and legendary.shadow_offset == Vector2.ZERO, "Legendary: a soft glow")
	assert_eq(CustomerBook.text_on(Color(0.96, 0.92, 0.82)), UiStyle.TEXT, "dark text on cream")
	assert_eq(CustomerBook.text_on(Color(0.3, 0.38, 0.62)), UiStyle.WORLD_TEXT, "light text on indigo")


func test_detail_view_content() -> void:
	var genzo: CustomerProfile = _profile("c05_genzo", "Grandpa Genzo", 2, false, true)
	var state := CustomerBookState.new()
	state.meet(&"c05_genzo", 12, PackedStringArray(["green_tea"]))
	var view: Dictionary = CustomerBook.detail_view(genzo, state)
	assert_eq(view[&"name"], "Grandpa Genzo")
	assert_eq(view[&"tier_name"], "Rare")
	assert_eq(view[&"visits_text"], "Visits: 12")
	assert_eq(view[&"favourites_text"], "Favourite goods found: 1/2")
	assert_eq(view[&"favourites"], [["???", false], ["Green tea", true]])
	assert_eq(view[&"hint_text"], "Hint: Comes on rainy afternoons")
	assert_eq(view[&"story_cards"], CustomerBook.REGULAR_STORY_CARDS, "a regular has story cards")
	assert_eq(CustomerBook.story_cards(_profile("y06_tsuru", "Tsuru", 3, true)), 1, "Epic: one card")
	assert_eq(CustomerBook.story_cards(_profile("c02_kenta", "Kenta", 0)), 0, "Common: none")

	var hidden: Dictionary = CustomerBook.detail_view(_profile("y06_tsuru", "Tsuru", 3, true), state)
	assert_eq(hidden[&"name"], "???")
	assert_eq(hidden[&"visits_text"], "Not met yet")
	assert_eq(hidden[&"favourites_text"], "Favourite goods found: 0/2")
	assert_eq(hidden[&"tier_name"], "Epic", "the tier shows before meeting")


func test_book_scene_shows_a_tab_and_opens_a_page() -> void:
	var profiles: Array[CustomerProfile] = _sample()
	var state := CustomerBookState.new()
	state.meet(&"c05_genzo", 3, PackedStringArray(["tea"]))
	var book := CustomerBook.create(state)
	book.profiles = profiles
	tree.root.add_child(book)
	await tree.process_frame
	assert_eq(book.cards.size(), 5, "the day tab: five cards")
	assert_eq(String(book.cards[0].name), "c02_kenta")
	book.set_night(true)
	assert_eq(book.cards.size(), 3, "the night tab: three spirits")
	book.set_night(false)
	var genzo: CustomerBookCard
	for card: CustomerBookCard in book.cards:
		if card.profile.id == &"c05_genzo":
			genzo = card
	genzo.pressed.emit()
	assert_true(book.detail.visible, "a card opens its page")
	assert_eq(book.detail.name_label.text, "Grandpa Genzo")
	assert_eq(book.detail.visits_label.text, "Visits: 3")
	assert_eq(book.detail.favourites_label.text, "Favourite goods found: 1/2")
	assert_true(book.detail.regular_label.is_visible_in_tree(), "the regular plate")
	assert_true(book.detail.story_row.visible, "story cards")
	book.open(CustomerBookState.new())
	assert_eq(book.detail.name_label.text, "???", "an open page follows the state")
	var closed: Array[bool] = [false]
	book.closed.connect(func() -> void: closed[0] = true)
	book.close()
	assert_true(closed[0], "closing tells the opener")
	await tree.process_frame


func test_demo_state_is_part_way_and_stable() -> void:
	var profiles: Array[CustomerProfile] = _sample()
	var a: CustomerBookState = CustomerBookState.demo(profiles)
	var b: CustomerBookState = CustomerBookState.demo(profiles)
	assert_eq(a.discovered, b.discovered, "the same every time")
	assert_false(a.is_discovered(&"y24_nurarihyon"), "the Legendary is never met in the demo")


func test_real_customers_fill_two_tabs_of_24() -> void:
	var profiles: Array[CustomerProfile] = CustomerBook.load_profiles()
	assert_eq(CustomerBook.page(profiles, false).size(), 24)
	assert_eq(CustomerBook.page(profiles, true).size(), 24)
	var demo: Vector2i = CustomerBook.total(profiles, CustomerBookState.demo(profiles))
	assert_true(demo.x > 8 and demo.x < 40, "the demo Book is part-way (%d/48)" % demo.x)


## D256: every customer has at least the first chapter of their story; the regulars' stories go on, unlocked by hearts.
func test_every_customer_has_a_story() -> void:
	for file: String in ResourceLoader.list_directory("res://data/customers"):
		var pr := load("res://data/customers".path_join(file)) as CustomerProfile
		if pr == null:
			continue
		var pages: Array[StoryPage] = StoryPage.pages_for(pr.id)
		assert_true(not pages.is_empty() and pages[0].hearts == 0, "%s has a first chapter" % pr.id)
	assert_eq(StoryPage.open_count(&"c05_genzo", 0), 1, "one chapter at first")
	assert_eq(StoryPage.open_count(&"c05_genzo", 6), 3, "all three with six hearts")
