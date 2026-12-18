class_name GamePlay
extends Node
## The first playable's interactions (Milestone 2's core loop): a click on the land picks what is there and opens its
## panel (ActionPanel): a field (plant a crop, watch it grow, harvest), a workshop (start a recipe, collect), one of
## the market's three stores (stock its shelves from the storehouse), any other business (its level, upgrade); the
## storehouse and the shop from the HUD. Labels over fields, workshops and stores show what is going on, and the
## crops' leaves grow in. At the market, customers buy from the stores' shelves (MarketBase.customer_bought).
## Every grant or spend is a Backend request (MarketRules); success effects play only after it is accepted.

const CLICK_PIXELS: float = 7.0

var game: GameState
var hud: GameHud
var places: Places
var build: BuildMode
var catalog: DecorCatalog
var sounds: GameSounds
var audio: GameAudio  # (D231: music, ambient, voices)
var builder: MarketBuilder
## A resident's order was looked at (the tutorial waits for it).
signal request_opened(who: String)
var goals: Array[GoalData] = []
var _tick: float = 0.0
var _press_at: Vector2 = Vector2.INF
var _labels: Dictionary = {}   # node -> its marker (Sprite3D)
var _asking: Array = []         # residents showing a wish
const LABEL_NEAR: float = 34.0
const LABEL_FAR: float = 48.0
var _crop_cards: Dictionary = {}  # field node -> Array[Node3D]


func place() -> PlaceBase:
	return places.places.get(places.current) as PlaceBase if places != null else null


## D975: back to the title, a new game: Icons' links to this game's details cards go with it (they pointed at a freed
## game: "slot >= slot_max" while the next game's HUD was built).
func _exit_tree() -> void:
	if Icons.has_info.is_valid() and Icons.has_info.get_object_id() == get_instance_id():
		Icons.has_info = Callable()
		Icons.show_info = Callable()


func _ready() -> void:
	catalog = load("res://data/catalog/catalog.tres") as DecorCatalog
	Icons.has_info = func(id: String) -> bool: return open_info(id, true)  # (D806: every good's picture opens its card)
	Icons.show_info = func(id: String) -> void: open_info(id)
	hud.storehouse_pressed.connect(open_storehouse)
	hud.shop_pressed.connect(func() -> void:  # (the owner, 8 Dec: at the farm, the farm's store only)
		if places.current == &"forest" or places.current == &"mountain":
			open_tool_shop()  # (D569, the owner: "the store in the woods and the mountain opens Iwao's tool store")
		elif place() is FarmBase:
			open_farm_store()
		elif builder != null:
			builder.open_shop_direct(9))  # (polish-03 #10: the shop buys into the inventory; Build places it)
	hud.book_pressed.connect(open_books)
	hud.build_pressed.connect(func() -> void:
		if place() is MarketBase:
			builder.toggle()  # (the market is built on its grid, D75)
			guide("build_market")
		else:
			build.toggle()
			guide("build_farm"))
	game.levelled_up.connect(func(lv: int) -> void:
		_sound(&"fanfare")
		_level_card.call_deferred(lv)
		guide.call_deferred("first_level"))
	hud.orders_pressed.connect(open_orders)
	hud.staff_pressed.connect(open_staff)
	hud.priority_pressed.connect(open_priority)  # (D757)
	hud.places_pressed.connect(open_places_list)  # (D898)
	hud.today_pressed.connect(open_today)
	hud.map_pressed.connect(func() -> void: places.open_world_map())  # (D493: the Map in the bottom bar)
	hud.photo_pressed.connect(open_photo)
	walk = WalkMode.new()  # (D578: walking as the hero)
	walk.name = "WalkMode"
	walk.play = self
	add_child(walk)
	hud.walk_pressed.connect(walk.toggle)
	var thief_event: Node = (load("res://src/features/events/thief_event.gd") as GDScript).new()  # (D1117: the thieves)
	thief_event.name = "ThiefEvent"
	thief_event.set(&"play", self)
	add_child(thief_event)
	var giant_event: Node = (load("res://src/features/events/giant_event.gd") as GDScript).new()  # (D1126: the giants)
	giant_event.name = "GiantEvent"
	giant_event.set(&"play", self)
	add_child(giant_event)
	if OS.is_debug_build():  # (D1115: the event characters' test panel, F8; never in a release build)
		var event_test: Node = (load("res://src/features/lookdev/event_test.gd") as GDScript).new()
		event_test.name = "EventTest"
		event_test.set(&"play", self)
		add_child(event_test)
	hud.chapters_book_pressed.connect(func() -> void: open_chapters_book())  # (D594)
	hud.challenges_book_pressed.connect(open_challenges_book)  # (D688)
	hud.view_changed.connect(func() -> void:  # (D870: Chapters or Challenges chosen: the card shows it now)
		_day_sig = ""
		_show_goals())
	hud.time_pressed.connect(open_time)  # (D627; its price is on the card: no dry-run confirmation, which would move the clock)
	hud.market_pressed.connect(_market_button)
	hud.achievements_pressed.connect(open_achievements)
	hud.news_pressed.connect(open_news)
	# D934 (the owner: "the town news, once opened, should not show its dot again on entering the game"): the days
	# that passed while away don't light it; a news read once lights again only for a day begun while playing
	if game.news_seen >= 0 and game.news_seen < game.market_days:
		game.news_seen = game.market_days
	hud.hint_pressed.connect(show_chapter_hint)
	notes = Notifications.new(game)
	var stack := NotificationStack.new()
	hud.add_child(stack)
	stack.bind(notes)
	notes.changed.connect(func() -> void: hud.set_unread(notes.unread()))
	hud.bell_pressed.connect(open_notifications)
	hud.town_pressed.connect(open_town)
	hud.hidden_ui_changed.connect(func(on: bool) -> void:
		hud.world_tip("")
		if places != null and places.switch_ui != null:
			places.switch_ui.visible = not on)
	for file: String in ResourceLoader.list_directory("res://data/goals"):
		var g := load("res://data/goals".path_join(file)) as GoalData
		if g != null:
			goals.append(g)
	goals.sort_custom(func(a: GoalData, b: GoalData) -> bool: return a.order < b.order)
	# D867 (the owner: "I'm only at chapter 12: why did the story end and the challenges start, and the book shows every
	# chapter?"): a save marked "story over" while its chapter still has goals or a next chapter exists (a goal added
	# to a finished chapter, chapters added since) goes back to its chapter.
	_story_still_going()
	game.happened.connect(_on_happened)
	var coach := Coach.new()  # (D962: the first times, pointed out step by step)
	coach.name = "Coach"
	coach.play = self
	add_child(coach)
	game.happened.connect(func(_k: StringName, _a: int) -> void:  # (D953: something happened: the dots and the achievements looked at again)
		_menu_dirty = true
		_ach_dirty = true)
	game.changed.connect(func() -> void: _menu_dirty = true)
	_show_goals()


## Dusk and night: the spirits come (told as the market session reaches them: _session_light).
func _on_period(period: StringName) -> void:
	if period == &"omagatoki":
		hud.toast(tr("Dusk: the lanterns are lit, the spirits will come to market soon."))
	elif period == &"night":
		hud.toast(tr("Night: spirits come to shop, and they tip a little more often."))
		guide("night")


## The new level's card: what it unlocks, as pictures.
func _level_card(lv: int) -> void:
	var card := LevelUpCard.new()
	card.level = lv
	card.unlocked = unlocks_at(lv)
	var rw: Dictionary = LevelTrack.reward(lv)  # (D820: levels 21–30 give a reward: claimed, then shown on the card)
	if not rw.is_empty() and not game.level_rewards.has(lv):
		var rr: BackendResult = await Backend.submit(BackendRequest.new(&"claim_level_reward", {"level": lv}))
		if rr.accepted:
			card.unlocked.push_front(["kokorozuke", Money.t("+%d心付") % int(rw.get("kokoro", 0))])
			card.unlocked.push_front(["coin", Money.t("+%d銭") % int(rw.get("coins", 0))])
			if rw.has("piece"):
				var pd: BuildPieceData = MarketGrid.piece_data(StringName(String(rw.piece)))
				if pd != null:
					card.unlocked.append(["catalog_" + String(pd.id).trim_prefix("decor_"), tr(pd.display_name) + "  ·  " + tr("in build mode")])
	if lv >= LevelTrack.MAX_LEVEL:
		card.unlocked.append(["star", tr("The top level: from now on, XP turns into kokorozuke gifts")])
	_show_level_card(lv, card.unlocked)
	card.free()


## The level card shown (again): D1021 (the owner: "a window opened from the level card: when it closes, the level card
## opens again so the player doesn't get lost"): its Skill tree and Hire now open their window, and when that closes the
## same card comes back (its reward was claimed the first time: the same lines, nothing given again).
func _show_level_card(lv: int, unlocked: Array) -> void:
	var card := LevelUpCard.new()
	card.level = lv
	card.unlocked = unlocked.duplicate()
	# (polish-03 #24; D608: its own part of the card, with the way to the tree; D633, the owner: "only for levels 1 to 3:
	# after that don't show it on the level card": the first level-ups teach it, K and Your town keep it after)
	card.skill_point = lv >= 2 and lv <= 3
	card.skills_pressed.connect(func() -> void:
		await get_tree().create_timer(0.2).timeout
		open_skill_tree()
		await _until_closed(func() -> bool: return _skill_screen != null and is_instance_valid(_skill_screen))
		_show_level_card(lv, unlocked))
	card.staff = staff_unlocked_at(lv)
	card.hire_pressed.connect(func() -> void:  # (D583: to the staff to hire: the sellers' tab for a seller)
		# (D782, the owner: "at level 3 night sellers can be hired: Hire now should open the night side, not the day")
		# (D1127, the owner: "Hire now opened the guards' tab": the tab most of them belong to, not the first one's)
		var counts: Dictionary = {}
		for st: Variant in card.staff:
			var r: int = int((st as Array)[3]) if (st as Array).size() > 3 else StaffData.Role.SELLER
			counts[r] = int(counts.get(r, 0)) + 1
		var role: int = StaffData.Role.SELLER
		var most: int = -1
		for r2: Variant in counts:
			if int(counts[r2]) > most or (int(counts[r2]) == most and int(r2) != StaffData.Role.GUARD):
				most = int(counts[r2])
				role = int(r2)
		var first: Array = []
		for st2: Variant in card.staff:
			if int((st2 as Array)[3]) == role:
				first = st2
				break
		var night: bool = first.size() > 4 and String(first[4]) == "night"
		await get_tree().create_timer(0.2).timeout
		open_staff(3 if role == StaffData.Role.GUARD else (2 if role == StaffData.Role.HELPER else 1), night)
		await _until_closed(func() -> bool: return _window != null and is_instance_valid(_window) and not _window.is_queued_for_deletion())
		_show_level_card(lv, unlocked))
	_show_overlay(card, card.closed)


## D1021: waits while `open` says the window is still there (checked a few times a second).
func _until_closed(open: Callable) -> void:
	await get_tree().process_frame
	while open.call():
		await get_tree().create_timer(0.3).timeout


## Polish-04 #36 (the owner: "when a level unlocks hiring staff, the level-up card explains what that staff does"):
## [portrait, name, what they do] for each one first hireable at `lv`.
func staff_unlocked_at(lv: int) -> Array:
	var out: Array = []
	for d: StaffData in game.staff_types.values():
		if d.unlock_level != lv:
			continue
		var what: String = ""
		match d.role:
			StaffData.Role.SELLER:
				what = tr("A seller: runs one of your stalls and sells while you are away.")
			StaffData.Role.HELPER:
				what = tr("A farm helper: tends the fields, orchard or animals, runs a workshop or gathers; best at %s.") % _job_name(d.favourite)
			StaffData.Role.GUARD:  # (D1118)
				what = tr("A guard: patrols the market day and night and catches thieves near them.")
			_:
				what = tr("A tsukumogami (a tool spirit): does one job by itself: %s.") % _job_name(d.fixed_job)
		out.append(["res://assets/textures/portraits/%s.png" % String(d.id), tr(d.display_name), what, int(d.role), d.shift])
	out.sort_custom(func(a: Array, b: Array) -> bool:  # (D1127: guards after the others)
		return int(a[3] == StaffData.Role.GUARD) < int(b[3] == StaffData.Role.GUARD))
	return out


## What a level opens: [icon id, name] for each crop, recipe, town building, farm building and decoration.
func unlocks_at(lv: int) -> Array:
	var unlocked: Array = []
	for item: ItemData in _sorted_items(ItemData.Kind.CROP):
		if item.unlock_level == lv:
			unlocked.append([String(item.id), tr(item.display_name)])
	for recipe: RecipeData in game.recipes.values():
		if recipe.unlock_level == lv:
			var out: ItemData = game.items.get(recipe.output) as ItemData
			if out != null:
				unlocked.append([String(out.id), tr(out.display_name)])
	for t: TownBuildingData in game.town_types.values():
		if t.unlock_level == lv:
			unlocked.append(["town_" + String(t.id), tr(t.display_name)])
	for id: String in MarketRules.FARM_BUILD:
		if int(MarketRules.FARM_BUILD[id][1]) == lv and not id.contains("@"):  # (D510: not a copy)
			unlocked.append([String(FARM_ICONS[id]), tr(String(FARM_NAMES[id]))])
	if catalog != null:
		for e: Dictionary in catalog.entries:
			if int(e.unlock) == lv and String(e.kind) == "decor":
				unlocked.append(["catalog_" + String(e.id), tr(String(e.name))])
	return unlocked


## A reward flying from a spot in the place to its counter on the HUD.
func _fly_from(p: PlaceBase, at: Vector3, icon_id: String, to: String, count: int) -> void:
	var cam: Camera3D = p.get_viewport().get_camera_3d() if p.is_inside_tree() else null
	if cam == null or cam.is_position_behind(at):
		return
	hud.fly(icon_id, cam.unproject_position(at), to, count)


func _sound(id: StringName) -> void:
	if sounds != null:
		sounds.play(id)


# --- goals ------------------------------------------------------------------------------------------------------------

func _on_happened(kind: StringName, amount: int) -> void:
	if kind == &"xp_gift" and hud != null:  # (D820: past the top level)
		hud.toast(Money.t(tr("A gift for your experience: +%d心付")) % amount)
	if kind in [&"request", &"crate"]:  # (D814, the owner: "this should count every kind of order")
		kind = &"order"
	for g: GoalData in goals:  # (only the current chapter's goals count)
		if g.state or g.chapter != game.chapter or g.kind != kind or game.goals_done.has(String(g.id)):
			continue
		game.goal_progress[String(g.id)] = int(game.goal_progress.get(String(g.id), 0)) + amount
	_show_goals_soon()


## D960 (the owner: "check it again, the editor closed"): a sale records several things (the sale, its good, its kind of
## shop, its coins), each redrawing the goals card (~5 ms): a sale cost ~30 ms, a hitch with every customer served.
## The card is drawn once at the end of the frame, whatever happened in it.
var _goals_soon: bool = false


func _show_goals_soon() -> void:
	if _goals_soon:
		return
	_goals_soon = true
	(func() -> void:
		_goals_soon = false
		_show_goals()).call_deferred()


## The current chapter's goals on the HUD (claimable ones with their button); when all are claimed, the chapter ends.
## Polish-02 #47: what waits at the order board: its orders (ship crates too) that can be filled now, and a ship in
## port. The Orders button's badge counts these too, and the board shows a ready marker in the world.
static func board_ready(game: GameState) -> int:
	var n: int = 0
	for o: Variant in game.orders:
		if OrderRules.ready_to_deliver(game, o):
			n += 1
	if Ships.open(game):
		for ship: String in Ships.SCHEDULE:
			if bool(Ships.phase(ship, game.now()).docked):
				n += 1
	return n


func _board_marker(p: PlaceBase) -> void:
	if p.layout == null:
		return
	for i: int in p.layout.pieces.size():
		var pc: PlacePiece = p.layout.pieces[i]
		if pc.model != null and pc.model.resource_path.ends_with("farm_order_board.glb") and i < p.piece_nodes.size() \
				and p.piece_nodes[i] != null:
			var n: int = board_ready(game)
			_marker(p.piece_nodes[i], "orders" if n > 0 else "", 2.6, str(n) if n > 0 else "")
			return




var _gift_asked: bool = false


func _ask_chapter_gift() -> void:
	var rg: BackendResult = await Backend.submit(BackendRequest.new(&"chapter_gift", {}))
	_gift_asked = false
	if rg.accepted:
		_tell_gift(rg.data.get("gift", {}))


## D1022: a chapter's starting gift, told (8 Wood: for the craft table, no need to go to the forest).
func _tell_gift(gift: Variant) -> void:
	if not (gift is Dictionary) or (gift as Dictionary).is_empty():
		return
	var parts: PackedStringArray = []
	for id: Variant in gift:
		parts.append("%d %s" % [int(gift[id]), _thing_name(String(id))])
		hud.fly(String(id), get_viewport().get_visible_rect().size * 0.5, "storehouse", mini(4, int(gift[id])))
	hud.toast(tr("A gift for this chapter: %s, in your storehouse.") % ", ".join(parts))


func _show_goals() -> void:
	_story_still_going()  # (D867: a save loaded since start-up is checked too)
	if MarketRules.CHAPTER_GIFTS.has(game.chapter) and not game.chapter_gifts.has(game.chapter) and not _gift_asked:
		_gift_asked = true  # (D1022: a save already in it)
		_ask_chapter_gift()
	var shown: Array = []
	var open: int = 0
	for g: GoalData in goals:
		if g.chapter != game.chapter or game.goals_done.has(String(g.id)):
			continue
		open += 1
		var have: int = mini(game.goal_have(g), g.target)
		if not game.goals_seen.has(String(g.id)):
			# (D521, the owner: "a chapter task the player already did before it came stays in the list, for them to
			# collect the reward": no claiming by itself any more; it shows done, with its Claim button)
			game.goals_seen.append(String(g.id))
		var at: int = shown.size()
		shown.append({"icon": goal_icon(g), "text": tr(g.text), "have": have, "target": g.target, "done": have >= g.target,
			"claim": func() -> void: _claim(g), "guide": func() -> void: open_goal_guide(at)})
	# D1099 (the owner: "a button to collect the reward pack here: no need to wait for chapter 13"): every goal claimed
	# and the next chapter waiting for its Town level: the chapter's pack to open now (before, only on the way into the
	# next chapter); the card drawn again with its row
	if open == 0 and _chapter(game.chapter + 1) != null and game.level < MarketRules.chapter_level(game.chapter + 1) \
			and not game.chapter_packs.has(str(game.chapter)) and not _pack_asked:
		_pack_asked = true
		var done_r: BackendResult = await Backend.submit(BackendRequest.new(&"chapter_done", {}))
		_pack_asked = false
		if done_r.accepted:
			_show_goals()
			return
	# D997: each finished chapter's pack waiting to be opened, on top, with its Claim (as the challenges' pack)
	var waiting_packs: Array = _waiting_chapter_packs()
	if not waiting_packs.is_empty():
		shown.push_front(_chapter_packs_row(waiting_packs))
	var ch: StoryChapter = _chapter(game.chapter)
	hud.story_done = game.story_seen.has(-1)  # (D594: Chapters opens the chapters' book)
	# D870: the day's challenges beside the chapters (from the twelfth chapter's end): Chapters and Challenges switch
	# the card between them, any time
	# D949 (the owner: "I finished chapter 12: why doesn't the Challenges button appear right away?"): every goal of the
	# twelfth chapter done (claimed or ready to claim) opens them at once, before its closing scene and the next chapter
	var twelve_done: bool = game.chapter == MarketRules.CHALLENGES_AFTER and goals.filter(func(g: GoalData) -> bool:
		return g.chapter == game.chapter).all(func(g: GoalData) -> bool:
			return game.goals_done.has(String(g.id)) or game.goal_have(g) >= g.target)
	if twelve_done and not game.story_seen.has(-2):
		game.story_seen.append(-2)  # (D870: the challenges open, for good)
	var with_challenges: bool = MarketRules.challenges_open(game)
	hud.challenges_open = with_challenges
	# D876 (the owner: "entering the game, open the challenges when the chapter isn't available"): nothing to do in the
	# chapter (the next waits for its level): the card shows the challenges, unless the player chose this session
	if with_challenges and open == 0 and waiting_packs.is_empty() and not hud.view_chosen and hud.view != "challenges" \
			and _chapter(game.chapter + 1) != null and game.level < MarketRules.chapter_level(game.chapter + 1):
		hud.show_view("challenges")
		return
	if with_challenges and (hud.view == "challenges" or (game.story_seen.has(-1) and shown.is_empty())):
		_show_day_orders()  # (D586: the story over; D593: the card stays; D671: the orders of the day in its place)
		return
	_day_sig = ""  # (the challenges' rows drawn again when the card goes back to them)
	var next_lv: int = MarketRules.chapter_level(game.chapter + 1)
	var waiting: bool = open == 0 and _chapter(game.chapter + 1) != null and game.level < next_lv
	if waiting:  # (D870: the next chapter waits for its Town level)
		shown.append({"icon": "star", "text": tr("Chapter %d opens at Town level %d.") % [game.chapter + 1, next_lv]
			+ ("  " + tr("Meanwhile, the day's challenges: press Challenges.") if with_challenges else ""),
			"have": game.level, "target": next_lv, "done": false, "note": true})
	hud.show_goals(shown, (tr("Chapter %d") % game.chapter + " · " + tr(ch.title)) if ch != null else tr("Goals"))
	# (D586, the owner: "why does it keep showing on Continue?": the last chapter's ending played again on every load;
	# once the story has ended (-1 seen) it never plays again)
	if open == 0 and not waiting and not _story_busy and _chapter(game.chapter) != null and game.story_seen.has(game.chapter) \
			and not game.story_seen.has(-1) and _finish_refused != game.chapter:
		_finish_chapter()


var _pack_asked: bool = false  # (D1099: a chapter_done request on its way)
var _finish_refused: int = -1  # (D867: the chapter whose next one was refused (not ready): not asked again at once)


## The goals window (the owner, 8 Dec: "show a guide when the player clicks in to see the details"): the open goals as
## tabs down the left; the chosen one's progress, how to do it step by step, Go there and Claim.
## Polish-04 #38 (the owner: "the chapter hint button shows a hint for the current step; it can point at the right
## building or button with a gentle highlight or arrow"): the first open goal's next step in a toast, and a pointer: the
## Map button when the goal is done in another place, else the dock button or the building or field it is done at.
func show_chapter_hint() -> void:
	var g: GoalData = null
	for goal: GoalData in goals:
		if goal.chapter == game.chapter and not game.goals_done.has(String(goal.id)) and game.goal_have(goal) < goal.target:
			if g == null:  # (D969: the first one still to do; a done one waits for its Claim)
				g = goal
	if g == null or (hud.view == "challenges" and MarketRules.challenges_open(game)):
		if MarketRules.challenges_open(game):  # (D688: the day's challenges: the first one not done, its guide)
			var tasks: Array = game.day_orders.get("tasks", [])
			for i: int in tasks.size():
				if DailyOrders.progress(game, tasks[i]) < int((tasks[i] as Dictionary).target):
					_hint_task(i)  # (D969)
					return
			hud.toast(tr("Every challenge is done today."))
			return
		hud.toast(tr("Nothing left in this chapter: the next one starts soon."))
		return
	_hint_goal(g)  # (D969: the Coach points it out step by step)


## Where a goal's next step is done: a dock button id ("build", "shop", "orders"), a Node3D in the place in view (a
## building or a field), or null.
func hint_target(g: GoalData) -> Variant:
	var kind := String(g.kind)
	if kind.begins_with("build_") and kind != "build_chicken_coop" or kind in ["place_decor", "buy_decor", "place_lantern",
			"build_home", "build_attraction"]:
		return "build"
	var p: PlaceBase = place()
	if p == null:
		return null
	if kind == "market_land" and p is MarketBase and p.layout != null:  # (D664: the land office, pointed at)
		for i: int in mini(p.layout.pieces.size(), p.piece_nodes.size()):
			if p.layout.pieces[i].has_meta(&"land_office") and p.piece_nodes[i] != null:
				return p.piece_nodes[i]
	if kind == "plant" or kind == "till" or kind == "plant_rice" or kind == "harvest":
		var has_seeds: bool = game.seeds.values().any(func(v: Variant) -> bool: return int(v) > 0)
		if kind == "plant" and not has_seeds and p.building_nodes.has(&"farm_store"):
			return p.building_nodes[&"farm_store"]
		var want: PlacePiece.Kind = PlacePiece.Kind.PADDY if kind == "plant_rice" else PlacePiece.Kind.FIELD
		if p.layout != null:
			for i: int in mini(p.layout.pieces.size(), p.piece_nodes.size()):
				if p.layout.pieces[i].kind == want and p.piece_nodes[i] != null:
					return p.piece_nodes[i]
		return null
	if kind.begins_with("make_"):
		var out: String = kind.trim_prefix("make_")
		for id: Variant in p.building_nodes:
			for r: RecipeData in _recipes_for(String(id)):
				if String(r.output) == out:
					return p.building_nodes[id]
		return null
	if p is MarketBase and kind in ["stock", "upgrade", "sell", "collect", "sell_night"]:
		var m := p as MarketBase
		for e: Variant in game.market_pieces:
			var d: BuildPieceData = MarketGrid.piece_data(StringName(String((e as Dictionary).get("id", ""))))
			if d != null and d.category == BuildPieceData.Category.STALL and m.world.nodes.has(String(e.get("uid", ""))):
				return m.world.nodes[String(e.uid)]
	if kind in ["order", "orders", "deliver"]:
		return "orders"
	return null


var _hint_arrow: Sprite3D


## A gold arrow bobbing over a building or field for a few seconds, and its hover glow on meanwhile (polish-04 #38).
func _point_world(node: Node3D) -> void:
	if _hint_arrow != null and is_instance_valid(_hint_arrow):
		_hint_arrow.queue_free()
	if node == null or not is_instance_valid(node):
		return
	_hint_arrow = Sprite3D.new()
	_hint_arrow.texture = _arrow_texture()
	_hint_arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hint_arrow.no_depth_test = true
	_hint_arrow.render_priority = 4
	_hint_arrow.pixel_size = 0.02
	var top: float = 3.0
	var box := AABB()
	for mi: Node in node.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		var b: AABB = node.global_transform.affine_inverse() * (m3.global_transform * m3.get_aabb())
		box = b if box.size == Vector3.ZERO else box.merge(b)
	if box.size != Vector3.ZERO:
		top = box.end.y + 1.2
	node.add_child(_hint_arrow)
	_hint_arrow.position = Vector3(0, top, 0)
	_set_glow(node, true)
	var p: PlaceBase = place()
	if p != null and p.camera != null:  # (the camera glides to it: it may be off screen)
		p.camera.target_position = Vector3(node.global_position.x, p.camera.target_position.y, node.global_position.z)
		p.camera.target_zoom = minf(p.camera.target_zoom, 0.3)  # (D664, the owner: "zoom in, with the pointer": close)
	var arrow: Sprite3D = _hint_arrow
	var t := arrow.create_tween().set_loops(5)
	t.tween_property(arrow, ^"position:y", top + 0.6, 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(arrow, ^"position:y", top, 0.6).set_trans(Tween.TRANS_SINE)
	Later.after(self, 6.0).connect(func() -> void:
		if is_instance_valid(arrow):
			arrow.queue_free()
		if is_instance_valid(node) and node != _hover_node:
			_set_glow(node, false))


static var _arrow_tex: ImageTexture


static func _arrow_texture() -> ImageTexture:
	if _arrow_tex != null:
		return _arrow_tex
	var img := Image.create_empty(64, 80, false, Image.FORMAT_RGBA8)
	for y: int in 80:
		for x: int in 64:
			var dx: float = absf(x - 31.5)
			var inside: bool = (y < 44 and dx < 11.0) or (y >= 40 and dx < (78.0 - y) * 0.82)
			var edge: bool = (y < 46 and dx < 14.0) or (y >= 38 and dx < (82.0 - y) * 0.86)
			if inside:
				img.set_pixel(x, y, Color(1.0, 0.95, 0.80).lerp(Color(1.0, 0.66, 0.30), float(y) / 80.0))  # (D964: as the HUD's pointer)
			elif edge:
				img.set_pixel(x, y, Color(0.22, 0.13, 0.08, 0.95))
	_arrow_tex = ImageTexture.create_from_image(img)
	return _arrow_tex


func open_goal_guide(at: int = 0) -> void:
	var open: Array[GoalData] = []
	for g: GoalData in goals:
		if g.chapter == game.chapter and not game.goals_done.has(String(g.id)):
			open.append(g)
	if open.is_empty():
		return
	var w := CatalogWindow.new()
	var ch: StoryChapter = _chapter(game.chapter)
	w.title = (tr("Chapter %d") % game.chapter + " · " + tr(ch.title)) if ch != null else tr("Goals")
	for g: GoalData in open:
		w.tabs.append([goal_icon(g), tr(g.text), func(win: CatalogWindow) -> void: _fill_goal_guide(win, g),
			func() -> bool: return not game.goals_done.has(String(g.id)) and game.goal_have(g) >= g.target])  # (polish-03 #31)
	w.tab = clampi(at, 0, open.size() - 1)
	w.tab_width = 230.0
	open_window(w)


## D779 (the owner: "the chapter window should also have the button that opens the right window and section"): a
## chapter goal as the day's challenge that leads to the same place, for its "Go there" buttons ({} when none fits).
func _goal_as_task(g: GoalData) -> Dictionary:
	var k: String = String(g.kind)
	if k.begins_with("made_at_"):  # (D966: its workshop's window: Open the craft table)
		return {"kind": "farm_building", "item": k.trim_prefix("made_at_")}
	if k.begins_with("build_"):
		var what: String = k.trim_prefix("build_")
		if MarketRules.farm_building(what) != null:
			return {"kind": "build_farm", "item": what}
		if game.town_types.has(StringName(what)):
			return {"kind": "build_town", "item": what}
		if what == "home":
			return {"kind": "shop_section", "item": str(BuildPieceData.Category.HOME)}
		if what == "attraction":
			return {"kind": "shop_section", "item": str(BuildPieceData.Category.SERVICE)}
	if k.begins_with("make_"):
		return {"kind": "make_item", "item": k.trim_prefix("make_")}
	# (D785, the owner: "open the store's Trees section; check every other chapter: make it right")
	match k:
		"plant_tree":
			return {"kind": "store", "item": "1"}
		"plant":
			return {"kind": "store", "item": "0"}
		"pens":
			return {"kind": "store", "item": "6"}
		"waters":
			return {"kind": "store", "item": "7"}
		"rush_make":
			return {"kind": "farm_building", "item": "tea_roaster"}
		"farm_plots":
			return {"kind": "land_board", "item": ""}
		"fishers":
			return {"kind": "staff", "item": "2"}
		"place_lantern":
			return {"kind": "decor_card", "item": "Street lantern"}
	if k.begins_with("plant_") and GoalGuide.is_tree(k.trim_prefix("plant_")):  # (D810: its sapling's card in Trees)
		var tree: TreeData = game.tree_types.get(StringName(k.trim_prefix("plant_"))) as TreeData
		return {"kind": "store", "item": "1:" + (tr(tree.display_name) if tree != null else "")}
	match k:
		"feed":
			return {"kind": "feed", "item": ""}
		"gather":
			return {"kind": "gather", "item": ""}
	if k.begins_with("plant_") and k != "plant_tree" or k.begins_with("grow_"):
		return {"kind": "grow_item", "item": k.trim_prefix("plant_").trim_prefix("grow_")}
	match k:
		"bridges":
			return {"kind": "shop_section", "item": str(BuildPieceData.Category.BRIDGE)}
		"residents", "resident":
			return {"kind": "shop_section", "item": str(BuildPieceData.Category.HOME)}
		"stall_level":  # (D784, the owner: "it should open the vegetable stall you have; if none, the shop to buy one")
			for slot: Variant in game.lots:
				var lt: TownBuildingData = game.lot_type(StringName(String(slot)))
				if lt != null and String(lt.id) == "vegetable_store":
					return {"kind": "upgrade_town", "item": "vegetable_store"}
			return {"kind": "build_town", "item": "vegetable_store"}
		"upgrade":
			return {"kind": "upgrade_any", "item": ""}
		"restaurants":
			return {"kind": "shop_section", "item": str(BuildPieceData.Category.RESTAURANT)}
		"place_decor", "place_lantern":
			return {"kind": "decorate", "item": ""}
		"sell", "stock":
			return {"kind": "sell_any", "item": ""}
		"sell_night":
			return {"kind": "sell_night", "item": ""}
		"order":
			return {"kind": "orders", "item": ""}
		"fish":
			return {"kind": "catch", "item": ""}
		"market_land":
			return {"kind": "land_office", "item": ""}
		"market_water":
			return {"kind": "land_office", "item": "1"}
		"island_ship":  # (D835)
			return {"kind": "shop_section", "item": str(BuildPieceData.Category.SERVICE)}
		"island_restore", "island_visit", "island_collect", "gather_island":  # (D915)
			return {"kind": "island", "item": ""}
		"island_trade":
			return {"kind": "island", "item": ""}
		"prayer":
			return {"kind": "shop_section", "item": str(BuildPieceData.Category.DECORATION)}
		"helpers_day":
			return {"kind": "staff", "item": "2"}
		"helpers_night":
			return {"kind": "staff_night", "item": "2"}
		"harvest", "till", "rush_field":
			return {"kind": "plots", "item": ""}
	if String(g.kind).begins_with("job_"):  # (D903: the farm helpers in Staff)
		return {"kind": "staff", "item": "2"}
	if String(g.kind).begins_with("island_places:"):  # (D926: to the island, at the next place)
		return {"kind": "island", "item": ""}
	return {}


## D791: what a goal waits on that the player can't do yet: the farm helpers (by day or by night) or sellers unlock at a
## town level; "" when nothing is locked.
func _goal_lock(g: GoalData) -> String:
	var role: int = -1
	var shift: String = ""
	match String(g.kind):
		"helpers_day":
			role = StaffData.Role.HELPER
			shift = "day"
		"helpers_night":
			role = StaffData.Role.HELPER
			shift = "night"
		"fishers":
			role = StaffData.Role.HELPER
	if String(g.kind).begins_with("job_"):  # (D903)
		role = StaffData.Role.HELPER
	if role < 0:
		return ""
	var first: int = 999
	for d: StaffData in game.staff_types.values():
		if int(d.role) == role and (shift.is_empty() or d.shift == shift):
			first = mini(first, d.unlock_level)
	if first >= 999 or game.level >= first:
		return ""
	var who: String = tr("Farm helpers by night") if shift == "night" else (tr("Farm helpers by day") if shift == "day" else tr("Farm helpers"))
	return tr("%s unlock at town level %d (yours is %d): level up first.") % [who, first, game.level]


func _fill_goal_guide(w: CatalogWindow, g: GoalData) -> void:
	if game.goals_done.has(String(g.id)):
		w.note(tr("Done!"))
		return
	var have: int = mini(game.goal_have(g), g.target)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 12)
	var pic := TextureRect.new()
	pic.texture = Icons.best(goal_icon(g))
	pic.custom_minimum_size = Vector2(64, 64)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(col)
	var name_label: Label = UiStyle.title(tr(g.text), 14)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(name_label)
	var parts: PackedStringArray = ["%d/%d" % [have, g.target]]
	if g.coins > 0:
		parts.append(Money.t("+%d銭") % g.coins)
	if g.fox > 0:
		parts.append(Money.t("+%d心付") % g.fox)
	if g.xp > 0:
		parts.append("+%d XP" % g.xp)
	var reward_text: String = "   ".join(parts)
	var reward: Label = UiStyle.label(reward_text, 10, UiStyle.GOOD if have >= g.target else Color("ffd27a"))
	reward.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(reward)
	w.row(head)
	var lock_words: String = _goal_lock(g)  # (D791, the owner: "tell the player to reach level 5 to unlock farm helpers")
	if not lock_words.is_empty():
		w.row(Icons.amount("star", lock_words, 30.0, Color("ffb070")))
	var how: Label = UiStyle.label(tr("How to do it"), 11, Color("ffd27a"))
	w.row(how)
	var n: int = 0
	GoalGuide.raw = true  # (D803: the English words, to know where each step goes)
	var english: Array = GoalGuide.steps(g)
	GoalGuide.raw = false
	for step: Array in GoalGuide.steps(g):
		n += 1
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 10)
		var num_text: String = str(n)
		var num: Label = UiStyle.label(num_text, 12, Color("ffd27a"))
		num.custom_minimum_size = Vector2(18, 0)
		num.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.add_child(num)
		var icon := TextureRect.new()
		icon.texture = Icons.best(String(step[0]))
		if Icons.is_line(String(step[0])):
			icon.material = Icons.glow_material(&"default")
		icon.custom_minimum_size = Vector2(38, 38)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.add_child(icon)
		var text: Label = UiStyle.label(String(step[1]), 10, UiPanel.TEXT)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.custom_minimum_size = Vector2(440, 0)
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(text)
		# (D803, the owner: "every how and where in the instructions clickable: to the right area, window and section")
		var go_step: Callable = _guide_step_go(g, english[n - 1] if n - 1 < english.size() else step)
		if go_step.is_valid():
			var arrow_sign: String = "→"
			line.add_child(UiStyle.title(arrow_sign, 14, Color("ffd27a")))
			line.mouse_filter = Control.MOUSE_FILTER_STOP
			line.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			line.tooltip_text = tr("Go there")
			for ch: Node in line.get_children():
				(ch as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.gui_input.connect(func(e: InputEvent) -> void:
				var mb := e as InputEventMouseButton
				if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					line.accept_event()
					go_step.call())
		w.row(line)
	if String(g.kind) == "island_restore" or String(g.kind).begins_with("island_places:"):  # (D925, D926)
		_island_places_list(w, String(g.kind).trim_prefix("island_places:").split(",") if String(g.kind).begins_with("island_places:") else PackedStringArray())
	var as_task: Dictionary = _goal_as_task(g)  # (D779, the owner: "the chapter window should have the button too")
	if not as_task.is_empty():
		_task_goes(w, as_task)
	var tip_text: String = GoalGuide.tip(g)  # (D628, the owner: "add tips for players, in every task")
	if not tip_text.is_empty():
		var tip_row := HBoxContainer.new()
		tip_row.add_theme_constant_override(&"separation", 10)
		var tip_head: Label = UiStyle.label(tr("Tip"), 10, Color("ffd27a"))
		tip_head.custom_minimum_size = Vector2(66, 0)
		tip_row.add_child(tip_head)
		var tip_words: Label = UiStyle.label(tip_text, 10, Color(UiPanel.TEXT, 0.85))
		tip_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tip_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tip_words.custom_minimum_size = Vector2(440, 0)
		tip_row.add_child(tip_words)
		w.row(tip_row)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 12)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	if String(g.kind) == "sell_night" and GameClock.hour() >= 5.0 and GameClock.hour() < 19.0:  # (D628: by day, to dusk)
		var to_dusk: Button = UiStyle.button(tr("Change the time"), 11)
		to_dusk.icon = Icons.best("clock")
		to_dusk.add_theme_constant_override(&"icon_max_width", 24)
		to_dusk.pressed.connect(func() -> void:
			w.close()
			open_time())
		buttons.add_child(to_dusk)
	var where: String = GoalGuide.where(g)
	if not where.is_empty() and String(places.current) != where:
		var go: Button = UiStyle.button(tr("Go to the farm") if where == "farm" else (tr("Go to the forest") if where == "forest" else tr("Go to the market")), 11)
		go.icon = Icons.best(where if where != "forest" else "sapling")
		go.add_theme_constant_override(&"icon_max_width", 24)
		go.pressed.connect(func() -> void:
			w.close()
			places.switch_to(StringName(where)))
		buttons.add_child(go)
	if have >= g.target:
		var claim: Button = UiStyle.button(tr("Claim"), 11)
		claim.icon = Icons.best("coin")
		claim.add_theme_constant_override(&"icon_max_width", 24)
		claim.pressed.connect(func() -> void:
			_claim(g))
		buttons.add_child(claim)
	if buttons.get_child_count() > 0:
		w.row(buttons)


# --- the story ----------------------------------------------------------------------------------------------------------

var _story_busy: bool = false


func _chapter(n: int) -> StoryChapter:
	var path := "res://data/story/chapter_%d.tres" % n
	return load(path) as StoryChapter if ResourceLoader.exists(path) else null


## The current chapter's opening scene, once.
func play_intro() -> void:
	var ch: StoryChapter = _chapter(game.chapter)
	if ch == null or game.story_seen.has(game.chapter) or _story_busy:
		return
	_story_busy = true
	await _scene(ch.title, ch.intro, "ch%02d_intro" % game.chapter)
	game.story_seen.append(game.chapter)
	_story_busy = false
	_show_goals()


## The chapter's closing words, then the next chapter opens.
func _finish_chapter() -> void:
	var ch: StoryChapter = _chapter(game.chapter)
	if ch == null:
		return
	_story_busy = true
	await get_tree().create_timer(1.0).timeout
	await _scene("", ch.outro, "ch%02d_outro" % game.chapter)
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"next_chapter", {}))
	_story_busy = false
	if r.accepted:
		_sound(&"fanfare")
		_tell_gift(r.data.get("gift", {}))  # (D1022: the new chapter's starting gift)
		play_intro()
	elif r.error == &"story_done":  # (D867: only when there is no next chapter; "not ready" (a goal still open) is not the end)
		game.story_seen.append(-1)  # (the story's end: free play from here)
		_show_goals()  # (D593: the card says the story is complete)
	else:
		_finish_refused = game.chapter  # (not asked again for this chapter until a goal is claimed)
		_show_goals()


func _scene(title: String, lines: PackedStringArray, voice_prefix: String = "") -> void:
	var scene := StoryScene.new()
	scene.title = title
	scene.lines = lines
	scene.voice_prefix = voice_prefix  # (D642: the chapter's recorded lines)
	await _show_overlay(scene, scene.finished)


## D1011: build mode open (the market's or the farm's): pop-ups wait for it to close.
func _building_now() -> bool:
	return (builder != null and builder.active) or (build != null and build.active)


## D1052 (the owner: "no pop-up or modal behind the title menu when entering the game: they show after"): cards and
## guides wait while building (D1011) or while the title menu is up.
func _held_back() -> bool:
	return _building_now() or (places != null and places.title != null and is_instance_valid(places.title))


## Scenes and cards one at a time (never two over each other): each waits for the one before to close.
var _overlay_busy: bool = false
signal _overlay_done


## A card over everything (a level up, a story scene, the day's record), one at a time, and only after what the
## player just did has finished playing (an upgrade's light, rewards flying: hold_overlays). Every other pop-up closes.
func _show_overlay(node: Node, done: Signal, at_once: bool = false) -> void:
	while _overlay_busy:
		await _overlay_done
	_overlay_busy = true
	# D1011 (the owner: "pop-ups don't show in build mode: after the player closes it, one by one"): it waits while
	# building (the market's or the farm's), then shows; the next waits for it to close (as before)
	while _held_back():
		await get_tree().create_timer(0.3).timeout
	# (D1064, the owner: "this card should appear right away after hiring: it comes 1 s late": at_once skips the waits
	# for what the action plays)
	if not at_once:
		await get_tree().create_timer(0.2).timeout  # (the action that caused it gets to say how long it plays)
		while Time.get_ticks_msec() < _hold_until:
			await get_tree().create_timer(0.1).timeout
	hud.overlay_open = true
	# D825 (the owner: "if this pop-up opens while another window is open, closing it should open that window again;
	# check every pop-up: weather, level, day end…"): the open window is kept (not closed with the other pop-ups); the
	# card steps it aside (ModalGate) and it comes back when the card goes
	var under: CatalogWindow = _window if _window != null and is_instance_valid(_window) and not _window.is_queued_for_deletion() else null
	var under_closer: Variant = under.get_meta(&"closer", null) if under != null else null
	if under_closer != null:
		hud.closers.erase(under_closer)
	hud.close_popups()
	if under_closer != null:
		hud.closers.append(under_closer)
	if builder != null and builder.active:
		builder.close_catalogue()
	add_child(node)
	await done
	_overlay_busy = false
	hud.overlay_open = under != null and is_instance_valid(under) and not under.is_queued_for_deletion()
	_overlay_done.emit()


## A goal's picture: what it asks for (a crop's seed bag, the product made, coins for selling, kitsunebi at night…).
static func goal_icon(g: GoalData) -> String:
	var kind := String(g.kind)
	if kind.begins_with("make_"):
		return kind.trim_prefix("make_")
	if kind.begins_with("job_"):  # (D903)
		return "person"
	if kind.begins_with("island_places:"):  # (D926)
		return "build"
	# (D851: a tree goal shows the tree (or its fruit), a farm building goal the building: "Plant a yuzu tree" had none)
	if kind.begins_with("plant_") and GoalGuide.is_tree(kind.trim_prefix("plant_")):
		var tid: String = kind.trim_prefix("plant_")
		if Icons.get_icon("tree_" + tid) != null:
			return "tree_" + tid
		var td := load("res://data/orchard/%s.tres" % tid) as TreeData
		return String(td.fruit) if td != null else "sapling"
	if kind.begins_with("build_") and GoalGuide.is_farm_building(kind.trim_prefix("build_")) and Icons.get_icon("fac_" + kind.trim_prefix("build_")) != null:
		return "fac_" + kind.trim_prefix("build_")
	if (kind.begins_with("plant_") or kind.begins_with("grow_")) and kind not in ["plant_rice", "plant_tree"]:
		return kind.trim_prefix("plant_").trim_prefix("grow_")  # (D624: the crop's own picture)
	return String({"till": "hoe", "plant_rice": "rice", "plant": "seed_bag", "harvest": "sickle", "stock": "shop", "sell": "coin", "sell_night": "moon",
		"upgrade": "star", "stall_level": "star", "plant_tree": "sapling", "rush_field": "clock", "rush_make": "clock", "pens": "egg", "farm_plots": "seed_bag",
		"helpers_day": "person", "helpers_night": "moon", "fishers": "ayu", "waters": "ayu", "fish": "ayu", "bridges": "build",
		"restaurants": "shop", "market_land": "land", "market_water": "ayu", "island_ship": "ship", "island_restore": "build", "island_visit": "ship", "island_collect": "basket", "island_trade": "sea_glass", "gather_island": "basket", "prayer": "lantern", "buy_decor": "shop", "place_decor": "build", "meet": "person", "order": "orders",
		"level": "star", "collect": "shop", "build_home": "home", "build_shop": "shop", "build_attraction": "lantern",
		"resident": "person", "residents": "person", "place_lantern": "lantern", "atmosphere": "lantern",
		"feed": "fac_feed_mill", "gather": "basket", "made_at_craft_table": "fac_craft_table", "build_chicken_coop": "egg", "build_sweets_store": "mochi", "build_tea_store": "green_tea"}.get(kind, "goals"))


func _claim(g: GoalData) -> void:
	var r: BackendResult = await ask(&"claim_goal", {"goal": String(g.id)})
	if r.accepted:
		_finish_refused = -1
		_sound(&"fanfare")
		var parts: PackedStringArray = []
		if int(r.data.coins) > 0:
			parts.append(Money.t("+%d銭") % int(r.data.coins))
		if int(r.data.fox) > 0:
			parts.append(Money.t("+%d心付") % int(r.data.fox))
		hud.toast(tr("Goal complete!") + "  " + "  ".join(parts))
		_show_goals()


# --- the merchant boat's orders ---------------------------------------------------------------------------------------

## Polish-02 #40: when the season turns, every open ask that became impossible (the board's orders, customers'
## offers, taken orders, residents' wishes) is swapped for a new one, with no penalty and a small notice.
## Polish-02 #39: when the weather's rules change, a short card says what customers need now (data/weather_rules'
## tips); it waits while another window is open; Settings can turn it off. Not at the start of a session.
var _weather_sig: String = "-"


func _weather_tips() -> void:
	var sig: String = WeatherRules.signature(game.now())
	if _weather_sig == "-":
		_weather_sig = sig
		return
	if sig == _weather_sig or game.tutorial_active:
		return
	if not WeatherRules.tips_on() or sig.is_empty():
		_weather_sig = sig
		return
	if _window != null and is_instance_valid(_window):
		return  # (one pop-up at a time: told once this one closes)
	_weather_sig = sig
	open_weather_tips()


func open_weather_tips() -> void:
	var rules: Array[WeatherRuleData] = WeatherRules.active(game.now())
	var w := CatalogWindow.new()
	w.title = Weather.label(game.now()) + " · " + Weather.temperature_text(game.now())
	w.tab_width = 190.0
	w.tabs.append(["town_umbrella", tr("What customers need"), func(win: CatalogWindow) -> void:
		if rules.is_empty():
			win.note(tr("Mild weather: customers eat anywhere."))
		for r: WeatherRuleData in rules:
			win.row(_plain(tr(r.title), 12, Color("ffd27a")))
			for line: String in r.tips:
				win.note("•  " + tr(line))
		var off := CheckBox.new()
		off.text = tr("Show these tips when the weather changes")
		off.button_pressed = WeatherRules.tips_on()
		off.toggled.connect(func(on: bool) -> void: WeatherRules.set_tips_on(on))
		win.row(off)])
	open_window(w)


var _swept: bool = false


func _season_swap() -> void:
	if not _swept:  # (D467: once a game: orders asking for what the farm can't make (a stall's dish) go)
		_swept = true
		if _drop_undoable() > 0:
			game.next_order_at = 0
			game.notify()
		var levels: Dictionary = {}  # (D468: shelves over their type's number of goods give the last ones back)
		for store: Variant in game.stock:
			levels[String(store)] = game.building_level(&"market", StringName(String(store)), 1)
		ask(&"fit_shelves", {"levels": levels})
	var season: String = Weather.season_of(game.now())
	if game.order_season == season:
		return
	var first: bool = game.order_season.is_empty()
	game.order_season = season
	if first:
		return
	var swapped: int = _drop_undoable()
	if swapped > 0:
		game.next_order_at = 0
		hud.toast(tr("A new season: %d orders swapped for ones you can make now.") % swapped)
		game.notify()


## Every open order, taken order, offer and wish that can't be done now is dropped; how many.
func _drop_undoable() -> int:
	var swapped: int = 0
	for list: Array in [game.orders, game.taken]:
		for i: int in range(list.size() - 1, -1, -1):
			if not OrderRules.still_doable(game, (list[i] as Dictionary).items):
				list.remove_at(i)
				swapped += 1
	for who: Variant in game.offers.keys():
		if not OrderRules.still_doable(game, (game.offers[who] as Dictionary).items):
			game.offers.erase(who)
			swapped += 1
	for who: Variant in game.requests.keys():
		var rq: Dictionary = game.requests[who]
		if not OrderRules.still_doable(game, {String(rq.item): int(rq.count)}):
			game.requests.erase(who)
			swapped += 1
	return swapped


func _refill_orders() -> void:
	if game.orders.size() >= 3 or game.now() < game.next_order_at:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var order: Dictionary = OrderRules.make_board_order(game, rng)  # (#40: in season; out of season only from stock)
	if order.is_empty():
		return
	game.orders.append(order)
	game.next_order_at = game.now() + 20
	game.notify()


## D132 (the owner: "the market is just a place to sell goods to get money"; chosen: keep the stalls and their
## customers): the market's extras step aside. Orders live on the farm (its order board and the HUD's Orders), not on
## the merchant boat; an empty lot builds shops only (no homes, residents or attractions); the Books keep the
## recipes, fish and harvest, not the Customer Book. The code stays: false brings them back.
const MARKET_EXTRAS: bool = false


func _merchant_boat() -> Node3D:
	if not MARKET_EXTRAS:
		return null
	var market := place() as MarketBase
	if market == null or market.water_life == null:
		return null
	return market.water_life.boat("Merchant")


## The orders line icon over the merchant boat while orders wait, with their count (click the boat for them). D247: an
## icon, never floating words.
func _boat_sign() -> void:
	var boat: Node3D = _merchant_boat()
	if boat == null:
		return
	var old: Node = boat.get_node_or_null("OrderSign")
	if old != null:
		old.free()
	_marker(boat, "orders" if not game.orders.is_empty() else "", 4.0, str(game.orders.size()), true)


# --- residents' requests and friendship --------------------------------------------------------------------------------

const MAX_REQUESTS: int = 4


## Now and then a resident thinks of something they'd like (a good of a family they love, unlocked by now): it shows
## as a picture over their head and in the requests list.
func _refill_requests() -> void:
	for who0: Variant in game.requests:  # (D1046: an offer from one already wishing (an older save) is withdrawn)
		game.offers.erase(String(who0))
	if game.requests.size() >= mini(MAX_REQUESTS, game.residents.size()) or game.now() < game.next_request_at:
		return
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.visitors == null:
		return
	# (D1046: and not one who has an order offered or taken: one ask at a time from each)
	var free: Array = game.residents.filter(func(r: Variant) -> bool:
		return not game.requests.has(String(r)) and not game.offers.has(String(r)) \
			and not game.taken.any(func(o: Variant) -> bool: return String((o as Dictionary).get("who", "")) == String(r)))
	if free.is_empty():
		return
	var who := String(free[randi() % free.size()])
	var profile: CustomerProfile = null
	for pr: CustomerProfile in market.visitors.profiles:
		if String(pr.id) == who:
			profile = pr
	var pool: Array[ItemData] = []
	for item: ItemData in game.items.values():
		var unlocked: bool = OrderRules.orderable(game, item)  # (#40: in season)
		var loved: bool = profile == null or profile.favourite_goods.is_empty() or profile.favourite_goods.has(String(item.store))
		if unlocked and loved:
			pool.append(item)
	if pool.is_empty():
		return
	var item: ItemData = pool[randi() % pool.size()]
	var count: int = randi_range(1, 3) if item.kind == ItemData.Kind.PRODUCT else randi_range(2, 5)
	game.requests[who] = {"item": String(item.id), "count": count, "coins": int(item.price * count * 1.8) + 15}
	game.next_request_at = game.now() + 35
	game.notify()


## D766: now and then a customer walks to the Import shop to ask for a good (one at a time); one left waiting too long
## goes. The player is told, the asker shows the good over their head, and a click on them answers.
func _shop_ask_tick() -> void:
	if not game.shop_ask.is_empty():
		await Backend.submit(BackendRequest.new(&"shop_ask_tidy", {}))
		return
	if not ShopAsks.due(game):
		return
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.visitors == null or market.layout == null:
		return
	var slot: BuildingSlot = market.layout.building(StringName(ShopAsks.import_shop(game)))
	if slot == null:
		return
	var profile: CustomerProfile = market.visitors.pick_profile(market.is_night())
	if profile == null or market.visitors._shopping(profile.character.id):  # (D774: a busy market: anyone not shopping
		var free: Array = market.visitors.profiles.filter(func(pr: CustomerProfile) -> bool:  # (a stroller leaves the stroll)
			return pr.night == market.is_night() and not market.visitors._shopping(pr.character.id))
		if free.is_empty():
			return
		profile = free[randi() % free.size()]
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"shop_ask_new", {"who": String(profile.id)}))
	if not r.accepted:
		return
	market.visitors.spawn(profile, slot)
	notify("orders", tr("%s came to the Import shop asking for %d %s") % [tr(profile.character.display_name), int(r.data.count),
		Icons.name_of(String(r.data.item))], func() -> void: open_shop_ask())


## D766: the Import shop's asker's card (beside them while they are there, else over the shop): who, the good (have /
## need), what they give, Give or Not today.
func open_shop_ask() -> void:
	var cur: Dictionary = game.shop_ask
	var market := places.places.get(&"market") as MarketBase
	if cur.is_empty() or market == null:
		hud.toast(tr("Nobody is waiting at the Import shop now."))
		return
	if places.current != &"market":
		places.switch_to(&"market")
	var who: String = String(cur.who)
	var pr: CustomerProfile = _profile(who)
	var c := market.present_ids.get(pr.character.id if pr != null else StringName(who)) as Node3D
	var slot: BuildingSlot = market.layout.building(StringName(String(cur.get("store", ""))))
	var at: Vector3 = (c.position + Vector3(0, 2.6, 0)) if c != null and is_instance_valid(c) else \
		((slot.position + Vector3(0, 3.0, 0)) if slot != null else Vector3.ZERO)
	if c != null and is_instance_valid(c) and audio != null:
		audio.say(c, StringName(who), "order")
	hud.bubble.open(at, market.camera, func(b: ActionBubble) -> void:
		var now_ask: Dictionary = game.shop_ask
		if now_ask.is_empty():
			return
		b.header("ship", "%s  ·  %s" % [tr(pr.character.display_name) if pr != null else who, tr("Import shop")])
		var have: int = game.count(StringName(String(now_ask.item)))
		var gives: Array = [["coin", "+%d" % int(now_ask.coins)]]
		if int(now_ask.kokoro) > 0:
			gives.append(["kokorozuke", "+%d" % int(now_ask.kokoro)])
		b.wish(String(now_ask.item), have, int(now_ask.count), gives)
		b.action("heart", tr("Give"), func() -> void:
			var r: BackendResult = await ask(&"shop_ask_accept", {})
			if r.accepted:
				_sound(&"coin")
				hud.toast(tr("Given: +%d") % int(r.data.coins)), have >= int(now_ask.count), "", &"primary")
		b.action("close", tr("Not today"), func() -> void:
			await ask(&"shop_ask_refuse", {})))


func _recipe_unlocked(item_id: StringName) -> bool:
	for recipe: RecipeData in game.recipes.values():
		if recipe.output == item_id and recipe.unlock_level <= game.level:
			return true
	return false


## A resident with a request near where the player clicked (within reach of their feet), "" if none.
func _resident_at(p: PlaceBase, point: Vector3) -> String:
	var market := p as MarketBase
	if market == null or point == Vector3.INF:
		return ""
	var nodes: Dictionary = {}
	for who: Variant in game.requests:
		nodes[who] = market.present_ids.get(StringName(who))
	return _id_under(nodes)


## D766: whether the click is on the Import shop's asker.
func _shop_asker_at(p: PlaceBase, point: Vector3) -> bool:
	var market := p as MarketBase
	if market == null or point == Vector3.INF or game.shop_ask.is_empty():
		return false
	var pr: CustomerProfile = _profile(String(game.shop_ask.who))
	var nodes: Dictionary = {"asker": market.present_ids.get(pr.character.id if pr != null else StringName(String(game.shop_ask.who)))}
	return not _id_under(nodes).is_empty()


func _profile(who: String) -> CustomerProfile:
	var market := places.places.get(&"market") as MarketBase
	if market != null and market.visitors != null:
		for pr: CustomerProfile in market.visitors.profiles:
			if String(pr.id) == who:
				return pr
	return null


## A resident's request beside them: what they'd like (have / need), the reward, their hearts; give it.
func open_request(p: PlaceBase, who: String) -> void:
	request_opened.emit(who)
	var c := (p as MarketBase).present_ids.get(StringName(who)) as Node3D
	if audio != null:
		audio.say(c, StringName(who), "order")  # (D231: お願いします！)
	hud.bubble.open(c.position + Vector3(0, 2.6, 0), p.camera, func(b: ActionBubble) -> void:
		var ask: Dictionary = game.requests.get(who, {})
		var pr: CustomerProfile = _profile(who)
		b.header("heart", "%s  %s" % [tr(pr.character.display_name) if pr != null else who, _hearts_text(who)])
		if ask.is_empty():
			return
		var have: int = game.count(StringName(ask.item))
		b.wish(String(ask.item), have, int(ask.count), [["coin", "+%d" % int(ask.coins)], ["heart", "+1"]])  # (D492: large)
		b.action("heart", tr("Give"), func() -> void: _give(who), have >= int(ask.count), "", &"primary"))


## D559: the jobs as the picker's cards: [name, picture] (a shop's own picture; a farm job's tool or good).
const JOB_ICONS: Dictionary = {"": "person", "fields": "seed_bag", "orchard": "persimmon", "animals": "egg", "gather": "basket",
	"factories": "build", "orders": "orders", "take_orders": "orders", "fishing": "fish_trap", "atmosphere": "atmosphere",
	"storehouse": "bundle", "errands": "bundle"}


## D607 (the owner: "this card should tell what each job does, in detail; the same for the stalls and stores"): each
## job's card: its name (a star on the favourite), its picture and what they will do there.
func _job_cards(jobs: Array[String], favourite: String = "") -> Array:
	var out: Array = []
	for j: String in jobs:
		var icon: String = String(JOB_ICONS.get(j, "person"))
		if j.begins_with("store:"):
			var t: TownBuildingData = game.lot_type(StringName(j.trim_prefix("store:")))
			if t != null and not t.icon.is_empty():
				icon = t.icon
		# (D720, the owner: "tell how many staff are there by day and by night, so the player knows before choosing")
		var staffed: String = ""
		if not j.is_empty():
			var day: int = 0
			var night: int = 0
			for who: Variant in game.staff:
				if String((game.staff[who] as Dictionary).get("job", "")) != j:
					continue
				var d: StaffData = game.staff_type(String(who))
				var shift: String = d.shift if d != null else "all"
				if shift != "night":
					day += 1
				if shift != "day":
					night += 1
			staffed = tr("Staff now: %d by day · %d by night") % [day, night]
			if j == "gather" and game.level < GatherHelper.UNLOCK_LEVEL:  # (D808)
				staffed = tr("Opens at Town level %d") % GatherHelper.UNLOCK_LEVEL
		out.append([("★ " if not favourite.is_empty() and j == favourite else "") + _job_name(j), icon, _job_details(j), staffed])
	return out


const JOB_DETAILS: Dictionary = {
	"": "Has no job: rests at home.",
	"fields": "Tills bare plots, plants what orders need (or what grew there) and harvests every ripe field.",
	"animals": "Feeds every pen from the storehouse and collects the eggs, milk and wool.",
	"orchard": "Picks ripe fruit and gives the trees the care they ask for.",
	"factories": "Starts the workshops' recipes from the storehouse and collects what they make.",
	"orders": "Fills orders on the board with what is in the storehouse; may rush what an order waits on.",
	"take_orders": "Takes the customers' orders for you.",
	"fishing": "Fishes the waters you have opened and empties the fish traps.",
	"gather": "Clears the forest: trees, rocks, bamboo, digging and plants, with the storehouse's tools, then tools bought from their allowance. Works 2 hours, rests 30 minutes; paid by the day like every helper. Opens at Town level 8.",
	"storehouse": "Keeps the storehouse tidy and carries goods where they are needed.",
	"errands": "Runs errands: carries goods between the farm and the market.",
	"atmosphere": "Looks after the town's decorations: the atmosphere stays high."}
const _WORDS_JOB_DETAILS: Array = ["Has no job: rests at home.",  # i18n
	"Tills bare plots, plants what orders need (or what grew there) and harvests every ripe field.",  # i18n
	"Feeds every pen from the storehouse and collects the eggs, milk and wool.",  # i18n
	"Picks ripe fruit and gives the trees the care they ask for.",  # i18n
	"Starts the workshops' recipes from the storehouse and collects what they make.",  # i18n
	"Fills orders on the board with what is in the storehouse; may rush what an order waits on.",  # i18n
	"Takes the customers' orders for you.", "Fishes the waters you have opened and empties the fish traps.",  # i18n
	"Clears the forest: trees, rocks, bamboo, digging and plants, with the storehouse's tools, then tools bought from their allowance. Works 2 hours, rests 30 minutes; paid by the day like every helper. Opens at Town level 8.",  # i18n
	"Keeps the storehouse tidy and carries goods where they are needed.",  # i18n
	"Runs errands: carries goods between the farm and the market.",  # i18n
	"Looks after the town's decorations: the atmosphere stays high."]  # i18n


func _job_details(job: String) -> String:
	if job.begins_with("store:"):  # (a stall, store or restaurant: what it sells, who is there)
		var id: String = job.trim_prefix("store:")
		var t: TownBuildingData = game.lot_type(StringName(id))
		var sells: String = tr(String(FAMILY_NAMES.get(String(t.sells), GamePlay.plain_words(String(t.sells))))) if t != null and t.sells != &"" else ""
		var line: String = (tr("Sells %s, restocks the shelves from the storehouse and serves the customers.") % sells) if not sells.is_empty() \
			else tr("Serves the customers and restocks from the storehouse.")
		if game.sellers_at(id, true).is_empty():
			line += "  " + tr("No seller there yet.")
		return line
	return tr(String(JOB_DETAILS.get(job, "")))


static func _hearts_text_for(n: int) -> String:
	return "♥".repeat(n) + "♡".repeat(maxi(0, 10 - n))


func _hearts_text(who: String) -> String:
	return _hearts_text_for(int(game.hearts.get(who, 0)))


func _give(who: String) -> void:
	var r: BackendResult = await ask(&"give_request", {"resident": who})
	if not r.accepted:
		return
	hud.bubble.close()  # (D226: the orders window stays open)
	_sound(&"fanfare")
	var pr: CustomerProfile = _profile(who)
	var name_text: String = tr(pr.character.display_name) if pr != null else who
	hud.toast(tr("%s is happy!") % name_text + Money.t("  +%d銭  ♥") % int(r.data.coins))
	_check_new_chapter(who)
	var market := places.places.get(&"market") as MarketBase
	var c := market.present_ids.get(StringName(who)) as MarketCharacter if market != null else null
	if c != null and is_instance_valid(c):
		c.play_action(&"wave")
		_fly_from(market, c.position + Vector3(0, 1.6, 0), "coin", "coin", 4)
	var step: int = FriendStory.HEARTS.find(int(r.data.hearts))
	if step >= 0:  # (a friendship moment: their own words)
		await _scene("", PackedStringArray(["%s|%s" % [who, FriendStory.words(who, step)]]))
		if bool(r.data.gift):
			hud.toast(tr("A gift from %s: a snow lantern to place (storehouse).") % name_text)


func open_orders(tab: int = -1) -> void:
	guide("orders")
	for who: Variant in game.requests:
		request_opened.emit(String(who))
	# polish-02 #23 (the owner: "order modal: sections as tabs on the left"): one window, its sections as tabs; it stays
	# open after an action (D226) and keeps itself up to date (CatalogWindow rebuilds only when something changed)
	var w := CatalogWindow.new()
	w.title = tr("Requests and orders")
	# polish-03 #31: a dot on a section with something ready to deliver
	w.tabs = [["person", tr("Taken orders"), _orders_taken, func() -> bool:
			return game.taken.any(func(o: Variant) -> bool: return OrderRules.ready_to_deliver(game, o))],
		["heart", tr("Neighbours"), _orders_neighbours, func() -> bool:
			return game.requests.values().any(func(ask: Variant) -> bool:
				return game.count(StringName(String((ask as Dictionary).get("item", "")))) >= int((ask as Dictionary).get("count", 1)))],
		["orders", tr("Order board"), _orders_board, func() -> bool: return board_ready(game) > 0],
		["goals", tr("Today's tasks"), _fill_today, func() -> bool: return DailyQuests.claimable(game) > 0]]  # (D493)
	w.tab = tab if tab >= 0 else (0 if not game.taken.is_empty() else (1 if not game.requests.is_empty() else 2))
	open_window(w)


func _orders_taken(w: CatalogWindow) -> void:
	w.note(tr("Taken orders") + "  %d/%d" % [game.taken.size(), MarketRules.order_room(game)])
	if game.taken.is_empty():
		w.note(tr("No orders taken: click a customer with an order bubble."))
	for o: Variant in game.taken:
		w.row(_taken_row(o))


func _orders_neighbours(w: CatalogWindow) -> void:
	if game.requests.is_empty():
		w.note(tr("No wishes right now: residents tell you when they want something."))
	for who: Variant in game.requests:  # (each resident's wish: their portrait, the good, the reward, give)
		var ask: Dictionary = game.requests[who]
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		var face := TextureRect.new()
		var pic := "res://assets/textures/portraits/%s.png" % String(who)
		face.texture = load(pic) as Texture2D if ResourceLoader.exists(pic) else null
		face.custom_minimum_size = Vector2(44, 44)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(face)
		var pr: CustomerProfile = _profile(String(who))
		var name_col := VBoxContainer.new()
		name_col.add_theme_constant_override(&"separation", 0)
		name_col.add_child(UiStyle.label(tr(pr.character.display_name) if pr != null else String(who), 10, UiStyle.TITLE))
		var hearts_label: Label = UiStyle.label(_hearts_text(String(who)), 9, UiStyle.VERMILION)
		hearts_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name_col.add_child(hearts_label)
		name_col.custom_minimum_size = Vector2(120, 0)
		row.add_child(name_col)
		var have: int = game.count(StringName(ask.item))
		row.add_child(_good_link(Icons.amount(String(ask.item), "%d/%d" % [have, int(ask.count)], 40.0, UiStyle.GOOD if have >= int(ask.count) else UiStyle.ERROR, true), String(ask.item)))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
		row.add_child(Icons.amount("coin", str(int(ask.coins)), 26.0))
		var give: Button = Icons.round_button("heart", tr("Give"), 46.0, &"primary")
		give.disabled = have < int(ask.count)
		var resident := String(who)
		give.pressed.connect(func() -> void: _give(resident))
		row.add_child(give)
		w.row(row)


func _orders_board(w: CatalogWindow) -> void:
	if game.orders.is_empty():
		w.note(tr("No orders right now: the boat will bring new ones soon."))
	for o: Variant in game.orders:  # (each order: what it wants as icons with have/need, the reward on its button)
		var order: Dictionary = o
		var have: bool = true
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		if bool(order.get("ship", false)):  # (a crate for the merchant ship: bigger, pays more, D92)
			row.add_child(UiStyle.label(tr("Ship crate"), 9, Color("ffd27a")))
		if not (order.get("off_season", []) as Array).is_empty():  # (#40: from the storehouse, out of season: pays more)
			row.add_child(UiStyle.label(tr("Out of season ×1.5"), 9, Color("9fd3ff")))
		for item: Variant in order.items:
			have = have and game.count(StringName(item)) >= OrderRules.still_needed(order, String(item))
			row.add_child(_order_good("orders", order, String(item)))  # (D816: what is in it, with its own Fill)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
		row.add_child(Icons.amount("coin", str(int(order.coins)), 26.0))
		if int(order.fox) > 0:
			row.add_child(Icons.amount("kokorozuke", str(int(order.fox)), 26.0))
		row.add_child(_change_buttons("orders", String(order.get("id", ""))))  # (polish-02 #46)
		var b: Button = Icons.round_button("orders", tr("Fill all"), 46.0, &"primary")
		b.disabled = not have
		b.pressed.connect(func() -> void: _fill(order))
		row.add_child(Icons.captioned(b, tr("Fill all"), 60.0))
		w.row(row)


## Polish-02 #46: swap this order for a new one, for coins or for kokorozuke (the price rises with each change today;
## the confirmation card shows it first).
func _change_buttons(list: String, id: String) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	col.add_child(_plain(tr("Change"), 8, Color(UiPanel.TEXT, 0.75)))
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override(&"separation", 4)
	col.add_child(pair)
	for pay: String in ["coins", "fox"]:
		var price: int = MarketRules.change_price(game, pay)
		var b: Button = UiStyle.button(("%s %d" % [CurrencyGlyphs.COIN if pay == "coins" else CurrencyGlyphs.TIP, price]), 9)
		b.tooltip_text = tr("Swap this order for a new one")
		b.disabled = (game.coins if pay == "coins" else game.fox) < price
		var how: String = pay
		b.pressed.connect(func() -> void:
			var r: BackendResult = await ask(&"change_order", {"list": list, "id": id, "pay": how})
			if r.accepted:
				_sound(&"pop")
				hud.toast(tr("A new order instead.")))
		pair.add_child(b)
	return col


## D420: call off a taken order, paying a little (coins for a day customer, kokorozuke at night): no heart lost.
func _cancel_button(o: Dictionary) -> Control:
	var col := HBoxContainer.new()  # (D430: the word beside its button, under Change)
	col.add_theme_constant_override(&"separation", 6)
	col.add_child(_plain(tr("Cancel"), 8, Color(UiPanel.TEXT, 0.75)))
	var c: Dictionary = MarketRules.cancel_price(o)
	var night: bool = String(c.pay) == "fox"
	var b: Button = UiStyle.button(("%s %d" % [CurrencyGlyphs.TIP if night else CurrencyGlyphs.COIN, int(c.price)]), 9)
	b.tooltip_text = tr("Call this order off without losing the customer's heart")
	b.disabled = (game.fox if night else game.coins) < int(c.price)
	var id := String(o.id)
	b.pressed.connect(func() -> void:
		var r: BackendResult = await ask(&"cancel_order", {"id": id})
		if r.accepted:
			_sound(&"pop")
			hud.toast(tr("Order cancelled: no heart lost.")))
	col.add_child(b)
	return col


func _fill(order: Dictionary) -> void:
	var r: BackendResult = await ask(&"fill_order", {"order": String(order.id)})
	if r.accepted:
		_sound(&"bell")  # (D265: the orders window stays open and refreshes: the next order is right there)
		hud.toast(tr("Order filled!") + Money.t("  +%d銭") % int(r.data.coins))


## Helpers (store level 3 and up) restock the shelves from the storehouse on their own.
## Only stores with a hired seller restock themselves (game-flow v3: the player farms and delivers by hand first;
## sellers are hired later, phase 5: GameState.sellers). Without one, the storehouse stays the player's.
## D480 (the owner: "a good on the list goes out of stock and the staff don't know which one to refill: refill when
## its quantity is 1"): a seller refills a good on the list when one is left, so it never runs out (an empty good
## left the shelf, and with it the list the seller follows).
const RESTOCK_AT: int = 1
var _seller_dry: Dictionary = {}  # store -> true while its seller has nothing left to put out (polish-02 #7)


## D1086: the goods the other shops of this one's kind sell (on their lists or their shelves): id -> true.
func _siblings_goods(key: String) -> Dictionary:
	var out: Dictionary = {}
	var fam: String = game.family_of(key)
	for other: Variant in game.lots:
		var o := String(other)
		if o == key or game.family_of(o) != fam:
			continue
		for id: Variant in ((game.setups.get(o, {}) as Dictionary).get("order", []) as Array):
			out[String(id)] = true
		for id2: Variant in (game.stock.get(o, {}) as Dictionary):
			if int(game.stock[o][id2]) > 0:
				out[String(id2)] = true
	return out


## D1086: a shop's share of its kind's goods when the kind has more than one shop and it has no list: the kind's goods
## dealt out in turn between its shops (by id); {} (everything) when it is the only one, or its share has none left.
func _my_share(key: String, keep: Dictionary) -> Dictionary:
	var fam: String = game.family_of(key)
	var shops: Array[String] = []
	for other: Variant in game.lots:
		if game.family_of(String(other)) == fam and not game.sellers_at(String(other)).is_empty():
			shops.append(String(other))
	if shops.size() <= 1 or not shops.has(key):
		return {}
	shops.sort()
	var goods: Array[String] = []
	for item: ItemData in game.items.values():
		if String(item.store) == fam:
			goods.append(String(item.id))
	goods.sort()
	var mine: Dictionary = {}
	var spare_mine: bool = false
	var me: int = shops.find(key)
	for i: int in goods.size():
		if i % shops.size() == me:
			mine[goods[i]] = true
			spare_mine = spare_mine or game.count(StringName(goods[i])) - int(keep.get(goods[i], 0)) > 0
	return mine if spare_mine else {}


func _helpers_restock() -> void:
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.layout == null or game.market_open_at <= 0:
		return  # (sellers put the setup out while the market is open; it goes back to the storehouse at the close)
	for slot: BuildingSlot in market.layout.buildings:
		if not slot.in_menu:
			continue
		var sellers: Array[String] = game.sellers_at(String(slot.id))
		if sellers.is_empty():
			continue
		var ktype: TownBuildingData = game.lot_type(slot.id)
		if ktype != null and StallKitchen.is_kitchen(game, ktype.id):  # (D416: a food stall: its ingredients, a few portions)
			for id: Variant in StallKitchen.ingredients(game, ktype.id):
				if game.count(StringName(id)) <= 0:
					continue
				var rk: BackendResult = await Backend.submit(BackendRequest.new(&"stock", {"store": String(slot.id), "item": String(id),
					"count": game.count(StringName(id)), "level": slot.level, "by": sellers[0]}))
				if rk.accepted:
					game.tally_in("restocked", String(slot.id), int(rk.data.count))
					_sellers_act(String(slot.id), &"buy")
			continue
		var planned: Dictionary = (game.setups.get(String(slot.id), {}) as Dictionary).get("qty", {})
		var set_up: bool = game.setups.has(String(slot.id))  # (D453: the player's list, followed as it is)
		var shelf: Dictionary = game.stock.get(String(slot.id), {})
		var keep: Dictionary = {}  # (what the orders and the neighbours' requests need stays in the storehouse: D436)
		for item: ItemData in game.items.values():
			if String(item.store) == game.family_of(String(slot.id)):
				var held: int = MarketRules.held_for_orders(game, String(item.id))
				if held > 0:
					keep[String(item.id)] = held
		var key := String(slot.id)
		var wanted: bool = false  # (polish-02 #7: something on the setup is short on the shelf)
		var any_spare: bool = false
		# D1086 (the owner: "with more than one of the same shop, the staff try not to sell the same things; when it
		# can't be helped, the same goods are fine"): without a list, the kind's goods are shared out between its shops
		var share: Dictionary = {} if set_up else _my_share(key, keep)
		for item: ItemData in game.items.values():
			var id := String(item.id)
			if String(item.store) != game.family_of(key):
				continue
			if not share.is_empty() and not share.has(id):
				continue  # (another shop of this kind sells it)
			var short: bool = int(shelf.get(id, 0)) < (int(planned.get(id, 0)) if not planned.is_empty() else 1)
			if planned.is_empty() or int(planned.get(id, 0)) > 0:
				wanted = wanted or short
			var spare: int = game.count(item.id) - int(keep.get(id, 0))
			if spare <= 0:
				continue
			if set_up and int(planned.get(id, 0)) <= 0:
				continue  # (D453, the owner 13 Dec: "the seller keeps the list the player put": nothing off it, ever)
			if not planned.is_empty() and int(planned.get(id, 0)) <= int(shelf.get(id, 0)):
				continue  # (sellers restock only what the setup card asks for, up to its quantity: D111)
			if int(shelf.get(id, 0)) > RESTOCK_AT + (1 if StaffSkills.at_store(game, key, "early_riser") else 0):  # (D501: Jiro)
				continue  # (D453: not every time one sells; D480: when the last one is left, before it is gone)
			var before: int = int(shelf.get(id, 0))
			var r: BackendResult = await Backend.submit(BackendRequest.new(&"stock", {"store": key, "item": id,
				"count": spare, "level": slot.level, "by": sellers[0]}))
			if r.accepted:
				any_spare = true
				var put: int = int((game.stock.get(key, {}) as Dictionary).get(id, 0)) - before
				if put > 0:
					game.tally_in("restocked", key, put)  # (shown in the stall's Staff tab)
					_sellers_act(key, &"buy")  # (D413: reaching to the shelf: stock put out)
		# (D668: the switch on, one sold-out good on the list with none in the storehouse gives its place to another of the
		# stall's goods the storehouse has, the dearest first)
		if set_up and not game.seller_fixed.has(key):
			var gone: String = ""
			for id: Variant in planned:
				if int(shelf.get(String(id), 0)) <= 0 and game.count(StringName(String(id))) <= 0:
					gone = String(id)
					break
			if not gone.is_empty():
				var best: ItemData = null
				var avoid: Dictionary = _siblings_goods(key)  # (D1086: what the kind's other shops sell, passed over first)
				for pass_n: int in 2:
					for item: ItemData in game.items.values():
						if String(item.store) == game.family_of(key) and not planned.has(String(item.id)) \
								and (pass_n == 1 or not avoid.has(String(item.id))) \
								and game.count(item.id) - int(keep.get(String(item.id), 0)) > 0 and _better_pick(item, best):
							best = item
					if best != null:
						break
				if best != null:
					var sw: BackendResult = await Backend.submit(BackendRequest.new(&"seller_swap", {"store": key, "out": gone,
						"in": String(best.id), "by": sellers[0]}))
					if sw.accepted:
						_sellers_act(key, &"buy")
			# (D705: the list's empty places filled too, one a turn, the dearest good the storehouse has for it)
			var listed: Dictionary = (game.setups.get(key, {}) as Dictionary).get("qty", {})
			var free: int = MarketRules.room(game, key, slot.level).x - ((game.setups.get(key, {}) as Dictionary).get("order", []) as Array).size()
			if free > 0:
				var pick: ItemData = null
				var avoid2: Dictionary = _siblings_goods(key)  # (D1086)
				for pass_n: int in 2:
					for item: ItemData in game.items.values():
						if String(item.store) == game.family_of(key) and not listed.has(String(item.id)) \
								and (pass_n == 1 or not avoid2.has(String(item.id))) \
								and game.count(item.id) - int(keep.get(String(item.id), 0)) > 0 and _better_pick(item, pick):
							pick = item
					if pick != null:
						break
				if pick != null:
					var fill: BackendResult = await Backend.submit(BackendRequest.new(&"seller_swap", {"store": key, "out": "",
						"in": String(pick.id), "by": sellers[0]}))
					if fill.accepted:
						_sellers_act(key, &"buy")
		# (D453: the D411 extras are gone: a seller never adds goods the player didn't put on the list; a good taken off
		# the list was put straight back through the free place it left)
		# polish-02 #7: the seller stops when the storehouse has nothing left for this stall: told once until it is restocked
		# (D473, the owner: "a stall that already has staff doesn't need a notification": the seller restocks it as soon
		# as the storehouse has its goods again; its Staff tab shows they are waiting)
		if wanted and not any_spare and not _seller_dry.has(key):
			_seller_dry[key] = true
		elif any_spare:
			_seller_dry.erase(key)


# --- the hover glow -------------------------------------------------------------------------------------------------------

const HOVER_GLOW: Shader = preload("res://src/features/economy/hover_glow.gdshader")
## Pieces (by model) a click opens, so they light up under the mouse too (polish-01 item 4; checked by a test against
## the click handler).
const HOVER_MODELS: Array[String] = ["farm_farmhouse.glb", "farm_order_board.glb", "store_warehouse_tonya.glb"]
var _hover_node: Node3D = null
var _hover_material: ShaderMaterial
var _hover_wait: float = 0.0
var _mouse: Vector2 = Vector2(-1, -1)


## What the mouse is over that a click would act on (a resident with a wish, the merchant boat, a field, a building),
## or null.
func _hover_target(p: PlaceBase, at: Vector2) -> Node3D:
	_pick_screen = at
	if build.active or (builder != null and builder.active) or at.x < 0.0 or ModalGate.pointer_over_ui(get_viewport()):  # (polish-04 #1)
		return null
	var point: Vector3 = p.ground_point(at)
	if point == Vector3.INF:
		return null
	if p.place_id in [&"forest", &"mountain"] and held.is_empty():  # (D702: the day's finds: their names by the mouse)
		var wv := p.get_node_or_null("Wilds") as WildsView
		var wh: Array = wv.hit(point) if wv != null else []
		if not wh.is_empty():
			return wv.node_of(String(wh[1]))
	var offering: String = _offer_at(p, point)
	if not offering.is_empty():
		return (p as MarketBase).present_ids.get(StringName(offering)) as Node3D
	var asker: String = _resident_at(p, point)
	if not asker.is_empty():
		return (p as MarketBase).present_ids.get(StringName(asker)) as Node3D
	var npc: String = _npc_at(p, point)
	if not npc.is_empty():
		return (p as MarketBase).present_ids.get(StringName(npc)) as Node3D
	var boat: Node3D = _merchant_boat()
	if boat != null and boat.visible and _body_hit(boat) < INF:
		return boat
	if p is MarketBase and held.is_empty():
		var lost: String = _lost_under(at)
		if not lost.is_empty():
			return _lost_nodes[lost] as Node3D
		var fisher: String = _fisher_at(p as MarketBase, point)
		if not fisher.is_empty():
			return _fishers[fisher] as Node3D
		var ship: String = _ship_at(point)
		if not ship.is_empty():
			return _ship_nodes[ship] as Node3D
		var fishing_boat: String = _id_under(_boat_nodes)
		if not fishing_boat.is_empty():
			return _boat_nodes[fishing_boat] as Node3D
	# (D403, the owner: "in the farm, when trees and flowers stand next to each other, it picks the wrong one": the
	# animals, pets, helpers and free trees are no longer checked first by their boxes: each is hit by its own shape,
	# and the one nearest the camera along the mouse's ray wins against the fields, plants and buildings too)
	var wt: String = _wtrap_under(p) if held.is_empty() else ""  # (D514)
	if not wt.is_empty():
		return _wtrap_nodes[wt] as Node3D
	var near: Dictionary = _farm_nearest(p)
	var near_node: Node3D = near.get("node") as Node3D
	var near_d: float = float(near.get("d", INF))
	if held.is_empty() and near_node == null:
		var board: Array = _board_under(p, at)
		if not board.is_empty():
			return board[0] as Node3D
	var hit: Dictionary = _object_under(p, at)  # (D209: the object itself under the mouse, not its footprint)
	if near_node != null and (hit.is_empty() or near_d <= float(hit.d)):
		return near_node
	if hit.is_empty():
		return null
	if hit.type == "piece":
		var piece: PlacePiece = hit.piece
		if piece.kind in [PlacePiece.Kind.FIELD, PlacePiece.Kind.PADDY, PlacePiece.Kind.ORCHARD, PlacePiece.Kind.GATHER, PlacePiece.Kind.FISHING]:
			if not held.is_empty() and not fits_held(p, int(hit.index)):
				return null
			return p.piece_nodes[int(hit.index)]
		if MarketRules.GATHER_PLACES.has(String(p.place_id)) and MarketRules.forest_group(int(hit.index), String(p.place_id)) != "":
			return p.piece_nodes[int(hit.index)]  # (polish-04 #30: every tree, stone and plant of the woods)
		if held.is_empty() and piece.model != null and HOVER_MODELS.any(func(m: String) -> bool: return piece.model.resource_path.ends_with(m)):
			return p.piece_nodes[int(hit.index)]  # (D260: the farmhouse opens; polish-01 item 4: the order board too)
		# (the owner, 12 Dec: a farm decoration no longer glows on hover: a click on it opens nothing since polish-04 #37)
		if held.is_empty() and (piece.has_meta(&"land_office") or piece.has_meta(&"service")):
			return p.piece_nodes[int(hit.index)]  # (the land office, the guard post, the pharmacy)
		return null
	return p.building_nodes.get((hit.slot as BuildingSlot).id) as Node3D


## D403: the farm's pet, helper, animal or free tree nearest the camera under the mouse (each by its own shape), as
## {kind: "pet" / "helper" / "animal" / "tree", id, node, d (along the ray)}; {} for none. Hover and click both ask it,
## then compare it with _object_under's distance: the nearer wins.
func _farm_nearest(p: PlaceBase) -> Dictionary:
	if p is ForestBase and p.place_id == &"forest" and held.is_empty():  # (D1062: the gatherers there, hovered and clicked)
		var fbest: Dictionary = {}
		var fd: float = INF
		for id: Variant in _forest_crew:
			var c: Node3D = _forest_crew[id] as Node3D
			if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
				continue
			var d0: float = _body_hit(c)
			if d0 < fd:
				fd = d0
				fbest = {"kind": "helper", "id": String(id), "node": c, "d": d0}
		return fbest
	if p is MarketBase and held.is_empty():  # (D1125, the owner: "the guards clickable like the customers and helpers")
		var gbest: Dictionary = {}
		var gd: float = INF
		var ev: Node = get_node_or_null(^"ThiefEvent")
		var patrol: Variant = ev.get(&"patrol") if ev != null else null
		var crew: Dictionary = (patrol as Object).get(&"guards") if patrol != null else {}
		for id: Variant in crew:
			var c := crew[id] as Node3D
			if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
				continue
			var d1: float = _body_hit(c)
			if d1 < gd:
				gd = d1
				gbest = {"kind": "helper", "id": String(id), "node": c, "d": d1}
		return gbest
	if not (p is FarmBase) or (p as FarmBase).life == null or not (held.is_empty() or held.begins_with("feed:") or held == "basket"):
		return {}
	var f := p as FarmBase
	var groups: Array = [["pet", _pet_nodes(f)], ["animal", _animal_nodes(f)]]
	if held.is_empty():
		groups += [["helper", f.life.helpers], ["tree", _tree_nodes(p)]]
	var best: Dictionary = {}
	var best_d: float = INF
	for g: Array in groups:
		var nodes: Dictionary = g[1]
		for id: Variant in nodes:
			var d: float = _body_hit(nodes[id] as Node3D)
			if d < best_d:
				best_d = d
				best = {"kind": g[0], "id": String(id), "node": nodes[id], "d": d}
	return best


## D209 (the owner: "hovering should be detected by the object, not the footprint"): the building or field whose own
## model the mouse ray meets first (each mesh's box, then its triangles), as pick_at gives it; {} for none.
func _object_under(p: PlaceBase, at: Vector2) -> Dictionary:
	var cam: Camera3D = p.get_viewport().get_camera_3d()
	if cam == null:
		return {}
	var from: Vector3 = cam.project_ray_origin(at)
	var dir: Vector3 = cam.project_ray_normal(at)
	var best: Dictionary = {}
	var best_d: float = INF
	if p.layout == null:
		return {}
	for slot: BuildingSlot in p.layout.buildings:
		var node: Node3D = p.building_nodes.get(slot.id) as Node3D
		if node == null or not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		var d: float = _ray_hits(node, from, dir)
		if d < best_d:
			best_d = d
			best = {"type": "building", "slot": slot, "d": d}
	for i: int in p.layout.pieces.size():
		var piece: PlacePiece = p.layout.pieces[i]
		if piece.removed or i >= p.piece_nodes.size() or p.piece_nodes[i] == null:
			continue
		var d: float = _ray_hits(p.piece_nodes[i], from, dir)
		if d < best_d:
			best_d = d
			best = {"type": "piece", "index": i, "piece": piece, "d": d}
	return best


## How far along the ray it first meets the node's meshes (INF if it misses): boxes first, triangles for the near ones.
func _ray_hits(node: Node3D, from: Vector3, dir: Vector3) -> float:
	var best: float = INF
	for m: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.name == "Contact":
			continue
		var gt: Transform3D = mi.global_transform
		var box: AABB = gt * mi.get_aabb()
		if box.intersects_ray(from, dir) == null:
			continue
		var tri: TriangleMesh = mi.get_meta(&"tri") if mi.has_meta(&"tri") else null
		if tri == null:
			tri = mi.mesh.generate_triangle_mesh()
			mi.set_meta(&"tri", tri)
		var inv: Transform3D = gt.affine_inverse()
		var hit: Dictionary = tri.intersect_ray(inv * from, (inv.basis * dir).normalized())
		if hit.is_empty():
			continue
		var d: float = from.distance_to(gt * (hit["position"] as Vector3))
		best = minf(best, d)
	return best


func _update_hover(delta: float) -> void:
	_hover_wait -= delta
	if _hover_wait > 0.0:
		return
	_hover_wait = 0.06
	if _hover_node != null and not is_instance_valid(_hover_node):  # (rebuilt by an upgrade: it is gone)
		_hover_node = null
	var p: PlaceBase = place()
	_circle_pet(p)  # (D513: circling the mouse over a pet pets it)
	var target: Node3D = _hover_target(p, _mouse) if p != null else null
	if target != null and not is_instance_valid(target):
		target = null  # (D569: a building rebuilt by an upgrade under the mouse: the old one is gone)
	if target == _hover_node:
		return
	# (D602, the owner's log: picking up a lost item while walking freed it between the checks above and here: never
	# hand on a freed node)
	if _hover_node != null and is_instance_valid(_hover_node):
		_set_glow(_hover_node, false)
		_tool_hint(p, _hover_node, false)
	_hover_node = target
	_set_glow(target, true)
	_tool_hint(p, target, true)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if target != null else Input.CURSOR_ARROW)
	hud.world_tip(_hover_words(p, target))


## D247: the words for what the mouse is over (a tooltip by the mouse: no floating words in the world): a board's own
## tooltip, a building's name, a field's kind; "" for nothing.
func _hover_words(p: PlaceBase, target: Node3D) -> String:
	if target == null or p == null:
		return ""
	for n: Node in [target, target.get_node_or_null("SaleSign")]:
		if n != null and n.has_meta(&"tooltip"):
			return String(n.get_meta(&"tooltip"))
	if target == _merchant_boat():
		return tr("Orders") + " (%d)" % game.orders.size()
	if p is FarmBase and p.piece_nodes.has(target):
		var piece: PlacePiece = p.layout.pieces[p.piece_nodes.find(target)]
		if piece.model != null and piece.model.resource_path.ends_with("farm_farmhouse.glb"):
			return tr("Farmhouse: look inside")
	if p is FarmBase and (p as FarmBase).life != null:  # (D513: a pet: its name, and how to pet it)
		var pets: Dictionary = _pet_nodes(p as FarmBase)
		for k: Variant in pets:
			if pets[k] == target:
				var who: String = _pet_name(String(k)) if String(k).begins_with("wild_") else (tr("The cat") if String(k) == "a04_cat" else tr("The dog"))
				return "%s · %s" % [who, tr("circle the mouse to pet")]
	var gather_find: ForestFindData = _find_at(p, target)
	if gather_find != null:  # (D511: what it is and the tool it takes)
		return "%s · %s" % [tr(gather_find.display_name), _tool_name(gather_find)]
	if target is MarketCharacter and p is MarketBase:
		for who: Variant in (p as MarketBase).present_ids:
			if (p as MarketBase).present_ids[who] == target:
				return _who_name(String(who))
		return ""
	if p.layout != null:
		for slot: BuildingSlot in p.layout.buildings:
			if p.building_nodes.get(slot.id) == target:
				var base: String = String(slot.id)
				if FARM_NAMES.has(base):
					return tr(String(FARM_NAMES[base]))
				return _place_label(slot)
	return ""


## D443 (the owner 13 Dec: "hovering a stall or store tells its type and its name; a default name, just that"): its
## name in the market (numbered when there are several) and its kind, once when they are the same.
func _place_label(slot: BuildingSlot) -> String:
	var t: TownBuildingData = game.lot_type(slot.id)
	var kind: String = tr(t.display_name) if t != null else tr(slot.display_name)
	var name_text: String = String(_place_names().get(String(slot.id), kind))
	return kind if name_text == kind or name_text.is_empty() else "%s · %s" % [name_text, kind]


func _set_glow(target: Variant, on: bool) -> void:  # (Variant: a freed node may arrive and is skipped)
	if target == null or not is_instance_valid(target):
		return
	var node := target as Node3D
	if _hover_material == null:
		_hover_material = ShaderMaterial.new()
		_hover_material.shader = HOVER_GLOW  # (D214: only a little brighter, colours and shadows kept; no outline)
	var rest: Material = null
	for sp: Node in node.find_children("Pic", "Sprite3D", false, false):  # (a lost thing's picture: brighter)
		(sp as Sprite3D).modulate = Color(1.3, 1.3, 1.2) if on else Color.WHITE
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for m: Node in meshes:
		var mi := m as MeshInstance3D
		if _glows(mi, node):
			mi.material_overlay = _hover_material if on else rest
		else:  # (polish-01 item 4: a tree's leaves light up too, along their own shapes)
			var leaf: Material = _leaf_glow(mi)
			if leaf != null:
				mi.material_overlay = leaf if on else rest


## Polish-01 item 4 (the owner: "hover highlight on everything you can interact with; missing on trees"): for a
## see-through part (a leaf card, a leaf atlas) a soft additive copy of its own picture and cut-out, so the leaves
## brighten along their shapes instead of drawing pale squares. Made once per material.
var _leaf_glows: Dictionary = {}


func _leaf_glow(mi: MeshInstance3D) -> Material:
	if mi.mesh == null or mi.name == "Contact":
		return null
	var mat: Material = mi.get_active_material(0)
	if mat == null:
		return null
	var key: int = mat.get_instance_id()
	if _leaf_glows.has(key):
		return _leaf_glows[key]
	var tex: Texture2D = null
	var cut: float = 0.5
	if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		tex = (mat as BaseMaterial3D).albedo_texture
		cut = (mat as BaseMaterial3D).alpha_scissor_threshold
	elif mat is ShaderMaterial:
		for param: StringName in [&"albedo_texture", &"card", &"tuft", &"atlas", &"texture_albedo"]:
			var t: Variant = (mat as ShaderMaterial).get_shader_parameter(param)
			if t is Texture2D:
				tex = t
				break
	var out: StandardMaterial3D = null
	if tex != null:
		out = StandardMaterial3D.new()
		out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		out.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		out.alpha_scissor_threshold = cut
		out.albedo_texture = tex
		out.albedo_color = Color(0.34, 0.32, 0.24)
		out.cull_mode = BaseMaterial3D.CULL_DISABLED
		out.disable_receive_shadows = true
	_leaf_glows[key] = out
	return out


## D209: the hover look goes on the object's solid parts only: not its ground shade, flat yard or path, nor its plants
## (leaves are see-through cards: an outline round them drew pale blobs).
func _glows(mi: MeshInstance3D, owner_node: Node3D) -> bool:
	if mi.mesh == null or mi.name == "Contact" or not mi.is_inside_tree():  # (a node just taken out: a place switch)
		return false
	if (mi.get_aabb().size * mi.global_transform.basis.get_scale()).y < 0.06:
		return false
	var p: Node = mi
	while p != null and p != owner_node:
		if String(p.name).begins_with("Real_"):
			return false
		p = p.get_parent()
	var mat: Material = mi.get_active_material(0)
	if mat is ShaderMaterial:
		var sh: Shader = (mat as ShaderMaterial).shader
		if sh != null and (sh.resource_path.contains("leaf") or sh.resource_path.contains("card") or sh.resource_path.contains("grass") or sh.resource_path.contains("foliage")):
			return false
	if mat is ShaderMaterial:  # (a leaf atlas or a painted card: see-through)
		for param: StringName in [&"albedo_texture", &"card", &"tuft", &"atlas"]:
			var tex: Variant = (mat as ShaderMaterial).get_shader_parameter(param)
			if tex is Texture2D and ((tex as Texture2D).resource_path.contains("leaf") or (tex as Texture2D).resource_path.contains("/cards/")):
				return false
	if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return false
	return true


func _unhandled_input(event: InputEvent) -> void:
	if (photo != null and is_instance_valid(photo)) or (front != null and is_instance_valid(front)):
		return  # (photo mode, the front view: the world is only looked at)
	if Controls.pressed(event, &"hibi_photo") and not (builder != null and builder.active) \
			and get_viewport().gui_get_focus_owner() == null:
		open_photo()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		_hover_farm()
	if builder != null and builder.active:
		return
	if held.begins_with("place_plot:"):  # (D252: R turns the plot 15°; with Shift, 1° at a time)
		var rk := event as InputEventKey
		if rk != null and rk.pressed and event.is_action_pressed(&"hibi_turn", true):
			_plot_turn = fposmod(_plot_turn + (1.0 if rk.shift_pressed else 15.0), 360.0)
			get_viewport().set_input_as_handled()
			return
	if not held.is_empty():
		var key := event as InputEventKey
		var rb := event as InputEventMouseButton
		if (key != null and key.pressed and key.keycode == KEY_ESCAPE) or (rb != null and rb.pressed and rb.button_index == MOUSE_BUTTON_RIGHT):
			empty_hands()
			get_viewport().set_input_as_handled()
			return
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed and ModalGate.blocking(get_viewport()):  # (polish-01 item 34: a pop-up takes the click)
		_press_at = Vector2.INF
		return
	if mb.pressed:
		_press_at = mb.position
		if held.is_empty() and _mountain_press(mb.position):  # (D772: holding on the mountain starts at the press)
			_press_at = Vector2.INF
		return
	if _press_at == Vector2.INF or mb.position.distance_to(_press_at) > CLICK_PIXELS:
		_press_at = Vector2.INF
		return
	_press_at = Vector2.INF
	var p: PlaceBase = place()
	if p == null:
		return
	_pick_screen = mb.position
	var point: Vector3 = p.ground_point(mb.position)
	if build.active:
		build.click(point)
		return
	var offering: String = _offer_at(p, point)
	if not offering.is_empty():
		open_offer(p, offering)
		return
	# (D224: no serving by hand; the only thing taken by hand is an order over someone's head)
	var asker: String = _resident_at(p, point)
	if not asker.is_empty():
		open_request(p, asker)
		return
	if _shop_asker_at(p, point):  # (D766)
		open_shop_ask()
		return
	if p is MarketBase and point != Vector3.INF:  # (D258: a lost belonging glowing on the ground, a fisherman)
		var lost: String = _lost_under(mb.position)
		if not lost.is_empty():
			_pick_lost(p as MarketBase, lost)
			return
		var fisher: String = _fisher_at(p as MarketBase, point)
		if not fisher.is_empty():
			open_tetsu(p as MarketBase, fisher.trim_prefix("tetsu_"))  # (D656: Old Tetsu at his part)
			return
		var ship: String = _ship_at(point)
		if not ship.is_empty():
			open_ship(ship)
			return
		if not _id_under(_boat_nodes).is_empty():  # (polish-02 #36: the fishing boats in port)
			open_boats()
			return
	var npc: String = _npc_at(p, point)  # (D256: anyone else in the market: their card and story)
	if not npc.is_empty():
		open_npc_card(npc)
		return
	var wtrap: String = _wtrap_under(p) if held.is_empty() else ""  # (D514: a trap spot at the lake or the cave)
	if not wtrap.is_empty():
		_wild_trap(p, wtrap)
		return
	var boat: Node3D = _merchant_boat()
	if boat != null and boat.visible and _body_hit(boat) < INF:
		open_orders()
		return
	var market_here := p as MarketBase
	var board_hit: Array = _board_under(p, mb.position)  # (the owner, 11 Dec: the board itself, not the ground round it)
	if not board_hit.is_empty() and String(board_hit[1]).begins_with("water:"):  # (D619: a water for sale)
		var which: String = String(board_hit[1]).trim_prefix("water:")
		if market_here != null:  # (D640: the part, at the land office)
			_office_water = which
			_map_focus = which
			open_land_office(market_here)
			if is_instance_valid(_window):
				_window.show_tab(1)
		else:
			_farm_water_pick = which
			_map_focus = which
			open_waters()
		return
	if market_here != null and not board_hit.is_empty():  # (D216: a board on land to rent)
		open_rent(market_here, String(board_hit[1]))
		return
	var farm_here := p as FarmBase
	if farm_here != null and point != Vector3.INF and held.begins_with("place_plot:"):  # (D252: a new plot placed)
		_place_extra_plot(farm_here, point)
		return
	if farm_here != null and held.is_empty() and not board_hit.is_empty():
		open_land_board(farm_here, String(board_hit[1]) == "paddy")
		return
	if point != Vector3.INF and held.is_empty() and p is MountainBase:  # (D772: the mountain's clearing)
		var mv := _mountain_view()
		var mh: Array = mv.hit(point) if mv != null else []
		if not mh.is_empty():
			_mountain_click(p, mv, mh)
			return
	if point != Vector3.INF and held.is_empty() and p.place_id in [&"forest", &"mountain"]:  # (D695: the day's wilds)
		var wv := p.get_node_or_null("Wilds") as WildsView
		var wh: Array = wv.hit(point) if wv != null else []
		if not wh.is_empty():
			_wilds_click(p, wv, String(wh[0]), String(wh[1]))
			return
	if p is IslandBase and point != Vector3.INF and held.is_empty() and (p as IslandBase).view != null:  # (D832)
		var iid: String = (p as IslandBase).view.hit(point)
		if not iid.is_empty():
			open_island_place(p as IslandBase, iid)
			return
	if p is MarketBase and point != Vector3.INF and held.is_empty() and (p as MarketBase).visitors != null:  # (D830)
		for tp: Array in (p as MarketBase).visitors.temples():
			if Vector2(point.x - (tp[1] as Vector3).x, point.z - (tp[1] as Vector3).z).length() < 1.8:
				open_temple("", true)
				return
	var hit: Dictionary = _object_under(p, mb.position)  # (D209: what the mouse is on, as the hover shows it)
	if hit.is_empty() and held.is_empty() and point != Vector3.INF and p.terrain != null \
			and p.terrain.height(point.x, point.z) < LookDev.WATER_LEVEL:
		# D639 (the owner: "clicking the river, the lake or the sea not bought yet opens the land office's waters")
		var body: String = MarketRules.water_plot_at(p.terrain, point.x, point.z) if p is MarketBase \
			else MarketRules.farm_water_plot_at(p.terrain, point.x, point.z)
		if not (p is MarketBase) and not MarketRules.farm_water_plots(p.terrain).has(body):
			body = ""  # (D812: the farm's lake is scenery, not for sale)
		var owned_it: bool = game.water_plots.has(body)  # (D641: the farm's parts too)
		if not body.is_empty() and owned_it:  # (D651: your water: fish it; D656: the market's too)
			_fish_part(p, body)
			return
		if not body.is_empty() and not owned_it:
			if p is MarketBase:
				_office_water = body  # (D640: the part clicked)
				_map_focus = body
				open_land_office(p as MarketBase)
				if is_instance_valid(_window):
					_window.show_tab(1)
			else:
				_farm_water_pick = body
				_map_focus = body
				open_waters()
			return
	# (D403: the pet, helper, animal or free tree only when it is nearer than the field, plant or building behind it)
	var near: Dictionary = _farm_nearest(p) if (farm_here != null or p is ForestBase or p is MarketBase) and point != Vector3.INF else {}
	if not near.is_empty() and (hit.is_empty() or float(near.d) <= float(hit.get("d", INF))):
		match String(near.kind):
			"pet":
				hud.bubble.close()
				open_pet(farm_here, String(near.id))  # (D513: its card; D1051, the owner: the cat and the shiba too)
			"helper":  # (polish-02 #30: a hired helper's card)
				hud.bubble.close()
				open_helper_info(String(near.id))
			"animal":  # (an animal: fed, collected, or how long it has left: D97)
				hud.bubble.close()
				click_animal(p, String(near.id).get_slice(":", 0), int(String(near.id).get_slice(":", 1)))
			"tree":  # (trees on free ground, D129: tap one)
				open_free_tree(p, String(near.id))
		return
	if p is FarmBase and point != Vector3.INF:  # (plant a sapling in hand on grass)
		if held.begins_with("sapling:") and (hit.is_empty() or String(hit.get("type", "")) == "ground"):
			hud.bubble.close()
			_plant_free(p, point)
			return
		# D812 (the owner: "clicking the land not bought yet opens it, like the market's land office"): a meadow for sale
		if held.is_empty() and (hit.is_empty() or String(hit.get("type", "")) == "ground"):
			for area_id: String in FarmLandRules.AREAS:
				if not game.farm_areas.has(area_id) and (FarmLandRules.AREAS[area_id][0] as Rect2).has_point(Vector2(point.x, point.z)):
					hud.bubble.close()
					_farm_land_pick = area_id
					open_farm_store(STORE_LAND)
					return
	hud.bubble.close()
	if not hud.panel.sticky:  # (D226: the orders window stays until closed)
		hud.panel.hide_panel()
	if p is MarketBase and point != Vector3.INF and (hit.is_empty() or String(hit.get("type", "")) == "ground"):
		var plot_here: String = (p as MarketBase).world.grid.plot_at(point) if (p as MarketBase).world != null else ""
		if not plot_here.is_empty() and not game.land_plots.has(plot_here):
			open_unowned(p as MarketBase, plot_here, point)  # (polish-04 #28)
			return
	if hit.is_empty():
		return
	if hit.type == "piece" and p is FarmBase and fits_held(p, int(hit.index)):
		use_held(p, int(hit.index))
		return
	if hit.type == "piece" and (hit.piece as PlacePiece).has_meta(&"land_office"):  # (D229: the land office: the map)
		open_land_office(p as MarketBase)
		return
	if hit.type == "piece" and (hit.piece as PlacePiece).has_meta(&"service"):  # (D258: the guard post, the pharmacy)
		var svc: String = String((hit.piece as PlacePiece).get_meta(&"service"))
		if svc == "bansho":
			open_bansho(p as MarketBase, p.piece_nodes[int(hit.index)] as Node3D)
		elif svc == "guard_post":  # (D1122: a guard post the player built: its guards)
			open_guard_post(String((hit.piece as PlacePiece).get_meta(&"uid", "")))
		elif svc == "temple":  # (D517: wishes)
			open_temple()
		elif svc == "ship_ticket_office":  # (D832: the island's ship)
			open_ticket_office()
		elif svc == "town_hall":  # (D712: land deeds)
			open_town_hall()
		else:
			open_pharmacy()
		return
	if hit.type == "piece" and (hit.piece as PlacePiece).kind == PlacePiece.Kind.GATHER:
		_gather(p, int(hit.index))
		return
	if hit.type == "piece" and (hit.piece as PlacePiece).model != null \
			and (hit.piece as PlacePiece).model.resource_path.ends_with(TOOL_SHOP_MODEL) and p is ForestBase:
		open_tool_shop(true)  # (polish-04 #29: the forest store: the clearing and gathering tools)
		return
	if hit.type == "piece" and MarketRules.GATHER_PLACES.has(String(p.place_id)) \
			and MarketRules.forest_group(int(hit.index), String(p.place_id)) != "":
		_gather(p, int(hit.index))  # (polish-04 #30: the woods' own trees, stones and plants, with their tool)
		return
	if hit.type == "piece" and (hit.piece as PlacePiece).kind == PlacePiece.Kind.FISHING:
		_fishing(p, int(hit.index))
		return
	if hit.type == "piece" and (hit.piece as PlacePiece).kind == PlacePiece.Kind.ORCHARD:
		open_orchard(p, int(hit.index))
		return
	if hit.type == "piece" and (hit.piece as PlacePiece).model != null \
			and (hit.piece as PlacePiece).model.resource_path.ends_with(TOOL_SHOP_MODEL):  # (polish-01 item 28: Iwao's tools)
		open_tool_shop()
		return
	if hit.type == "piece" and (hit.piece as PlacePiece).model != null \
			and (hit.piece as PlacePiece).model.resource_path.ends_with("farm_farmhouse.glb"):  # (D260: inside the farmhouse)
		open_farmhouse(p)
		return
	if hit.type == "piece" and (hit.piece as PlacePiece).model != null \
			and (hit.piece as PlacePiece).model.resource_path.ends_with("farm_order_board.glb"):  # (D131: the farm's order board)
		open_orders(2)  # (polish-02 #23: on its own tab)
		return
	if hit.type == "piece" and _decor_id(hit.piece as PlacePiece) != "":
		return  # (polish-04 #37: a decoration in the world opens nothing; its details are in the store and the inventory)
	if hit.type == "piece":
		var piece: PlacePiece = hit.piece
		if piece.kind == PlacePiece.Kind.FIELD and not MarketRules.plot_open(game, field_ordinal(p, int(hit.index))):
			open_land(p, int(hit.index))
		elif piece.kind == PlacePiece.Kind.PADDY and not MarketRules.paddy_open(game, paddy_ordinal(p, int(hit.index))):
			open_paddy_land(p, int(hit.index))  # (D228)
		elif piece.kind == PlacePiece.Kind.FIELD or piece.kind == PlacePiece.Kind.PADDY:
			tap_field(p, int(hit.index), piece)
		return
	var slot: BuildingSlot = hit.slot
	if p is FarmBase and slot.id == &"farm_store":
		open_farm_store()
	elif p is FarmBase and slot.has_meta(&"site"):
		open_farm_site(p, slot)
	elif p is FarmBase and MarketRules.ANIMALS.has(String(slot.id)):
		open_pen(p, slot)
	elif p is FarmBase:
		open_workshop(p, slot)
	elif slot.has_meta(&"lot") and slot.get_meta(&"type") == null:
		open_lot(p, slot)
	elif slot.has_meta(&"type") and (slot.get_meta(&"type") as TownBuildingData).kind == TownBuildingData.Kind.HOME:
		open_home(p, slot)
	elif slot.in_menu:
		open_store(p, slot)
	else:
		open_business(p, slot)


# --- requests -------------------------------------------------------------------------------------------------------

## Polish-01 item 6: these spend, sell or trade: a confirmation first (what goes, what comes, the money after),
## built from a dry run of the real rule (StateDiff). Item 7: these give rewards: a card lists what was claimed.
## D452 (the owner 13 Dec: "no confirmation for buying more animals, more plots, delivering orders…"): those go
## straight through (buy_animal, buy_land, buy_paddy, buy_farm_area, place_extra_plot, deliver_order, fill_order,
## give_request), their result shown as before.
const CONFIRM_ACTIONS: Array[StringName] = [&"buy_seeds", &"buy_farm_item", &"buy_sapling", &"expand_pen",
	&"upgrade", &"upgrade_factory", &"upgrade_storehouse", &"build_lot", &"build_farm",
	&"buy_plot", &"buy_decor", &"place_piece", &"build_blueprint", &"sell_goods", &"buy_fish", &"place_furniture", &"hire_staff", &"hire_fisher", &"rent_land",
	&"buy_rented", &"open_water", &"deliver_herbal", &"ship_trade", &"ship_load", &"buy_rare", &"sell_piece", &"buy_seat", &"change_order",  # (D924: rush without a card)
	&"upgrade_house"]
## Always confirmed, even when nothing in the bags goes (selling a placed stall: item 16).
const ALWAYS_CONFIRM: Array[StringName] = [&"sell_piece"]
## D970 (the owner: "remove this card from the chapters' and the challenges' reward claims only"): their coins fly to
## the counter and a short line says it; the card stays for books, the fair's prize and the lost and found.
const REWARD_ACTIONS: Array[StringName] = [&"claim_book", &"fair_prize", &"return_lost"]


func ask(action: StringName, payload: Dictionary) -> BackendResult:
	if CONFIRM_ACTIONS.has(action) and not bool(payload.get("confirmed", false)) and not game.tutorial_active:
		var pv: Dictionary = StateDiff.dry_run(game, action, payload)
		if not String(payload.get("show_piece", "")).is_empty():  # (what is sold, shown on the card)
			(pv.changes as Array).append(["piece", String(payload.show_piece), -1])
		if (pv.result as BackendResult).accepted and (StateDiff.spends(pv.changes) or ALWAYS_CONFIRM.has(action)):
			if not await _confirm(action, pv):
				return BackendResult.refuse("", &"cancelled")
	var before: Dictionary = StateDiff.snapshot(game) if REWARD_ACTIONS.has(action) else {}
	var result: BackendResult = await Backend.submit(BackendRequest.new(action, payload))
	if result.accepted and action in [&"hire_staff", &"assign_staff", &"let_go"]:
		staff_refresh_now.call_deferred()  # (D724, the owner: "a hired helper should appear right away")
	if not result.accepted:
		var missing: String = String(result.error).trim_prefix("needs_") if String(result.error).begins_with("needs_") else ""
		if not missing.is_empty() and not game.farm_item_types.has(StringName(missing)) and game.farm_item_types.has(StringName("tool_" + missing)):
			missing = "tool_" + missing  # (D804: "needs_net", "needs_rod"… name the tool short)
		if String(result.error) == "needs_tool" and payload.has("tool"):
			missing = String(payload.tool)
		if not missing.is_empty() and game.farm_item_types.has(StringName(missing)):
			_need_tool(missing)  # (D788: a card with the tool and a way to buy it, not a passing line)
		elif result.error != &"cancelled":
			hud.toast(_reason(result.error))
	else:
		hold_overlays(0.9)  # (its feedback plays first: a card it caused waits)
		if not before.is_empty():
			var got: Array = StateDiff.between(before, StateDiff.snapshot(game))
			if not got.is_empty():
				_reward_card(got)
	return result


func _confirm(_action: StringName, pv: Dictionary) -> bool:
	var changes: Array = pv.changes
	var coins_lost: bool = changes.any(func(c: Array) -> bool: return String(c[0]) in ["coins", "kokorozuke"] and int(c[2]) < 0)
	var goods_lost: bool = changes.any(func(c: Array) -> bool: return not String(c[0]) in ["coins", "kokorozuke"] and int(c[2]) < 0)
	var card := TradeCard.new()
	card.title_text = tr("Trade?") if coins_lost and goods_lost else (tr("Buy?") if coins_lost else tr("Sell?"))
	card.changes = changes
	card.coins_after = int(pv.coins_after)
	card.names = _change_name
	add_child(card)
	return await card.decided


## Polish-02 #44: the reward card opens the moment the claim is accepted: no waiting for another card, an animation or
## the hold; over anything open (its own layer, above the others). Still only after acceptance (rule 7).
const REWARD_LAYER: int = 60


func _reward_card(got: Array, title: String = "") -> void:
	var card := TradeCard.new()
	card.reward = true
	card.title_text = title if not title.is_empty() else tr("You received")
	card.changes = got
	card.names = _change_name
	add_child(card)
	card.layer = REWARD_LAYER
	rewards_shown += 1


var rewards_shown: int = 0  # (tests: how many reward cards opened)


func _change_name(kind: String, id: String) -> String:
	match kind:
		"item", "seed":
			var it: ItemData = game.items.get(StringName(id)) as ItemData
			return (tr(it.display_name) if it != null else id) + (" " + tr("seeds") if kind == "seed" else "")
		"sapling":
			var t: TreeData = game.tree_types.get(StringName(id)) as TreeData
			return tr(t.display_name) if t != null else id
		"farm_item":
			var f: FarmItemData = game.farm_item_types.get(StringName(id)) as FarmItemData
			return tr(f.display_name) if f != null else id
		"piece":
			var d: BuildPieceData = MarketGrid.piece_data(StringName(id))
			return tr(d.display_name) if d != null else id
	return id


var _hold_until: int = 0


## Cards (a level up…) wait this long: what the player just did is still playing.
func hold_overlays(seconds: float) -> void:
	_hold_until = maxi(_hold_until, Time.get_ticks_msec() + int(seconds * 1000.0))


## D789 (the owner: "tooltips like a Japanese note, the words wrapping, never too long"): before the tooltip of the
## control under the mouse shows, its words are broken into lines: about 40 letters, or 20 where words have no spaces
## (Japanese, Chinese); a line break the text already has is kept. Done once a text (remembered on the control).
const TIP_LINE: int = 40
const TIP_LINE_CJK: int = 20


func _wrap_tooltip() -> void:
	var c: Control = get_viewport().gui_get_hovered_control()
	if c == null or c.tooltip_text.is_empty() or String(c.get_meta(&"tip_done", "")) == c.tooltip_text:
		return
	var wrapped: String = wrap_words(c.tooltip_text)
	c.tooltip_text = wrapped
	c.set_meta(&"tip_done", wrapped)


static func wrap_words(text: String) -> String:
	var out: PackedStringArray = []
	for para: String in text.split("\n"):
		var cjk: bool = para.count(" ") * 12 < para.length() and para.length() > TIP_LINE_CJK
		if cjk:  # (no spaces: broken by letters, never inside a run of Latin letters or digits)
			var line: String = ""
			for ch: String in para:
				line += ch
				if line.length() >= TIP_LINE_CJK and ch.unicode_at(0) > 127:
					out.append(line)
					line = ""
			if not line.is_empty():
				out.append(line)
			continue
		var line2: String = ""
		for word: String in para.split(" ", false):
			if not line2.is_empty() and line2.length() + 1 + word.length() > TIP_LINE:
				out.append(line2)
				line2 = word
			else:
				line2 = word if line2.is_empty() else line2 + " " + word
		out.append(line2)
	return "\n".join(out)


## D788 (the owner: "a card saying there is no saw, with its picture; buy it, opening the right store and section"):
## the missing tool's card; its button: Iwao's store in the woods and on the mountain, Tama's elsewhere, on Tools, the
## tool's card blinking.
func _need_tool(tool_id: String) -> void:
	var tool: FarmItemData = game.farm_item_types.get(StringName(tool_id)) as FarmItemData
	if tool == null:
		return
	var name_text: String = tr(tool.display_name)
	var card := NeedCard.new()
	card.icon_id = tool.icon if not String(tool.icon).is_empty() else tool_id
	card.title_text = tr("No %s left") % name_text
	card.body = tr("This takes a %s. One lasts %d uses.") % [name_text, tool.uses] if tool.uses > 1 else tr("This takes a %s.") % name_text
	var wild: bool = places != null and places.current in [&"forest", &"mountain"]
	card.go_words = tr("Buy at Iwao's store") if wild else tr("Buy at Tama's store")
	card.on_go = func() -> void:
		if wild:
			open_tool_shop(true, name_text)
		else:
			_go_store(2, name_text)
	await _show_overlay(card, card.closed)


func _reason(error: StringName) -> String:
	if String(error).begins_with("needs_") and game.farm_item_types.has(StringName(String(error).trim_prefix("needs_"))):
		# (polish-03 #15: which tool, and where it is sold; a tool wears out after its uses)
		var tool: FarmItemData = game.farm_item_types[StringName(String(error).trim_prefix("needs_"))]
		return tr("This needs a %s: buy them at Tama's store (Tools). Each wears out after %d uses.") % [tr(tool.display_name), tool.uses]
	match error:
		&"outside_land":  # (D630: a tree off the farm's land)
			return tr("Not your land yet")
		&"not_enough_coins", &"not_enough":
			return tr("Not enough money yet.")
		&"not_enough_fox":
			return tr("Not enough kokorozuke yet.")
		&"needs_net":
			return tr("Animals are caught with the net, from Tama's store.")
		&"needs_tool":  # (D772)
			return tr("This takes its tool (a saw, a pickaxe, a sickle or a shovel): Iwao's tool shop in the forest.")
		&"needs_permit":
			return tr("A new area takes a Mountain permit, drawn up at the town hall in the market.")
		&"area_uncleared":
			return tr("Clear this area of the mountain first.")
		&"needs_cleaning_tool":  # (polish-02 #31: no collect points: the forest's trees, rocks and bushes take the tool)
			return tr("This takes the clearing tool, from Tama's store.")
		&"no_cleaning_tool":
			return tr("Clearing a tree takes the cleaning tool (the tool shop).")
		&"missing_ingredients":
			return tr("Missing ingredients in the storehouse.")
		&"contract_over":  # (D808)
			return tr("Their gathering contract has ended: renew it on their card.")
		&"needs_allowance":  # (D808)
			return tr("No tools left and not enough allowance to buy one.")
		&"locked":
			return tr("Unlocks at a higher town level.")
		&"no_space_or_goods":
			return tr("No room on the shelves, or nothing to stock.")
		&"max_level":
			return tr("Already at its highest level.")
		&"needs_food_goat_feed":  # (polish-03 #39: a serow is calmed with goat feed)
			return tr("A serow calms down with goat feed: the feed mill makes it.")
		&"top_level":  # (polish-03 #29: the house)
			return tr("Every room of the house is open.")
		&"lot_taken":
			return tr("Something is already built here.")
		&"limit":
			return tr("The town has one already.")
		&"land_not_bought":
			return tr("Buy this land first.")
		&"no_room":
			return tr("The homes are full: build another home.")
		&"water_closed":
			return tr("Open this water first (Tama's farm store, Waters).")
		&"too_many_takers":
			return tr("Four order takers at most.")
		&"too_many_keepers":
			return tr("Four order keepers at most.")
		&"too_many_guards":  # (D1118, D1122)
			return tr("Every guard post is full (%d guards each): build another guard post (Build, Services).") % ThiefRules.config().guards_per_post
		&"post_full":
			return tr("This guard post has %d guards already.") % ThiefRules.config().guards_per_post
		&"held_for_orders":
			return tr("Those goods are kept for the orders.")
		&"store_full_of_staff":
			return tr("That store has all the sellers it can hold: upgrade it for more.")
		&"storehouse_full":
			return tr("The storehouse is full: sell or use some goods, or make it bigger.")
		&"no_saplings":
			return tr("No saplings: Tama's farm store sells them.")
		&"no_seeds":
			return tr("No seeds left: buy more at the farm store.")
		&"out_of_season":
			return tr("Not in season: it can only be planted in its season.")
		&"queue_full":
			return tr("Every place in the workshop is making something: collect or upgrade it.")
		&"nothing_growing":  # (D762)
			return tr("Nothing of it is growing now: plant, or feed the animals, first.")
		&"priority_busy":  # (D757)
			return tr("This workshop is making a priority order already: wait for it, or make it Instant.")
		&"shop_upgrade":  # (D778)
			return tr("Upgrade the one you have to its top level first: then a second one can be built.")
		&"shop_waiting":
			return tr("Place the one you have in storage first.")
		&"sale_full":  # (D757)
			return tr("That kind of shop has 3 goods on sale already: take one off sale first.")
		&"not_growing":
			return tr("Fertilizer works on a growing crop.")
		&"no_order_slot":
			return tr("All order slots are full: deliver one first.")
		&"order_ran_out":
			return tr("Too late: that order ran out.")
		&"too_close":
			return tr("Too close to another tree.")
		&"not_tilled":
			return tr("Bare soil: till it with the hoe first.")
		&"needs_skill":
			return tr("Learn a skill linked above it first.")
		&"needs_points":
			return tr("Spend more points in this branch first.")
		&"maxed":
			return tr("That skill is at its highest rank.")
		&"no_skill_points":
			return tr("No skill points left: two come with each Town level, one more with a grand reward pack.")
		&"not_here":
			return tr("A tree can't grow here: choose open grass.")
		&"not_enough_materials":
			return tr("Not enough materials: planks, nails and rope come from harvests, workshops and customers.")
		&"not_enough_deeds":
			return tr("Not enough land deeds: they turn up now and then while you farm and sell.")
		&"needs_tool":
			return tr("You need the right tool: it turns up now and then while you farm and sell.")
		&"not_your_land":
			return tr("Rent this land first.")
	return tr("Not possible right now.")


# --- the farm -------------------------------------------------------------------------------------------------------

static func field_key(index: int) -> String:
	return "farm:%d" % index


## A click on a plot (the owner, 11 Dec): bare soil takes the hoe in hand and tills it; a ripe crop takes the sickle in
## hand and harvests it (then moving over other plots keeps going, right-click puts it away); a tilled empty plot shows
## its seeds; a growing crop shows its details.
func tap_field(p: PlaceBase, index: int, piece: PlacePiece) -> void:
	guide("farm_plots")
	var key := field_key(index)
	var g: float = MarketRules.growth(game, key)
	if g < 0.0 and piece.kind == PlacePiece.Kind.FIELD and game.is_untilled(key):
		hud.bubble.close()
		hold("hoe")
		_passed = index
		use_held(p, index)
		return
	if g >= 1.0:
		hud.bubble.close()
		hold("sickle")
		_passed = index
		use_held(p, index)
		return
	open_field(p, index, piece)


func open_field(p: PlaceBase, index: int, piece: PlacePiece) -> void:
	var key := field_key(index)
	var paddy: bool = piece.kind == PlacePiece.Kind.PADDY
	hud.bubble.open(p.piece_nodes[index].position + Vector3(0, 0.8, 0), p.camera,
		func(b: ActionBubble) -> void:
			var g: float = MarketRules.growth(game, key)
			if g < 0.0 and not paddy and game.is_untilled(key):  # (bare soil: the hoe, D136)
				b.header("hoe", tr("Bare soil"))
				b.action("hoe", tr("Till with the hoe"), func() -> void:
					hold("hoe")
					use_held(p, index), true, "", &"primary", 52.0, true)
				return
			if g < 0.0:  # (empty: the seed packets owned, with how many; Buy seeds opens the farm store)
				var any: bool = false
				for item: ItemData in _sorted_items(ItemData.Kind.CROP):
					var have: int = int(game.seeds.get(String(item.id), 0))
					if item.paddy != paddy or have <= 0 or not _sowable(item, paddy):
						continue  # (D434: out of season (or still locked): not offered, the rules would refuse it)
					any = true
					b.action(String(item.id), "%s · %s · ×%d · %s" % [tr(item.display_name), _time(item.grow_seconds), item.harvest,
						Money.t("%d銭") % MarketRules.sell_price(game, item)],
						func() -> void:
							hold(String(item.id))
							_plant(p, index, item, paddy), true, "×%d" % have, &"default", 46.0, true)
				if not any:
					b.header("seed_bag", tr("No seeds for this plot"))
				b.action("shop", tr("Buy seeds"), func() -> void: open_farm_store(0), true, "", &"buy", 46.0, true)
				return
			if g < 1.0 and int(game.farm_items.get("fertilizer", 0)) > 0:
				b.action("fertilizer", tr("Fertilizer: grows faster"), func() -> void:
					hold("fertilizer")
					use_held(p, index), true, "×%d" % int(game.farm_items.fertilizer), &"default", 46.0, true)
			var crop: ItemData = game.items.get(StringName(game.fields[key].crop)) as ItemData
			if g < 1.0:
				b.amounts([[String(crop.id), tr(crop.display_name) + "  ×%d  ·  " % crop.harvest + Money.t("%d銭") % MarketRules.sell_price(game, crop)]])
				b.progress(g, _time(int(ceil((1.0 - g) * crop.grow_seconds))))  # (polish-01 item 5: yield, sell price, time left)
				_rush_actions(b, "field", key)
			else:
				b.action("sickle", tr("Harvest"), func() -> void:
					hold("sickle")
					_harvest(p, index), true, "+%d" % crop.harvest, &"primary", 52.0, true))


## A field's place among the big field's plots (0-based, in the layout's order), -1 for a paddy.
## D228: which paddy this is (0 = the first), -1 if it isn't one.
func paddy_ordinal(p: PlaceBase, index: int) -> int:
	var n: int = 0
	for i: int in p.layout.pieces.size():
		if p.layout.pieces[i].kind == PlacePiece.Kind.PADDY:
			if i == index:
				return n
			n += 1
	return -1


## D228: a locked rice paddy: buy this one (polish-02 #14: only the one clicked).
func open_paddy_land(p: PlaceBase, index: int) -> void:
	open_land_sale(true, paddy_ordinal(p, index))  # (polish-02 #24)


func field_ordinal(p: PlaceBase, index: int) -> int:
	var n: int = 0
	for i: int in p.layout.pieces.size():
		if p.layout.pieces[i].kind == PlacePiece.Kind.FIELD:
			if i == index:
				return n
			n += 1
	return -1


## Overgrown land not yet bought: buy the next piece of land (its plots) for its price.
func open_land(p: PlaceBase, index: int) -> void:
	open_land_sale(false, field_ordinal(p, index))  # (polish-02 #24: the land sale window, this plot first)


## The coop or the barn, still a building site: build it.
func open_farm_site(p: PlaceBase, slot: BuildingSlot) -> void:
	hud.bubble.open((p.building_nodes[slot.id] as Node3D).position + Vector3(0, 1.6, 0), p.camera, func(b: ActionBubble) -> void:
		var spec: Array = MarketRules.FARM_BUILD[String(slot.id)]
		var icon := String(FARM_ICONS[String(slot.id)])
		b.header(icon, tr(slot.display_name))
		b.action(icon, tr("Build the %s") % tr(slot.display_name), func() -> void: _build_farm(p, slot),
			game.level >= int(spec[1]) and game.coins >= int(spec[0]), (tr("Lv%d") % int(spec[1])) if game.level < int(spec[1]) else str(int(spec[0])), &"buy"))


# --- photo mode (D100) -------------------------------------------------------------------------------------------------

var photo: PhotoMode


## The front view (game-flow 3.3): a camera at eye level in front of a place; the interface steps away; a small bar
## with its sales; Back (Esc) returns.
var front: FrontView


func open_front_view(market: MarketBase, slot: BuildingSlot) -> void:
	if market == null:
		return
	if front != null and is_instance_valid(front):
		if not front.is_closing():
			return
		front.finish_now()  # (the last one was still gliding back)
	front = null
	hud.close_popups()
	close_window()
	empty_hands()
	front = FrontView.new()
	front.market = market
	front.slot = slot
	front.play = self
	front.hud = hud
	if places.switch_ui != null:
		front.hide_also.append(places.switch_ui)
	var this_one: FrontView = front
	front.closed.connect(func() -> void:
		if front == this_one:
			front = null)
	add_child(front)


func open_photo() -> void:
	if photo != null and is_instance_valid(photo) or place() == null:
		return
	hud.close_popups()
	close_window()
	empty_hands()
	photo = PhotoMode.new()
	photo.place = place()
	photo.hud = hud
	if places.switch_ui != null:
		photo.hide_also.append(places.switch_ui)
	add_child(photo)


# --- the books (D98): customers, recipes, fish, harvest ---------------------------------------------------------------

func open_books(tab: int = 0) -> void:
	var w := CatalogWindow.new()
	w.title = tr("Books")
	if MARKET_EXTRAS:
		w.tabs.append(["book", tr("Customer Book"), _fill_customers_book])
	for book: String in Books.ORDER:  # (polish-03 #37: a section for each kind of thing to collect)
		var b: String = book
		w.tabs.append([String(Books.TAB_ICONS[book]), tr(String(Books.NAMES[book])),
			func(win: CatalogWindow) -> void: _fill_book(win, b), func() -> bool: return Books.claimable(game, b) > 0])  # (D802)
	if tab == 0 and Books.claimable(game) > 0:  # (D802: opened where a reward waits)
		for i: int in Books.ORDER.size():
			if Books.claimable(game, String(Books.ORDER[i])) > 0:
				tab = i + (1 if MARKET_EXTRAS else 0)
				break
	w.tab = tab
	open_window(w)


func _fill_customers_book(w: CatalogWindow) -> void:
	var market := places.places.get(&"market") as MarketBase
	var total: int = market.visitors.profiles.size() if market != null and market.visitors != null else 0
	w.card("book", tr("Open the Customer Book"), "%d/%d" % [game.met.size(), total], true, func() -> void:
		close_window()
		if market != null and market.menu != null:
			market.menu.open_book())
	w.note(tr("Everyone you have met, their likes and how to meet the rare ones."))


func _fill_book(w: CatalogWindow, book: String) -> void:
	var list: Array[Dictionary] = Books.pages(game, book)
	var found: int = Books.found(game, book)
	# D802 (the owner: "put the collection book's claim at the top"): a reward ready is a banner first, its Claim large
	for step0: String in ["half", "all"]:
		var need0: int = list.size() if step0 == "all" else int(ceil(list.size() / 2.0))
		if found >= need0 and not game.books_claimed.has(book + ":" + step0):
			w.header(_book_claim_banner(book, step0))  # (D807, the owner: "put this on top": above the pages)
	var head: Label = UiStyle.label(tr("Found %d of %d") % [found, list.size()], 11, Color("ffd27a"))
	w.header(head)
	for step: String in ["half", "all"]:  # (the book's rewards)
		var need: int = list.size() if step == "all" else int(ceil(list.size() / 2.0))
		var claimed: bool = game.books_claimed.has(book + ":" + step)
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 10)
		var reward_text: String = (tr("Half the book") if step == "half" else tr("The whole book")) + Money.t("  (%d/%d)   +%d銭") % [mini(found, need), need,
			Books.HALF_COINS if step == "half" else Books.ALL_COINS] + ("" if step == "half" else Money.t("  +%d心付") % Books.ALL_FOX)
		var l: Label = UiStyle.label(reward_text, 10, UiPanel.TEXT)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(l)
		if claimed:
			line.add_child(UiStyle.label(tr("Claimed"), 10, Color(UiPanel.TEXT, 0.6)))
		elif found >= need:
			var b: Button = UiStyle.button(tr("Claim"), 10)
			var st: String = step
			b.pressed.connect(func() -> void: _claim_book(book, st))
			line.add_child(b)
		w.header(line)
	if book == "fish":  # (D665: the river's, the lake's, the sea's; each by rarity, its card in the rarity's colour)
		var waters: Array = ["river", "lake", "sea", "island"]  # (D833: the island's fish last)
		var rank := func(pg: Dictionary) -> int:
			var it: ItemData = game.items.get(StringName(String(pg.get("id", "")))) as ItemData
			return CatchRoll.rank(it) + 10 * maxi(0, waters.find(String(it.water) if it != null else ""))
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return rank.call(a) < rank.call(b))
	var water_was: String = "-"
	for page: Dictionary in list:
		var n: int = int(page.n)
		var known: bool = n > 0
		var title: String = output_name(page.output) if page.has("output") else tr(String(page.name))
		var icon: String = output_icon(page.output) if page.has("output") else String(page.icon)
		var caught: ItemData = game.items.get(StringName(String(page.get("id", "")))) as ItemData if book == "fish" else null
		if caught != null:
			if String(caught.water) != water_was:
				water_was = String(caught.water)
				w.note(tr(String(WATER_NAMES.get(water_was, GamePlay.plain_words(water_was)))))
			var colour: Color = FishCatchCard.RARITY_COLOURS.get(caught.rarity, Color.WHITE)
			var stars: String = "★".repeat(CatchRoll.rank(caught) + 1)
			var fc: Button = w.card(icon, title if known else "？", (stars + "  ×%d" % n) if known else stars, known, func() -> void: pass, colour.darkened(0.35))
			_washi(fc, known, title)
			continue
		var c: Button = w.card(icon, title if known else "？", ("×%d" % n) if known else tr("Not yet"), known, func() -> void: pass, Color(0.45, 0.16, 0.1))
		_washi(c, known, title)


## D802 (the owner: "when there are achievements to collect, town news or a collection book to claim, a notice dot on
## the Menu button"): how many wait behind the Menu, and which of its buttons.
func _menu_waiting() -> Dictionary:
	var ach: int = game.achievements.filter(func(k: Variant) -> bool: return not game.achievements_claimed.has(String(k))).size()
	return {"medal": ach, "book": Books.claimable(game), "news": 1 if game.news_seen < game.market_days else 0}


## D802 (the owner: "redraw the collection books, Japanese art"): a book's card as a washi page (WashiPage): paper,
## an ink frame and corner mounts, words in ink, a red 済 seal once found; not found yet: its shape in sumi ink.
func _washi(c: Button, known: bool, title: String) -> void:
	var page := WashiPage.new()
	page.found = known
	page.seed_n = hash(title)
	c.add_child(page)
	c.move_child(page, 0)
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxEmpty.new()
		c.add_theme_stylebox_override(st, box)
	for l: Node in c.find_children("*", "Label", true, false):
		var lab := l as Label
		if lab.get_theme_color(&"font_color") == UiPanel.TEXT or lab.get_index() == 1:
			lab.add_theme_color_override(&"font_color", Color(0.2, 0.13, 0.08) if known else Color(0.2, 0.13, 0.08, 0.55))
		lab.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0))
	for pic: Node in c.find_children("*", "TextureRect", true, false):
		var tr_pic := pic as TextureRect
		tr_pic.material = null if not known else tr_pic.material
		tr_pic.modulate = Color.WHITE if known else Color(0.16, 0.12, 0.1, 0.75)  # (not yet: a sumi-ink shape)


## D802: a reward ready to claim, at the top of its book: a red-sealed scroll with what it gives and a large Claim.
func _book_claim_banner(book: String, step: String) -> Control:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.95, 0.9, 0.78, 0.96)  # (washi)
	box.border_color = UiStyle.VERMILION
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	panel.add_theme_stylebox_override(&"panel", box)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 12)
	panel.add_child(line)
	var seal_sign: String = "賞"
	var seal: Label = UiStyle.title(seal_sign, 20, Color.WHITE)
	seal.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var seal_box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiStyle.VERMILION
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	seal_box.add_theme_stylebox_override(&"panel", sb)
	seal_box.add_child(seal)
	line.add_child(seal_box)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t: Label = UiStyle.title(tr("Half the book: a reward!") if step == "half" else tr("The whole book: a reward!"), 13, Color(0.2, 0.12, 0.08))
	words.add_child(t)
	var gain: String = Money.t("+%d銭") % (Books.HALF_COINS if step == "half" else Books.ALL_COINS) \
		+ ("" if step == "half" else Money.t("  +%d心付") % Books.ALL_FOX)
	var g: Label = UiStyle.label(gain, 11, Color(0.45, 0.16, 0.1))
	g.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(g)
	line.add_child(words)
	var b: Button = UiStyle.button(tr("Claim"), 13)
	UiStyle.kind(b, &"primary")
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: _claim_book(book, step))
	line.add_child(b)
	return panel


func _claim_book(book: String, step: String) -> void:
	var r: BackendResult = await ask(&"claim_book", {"book": book, "step": step})
	if r.accepted:
		_sound(&"fanfare")
		hud.fly("coin", get_viewport().get_visible_rect().size * 0.5, "coins", 6)
		_refresh_window()
		hud.toast(tr("%s reward!") % tr(String(Books.NAMES[book])) + Money.t("  +%d銭") % int(r.data.coins) + (Money.t(" +%d心付") % int(r.data.fox) if int(r.data.fox) > 0 else ""))


# --- today's tasks (D97, Hibi Town's daily quests) ---------------------------------------------------------------------

func open_today() -> void:
	var w := CatalogWindow.new()
	w.title = tr("Today's tasks")
	w.tabs.append(["goals", tr("Today"), _fill_today, func() -> bool: return DailyQuests.claimable(game) > 0])
	open_window(w)


func _fill_today(w: CatalogWindow) -> void:
	var quests: Array = DailyQuests.draw(game).quests
	var ready: int = DailyQuests.claimable(game)
	if ready > 0:  # (polish-02 #10: everything finished, in one request and one reward card)
		var all: Button = UiStyle.button(tr("Claim all (%d)") % ready, 12)
		all.icon = Icons.best("coin")
		all.add_theme_constant_override(&"icon_max_width", 22)
		all.pressed.connect(_claim_daily_all)
		var top := HBoxContainer.new()
		top.alignment = BoxContainer.ALIGNMENT_END
		top.add_child(all)
		w.row(top)
	var done_count: int = 0
	for q: Variant in quests:
		done_count += 1 if bool(q.claimed) else 0
	w.note(tr("%d tasks today, %d claimed. More tasks as your town grows.") % [quests.size(), done_count])
	for i: int in quests.size():
		var q: Dictionary = quests[i]
		var have: int = DailyQuests.have(game, q)
		var done: bool = have >= int(q.target)
		var text: String = DailyQuests.text_of(game, q)
		var icon: String = String(q.item) if q.has("item") else String({"visit": "home", "plant": "seed_bag", "harvest": "sickle",
			"collect": "storehouse", "sell": "coin", "order": "orders", "gather": "wood", "place_decor": "lantern", "feed": "egg",
			"fish": "ayu"}.get(String(q.kind), "goals"))
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		var pic := TextureRect.new()
		pic.texture = Icons.best(icon)
		pic.custom_minimum_size = Vector2(48, 48)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(pic)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var name_label: Label = UiStyle.label(text, 11, UiStyle.GOOD if done else UiPanel.TEXT)
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		col.add_child(name_label)
		var info_text: String = Money.t("%d/%d   +%d銭   +%d XP") % [have, int(q.target), int(q.coins), int(q.xp)]
		var info: Label = UiStyle.label(info_text, 9, Color("ffd27a"))
		info.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		col.add_child(info)
		if bool(q.claimed):
			row.add_child(UiStyle.label(tr("Claimed"), 10, Color(UiPanel.TEXT, 0.6)))
		elif done:
			var index: int = i
			var b: Button = UiStyle.button(tr("Claim"), 11)
			b.icon = Icons.best("coin")
			b.add_theme_constant_override(&"icon_max_width", 22)
			b.pressed.connect(func() -> void: _claim_daily(index))
			row.add_child(b)
		w.row(row)
	w.note(tr("New tasks every day."))  # (#11)


func _claim_daily_all() -> void:
	var r: BackendResult = await ask(&"claim_daily_all", {})
	if r.accepted:
		_sound(&"fanfare")


func _claim_daily(index: int) -> void:
	var r: BackendResult = await ask(&"claim_daily", {"index": index})
	if r.accepted:
		_sound(&"fanfare")
		hud.toast(tr("Task done!") + Money.t("  +%d銭  +%d XP") % [int(r.data.coins), int(r.data.xp)])


# --- the animals, one by one (D97, Hibi Town's ranch) -------------------------------------------------------------------

## D223: materials as words ("Plank 1/2 · Nails 0/1": what the storehouse has of what is needed).
func _materials_text(mats: Dictionary) -> String:
	var parts: Array[String] = []
	for id: Variant in mats:
		var item: ItemData = game.items.get(StringName(String(id))) as ItemData
		parts.append("%s %d/%d" % [tr(item.display_name) if item != null else String(id), game.count(StringName(String(id))), int(mats[id])])
	return " · ".join(parts)


## D223: a material or a tool found (a harvest, a workshop's goods, a customer, gathering): it flies to the storehouse
## with a short note.
func _show_drop(r: BackendResult) -> void:
	if r == null or not r.accepted or not (r.data as Dictionary).has("drop"):
		return
	var id := String(r.data.drop)
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	var found_name: String = tr(item.display_name) if item != null else id
	notify("find", tr("Found: %s!") % found_name, func() -> void: open_storehouse(0, found_name), "", id)  # (D719: to it, blinking)  # (D471; D598: a pop-up of its own, never in the list)
	var p: PlaceBase = place()
	var cam: Camera3D = p.get_viewport().get_camera_3d() if p != null and p.is_inside_tree() else null
	if p != null and cam != null:
		var target: Vector3 = p.camera.target_position if p.camera != null else Vector3.ZERO
		_fly_from(p, target + Vector3(0, 1.5, 0), id, "storehouse", 1)


## D229 (the owner: "a land rent building where the player rents with the map, so they don't search for the signs"):
## the land office's window: the map of every plot (yours, for rent, not yet), and the chosen one's price, deeds and
## Rent. Open until closed.
var _office_pick: String = ""


func open_land_office(m: MarketBase, at_tab: int = 0) -> void:
	guide("land_office")
	if _office_pick.is_empty() or game.land_plots.has(_office_pick):
		for id: String in MarketGrid.PLOTS:
			if not game.land_plots.has(id):
				_office_pick = id
				break
	# polish-02 #25 (the owner: "a modal with a beautiful, realistic map of the market showing owned land, land for rent
	# and the price of each plot"): the market itself from above, the plots over it; pick one, rent or buy it beside
	_map_views.clear()
	var w := CatalogWindow.new()
	w.title = tr("Land office")
	w.face = load("res://assets/textures/portraits/s12_ishida.png") as Texture2D if ResourceLoader.exists("res://assets/textures/portraits/s12_ishida.png") else null
	# polish-04 #32 (the owner: "redraw the land office map in 3D: real terrain, buildings, water and trees, with light
	# animation; rendered only while the map is open"): the market itself, live, from above (its water moving, boats,
	# people walking), drawn by a camera of its own that lives in the office's window and goes with it
	var live := SubViewport.new()
	live.name = "LiveMap"
	var area: Rect2 = LandMap.area()
	live.size = Vector2i(int(round(720.0 * area.size.x / area.size.y)), 720)
	live.world_3d = m.get_world_3d()
	live.msaa_3d = Viewport.MSAA_2X
	live.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = area.size.y
	cam.near = 1.0
	cam.far = 300.0
	cam.cull_mask &= ~MarketWorld.VIEW_ONLY_LAYER  # (D857: no streaks aimed at the player's view)
	live.add_child(cam)
	w.add_child(live)
	cam.global_position = Vector3(area.get_center().x, 80.0, area.get_center().y)
	cam.rotation_degrees = Vector3(-90.0, 0.0, 0.0)  # (north up, as the plots are drawn)
	cam.current = true
	_office_photo = live.get_texture()
	w.tabs = [["land", tr("The market's land"), func(win: CatalogWindow) -> void: _office_tab(win, m)],
		["ayu", tr("Waters"), func(win: CatalogWindow) -> void: _office_waters(win, m)]]  # (D619; D639: like the land)
	w.tab = at_tab  # (D801: 1 = Waters, for "Buy a water part at the market")
	open_window(w)


var _office_photo: Texture2D = null

## D649 (the owner: "the land and water maps zoom in and out; the part clicked shown close when the window opens"):
## each map's zoom and place kept while its window is open (a pick rebuilds the tab), and the part clicked in the
## world (_map_focus) opened close up.
var _map_views: Dictionary = {}
var _map_focus: String = ""


func _map_view(map: LandMap, key: String, part_rect: Rect2) -> void:
	if not _map_focus.is_empty() and map.selected == _map_focus and part_rect.has_area():
		map.focus_rect = part_rect
		_map_focus = ""
	else:
		map.view = _map_views.get(key, Vector3.ZERO)
	map.viewed.connect(func(v: Vector3) -> void: _map_views[key] = v)


## Polish-02 #25: a picture of the market from straight above (an orthographic camera in its own world, drawn once and
## freed: nothing runs while the office is closed).
func _market_photo(m: MarketBase, area: Rect2) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(int(round(900.0 * area.size.x / area.size.y)), 900)
	vp.world_3d = m.get_world_3d()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = area.size.y
	cam.near = 1.0
	cam.far = 300.0
	cam.cull_mask &= ~MarketWorld.VIEW_ONLY_LAYER  # (D857)
	vp.add_child(cam)
	add_child(vp)
	cam.global_position = Vector3(area.get_center().x, 80.0, area.get_center().y)
	cam.rotation_degrees = Vector3(-90.0, 0.0, 0.0)  # (north up, as the map is drawn)
	cam.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	return ImageTexture.create_from_image(img)


var _office_plots_shown: bool = true  # (D455)


## D639 (the owner: "the waters' section like the land's: the parts of the river, lake and sea to buy, not the fish"):
## the market's picture with each water on it (WaterMap); the chosen one's name, price or level, and Buy beside it.
var _office_water: String = ""  # (D640: a part of the water, MarketRules.water_plots)


func _office_waters(w: CatalogWindow, m: MarketBase) -> void:
	var parts: Dictionary = MarketRules.water_plots(m.terrain)
	var ids: Array = parts.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool:  # (the river first, then the lake and the sea; west to east)
		var wa: int = MarketRules.WATER_ORDER.find(String(parts[a].water))
		var wb: int = MarketRules.WATER_ORDER.find(String(parts[b].water))
		return wa < wb or (wa == wb and (parts[a].rect as Rect2).position.x < (parts[b].rect as Rect2).position.x))
	if not parts.has(_office_water) or game.water_plots.has(_office_water):
		_office_water = ""
		for id: Variant in ids:
			if not game.water_plots.has(String(id)):
				_office_water = String(id)
				break
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	var map := WaterMap.new()
	map.game = game
	map.terrain = m.terrain
	map.selected = _office_water
	map.photo = _office_photo
	map.photo_rect = LandMap.area()
	map.custom_minimum_size = LandMap.size_for(300.0)  # (D640, the owner: "it overflows the screen")
	map.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	map.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_map_view(map, "office_water", (parts[_office_water].rect as Rect2) if parts.has(_office_water) else Rect2())
	map.picked.connect(func(chosen: String) -> void:
		_office_water = chosen
		w._refresh = 0.0)
	row.add_child(map)
	var side := VBoxContainer.new()
	side.add_theme_constant_override(&"separation", 8)
	side.custom_minimum_size = Vector2(200, 0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	w.row(row)
	var owned_n: int = ids.filter(func(id: Variant) -> bool: return game.water_plots.has(String(id))).size()
	side.add_child(_wrapped(tr("%d of %d parts of the water are yours.") % [owned_n, ids.size()], 9, Color(UiPanel.TEXT, 0.7)))
	if _office_water.is_empty():
		side.add_child(_wrapped(tr("All the waters are yours."), 12, UiPanel.TEXT))
		return
	var part: String = _office_water
	var water: String = String(parts[part].water)
	var spec: Array = MarketRules.WATERS[water]
	var nth: int = ids.filter(func(id: Variant) -> bool: return String(parts[id].water) == water).find(part) + 1
	side.add_child(_wrapped(tr("%s · part %d") % [tr(String(WATER_NAMES.get(water, GamePlay.plain_words(water)))), nth], 14, Color("ffd27a")))
	if game.water_plots.has(part):
		side.add_child(_wrapped(tr("This part of the water is yours: things may go on it."), 10, UiPanel.TEXT))
		return
	var open_now: bool = game.level >= int(spec[0])
	side.add_child(Icons.amount("coin", Money.t("%d銭") % int(spec[1]), 24.0, Color("ffd27a")))
	if not open_now:
		side.add_child(Icons.amount("star", tr("Level %d") % int(spec[0]), 24.0, UiStyle.MUTED))
	side.add_child(_wrapped(tr("Once yours, things may go on this part of the water; its first part also opens its fishing."), 9,
		Color(UiPanel.TEXT, 0.7)))
	var buy_b: Button = UiStyle.button(tr("Buy this part"), 11)
	buy_b.disabled = not (open_now and game.coins >= int(spec[1]))
	buy_b.pressed.connect(func() -> void: _buy_water_part(m, part))
	side.add_child(buy_b)


## A line that wraps inside the side panel (D640: nothing runs off the window).
func _wrapped(text: String, size: int, colour: Color) -> Label:
	var l: Label = _plain(text, size, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(190, 0)
	return l


func _buy_water_part(m: MarketBase, part: String) -> void:
	var r: BackendResult = await ask(&"buy_water_plot", {"plot": part})
	if not r.accepted:
		return
	_sound(&"fanfare")
	hud.toast(tr("This part of %s is yours: things may go on it now.") % tr(String(WATER_NAMES.get(String(r.data.water), ""))).to_lower())
	if m.world != null:
		m.world.sync()
	_water_signs_tick(true)
	_refresh_window()


func _office_tab(w: CatalogWindow, m: MarketBase) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	var map := LandMap.new()
	map.game = game
	map.selected = _office_pick
	map.photo = _office_photo
	map.photo_rect = LandMap.area()
	map.custom_minimum_size = LandMap.size_for(370.0)  # (polish-03 #27: framed, its legend under it, no empty bands)
	map.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	map.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for id: String in MarketGrid.PLOTS:
		map.names[id] = tr("Your town") if id == "west_town" else tr(String(LandSigns.NAMES.get(id, GamePlay.plain_words(id))))
	map.show_plots = _office_plots_shown
	_map_view(map, "office_land", (MarketGrid.PLOTS[_office_pick][0] as Rect2) if MarketGrid.PLOTS.has(_office_pick) else Rect2())
	map.picked.connect(func(id: String) -> void:
		_office_pick = id
		w._refresh = 0.0)
	var map_col := VBoxContainer.new()  # (D455: the map, and under it the button that hides its squares)
	map_col.add_theme_constant_override(&"separation", 6)
	map_col.add_child(map)
	var toggle: Button = UiStyle.button(tr("Hide the plots") if _office_plots_shown else tr("Show the plots"), 10)
	toggle.tooltip_text = tr("Just the land as it is, without the plots' squares")
	toggle.pressed.connect(func() -> void:
		_office_plots_shown = not _office_plots_shown
		map.show_plots = _office_plots_shown
		map.queue_redraw()
		toggle.text = tr("Hide the plots") if _office_plots_shown else tr("Show the plots"))
	map_col.add_child(toggle)
	row.add_child(map_col)
	var side := VBoxContainer.new()
	side.add_theme_constant_override(&"separation", 8)
	side.custom_minimum_size = Vector2(250, 0)
	row.add_child(side)
	w.row(row)
	if _office_pick.is_empty():
		side.add_child(_plain(tr("All the land is yours."), 12))
		return
	var plot: String = _office_pick
	var spec: Array = MarketGrid.PLOTS[plot]
	var deeds: int = Materials.deeds_for(plot)
	side.add_child(_plain(tr(String(LandSigns.NAMES.get(plot, GamePlay.plain_words(plot)))) if plot != "west_town" else tr("Your town"), 14, Color("ffd27a")))
	var r: Rect2 = spec[0]
	side.add_child(_plain(tr("%s × %s m") % [str(int(r.size.x)), str(int(r.size.y))], 10, Color(UiPanel.TEXT, 0.7)))
	if game.rented.has(plot):
		side.add_child(_plain(tr("Rented: %s a day, paid at midnight.") % (Money.t("%d銭") % int(game.rented[plot].rent)), 10))
		var buy_out: Button = UiStyle.button(tr("Buy it outright") + "  " + Money.t("%d銭") % int(spec[1]), 11)
		buy_out.disabled = not (game.coins >= int(spec[1]) and game.count(&"land_deed") >= deeds)
		buy_out.pressed.connect(func() -> void: _buy_rented(m, plot))
		side.add_child(buy_out)
		return
	if game.land_plots.has(plot):
		side.add_child(_plain(tr("This land is yours."), 11))
		return
	var open_now: bool = game.level >= int(spec[2])
	side.add_child(Icons.amount("coin", Money.t("%d銭") % int(spec[1]), 26.0, Color("ffd27a")))
	side.add_child(_info_amount("land_deed", "%d/%d" % [game.count(&"land_deed"), deeds]))  # (D691: its card on a click)
	if not open_now:
		side.add_child(Icons.amount("star", tr("Level %d") % int(spec[2]), 26.0, UiStyle.MUTED))
	var buy_b: Button = UiStyle.button(tr("Buy this land"), 11)  # (polish-04 #28: land is only bought)
	buy_b.disabled = not (open_now and game.coins >= int(spec[1]) and game.count(&"land_deed") >= deeds)
	buy_b.pressed.connect(func() -> void: _rent_land(m, plot))
	side.add_child(buy_b)


func _rent_by_day(m: MarketBase, plot: String) -> void:
	var r: BackendResult = await ask(&"rent_plot", {"plot": plot})
	if not r.accepted:
		return
	_sound(&"chime")
	hud.toast(tr("New land, rented! The market can grow here."))
	if m.world != null:
		m.world.sync()
	m.land_signs.refresh()
	open_land_office(m)


func _buy_rented(m: MarketBase, plot: String) -> void:
	var r: BackendResult = await ask(&"buy_rented", {"plot": plot})
	if r.accepted:
		_sound(&"fanfare")
		hud.toast(tr("The land is yours for good: no more rent."))
		open_land_office(m)


## D216: the window of a plot of land to rent (from its notice board): its name, its price or the level it opens at.
func open_rent(m: MarketBase, plot: String) -> void:
	var spec: Array = MarketGrid.PLOTS[plot]
	var board := m.land_signs.signs.get(plot) as Node3D
	if board == null:
		return
	hud.bubble.open(board.global_position + Vector3(0, 2.4, 0), m.camera, func(b: ActionBubble) -> void:
		b.header("land", tr("Land for sale") + " · " + tr(String(LandSigns.NAMES.get(plot, GamePlay.plain_words(plot)))))
		var open_now: bool = game.level >= int(spec[2])
		var deeds: int = Materials.deeds_for(plot)  # (D223: land deeds, like Hay Day's)
		b.amounts([["land_deed", "%d/%d" % [game.count(&"land_deed"), deeds]]])
		b.action("land", tr("Buy this land"), func() -> void:
			hud.bubble.close()
			_rent_land(m, plot),
			open_now and game.coins >= int(spec[1]) and game.count(&"land_deed") >= deeds,
			(Money.t("%d銭") % int(spec[1])) if open_now else (tr("Level %d") % int(spec[2])), &"buy"))


## Polish-04 #28 (the owner: "clicking land that isn't bought yet opens a small modal saying the land isn't owned yet,
## with an Open land office button"): over the spot clicked.
func open_unowned(m: MarketBase, plot: String, at: Vector3) -> void:
	hud.bubble.open(at + Vector3(0, 1.2, 0), m.camera, func(b: ActionBubble) -> void:
		b.header("land", tr("This land isn't yours yet") + " · " + tr(String(LandSigns.NAMES.get(plot, GamePlay.plain_words(plot)))))
		b.action("land", tr("Open land office"), func() -> void:
			hud.bubble.close()
			_office_pick = plot
			_map_focus = plot
			open_land_office(m), true, "", &"primary", 48.0, true))


func _rent_land(m: MarketBase, plot: String) -> void:
	var r: BackendResult = await ask(&"buy_plot", {"plot": plot})
	if not r.accepted:
		return
	_sound(&"chime")
	hud.toast(tr("New land! The market can grow here."))
	if m.world != null:
		m.world.sync()
	m.land_signs.refresh()


## A coop or barn: its animals (hungry, eating, ready), Feed all, Collect all, one more animal, a bigger pen.
func open_pen(p: PlaceBase, slot: BuildingSlot) -> void:
	# D230 (the owner: "make the cow, chicken and fish windows like the factories', with details and everything"): a
	# window with the animals' places (each one's state and time), Feed all, Collect all, one more; and an Upgrade tab
	var id := String(slot.id)
	var w := CatalogWindow.new()
	w.title = tr(String(FARM_NAMES[id]))
	w.tab_width = 138.0  # (D416: "Ingredients" whole)
	w.tabs.append([String(FARM_ICONS[id]), tr("Animals"), func(win: CatalogWindow) -> void: _fill_pen(win, p, id), func() -> bool:
		for i: int in MarketRules.pen(game, id).size():  # (polish-03 #31: something to collect)
			if MarketRules.animal_state(game, id, i) == "ready":
				return true
		return false])
	w.tabs.append(["star", tr("Grow"), func(win: CatalogWindow) -> void: _fill_pen_upgrade(win, id)])  # (polish-01 item 31: Hibi Town's)
	open_window(w)


func _fill_pen(w: CatalogWindow, p: PlaceBase, id: String) -> void:
	var spec: Dictionary = MarketRules.ANIMALS[id]
	var list: Array = MarketRules.pen(game, id)
	var cap: int = MarketRules.pen_capacity(game, id)
	var hungry: int = 0
	var ready: int = 0
	for i: int in list.size():
		var st: String = MarketRules.animal_state(game, id, i)
		hungry += 1 if st == "hungry" else 0
		ready += 1 if st == "ready" else 0
	var feed: ItemData = game.items.get(StringName(String(spec.feed))) as ItemData
	var product: ItemData = game.items.get(StringName(MarketRules.animal_product(game, id, -1))) as ItemData
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 14)
	head.add_child(Icons.amount(pen_animal_icon(id), "%d/%d" % [list.size(), cap], 26.0, UiPanel.TEXT))
	head.add_child(_good_link(Icons.amount(String(spec.feed), "%s: %d" % [tr(feed.display_name) if feed != null else "", game.count(StringName(String(spec.feed)))], 26.0,
		UiPanel.TEXT if game.count(StringName(String(spec.feed))) > 0 else UiStyle.ERROR), String(spec.feed)))  # (D569)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var feed_all: Button = UiStyle.button(tr("Feed all") + (" (%d)" % hungry if hungry > 0 else ""), 12)
	feed_all.disabled = hungry <= 0 or game.count(StringName(String(spec.feed))) <= 0
	feed_all.pressed.connect(func() -> void: _feed_animal(p, id, -1))
	head.add_child(feed_all)
	var collect: Button = UiStyle.button(tr("Collect all") + (" (%d)" % ready if ready > 0 else ""), 12)
	UiStyle.kind(collect, &"primary")
	collect.disabled = ready <= 0
	collect.pressed.connect(func() -> void: _collect_animal(p, id, -1))
	# D850 (the owner: "a rush button for the animals too, and a rush all"): every animal still eating, ready now
	var all_price: Vector2i = MarketRules.pen_rush_price(game, id)
	if all_price != Vector2i.ZERO:
		var rush_all: Button = UiStyle.button(Money.t(tr("Rush all · %d銭")) % all_price.x, 12)
		rush_all.tooltip_text = tr("Every animal still eating is ready at once.")
		rush_all.disabled = game.coins < all_price.x
		rush_all.pressed.connect(func() -> void:
			var r: BackendResult = await ask(&"rush_pen", {"pen": id, "pay": "coins"})
			if r.accepted:
				_sound(&"chime")
				hud.toast(tr("Done now!"))
				_refresh_window())
		head.add_child(rush_all)
	head.add_child(collect)
	w.row(head)
	if id == "fish_pond":
		w.row(_pond_choice())
	var places := HBoxContainer.new()  # (a place for each animal the pen holds: its state and time; the next free one: buy)
	places.add_theme_constant_override(&"separation", 8)
	var rush_buttons: Dictionary = {}  # (D850: place -> its Rush button)
	for i: int in cap:
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(70, 84)
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(10)
		style.bg_color = Color(UiPanel.NIGHT, 0.5)
		style.border_color = Color(UiPanel.GLOW, 0.5 if i < list.size() else 0.15)
		style.set_border_width_all(2)
		box.add_theme_stylebox_override(&"panel", style)
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(col)
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(36, 36)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var words: String = ""
		if i < list.size():
			var st: String = MarketRules.animal_state(game, id, i)
			if st == "hungry":
				pic.texture = Icons.best(String(spec.feed))
				words = tr("Hungry")
			elif st == "ready":
				pic.texture = Icons.best(MarketRules.animal_product(game, id, i))
				words = tr("Ready")
			else:
				pic.texture = Icons.best(MarketRules.animal_product(game, id, i))
				pic.modulate = Color(1, 1, 1, 0.45)
				var left: float = (1.0 - MarketRules.animal_progress(game, id, i)) * float(MarketRules.animal_seconds(game, id, i))
				words = _time(int(ceil(left)))
				var one: Vector2i = MarketRules.rush_price(game, "animal", "%s:%d" % [id, i])
				if one != Vector2i.ZERO:  # (D850: this one ready now)
					var rb: Button = UiStyle.rush_button(one.x)
					rb.disabled = game.coins < one.x
					var key: String = "%s:%d" % [id, i]
					rb.pressed.connect(func() -> void: _rush(key, "animal", "coins"))
					rush_buttons[i] = rb
		elif i == list.size():
			pic.texture = Icons.best("coin")
			words = Money.t("%d銭") % MarketRules.next_animal_price(game, id)
		col.add_child(pic)
		var l: Label = _plain(words, 9, UiPanel.TEXT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		if rush_buttons.has(i):
			col.add_child(rush_buttons[i])
		if i == list.size():  # (the next free place: buy one more here)
			var buy := Button.new()
			buy.flat = true
			buy.set_anchors_preset(Control.PRESET_FULL_RECT)
			buy.tooltip_text = tr(String(ANIMAL_NAMES[id]))
			buy.disabled = game.coins < MarketRules.next_animal_price(game, id)
			buy.pressed.connect(func() -> void: _buy_animal(id))
			box.add_child(buy)
		places.add_child(box)
	w.row(places)
	w.note(tr("Each one eats %s and gives %s every %s.") % [tr(feed.display_name) if feed != null else "",
		tr(product.display_name) if product != null else "", _time(MarketRules.animal_seconds(game, id, -1))])


## D242: the fish the pond raises (each fish fed from now on): ayu always, the lake's and the sea's once open.
func _pond_choice() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	row.add_child(_plain(tr("Raise:"), 11, UiPanel.TEXT))
	for fish: String in MarketRules.POND_FISH:
		var item: ItemData = game.items.get(StringName(fish)) as ItemData
		var water := String(MarketRules.POND_FISH[fish][0])
		var can: bool = MarketRules.pond_can_raise(game, fish)
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = game.pond_fish == fish
		b.icon = Icons.best(fish)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(44, 40)
		b.disabled = not can
		b.modulate = Color(1, 1, 1, 0.4) if not can else (Color.WHITE if game.pond_fish == fish else Color(0.72, 0.72, 0.72))
		var holder: Control = b
		if game.pond_fish == fish:  # (the fish being raised: a glowing frame round its button, the picture kept clear)
			var frame := PanelContainer.new()
			var glow := StyleBoxFlat.new()
			glow.bg_color = Color(0, 0, 0, 0)
			glow.border_color = UiPanel.GLOW
			glow.set_border_width_all(3)
			glow.set_corner_radius_all(12)
			glow.set_content_margin_all(2)
			frame.add_theme_stylebox_override(&"panel", glow)
			frame.add_child(b)
			holder = frame
		b.tooltip_text = (tr(item.display_name) if item != null else fish) + ("" if can else "  ·  " + tr("Open %s first (Waters)") % tr(String(WATER_NAMES.get(water, GamePlay.plain_words(water)))))
		b.pressed.connect(func() -> void:
			var r: BackendResult = await ask(&"set_pond_fish", {"fish": fish})
			if r.accepted:
				_sound(&"click"))
		row.add_child(holder)
	return row


## Polish-01 item 31 (the owner: "the pen window shows Buy more animals and Upgrade, exactly like Hibi Town's"):
## Hibi Town's Grow tab. A row to buy one more (its picture, how many of how many, "each one costs more", the price,
## Buy or Full), the room in words, then a row to expand (to how many, the price, Expand or the level it needs) or
## "fully expanded". Both buy through the shared confirmation (D280).
func _fill_pen_upgrade(w: CatalogWindow, id: String) -> void:
	var spec: Dictionary = MarketRules.ANIMALS[id]
	var list: Array = MarketRules.pen(game, id)
	var cap: int = MarketRules.pen_capacity(game, id)
	var price: int = MarketRules.next_animal_price(game, id)
	var full: bool = list.size() >= cap
	w.row(_pen_row(pen_animal_icon(id), tr(String(ANIMAL_NAMES[id])),
		tr("You have %d of %d · each one costs more") % [list.size(), cap], price, tr("Full") if full else tr("Buy"),
		not full and game.coins >= price, func() -> void: _buy_animal(id)))
	w.note(tr("%d of %d places used · %d free") % [list.size(), cap, maxi(cap - list.size(), 0)]
		+ ("\n" + tr("Full: expand the building for more room.") if full else ""))
	var step: int = int(game.pen_size.get(id, 0))
	var caps: Array = spec.caps
	if step >= (spec.expand as Array).size():
		w.row(_pen_row("star", tr("Max level"), tr("Fully expanded: it can't get any bigger."), -1, "", false, Callable()))
		return
	var e: Dictionary = MarketRules.next_pen_step(game, id)  # (D447: ×3, and materials)
	var open_now: bool = game.level >= int(e.level)
	w.row(_pen_row("star", tr("Expand to %d animals") % int(caps[step + 1]), tr("Room for more") if open_now else tr("Needs level %d") % int(e.level),
		int(e.coins), tr("Expand") if open_now else tr("Level %d") % int(e.level),
		open_now and game.coins >= int(e.coins) and Materials.has_all(game, e.items), func() -> void: _expand_pen(id)))
	w.row(_mats_row(e.items))


## One Grow row: picture, title and line, the price, a button.
func _pen_row(icon: String, title: String, line: String, price: int, button: String, enabled: bool, action: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon)
	pic.custom_minimum_size = Vector2(56, 56)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if Icons.is_line(icon):
		pic.material = Icons.glow_material(&"default")
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_plain(title, 13))
	col.add_child(_plain(line, 10, Color(UiPanel.TEXT, 0.7)))
	row.add_child(col)
	if price >= 0:
		row.add_child(_plain(Money.t("%d銭") % price, 13, Color("ffd27a")))
	if not button.is_empty():
		var b: Button = UiStyle.button(button, 11)
		UiStyle.kind(b, &"buy")
		b.custom_minimum_size = Vector2(76, 0)
		b.disabled = not enabled
		if action.is_valid():
			b.pressed.connect(action)
		row.add_child(b)
	return row


func _feed_animal(p: PlaceBase, id: String, index: int) -> void:
	var r: BackendResult = await ask(&"feed_animal", {"pen": id, "index": index})
	if held == "feed:" + id and game.count(StringName(MarketRules.ANIMALS[id].feed)) <= 0:
		empty_hands()
	if r.accepted:
		_sound(&"knock")
		var at: Vector3 = _animal_spot(p, id, index)
		p.float_pop(at + Vector3(0, 1.2, 0), "heart", "×%d" % int(r.data.count), Color("ffe0a0"))
	elif r.error == &"missing_ingredients":
		var feed: ItemData = game.items.get(StringName(MarketRules.ANIMALS[id].feed)) as ItemData
		hud.toast(tr("No %s to feed them: %s") % [tr(feed.display_name) if feed != null else "",
			tr("grow rice in the fields.") if String(MarketRules.ANIMALS[id].feed) == "rice" else (tr("grow soybeans in the fields.")
				if feed != null and feed.kind == ItemData.Kind.CROP else tr("make it at the feed mill."))])


func _collect_animal(p: PlaceBase, id: String, index: int) -> void:
	var r: BackendResult = await ask(&"collect_animal", {"pen": id, "index": index})
	if r.accepted:
		_sound(&"coin")
		hold_overlays(0.9)
		var at: Vector3 = _animal_spot(p, id, index)
		p.float_text(at + Vector3(0, 1.2, 0), "+%d" % int(r.data.count), Color("fff1d6"))
		var cam: Camera3D = p.get_viewport().get_camera_3d() if p.is_inside_tree() else null  # (D636: collected from a notice, the farm not shown)
		if cam != null:
			var got: Dictionary = r.data.get("items", {String(r.data.item): int(r.data.count)})
			for item_id: Variant in got:  # (the pond's fish can differ: each kind flies, D242)
				hud.fly(String(item_id), cam.unproject_position(at), "storehouse", int(got[item_id]))


func _buy_animal(id: String) -> void:
	var r: BackendResult = await ask(&"buy_animal", {"pen": id})
	if r.accepted:
		_sound(&"chime")
		hud.toast(tr("%s joined the farm!") % tr(String(ANIMAL_NAMES[id])))
		var farm := places.places.get(&"farm") as FarmBase
		if farm != null and farm.life != null:
			farm.life.refresh_animals()


func _expand_pen(id: String) -> void:
	var r: BackendResult = await ask(&"expand_pen", {"pen": id})
	if r.accepted:
		_sound(&"fanfare")
		hud.toast(tr("Room for %d now") % int(r.data.capacity))
		var farm := places.places.get(&"farm") as PlaceBase
		if farm != null and r.data.has("model_level"):  # (D568: its new look, springing up)
			farm.set_building_level(StringName(id), int(r.data.model_level))


## Where an animal stands (or its pen, for all of them).
func _animal_spot(p: PlaceBase, id: String, index: int) -> Vector3:
	var farm := p as FarmBase
	if farm != null and farm.life != null:
		var c: Node3D = farm.life.animal(id, index)
		if c != null:
			return c.position
	var node: Node3D = p.building_nodes.get(StringName(id)) as Node3D
	return node.position if node != null else Vector3.ZERO


## The farm's cat or dog petted: hearts float up; the day's first pat brings a gift.
func _pet(farm: FarmBase, id: String) -> void:
	var c: MarketCharacter = farm.life.pet_node(id)
	var wild_node: Node3D = farm.life.wild.get(id) as Node3D
	var at: Vector3 = c.position if c != null else (wild_node.position if wild_node != null else Vector3.ZERO)
	var r: BackendResult = await ask(&"pet", {"pet": id})
	if not r.accepted:
		if r.error == &"too_soon":
			hud.toast(tr("Resting · %s") % _time(int(r.data.left)))
		return
	_sound(&"chime")
	if c != null:
		c.play_action(&"wave")
	farm.float_text(at + Vector3(0, 0.9, 0), "♥ %d" % int(r.data.hearts), Color("ff9db0"))
	if wild_node != null:  # (D513: a happy hop and a heart over it)
		_happy(farm, wild_node)
	if r.data.has("gift"):
		var g: Dictionary = r.data.gift
		var what: String = Money.t("%d銭") % int(g.count) if String(g.kind) == "coins" else "%s ×%d" % [_name_of(String(g.item)), int(g.count)]
		var who: String = _pet_name(id) if wild_node != null else (tr("The cat") if id == "a04_cat" else tr("The dog"))
		hud.toast(tr("%s brought you a gift: %s") % [who, what])
		var cam: Camera3D = farm.get_viewport().get_camera_3d() if farm.is_inside_tree() else null  # (D636)
		if cam != null:
			hud.fly(String(g.item) if String(g.kind) != "seeds" else "seed_bag", cam.unproject_position(at), "coin" if String(g.kind) == "coins" else "storehouse", 2)


# --- D513 (the owner: "a pet card: feed them, pet them; they bring materials randomly; hovering a pet and moving the
# mouse in a circle pets it, and it shows a happy emote") ---------------------------------------------------------------

func _pet_find(id: String) -> ForestFindData:
	return _find_by_id(String((game.pets.get(id, {}) as Dictionary).get("kind", "")))


func _pet_name(id: String) -> String:
	var own: String = String((game.pets.get(id, {}) as Dictionary).get("name", ""))  # (D518: the name the player gave it)
	if not own.is_empty():
		return own
	if MarketRules.PETS.has(id):  # (D1051: the farm's own cat and dog)
		return tr("The cat") if id == "a04_cat" else tr("The dog")
	var f: ForestFindData = _pet_find(id)
	return tr(f.display_name) if f != null else id


## The crop the player has most of (what a pet is fed), "" for none.
func _pet_food() -> String:
	var best: String = ""
	for item: ItemData in game.items.values():
		if item.kind == ItemData.Kind.CROP and game.count(item.id) > (game.count(StringName(best)) if not best.is_empty() else 0):
			best = String(item.id)
	return best


var _pet_card: PetCard


## D518: the pet's small card (its name to change, hearts, fed or hungry, Feed and Pet); made again after each action.
func open_pet(farm: FarmBase, id: String) -> void:
	var house_pet: bool = MarketRules.PETS.has(id)  # (D1051, the owner: "the shiba and the cat need a pet card too")
	var find: ForestFindData = _pet_find(id) if not house_pet else null
	if find == null and not house_pet:
		return
	if is_instance_valid(_pet_card):
		_pet_card.queue_free()
	var p: Dictionary = game.pets.get(id, {})
	var card := PetCard.new()
	card.icon_id = ("animal_" + id) if house_pet else animal_icon(find)
	card.name_text = _pet_name(id)
	card.kind_text = (tr("Cat") if id == "a04_cat" else tr("Shiba")) if house_pet else tr(find.display_name)
	card.hearts = int(p.get("hearts", 0))
	var fed_left: int = int(p.get("fed", 0)) + MarketRules.PET_FED_FOR - game.now()
	var feed_left: int = MarketRules.pet_feed_left(game, id)  # (D1051: once every half hour)
	card.fed = feed_left > 0
	if house_pet:
		card.fed_text = tr("Full · hungry again in %s") % _time_words(feed_left) if feed_left > 0 else tr("Hungry: it would like something to eat")
	else:
		card.fed_text = tr("Fed: brings gifts for %s") % _time_words(fed_left) if fed_left > 0 else tr("Hungry: feed it to get gifts")
	var food: String = _pet_food()
	card.feed_text = (tr("Feed") + ("  ·  " + Icons.name_of(food) if not food.is_empty() else "")) if feed_left <= 0 \
		else tr("Full · %s") % _time(feed_left)
	card.can_feed = not food.is_empty() and feed_left <= 0
	var pet_left: int = int(p.get("petted", 0)) + MarketRules.PET_EVERY - game.now()
	card.can_pet = pet_left <= 0
	card.pet_text = tr("Pet") if pet_left <= 0 else tr("Resting · %s") % _time(pet_left)
	card.on_feed = func() -> void:
		var r: BackendResult = await ask(&"feed_pet", {"pet": id, "item": food})
		if r.accepted:
			_sound(&"pop")
			var node: Node3D = farm.life.wild.get(id) as Node3D
			if node != null:
				_happy(farm, node)
			var walker: MarketCharacter = farm.life.pet_node(id) if node == null else null
			if walker != null:  # (D1051: the cat or dog walks the farm: its happy wave and a heart, no hop on its walk)
				walker.play_action(&"wave")
				farm.float_text(walker.position + Vector3(0, 0.9, 0), "♥", Color("ff7a9a"))
			open_pet(farm, id)
		elif r.error == &"too_soon":
			hud.toast(tr("Full · %s") % _time(int(r.data.left)))
	card.on_pet = func() -> void:
		await _pet(farm, id)
		open_pet(farm, id)
	card.on_rename = func(n: String) -> void:
		var r: BackendResult = await ask(&"rename_pet", {"pet": id, "name": n})
		if r.accepted:
			hud.toast(tr("Its name is now %s.") % _pet_name(id))
	_pet_card = card
	add_child(card)


## A happy hop and a heart over a pet (after the rules said yes).
func _happy(farm: FarmBase, node: Node3D) -> void:
	if node == null or not is_instance_valid(node):
		return
	farm.float_text(node.position + Vector3(0, 1.6, 0), "♥", Color("ff7a9a"))
	if UiMotion.is_reduced():
		return
	# (D1051, the owner: "feeding again and again, the pet flies in the air": each hop rose from where the last one had
	# got to; now every hop starts from its resting height, kept once, and a hop under way is replaced, not stacked)
	if not node.has_meta(&"rest_y"):
		node.set_meta(&"rest_y", node.position.y)
	var y: float = float(node.get_meta(&"rest_y"))
	var old: Variant = node.get_meta(&"hop_tween", null) if node.has_meta(&"hop_tween") else null
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	node.position.y = y
	var t := node.create_tween()
	node.set_meta(&"hop_tween", t)
	t.tween_property(node, ^"position:y", y + 0.5, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(node, ^"position:y", y, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## D513: the mouse circling over a pet (a cat, the dog, a kept animal) pets it: the angle it turns round the pet on the
## screen adds up; one and a half turns is a pat.
var _circle_node: Node3D
var _circle_last: float = 0.0
var _circle_sum: float = 0.0
var _circle_has: bool = false


func _circle_pet(p: PlaceBase) -> void:
	var farm := p as FarmBase
	if farm == null or farm.life == null or _hover_node == null:
		_circle_node = null
		return
	var id: String = ""
	var nodes: Dictionary = _pet_nodes(farm)
	for k: Variant in nodes:
		if nodes[k] == _hover_node:
			id = String(k)
	if id.is_empty():
		_circle_node = null
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var centre: Vector2 = cam.unproject_position(_hover_node.global_position + Vector3(0, 0.4, 0))
	var a: float = (_mouse - centre).angle()
	if _circle_node != _hover_node or not _circle_has:
		_circle_node = _hover_node
		_circle_last = a
		_circle_sum = 0.0
		_circle_has = true
		return
	_circle_sum += absf(wrapf(a - _circle_last, -PI, PI))
	_circle_last = a
	if _circle_sum >= TAU * 1.5:
		_circle_sum = 0.0
		_pet(farm, id)


func _name_of(id: String) -> String:
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	if item != null:
		return tr(item.display_name)
	var f: FarmItemData = game.farm_item_types.get(StringName(id)) as FarmItemData
	return tr(f.display_name) if f != null else id


## An animal clicked: fed when hungry, its product collected when ready, else how long it has left.
func click_animal(p: PlaceBase, id: String, index: int) -> void:
	guide("animals")
	match MarketRules.animal_state(game, id, index):
		"hungry":  # (then the feed stays in hand: move over the others to feed them too)
			await _feed_animal(p, id, index)
			if game.count(StringName(MarketRules.ANIMALS[id].feed)) > 0:
				hold("feed:" + id)
				_passed_animal = "%s:%d" % [id, index]
		"ready":  # (then the basket stays in hand)
			await _collect_animal(p, id, index)
			hold("basket")
			_passed_animal = "%s:%d" % [id, index]
		_:  # (eating: how long, and Rush: polish-01 item 18)
			var key: String = "%s:%d" % [id, index]
			hud.bubble.open(_animal_spot(p, id, index) + Vector3(0, 1.4, 0), p.camera, func(b: ActionBubble) -> void:
				var left: int = MarketRules.rush_left(game, "animal", key)
				if left <= 0:
					b.close()
					return
				b.progress(MarketRules.animal_progress(game, id, index), _time(left))
				_rush_actions(b, "animal", key))


func _build_farm(p: PlaceBase, slot: BuildingSlot) -> void:
	var r: BackendResult = await ask(&"build_farm", {"id": String(slot.id)})
	if r.accepted:
		hud.bubble.close()
		(p as PlaceBase).build_on_site(slot.id)
		_sound(&"chime")
		hud.toast(tr("%s is built!") % tr(slot.display_name))
		var farm := p as FarmBase
		if farm != null and farm.life != null:
			farm.life.refresh_animals()


## Land not yet bought looks overgrown (a thicket over the plot); bought land is clear.
func _refresh_land(p: PlaceBase) -> void:
	_restore_extra_plots(p)
	var n: int = 0
	var paddies: int = 0
	for i: int in p.layout.pieces.size():
		var kind: PlacePiece.Kind = p.layout.pieces[i].kind
		if (kind != PlacePiece.Kind.FIELD and kind != PlacePiece.Kind.PADDY) or i >= p.piece_nodes.size() or p.piece_nodes[i] == null:
			continue
		var node: Node3D = p.piece_nodes[i]
		var open: bool
		if kind == PlacePiece.Kind.PADDY:  # (D228: locked paddies are overgrown too)
			open = MarketRules.paddy_open(game, paddies)
			paddies += 1
		else:
			open = MarketRules.plot_open(game, n)
			# polish-01 item 19: the field has 25 plots of its own; the layout's others (old saves' blocks) show only
			# while one still grows a crop; plots placed anywhere (extra) always show
			node.visible = n < MarketRules.FIELD_PLOTS or p.layout.pieces[i].has_meta(&"extra") or game.fields.has(field_key(i))
			n += 1
		# the owner (11 Dec): "the plots not bought yet should look disabled, blurry": faded, no overgrowth on them
		var thicket := node.get_node_or_null("Overgrown") as Node3D
		if thicket != null:
			thicket.queue_free()
		_fade_locked(node, not open)
		# D228 (the owner: "show the buy-more-land sign for more plots, rice and normal"): a 売地 notice board on the
		# first plot and the first paddy still to buy, with its price; clicking the plot (or the board) buys it
		_sale_sign(node, false, kind == PlacePiece.Kind.PADDY)  # (D252: the boards stand outside the fences now)
	_land_boards(p)


## A plot or paddy not bought yet: barely visible, see-through, like a disabled button; bought: as it is.
func _fade_locked(node: Node3D, locked: bool) -> void:
	if node.has_meta(&"locked") and bool(node.get_meta(&"locked")) == locked:
		return
	node.set_meta(&"locked", locked)
	for c: Node in node.find_children("*", "GeometryInstance3D", true, false):
		var g := c as GeometryInstance3D
		g.transparency = 0.84 if locked else 0.0  # (11 Dec: "barely visible and transparent", no grey layer)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if locked else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _paddies_open() -> int:
	var n: int = MarketRules.PADDIES_OPEN
	for blk: int in mini(game.paddy_land, MarketRules.PADDY_BLOCKS.size()):
		n += int(MarketRules.PADDY_BLOCKS[blk][2])
	return n


## The 売地 board beside a plot or paddy (D228): shown on the next one to buy, with its price or the level it opens at.
func _sale_sign(node: Node3D, shown: bool, paddy: bool) -> void:
	var sign := node.get_node_or_null("SaleSign") as Node3D
	if not shown:
		if sign != null:
			sign.queue_free()
		return
	var spec: Array = (MarketRules.PADDY_BLOCKS[game.paddy_land] if game.paddy_land < MarketRules.PADDY_BLOCKS.size() else []) if paddy \
		else (MarketRules.LAND_BLOCKS[game.farm_land] if game.farm_land < MarketRules.LAND_BLOCKS.size() else [])
	if spec.is_empty():
		if sign != null:
			sign.queue_free()
		return
	if sign == null:
		var scene := load(LandSigns.MODEL) as PackedScene
		if scene == null:
			return
		sign = scene.instantiate()
		sign.name = "SaleSign"
		sign.scale = Vector3.ONE * 0.8
		sign.position = Vector3(-1.3 if paddy else -0.9, 0, 0.6)
		node.add_child(sign)
		ToonMaterials.apply(sign)
	for old: Node in sign.find_children("Words*", "Label3D", false, false):
		old.free()
	var open_now: bool = game.level >= int(spec[1])
	var font: Font = PlaceBase._sign_font()
	for line: Array in [["売地", 1.38, 64], [(Money.t("%d銭") % int(spec[0])) if open_now else (tr("Level %d") % int(spec[1])), 1.12, 40]]:
		var l := Label3D.new()
		l.name = "Words%d" % int(line[2])
		l.text = String(line[0])
		l.font = font
		l.font_size = int(line[2])
		l.pixel_size = 0.0042
		l.modulate = Color(0.16, 0.1, 0.08)
		l.position = Vector3(0, float(line[1]), 0.06)
		sign.add_child(l)
	# (D247: no floating tag over the board; its tooltip and card say what it is)
	sign.set_meta(&"tooltip", tr("Rice paddies for sale") if paddy else tr("Land for sale"))


func _plant(p: PlaceBase, index: int, crop: ItemData, paddy: bool) -> void:
	var payload: Dictionary = {"field": field_key(index), "crop": String(crop.id), "paddy": paddy}
	if paddy:
		payload["paddy_ordinal"] = paddy_ordinal(p, index)  # (D228: bought paddies only)
	else:
		payload["ordinal"] = field_ordinal(p, index)
	var r: BackendResult = await ask(&"plant", payload)
	if r.accepted:
		_sound(&"knock")


func _till(p: PlaceBase, index: int) -> void:
	var r: BackendResult = await ask(&"till", {"field": field_key(index), "ordinal": field_ordinal(p, index)})
	if r.accepted:
		_sound(&"knock")
		p.float_pop(p.piece_nodes[index].position + Vector3(0, 0.8, 0), "hoe")


func _harvest(p: PlaceBase, index: int) -> void:
	var r: BackendResult = await ask(&"harvest", {"field": field_key(index)})
	_show_drop(r)  # (D223: a material or tool found)
	if r.accepted:
		var item: ItemData = game.items.get(StringName(r.data.item)) as ItemData
		p.float_pop(p.piece_nodes[index].position + Vector3(0, 1.0, 0), String(item.id), "+%d" % int(r.data.count))
		_sound(&"harvest")  # (D621: lighter, softer)
		_fly_from(p, p.piece_nodes[index].position + Vector3(0, 0.6, 0), String(item.id), "storehouse", int(r.data.count))


## A factory's window, like Hibi Town's factories (D123): Make (the queue as places with their timers and Collect all;
## each recipe a row with what it needs, have / need, its time and Make) and Upgrade (the next step: one more place in
## the queue and faster recipes, its price and level; every step). The window stays open while you work.
func open_workshop(p: PlaceBase, slot: BuildingSlot) -> void:
	guide("workshop")
	var ws := String(slot.id)
	var w := CatalogWindow.new()
	w.title = tr(slot.display_name)
	w.tab_width = 138.0  # (D416: "Ingredients" whole)
	w.tabs.append(["star", tr("Make"), func(win: CatalogWindow) -> void: _fill_factory_make(win, p, slot), func() -> bool:
		for job: Variant in MarketRules._jobs(game, ws):  # (polish-03 #31: a job done, to collect)
			if game.now() >= int(job.start) + int(job.seconds):
				return true
		return false])
	w.tabs.append(["shop", tr("Upgrade"), func(win: CatalogWindow) -> void: _fill_factory_upgrade(win, p, slot)])
	open_window(w)


func _fill_factory_make(w: CatalogWindow, p: PlaceBase, slot: BuildingSlot) -> void:
	var ws := String(slot.id)
	var step: int = MarketRules.factory_step(game, ws)
	var size: int = MarketRules.queue_size(step)
	var jobs: Array = []
	if game.crafting.has(ws):
		jobs.append(game.crafting[ws])
	jobs.append_array(MarketRules.queued(game, ws))
	for pending: Variant in _pending_jobs.get(ws, []):  # (polish-04 #3: sent, not answered yet: on its place at once)
		if jobs.size() < size:
			jobs.append({"recipe": String(pending), "start": game.now(), "seconds": 0, "pending": true})
	var ready: int = 0
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 16)
	head.add_child(Icons.amount("clock", tr("Making %d/%d") % [jobs.size(), size], 26.0, UiPanel.TEXT))  # (polish-02 #8: places in use)
	var faster: int = int(MarketRules.FACTORY_STEPS[step - 1][1])
	if faster > 0:
		head.add_child(_plain(tr("%d%% faster") % faster, 10, Color(UiPanel.TEXT, 0.7)))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	for job: Variant in jobs:
		if game.now() >= int(job.start) + int(job.seconds) and not bool((job as Dictionary).get("pending", false)):
			ready += 1
	var collect: Button = UiStyle.button(tr("Collect all") + (" (%d)" % ready if ready > 0 else ""), 12)
	UiStyle.kind(collect, &"primary")
	collect.disabled = ready <= 0
	collect.tooltip_text = tr("Nothing is finished yet") if ready <= 0 else ""
	collect.pressed.connect(func() -> void: _collect(p, slot))
	var all_price: Vector2i = MarketRules.factory_rush_price(game, ws)
	if all_price != Vector2i.ZERO:  # (D863: every job still being made, done now)
		var rush_all: Button = UiStyle.button(Money.t(tr("Rush all · %d銭")) % all_price.x, 12)
		rush_all.tooltip_text = tr("Everything still being made is done at once.")
		rush_all.disabled = game.coins < all_price.x
		rush_all.pressed.connect(func() -> void:
			var r: BackendResult = await ask(&"rush_factory", {"workshop": ws, "pay": "coins"})
			if r.accepted:
				_sound(&"chime")
				hud.toast(tr("Done now!"))
				_refresh_window())
		head.add_child(rush_all)
	head.add_child(collect)
	w.row(head)
	var places := GridContainer.new()  # (the queue: a place for each job, its timer or Ready; the free places empty)
	places.columns = 5  # (no long rows: D87)
	places.add_theme_constant_override(&"h_separation", 8)
	places.add_theme_constant_override(&"v_separation", 8)
	for i: int in maxi(size, jobs.size()):  # (D757: a priority order: one more place, framed in gold)
		var box := PanelContainer.new()  # (polish-02 #8: each place runs its own job: no order to change)
		box.custom_minimum_size = Vector2(104, 100)
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(10)
		style.bg_color = Color(UiPanel.NIGHT, 0.5)
		style.border_color = Color(UiPanel.GLOW, 0.5 if i < jobs.size() else 0.15)
		if i < jobs.size() and bool((jobs[i] as Dictionary).get("priority", false)):
			style.border_color = Color("ffd27a")
			box.tooltip_text = tr("Priority order")
		style.set_border_width_all(2)
		box.add_theme_stylebox_override(&"panel", style)
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(col)
		if i < jobs.size():
			var job: Dictionary = jobs[i]
			var recipe: RecipeData = game.recipes.get(StringName(String(job.recipe))) as RecipeData
			var pic := TextureRect.new()
			pic.texture = Icons.best(output_icon(recipe)) if recipe != null else null
			pic.custom_minimum_size = Vector2(36, 36)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			col.add_child(pic)
			var left: int = int(job.start) + int(job.seconds) - game.now()
			var started: bool = game.now() >= int(job.start)
			if bool(job.get("pending", false)):
				box.modulate.a = 0.6
				left = 1
				started = false
			var t: Label = _plain("…" if bool(job.get("pending", false)) else (tr("Ready") if left <= 0 else _time(left)), 9,
				UiStyle.GOOD if left <= 0 else UiPanel.TEXT)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(t)
			if started and left > 0:  # (polish-04 #19: every making place can be rushed)
				var job_key: String = "%s#%d" % [ws, i]
				var price: Vector2i = MarketRules.rush_price(game, "job", job_key)
				var rush: Button = UiStyle.rush_button(price.x)
				rush.disabled = game.coins < price.x
				rush.pressed.connect(func() -> void: _rush(job_key, "job", "coins"))
				col.add_child(rush)
		places.add_child(box)
	w.row(places)
	var full: bool = jobs.size() >= size
	for recipe: RecipeData in _recipes_for(ws):
		w.row(_recipe_row(p, slot, recipe, step, full))
	w.note(tr("Each job starts at once and runs beside the others, even while you are away. Upgrade for more places and faster work."))


## One recipe on a factory's Make tab: its picture and name, what it needs (have / need, red when short), its time,
## and Make (disabled with its reason).
## Polish-03 #21: what a recipe makes, in words and as a picture: a good, a tool or a decoration (the craft table's).
func output_name(recipe: RecipeData) -> String:
	var id := String(recipe.output)
	if id.begins_with("decor:"):
		var e: Dictionary = _entry_for_key(id.trim_prefix("decor:"))
		return tr(String(e.get("name", "Decoration")))
	var tool: FarmItemData = game.farm_item_types.get(recipe.output) as FarmItemData
	if tool != null:
		return tr(tool.display_name)
	var item: ItemData = game.items.get(recipe.output) as ItemData
	return tr(item.display_name) if item != null else id


func output_icon(recipe: RecipeData) -> String:
	var id := String(recipe.output)
	if id.begins_with("decor:"):
		return "catalog_" + String(_entry_for_key(id.trim_prefix("decor:")).get("id", ""))
	var tool: FarmItemData = game.farm_item_types.get(recipe.output) as FarmItemData
	return tool.icon if tool != null else id


func _recipe_row(p: PlaceBase, slot: BuildingSlot, recipe: RecipeData, step: int, full: bool) -> Control:
	var out: ItemData = game.items.get(recipe.output) as ItemData
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	var pic := TextureRect.new()
	pic.texture = Icons.best(output_icon(recipe))
	pic.custom_minimum_size = Vector2(48, 48)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_good_link(pic, String(recipe.output)))  # (D569, the owner: "clicking an item in the farm's windows shows its details, like the market")
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(170, 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_plain(output_name(recipe) + ("  ×%d" % recipe.output_count if recipe.output_count > 1 else ""), 12))
	col.add_child(_plain(_time(MarketRules.craft_seconds_for(game, recipe, step)) + ("  ·  " + tr("sells for") + " " + Money.t("%d銭") % MarketRules.sell_price(game, out)
		if out != null else "  ·  " + tr("for you to use")), 9, Color(UiPanel.TEXT, 0.65)))  # (polish-01 item 5: time, ingredients beside, sell price)
	var sold_at: String = sold_at_names(out) if out != null else ""
	if not sold_at.is_empty():  # (D635, the owner: "if it can be put in a stall or store, say: can sell at X")
		var at_line: Label = _plain(tr("Sold at") + ": " + sold_at, 9, Color("ffd27a"))
		at_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		at_line.custom_minimum_size = Vector2(170, 0)
		col.add_child(at_line)
	row.add_child(col)
	var needs := HBoxContainer.new()
	needs.add_theme_constant_override(&"separation", 10)
	needs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var have: bool = true
	var short: String = ""
	for item: Variant in recipe.inputs:
		var n: int = game.count(StringName(item))
		var want: int = int(recipe.inputs[item])
		have = have and n >= want
		if n < want and short.is_empty():
			var it: ItemData = game.items.get(StringName(item)) as ItemData
			short = tr("Need %d more %s") % [want - n, tr(it.display_name) if it != null else String(item)]
		var have_text: String = "%d/%d" % [n, want]
		needs.add_child(_good_link(Icons.amount(String(item), have_text, 30.0, UiStyle.GOOD if n >= want else UiStyle.ERROR), String(item)))  # (D569)
	row.add_child(needs)
	var locked: bool = recipe.unlock_level > game.level
	var make: Button = UiStyle.button(tr("Make"), 12)
	UiStyle.kind(make, &"primary")
	make.custom_minimum_size = Vector2(92, 0)
	make.disabled = locked or full or not have
	make.tooltip_text = (tr("Unlocks at level %d") % recipe.unlock_level) if locked else (tr("The queue is full") if full else short)
	if locked:
		make.text = tr("Lv%d") % recipe.unlock_level
	make.pressed.connect(func() -> void:
		if await _craft(p, slot, recipe):
			_sound(&"pop"))  # (only once accepted: rule 7)
	row.add_child(make)
	return row


func _fill_factory_upgrade(w: CatalogWindow, p: PlaceBase, slot: BuildingSlot) -> void:
	var ws := String(slot.id)
	var step: int = MarketRules.factory_step(game, ws)
	var now_row := HBoxContainer.new()
	now_row.add_theme_constant_override(&"separation", 16)
	now_row.add_child(Icons.amount("star", tr("Step %d/%d") % [step, MarketRules.FACTORY_STEPS.size()], 26.0, UiPanel.TEXT))
	now_row.add_child(Icons.amount("clock", tr("Places %d") % MarketRules.queue_size(step), 26.0, UiPanel.TEXT))
	if int(MarketRules.FACTORY_STEPS[step - 1][1]) > 0:
		now_row.add_child(_plain(tr("%d%% faster") % int(MarketRules.FACTORY_STEPS[step - 1][1]), 11))
	w.row(now_row)
	var next: Dictionary = MarketRules.next_factory_step(game, ws)
	if next.is_empty():
		w.note(tr("Fully upgraded: the longest queue and the fastest work."))
	else:
		var up_row := HBoxContainer.new()
		up_row.add_theme_constant_override(&"separation", 14)
		up_row.add_child(_plain(tr("Next: %d places in the queue, %d%% faster") % [int(next.queue), int(next.faster)], 12))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		up_row.add_child(spacer)
		var price_text: String = Money.t("%d銭") % int(next.coins)
		var up: Button = UiStyle.button(tr("Upgrade") + "  " + price_text, 12)
		UiStyle.kind(up, &"buy")
		var too_low: bool = game.level < int(next.level)
		var has_mats: bool = Materials.has_all(game, next.items)
		up.disabled = too_low or game.coins < int(next.coins) or not has_mats
		up.tooltip_text = (tr("Unlocks at level %d") % int(next.level)) if too_low else (tr("Not enough money yet.") if game.coins < int(next.coins)
			else (tr("Not enough materials yet.") if not has_mats else ""))
		up.pressed.connect(func() -> void: _upgrade_factory(p, slot))
		up_row.add_child(up)
		w.row(up_row)
		w.row(_mats_row(next.items))  # (D447: the materials it takes, with what the storehouse has)
	for i: int in range(1, MarketRules.FACTORY_STEPS.size()):  # (the ladder: every step, done ones ticked)
		var st: Array = MarketRules.FACTORY_STEPS[i]
		var done: bool = step > i
		var line: String = tr("Step %d: %d places, %d%% faster · level %d") % [i + 1, int(st[0]), int(st[1]), int(st[3])]
		w.row(_plain(("✓  " if done else "·  ") + line, 10, UiStyle.GOOD if done else Color(UiPanel.TEXT, 0.7)))


func _upgrade_factory(p: PlaceBase, slot: BuildingSlot) -> void:
	var r: BackendResult = await ask(&"upgrade_factory", {"workshop": String(slot.id)})
	if not r.accepted:
		return
	_sound(&"chime")
	hud.toast(tr("Upgraded! %d places in the queue.") % MarketRules.queue_size(int(r.data.step)))
	p.focus_upgrade(p.building_nodes.get(slot.id) as Node3D)  # (D1082: the camera to it, also when its look stays)
	if bool(r.data.new_look):  # (a new look at steps 3 and 6: the building springs up in its light)
		close_window()
		hud.close_popups()
		p.set_building_level(slot.id, int(r.data.model_level))
		hold_overlays(UpgradeEffect.SECONDS)


## Under a workshop's recipes: what the first recipe that can't be made yet still needs, as icons.
func _recipe_needs(b: ActionBubble, ws: String) -> void:
	for recipe: RecipeData in _recipes_for(ws):
		if recipe.unlock_level > game.level:
			continue
		var pairs: Array = [[String(recipe.output), "←"]]
		var short: bool = false
		for item: Variant in recipe.inputs:
			var n: int = game.count(StringName(item))
			short = short or n < int(recipe.inputs[item])
			pairs.append([String(item), "%d/%d" % [n, int(recipe.inputs[item])], UiStyle.GOOD if n >= int(recipe.inputs[item]) else UiStyle.ERROR])
		b.amounts(pairs)
		return


## Polish-04 #3 (the owner: "after clicking Make, the item must appear on the slot at once"): the job shows on its
## place at once as pending (dimmed, "…"), the window drawn again the same frame; the request goes; accepted, the place
## shows its timer, then the sound (rule 7); refused, the pending job comes off again with the reason.
var _pending_jobs: Dictionary = {}  # workshop id -> Array of recipe ids sent, not answered yet


func _craft(_p: PlaceBase, slot: BuildingSlot, recipe: RecipeData) -> bool:
	var ws := String(slot.id)
	var list: Array = _pending_jobs.get(ws, [])
	list.append(String(recipe.id))
	_pending_jobs[ws] = list
	_refresh_window()
	var r: BackendResult = await ask(&"craft", {"workshop": ws, "recipe": String(recipe.id)})
	list.erase(String(recipe.id))
	if list.is_empty():
		_pending_jobs.erase(ws)
	_refresh_window()  # (refused: ask() has toasted the reason; the pending job is off its place again)
	return r.accepted


func _collect(p: PlaceBase, slot: BuildingSlot) -> void:
	var r: BackendResult = await ask(&"collect", {"workshop": String(slot.id)})
	_show_drop(r)  # (D223: a material or tool found)
	if r.accepted:
		var made := RecipeData.new()  # (polish-03 #21: a good, a tool or a decoration: its picture)
		made.output = StringName(String(r.data.item))
		var icon: String = output_icon(made)
		p.float_pop((p.building_nodes[slot.id] as Node3D).position + Vector3(0, 3.0, 0), icon, "+%d" % int(r.data.count))
		_sound(&"make")  # (D621: a soft small bell)
		_fly_from(p, (p.building_nodes[slot.id] as Node3D).position + Vector3(0, 2.0, 0), icon, "storehouse", int(r.data.count))


# --- the market -----------------------------------------------------------------------------------------------------

## A stall, store or restaurant (game-flow v4 3.1–3.3, D102): its live view. D468 (the owner: "reorder: setup, staff,
## upgrade, queue, sales, front view"): Setup (its name, the shelf; a food stall's ingredients), Staff (its sellers),
## Upgrade (what the next level gives and everything it takes), Queue (who waits, how long, who left), Sales (this
## market day's, newest first), Front view (the camera at eye level in front of it). Opens on Setup.
const STALL_TABS: Array[String] = ["setup", "staff", "upgrade", "queue", "sales", "front"]


static func stall_tab(tab_name: String) -> int:
	return maxi(0, STALL_TABS.find(tab_name))


func open_store(p: PlaceBase, slot: BuildingSlot, at_tab: int = -1) -> void:
	if p is MarketBase:
		guide("stall")
	var w := CatalogWindow.new()
	w.title = "%s  ·  %s %d" % [String(_place_names().get(String(slot.id), tr(slot.display_name))), tr("Level"), slot.level]
	w.tab_width = 176.0  # (D416: "Ingredients" whole; D1030: room for the Staff tab's count and day / night icons)
	var town := game.lot_type(slot.id)
	var cooks: bool = town != null and not StallKitchen.recipes_for(game, town.id).is_empty()
	if cooks:  # (D416: a food stall's shelf holds the ingredients; its dishes are made as they are bought)
		w.tabs.append(["shop", tr("Ingredients"), func(win: CatalogWindow) -> void:
			_stall_name_row(win, slot)
			_fill_stall_ingredients(win, p, slot)])
	else:
		w.tabs.append(["shop", tr("Setup"), func(win: CatalogWindow) -> void:
			_stall_name_row(win, slot)
			_fill_stall_stock(win, p, slot)
			_seller_swap_row(win, slot)])
	var staff_store: String = String(slot.id)
	w.tabs.append(["person", tr("Staff"), func(win: CatalogWindow) -> void: _fill_stall_staff(win, p, slot), Callable(),
		func() -> Dictionary: return _sellers_tag(staff_store)])  # (D1004, D1028: its sellers at a glance)
	w.tabs.append(["star", tr("Upgrade"), func(win: CatalogWindow) -> void: _fill_stall_upgrade(win, p, slot)])
	w.tabs.append(["clock", tr("Queue"), func(win: CatalogWindow) -> void: _fill_stall_queue(win, p, slot)])
	w.tabs.append(["coin", tr("Sales"), func(win: CatalogWindow) -> void: _fill_stall_sales(win, slot)])
	w.tabs.append(["camera", tr("Front view"), func(win: CatalogWindow) -> void: _fill_stall_front(win, p, slot)])
	open_window(w)
	if at_tab > 0:
		w.show_tab(at_tab)


## D468 (the owner: "in Setup, an option to change the name of the stall, store…"): its name, the player's to set; ""
## gives back the town's own name. Shown wherever the place is named (its window, the lists, the reports).
func _stall_name_row(w: CatalogWindow, slot: BuildingSlot) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	row.add_child(_plain(tr("Name"), 10, Color(UiPanel.TEXT, 0.7)))
	var field := LineEdit.new()
	field.text = String(_place_names().get(String(slot.id), tr(slot.display_name)))
	field.placeholder_text = tr(slot.display_name)
	field.max_length = MarketRules.PLACE_NAME_MAX
	field.custom_minimum_size = Vector2(220, 30)
	field.add_theme_font_size_override(&"font_size", UiStyle.text_size(11))
	field.select_all_on_focus = true
	row.add_child(field)
	var rename := func() -> void:
		var r: BackendResult = await ask(&"rename_place", {"id": String(slot.id), "name": field.text})
		if r.accepted:
			_sound(&"pop")
			if is_instance_valid(_window):
				_window.title = "%s  ·  %s %d" % [String(_place_names().get(String(slot.id), tr(slot.display_name))), tr("Level"), slot.level]
			_refresh_window()
	field.text_submitted.connect(func(_t: String) -> void: rename.call())
	var save_b: Button = UiStyle.button(tr("Rename"), 10)
	save_b.pressed.connect(func() -> void: rename.call())
	row.add_child(save_b)
	w.row(row)


## D468 (the owner: "in Upgrade, the details of what is needed"): the level now and what the next gives (goods on the
## shelf, the most of each, quicker sales, a restaurant's seats), everything it takes (coins, kokorozuke, each material
## with what the storehouse has) and why it can't be done yet; then the ladder of every level.
func _fill_stall_upgrade(w: CatalogWindow, p: PlaceBase, slot: BuildingSlot) -> void:
	var store := String(slot.id)
	var top: int = maxi(1, slot.levels.size())
	var restaurant: bool = MarketVisitors.is_restaurant(slot)
	var describe := func(level: int) -> String:
		var room: Vector2i = MarketRules.room(game, store, level)
		var faster: int = roundi((1.0 - maxf(0.4, 1.0 - 0.12 * float(level - 1))) * 100.0)
		var text: String = tr("%d goods on the shelf, up to %d of each") % [room.x, room.y]
		if faster > 0:
			text += " · " + tr("sells %d%% faster") % faster
		if restaurant:
			text += " · " + tr("%d seats") % (2 + level)
		return text
	var now_row := HBoxContainer.new()
	now_row.add_theme_constant_override(&"separation", 12)
	now_row.add_child(Icons.amount("star", tr("Level %d/%d") % [slot.level, top], 26.0, UiPanel.TEXT))
	now_row.add_child(_plain(describe.call(slot.level), 11))
	w.row(now_row)
	if slot.level >= top:
		w.note(tr("Fully upgraded."))
	else:
		var cost: Dictionary = GameState.upgrade_cost(slot.level)
		var mats: Dictionary = Materials.upgrade_items(slot.level)
		w.row(_plain(tr("Level %d: %s") % [slot.level + 1, describe.call(slot.level + 1)], 12, Color("ffd59a")))
		w.row(_plain(tr("It takes:"), 10, Color(UiPanel.TEXT, 0.7)))
		var price := HBoxContainer.new()
		price.add_theme_constant_override(&"separation", 16)
		price.add_child(Icons.amount("coin", tr("%d (you have %d)") % [int(cost.coins), game.coins], 24.0,
			UiPanel.TEXT if game.coins >= int(cost.coins) else UiStyle.ERROR))
		if int(cost.fox) > 0:
			price.add_child(Icons.amount("kokorozuke", tr("%d (you have %d)") % [int(cost.fox), game.fox], 24.0,
				UiPanel.TEXT if game.fox >= int(cost.fox) else UiStyle.ERROR))
		w.row(price)
		if not mats.is_empty():
			w.row(_mats_row(mats))  # (each material with what the storehouse has)
		var why: String = ""
		if game.coins < int(cost.coins):
			why = tr("Not enough money yet.")
		elif game.fox < int(cost.fox):
			why = tr("Not enough kokorozuke yet.")
		elif not Materials.has_all(game, mats):
			why = tr("Not enough materials yet.")
		var up_row := HBoxContainer.new()
		up_row.add_theme_constant_override(&"separation", 12)
		var up: Button = UiStyle.button(tr("Upgrade to level %d") % (slot.level + 1), 12)
		UiStyle.kind(up, &"buy")
		up.disabled = not why.is_empty()
		up.tooltip_text = why
		up.pressed.connect(func() -> void:
			close_window()
			_upgrade(p, slot))
		up_row.add_child(up)
		if not why.is_empty():
			up_row.add_child(_plain(why, 10, UiStyle.ERROR))
		w.row(up_row)
	for level: int in range(1, top + 1):  # (the ladder: every level, the ones reached ticked)
		var done: bool = level <= slot.level
		w.row(_plain(("✓  " if done else "·  ") + tr("Level %d: %s") % [level, describe.call(level)], 10,
			UiStyle.GOOD if done else Color(UiPanel.TEXT, 0.7)))


## A small picture for a row: a customer's or a staff member's portrait (in a frame of `frame` colour), or an item.
func _row_picture(tex: Texture2D, size: float, frame: Color = Color(0, 0, 0, 0)) -> Control:
	var box := PanelContainer.new()
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # (D505: round, never stretched by a tall row; at its top)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(frame, 0.35) if frame.a > 0.0 else Color(0, 0, 0, 0)
	style.border_color = frame
	style.set_border_width_all(2 if frame.a > 0.0 else 0)
	style.set_corner_radius_all(int(size / 2.0))
	box.add_theme_stylebox_override(&"panel", style)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.custom_minimum_size = Vector2(size, size)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(pic)
	return box


func _plain(text: String, size: int, colour: Color = UiPanel.TEXT) -> Label:
	var l: Label = UiStyle.label(text, size, colour)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


## The Sales tab: this market day's totals here and the best seller, then each sale (newest first): the session's
## hour, the customer's portrait in their tier's colour, what they bought and what they paid.
func _fill_stall_sales(w: CatalogWindow, slot: BuildingSlot) -> void:
	var sales: Array = MarketRules.sales_at(game, String(slot.id))
	var coins: int = 0
	var fox: int = 0
	var counts: Dictionary = {}
	for e: Variant in sales:  # (D589: sales are coins, day or night; tips apart)
		coins += int(e.paid)
		fox += int((e as Dictionary).get("tip", 0))
		for id: Variant in (e as Dictionary).get("items", [e.item]):
			counts[String(id)] = int(counts.get(String(id), 0)) + 1
	var best: String = ""
	for id: Variant in counts:
		if best.is_empty() or int(counts[id]) > int(counts[best]):
			best = String(id)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 18)
	var goods: int = 0
	for n: Variant in counts.values():
		goods += int(n)
	head.add_child(Icons.amount("shop", tr("%d sold") % goods, 26.0, UiPanel.TEXT))
	head.add_child(Icons.amount("coin", Money.t("%d銭") % coins, 26.0, Color("ffd27a")))
	if fox > 0:
		head.add_child(Icons.amount("kokorozuke", Money.t("%d心付") % fox, 26.0, Color(0.7, 0.85, 1.0)))
	if not best.is_empty():
		var item: ItemData = game.items.get(StringName(best)) as ItemData
		# (D505, the owner's screenshot: as an item tile its words went in the corner badge meant for "×3": a picture
		# and plain words beside it)
		var bs := HBoxContainer.new()
		bs.add_theme_constant_override(&"separation", 6)
		var bp := TextureRect.new()
		bp.texture = Icons.best(best)
		bp.custom_minimum_size = Vector2(Icons.PICTURE_MIN, Icons.PICTURE_MIN)  # (D828: never under 32 px, D765)
		bp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bs.add_child(bp)
		var bl: Label = _plain(tr("Best seller: %s (%d)") % [tr(item.display_name) if item != null else best, int(counts[best])], 10)
		bl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bs.add_child(bl)
		head.add_child(bs)
	w.row(head)
	if sales.is_empty():
		w.note(tr("No sales here yet this market day.") if game.market_open_at > 0 else tr("The market is closed: open it and customers come to buy."))
		return
	for e: Variant in sales.slice(0, 24):
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		var hour: float = (float(e.t) / 60.0)
		var time_label: Label = _plain(GameClock.clock_text(hour * 60.0, GameLanguage.current()), 10, Color(UiPanel.TEXT, 0.7))
		time_label.custom_minimum_size = Vector2(74, 0)
		row.add_child(time_label)
		var pr: CustomerProfile = _profile(String(e.who))
		var tex: Texture2D = CustomerBook.portrait(StringName(String(e.who)))
		row.add_child(_row_picture(tex if tex != null else Icons.line_texture("person"), 40.0, pr.tier.colour if pr != null and pr.tier != null else Color(1, 1, 1, 0.4)))
		var who_label: Label = _plain(tr(pr.character.display_name) if pr != null else tr("A visitor"), 11)
		who_label.custom_minimum_size = Vector2(170, 0)
		row.add_child(who_label)
		var bought: Dictionary = {}  # (D224: everything one customer took, with how many of each)
		for id: Variant in (e as Dictionary).get("items", [e.item]):
			bought[String(id)] = int(bought.get(String(id), 0)) + 1
		for id: String in bought:
			var item: ItemData = game.items.get(StringName(id)) as ItemData
			row.add_child(_good_link(Icons.amount(id, (tr(item.display_name) if item != null else id) + (" ×%d" % int(bought[id]) if int(bought[id]) > 1 else ""), 30.0, UiPanel.TEXT), id))  # (D454)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
		var tip: int = int((e as Dictionary).get("tip", 0))  # (D589: the coins paid, and a tip beside them when one was left)
		row.add_child(_plain(Money.t("+%d銭") % int(e.paid) + (Money.t("  +%d心付") % tip if tip > 0 else ""), 12, Color("ffd27a")))
		w.row(row)


## The Queue tab: how many wait, the average wait, who walked away; then each one in line with how much patience is
## left; Serve the next (no sellers here).
func _fill_stall_queue(w: CatalogWindow, p: PlaceBase, slot: BuildingSlot) -> void:
	var store := String(slot.id)
	var market := p as MarketBase
	var line: Array = market.visitors.queues.get(store, []) if market != null and market.visitors != null else []
	var served: int = int((game.today.get("served_at", {}) as Dictionary).get(store, 0))
	var waited: int = int((game.today.get("wait_sum", {}) as Dictionary).get(store, 0))
	var left: int = int((game.today.get("walked_at", {}) as Dictionary).get(store, 0))
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 18)
	head.add_child(Icons.amount("person", tr("%d waiting") % line.size(), 26.0, Color("ffd27a") if line.size() > 0 else UiPanel.TEXT))
	head.add_child(Icons.amount("clock", tr("Average wait %d s") % (waited / served if served > 0 else 0), 26.0, UiPanel.TEXT))
	head.add_child(Icons.amount("heart", tr("%d walked away") % left, 26.0, UiStyle.ERROR if left > 0 else UiPanel.TEXT))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	# (D224: places serve themselves: no Serve button)
	w.row(head)
	if market != null and market.visitors != null:  # (polish-01 item 13: seats keep the line waiting longer)
		var seats: int = StallKitchen.seats(game, store)
		var seat_row := HBoxContainer.new()
		seat_row.add_theme_constant_override(&"separation", 12)
		seat_row.add_child(Icons.amount("catalog_bench_wood", tr("Seats: %d") % seats, 26.0, UiPanel.TEXT))
		seat_row.add_child(_plain(tr("each keeps the line waiting %d s longer") % int(MarketVisitors.SEAT_PATIENCE)
			+ (("; " + tr("food buyers sit down to eat")) if market.visitors.is_food_stall(slot) else ""), 10, Color(UiPanel.TEXT, 0.7)))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seat_row.add_child(gap)
		var price: int = StallKitchen.seat_price(game, store)
		if price >= 0:
			var buy: Button = UiStyle.button(tr("Buy a seat") + "  " + Money.t("%d銭") % price, 11)
			UiStyle.kind(buy, &"buy")
			buy.disabled = game.coins < price
			buy.pressed.connect(func() -> void:
				var r: BackendResult = await ask(&"buy_seat", {"store": store})
				if r.accepted:
					_sound(&"knock"))
			seat_row.add_child(buy)
		w.row(seat_row)
	if market != null and market.visitors != null:  # (D269: how fast it sells; upgrades and sellers speed it up)
		w.note(tr("Each sale takes %s s here (level %d). Upgrading the place or hiring a seller makes it quicker; a long line in a busy town means opening another place.")
			% [String.num(market.visitors.sale_time(store), 1), slot.level])
	if line.is_empty():
		w.note(tr("Nobody is waiting.") if game.market_open_at > 0 else tr("The market is closed: open it and customers come to buy."))
		return
	for i: int in line.size():
		var c := line[i] as MarketCharacter
		if c == null or not is_instance_valid(c) or not market.visitors.walking.has(c):
			continue
		var v: Dictionary = market.visitors.walking[c]
		var pr: CustomerProfile = v.profile
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		row.add_child(_plain("%d" % (i + 1), 12, Color("ffd27a")))
		var tex: Texture2D = CustomerBook.portrait(pr.id)
		row.add_child(_row_picture(tex if tex != null else Icons.line_texture("person"), 40.0, pr.tier.colour if pr.tier != null else Color(1, 1, 1, 0.4)))
		var name_label: Label = _plain(tr(pr.character.display_name), 11)
		name_label.custom_minimum_size = Vector2(190, 0)
		row.add_child(name_label)
		var patience: float = float(v.get("patience", 0.0))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(160, 10)
		bar.max_value = MarketVisitors.PATIENCE.y
		bar.value = patience
		bar.modulate = Color("9fd88a") if patience > 15.0 else Color("ff8a6a")
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		row.add_child(_plain(tr("at the counter") if bool(v.get("ready", false)) else tr("in line"), 9, Color(UiPanel.TEXT, 0.7)))
		w.row(row)


## The Staff tab: the sellers working here, their level, their pace and their mood; or how to get one.
## D524 (the owner: "the staff section in a store should not open the Staff window: just show the list of staff right
## there to select"): who works here (Take off), then every seller the player has (Work here; where they work now), then
## the sellers to hire straight into this place.
func _fill_stall_staff(w: CatalogWindow, p: PlaceBase, slot: BuildingSlot) -> void:
	# D530 (the owner: "only the hired staff working here, 1 by day and 1 by night, and under it the list of helpers;
	# another of a shift replaces the one there, an empty shift is added to"): the two places, then every seller
	var store := String(slot.id)
	var here: Array[String] = game.sellers_at(store, true)
	var market := p as MarketBase
	var waiting: int = market.visitors.line_length(store) if market != null and market.visitors != null else 0
	for night: bool in [false, true]:
		var who: String = ""
		for x: String in here:
			if (game.staff_type(x).shift == "night") == night:
				who = x
		if who.is_empty():
			var empty := HBoxContainer.new()
			empty.add_theme_constant_override(&"separation", 12)
			empty.add_child(_row_picture(Icons.line_texture("moon" if night else "day"), 44.0, Color(1, 1, 1, 0.3)))
			empty.add_child(_plain((tr("By night") if night else tr("By day")) + "  ·  " + tr("nobody: the place serves by itself"), 11, Color(UiPanel.TEXT, 0.6)))
			w.row(empty)
			continue
		var busy: bool = waiting > 3
		var row: HBoxContainer = _staff_pick_row(who, _plain((tr("By night") if night else tr("By day")) + "  ·  " + (tr("Busy: a long line") if busy else tr("Cheerful")), 10,
			Color("ffb36a") if busy else Color("9fd88a")))
		var off: Button = UiStyle.night_button(tr("Take off"), 9)
		var wk: String = who
		off.pressed.connect(func() -> void:
			await _assign(wk, "")
			_refresh_window())
		row.add_child(off)
		w.row(row)
	var restocked: int = int((game.today.get("restocked", {}) as Dictionary).get(store, 0))
	if not here.is_empty():
		w.note(tr("Restocking stopped: the storehouse has none of this place's goods left. Harvest or make more.") if _seller_dry.has(store)
			else tr("They restock from the storehouse by themselves: %d goods put out today.") % restocked)
	var others: Array[String] = []
	for who: Variant in game.staff:
		var d: StaffData = game.staff_type(String(who))
		# (the owner: "don't show the staff already working at another place": only the free ones)
		if d != null and d.role == StaffData.Role.SELLER and d.fixed_job.is_empty() and not here.has(String(who)) \
				and String(game.staff[who].get("job", "")).is_empty():
			others.append(String(who))
	if not others.is_empty():
		w.row(_plain(tr("Your sellers free to work"), 12, Color("ffd27a")))
		for who: String in others:
			var job: String = String(game.staff[who].get("job", ""))
			var night_one: bool = game.staff_type(who).shift == "night"
			var row: HBoxContainer = _staff_pick_row(who, _plain((tr("By night") if night_one else tr("By day")) + "  ·  " + tr("Now: %s") % (_job_name(job) if not job.is_empty() else tr("No job")), 9, Color(UiPanel.TEXT, 0.7)))
			var taken: bool = here.any(func(x: String) -> bool: return (game.staff_type(x).shift == "night") == night_one)
			var put: Button = UiStyle.button(tr("Replace") if taken else tr("Work here"), 10)
			var wk: String = who
			put.pressed.connect(func() -> void:
				await _assign(wk, "store:" + store)
				_refresh_window())
			row.add_child(put)
			w.row(row)
	# D588 (the owner: "this list should split in two, day and night"): the day's sellers, then the night's
	var hireable: Array[StaffData] = []
	for d: StaffData in game.staff_types.values():
		if d.role == StaffData.Role.SELLER and d.fixed_job.is_empty() and d.unlock_level <= game.level:
			hireable.append(d)
	hireable.sort_custom(func(a: StaffData, b: StaffData) -> bool:  # (the day first; cheapest first in each)
		return (1000000 if a.shift == "night" else 0) + a.hire_cost < (1000000 if b.shift == "night" else 0) + b.hire_cost)
	var shown_night: int = -1
	for d: StaffData in hireable:
		var night_d: int = 1 if d.shift == "night" else 0
		if night_d != shown_night:
			shown_night = night_d
			var head: HBoxContainer = Icons.amount("moon" if night_d == 1 else "day",
				tr("Hire for the night (7 pm to 5 am)") if night_d == 1 else tr("Hire for the day (5 am to 7 pm)"), 20.0, Color("ffd27a"))
			w.row(head)
		var dd: StaffData = d
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		var tex: Texture2D = CustomerBook.portrait(d.id)
		row.add_child(_row_picture(tex if tex != null else Icons.line_texture("person"), 44.0, Color(1, 1, 1, 0.4)))
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(_plain(tr(d.display_name) + "  ·  " + (tr("By night") if d.shift == "night" else tr("By day")), 12))
		if not d.special.is_empty():
			col.add_child(_plain("★ " + StaffSkills.words(d.special)[0], 9, Color("ffd27a")))
		row.add_child(_plain(Money.t("%d銭") % d.hire_cost + "  ·  " + tr("%d a day") % d.wage, 11))  # (D588: one coin mark, in the text)
		var info_b: Button = UiStyle.night_button(tr("Details"), 9)
		info_b.pressed.connect(func() -> void: open_staff_type_info(dd))
		row.add_child(info_b)
		var hire_b: Button = UiStyle.button(tr("Hire for here"), 10)
		hire_b.disabled = game.coins < d.hire_cost
		hire_b.pressed.connect(func() -> void: _hire(dd, "store:" + store))
		row.add_child(hire_b)
		w.row(row)


## D524: a staff member's row: their face, name and level, then `extra` (what they are doing).
func _staff_pick_row(who: String, extra: Control) -> HBoxContainer:
	var s: Dictionary = game.staff[who]
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var tex: Texture2D = CustomerBook.portrait(StringName(GameState.staff_base(String(who))))
	row.add_child(_row_picture(tex if tex != null else Icons.line_texture("person"), 44.0, Color("ffd27a")))
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(200, 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(_plain(game.staff_name(who) + "  " + tr("Lv%d") % int(s.get("level", 1)), 12))
	col.add_child(extra)
	var info_b: Button = UiStyle.night_button(tr("Details"), 9)
	info_b.pressed.connect(func() -> void: open_helper_info(who))
	row.add_child(info_b)
	return row


## The Front view tab: the camera goes down in front of the place, at eye level (game-flow 3.3).
func _fill_stall_front(w: CatalogWindow, p: PlaceBase, slot: BuildingSlot) -> void:
	w.note(tr("Watch the place from the front: the counter, the seller, the line, its lanterns. Stay as long as you like; Back returns to the market view."))
	var b: Button = UiStyle.button(tr("Watch from the front"), 12)
	b.icon = Icons.line_texture("camera")
	b.add_theme_constant_override(&"icon_max_width", 24)
	b.pressed.connect(func() -> void: open_front_view(p as MarketBase, slot))
	var row := HBoxContainer.new()
	row.add_child(b)
	w.row(row)


## The Setup tab: the place's setup card (game-flow 3.1, D111; made simple, D114). The shelf's places as rows (as many
## as its level allows): each good with − / + for how many are put out and its price as a chip (tap: dearer, cheaper,
## suggested). Its number moves it to the front (the first sells first). Under it, the storehouse's goods as small
## pictures: a tap puts one out (as many as fit). One line on top: how full, what it earns if all sells, how long it
## lasts, and Fill shelf (or Same as last market). Goods are reserved from the storehouse; what isn't sold goes back
## after the market. Works before and while the market runs; the card stays open.
func _fill_stall_stock(w: CatalogWindow, _p: PlaceBase, slot: BuildingSlot) -> void:
	var store := String(slot.id)
	var family: String = game.family_of(store)
	var wanted_here: Array[String] = []  # (D221: what this weather and season call for, among this place's goods)
	for id: String in Demand.wanted(game.now()):
		var it: ItemData = game.items.get(StringName(id)) as ItemData
		if it != null and String(it.store) == family:
			wanted_here.append(tr(it.display_name))
	if not wanted_here.is_empty():
		w.note(tr("%s sell for more today.") % ", ".join(wanted_here))
	var space: Vector2i = MarketRules.room(game, store, slot.level)
	var plan: Array = _plan_of(store)
	var shelf: Dictionary = game.stock.get(store, {})
	var income: int = 0
	var total: int = 0
	for g: Array in plan:
		var item: ItemData = game.items.get(StringName(String(g[0]))) as ItemData
		if item != null:
			income += MarketRules.price_of(game, item) * int(g[1])
			total += int(g[1])
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 18)
	head.add_child(Icons.amount("shop", tr("Shelf %d/%d") % [plan.size(), space.x], 26.0, UiStyle.ERROR if plan.is_empty() else UiPanel.TEXT))
	if total > 0:
		head.add_child(Icons.amount("coin", Money.t(tr("≈ %d銭 if all sells")) % income, 26.0, Color("ffd27a")))
		head.add_child(_plain(_lasts_text(store, total), 10, Color(UiPanel.TEXT, 0.7)))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var last: Array = MarketRules.last_setup(game, store)
	if plan.is_empty() and not last.is_empty():
		var same: Button = UiStyle.button(tr("Same as yesterday"), 12)
		same.tooltip_text = tr("Put out what this place had yesterday, as far as the storehouse allows.")
		same.pressed.connect(func() -> void: _set_plan(slot, last))
		head.add_child(same)
	var fill: Button = UiStyle.button(tr("Fill shelf"), 12)
	fill.tooltip_text = tr("Fill every place on the shelf with what is in the storehouse.")
	fill.disabled = not _can_fill(store, space, plan, shelf)
	fill.pressed.connect(func() -> void: _restock_all(slot))
	head.add_child(fill)
	w.row(head)
	for i: int in space.x:  # (the shelf's places: front first)
		if i < plan.size():
			var item: ItemData = game.items.get(StringName(String(plan[i][0]))) as ItemData
			if item != null:
				w.row(_setup_row(slot, item, i, plan, space, int(shelf.get(String(item.id), 0))))
		else:
			w.row(_empty_place(i))
	var room_left: bool = plan.size() < space.x
	var add := HFlowContainer.new()
	add.add_theme_constant_override(&"h_separation", 8)
	add.add_theme_constant_override(&"v_separation", 8)
	for item: ItemData in _sorted_items(-1):  # (the storehouse: a tap puts it out)
		if String(item.store) != game.family_of(store) or _plan_index(plan, String(item.id)) >= 0 or game.count(item.id) <= 0:
			continue
		var have_text: String = "%s  ×%d" % [tr(item.display_name), game.count(item.id)]  # (D754, the owner: "this should have a name")
		var b: Button = UiStyle.button(have_text, 11)
		b.icon = Icons.best(String(item.id))
		b.add_theme_constant_override(&"icon_max_width", 30)
		b.tooltip_text = tr("Put out %s") % tr(item.display_name) + "\n" + tr("Right-click: its details")
		var info_id := String(item.id)
		b.gui_input.connect(func(e: InputEvent) -> void:  # (D454: a right-click opens its details)
			var mb := e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
				open_info(info_id))
		# D886 (the owner: "clickable even when the places are full: it replaces the first one"): a full shelf's first
		# good comes off (as if lowered to 0) and this one goes on
		var id := String(item.id)
		var n: int = mini(space.y, game.count(item.id))
		if not room_left and not plan.is_empty():
			b.tooltip_text = tr("Put out %s") % tr(item.display_name) + "\n" + tr("The shelf is full: it goes first, and the last not on sale comes off") \
				+ "\n" + tr("Right-click: its details")
		b.pressed.connect(func() -> void:
			# (D917, the owner: "it should go on top of the others, not take one out of the list": the new good first,
			# the rest moving down; full, the last not on sale comes off (the last of all when each is on sale))
			var base: Array = plan.duplicate(true)
			if base.size() >= space.x:
				var drop: int = base.size() - 1
				for k: int in range(base.size() - 1, -1, -1):
					if PriorityRules.sale_pct(game, String(base[k][0])) <= 0:
						drop = k
						break
				base.remove_at(drop)
			base.insert(0, [id, n])
			_set_plan(slot, base))
		add.add_child(b)
	if add.get_child_count() > 0:
		var full_words: String = tr("The shelf is full: a tap puts it first, and the last not on sale comes off")
		w.row(_plain(tr("Add from the storehouse") if room_left else full_words, 10, Color(UiPanel.TEXT, 0.7)))
		w.row(add)
	elif plan.is_empty():
		w.note(tr("Nothing for this place in the storehouse: grow or make some at the farm."))


## D886: the name of the shelf's first good ("" none).
func first_name_of(plan: Array) -> String:
	if plan.is_empty():
		return ""
	var it: ItemData = game.items.get(StringName(String(plan[0][0]))) as ItemData
	return tr(it.display_name) if it != null else String(plan[0][0])


## Is there anything Fill shelf would change (room on the shelf or below its most, and goods in the storehouse)?
func _can_fill(store: String, space: Vector2i, plan: Array, _shelf: Dictionary) -> bool:
	for g: Array in plan:
		if int(g[1]) < space.y and game.count(StringName(String(g[0]))) > 0:
			return true
	for item: ItemData in game.items.values():  # (D601: room for another, or a special waiting to go up front)
		if String(item.store) == game.family_of(store) and game.count(item.id) > 0 and _plan_index(plan, String(item.id)) < 0 \
				and (plan.size() < space.x or MarketRules.special(game, String(item.id)) > 1):
			return true
	return false


## A place on the shelf with nothing on it.
func _empty_place(i: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var num: Label = _plain("%d" % (i + 1), 12, Color(UiPanel.TEXT, 0.35))
	num.custom_minimum_size = Vector2(34, 48)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(num)
	row.add_child(_plain(tr("Empty place"), 11, Color(UiPanel.TEXT, 0.4)))
	return row


## One good on the shelf: its number (tap: sell it first), picture, name and what is left in the storehouse; − / + for
## how many are put out; its price as a chip (tap: dearer, then cheaper, then the suggested price again).
func _setup_row(slot: BuildingSlot, item: ItemData, at: int, plan: Array, space: Vector2i, on_shelf: int) -> Control:
	var id := String(item.id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)  # (D929: tighter, to fit the window)
	# (D887, the owner: "change the number to Put first"): the first good says it is first; the others, Put first
	var num_text: String = tr("First") if at == 0 else tr("Put first")
	var num: Button = UiStyle.button(num_text, 10)
	num.custom_minimum_size = Vector2(84, 0)
	num.disabled = at <= 0
	num.tooltip_text = tr("First on the shelf: sells first") if at == 0 else tr("Move to the front: sell it first")
	num.pressed.connect(func() -> void:
		var out: Array = plan.duplicate(true)
		var g: Variant = out[at]
		out.remove_at(at)
		out.insert(0, g)
		_set_plan(slot, out))
	row.add_child(num)
	var pic := TextureRect.new()
	pic.texture = Icons.best(id)
	pic.custom_minimum_size = Vector2(48, 48)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_good_link(pic, id))  # (D454, the owner 13 Dec: "in the market stores, everything has its details")
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	col.add_child(_plain(tr(item.display_name), 12))
	col.add_child(_plain(tr("Storehouse %d") % game.count(item.id), 9, Color(UiPanel.TEXT, 0.6)))
	if on_shelf <= 0 and not game.sellers_at(String(slot.id), true).is_empty():  # (D523: kept on the list at 0)
		var out_l: Label = _wrapped(tr("Sold out: refilled as soon as the storehouse has some"), 9, Color("ffb070"))
		out_l.custom_minimum_size.x = 110.0  # (D775: wraps, so the row never pushes the window past the screen)
		col.add_child(out_l)
	var n: int = int(plan[at][1])
	var most: int = mini(space.y, on_shelf + game.count(item.id))
	var step: int = maxi(1, space.y / 10)
	var minus_sign: String = "−"
	var plus_sign: String = "+"
	var less: Button = UiStyle.button(minus_sign, 13)
	less.custom_minimum_size = Vector2(40, 0)
	less.tooltip_text = tr("Put out fewer (at 0 it comes off the shelf)")
	less.pressed.connect(func() -> void: _set_plan(slot, _with(plan, id, n - step)))
	row.add_child(less)
	var count: Label = _plain("%d" % n, 14)
	count.custom_minimum_size = Vector2(34, 0)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(count)
	var more: Button = UiStyle.button(plus_sign, 13)
	more.custom_minimum_size = Vector2(40, 0)
	more.disabled = n >= most
	more.tooltip_text = tr("Put out more (up to %d)") % most
	more.pressed.connect(func() -> void: _set_plan(slot, _with(plan, id, mini(n + step, most))))
	row.add_child(more)
	# polish-01 item 17: a fixed price (no setting), its special shown beside it
	row.add_child(_sale_button(item))  # (D757: put first, on sale)
	row.add_child(_price_label(item))  # (D764: on sale, its sale price)
	var off: Button = Icons.round_button("close", tr("Take it off the shelf (back to the storehouse)"), 28.0)
	off.pressed.connect(func() -> void:  # (the owner, 11 Dec: "take goods out of the list")
		var out: Array = plan.duplicate(true)
		out.remove_at(at)
		_set_plan(slot, out))
	row.add_child(off)
	return row


## D757 (the owner: "a Toolkit button: a window of all goods: put them on sale for the market, or have them made
## first on the farm for coins"); D762 (the owner: "smarter: sections and filters; the farm too: crops, the orchard,
## the animals' goods"): six tabs: On sale, Market (a chip per kind of shop), Workshops (a chip per workshop),
## Crops, Orchard and Animals (what is under way, speeded up for coins).
## D898 (the owner: "one more button: a window with sections, shops, animal pens and factories, where the player picks
## one of theirs and its own window opens (no need to go there)"): every place the player has, by kind, a card each
## with how it is doing; a click opens its window where the player is.
func open_places_list(at_tab: int = 0) -> void:
	var w := CatalogWindow.new()
	w.title = tr("Your places")
	w.tab = at_tab
	w.tabs.append(["shop", tr("Shops"), _fill_places_shops])
	w.tabs.append(["egg", tr("Animal pens"), func(win: CatalogWindow) -> void: _fill_places_farm(win, true)])
	w.tabs.append(["star", tr("Factories"), func(win: CatalogWindow) -> void: _fill_places_farm(win, false)])
	open_window(w)


func _fill_places_shops(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to open it")
	var market := places.places.get(&"market") as MarketBase if places != null else null
	if market == null or market.layout == null:
		return
	# D1083 (the owner: "this window should have a filter and a search"): a search box and chips over each tab
	w.search_box(tr("Search your places"))
	var g_empty: String = tr("Empty shelf")
	var g_noseller: String = tr("No seller")
	var g_food: String = tr("Food")
	var g_craft: String = tr("Crafts")
	var pick: String = _filter_chips(w, [g_empty, g_noseller, g_food, g_craft])
	var any: bool = false
	for slot: BuildingSlot in market.layout.buildings:
		var tt: TownBuildingData = game.lot_type(slot.id)
		if tt == null or tt.kind != TownBuildingData.Kind.SHOP:
			continue
		any = true
		var on_shelf: int = 0
		for k: Variant in (game.stock.get(String(slot.id), {}) as Dictionary):
			on_shelf += int(game.stock[String(slot.id)][k])
		var target: BuildingSlot = slot
		# (D904, the owner: "show the level and the staff too"): its level by its name; the shelf and its sellers under it
		var sellers: int = game.sellers_at(String(slot.id), true).size()
		if (pick == g_empty and on_shelf > 0) or (pick == g_noseller and sellers > 0) or (pick == g_food and tt.take_away) \
				or (pick == g_craft and not tt.take_away):
			continue
		var staff_words: String = (tr("%d sellers") % sellers if sellers > 1 else tr("1 seller")) if sellers > 0 else tr("no seller")
		w.card(tt.icon if not tt.icon.is_empty() else "shop", String(_place_names().get(String(slot.id), tr(tt.display_name))) + "  ·  " + tr("Lv %d") % slot.level,
			tr("Shelf %d") % on_shelf + "  ·  " + staff_words, true, func() -> void:
				_open_from = w  # (D932)
				open_store(market, target, 0), UiStyle.GOOD if on_shelf > 0 else Color(1.0, 0.72, 0.5))  # (D900: over this list: Back, or closing it, comes back here)
	if not any:
		w.note(tr("No shops yet: build one in the market (Build, Shops)."))


func _fill_places_farm(w: CatalogWindow, pens: bool) -> void:
	w.click_hint = tr("Click to open it")
	var farm := places.places.get(&"farm") as FarmBase if places != null else null
	if farm == null or farm.layout == null:
		return
	w.search_box(tr("Search your places"))  # (D1083)
	var g_ready: String = tr("Ready to collect")
	var g_other: String = tr("Hungry") if pens else tr("Idle")
	var pick: String = _filter_chips(w, [g_ready, g_other])
	var any: bool = false
	for slot: BuildingSlot in farm.layout.buildings:
		var base: String = MarketRules.base_of(String(slot.id))
		var is_pen: bool = MarketRules.ANIMALS.has(base)
		var fd: FarmBuildingData = MarketRules.farm_building(base)
		if slot.has_meta(&"site") or is_pen != pens or (not is_pen and not (MarketRules.FACTORY_PRICE.has(base) or (fd != null and fd.kind == "workshop"))):
			continue
		any = true
		var sub: String = ""
		var colour := Color("ffd27a")
		if is_pen:
			var list: Array = MarketRules.pen(game, String(slot.id))
			var ready: int = 0
			var hungry: int = 0
			for i: int in list.size():
				var st: String = MarketRules.animal_state(game, String(slot.id), i)
				ready += 1 if st == "ready" else 0
				hungry += 1 if st == "hungry" else 0
			sub = tr("%d animals") % list.size() + ("  ·  " + tr("%d ready") % ready if ready > 0 else ("  ·  " + tr("%d hungry") % hungry if hungry > 0 else ""))
			colour = UiStyle.GOOD if ready > 0 else (Color(1.0, 0.72, 0.5) if hungry > 0 else colour)
			if (pick == g_ready and ready == 0) or (pick == g_other and hungry == 0):
				continue
		else:
			var jobs: Array = MarketRules._jobs(game, String(slot.id))
			var done: int = jobs.filter(func(j: Variant) -> bool: return game.now() >= int((j as Dictionary).start) + int((j as Dictionary).seconds)).size()
			sub = (tr("Making %d/%d") % [jobs.size(), MarketRules.queue_size(MarketRules.factory_step(game, String(slot.id)))]) \
				+ ("  ·  " + tr("%d ready") % done if done > 0 else "")
			colour = UiStyle.GOOD if done > 0 else (Color(1.0, 0.72, 0.5) if jobs.is_empty() else colour)
			if (pick == g_ready and done == 0) or (pick == g_other and not jobs.is_empty()):
				continue
		var target: BuildingSlot = slot
		var pic: String = "fac_" + base if Icons.get_icon("fac_" + base) != null else String(FARM_ICONS.get(base, "build"))
		# (D904: its level (a pen's size, a workshop's step) and who works it: the keeper of its kind, or its own worker)
		var lv: int = int(game.pen_size.get(String(slot.id), 0)) + 1 if is_pen else MarketRules.factory_step(game, String(slot.id))
		var keeper: int = game.staff_on_job("animals") if is_pen else game.staff_on_job("factories") + game.staff_on_job("workshop:" + String(slot.id))
		sub += "  ·  " + (tr("a keeper") if keeper > 0 else tr("no keeper"))
		w.card(pic, tr(String(FARM_NAMES.get(base, slot.display_name))) + "  ·  " + tr("Lv %d") % lv, sub, true, func() -> void:
			_open_from = w  # (D932: back to this list when it closes)
			if pens:  # (D900: over this list, which comes back when it closes)
				open_pen(farm, target)
			else:
				open_workshop(farm, target), colour)
	if not any:
		w.note(tr("None yet: buy them at Tama's farm store, then place them with Build."))


func open_priority(at_tab: int = 0, blink: String = "") -> void:
	var w := CatalogWindow.new()
	w.title = tr("Priority")
	w.tab = at_tab  # (D879: from a good's details, on its tab, its card blinking)
	w.highlight = blink
	w.tab_width = 150.0
	w.tabs.append(["star", tr("Priorities"), _fill_priority_on_sale])  # (D881: every priority, with filters)
	w.tabs.append(["shop", tr("Market"), _fill_priority_sale])
	w.tabs.append(["build", tr("Workshops"), _fill_priority_make])
	w.tabs.append(["seed_bag", tr("Crops"), func(win: CatalogWindow) -> void: _fill_priority_grow(win, "crop")])
	w.tabs.append(["persimmon", tr("Orchard"), func(win: CatalogWindow) -> void: _fill_priority_grow(win, "fruit")])
	w.tabs.append(["egg", tr("Animals"), func(win: CatalogWindow) -> void: _fill_priority_grow(win, "animal")])
	w.info_for = open_info
	open_window(w)


## D762: a row of filter chips on top of a tab (All and each group), remembered while the window is open; the chosen
## group ("" for All).
func _filter_chips(w: CatalogWindow, groups: Array) -> String:
	var meta := StringName("priority_filter_%d" % w.tab)
	var pick: String = String(w.get_meta(meta, ""))
	if not groups.has(pick):
		pick = ""
	if groups.size() > 10:  # (D773: many kinds: one picker field, not rows of chips filling the window)
		var options: Array = [[tr("All"), ""]]
		for g: String in groups:
			options.append([g, ""])
		var field: Button = CardPicker.button(options, ([""] + groups).find(pick), func(i: int) -> void:
			w.set_meta(meta, "" if i <= 0 else String(groups[i - 1]))
			w.show_tab(w.tab), tr("Kind of shop"), 300.0)
		w.header(field)
	elif groups.size() > 1:
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override(&"h_separation", 6)
		chips.add_theme_constant_override(&"v_separation", 6)
		for g: String in [""] + groups:
			var b: Button = UiStyle.button(tr("All") if g.is_empty() else g, 10)
			b.toggle_mode = true
			b.button_pressed = g == pick
			b.focus_mode = Control.FOCUS_NONE
			var choice: String = g
			b.pressed.connect(func() -> void:
				w.set_meta(meta, choice)
				w.show_tab(w.tab))
			chips.add_child(b)
		chips.set_meta(&"state", pick)
		w.header(chips)
	return pick


## D762: a section's title in a list.
func _section_title(w: CatalogWindow, text: String) -> void:
	var l: Label = _plain(text, 12, Color("ffd27a"))
	l.custom_minimum_size = Vector2(0, 30)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.set_meta(&"section", true)  # (D768: hidden with its rows by a search)
	w.row(l)


## One good's row: its picture and name (its details on a click), a line about it, and a button at the right.
func _priority_row(w: CatalogWindow, id: String, name_text: String, line: String, line_colour: Color, button: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	row.add_child(_good_link(Icons.amount(id, name_text, 30.0), id))
	var info: Label = _plain(line, 10, line_colour)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # (D931: a long line wraps, so the row never shrinks: buttons in line)
	info.custom_minimum_size.x = 120.0
	row.add_child(info)
	row.add_child(button)
	w.row(row)


## How many of each good are on the market's shelves.
func _on_shelves() -> Dictionary:
	var out: Dictionary = {}
	for store: Variant in game.stock:
		for k: Variant in game.stock[store]:
			out[String(k)] = int(out.get(String(k), 0)) + int((game.stock[store] as Dictionary)[k])
	return out


## D762: the goods on sale now, by kind of shop.
## D881 (the owner: "this should not just show what is on sale: the priority making and the helpers-do-it-first goods
## too, with filters"): every priority in one list: on sale (by kind of shop), the helpers' first goods, the workshops'
## priority jobs; chips to see one kind only.
func _fill_priority_on_sale(w: CatalogWindow) -> void:
	var g_sale: String = tr("On sale")
	var g_first: String = tr("Helpers do it first")
	var g_make: String = tr("Being made first")
	var jobs: Array = []  # [workshop id, job]
	for ws: Variant in game.crafting.keys() + game.queues.keys():
		for j: Variant in MarketRules._jobs(game, String(ws)):
			if bool((j as Dictionary).get("priority", false)) and not jobs.any(func(x: Array) -> bool: return x[1] == j):
				jobs.append([String(ws), j])
	var groups: Array = []
	if not game.on_sale.is_empty():
		groups.append(g_sale)
	if not game.helpers_first.is_empty():
		groups.append(g_first)
	if not jobs.is_empty():
		groups.append(g_make)
	w.search_box(tr("Search goods"))
	if groups.is_empty():
		w.note(tr("Nothing has priority yet. Put goods on sale (Market), have workshops make something first (Workshops), or mark goods for the helpers to do first (Crops, Orchard, Animals)."))
		return
	var pick: String = _filter_chips(w, groups)
	if (pick.is_empty() or pick == g_sale) and not game.on_sale.is_empty():
		w.note(tr("On sale, customers take a good first, and the more off the faster it sells. Up to 3 per kind of shop."))
		var shelves: Dictionary = _on_shelves()
		var by_kind: Dictionary = {}
		for k: Variant in game.on_sale:
			var it: ItemData = game.items.get(StringName(String(k))) as ItemData
			if it != null:
				by_kind[String(it.store)] = (by_kind.get(String(it.store), []) as Array) + [it]
		for fam: Variant in by_kind:
			_section_title(w, "%s  ·  %d/%d" % [_family_kind_name(String(fam)), (by_kind[fam] as Array).size(), PriorityRules.SALE_PER_SHOP])
			for it: ItemData in by_kind[fam]:
				_priority_row(w, String(it.id), tr(it.display_name), tr("stored %d  ·  on shelves %d") % [game.count(it.id),
					int(shelves.get(String(it.id), 0))], Color(UiPanel.TEXT, 0.7), _sale_buttons(it))
	_clear_reached_first()  # (D1007: one at its limit leaves the list)
	if (pick.is_empty() or pick == g_first) and not game.helpers_first.is_empty():
		_section_title(w, "%s  ·  %d/%d" % [g_first, game.helpers_first.size(), PriorityRules.HELPERS_FIRST_MOST])
		for k2: Variant in game.helpers_first:
			var it2: ItemData = game.items.get(StringName(String(k2))) as ItemData
			if it2 == null:
				continue
			var id2: String = String(k2)
			var off: Button = UiStyle.button(tr("Not first"), 10)
			off.pressed.connect(func() -> void:
				await ask(&"set_helpers_first", {"item": id2, "on": false})
				_refresh_window())
			# D1003 (the owner: "a limit for the priority goods"): until this many are made from its marking (D1042; 0: no limit)
			var limit_row := HBoxContainer.new()
			limit_row.add_theme_constant_override(&"separation", 6)
			limit_row.alignment = BoxContainer.ALIGNMENT_END
			limit_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			limit_row.add_child(_plain(tr("Until"), 10, Color(UiPanel.TEXT, 0.75)))
			limit_row.add_child(_until_box(id2))
			limit_row.add_child(off)
			var lim: int = int(game.helpers_first_limit.get(id2, 0))
			var made2: int = PriorityRules.made_first(game, id2)  # (D1042: made since marked, not the storehouse)
			var status: String = (tr("made %d") % made2) if lim <= 0 else (tr("made %d / %d") % [made2, lim])
			if PriorityRules.first_done(game, id2):
				status += "  ·  " + tr("Limit reached: the helpers go on with the rest")
			_priority_row(w, id2, tr(it2.display_name), status, UiStyle.GOOD if PriorityRules.first_done(game, id2) else Color(UiPanel.TEXT, 0.7),
				limit_row)
	if (pick.is_empty() or pick == g_make) and not jobs.is_empty():
		_section_title(w, g_make)
		for e: Array in jobs:
			var job: Dictionary = e[1]
			var rc: RecipeData = game.recipes.get(StringName(String(job.recipe))) as RecipeData
			if rc == null:
				continue
			var out_item: ItemData = game.items.get(rc.output) as ItemData
			var left: int = maxi(0, int(job.start) + int(job.seconds) - game.now())
			var ws_id: String = String(e[0])
			var see: Button = UiStyle.button(tr("Open"), 10)
			see.pressed.connect(func() -> void:
				close_window()
				_go_workshop(ws_id))
			_priority_row(w, String(rc.output), tr(out_item.display_name) if out_item != null else String(rc.output),
				"%s  ·  %s" % [building_name(MarketRules.base_of(ws_id)), (tr("ready") if left <= 0 else _time(left))],
				UiStyle.GOOD if left <= 0 else Color(UiPanel.TEXT, 0.7), see)


## The goods the player has (in the storehouse or on a shelf) that shops sell, by kind of shop (a chip each): the ones
## on sale first in each, each with its Sale button.
func _fill_priority_sale(w: CatalogWindow) -> void:
	var shelves: Dictionary = _on_shelves()
	var dishes: Dictionary = {}  # (D763: what the player's restaurants and food stalls cook, unlocked)
	for slot: Variant in game.lots:
		var kt: TownBuildingData = game.lot_type(StringName(String(slot)))
		if kt != null and StallKitchen.is_kitchen(game, kt.id):
			for rc: RecipeData in StallKitchen.recipes_for(game, kt.id):
				if rc.unlock_level <= game.level:
					dishes[String(rc.output)] = true
	var by_kind: Dictionary = {}  # kind of shop's name -> [ItemData]
	for item: ItemData in game.items.values():
		if PriorityRules.can_sell(game, item) and (game.count(item.id) > 0 or shelves.has(String(item.id)) or dishes.has(String(item.id))
				or PriorityRules.sale_pct(game, String(item.id)) > 0):
			var kind: String = _family_kind_name(String(item.store))
			by_kind[kind] = (by_kind.get(kind, []) as Array) + [item]
	if by_kind.is_empty():
		w.note(tr("Nothing to sell yet: grow or make some at the farm."))
		return
	var kinds: Array = by_kind.keys()
	kinds.sort()
	w.search_box(tr("Search goods or shops"))
	var pick: String = _filter_chips(w, kinds)
	w.note(tr("On sale, customers take a good first, and the more off the faster it sells. Up to 3 per kind of shop."))
	for kind: Variant in kinds:
		if not pick.is_empty() and String(kind) != pick:
			continue
		var goods: Array = by_kind[kind]
		goods.sort_custom(func(a: ItemData, b: ItemData) -> bool:
			var sa: int = PriorityRules.sale_pct(game, String(a.id))
			var sb: int = PriorityRules.sale_pct(game, String(b.id))
			if (sa > 0) != (sb > 0):
				return sa > 0
			return tr(a.display_name) < tr(b.display_name))
		var on: int = goods.filter(func(i: ItemData) -> bool: return PriorityRules.sale_pct(game, String(i.id)) > 0).size()
		_section_title(w, "%s  ·  %s" % [String(kind), tr("on sale %d/%d") % [on, PriorityRules.SALE_PER_SHOP]])
		for item: ItemData in goods:
			var line: String = tr("made as it is bought") if dishes.has(String(item.id)) and game.count(item.id) <= 0 \
				else tr("stored %d  ·  on shelves %d") % [game.count(item.id), int(shelves.get(String(item.id), 0))]
			_priority_row(w, String(item.id), tr(item.display_name), line, Color(UiPanel.TEXT, 0.7), _sale_buttons(item))  # (D888)


## The goods the farm's workshops make (the workshop on the farm), by workshop (a chip each), with Priority order….
func _fill_priority_make(w: CatalogWindow) -> void:
	var by_ws: Dictionary = {}  # workshop name -> [[ItemData, RecipeData]]
	for item: ItemData in _sorted_items(-1):
		var rc: RecipeData = PriorityRules.recipe_for(game, String(item.id))
		if rc == null:
			continue
		var ws: String = String(rc.workshop)
		if not (_farm_has(ws) or (not MarketRules.FARM_BUILD.has(ws) and _farm_fixed(ws))):
			continue
		var nm: String = building_name(ws)
		by_ws[nm] = (by_ws.get(nm, []) as Array) + [[item, rc]]
	if by_ws.is_empty():
		w.note(tr("No workshop on the farm yet: build one at Tama's store."))
		return
	var names: Array = by_ws.keys()
	names.sort()
	w.search_box(tr("Search goods or workshops"))
	var pick: String = _filter_chips(w, names)
	w.note(tr("A priority order gets its own place in its workshop and is made faster for coins; Instant also takes kokorozuke."))
	for nm: Variant in names:
		if not pick.is_empty() and String(nm) != pick:
			continue
		var list: Array = by_ws[nm]
		var busy: bool = PriorityRules.busy(game, String((list[0][1] as RecipeData).workshop))
		_section_title(w, String(nm) + ("  ·  " + tr("priority order under way") if busy else ""))
		for pair: Array in list:
			var item: ItemData = pair[0]
			var recipe: RecipeData = pair[1]
			var b: Button = UiStyle.button(tr("Priority order…"), 11)
			b.custom_minimum_size.x = PRIORITY_BUTTON_W  # (D923; D931: one fixed width in every row)
			b.clip_text = true
			b.pressed.connect(func() -> void:
				MakePicker.open(_picker_host(), game, recipe, func(n: int, s: int) -> void:
					var before: Dictionary = StateDiff.snapshot(game)
					var r: BackendResult = await ask(&"priority_make", {"item": String(recipe.output), "count": n, "speed": s, "instant": s >= 100})
					if r.accepted:
						_sound(&"coin" if bool(r.data.get("instant", false)) else &"pop")
						var nm2: String = tr(item.display_name)
						hud.toast(tr("%d %s made: in the storehouse.") % [int(r.data.count), nm2] if bool(r.data.get("instant", false))
							else tr("Priority order: %d %s, ready in %s.") % [int(r.data.count), nm2, MakePicker._time(int(r.data.seconds))])
						# D995 (the owner: "a reward card after this"): what it gave (Instant) or what it took (an order)
						var got: Array = StateDiff.between(before, StateDiff.snapshot(game))
						if not got.is_empty():
							_reward_card(got, "" if bool(r.data.get("instant", false))
								else tr("Priority order placed: ready in %s") % MakePicker._time(int(r.data.seconds)))
					_refresh_window()))
			var both2 := HBoxContainer.new()
			both2.add_theme_constant_override(&"separation", 8)
			_add_first(both2, String(item.id))  # (D817; D1003: its Until box when marked)
			both2.add_child(b)
			_priority_row(w, String(item.id), tr(item.display_name), tr("stored %d") % game.count(item.id), Color(UiPanel.TEXT, 0.7), both2)


## D762: the crops, fruit or animal goods under way on the farm (`what`: "crop", "fruit", "animal"): each with how
## many plots, trees or animals, when the next is ready, and Priority… (sped up for coins).
func _fill_priority_grow(w: CatalogWindow, what: String) -> void:
	w.search_box(tr("Search goods"))
	w.note(tr("Speed up what is growing: choose how many and how much faster; the faster, the dearer. Instant also takes kokorozuke."))
	var any: bool = false
	var under: String = tr("plots") if what == "crop" else (tr("trees") if what == "fruit" else tr("animals"))
	w.note(tr("Helpers first: any good, growing or not; the farm helpers do the marked ones before anything else."))
	for item: ItemData in _sorted_items(-1):
		if PriorityRules.grow_kind(game, String(item.id)) != what or item.unlock_level > game.level:
			continue
		var keys: Array = PriorityRules.grow_keys(game, String(item.id))
		any = true
		var id: String = String(item.id)
		if keys.is_empty():  # (D817: not under way: only the mark for the helpers)
			var lone := HBoxContainer.new()  # (D923, the owner: "the buttons aren't aligned": the same two columns,
			lone.add_theme_constant_override(&"separation", 8)  # an empty place where Priority… would be)
			_add_first(lone, id)
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(PRIORITY_BUTTON_W, 0)
			lone.add_child(gap)
			_priority_row(w, id, tr(item.display_name), tr("Not growing now  ·  stored %d") % game.count(item.id), Color(UiPanel.TEXT, 0.55), lone)
			continue
		var b: Button = UiStyle.button(tr("Priority…"), 11)
		b.custom_minimum_size.x = PRIORITY_BUTTON_W  # (D923; D931: one fixed width, its words clipped when longer)
		b.clip_text = true
		b.pressed.connect(func() -> void:
			GrowPicker.open(_picker_host(), game, id, func(n: int, s: int) -> void:
				var r: BackendResult = await ask(&"priority_grow", {"item": id, "count": n, "speed": s, "instant": s >= 100})
				if r.accepted:
					_sound(&"coin")
					hud.toast(tr("Sped up: %d of %s.") % [int(r.data.count), tr(item.display_name)])
				_refresh_window()))
		var both := HBoxContainer.new()
		both.add_theme_constant_override(&"separation", 8)
		_add_first(both, id)
		both.add_child(b)
		_priority_row(w, id, tr(item.display_name), tr("%d %s under way  ·  next ready in %s  ·  stored %d") % [keys.size(), under,
			MakePicker._time(int(keys[0][2])), game.count(item.id)], Color(UiPanel.TEXT, 0.7), both)
	if not any:
		w.note(tr("Nothing growing now: plant crops, tend the trees or feed the animals first.") if what != "fruit"
			else tr("No fruit on its way: plant trees in the orchard first."))


## D771 (the owner: "the Dango café doesn't sell imo yōkan: why is it here?"): whether a kind of shop sells a good: a
## restaurant or food stall only its own dishes (its shelf holds ingredients), any other shop its family's goods.
func _sells(t: TownBuildingData, item_id: String) -> bool:
	var it: ItemData = game.items.get(StringName(item_id)) as ItemData
	if it == null or String(t.sells) != String(it.store):
		return false
	if StallKitchen.is_kitchen(game, t.id):
		return StallKitchen.recipes_for(game, t.id).any(func(r: RecipeData) -> bool: return String(r.output) == item_id)
	return true


## D761: the player's market shops that sell a kind of good (its store family).
func _family_shops(family: String) -> Array[BuildingSlot]:
	var out: Array[BuildingSlot] = []
	var market := places.places.get(&"market") as MarketBase if places != null else null
	if market == null or market.layout == null:
		return out
	for slot: BuildingSlot in market.layout.buildings:
		if slot.in_menu and game.family_of(String(slot.id)) == family:
			out.append(slot)
	return out


## D761: the name of the kind of shop that sells a family ("Yakitori stall"; two kinds: "Sweets store or Dango café").
func _family_kind_name(family: String) -> String:
	var names: Array[String] = []
	var buildable: Dictionary = {}
	for d: BuildPieceData in MarketGrid.all_pieces():
		if d.town != &"" and not d.fixed:
			buildable[String(d.town)] = true
	for t: TownBuildingData in game.town_types.values():
		if t.kind == TownBuildingData.Kind.SHOP and String(t.sells) == family and buildable.has(String(t.id)) and names.size() < 2:
			names.append(tr(t.display_name))
	if names.is_empty():
		return tr(GamePlay.plain_words(family))
	return tr("%s or %s") % [names[0], names[1]] if names.size() > 1 else names[0]


## D764: a good's price as its shelf row shows it: its special ×N in gold; on sale, the sale price and the old one.
func _price_label(item: ItemData) -> Label:
	var id: String = String(item.id)
	var mult: int = MarketRules.special(game, id)
	var full: int = MarketRules.sell_price(game, item)
	var pct: int = PriorityRules.sale_pct(game, id)
	var text: String = Money.t("%d銭") % PriorityRules.after_sale(game, id, full) + (("  " + Money.t("(%d銭)") % full) if pct > 0 else "") \
		+ ("  ×%d" % mult if mult > 1 else "")
	var price: Label = _plain(text, 13, Color("ffd27a") if mult > 1 or pct > 0 else UiPanel.TEXT)
	price.custom_minimum_size = Vector2(100, 0)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price.tooltip_text = tr("Special today: it sells for ×%d.") % mult if mult > 1 else tr("Its price is fixed; specials (weather, season, the day's special) raise it.")
	price.mouse_filter = Control.MOUSE_FILTER_PASS
	return price


## D760: what a sheet opens from: the open window (it outlives its rows), else the HUD.
func _picker_host() -> Node:
	return _window if _window != null and is_instance_valid(_window) and _window.is_inside_tree() else hud


## D1004 (the owner: "on a shop's Staff section: no seller, a red 0; one, a green 1 with the day (or night) icon; both,
## a green 2 with the day and night icons together"): how many sell there, and on which shifts (a tsukumo: both).
func _sellers_tag(store: String) -> Dictionary:
	var day: bool = false
	var night: bool = false
	var sellers: Array[String] = game.sellers_at(store, true)
	for who: String in sellers:
		var sd: StaffData = game.staff_type(who)
		var shift: String = String(sd.shift) if sd != null else ""
		day = day or shift != "night"
		night = night or shift != "day"
	if sellers.is_empty():
		return {"n": 0, "colour": Color("ff7a5c"), "icons": []}  # (bright enough on the night-indigo tabs)
	var icons: Array = []
	if day:
		icons.append("day")
	if night:
		icons.append("moon")
	return {"n": sellers.size(), "colour": Color("9be07a"), "icons": icons}


## D757: a good's sale button: "Sale" or, on sale, "−30%" in gold; it opens the sale slider.
func _sale_button(item: ItemData) -> Button:
	var pct: int = PriorityRules.sale_pct(game, String(item.id))
	var off_text: String = "−%d%%" % pct
	var b: Button = UiStyle.button(off_text if pct > 0 else tr("Sale"), 11)
	b.custom_minimum_size = Vector2(70, 0)
	b.tooltip_text = tr("On sale: customers take it first, the more off the faster")
	if pct > 0:
		b.add_theme_color_override(&"font_color", Color("ffd27a"))
		b.add_theme_color_override(&"font_hover_color", Color("ffe6b0"))
	var good: ItemData = item
	b.pressed.connect(func() -> void:
		# (D760, the owner's log "Lambda capture was freed" on Sale: the window patches its rows in place, freeing this
		# button: the sheet opens from the window that stays, never from the button)
		SalePicker.open(_picker_host(), good, MarketRules.sell_price(game, good), PriorityRules.sale_pct(game, String(good.id)), func(v: int) -> void:
			var r: BackendResult = await ask(&"set_sale", {"item": String(good.id), "pct": v})
			if r.accepted:
				_sound(&"pop")
			_refresh_window()))
	return b


## D888 (the owner: "add a Take off button"): a good on sale: its sale (change it) and Take off (off sale at once).
func _sale_buttons(item: ItemData) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	box.add_child(_sale_button(item))
	if PriorityRules.sale_pct(game, String(item.id)) > 0:
		var off: Button = UiStyle.button(tr("Take off"), 10)
		off.tooltip_text = tr("Take off sale")
		var gid: String = String(item.id)
		off.pressed.connect(func() -> void:
			var r: BackendResult = await ask(&"set_sale", {"item": gid, "pct": 0})
			if r.accepted:
				_sound(&"pop")
			_refresh_window())
		box.add_child(off)
	return box


## How many goods a place's setup puts out in all (its room when it has no setup yet): a full shelf shows full.
func _planned_total(slot: BuildingSlot) -> int:
	var total: int = 0
	for n: Variant in ((game.setups.get(String(slot.id), {}) as Dictionary).get("qty", {}) as Dictionary).values():
		total += int(n)
	if total <= 0:
		var space: Vector2i = MarketRules.room(game, String(slot.id), slot.level)
		total = space.x * space.y
	return total


## A place's setup now: [[good id, count], ...] in order, from its shelf (what is put out right now).
func _plan_of(store: String) -> Array:
	var shelf: Dictionary = game.stock.get(store, {})
	var out: Array = []
	# (D523, the owner: "a good sold out with nothing left to restock leaves the list: keep it there at 0 when the place
	# has staff": its seller refills it as soon as the storehouse has some again)
	var staffed: bool = not game.sellers_at(store, true).is_empty()
	var qty: Dictionary = (game.setups.get(store, {}) as Dictionary).get("qty", {})
	for id: Variant in (game.setups.get(store, {}) as Dictionary).get("order", []):
		if int(shelf.get(String(id), 0)) > 0 or (staffed and int(qty.get(String(id), 0)) > 0):
			out.append([String(id), int(shelf.get(String(id), 0))])
	for id: Variant in shelf:  # (goods put out before the setup card: after the planned ones)
		if _plan_index(out, String(id)) < 0 and int(shelf[id]) > 0:
			out.append([String(id), int(shelf[id])])
	# D999 (the owner: "a good on sale goes first in the shop's list by itself; with others already on sale, the new one
	# on top of them"): the goods on sale first, the newest sale on top; the rest in their own order after them
	var sales: Array = out.filter(func(g: Array) -> bool: return PriorityRules.sale_rank(game, String(g[0])) >= 0)
	if sales.is_empty():
		return out
	sales.sort_custom(func(a: Array, b: Array) -> bool:
		return PriorityRules.sale_rank(game, String(a[0])) < PriorityRules.sale_rank(game, String(b[0])))
	return sales + out.filter(func(g: Array) -> bool: return PriorityRules.sale_rank(game, String(g[0])) < 0)


func _plan_index(plan: Array, id: String) -> int:
	for i: int in plan.size():
		if String(plan[i][0]) == id:
			return i
	return -1


## The plan with one good's count changed (added at the end when new; taken off at 0).
func _with(plan: Array, id: String, n: int) -> Array:
	var out: Array = plan.duplicate(true)
	var i: int = _plan_index(out, id)
	if i < 0 and n > 0:
		out.append([id, n])
	elif i >= 0 and n <= 0:
		out.remove_at(i)
	elif i >= 0:
		out[i][1] = n
	return out


func _moved(plan: Array, at: int, by: int) -> Array:
	var out: Array = plan.duplicate(true)
	var to: int = at + by
	if at < 0 or to < 0 or to >= out.size():
		return out
	var g: Variant = out[at]
	out[at] = out[to]
	out[to] = g
	return out


## D668 (the owner: "in setup, a switch letting the seller change the list to restock, with a short explanation: off,
## the seller keeps the player's list; on by default").
func _seller_swap_row(w: CatalogWindow, slot: BuildingSlot) -> void:
	var store := String(slot.id)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 10)
	var sw := CheckButton.new()
	sw.text = tr("Let the seller change the list to restock")
	sw.button_pressed = not game.seller_fixed.has(store)
	sw.focus_mode = Control.FOCUS_NONE
	sw.toggled.connect(func(on: bool) -> void:
		await ask(&"set_seller_swap", {"store": store, "on": on})
		_refresh_window())
	line.add_child(sw)
	w.row(line)
	w.note(tr("On: when a good on the list is sold out and the storehouse has none, the seller puts another of this stall's goods in its place, so the stall keeps selling. Off: the seller keeps your list exactly as you set it."))


func _set_plan(slot: BuildingSlot, plan: Array) -> void:
	var r: BackendResult = await ask(&"setup_stall", {"store": String(slot.id), "level": slot.level, "goods": plan})
	if r.accepted:
		_sound(&"pop")


## How long the stock may last: today's own pace at this place once it has sold, else a guess.
func _lasts_text(store: String, total: int) -> String:
	if total <= 0:
		return tr("Nothing put out")
	var rate: float = MarketRules.EXPECTED_SALES_A_MINUTE
	if game.market_open_at > 0:
		var minutes: float = maxf(1.0, float(game.now() - game.market_open_at) / 60.0)
		var sold: int = MarketRules.sales_at(game, store).size()
		if sold >= 3:
			rate = float(sold) / minutes
	var left: float = float(total) / maxf(rate, 0.1)
	var market_left: float = float(MarketRules.MARKET_SECONDS) / 60.0
	if game.market_open_at > 0:
		market_left = float(MarketRules.market_left(game)) / 60.0
	if left >= market_left:
		return tr("Lasts the whole market")
	return tr("Lasts about %d min") % maxi(1, int(round(left)))


## "Fill from storehouse" (game-flow 3.1): the goods already out first, then the most plentiful in the storehouse, up
## to the room; each as many as fit.
## D601 (the owner: "Fill shelf fills everything: every place on the shelf, the most of each it can, the specials
## first"): every good this place sells that there is some of (on the shelf or in the storehouse), the ones on special
## first (the bigger special first), then those already on the shelf (in their order), then the rest by how many there
## are; as many as the shelf has places, each at the most a place holds (or all there is).
## D905: which good a seller puts out first: one on sale (the bigger sale), then the dearest.
func _better_pick(item: ItemData, than: ItemData) -> bool:
	if than == null:
		return true
	var a: int = PriorityRules.sale_pct(game, String(item.id))
	var b: int = PriorityRules.sale_pct(game, String(than.id))
	return a > b if a != b else item.price > than.price


func _restock_all(slot: BuildingSlot) -> void:
	var store := String(slot.id)
	var space: Vector2i = MarketRules.room(game, store, slot.level)
	var shelf: Dictionary = game.stock.get(store, {})
	var plan: Array = _plan_of(store)
	var was: Array[String] = []
	for g: Array in plan:
		was.append(String(g[0]))
	var have := func(id: String) -> int: return int(shelf.get(id, 0)) + game.count(StringName(id))
	var goods: Array[ItemData] = []
	for item: ItemData in _sorted_items(-1):
		if String(item.store) == game.family_of(store) and int(have.call(String(item.id))) > 0:
			goods.append(item)
	goods.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		# (D905, the owner: "Fill shelf: the goods on sale always first", the bigger sale first)
		var pa: int = PriorityRules.sale_pct(game, String(a.id))
		var pb: int = PriorityRules.sale_pct(game, String(b.id))
		if pa != pb:
			return pa > pb
		var sa: int = MarketRules.special(game, String(a.id))
		var sb: int = MarketRules.special(game, String(b.id))
		if sa != sb:
			return sa > sb
		var wa: int = was.find(String(a.id))
		var wb: int = was.find(String(b.id))
		if (wa >= 0) != (wb >= 0):
			return wa >= 0
		if wa >= 0:
			return wa < wb
		return int(have.call(String(a.id))) > int(have.call(String(b.id))))
	# D1088 (the owner: "Fill shelf too tries not to stock what the other shops of the same kind sell"): their goods
	# go after the rest, only into places left over
	var avoid: Dictionary = _siblings_goods(store)
	var theirs: Array[ItemData] = []
	var ours: Array[ItemData] = []
	for it: ItemData in goods:
		if avoid.has(String(it.id)):
			theirs.append(it)
		else:
			ours.append(it)
	ours.append_array(theirs)
	goods = ours
	var out: Array = []
	for item: ItemData in goods.slice(0, space.x):
		out.append([String(item.id), mini(space.y, int(have.call(String(item.id))))])
	await _set_plan(slot, out)


# --- the town: lots, homes, residents ---------------------------------------------------------------------------------

## An empty lot: what can be built there, as pictures in three rows (shops sell the farm's goods, homes bring
## residents, attractions draw and please visitors); each with its price, or the level that unlocks it.
func open_lot(p: PlaceBase, slot: BuildingSlot) -> void:
	hud.bubble.open((p.building_nodes[slot.id] as Node3D).position + Vector3(0, 1.6, 0), p.camera,
		func(b: ActionBubble) -> void:
			b.header("town_lot", tr("Empty lot: what shall we build?"))
			for kind: int in ([TownBuildingData.Kind.SHOP, TownBuildingData.Kind.HOME, TownBuildingData.Kind.ATTRACTION] if MARKET_EXTRAS
					else [TownBuildingData.Kind.SHOP]):
				var shown: int = 0
				for t: TownBuildingData in _town_types(kind):
					if t.unlock_level > game.level + 1 or shown >= 7:
						continue  # (the next level's buildings show, greyed; the far ones not yet)
					shown += 1
					var locked: bool = t.unlock_level > game.level
					var full: bool = t.limit > 0 and game.count_built(t.id) >= t.limit
					b.action("town_" + String(t.id), "%s · %s" % [tr(t.display_name), _town_hint(t)],
						func() -> void: _build_lot(p, slot, t), not locked and not full and game.coins >= t.cost,
						(tr("Lv%d") % t.unlock_level) if locked else str(t.cost), &"default", 46.0)
				b.new_row())


func _town_types(kind: int) -> Array[TownBuildingData]:
	var out: Array[TownBuildingData] = []
	for t: TownBuildingData in game.town_types.values():
		if t.kind == kind:
			out.append(t)
	out.sort_custom(func(a: TownBuildingData, c: TownBuildingData) -> bool:
		return a.unlock_level < c.unlock_level or (a.unlock_level == c.unlock_level and a.cost < c.cost))
	return out


const FAMILY_NAMES: Dictionary = {"vegetable": "vegetables", "sweets": "sweet treats", "tea": "teas", "tofu": "tofu goods",  # i18n
	"goods": "farm goods", "flowers": "flowers",  # i18n
	# D529: the former attraction stalls' goods
	"umbrella": "umbrellas", "charms": "charms", "fortune": "fortunes", "masks": "masks", "goldfish": "glass goods",  # i18n
	"lanterns": "lanterns", "pottery": "pottery", "sake": "sake", "fans": "fans and kites"}  # i18n


func _town_hint(t: TownBuildingData) -> String:
	match t.kind:
		TownBuildingData.Kind.SHOP:
			return tr("sells your %s") % tr(String(FAMILY_NAMES.get(String(t.sells), GamePlay.plain_words(String(t.sells)))))
		TownBuildingData.Kind.HOME:
			return tr("home for %d residents") % t.residents
	return tr("visitors pay a little, +%d atmosphere") % t.appeal


func _build_lot(p: PlaceBase, slot: BuildingSlot, t: TownBuildingData) -> void:
	var r: BackendResult = await ask(&"build_lot", {"slot": String(slot.id), "type": String(t.id)})
	if r.accepted:
		hud.bubble.close()
		p.build_on_lot(slot.id)
		_sound(&"chime")
		hud.toast(tr("%s is built!") % tr(t.display_name))
		hud.atmosphere = p.atmosphere()


## A home: who lives there (their names), and its upgrade (one more resident a level).
## Polish-02 #21 (the owner: "clicking a home shows who lives there with their NPC avatars"): straight to its people.
func open_home(p: PlaceBase, slot: BuildingSlot) -> void:
	open_home_info(slot, p)


## While the homes have room, a day customer moves in now and then (a request; their name on a message).
func _move_in() -> void:
	if game.residents.size() >= game.housing() or game.now() < game.next_move_in:
		return
	if _welcoming or (builder != null and builder.active):  # (D522: a new home's newcomer is welcomed at its door)
		return
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.get(&"visitors") == null:
		return
	var pool: Array = market.visitors.profiles.filter(func(pr: CustomerProfile) -> bool:
		return not pr.night and not game.residents.has(String(pr.id)))
	if pool.is_empty():
		return
	pool.sort_custom(func(a: CustomerProfile, c: CustomerProfile) -> bool: return int(a.tier.tier) < int(c.tier.tier))
	var pick: CustomerProfile = pool[randi() % mini(pool.size(), 6)]
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"move_in", {"profile": String(pick.id)}))
	if r.accepted:
		_sound(&"bell")
		moved_in(pick)


## D522 (the owner: "build a home and click Done: a resident moves in at once; they stand in front of the home waving,
## the camera zooms in on them, then they walk into the home"): one newcomer for each new home (while there is room),
## one after another.
var _welcoming: bool = false


func welcome_residents(m: MarketBase, homes: Array[String]) -> void:
	# D526 (the owner: "a home with 3 places: 3 citizens move in at once, line up and say hi; several homes: the camera
	# goes to each in turn, its citizens moving in"): each home's newcomers together, one home after another
	if _welcoming or m == null or m.world == null:
		return
	_welcoming = true
	var zoom_was: float = m.camera.target_zoom
	for uid: String in homes:
		var picks: Array[CustomerProfile] = _newcomers(m, 6)
		if picks.is_empty():
			break
		var ids: Array = picks.map(func(pr: CustomerProfile) -> String: return String(pr.id))
		var r: BackendResult = await Backend.submit(BackendRequest.new(&"welcome_home", {"home": uid, "profiles": ids}))
		if not r.accepted or (r.data.came as Array).is_empty():
			continue
		var came: Array[CustomerProfile] = []
		for pr: CustomerProfile in picks:
			if (r.data.came as Array).has(String(pr.id)):
				came.append(pr)
		await _welcome_at(m, uid, came)
		for pr: CustomerProfile in came:
			moved_in(pr)
	m.camera.target_zoom = zoom_was
	_welcoming = false


## Up to `n` day customers who don't live here yet (commoner ones first, a little shuffled).
func _newcomers(m: MarketBase, n: int) -> Array[CustomerProfile]:
	var out: Array[CustomerProfile] = []
	if m.get(&"visitors") == null:
		return out
	var pool: Array = m.visitors.profiles.filter(func(pr: CustomerProfile) -> bool:
		return not pr.night and not game.residents.has(String(pr.id)))
	pool.sort_custom(func(a: CustomerProfile, c: CustomerProfile) -> bool: return int(a.tier.tier) < int(c.tier.tier))
	var head: Array = pool.slice(0, mini(pool.size(), n + 4))
	head.shuffle()
	for pr: Variant in head.slice(0, n):
		out.append(pr as CustomerProfile)
	return out


## A home's newcomers in a row before its door: they face the player and wave together, the camera close on them; then
## they walk in one after another and are gone (into their home).
func _welcome_at(m: MarketBase, uid: String, came: Array[CustomerProfile]) -> void:
	var home: Node3D = m.world.nodes.get(uid) as Node3D
	var entry: Dictionary = {}
	for p: Variant in game.market_pieces:
		if String((p as Dictionary).uid) == uid:
			entry = p
	var d: BuildPieceData = MarketGrid.piece_data(StringName(String(entry.get("id", ""))))
	if home == null or d == null or came.is_empty():
		return
	# (the model's own front is +Z: the line stands that way, a little out from its front wall, across its width)
	var door: Vector3 = home.global_position
	var forward: Vector3 = home.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized() if forward.length() > 0.01 else Vector3.BACK
	var along: Vector3 = forward.cross(Vector3.UP).normalized()
	var depth: float = float(d.size.y) * MarketGrid.CELL
	var mid: Vector3 = door + forward * (depth * 0.5 + 1.3)
	var cam: Camera3D = m.get_viewport().get_camera_3d() if m.is_inside_tree() else null  # (D636)
	var people: Array[MarketCharacter] = []
	for i: int in came.size():
		var data: CastCharacterData = came[i].character
		var at: Vector3 = mid + along * ((float(i) - float(came.size() - 1) / 2.0) * 0.95)
		at.y = m.walk_height(at.x, at.z)
		var c := MarketCharacter.new()
		c.name = "Newcomer_%s" % data.id
		c.model_scene = data.model
		c.colour_texture = data.colour_texture  # (D834)
		c.lighting = m.lighting
		c.walk_speed = data.walk_speed_m_s
		c.pause_seconds = 0.0
		c.still_face = data.still_face
		c.shadow_size = 0.42 * data.height_m
		c.shown = MarketCharacter.Shown.ALWAYS
		c.position = at
		m.add_child(c)
		if not data.effects.is_empty():
			c.add_child(SpiritEffects.from_data(data))
		c.face_point = cam.global_position if cam != null else at + Vector3(0, 0, 3)  # (facing the player)
		c.set_expression(MarketCharacter.FaceExpression.HAPPY)
		people.append(c)
	m.camera.target_position = mid
	m.camera.target_zoom = 0.06 + 0.012 * came.size()
	var names: Array = came.map(func(pr: CustomerProfile) -> String: return tr(pr.character.display_name))
	hud.toast(tr("%s moved into town!") % ", ".join(names))
	_sound(&"bell")
	await get_tree().create_timer(0.6).timeout
	for c: MarketCharacter in people:  # (all waving: hello!)
		if is_instance_valid(c):
			c.play_action(&"wave")
	await get_tree().create_timer(2.6).timeout
	var inside := Vector3(door.x, m.walk_height(door.x, door.z), door.z)
	for c: MarketCharacter in people:  # (in through the door, one after another)
		if not is_instance_valid(c):
			continue
		c.walk(PackedVector3Array([c.position.lerp(inside, 0.65)]), true)
		await get_tree().create_timer(0.7).timeout
		var cc: MarketCharacter = c
		Later.after(self, 0.9).connect(func() -> void:
			if is_instance_valid(cc):
				cc.leaving = true)
	await get_tree().create_timer(1.6).timeout
	for c: MarketCharacter in people:
		if is_instance_valid(c):
			c.queue_free()


func open_business(p: PlaceBase, slot: BuildingSlot) -> void:
	hud.bubble.open((p.building_nodes[slot.id] as Node3D).position + Vector3(0, 3.6, 0), p.camera,
		func(b: ActionBubble) -> void:
			b.header("star", "%s  ·  %s" % [business_name(slot), tr("Lv%d") % slot.level])
			_upgrade_action(b, p, slot))


func business_name(slot: BuildingSlot) -> String:
	# (the owner's screenshot "P 229 2": a place built in the market has a uid for its id: its own name, or its kind's)
	if game.lot_type(slot.id) != null:
		return _place_label(slot)
	var base := String(slot.id)
	var cut: int = base.rfind("_")
	if cut > 0 and base.substr(cut + 1).is_valid_int():
		base = base.substr(0, cut)
	if base.begins_with("player_"):
		base = base.trim_prefix("player_")
		cut = base.rfind("_")
		if cut > 0 and base.substr(cut + 1).is_valid_int():
			base = base.substr(0, cut)
	var e: Dictionary = catalog.entry(base) if catalog != null else {}
	return tr(String(e.get("name", base.capitalize())))


## The upgrade as a round star button with its price (coins, and kitsunebi from level 2) on its badge.
func _upgrade_action(b: ActionBubble, p: PlaceBase, slot: BuildingSlot) -> void:
	if slot.level >= slot.levels.size():
		return
	var cost: Dictionary = GameState.upgrade_cost(slot.level)
	var price := "%d" % int(cost.coins) + (Money.t("+%d狐") % int(cost.fox) if int(cost.fox) > 0 else "")
	var mats: Dictionary = Materials.upgrade_items(slot.level)  # (D223: the materials it takes, with what the storehouse has)
	var line: Array = []
	for id: Variant in mats:
		line.append([String(id), "%d/%d" % [game.count(StringName(String(id))), int(mats[id])]])
	b.amounts(line)
	b.action("star", tr("Upgrade to level %d") % (slot.level + 1), func() -> void: _upgrade(p, slot),
		game.coins >= int(cost.coins) and game.fox >= int(cost.fox) and Materials.has_all(game, mats), price, &"buy", 46.0)


func _upgrade(p: PlaceBase, slot: BuildingSlot) -> void:
	var r: BackendResult = await ask(&"upgrade", {"key": "%s:%s" % [p.place_id, slot.id], "level": slot.level,
		"max": slot.levels.size()})
	if r.accepted:
		hud.close_popups()  # (nothing in front of the light)
		p.set_building_level(slot.id, slot.level + 1)  # (the light moment plays here: after the accepted answer)
		hold_overlays(UpgradeEffect.SECONDS)
		hud.toast(tr("Upgraded!"))
		_sound(&"chime")


## A customer finished buying at a building (MarketVisitors): one of the three stores sells from its shelf; any other
## business earns a little.
## D405 (the owner 12 Dec: "when I am on the farm I don't see the coins change until I go back to the market, so I
## don't know if it is running; the coins should update wherever the player is"): while the market is not on screen
## its customers are not drawn, so a customer is counted here instead, about as often as the town's crowd comes: a
## stocked counter store chosen, one to three goods the prices suit taken from its shelf, each through the same "sell"
## request as a customer seen buying (the rules pay; the HUD's coins move at once).
const AWAY_SALE_EVERY: Vector2 = Vector2(4.0, 8.0)
var _away_sale_in: float = 6.0


## D416: what a customer can buy at a store now: a food stall's dishes its ingredients make (and any dish plated
## before), any other store's shelf.
func _menu_of(store: String) -> Array:
	var shelf: Dictionary = game.stock.get(store, {})
	var t: TownBuildingData = game.lot_type(StringName(store))
	if t == null or not StallKitchen.is_kitchen(game, t.id):
		return shelf.keys()
	var out: Array = []
	for d: RecipeData in StallKitchen.servable(game, store):
		out.append(String(d.output))
	var ing: Dictionary = StallKitchen.ingredients(game, t.id)
	for k: Variant in shelf:
		if not ing.has(String(k)) and not out.has(String(k)):
			out.append(String(k))
	return out


func _sell_while_away() -> void:
	if game.tutorial_active or game.market_always_open:
		return
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.layout == null:
		return
	var stores: Array[String] = []
	for store: Variant in game.stock.keys():
		var slot: BuildingSlot = market.layout.building(StringName(store))
		if slot != null and slot.in_menu and not (game.stock[store] as Dictionary).is_empty():
			stores.append(String(store))
	if stores.is_empty():
		return
	var store: String = stores[randi() % stores.size()]
	var sale_stores: Array = stores.filter(func(st: String) -> bool: return PriorityRules.draw(game, st) > 1.0)  # (D798)
	if not sale_stores.is_empty() and randf() < 0.65:
		store = sale_stores[randi() % sale_stores.size()]
	var picks: Array = PriorityRules.sale_first(game, _menu_of(store).filter(func(k: Variant) -> bool:
		return PriorityRules.sale_pct(game, String(k)) > 0 or randf() <= MarketRules.PRICE_BUY_CHANCE[MarketRules.price_setting(game, String(k)) + 1]))
	if picks.is_empty():
		game.tally("too_dear")
		return
	picks.shuffle()
	var here: PlaceBase = place()
	var night: bool = here.is_night() if here != null and here.lighting != null else false
	var take: int = 1 + (1 if randf() < 0.45 else 0) + (1 if randf() < 0.2 else 0)
	# (D614, the owner: the Sales tab full of "A visitor" with a blank face: sales while the player is away were nobody's;
	# now one of the town's customers who could come at this hour buys, as one walking in would)
	var buyer: CustomerProfile = market.visitors.pick_profile(night) if market.visitors != null else null
	var who: String = String(buyer.id) if buyer != null else ""
	var tier: int = int(buyer.tier.tier) if buyer != null and buyer.tier != null else 0
	var spend: float = buyer.tier.spend_multiplier if buyer != null and buyer.tier != null else 1.0
	for k: Variant in picks.slice(0, take):
		var one: BackendResult = await Backend.submit(BackendRequest.new(&"sell", {"store": store, "item": String(k), "night": night,
			"spend": spend, "who": who, "tier": tier}))
		if one.accepted:
			game.tally_in("sold_at", store)


## D830: a customer prayed at a temple: their donation into its box (the rules decide what), a little sign over it.
func customer_prayed(market: MarketBase, temple: String, profile: CustomerProfile, c: MarketCharacter) -> void:
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"temple_offer", {"temple": temple, "night": profile.night,
		"tier": int(profile.tier.tier) if profile.tier != null else 0}))
	if not r.accepted or c == null or not is_instance_valid(c) or places.current != &"market":
		return
	var pic: String = "kokorozuke" if r.data.has("kokoro") else "coin"
	market.float_pop(c.position + Vector3(0, 2.0, 0), pic, "+%d" % int(r.data.get("kokoro", r.data.get("coins", 0))))
	if r.data.has("item"):
		market.float_pop(c.position + Vector3(0.5, 2.4, 0), String(r.data.item), "+1")


func customer_bought(p: MarketBase, slot: BuildingSlot, profile: CustomerProfile, c: MarketCharacter) -> void:
	var night: bool = p.is_night()
	var spend: float = profile.tier.spend_multiplier if profile != null and profile.tier != null else 1.0
	var r: BackendResult
	if slot.in_menu:  # (served at the counter, D102: they pick one or two goods from the shelf, if the price suits them)
		var picks: Array = _menu_of(String(slot.id)).filter(func(k: Variant) -> bool:
			return PriorityRules.sale_pct(game, String(k)) > 0 or randf() <= MarketRules.PRICE_BUY_CHANCE[MarketRules.price_setting(game, String(k)) + 1])
		if picks.is_empty():
			p.float_text(c.position + Vector3(0, 1.6, 0), "…", Color(0.8, 0.8, 0.8))
			game.tally("too_dear")
			return
		var wanted: Array[String] = Demand.wanted(game.now())
		if picks.any(func(k: Variant) -> bool: return wanted.has(String(k))) and randf() < 0.8:  # (D221: what the weather calls for, first)
			picks.sort_custom(func(a: Variant, b: Variant) -> bool: return wanted.has(String(a)) and not wanted.has(String(b)))
		elif randf() < 0.7:  # (most take from the front shelf first: the setup card's order, D111)
			var order: Array = (game.setups.get(String(slot.id), {}) as Dictionary).get("order", [])
			picks.sort_custom(func(a: Variant, b: Variant) -> bool:
				var ia: int = order.find(String(a))
				var ib: int = order.find(String(b))
				return (ia if ia >= 0 else 99) < (ib if ib >= 0 else 99))
		else:
			picks.shuffle()
		var dish: String = String((p.visitors.walking[c] as Dictionary).get("meal_item", "")) \
				if p.visitors != null and p.visitors.walking.has(c) else ""
		picks = PriorityRules.sale_first(game, picks)  # (D757: what is on sale, first)
		if not dish.is_empty() and picks.has(dish):  # (D536: the dish a diner was seen eating is the one they pay for)
			picks.erase(dish)
			picks.push_front(dish)
		var paid_total: int = 0
		var first_item: String = ""
		var tips_total: int = 0
		var take: int = 1 + (1 if randf() < 0.45 else 0) + (1 if randf() < 0.2 else 0)  # (D224: one customer, often several goods)
		var off: int = PriorityRules.sale_pct(game, String(picks[0]))
		if off > 0 and randf() < off / 100.0:  # (D757: the more off, the more often one more of it)
			picks.insert(1, picks[0])
			take += 1
		for k: Variant in picks.slice(0, take):
			var one: BackendResult = await Backend.submit(BackendRequest.new(&"sell", {"store": String(slot.id), "item": String(k), "night": night,
				"spend": spend, "who": String(profile.id) if profile != null else "", "tier": int(profile.tier.tier) if profile != null and profile.tier != null else 0}))
			if one.accepted:
				r = one
				if first_item.is_empty():
					first_item = String(one.data.get("item", k))
				_show_drop(one)  # (D223)
				_sellers_act(String(slot.id), &"serve")  # (D413: the seller serves the customer)
				paid_total += int(one.data.paid)
				tips_total += int(one.data.get("kokorozuke", 0))
				game.tally_in("sold_at", String(slot.id))
		if r == null:
			return
		r.data["paid"] = paid_total
		r.data["kokorozuke"] = tips_total
		r.data["first_item"] = first_item
	else:
		var town := slot.get_meta(&"type") as TownBuildingData if slot.has_meta(&"type") else null
		r = await Backend.submit(BackendRequest.new(&"tip", {"night": night, "spend": spend, "level": slot.level,
			"town": String(town.id) if town != null else ""}))
	if r.accepted and is_instance_valid(c):
		_sound(&"coin")
		if slot.in_menu and p.visitors != null:  # (D534: used only once the sale went through)
			p.visitors.use_bought(c, slot, String(r.data.get("first_item", r.data.get("item", ""))))
		if audio != null and profile != null and randf() < 0.45:  # (D231: ありがとう！ or, for a wanted good, わあ、おいしそう！)
			var wanted_one: bool = slot.in_menu and Demand.is_wanted(game.now(), String(r.data.get("item", "")))
			audio.say(c, profile.character.id, "yum" if wanted_one else "thanks")
		var paid: int = int(r.data.paid)
		p.float_pop(c.position + Vector3(0, 1.7, 0), "coin", "+%d" % paid, Color(1.0, 0.9, 0.5))
		_fly_from(p, c.position + Vector3(0, 1.4, 0), "coin", "coin", 2)
		if int(r.data.get("kokorozuke", 0)) > 0:  # (D250: a tip of kokorozuke, told as a notification)
			_kokorozuke_tip(p, c, profile, int(r.data.kokorozuke))
	if r.accepted and profile != null and profile.tier != null and (profile.tier.tip_chance > 0.0 or profile.tier.gift_chance > 0.0):
		_customer_extras(p, profile, c)


## A customer gave up waiting in a place's line (D102): a sad face, counted for the report.
func customer_walked_away(p: MarketBase, store: String, c: MarketCharacter) -> void:
	p.float_text(c.position + Vector3(0, 1.7, 0), "…", Color(0.75, 0.8, 0.95))
	game.tally("walked_away")
	game.tally_in("walked_at", store)


## The player serves the first in a line (D102: stage 1, before sellers): clicking a waiting customer, or Serve.
func serve_line(p: MarketBase, store: String) -> void:
	if p == null or p.visitors == null:
		return
	var slot: BuildingSlot = p.layout.building(StringName(store)) if p.layout != null else null
	if not p.visitors.serve(store):
		var full: bool = slot != null and MarketVisitors.is_restaurant(slot)
		hud.toast(tr("Every seat is taken: wait for a table to free up.") if full else tr("Wait until the first customer reaches the counter."))
		return
	_sound(&"pop")


## A customer waiting in a line near this point: the store whose line it is ("" if none).
func _line_at(p: PlaceBase, point: Vector3) -> String:
	var market := p as MarketBase
	if market == null or market.visitors == null or point == Vector3.INF:
		return ""
	for store: Variant in market.visitors.queues:
		for c: Variant in market.visitors.queues[store]:
			var ch := c as MarketCharacter
			if ch != null and is_instance_valid(ch) and Vector2(ch.position.x - point.x, ch.position.z - point.z).length() < 0.8:
				return String(store)
	return ""


## A rare customer's tip and gift (D91): the rules roll them; shown over the customer.
func _customer_extras(p: MarketBase, profile: CustomerProfile, c: MarketCharacter) -> void:
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"customer_extras", {"who": String(profile.id)}))
	if not r.accepted or not is_instance_valid(c):
		return
	var name_text: String = tr(profile.character.display_name)
	if bool(r.data.get("blessing", false)):  # (a Mythic spirit's favour: D93)
		_sound(&"fanfare")
		hud.toast(tr("%s is so happy they bless your farm: crops grow faster and fish bite sooner until morning.") % name_text)
	if int(r.data.tip) > 0:
		_kokorozuke_tip(p, c, profile, int(r.data.tip))
	_rare_found(r.data.get("rare", {}), name_text, String(profile.id))
	var gift := String(r.data.gift)
	if gift.is_empty():
		return
	_sound(&"chime")
	c.play_action(&"wave")
	if gift == "kokorozuke":  # (D589: no notification, a pop over them)
		p.float_pop(c.position + Vector3(0, 2.4, 0), "kokorozuke", "+%d" % int(r.data.count), Color(1.0, 0.85, 0.4))
	elif gift.begins_with("seeds:"):
		var crop: ItemData = game.items.get(StringName(gift.trim_prefix("seeds:"))) as ItemData
		hud.toast(tr("%s leaves you a gift: %d %s seeds.") % [name_text, int(r.data.count), tr(crop.display_name) if crop != null else ""])
	else:
		var d: BuildPieceData = MarketGrid.piece_data(StringName(gift))
		hud.toast(tr("%s leaves you a rare gift: %s (in build mode, stored).") % [name_text, tr(d.display_name) if d != null else gift])


# --- the storehouse and the shop ------------------------------------------------------------------------------------

## D719 (the owner: "this notice, clicked, opens the storehouse at the exact section, scrolled to the item, blinking"):
## `tab` its section (0 All, 8 Seeds, 9 Decorations…), `highlight` the card's name.
func open_storehouse(tab: int = 0, highlight: String = "") -> void:
	guide("storehouse")
	var w := CatalogWindow.new()
	w.tab = tab
	w.highlight = highlight
	w.title = tr("Storehouse")  # (11 Dec: unlimited room: no count, no "make it bigger")
	w.info_for = open_info
	# D481 (the owner: "the storehouse should have more sections that fit the products, goods, items"): All, then each
	# kind on its own (crops, fruit, fish, the animals' goods, the workshops' goods, materials), seeds, decorations, Sell
	w.tabs = [["storehouse", tr("All"), _storehouse_goods],
		["daikon", tr("Crops"), func(win: CatalogWindow) -> void: _storehouse_kind(win, "crops")],
		["persimmon", tr("Fruit"), func(win: CatalogWindow) -> void: _storehouse_kind(win, "fruit")],
		["ayu", tr("Fish"), func(win: CatalogWindow) -> void: _storehouse_kind(win, "fish")],
		["egg", tr("Animal goods"), func(win: CatalogWindow) -> void: _storehouse_kind(win, "animal")],
		["shop", tr("Made goods"), func(win: CatalogWindow) -> void: _storehouse_kind(win, "made")],
		["wood", tr("Materials"), func(win: CatalogWindow) -> void: _storehouse_kind(win, "materials")],
		["net", tr("Creatures"), func(win: CatalogWindow) -> void: _storehouse_kind(win, "creatures")],
		["seed_bag", tr("Seeds"), _storehouse_seeds],
		["category_decor", tr("Decorations"), _storehouse_decor], ["coin", tr("Sell"), _store_sell]]  # (#26: selling is here now)
	open_window(w)


func _storehouse_goods(w: CatalogWindow) -> void:
	var any: bool = false
	for item: ItemData in _sorted_items(-1):
		if game.count(item.id) > 0:
			any = true
			w.card(String(item.id), tr(item.display_name), "×%d" % game.count(item.id), true, Callable())
	if not any:
		w.note(tr("Empty. Plant crops on the farm's fields, then make products in the workshops."))


## D481: which storehouse section a good is in.
func _storehouse_section(item: ItemData) -> String:
	# (D505, the owner: "why are animals among the materials?": the bugs and animals caught in the woods and on the
	# mountain have their own section)
	var pen_good: bool = false
	for pen: Variant in MarketRules.ANIMALS.values():
		if String((pen as Dictionary).get("product", "")) == String(item.id):
			pen_good = true
	for f: ForestFindData in MarketRules.all_finds():
		if not pen_good and f.item == item.id and String(f.group) in ["animal", "critter"]:
			return "creatures"
	match item.kind:
		ItemData.Kind.CROP:
			return "crops"
		ItemData.Kind.FRUIT:
			return "fruit"
		ItemData.Kind.FISH:
			return "fish"
		ItemData.Kind.MATERIAL:
			return "materials"
	for pen: Variant in MarketRules.ANIMALS.values():  # (what the pens give: eggs, milk, wool, honey)
		if String((pen as Dictionary).get("product", "")) == String(item.id):
			return "animal"
	return "made"


func _storehouse_kind(w: CatalogWindow, section: String) -> void:
	var any: bool = false
	for item: ItemData in _sorted_items(-1):
		if game.count(item.id) > 0 and _storehouse_section(item) == section:
			any = true
			w.card(String(item.id), tr(item.display_name), "×%d" % game.count(item.id), true, Callable())
	if not any:
		w.note(tr("Nothing of this kind in the storehouse yet."))


func _storehouse_seeds(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to take it in hand and use it")  # (D846)
	var any: bool = false
	for item: ItemData in _sorted_items(ItemData.Kind.CROP):
		var n: int = int(game.seeds.get(String(item.id), 0))
		if n > 0:
			any = true
			var crop: ItemData = item
			w.card(String(item.id), tr(item.display_name), tr("%d packets") % n, true, func() -> void:
				close_window()
				hold(String(crop.id)))
	for f: FarmItemData in game.farm_item_types.values():
		var k: int = int(game.farm_items.get(String(f.id), 0))
		if k > 0:
			any = true
			var it: FarmItemData = f
			w.card(f.icon, tr(f.display_name), "×%d" % k, true, func() -> void:
				close_window()
				hold(String(it.id)))
	if not any:
		w.note(tr("No seeds: Tama's farm store at the farm gate sells them."))
	else:
		w.note(tr("Click one to take it in hand."))


func _storehouse_decor(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to place it")  # (D846)
	var any: bool = false
	for key: String in game.decor_owned:
		var e: Dictionary = _entry_for_key(key)
		if e.is_empty():
			continue
		any = true
		w.card("catalog_" + String(e.id), tr(String(e.name)), "×%d" % int(game.decor_owned[key]), true, func() -> void:
			close_window()
			build.start_placing(e))
	for id: Variant in game.build_inventory:  # (the market's stored pieces: placed from build mode)
		var d: BuildPieceData = MarketGrid.piece_data(StringName(id))
		if d == null or int(game.build_inventory[id]) <= 0:
			continue
		any = true
		w.card(d.icon if Icons.best(d.icon) != null else "build", tr(d.display_name), "×%d" % int(game.build_inventory[id]), true, func() -> void:
			close_window()
			if place() is MarketBase and builder != null:
				if not builder.active:
					builder.toggle()
				builder._select(d))
	if not any:
		w.note(tr("No decorations stored."))


## D494 (the owner: "all the windows clear and professional"; the Shop was a panel of its own, with a red ribbon): the
## Shop is a window like the others: Stalls and Decorations as tabs, each thing a card (its picture, name, price or the
## level it opens at, its details).
func open_shop() -> void:
	var w := CatalogWindow.new()
	w.title = tr("Shop")
	w.head_extra = CoinsTag.make(game, 14)
	for pair: Array in [["stall", "shop", tr("Stalls")], ["decor", "category_decor", tr("Decorations")]]:
		var kind: String = pair[0]
		w.tabs.append([String(pair[1]), String(pair[2]), func(win: CatalogWindow) -> void:
			for e: Dictionary in catalog.entries:
				if String(e.kind) != kind:
					continue
				var entry: Dictionary = e
				var locked: bool = int(e.unlock) > game.level
				win.click_hint = tr("Click to buy")  # (D846)
				win.card("catalog_" + String(e.id), tr(String(e.name)),
					(tr("Level %d") % int(e.unlock)) if locked else Money.t("%d銭") % int(e.cost),
					not locked and game.coins >= int(e.cost), func() -> void: _buy(entry))])
	open_window(w)


static func entry_key(e: Dictionary) -> String:
	return String(e.model) if String(e.kind) == "decor" else "stall:" + String(e.id)


func _entry_for_key(key: String) -> Dictionary:
	for e: Dictionary in catalog.entries:
		if entry_key(e) == key:
			return e
	return {}


## Polish-03 #10 (the owner: "outside build mode, clicking an item in a shop only buys it into inventory; it never
## opens build mode"): bought, it waits in the storehouse; Build's Place… places it.
func _buy(e: Dictionary, n: int = 1, confirmed: bool = false) -> void:
	var r: BackendResult = await ask(&"buy_decor", {"model": entry_key(e), "cost": int(e.cost), "count": n, "confirmed": confirmed})
	if r.accepted:
		_sound(&"coin")
		hud.toast((tr("Bought ×%d: they wait in your storehouse. Place them with Build.") % n) if n > 1
			else tr("Bought: it waits in your storehouse. Place it with Build."))


## D901: a decoration bought several at once: how many (the shop's buy card), then bought.
func _ask_buy_decor(e: Dictionary) -> void:
	var key: String = entry_key(e)
	BuyPopup.ask(hud, {"icon": "catalog_" + String(e.id), "title": tr(String(e.name)), "owned": int(game.decor_owned.get(key, 0)),
		"price": int(e.cost), "coins": game.coins, "most": 99, "unit": Money.t(tr("%d銭 each")) % int(e.cost)},
		func(n: int) -> void: _buy(e, n, true))  # (the buy card was the question)


## Polish-03 #17–21 pictures: f3_factories, f3_pens (the new buildings in rows on the meadow), f3_plants (one of each
## new plant, bearing).
func _content_shot(name: String) -> void:
	places.switch_to(&"farm")
	await get_tree().create_timer(1.2).timeout
	var f := places.places[&"farm"] as FarmBase
	if f.has_method("set_hour"):
		f.set_hour(11.0)
	var ids: Array = []
	if name == "f3_factories":
		ids = ["jam_kitchen", "honey_press", "candle_workshop", "pickle_house", "soap_workshop", "dye_house", "loom", "charcoal_kiln", "craft_table"]
	elif name == "f3_pens":
		ids = ["duck_house", "bee_hives", "goat_shed", "sheep_fold", "rabbit_hutch"]
	for i: int in ids.size():
		var id: String = ids[i]
		game.farm_built[id] = true
		var row_z: float = 14.0 if name == "f3_factories" else -6.0
		game.place_edits(&"farm").buildings[id] = [-18.0 + (i % 5) * 6.5, row_z + (i / 5) * 7.0, 0.0]
		f.add_farm_building(id)
	if name == "f3_plants":
		var plants: Array = ["chestnut_tree", "yuzu_tree", "peach_tree", "sakura_tree", "tea_bush", "bamboo_grove", "banana_plant", "blueberry_bush",
			"kiku_bed", "ajisai_bush"]
		for i: int in plants.size():
			var at := Vector3(-14.0 + (i % 5) * 4.0, 0, 12.0 + (i / 5) * 4.5)
			var key: String = MarketRules.free_tree_key(at)
			game.orchard[key] = {"tree": plants[i], "planted_at": game.now() - 99999, "picked_at": 0}
			if i == 2:
				game.orchard[key]["care"] = "worms"  # (one waiting for its care: its sign over it)
		_show_orchard(f)
		f.camera.target_position = Vector3(-6.0, 0, 14.0)
		f.camera.target_zoom = 0.28
	else:
		f.camera.target_position = Vector3(-5.0, 0, 17.5 if name == "f3_factories" else -5.0)
		f.camera.target_zoom = 0.42 if name == "f3_factories" else 0.3


## Polish-03 pictures of the build mode: b3_farm_hold, b3_pill, b3_place, b3_shop, b3_confirm, b3_market_hold, b3_house.
func _build_shot(name: String) -> void:
	for n: Node in get_tree().root.find_children("BuildConfirm", "", true, false):
		n.queue_free()  # (each picture starts clean)
	close_window()
	if _interior != null and is_instance_valid(_interior):
		_interior.close()
	if build.active:
		await build.finish(false, false)
	if builder != null and builder.active:
		await builder.finish(false, false)
	game.coins = 5000
	game.level = 10
	game.guides_seen.append_array(["build_farm", "build_market"])
	var bench: Dictionary = {}
	for e: Dictionary in catalog.entries:
		if String(e.get("model", "")).ends_with("bench_wood_a.glb"):
			bench = e
	game.decor_owned[entry_key(bench)] = 3
	game.saplings["persimmon"] = 2
	if name == "b3_market_hold":
		places.switch_to(&"market")
		await get_tree().create_timer(1.2).timeout
		var m := places.places[&"market"] as MarketBase
		m.set_hour(11.0)
		game.build_inventory["decor_lantern_post"] = 2
		builder.toggle()
		close_window()
		builder._select(MarketGrid.piece_data(&"decor_lantern_post"))
		m.camera.target_position = Vector3(-6, 0, -20)
		m.camera.target_zoom = 0.2
		await get_tree().create_timer(1.0).timeout
		builder._mouse = get_viewport().get_visible_rect().size / 2.0
		get_viewport().warp_mouse(builder._mouse)
		return
	if name == "b5_market_move":  # (the owner, 12 Dec: a pre-placed lantern picked up: nothing left where it stood)
		places.switch_to(&"market")
		await get_tree().create_timer(1.2).timeout
		var mm := places.places[&"market"] as MarketBase
		mm.set_hour(11.0)
		var lantern: String = ""
		for p: Variant in game.market_pieces:
			if String(p.id) == "decor_lantern_post" and lantern.is_empty():
				lantern = String(p.uid)
		var ln: Node3D = mm.world.nodes.get(lantern) as Node3D
		if ln != null:
			mm.camera.target_position = ln.global_position
		mm.camera.target_zoom = 0.15
		builder.toggle()
		await get_tree().create_timer(1.0).timeout
		builder._choose(lantern)
		builder._on_action("move")
		builder._mouse = get_viewport().get_visible_rect().size * Vector2(0.62, 0.5)
		get_viewport().warp_mouse(builder._mouse)
		return
	if name == "b5_plate_genzo":  # (the owner, 12 Dec: "the name spills out of the NPC's background")
		places.switch_to(&"market")
		await get_tree().create_timer(1.2).timeout
		var mg := places.places[&"market"] as MarketBase
		mg.set_hour(11.0)
		game.build_inventory["vegetable_stall"] = 1
		var vd: BuildPieceData = MarketGrid.piece_data(&"vegetable_stall")
		var put: bool = false
		for y: int in range(26, 50):
			for x: int in range(12, 40):
				if not put and mg.world.grid.owned_cell(Vector2i(x, y)) and mg.world.grid.place_check(vd, Vector2i(x, y), 0, "", -1).why in [&"", &"no_path"]:
					put = (await ask(&"place_piece", {"id": "vegetable_stall", "x": x, "z": y, "turn": 0, "owned_only": true, "q": -1, "confirmed": true})).accepted
		mg.world.sync()
		var pr: CustomerProfile = null
		for q: CustomerProfile in mg.visitors.profiles:
			if q.character != null and String(q.character.id) == "c05_genzo":
				pr = q
		if pr != null:
			var ch: MarketCharacter = mg.visitors.spawn(pr)
			await get_tree().create_timer(0.6).timeout
			if ch != null and is_instance_valid(ch):
				ch.process_mode = Node.PROCESS_MODE_DISABLED
				mg.camera.target_position = ch.global_position
				var plate: RarityPlate = ch.get_node_or_null("RarityPlate") as RarityPlate
				if plate != null:
					print("SHOT plate words %.3f back %.3f text '%s' font %d" % [plate.label.get_aabb().size.x, (plate.back.mesh as QuadMesh).size.x, plate.label.text, plate.label.font_size])
					await get_tree().create_timer(1.2).timeout
					print("SHOT plate on screen at ", get_viewport().get_camera_3d().unproject_position(plate.global_position))
					print("SHOT plate parent scale ", plate.global_transform.basis.get_scale())
					var pf: Font = plate.label.font
					var fit: Array = RarityPlate.fit_text(plate.label.text, pf)
					print("SHOT measure: fit %.1fpx aabb %.1fpx string %.1fpx back %.1fpx; font %s base %s fallbacks %d" % [(fit[2] as Vector2).x,
						plate.label.get_aabb().size.x / RarityPlate.PIXEL_SIZE, pf.get_string_size(plate.label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, plate.label.font_size).x,
						(plate.back.mesh as QuadMesh).size.x / RarityPlate.PIXEL_SIZE, pf, (pf as FontVariation).base_font.resource_path if pf is FontVariation and (pf as FontVariation).base_font != null else "-",
						(pf as FontVariation).fallbacks.size() if pf is FontVariation else -1])
		mg.camera.target_zoom = 0.15
		return
	if name == "b5_stall_front":  # (the owner, 12 Dec: "what is this in front of every stall?")
		places.switch_to(&"market")
		await get_tree().create_timer(1.2).timeout
		var mf := places.places[&"market"] as MarketBase
		mf.set_hour(11.0)
		for slot: BuildingSlot in mf.layout.buildings:
			var pd: BuildPieceData = slot.get_meta(&"piece", null) as BuildPieceData
			if pd != null and String(pd.id) == "vegetable_stall":
				mf.camera.look_from_front(slot.position + slot.front() * 2.2, slot.front())
				print("SHOT stall at ", slot.position)
				break
		return
	if name == "b5_market_sell":  # (the owner, 12 Dec: Sell at once after "Sell it?")
		places.switch_to(&"market")
		await get_tree().create_timer(1.2).timeout
		var ms := places.places[&"market"] as MarketBase
		ms.set_hour(11.0)
		var lp: String = ""
		for p: Variant in game.market_pieces:
			if String(p.id) == "decor_lantern_post" and lp.is_empty():
				lp = String(p.uid)
		var lnode: Node3D = ms.world.nodes.get(lp) as Node3D
		if lnode != null:
			ms.camera.target_position = lnode.global_position
		ms.camera.target_zoom = 0.2
		builder.toggle()
		await get_tree().create_timer(1.0).timeout
		builder._choose(lp)
		builder._on_action("sell")
		return
	if name in ["b5_market_place", "b5_market_after", "b5_market_none"]:  # (the owner, 12 Dec: Place… with Owned first; the hand lets go)
		places.switch_to(&"market")
		await get_tree().create_timer(1.2).timeout
		var mk := places.places[&"market"] as MarketBase
		mk.set_hour(11.0)
		game.build_inventory["decor_lantern_post"] = 2
		mk.camera.target_position = Vector3(-6, 0, -20)
		mk.camera.target_zoom = 0.2
		builder.toggle()
		await get_tree().create_timer(1.0).timeout
		if name == "b5_market_place":
			builder.open_catalogue()
			return
		builder._select(MarketGrid.piece_data(&"decor_lantern_post"))
		builder._mouse = get_viewport().get_visible_rect().size * Vector2(0.3, 0.55)  # (on the grass)
		get_viewport().warp_mouse(builder._mouse)
		await get_tree().create_timer(0.3).timeout
		await builder._try_place(true)
		if name == "b5_market_none":  # (none left: red, "Buy one more")
			game.build_inventory["decor_lantern_post"] = 0
			builder._mouse = get_viewport().get_visible_rect().size * Vector2(0.22, 0.6)
			get_viewport().warp_mouse(builder._mouse)
		return
	places.switch_to(&"farm")
	await get_tree().create_timer(1.2).timeout
	var f := places.places[&"farm"] as PlaceBase
	if f.has_method("set_hour"):
		f.set_hour(11.0)
	f.camera.target_position = Vector3(4.0, 0, 6.0)
	f.camera.target_zoom = 0.2
	await get_tree().create_timer(0.8).timeout
	build.start()
	match name:
		"b3_farm_hold":
			build.start_placing(bench)
			get_viewport().warp_mouse(get_viewport().get_visible_rect().size / 2.0)
		"b3_pill":
			var best: int = -1
			var best_d: float = INF
			for i: int in f.layout.pieces.size():
				var pc: PlacePiece = f.layout.pieces[i]
				if i < f.piece_nodes.size() and f.piece_nodes[i] != null and build._storable(pc):
					var d: float = Vector2(pc.position.x - 4.0, pc.position.z - 6.0).length()
					if d < best_d:
						best_d = d
						best = i
			if best >= 0:
				f.camera.target_position = f.piece_nodes[best].position
				await get_tree().create_timer(0.8).timeout
				build._choose({"type": "piece", "index": best, "node": f.piece_nodes[best]})
		"b3_place":
			build.session.add_to_cart("sapling:persimmon", tr("Persimmon tree"), "persimmon", 60, 1)
			build.open_place()
		"b3_shop":
			build.open_shop(true)
		"b3_confirm":
			build.session.add_to_cart("decor:" + String(bench.model), tr(String(bench.name)), "catalog_" + String(bench.id), int(bench.cost), 2)
			build.session.add_to_cart("sapling:persimmon", tr("Persimmon tree"), "persimmon", 60, 1)
			build.ask_done()
		"b3_house":
			build.finish(false, false)
			open_farmhouse(f)
			await get_tree().create_timer(1.0).timeout
			var ids: Array = []
			for it: Variant in HouseRules.items(game):
				ids.append(String(it.id))
			_interior.start_build()  # (polish-04 #24: furniture is chosen in Build)
			if not ids.is_empty():
				_interior._choose(String(ids[0]))


# --- labels over things ------------------------------------------------------------------------------------------------

## D578: walking as the hero, third person (WalkMode).
var walk: WalkMode


func _process(delta: float) -> void:
	_mountain_hold_tick(delta)  # (D772)
	_wrap_tooltip()  # (D789)
	MarketCharacter.hidden_for_build = build.active or (builder != null and builder.active)  # (D575)
	_session_light()
	_update_hover(delta)
	_follow_held()
	_rock_luxury_ship()
	_expire_tick -= delta
	if _expire_tick <= 0.0:
		_expire_tick = 1.0
		_check_expired()
		_temple_markers()  # (D830)
		PlaceList.island_ship = IslandRules.ship(game)  # (D832)
		_sync_island_ship()
		_island_tick()
		_notify_tick()
		_plate_ready()
		_services_tick()
		_ships_tick()
		_close_armed = maxf(0.0, _close_armed - 1.0)
		_show_market()
		_watch_lines()
	if places.current != &"market":  # (D405: the market sells on while the player is elsewhere; the coins move)
		_away_sale_in -= delta
		if _away_sale_in <= 0.0:
			_away_sale_in = randf_range(AWAY_SALE_EVERY.x, AWAY_SALE_EVERY.y)
			_sell_while_away()
	_helper_tick -= delta
	if _helper_tick <= 0.0:
		_helper_tick = STAFF_ROUND / HELPER_PACE
		_helpers_round()
	_rest_tags_in -= delta
	if _rest_tags_in <= 0.0:
		_rest_tags_in = 0.25
		_show_rest_tags()
	_tick -= delta
	if _tick <= 0.0:
		_tick = STAFF_ROUND
		_check_day()
		_extras_tick()
		_staff_work()
		_season_swap()
		_weather_tips()
		_refill_orders()
		_helpers_restock()
		_move_in()
		_refill_requests()
		_shop_ask_tick()  # (D766)
		var market := places.places.get(&"market") as MarketBase
		if market != null and market.layout != null:
			game.atmosphere = market.atmosphere()
		_show_goals()
		_boat_sign()
	# D953 (the owner: "check the FPS, optimise, make the game smooth"): what the world shows (every plot, building,
	# animal, shop and asker's marker, the clock and the weather line) is drawn VIEW_HZ times a second, not every frame;
	# the markers' bounce alone moves every frame (_bounce_markers)
	_bounce_markers()
	_view_in -= delta
	if _view_in > 0.0:
		return
	_view_in = 1.0 / VIEW_HZ
	var p: PlaceBase = place()
	if p == null or p.layout == null:
		return
	if p.lighting != null:  # (the HUD's clock)
		var h: float = p.lighting.hour()
		# polish-03 #32 (the owner: "day and time in one row"): the market day, the part of the day and the time together
		var day: int = int(game.today.get("day", game.market_days)) + 1
		hud.set_clock("%s · %s · %s" % [tr("Day %d") % day, tr(GameClock.PERIOD_NAMES[GameClock.period_at(h)]),
			GameClock.clock_text(h * 60.0, GameLanguage.current())])
		var tip: String = Demand.tip(game.now(), func(id: String) -> String:  # (D221: the weather tips: what to prepare)
			var item: ItemData = game.items.get(StringName(id)) as ItemData
			return tr(item.display_name) if item != null else id)
		hud.set_weather(Weather.label(game.now()) + " · " + Weather.temperature_text(game.now()) + ("\n" + tip if not tip.is_empty() else ""))
		var mk := places.places.get(&"market") as MarketBase
		hud.set_customers(mk.visitors.walking.size() if mk != null and mk.visitors != null else 0)  # (polish-02 #19)
	if p is ForestBase:
		_show_orchard(p)  # (its gathering spots smaller while they grow back)
		if p.place_id == &"forest":  # (D1056: the gatherers at work there; D1058: the forest only, not the mountain or island)
			_show_forest_crew(p)
	if p is FarmBase:
		_board_marker(p)
	if p is FarmBase:
		_show_orchard(p)
		if not p.has_meta(&"land_shown"):
			p.set_meta(&"land_shown", true)
			_refresh_land(p)
		for i: int in p.layout.pieces.size():
			var piece: PlacePiece = p.layout.pieces[i]
			if (piece.kind != PlacePiece.Kind.FIELD and piece.kind != PlacePiece.Kind.PADDY) or i >= p.piece_nodes.size():
				continue
			var node: Node3D = p.piece_nodes[i]
			if node == null:
				continue
			if piece.kind == PlacePiece.Kind.FIELD and not node.has_meta(&"small_plot") and piece.model != null \
					and piece.model.resource_path.ends_with("field_plot_small.glb"):
				node.set_meta(&"small_plot", true)
			var g: float = MarketRules.growth(game, field_key(i))
			_show_tilled(node, not game.is_untilled(field_key(i)))
			_grow_cards(node, -1.0)  # (the plot's own placeholder cards stay hidden: the crop's art shows instead)
			_grow_crop(node, String(game.fields[field_key(i)].crop) if g >= 0.0 and game.fields.has(field_key(i)) else "", g,
				piece.kind == PlacePiece.Kind.PADDY)
			_marker(node, "", 1.3, "", false, true)  # (D138, the owner: no floating icon over a ripe crop: its art shows it)
		for slot: BuildingSlot in p.layout.buildings:
			var node: Node3D = p.building_nodes.get(slot.id) as Node3D
			if node == null:
				continue
			var prog: float = MarketRules.craft_progress(game, String(slot.id))
			var made := ""
			if prog >= 1.0:
				var recipe: RecipeData = game.recipes.get(StringName(game.crafting[String(slot.id)].recipe)) as RecipeData
				made = output_icon(recipe) if recipe != null else ""
			if made.is_empty() and String(slot.id) == "fish_pond":  # (polish-01 item 12: a ready fish shows over the pond)
				var fish: Array = MarketRules.pen(game, "fish_pond")
				for i: int in fish.size():
					if MarketRules.animal_state(game, "fish_pond", i) == "ready":
						made = MarketRules.animal_product(game, "fish_pond", i)
						break
			_marker(node, made, 3.6 if String(slot.id) != "fish_pond" else 2.0, "", false, true)
			# D1014 (the owner: "light glowing to all the factories and animal pens"): goods ready to collect, an
			# animal's product ready: the ripe crops' twinkling stars over it too
			var base_id: String = MarketRules.base_of(String(slot.id))
			var pen_ready: bool = false
			if MarketRules.ANIMALS.has(base_id) and base_id != "fish_pond":
				for ai: int in MarketRules.pen(game, String(slot.id)).size():
					pen_ready = pen_ready or MarketRules.animal_state(game, String(slot.id), ai) == "ready"
			_ready_sparkle(node, not made.is_empty() or pen_ready)
		var fb := p as FarmBase
		if fb != null and fb.life != null:  # (each animal: what it wants when hungry, its product when ready: D97)
			for id: String in MarketRules.ANIMALS:
				var list: Array = MarketRules.pen(game, id)
				for i: int in list.size():
					var c: Node3D = fb.life.animal(id, i)
					if c == null:
						continue
					var st: String = MarketRules.animal_state(game, id, i)
					var icon: String = MarketRules.animal_product(game, id, i) if st == "ready" else (String(MarketRules.ANIMALS[id].feed) if st == "hungry" else "")
					_marker(c, icon, 1.4 if id == "cow_barn" else 0.9, "", false, st == "ready")
					var mark: Sprite3D = _labels.get(c) as Sprite3D
					if mark != null and mark.visible:
						mark.pixel_size *= 0.5  # (small over each animal: the pen stays readable)
			# D1051 (the owner: "they say they're hungry, or want a pat, when the cooldown is ready"): over each pet, the
			# food it would eat when it may be fed, else a heart when it may be petted
			var pets_here: Dictionary = _pet_nodes(fb)
			var food_now: String = _pet_food()
			for pid: Variant in pets_here:
				var pn := pets_here[pid] as Node3D
				if pn == null or not is_instance_valid(pn):
					continue
				var wants: String = (food_now if not food_now.is_empty() else "seed_bag") if MarketRules.pet_feed_left(game, String(pid)) <= 0 \
					else ("heart" if MarketRules.pet_pat_left(game, String(pid)) <= 0 else "")
				_marker(pn, wants, 0.9, "", false, true)
				var pmark: Sprite3D = _labels.get(pn) as Sprite3D
				if pmark != null and pmark.visible:
					pmark.pixel_size *= 0.5
	elif p is MarketBase:  # (the forest has no stores or people: polish-01 item 26)
		_town_hall_marker(p)  # (D1057)
		for slot: BuildingSlot in p.layout.buildings:
			if not slot.in_menu:
				continue
			var node: Node3D = p.building_nodes.get(slot.id) as Node3D
			if node != null:  # (an empty shelf: a small glowing shop line over the signboard, with a red 0)
				if not node.has_meta(&"marker_top"):  # (over the roof: the sign hangs at the front now, D117)
					node.set_meta(&"marker_top", maxf(3.8, PlaceBase._size_of(node).y + 0.5))
				var top: float = float(node.get_meta(&"marker_top"))
				StockDisplay.show(node, float(game.stock_total(slot.id)) / maxf(1.0, float(_planned_total(slot))))
				if node.get_node_or_null("StallDressing") == null:  # (lanterns and a menu board: D109)
					var dress := StallDressing.new()
					dress.name = "StallDressing"
					dress.slot = slot
					dress.market = p as MarketBase
					node.add_child(dress)
				var bar := node.get_node_or_null("SaleBar") as SaleBar  # (D269: the sale under way, the line, who left)
				if bar == null:
					bar = SaleBar.new()
					node.add_child(bar)
					bar.position = Vector3(0, top + 0.9, 0)
				_show_seats(p as MarketBase, slot, node)
				var mv: MarketVisitors = (p as MarketBase).visitors if p is MarketBase else null
				if mv != null:
					bar.show_state(mv.sale_progress(String(slot.id)), mv.line_length(String(slot.id)),
						int((game.today.get("walked_at", {}) as Dictionary).get(String(slot.id), 0)))
				if game.stock_total(slot.id) == 0:
					_marker(node, "shop", top, "0", true)
				else:  # (D224: places serve themselves: no "serve" marker)
					_marker(node, "", top, "0", true)
		var market := p as MarketBase
		_show_sellers(market)
		_show_takers(market)  # (D421)
		var asking: Array = []
		for who: Variant in game.offers:  # (a customer with an order: the order bubble over their head)
			var oc := market.present_ids.get(StringName(who)) as Node3D
			if oc != null and is_instance_valid(oc) and oc.visible:
				asking.append(oc)
				_marker(oc, "orders", 1.85, str((game.offers[who].items as Dictionary).size()))
				_half_marker(oc)
		if not game.shop_ask.is_empty():  # (D766: the Import shop's asker: the good over their head)
			var spr: CustomerProfile = _profile(String(game.shop_ask.who))
			var sc := market.present_ids.get(spr.character.id if spr != null else StringName(String(game.shop_ask.who))) as Node3D
			if sc != null and is_instance_valid(sc) and sc.visible:
				asking.append(sc)
				_marker(sc, String(game.shop_ask.item), 1.75, "")
				_half_marker(sc)
		for who: Variant in game.requests:  # (a resident's wish: its picture over their head)
			var c := market.present_ids.get(StringName(who)) as Node3D
			if c != null and is_instance_valid(c) and c.visible:
				asking.append(c)
				_marker(c, String(game.requests[who].item), 1.75, "")
				_half_marker(c)
		for c: Variant in _asking:  # (a freed one is skipped: a typed loop errs on it)
			if is_instance_valid(c) and not asking.has(c):
				_marker(c as Node3D, "", 0.0, "")
		_asking = asking


## D953: when the Menu's dots and the achievements were last looked at, and whether something happened since.
var _menu_dirty: bool = true
var _menu_at: float = -100.0
var _ach_dirty: bool = true
var _ach_at: float = -100.0


## D953: the world's markers are refreshed VIEW_HZ times a second; their bounce every frame.
const VIEW_HZ: float = 15.0
var _view_in: float = 0.0


func _bounce_markers() -> void:
	var y: float = 0.12 * absf(sin(Time.get_ticks_msec() / 260.0))
	var dead: Array = []
	for k: Variant in _labels:
		var sp: Variant = _labels[k]
		if not is_instance_valid(sp) or not is_instance_valid(k):
			dead.append(k)  # (its node is gone: dropped, so the list never grows over a session)
			continue
		var sprite := sp as Sprite3D
		if sprite == null or not sprite.visible or not sprite.has_meta(&"base_h"):
			continue
		sprite.position.y = float(sprite.get_meta(&"base_h")) + y
	for k: Variant in dead:
		_labels.erase(k)


## D218 (the owner: "the text and the icons are a fixed size when zooming in and out; make them one size: smaller when
## zoomed out"): markers, badges and signs are a size in the world, the size they had on screen at the camera's usual
## distance (this many metres: zoom 0.4 between 8 and 80 m).
const MARKER_AT: float = 36.8


## A picture over a field or a building (bouncing: something to do there), or none when `icon_id` is empty; `badge`
## a small red number beside it. Fades out far from the camera.
## `keep_far`: a "ready" marker (a crop to harvest, goods made, fruit to pick) stays at any zoom (the owner, 8 Dec: "when
## zoomed out the ready-to-harvest icon is not visible").
func _marker(node: Node3D, icon_id: String, height: float, badge: String, line_only: bool = false, keep_far: bool = false) -> void:
	var sprite: Sprite3D = _labels.get(node) as Sprite3D
	if sprite == null or not is_instance_valid(sprite):
		sprite = Sprite3D.new()
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.fixed_size = false  # (D218: one size in the world: smaller on screen as the camera zooms out)
		sprite.pixel_size = 0.00028 * MARKER_AT
		sprite.no_depth_test = true
		sprite.render_priority = 2
		var tag := Label3D.new()
		tag.name = "Badge"
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.fixed_size = false
		tag.pixel_size = BADGE_PIXEL * MARKER_AT
		tag.font_size = 22
		tag.outline_size = 7
		tag.modulate = Color(1, 0.95, 0.9)
		tag.outline_modulate = UiStyle.VERMILION
		tag.no_depth_test = true
		tag.render_priority = 3
		tag.position = Vector3(0.0, -0.0, 0.0)
		tag.offset = Vector2(26, -16)
		sprite.add_child(tag)
		node.add_child(sprite)
		_labels[node] = sprite
	if icon_id.is_empty() or (photo != null and is_instance_valid(photo)) or (front != null and is_instance_valid(front)):
		sprite.visible = false
		return
	var as_line: bool = line_only or Icons.is_line(icon_id)
	sprite.texture = Icons.line_texture(icon_id) if as_line else Icons.best(icon_id)
	sprite.pixel_size = (0.00028 if as_line else 0.0001) * MARKER_AT  # (the full art is 256 px, the line icons 128; smaller: D106, D209)
	sprite.modulate = Color("fff1d6") if as_line else Color.WHITE  # (full art in its own colours: D87)
	sprite.set_meta(&"base_h", height)  # (D953: its bounce, every frame, in _bounce_markers)
	sprite.position = Vector3(0, height + 0.12 * absf(sin(Time.get_ticks_msec() / 260.0)), 0)
	(sprite.get_node("Badge") as Label3D).text = badge
	_tuck_badge(sprite)
	var p: PlaceBase = place()
	var far: float = 0.0
	var cam: Camera3D = p.get_viewport().get_camera_3d() if p != null and p.is_inside_tree() else null
	if cam != null and not keep_far and node.is_inside_tree():
		far = smoothstep(LABEL_NEAR, LABEL_FAR, cam.global_position.distance_to(node.global_position))
	sprite.modulate.a = 1.0 - far
	sprite.visible = sprite.texture != null and far < 0.99


## Polish-02 #48 (the owner: "the number sits too far from its icon"): the number is a small corner badge tucked on
## the picture's top-right corner, wherever the picture's size (full art, line icon, half size over a person).
const BADGE_PIXEL: float = 0.00042


func _tuck_badge(sprite: Sprite3D) -> void:
	var tag := sprite.get_node_or_null("Badge") as Label3D
	if tag == null or sprite.texture == null:
		return
	var half: Vector2 = sprite.texture.get_size() * sprite.pixel_size * 0.5  # (the picture's half size in metres)
	tag.pixel_size = BADGE_PIXEL * MARKER_AT * (0.8 if half.x < 0.3 else 1.0)
	tag.offset = Vector2(half.x * 0.72, half.y * 0.62) / tag.pixel_size  # (Label3D offsets are its own pixels; up is +y)


## Polish-01 item 2 (the owner: "the icon over an NPC's head: 50% smaller"): the marker over a person at half size.
func _half_marker(node: Node3D) -> void:
	var mark := _labels.get(node) as Sprite3D
	if mark != null and mark.visible:
		mark.pixel_size *= 0.5
		_tuck_badge(mark)  # (polish-02 #48: still on the smaller picture's corner)


## A field's crop in its own art (D106): sprouts, the young plant, ripe (assets/models/crops/<crop>_s<n>.glb); a
## paddy's rice its own. A stage that changes pops in.
const CROP_DIR: String = "res://assets/models/crops/"
var _crop_shown: Dictionary = {}  # field node -> [key, instance]


## A crop's stage models are drawn for the old big bed (2.9 x 1.9 m); on Hibi Town's small plots (D135) they shrink.
const CROP_ON_SMALL_PLOT: Vector3 = Vector3(0.62, 0.72, 0.72)
## Polish-01 item 20: the paddy was rebuilt at 76%; its rice with it.
const PADDY_SHRINK: Vector3 = Vector3(0.76, 0.85, 0.76)


## D138, Hibi Town's crop art: each field plot holds four plants painted in its style (tools/paint/crops), standing up to
## face the camera, lit by the world's light and casting their own shadows, in its four stages.
const CROP_ART: String = "res://assets/textures/crops/"
const CROP_SPOTS: Array[Vector2] = [Vector2(0.0, 0.0)]  # (D154: one plant filling its small plot, like Hibi Town's)
const CROP_PLANT_HEIGHT: float = 1.75  # (metres for a normal frame; tall crops are 4/3 of it)
var _crop_tex: Dictionary = {}


static func crop_stage(g: float) -> int:
	return 0 if g < 0.25 else (1 if g < 0.6 else (2 if g < 1.0 else 3))


func _crop_texture(crop: String, stage: int) -> Texture2D:
	var path: String = "%s%s_%d.png" % [CROP_ART, crop, stage]
	if not _crop_tex.has(path):
		_crop_tex[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _crop_tex[path]


## D139 (the owner: "it looks 2D, make it 3D"): the plot's four plants in 3D (tools/blender/crop_plants.py, the
## paintings' four stages modelled: curved thick leaves, round fruit, light painted in), each turned its own way.
const CROP_3D: String = "res://assets/models/crops3d/"
const CROP_3D_SCALE: float = 2.3
## Each crop sized to fill its plot about evenly (D154): the small ones up, the cabbage a little down.
const CROP_FILL: Dictionary = {"soybeans": 1.45, "azuki": 1.45, "sesame": 1.3, "sweet_potato": 1.4, "strawberry": 1.25,
	"tea_leaves": 1.1, "cabbage": 0.85, "kabocha": 1.05}
var _crop_scenes: Dictionary = {}


func _crop_scene(crop: String, stage: int) -> PackedScene:
	var path: String = "%s%s_%d.glb" % [CROP_3D, crop, stage]
	if not _crop_scenes.has(path):
		_crop_scenes[path] = load(path) as PackedScene if ResourceLoader.exists(path) else null
	return _crop_scenes[path]


## D1014: the ripe crops' twinkling stars (RipeSparkle, D141) over a tree, a bush, a flower bed, a workshop or a pen
## while what it gives is ready; made once, sized to the thing (over its top, as wide as it is), then shown or hidden.
func _ready_sparkle(node: Node3D, on: bool) -> void:
	var sp := node.get_node_or_null("ReadySparkle") as Node3D
	if not on:
		if sp != null:
			sp.visible = false
		return
	if sp == null:
		var size: Vector3 = PlaceBase._size_of(node)
		if size.y < 0.4:
			return  # (its model not in yet: sized on the next turn)
		sp = RipeSparkle.new()
		sp.name = "ReadySparkle"
		var k: float = clampf(maxf(size.x, size.z) / 1.4, 1.0, 4.0)
		sp.scale = Vector3.ONE * k
		sp.position = Vector3(0, maxf(0.0, size.y - 0.9 * k), 0)  # (the stars just over its top)
		node.add_child(sp)
	sp.visible = true


## D153: a paddy's rice clumps (3 rows of 4) in the new crops' style.
const PADDY_SPOTS: Array[Vector2] = [Vector2(-1.05, -0.62), Vector2(-0.35, -0.62), Vector2(0.35, -0.62), Vector2(1.05, -0.62),
	Vector2(-1.05, 0.0), Vector2(-0.35, 0.0), Vector2(0.35, 0.0), Vector2(1.05, 0.0),
	Vector2(-1.05, 0.62), Vector2(-0.35, 0.62), Vector2(0.35, 0.62), Vector2(1.05, 0.62)]


func _grow_3d(node: Node3D, crop: String, g: float, paddy: bool = false) -> bool:
	var holder := node.get_node_or_null("Plants3D") as Node3D
	if crop.is_empty() or g < 0.0:
		if holder != null:
			holder.visible = false
		var gone := node.get_node_or_null("RipeSparkle") as Node3D
		if gone != null:
			gone.visible = false
		return true
	var stage: int = crop_stage(g)
	var scene: PackedScene = _crop_scene(crop, stage)
	if scene == null:
		return false
	var key: String = "%s_%d" % [crop, stage]
	if holder == null:
		holder = Node3D.new()
		holder.name = "Plants3D"
		node.add_child(holder)
	holder.visible = true
	var sparkle := node.get_node_or_null("RipeSparkle") as RipeSparkle  # (D141: ripe, it twinkles, like Hibi Town)
	if stage == 3 and sparkle == null:
		sparkle = RipeSparkle.new()
		sparkle.name = "RipeSparkle"
		node.add_child(sparkle)
	if sparkle != null:
		sparkle.visible = stage == 3
	if String(holder.get_meta(&"shown", "")) == key:
		return true
	var grew: bool = not String(holder.get_meta(&"shown", "")).is_empty()
	holder.set_meta(&"shown", key)
	for c: Node in holder.get_children():
		c.queue_free()
	var spots: Array[Vector2] = PADDY_SPOTS if paddy else CROP_SPOTS
	for i: int in spots.size():
		var plant: Node3D = scene.instantiate()
		var at: Vector2 = spots[i] + (Vector2(randf_range(-0.05, 0.05), randf_range(-0.04, 0.04)) if paddy else Vector2.ZERO)
		plant.position = Vector3(at.x, 0.1 if paddy else 0.16, at.y)
		plant.rotation.y = randf_range(0.0, TAU)
		plant.scale = Vector3.ONE * (1.5 if paddy else CROP_3D_SCALE * float(CROP_FILL.get(crop, 1.0))) * randf_range(0.94, 1.06)
		holder.add_child(plant)
		ToonMaterials.apply(plant)
	if grew:  # (a new stage: it pops up a little)
		holder.scale = Vector3(1, 0.6, 1)
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(holder, ^"scale", Vector3.ONE, 0.45)
	return true


## The plot's painted plants (made once, their picture swapped as the crop grows); false if the crop has no art.
func _grow_painted(node: Node3D, crop: String, g: float) -> bool:
	if _grow_3d(node, crop, g):  # (3D first, D139; the paintings stay for a crop without a model)
		var flat := node.get_node_or_null("Plants") as Node3D
		if flat != null:
			flat.visible = false
		return true
	var holder := node.get_node_or_null("Plants") as Node3D
	if crop.is_empty() or g < 0.0:
		if holder != null:
			holder.visible = false
		return true
	var stage: int = crop_stage(g)
	var tex: Texture2D = _crop_texture(crop, stage)
	if tex == null:
		if holder != null:
			holder.visible = false
		return false
	var key: String = "%s_%d" % [crop, stage]
	if holder == null:
		holder = Node3D.new()
		holder.name = "Plants"
		node.add_child(holder)
		for i: int in CROP_SPOTS.size():
			var sp := Sprite3D.new()
			sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			sp.shaded = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var at: Vector2 = CROP_SPOTS[i] + Vector2(randf_range(-0.05, 0.05), randf_range(-0.04, 0.04))
			sp.position = Vector3(at.x, 0.17, at.y)
			sp.flip_h = i % 2 == 1
			sp.modulate = Color(1.12, 1.12, 1.08)  # (lit like the soil beside it: an upright card catches less sun)
			holder.add_child(sp)
	holder.visible = true
	if String(holder.get_meta(&"shown", "")) == key:
		return true
	var grew: bool = not String(holder.get_meta(&"shown", "")).is_empty()
	holder.set_meta(&"shown", key)
	var tall: bool = tex.get_height() > tex.get_width() * 1.75
	for c: Node in holder.get_children():
		var sp := c as Sprite3D
		sp.texture = tex
		sp.pixel_size = CROP_PLANT_HEIGHT * (4.0 / 3.0 if tall else 1.0) / float(tex.get_height())
		sp.offset = Vector2(0, tex.get_height() * 0.5 - tex.get_height() * (4.0 / (64.0 if tall else 48.0)))  # (its soil line on the bed)
	if grew:  # (a new stage: it pops up a little)
		holder.scale = Vector3(1, 0.6, 1)
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(holder, ^"scale", Vector3.ONE, 0.45)
	return true


func _grow_crop(node: Node3D, crop: String, g: float, paddy: bool) -> void:
	if paddy and _grow_3d(node, crop, g, true):  # (D153: the paddies' rice in the new style)
		var old_p: Array = _crop_shown.get(node, ["", null])
		if old_p[1] != null and is_instance_valid(old_p[1]):
			(old_p[1] as Node3D).queue_free()
		_crop_shown.erase(node)
		return
	if not paddy and _grow_painted(node, crop, g):  # (D138: painted plants; a crop without art keeps its 3D stages)
		var old: Array = _crop_shown.get(node, ["", null])
		if old[1] != null and is_instance_valid(old[1]):
			(old[1] as Node3D).queue_free()
		_crop_shown.erase(node)
		return
	var key: String = ""
	if not crop.is_empty() and g >= 0.0:
		var stage: int = 1 if g < 0.34 else (2 if g < 1.0 else 3)
		key = "%s_s%d" % ["rice_paddy" if paddy else crop, stage]
	var shown: Array = _crop_shown.get(node, ["", null])
	if String(shown[0]) == key:
		return
	if shown[1] != null and is_instance_valid(shown[1]):
		(shown[1] as Node3D).queue_free()
	var inst: Node3D = null
	var path: String = CROP_DIR + key + ".glb"
	if not key.is_empty() and ResourceLoader.exists(path):
		inst = (load(path) as PackedScene).instantiate()
		ToonMaterials.apply(inst)
		node.add_child(inst)
		var fit: Vector3 = CROP_ON_SMALL_PLOT if not paddy and node.has_meta(&"small_plot") else (PADDY_SHRINK if paddy else Vector3.ONE)
		inst.scale = fit
		if not String(shown[0]).is_empty():  # (a new stage: it pops up a little)
			inst.scale = fit * Vector3(1, 0.6, 1)
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(inst, ^"scale", fit, 0.45)
	_crop_shown[node] = [key, inst]


## A plot's ridges show when it is tilled; bare soil after a harvest is flat (D136).
func _show_tilled(node: Node3D, tilled: bool) -> void:
	if node.has_meta(&"tilled") and bool(node.get_meta(&"tilled")) == tilled:  # (D185: always set the first time: the crust starts shown)
		return
	node.set_meta(&"tilled", tilled)
	for c: Node in node.find_children("Ridge*", "MeshInstance3D", true, false):
		(c as Node3D).visible = tilled
	for c: Node in node.find_children("Untilled*", "MeshInstance3D", true, false):  # (D185: the hard dry crust, until it is tilled)
		(c as Node3D).visible = not tilled


## The crop cards in a field grow with the crop (hidden when empty).
func _grow_cards(node: Node3D, g: float) -> void:
	if not _crop_cards.has(node):
		var cards: Array[Node3D] = []
		for c: Node in node.find_children("*", "Node3D", true, false):
			var n := String(c.name)
			if (n.begins_with("Daikon") or n.begins_with("Rice")) and c is MeshInstance3D:
				cards.append(c as Node3D)
			elif c is MeshInstance3D and (n.begins_with("Can") or n.begins_with("Spout") or n.begins_with("Hoe")):
				(c as Node3D).visible = false  # (a can and a hoe on every plot read as clutter from above: D106)
		_crop_cards[node] = cards
	for c: Node3D in _crop_cards[node]:
		c.visible = g >= 0.0
		if g >= 0.0:
			var s: float = lerpf(0.25, 1.0, g)
			c.scale = Vector3(s, s, s)


# --- helpers -----------------------------------------------------------------------------------------------------------

func _sorted_items(kind: int) -> Array[ItemData]:
	var out: Array[ItemData] = []
	for item: ItemData in game.items.values():
		if kind < 0 or int(item.kind) == kind:
			out.append(item)
	out.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		return a.unlock_level < b.unlock_level if a.unlock_level != b.unlock_level else a.price < b.price)
	return out


func _recipes_for(ws: String) -> Array[RecipeData]:
	var out: Array[RecipeData] = []
	ws = MarketRules.base_of(ws)  # (D510: a copy makes its base's recipes)
	for r: RecipeData in game.recipes.values():
		if String(r.workshop) == ws:
			out.append(r)
	out.sort_custom(func(a: RecipeData, b: RecipeData) -> bool: return a.unlock_level < b.unlock_level)
	return out


static func _time(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]


# --- customers' orders (game-flow.md v3 section 3) --------------------------------------------------------------------

var _expire_tick: float = 1.0


## A customer with an order near where the player clicked, "" if none.
func _offer_at(p: PlaceBase, point: Vector3) -> String:
	var market := p as MarketBase
	if market == null or point == Vector3.INF:
		return ""
	var nodes: Dictionary = {}
	for who: Variant in game.offers:
		nodes[who] = market.present_ids.get(StringName(who))
	return _id_under(nodes)


func _who_name(who: String) -> String:
	var pr: CustomerProfile = _profile(who)
	return tr(pr.character.display_name) if pr != null else who


## The order bubble beside the customer: the goods (have / need), the reward, the time it allows; Take or Not today.
func open_offer(p: PlaceBase, who: String) -> void:
	request_opened.emit(who)
	var c := (p as MarketBase).present_ids.get(StringName(who)) as Node3D
	hud.bubble.open(c.position + Vector3(0, 2.6, 0), p.camera, func(b: ActionBubble) -> void:
		var offer: Dictionary = game.offers.get(who, {})
		if offer.is_empty():
			b.header("heart", _who_name(who))
			return
		var tier_names: Array[String] = ["", tr("Uncommon"), tr("Rare"), tr("Epic"), tr("Mythic"), tr("Legendary")]
		var tier_word: String = tier_names[clampi(int(offer.tier), 0, 5)]
		b.header("orders", _who_name(who) + ("  · " + tier_word if not tier_word.is_empty() else ""))
		var goods: Array = []
		for id: Variant in offer.items:
			var have: int = game.count(StringName(id))
			var need: int = int(offer.items[id])
			goods.append([String(id), "%d/%d" % [have, need], UiStyle.GOOD if have >= need else UiStyle.MUTED])
		b.amounts(goods, 44.0)
		var reward: Array = [["coin", "+%d" % int(offer.coins)], ["star", "+%d" % int(offer.xp)], ["heart", "+1"]]
		if int(offer.fox) > 0:
			reward.insert(1, ["kokorozuke", "+%d" % int(offer.fox)])
		b.amounts(reward)
		var secs: int = int(offer.seconds) * (2 if OrderRules.relaxed() else 1)
		b.amounts([["clock", OrderRings.time_text(secs)]])
		var full: bool = (game.rules as MarketRules).player_orders() >= MarketRules.order_room(game)
		b.action("check", tr("Take") if not full else tr("All order slots are full: deliver one first."), func() -> void: _take(who), not full, "", &"primary")
		b.action("close", tr("Not today"), func() -> void: _decline(who)))


func _take(who: String) -> void:
	var r: BackendResult = await ask(&"take_order", {"who": who})
	if not r.accepted:
		return
	hud.bubble.close()
	_sound(&"bell")
	hud.toast(tr("Order taken: %s. Deliver it before the ring runs out.") % _who_name(who))
	var c := _character(who)
	if c != null:
		c.play_action(&"wave")


func _decline(who: String) -> void:
	var r: BackendResult = await ask(&"decline_order", {"who": who})
	if not r.accepted:
		return
	hud.bubble.close()
	var c := _character(who)
	if c != null:  # (no harm done: they smile and shop as they were)
		c.play_action(&"laugh")


func _character(who: String) -> MarketCharacter:
	var market := places.places.get(&"market") as MarketBase
	var c := market.present_ids.get(StringName(who)) as MarketCharacter if market != null else null
	return c if c != null and is_instance_valid(c) else null


## D447: what an upgrade takes from the storehouse: each thing's picture, have / need (red while short), clickable for
## where it comes from.
func _mats_row(items: Dictionary) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 14)
	for id: Variant in items:
		var have: int = game.count(StringName(String(id)))
		var need: int = int(items[id])
		row.add_child(_good_link(Icons.amount(String(id), "%d/%d" % [have, need], 30.0, UiStyle.GOOD if have >= need else UiStyle.ERROR, true), String(id)))
	return row


## D443 (the owner 13 Dec: "clicking a good tells where it is made"): an order's good opens its details (where it is
## made or grown, from what, how long) when clicked; the hand cursor and a tooltip say so.
func _good_link(c: Control, id: String) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.tooltip_text = tr("Where it is made")
	for k: Node in c.find_children("*", "Control", true, false):
		(k as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	c.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			open_info(id))
	return c


## A taken order in the orders window: the customer, the goods (have / need), the time left, the reward, Deliver.
func _taken_row(o: Dictionary) -> Control:
	var who := String(o.who)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	var face := TextureRect.new()
	var pic := "res://assets/textures/portraits/%s.png" % who
	face.texture = load(pic) as Texture2D if ResourceLoader.exists(pic) else null
	face.custom_minimum_size = Vector2(44, 44)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(face)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	col.custom_minimum_size = Vector2(120, 0)
	col.add_child(UiStyle.label(_who_name(who), 10, UiStyle.TITLE))
	var left: float = OrderRules.time_left(o, game.now())
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(110, 8)
	bar.max_value = 1.0
	bar.value = left
	bar.show_percentage = false
	bar.modulate = OrderRings.ring_colour(left)
	col.add_child(bar)
	# (D729, the owner: "make this look better, more logical"): the time left with its clock
	col.add_child(Icons.amount("clock", OrderRings.time_text(int(o.ends) - game.now()), 18.0, OrderRings.ring_colour(left)))
	row.add_child(col)
	# (D430, the owner's picture: the row ran off the screen once Cancel was added: the goods wrap three to a line,
	# the reward and the Change / Cancel buttons are stacked)
	var mid := VBoxContainer.new()  # (D729: the goods, then one line: ready, or what is still missing)
	mid.add_theme_constant_override(&"separation", 4)
	var goods := GridContainer.new()
	goods.columns = 3  # (D828: with a Fill under each good (D816) four ran past the window)
	goods.add_theme_constant_override(&"h_separation", 10)
	goods.add_theme_constant_override(&"v_separation", 4)
	var missing: Array = []
	for id: Variant in o.items:
		var short: int = OrderRules.still_needed(o, String(id)) - game.count(StringName(id))
		goods.add_child(_order_good("taken", o, String(id)))  # (D816: what is in it, with its own Fill)
		if short > 0:
			missing.append("%s ×%d" % [_thing_name(String(id)), short])
	mid.add_child(goods)
	var ready: bool = OrderRules.ready_to_deliver(game, o)
	var state_l: Label = _plain(tr("Ready to deliver") if ready else tr("Still missing: %s") % ", ".join(missing), 9,
		UiStyle.GOOD if ready else Color(1.0, 0.72, 0.5))
	state_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	state_l.custom_minimum_size = Vector2(260, 0)
	mid.add_child(state_l)
	row.add_child(mid)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var pay := VBoxContainer.new()
	pay.alignment = BoxContainer.ALIGNMENT_CENTER
	pay.add_child(_plain(tr("Reward"), 8, Color(UiPanel.TEXT, 0.65)))
	pay.add_child(Icons.amount("coin", str(int(o.coins)), 24.0))
	if int(o.fox) > 0:
		pay.add_child(Icons.amount("kokorozuke", str(int(o.fox)), 24.0))
	row.add_child(pay)
	var tools := VBoxContainer.new()
	tools.add_theme_constant_override(&"separation", 4)
	tools.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.add_child(_cancel_button(o))  # (D420; D437, the owner 13 Dec: "a taken order has no Change": only Cancel)
	row.add_child(tools)
	var b: Button = Icons.round_button("check", tr("Fill all and deliver"), 46.0, &"primary")
	b.disabled = not ready  # (only lit when every good is there)
	var id_text := String(o.id)
	b.pressed.connect(func() -> void: _deliver(id_text))
	row.add_child(Icons.captioned(b, tr("Deliver"), 56.0))
	return row


## D816 (the owner: "orders need Fill all and a Fill on each item; once filled it leaves the storehouse, so the staff
## can't take it any more"): a good of an order: its picture with what is in the order / what it needs (✓ when it is
## all in), and under it Fill (as many as the storehouse has, up to what is still needed).
func _order_good(list: String, o: Dictionary, item: String) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	var need: int = int(o.items[item])
	var inside: int = OrderRules.filled(o, item)
	var more: int = OrderRules.still_needed(o, item)
	var can: bool = game.count(StringName(item)) >= more
	var text: String = ("%d/%d ✓" % [need, need]) if more == 0 else ("%d/%d" % [inside, need])
	col.add_child(_good_link(Icons.amount(item, text, 38.0, UiStyle.GOOD if more == 0 or can else UiStyle.ERROR, true), item))
	if more > 0:
		var f: Button = UiStyle.button(tr("Fill"), 9)
		f.tooltip_text = tr("Put it in the order now: it leaves the storehouse, so nobody else uses it")
		f.disabled = game.count(StringName(item)) <= 0
		f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var id := String(o.get("id", ""))
		f.pressed.connect(func() -> void:
			var r: BackendResult = await ask(&"fill_order_item", {"list": list, "id": id, "item": item})
			if r.accepted:
				_sound(&"pop")
				_refresh_window())
		col.add_child(f)
	return col


func _deliver(id: String) -> void:
	var r: BackendResult = await ask(&"deliver_order", {"id": id})
	if not r.accepted:
		return
	_sound(&"fanfare")
	var who := String(r.data.who)
	var text: String = tr("%s is happy!") % _who_name(who) + Money.t("  +%d銭") % int(r.data.coins)
	if int(r.data.tip) > 0:
		text += "  " + tr("Speed tip") + " +%d" % int(r.data.tip)
	if int(r.data.fox) > 0:
		text += Money.t("  +%d心付") % int(r.data.fox)
	hud.toast(text + "  ♥")  # (D226: the orders window stays open; it refreshes itself)
	_heart_gift_told(who, r.data.get("heart_gift", {}))
	_rare_found(r.data.get("rare", {}), _who_name(who), who)
	_check_new_chapter(who)
	hold_overlays(1.4)
	var c := _character(who)
	if c != null:
		c.play_action(&"cheer")
		if audio != null:
			audio.say(c, StringName(who), "yay")  # (D231: やったー！)
		_fly_from(places.places[&"market"] as MarketBase, c.position + Vector3(0, 1.6, 0), "coin", "coin", 4)


## D422: a full heart's gift told (a notification: what it is, waiting in Build).
func _heart_gift_told(who: String, gift: Dictionary) -> void:
	if gift.is_empty():
		return
	var text: String
	if String(gift.kind) == "keepsake":
		text = tr("%s's hearts are full! They gave you their keepsake ema: place it with Build.") % _who_name(who)
	else:
		var d: BuildPieceData = MarketGrid.piece_data(StringName(String(gift.id)))
		text = tr("%s's hearts are full! They gave you a gift: %s. Place it with Build.") % [_who_name(who), tr(d.display_name) if d != null else String(gift.id)]
	# (D491, the owner: "this kind of notification should show the item's icon"): the gift's own picture (the keepsake
	# ema, or the decoration's catalogue art), the giver's face when there is none
	var art: String = "keepsake" if String(gift.kind) == "keepsake" else ""
	var gd: BuildPieceData = MarketGrid.piece_data(StringName(String(gift.id)))
	if art.is_empty() and gd != null:
		for id: String in ["catalog_" + String(gd.id).trim_prefix("decor_"), gd.icon]:
			if not id.is_empty() and Icons.get_icon(id) != null:
				art = id
				break
	# (D684, the owner: "this notification should show the avatar too": their face, then their gift, as D598's are)
	var gift_name: String = tr(gd.display_name) if gd != null else ""
	notify("heart_gift", text, func() -> void: open_storehouse(9, gift_name), "", "portrait:" + who, art)  # (D719: its section, blinking)
	_sound(&"chime")


## Taken orders whose ring ran out: the customer leaves sad (a heart lost, comes less for a while).
func _check_expired() -> void:
	var due: bool = false
	for o: Variant in game.taken:
		due = due or int((o as Dictionary).ends) <= game.now()
	if not due:
		return
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"expire_orders", {}))
	if not r.accepted:
		return
	for who: Variant in r.data.gone:
		notify("order_expiring", tr("%s's order ran out: they left sad.") % _who_name(String(who)), open_orders, "", "portrait:" + String(who))
		var c := _character(String(who))
		if c != null:
			c.play_action(&"cry")
	if hud.panel.visible:
		open_orders()


# --- the day's record (game-flow.md v3 section 5) ---------------------------------------------------------------------

## The market session (game-flow v4 section 3, D102): the player prepares at the farm (no time limit), then opens the
## market; it runs 24 real minutes at most, morning to dawn (MarketRules.session_hour), customers queue and buy; it
## ends then, or earlier with End market (one confirm; suggested when everything is sold out); the people in line
## finish their purchase, the market report follows, and the player is back at the farm. A fresh ledger is started
## when there is none.
func _check_day() -> void:
	if game.today.is_empty():
		game.today = DayRecord.fresh(game.market_days)
		_start_day()
	if game.market_open_at <= 0 and not _closing:  # (v5, D219: the market is never closed; its day starts by itself)
		await Backend.submit(BackendRequest.new(&"open_market", {}))
	elif not _closing and MarketRules.game_day(game.market_open_at) < MarketRules.game_day(game.now()):
		await _end_days()
	_show_market()


## v5 (D219, the owner: "the market keeps open day and night"): the game day is over by itself: the sellers' wages,
## the day's record kept and a fresh one started, a short toast (the full report from the market's sign). Days missed
## while the game was closed are closed one by one (at most DAYS_KEPT records; the rest only pay their wages).
const DAYS_KEPT: int = 3


func _end_days() -> void:
	_closing = true
	var behind: int = MarketRules.game_day(game.now()) - MarketRules.game_day(game.market_open_at)
	var last: Dictionary = {}
	var wages: int = 0
	for i: int in behind:
		var r: BackendResult = await Backend.submit(BackendRequest.new(&"end_day", {}))
		if not r.accepted:
			break
		wages += int(r.data.wages)
		for gone: Variant in (r.data.get("left", []) as Array):  # (D936: unpaid, they left)
			var g: Dictionary = gone
			notify("staff_left", tr("%s left: their day's wage couldn't be paid") % tr(String(g.name)) + "  ·  " + tr("hire again in Staff"),
				func() -> void: open_staff(), "", "portrait:" + String(g.type))
		if (r.data.get("left", []) as Array).size() > 0:
			staff_refresh_now.call_deferred()
		if i >= behind - DAYS_KEPT:
			last = game.close_day()
			_start_day()
	game.save_game()
	_closing = false
	if not last.is_empty():
		last_report = last
		var earned: String = Money.t("%d銭") % DayRecord.income(last)
		if int(last.get("fox_in", 0)) > 0:  # (D239: the night's spirits pay in kitsunebi, counted too)
			earned += " + " + Money.t("%d心付") % int(last.fox_in)
		# (D589, the owner: "make it a modal shown to the player": a card, See the report on it)
		var card := DayOverCard.new()
		card.day = int(last.day) + 1
		card.earned = earned
		card.sold = DayRecord.total(last.get("sold", {}))
		card.wages = Money.t("%d銭") % wages
		var report: Dictionary = last
		card.report_pressed.connect(func() -> void: Later.after(self, 0.3).connect(func() -> void: _show_report(report)))
		_sound(&"chime")
		_show_overlay(card, card.closed)


## The last finished day's record (the market sign opens its report).
var last_report: Dictionary = {}


var _closing: bool = false
var _sold_out_told: bool = false
var _close_armed: float = 0.0
var _period: StringName = &""


## The light follows the running game clock (v5, D219: no more session hour); the parts of the day are told as they
## come. Not in photo mode (it sets its own light) nor in captures.
func _session_light() -> void:
	if game.market_always_open or (photo != null and is_instance_valid(photo)):
		return
	var h: float = GameClock.hour()  # (the places' light follows the clock by itself: preview_hour -1)
	var period: StringName = GameClock.period_at(h)
	if period != _period:
		if game.market_open_at > 0 and not _period.is_empty():
			_on_period(period)
		_period = period


## Sold out (game-flow 3.4): every shelf empty, and nothing in the storehouse that the open places sell.
func market_sold_out() -> bool:
	if not MarketRules.sold_out(game):
		return false
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.layout == null:
		return true
	var families: Dictionary = {}
	for b: BuildingSlot in market.layout.buildings:
		if b.in_menu:
			families[game.family_of(String(b.id))] = true
	for item: ItemData in game.items.values():
		if game.count(item.id) > 0 and families.has(String(item.store)):
			return false
	return true


## The market's sign at the bottom left: closed (Open market), or open with the time left (End market).
## (The owner, 12 Dec: "remove all the lantern light strings in the market; keep only the lantern string with its
## stands": the strings hung over the streets between no posts (D106's LanternStrings) are gone; the placeable
## lantern string between its two posts stays.)
func _show_market() -> void:
	if game.market_always_open:  # (captures: no sign)
		return
	var open: bool = game.market_open_at > 0
	var sold_out: bool = open and market_sold_out() and DayRecord.total(game.today.get("sold", {})) > 0
	if sold_out and not _sold_out_told:
		_sold_out_told = true
		_sound(&"chime")
		hud.toast(tr("Everything is sold out! Fill your stalls from the storehouse."))
	elif not sold_out:
		_sold_out_told = false
	# v5 (D219): the sign shows the day and its time; the market is always open
	# (polish-03 #32: the day is in the clock's row now; the sign keeps the day's ring and "Sold out")
	var text: String = tr("Sold out") if sold_out else ""
	var fraction: float = 1.0 - float(MarketRules.market_left(game)) / MarketRules.MARKET_SECONDS
	hud.set_market_preview([])
	hud.set_market(true, text, sold_out, false, fraction)


var _preview_at: int = -1000


## Under the closed market's sign: who is likely today (three by day, one spirit by night), unmet ones as silhouettes.
func _show_preview(open: bool) -> void:
	var market := places.places.get(&"market") as MarketBase
	if open or market == null or market.visitors == null:
		hud.set_market_preview([])
		return
	if Time.get_ticks_msec() / 1000 - _preview_at < 10:
		return
	_preview_at = Time.get_ticks_msec() / 1000
	var entries: Array = []
	for pr: CustomerProfile in market.visitors.likely(3, 1):
		var tex: Texture2D = CustomerBook.portrait(pr.id)
		entries.append([tex if tex != null else Icons.line_texture("person"), game.met.has(String(pr.id)), tr(pr.character.display_name),
			pr.tier.colour if pr.tier != null else Color.WHITE])
	hud.set_market_preview(entries)


static func _mmss(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]


## v5 (D219): the market's sign opens the last finished day's report (the market itself never closes).
func _market_button() -> void:
	if last_report.is_empty():
		hud.toast(tr("The market is open day and night. The first day's report comes at midnight."))
		return
	await _show_report(last_report)


## Nothing on any shelf, and no seller with a setup to put out: opening would bring customers to empty stalls.
func _nothing_to_sell(market: MarketBase) -> bool:
	for slot: BuildingSlot in market.layout.buildings:
		if not slot.in_menu:
			continue
		if game.stock_total(slot.id) > 0:
			return false
		if not game.sellers_at(String(slot.id), true).is_empty() and not MarketRules.last_setup(game, String(slot.id)).is_empty():
			return false
	return true


## The market opens (game-flow 3.2): morning; the player goes there; today's special and the fair are told.
func open_market() -> bool:
	var market := places.places.get(&"market") as MarketBase
	if market != null and market.layout != null and not market.layout.buildings.any(func(b: BuildingSlot) -> bool: return b.in_menu):
		hud.toast(tr("Build a stall first: customers buy from stalls, stores and restaurants."))
		return false
	if market != null and market.layout != null and _nothing_to_sell(market):  # (set up a stall first: D111)
		hud.toast(tr("Nothing is put out yet: tap a stall and choose what to sell, or use Same as yesterday."))
		for slot: BuildingSlot in market.layout.buildings:
			if slot.in_menu:
				if places.current != &"market":
					places.switch_to(&"market")
				open_store(market, slot, stall_tab("setup"))
				break
		return false
	var r: BackendResult = await ask(&"open_market", {})
	if not r.accepted:
		return false
	_helpers_restock()  # (sellers put their places' setups out at once)
	_sold_out_told = false
	_peaks.clear()
	_sound(&"bell")
	if places.current != &"market":
		places.switch_to(&"market")
	hud.toast(tr("The market is open! Customers come and queue for 24 minutes."))
	var item: ItemData = game.items.get(StringName(String(game.today.get("special", "")))) as ItemData
	if item != null:
		hud.toast(tr("Today's special: %s sells for double.") % tr(item.display_name))
	if Extras.is_fair(int(game.today.get("day", 0))):
		hud.toast(tr("Market fair today! More customers come; sell 30 goods for the fair's prize."))
	if MarketRules.sold_out(game):
		hud.toast(tr("The shelves are empty: click a stall to put goods on it."))
	_show_market()
	return true


## The market ends (its time is up, or the player ended it): those in line finish their purchase, everyone goes home,
## the report is shown; then back to the farm to prepare the next one.
func end_market(time_up: bool) -> void:
	if _closing:
		return
	_closing = true
	_close_armed = 0.0
	var market := places.places.get(&"market") as MarketBase
	if market != null and market.visitors != null:
		market.visitors.serve_everyone()
		await get_tree().create_timer(0.6).timeout
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"close_market", {}))
	if r.accepted:
		if market != null and market.visitors != null:
			market.visitors.send_home()
		if not (r.data.let_go as Array).is_empty():
			hud.toast(tr("The market ended: orders still waiting are let go (they will come again)."))
		if time_up:
			hud.toast(tr("Dawn: the market day is over."))
		await close_day()
		if places.current != &"farm":
			places.switch_to(&"farm")
	_closing = false
	_show_market()


func close_day(next_day: int = -1) -> void:
	var done: Dictionary = game.close_day(next_day)  # (the wages for the time open are paid on closing: close_market)
	_start_day()
	game.save_game()
	await _show_report(done)


## A finished day's report (the scroll): its takings, the day before for comparison, the week, what comes next.
func _show_report(done: Dictionary) -> void:
	var at: int = game.records.find(done)
	var yesterday: Dictionary = game.records[at - 1] if at > 0 else {}
	var scroll := DayRecordScroll.new()
	scroll.record = done
	scroll.yesterday = yesterday
	scroll.day_number = int(done.day) + 1
	if DayRecord.ends_week(game.records):
		scroll.week = DayRecord.week_profits(game.records)
	scroll.tomorrow = _tomorrow_hint()
	scroll.next_market = _next_market()
	scroll.place_names = _place_names()
	var best: String = DayRecord.best_place(done)
	var peak: Dictionary = _peaks.get(best, {}) if not best.is_empty() else {}
	if not peak.has("image"):  # (the best place had no line worth a picture: the busiest one that had)
		for store: Variant in _peaks:
			if (_peaks[store] as Dictionary).has("image") and (peak.is_empty() or int(_peaks[store].len) > int(peak.get("len", 0))):
				peak = _peaks[store]
				best = String(store)
	if peak.has("image"):
		scroll.highlight = ImageTexture.create_from_image(peak.image)
		scroll.highlight_caption = tr("The busiest moment: %s, %d in line at %s") % [String(scroll.place_names.get(best, GamePlay.plain_words(best))),
			int(peak.len), GameClock.clock_text((float(peak.t) / 60.0) * 60.0, GameLanguage.current())]
	_peaks.clear()
	scroll.item_name = func(id: String) -> String:
		var item: ItemData = game.items.get(StringName(id)) as ItemData
		return tr(item.display_name) if item != null else id
	_sound(&"bell")
	await _show_overlay(scroll, scroll.closed)


## The market's places: id -> their name (for the report).
## D239: two of the same building are told apart ("Vegetable stall", "Vegetable stall 2"), in the order they stand
## in the market's layout.
func _place_names() -> Dictionary:
	var out: Dictionary = {}
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.layout == null:
		return out
	_name_counts(market, out)
	for id: Variant in game.place_names:  # (D468: the player's own names first)
		out[String(id)] = String(game.place_names[id])
	return out


func _name_counts(market: MarketBase, out: Dictionary) -> void:
	var count: Dictionary = {}
	for b: BuildingSlot in market.layout.buildings:
		count[b.display_name] = int(count.get(b.display_name, 0)) + 1
	var seen: Dictionary = {}
	for b: BuildingSlot in market.layout.buildings:
		var name_text: String = tr(b.display_name)
		if int(count[b.display_name]) > 1:
			seen[b.display_name] = int(seen.get(b.display_name, 0)) + 1
			if int(seen[b.display_name]) > 1:
				name_text = "%s %d" % [name_text, int(seen[b.display_name])]
		out[String(b.id)] = name_text


## The next market (game-flow 6): the weather now, the moon, a fair, the special, the merchant ship, a new face.
func _next_market() -> Array:
	var day: int = int(game.today.get("day", 0))
	var out: Array = [["daynight", tr("Weather: %s") % Weather.label(game.now())],
		["moon", tr(MarketRules.MOON_NAMES[MarketRules.moon_phase(day)])]]
	if Extras.is_fair(day):
		out.append(["lantern", tr("A market fair: more customers come")])
	var special: ItemData = game.items.get(StringName(Extras.special_for(game, day))) as ItemData
	if special != null:
		out.append([String(special.id), tr("Special: %s sells for double") % tr(special.display_name)])
	if game.waters_open.has("sea"):
		out.append(["orders", tr("The merchant ship waits in port with crate orders")])
	var hint: String = _tomorrow_hint()
	if not hint.is_empty():
		out.append(["book", hint])
	return out


## Each place's busiest moment this market day (the report's highlight): its longest line, when, and a front-view
## picture taken then (only while the market is on screen).
var _peaks: Dictionary = {}
var _capturing: bool = false
var _captured_at: int = -100


func _watch_lines() -> void:
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.visitors == null or market.layout == null or game.market_open_at <= 0 or _capturing:
		return
	var at: int = game.now() - game.market_open_at
	for b: BuildingSlot in market.layout.buildings:
		if not b.in_menu:
			continue
		var n: int = market.visitors.line_length(String(b.id))
		var peak: Dictionary = _peaks.get(String(b.id), {})
		if n < 2 or n <= int(peak.get("len", 0)):
			continue
		peak = {"len": n, "t": at}
		_peaks[String(b.id)] = peak
		var seen: bool = places.current == &"market" and market.is_inside_tree() and (photo == null or not is_instance_valid(photo))
		if seen and Time.get_ticks_msec() / 1000 - _captured_at >= 5:
			_capturing = true
			_captured_at = Time.get_ticks_msec() / 1000
			var img: Image = await FrontView.capture(market, b)
			_capturing = false
			if img != null:
				peak["image"] = img
		return  # (one a tick)


## A word about tomorrow: a customer not met yet (rarer ones first) and their Customer Book hint. (Weather, tide,
## moon, festivals and the ship's arrival join it as those come in.)
func _tomorrow_hint() -> String:
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.visitors == null:
		return ""
	var unmet: Array[CustomerProfile] = market.visitors.profiles.filter(func(pr: CustomerProfile) -> bool:
		return not game.met.has(String(pr.id)) and not pr.book_hint.is_empty())
	if unmet.is_empty():
		return ""
	unmet.sort_custom(func(a: CustomerProfile, b: CustomerProfile) -> bool:
		return int(a.tier.tier) > int(b.tier.tier) if a.tier.tier != b.tier.tier else String(a.id) < String(b.id))
	var pick: CustomerProfile = unmet[(int(game.today.get("day", 0)) * 7) % mini(4, unmet.size())]
	return tr("a new face may visit (%s)") % tr(pick.book_hint)


# --- the item in hand: farming by hovering (Hibi Town's way, the owner 8 Dec) ------------------------------------------
# Choosing a seed beside a field, or Harvest, puts it in hand. Then moving the mouse over fields uses it on each field it
# fits, once per pass (a seed on an empty field of its kind, the sickle on a ripe crop); fields it doesn't fit are left
# alone. A click on a field it fits uses it; any other click opens the field's bubble. Right-click or Esc empties the
# hands; switching places too. Every use is the same request as the bubble's.

var held: String = ""              # "" empty hands, "sickle", or a crop id (its seed)
var _passed: int = -1              # the field the mouse is over now (acted once per pass)
var _busy_fields: Dictionary = {}  # field index -> true while its request waits
var _held_badge: Control


func hold(what: String) -> void:
	held = what
	_show_held()


## The picture of what is in hand (a sapling, an animal's feed, the egg basket).
func _held_icon() -> String:
	if held.begins_with("sapling:"):
		return "sapling"
	if held == "hoe":
		return "hoe"
	if held.begins_with("feed:"):
		return String(MarketRules.ANIMALS[held.trim_prefix("feed:")].feed)
	if held == "basket":
		return "egg"
	return held


func empty_hands() -> void:
	if _ring != null and is_instance_valid(_ring):
		_ring.visible = false
	if held.begins_with("place_plot:"):
		hud.hint("")
	held = ""
	_passed = -1
	_show_held()


## Does the item in hand fit this field now?
func fits_held(p: PlaceBase, index: int) -> bool:
	if held.is_empty() or index < 0 or index >= p.layout.pieces.size() or _busy_fields.has(index):
		return false
	var piece: PlacePiece = p.layout.pieces[index]
	if piece.kind == PlacePiece.Kind.ORCHARD:  # (a sapling on an empty plot; the sickle on a tree that bears)
		var fp: float = MarketRules.fruit_progress(game, orchard_key(index))
		if held == "sickle":
			return fp >= 1.0
		if held.begins_with("sapling:"):
			return fp < 0.0 and int(game.saplings.get(held.trim_prefix("sapling:"), 0)) > 0
		return false
	if held.begins_with("sapling:"):
		return false
	if held == "fish_trap":  # (on an open water's spot without a trap: D99)
		return piece.kind == PlacePiece.Kind.FISHING and game.waters_open.has(water_of(piece)) \
			and MarketRules.trap_left(game, fishing_key(index)) < 0 and int(game.farm_items.get("fish_trap", 0)) > 0
	if piece.kind != PlacePiece.Kind.FIELD and piece.kind != PlacePiece.Kind.PADDY:
		return false
	if piece.kind == PlacePiece.Kind.FIELD and not MarketRules.plot_open(game, field_ordinal(p, index)):
		return false
	if piece.kind == PlacePiece.Kind.PADDY and not MarketRules.paddy_open(game, paddy_ordinal(p, index)):
		return false  # (D228)
	var g: float = MarketRules.growth(game, field_key(index))
	if held == "sickle":
		return g >= 1.0
	if held == "hoe":  # (D136: bare soil after a harvest)
		return piece.kind == PlacePiece.Kind.FIELD and g < 0.0 and game.is_untilled(field_key(index))
	if piece.kind == PlacePiece.Kind.FIELD and game.is_untilled(field_key(index)):
		return false  # (a seed waits for the hoe)
	if game.farm_item_types.has(StringName(held)):  # (fertilizer: on a growing crop)
		return g >= 0.0 and g < 1.0 and int(game.farm_items.get(held, 0)) > 0
	var crop: ItemData = game.items.get(StringName(held)) as ItemData
	return crop != null and g < 0.0 and crop.paddy == (piece.kind == PlacePiece.Kind.PADDY) \
		and int(game.seeds.get(held, 0)) > 0


func use_held(p: PlaceBase, index: int) -> void:
	_busy_fields[index] = true
	if held == "fish_trap":
		var r: BackendResult = await ask(&"set_trap", {"spot": fishing_key(index), "water": water_of(p.layout.pieces[index])})
		if r.accepted:
			_sound(&"knock")
			p.float_pop(p.piece_nodes[index].position + Vector3(0, 1.2, 0), "fish_trap")
			if int(r.data.have) <= 0:
				empty_hands()
		_busy_fields.erase(index)
		return
	if p.layout.pieces[index].kind == PlacePiece.Kind.ORCHARD:
		if held == "sickle":
			await _pick(p, index)
		else:
			await _plant_tree(p, index, held.trim_prefix("sapling:"))
		_busy_fields.erase(index)
		return
	if held == "sickle":
		await _harvest(p, index)
	elif held == "hoe":
		await _till(p, index)
	elif game.farm_item_types.has(StringName(held)):
		var item := String(held)
		var r: BackendResult = await ask(&"use_farm_item", {"item": item, "field": field_key(index)})
		if r.accepted:
			_sound(&"chime")
			p.float_pop(p.piece_nodes[index].position + Vector3(0, 1.0, 0), "fertilizer")
			if int(r.data.have) <= 0:
				empty_hands()
	else:
		var crop: ItemData = game.items.get(StringName(held)) as ItemData
		await _plant(p, index, crop, p.layout.pieces[index].kind == PlacePiece.Kind.PADDY)
		if int(game.seeds.get(String(crop.id), 0)) <= 0:  # (out of this seed: the hands go empty)
			hud.toast(tr("Out of %s seeds: Tama's farm store has more.") % tr(crop.display_name))
			empty_hands()
	_busy_fields.erase(index)


## The mouse over the farm with something in hand: each field it enters that the item fits is farmed.
var _passed_animal: String = ""


func _hover_farm() -> void:
	var p: PlaceBase = place()
	if held.is_empty() or not (p is FarmBase) or (build != null and build.active) or ModalGate.pointer_over_ui(get_viewport()):  # (polish-04 #1)
		return
	var point: Vector3 = p.ground_point(_mouse)
	if held.begins_with("feed:") or held == "basket":  # (feed or the basket in hand: each animal passed over, D97)
		var fb := p as FarmBase
		var a: Array = fb.life.animal_at(point) if fb.life != null and point != Vector3.INF else []
		var key: String = "%s:%d" % a if not a.is_empty() else ""
		if key == _passed_animal:
			return
		_passed_animal = key
		if a.is_empty():
			return
		var st: String = MarketRules.animal_state(game, String(a[0]), int(a[1]))
		if held == "basket" and st == "ready":
			_collect_animal(p, String(a[0]), int(a[1]))
		elif held == "feed:" + String(a[0]) and st == "hungry":
			_feed_animal(p, String(a[0]), int(a[1]))
		return
	if held.begins_with("sapling:"):  # (plant mode, like Hibi Town's: a ring under the mouse, green where it can grow)
		_plant_ring(p, point)
	if held == "sickle" and point != Vector3.INF:  # (D815, the owner: "the sickle in hand harvests the trees too")
		var tree_key: String = free_tree_at(point)
		if tree_key != _passed_tree:
			_passed_tree = tree_key
			if not tree_key.is_empty() and not _busy_trees.has(tree_key) and MarketRules.fruit_progress(game, tree_key) >= 1.0 \
					and MarketRules.care_needed(game, tree_key).is_empty():
				var holder: Node3D = _free_tree_node(p, tree_key)
				if holder != null:
					_busy_trees[tree_key] = true
					await _pick_key(p, tree_key, holder.position + Vector3(0, 2.2, 0))
					_busy_trees.erase(tree_key)
				return
	var hit: Dictionary = p.pick_at(point, true) if point != Vector3.INF else {}
	var index: int = int(hit.index) if not hit.is_empty() and hit.type == "piece" else -1
	if index == _passed:
		return
	_passed = index
	if index >= 0 and fits_held(p, index):
		use_held(p, index)


var _ring: MeshInstance3D


## Plant mode's ring (D129): where a sapling in hand would go, green when the ground is free, red when not.
func _plant_ring(p: PlaceBase, point: Vector3) -> void:
	if _ring == null or not is_instance_valid(_ring):
		_ring = MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 1.0
		disc.bottom_radius = 1.0
		disc.height = 0.04
		disc.radial_segments = 32
		_ring.mesh = disc
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring.material_override = m
	if _ring.get_parent() != p:
		if _ring.get_parent() != null:
			_ring.get_parent().remove_child(_ring)
		p.add_child(_ring)
	_ring.visible = point != Vector3.INF and held.begins_with("sapling:")
	if not _ring.visible:
		return
	# (D630: a tree goes anywhere on the farm's own land, like any object)
	var ok: bool = FarmLandRules.on_farm_land(game, Vector2(point.x, point.z)) and not game.orchard.has(MarketRules.free_tree_key(point))
	(_ring.material_override as StandardMaterial3D).albedo_color = Footprint.OK if ok else Footprint.BAD
	_ring.global_position = point + Vector3(0, 0.05, 0)


## The item in hand beside the mouse (its picture in a glowing ring) with "right-click to put it away".
func _show_held() -> void:
	if _held_badge == null:
		_held_badge = Control.new()
		_held_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_held_badge.z_index = 50
		hud.add_child(_held_badge)
		var ring := Panel.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.07, 0.08, 0.16, 0.75)
		box.border_color = Color("ffd27a")
		box.set_border_width_all(2)
		box.set_corner_radius_all(22)
		box.shadow_color = Color(1.0, 0.75, 0.3, 0.45)
		box.shadow_size = 6
		ring.add_theme_stylebox_override(&"panel", box)
		ring.size = Vector2(44, 44)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.name = "Ring"
		_held_badge.add_child(ring)
		var badge_pic := TextureRect.new()
		badge_pic.name = "Pic"
		badge_pic.position = Vector2(6, 6)
		badge_pic.size = Vector2(32, 32)
		badge_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_held_badge.add_child(badge_pic)
		var note := PanelContainer.new()  # (D824: the words beside the hand on the same paper note as every tooltip)
		note.add_theme_stylebox_override(&"panel", UiStyle.note_box())
		note.position = Vector2(50, 8)
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var words: Label = UiStyle.note_label(tr("Right-click to put it away"), 9)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		note.add_child(words)
		_held_badge.add_child(note)
	var pic: TextureRect = _held_badge.get_node("Pic") as TextureRect
	pic.texture = Icons.best(_held_icon())
	_held_badge.visible = not held.is_empty()


func _follow_held() -> void:
	# (D799, the owner: "no more seeds, but still held in the hand"): a seed or a farm item used up leaves the hand
	if not held.is_empty() and _busy_fields.is_empty():  # (none being planted just now)
		var gone: String = ""
		if game.items.has(StringName(held)) and (game.items[StringName(held)] as ItemData).kind == ItemData.Kind.CROP \
				and int(game.seeds.get(held, 0)) <= 0:
			gone = tr("No %s seeds left") % tr((game.items[StringName(held)] as ItemData).display_name)
		elif game.farm_item_types.has(StringName(held)) and int(game.farm_items.get(held, 0)) <= 0:
			gone = tr("No %s left") % tr((game.farm_item_types[StringName(held)] as FarmItemData).display_name)
		if not gone.is_empty():
			empty_hands()
			hud.toast(gone)
	if held.begins_with("place_plot:") or _plot_ghost != null:
		var here: PlaceBase = place()
		if here != null:
			_show_plot_ghost(here)
	if _held_badge != null and _held_badge.visible:
		_held_badge.position = get_viewport().get_mouse_position() + Vector2(18, 14)


# --- Tama's farm store (game-flow.md v3 section 7) --------------------------------------------------------------------
# At the farm gate. Tabs: seeds (every crop unlocked, in packets of 5), farming items (fertilizer), animals (the coop
# and the barn), workshops (their upgrades), decorations and selling surplus goods at their base price. Buying seeds or
# an item puts it in hand and closes the store (go and use it); selling keeps the store open (several goods in a row).

## Polish-03 #14: the farm buildings' pictures and names, from their data (data/farm_buildings).
static var FARM_ICONS: Dictionary = _building_field("icon")
static var FARM_NAMES: Dictionary = _building_field("display_name")
static var ANIMAL_NAMES: Dictionary = _building_field("animal_name")
static var BIGGER: Dictionary = _building_field("bigger_name")


## Polish-04 #22: a pen's animal's own picture (from its model), else the pen's.
static func pen_animal_icon(id: String) -> String:
	if FarmLife.PENS.has(id):
		var pic: String = "animal_" + String(FarmLife.PENS[id][0])
		if Icons.get_icon(pic) != null:
			return pic
	return String(FARM_ICONS.get(id, "egg"))


static func _building_field(field: String) -> Dictionary:
	var out: Dictionary = {}
	for d: FarmBuildingData in MarketRules.farm_buildings():
		out[String(d.id)] = String(d.get(field))
	return out
const _WORDS_ANIMALS: Array = ["Chicken coop", "Cow barn", "Feed mill", "Charcoal grill", "Sushi bench", "Noodle stall", "Smokehouse", "A chicken", "A cow", "Bigger coop", "Bigger barn"]  # i18n
## Polish-02 #26 (the owner: "Tama's store sells only seeds, trees, clearing tools, farming items, decorations"): the
## workshops, animals and waters are built from the farm's build mode (Place…), selling is at the storehouse.
## Polish-03 #13–14 (the owner: "Tama's store: seeds, trees, tools, farming items, decorations, factories, animal pens;
## a Staff button to hire staff"): factories and pens are bought here and placed with build mode (Place…).
const STORE_TABS: Array = [["seed_bag", "Seeds"], ["sapling", "Trees"], ["sickle", "Tools"], ["fertilizer", "Farming items"],
	["category_decor", "Decorations"], ["star", "Factories"], ["egg", "Animal pens"],  # (D505: no Staff: the Staff button)
	["ayu", "Waters"], ["land", "Land"]]  # (D617, the owner: "Open the river: not working": the waters were reached only by a closed water's spot; D812: the farm's land)
const STORE_LAND: int = 8
const _WORDS_STORE_3: Array = ["Tools", "Factories", "Animal pens", "Staff"]  # i18n
const BUILD_TABS: Array = [["star", "Workshops"], ["egg", "Animals"], ["ayu", "Waters"]]
const _WORDS_STORE: Array = ["Seeds", "Trees", "Waters", "Farming items", "Animals", "Workshops", "Decorations", "Sell"]  # i18n
const SEED_PACK: int = 5
var _store_tab: int = 0


func open_farm_store(tab: int = -1, highlight: String = "") -> void:
	guide("farm_store")
	if tab >= 0:
		_store_tab = tab
	var w := CatalogWindow.new()
	w.highlight = highlight  # (D703: the card to buy, blinking)
	w.title = tr("Tama's farm store")
	w.face = load("res://assets/textures/portraits/f05_tama.png") as Texture2D
	w.tab = _store_tab
	w.info_for = open_info  # (polish-01 item 38: every item's details)
	var fills: Array[Callable] = [_store_seeds, _store_trees, _tool_tools, _store_items, _store_decor, _store_workshops, _store_animals,
		_store_waters, _store_land]
	_store_tab = clampi(_store_tab, 0, STORE_TABS.size() - 1)
	w.tab = _store_tab
	for i: int in STORE_TABS.size():
		w.tabs.append([String(STORE_TABS[i][0]), tr(String(STORE_TABS[i][1])), fills[i]])
	_farm_live_photo(w)  # (D812: the farm from above, for the Waters' and the Land's maps)
	open_window(w)


## D812: a live picture of the farm from above, made in (and freed with) the window: _farm_photo, of _farm_map_area().
func _farm_live_photo(w: CatalogWindow) -> void:
	_farm_photo = null
	var farm := places.places.get(&"farm") as PlaceBase if places != null else null
	if farm == null or not farm.is_inside_tree():
		return
	var area: Rect2 = _farm_map_area()
	var live := SubViewport.new()
	live.name = "LiveMap"
	live.size = Vector2i(int(round(720.0 * area.size.x / area.size.y)), 720)
	live.world_3d = farm.get_world_3d()
	live.msaa_3d = Viewport.MSAA_2X
	live.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = area.size.y
	cam.near = 1.0
	cam.far = 300.0
	cam.cull_mask &= ~MarketWorld.VIEW_ONLY_LAYER  # (D857: no streaks aimed at the player's view)
	live.add_child(cam)
	w.add_child(live)
	cam.global_position = Vector3(area.get_center().x, 80.0, area.get_center().y)
	cam.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	cam.current = true
	_farm_photo = live.get_texture()


## D812: what the farm's maps show: its land and the stream's parts for sale, a little beyond.
func _farm_map_area() -> Rect2:
	var r: Rect2 = FarmLandRules.FARM_RECT
	for id: Variant in MarketRules.farm_water_plots(_farm_terrain()):
		r = r.merge(MarketRules.farm_water_plots(_farm_terrain())[id].rect as Rect2)
	return r.grow(6.0)


## D812 (the owner: "remove the More land section, add it to Tama's store as a Land section, like the market's land
## office"): the farm from above with its land: yours, each meadow for sale (price) or later (level); pick one and buy.
var _farm_land_pick: String = ""


func _store_land(w: CatalogWindow) -> void:
	if not FarmLandRules.AREAS.has(_farm_land_pick) or game.farm_areas.has(_farm_land_pick):
		_farm_land_pick = ""
		for a: String in FarmLandRules.AREAS:
			if not game.farm_areas.has(a):
				_farm_land_pick = a
				break
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	var map := FarmLandMap.new()
	map.photo = _farm_photo
	map.area = _farm_map_area()
	map.parts["yours"] = {"rect": FarmLandRules.BASE_LAND, "state": "yours", "label": tr("Your farm")}
	for a: String in FarmLandRules.AREAS:
		var spec: Array = FarmLandRules.AREAS[a]
		var state: String = "yours" if game.farm_areas.has(a) else ("sale" if game.level >= int(spec[2]) else "later")
		map.parts[a] = {"rect": spec[0], "state": state, "label": tr("Yours") if state == "yours"
			else (Money.t("%d銭") % int(spec[1]) if state == "sale" else tr("Level %d") % int(spec[2]))}
	map.selected = _farm_land_pick
	var h: float = 330.0
	map.custom_minimum_size = Vector2(h * map.area.size.x / map.area.size.y, h)
	if map.custom_minimum_size.x > 560.0:
		map.custom_minimum_size = Vector2(560.0, 560.0 * map.area.size.y / map.area.size.x)
	map.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	map.picked.connect(func(id: String) -> void:
		_farm_land_pick = id if id != "yours" else ""
		w._refresh = 0.0)
	row.add_child(map)
	var side := VBoxContainer.new()
	side.add_theme_constant_override(&"separation", 8)
	side.custom_minimum_size = Vector2(210, 0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	w.row(row)
	var bought: int = FarmLandRules.AREAS.keys().filter(func(a: Variant) -> bool: return game.farm_areas.has(String(a))).size()
	side.add_child(_wrapped(tr("%d of %d meadows are yours.") % [bought, FarmLandRules.AREAS.size()], 9, Color(UiPanel.TEXT, 0.7)))
	if _farm_land_pick.is_empty():
		side.add_child(_wrapped(tr("All the farm's land is yours."), 12, UiPanel.TEXT))
		return
	var pick: String = _farm_land_pick
	var spec2: Array = FarmLandRules.AREAS[pick]
	var r: Rect2 = spec2[0]
	side.add_child(_wrapped(tr(String(FarmLandRules.AREA_NAMES[pick])), 14, Color("ffd27a")))
	side.add_child(_wrapped(tr("%s × %s m") % [str(int(r.size.x)), str(int(r.size.y))], 10, Color(UiPanel.TEXT, 0.7)))
	side.add_child(Icons.amount("coin", Money.t("%d銭") % int(spec2[1]), 24.0, Color("ffd27a")))
	var open_now: bool = game.level >= int(spec2[2])
	if not open_now:
		side.add_child(Icons.amount("star", tr("Level %d") % int(spec2[2]), 24.0, UiStyle.MUTED))
	side.add_child(_wrapped(tr("Once yours, the fence moves out round it: place plots, pens, trees and decorations there."), 9,
		Color(UiPanel.TEXT, 0.7)))
	var buy_b: Button = UiStyle.button(tr("Buy this land"), 11)
	UiStyle.kind(buy_b, &"buy")
	buy_b.disabled = not (open_now and game.coins >= int(spec2[1]))
	buy_b.pressed.connect(func() -> void:
		var farm := places.places.get(&"farm") as FarmBase
		await _buy_farm_area(farm, pick)
		_refresh_window())
	side.add_child(buy_b)


## Polish-02 #26: the tools, then the farming items (the tool shop's two tabs in one).
func _store_tools_and_items(w: CatalogWindow) -> void:
	_tool_tools(w)
	_store_items(w)


## Polish-03 #13: hiring staff from Tama's store.
func _store_staff(w: CatalogWindow) -> void:
	var b: Button = UiStyle.night_button(tr("Hire staff"), 13)
	b.icon = Icons.line_texture("person")
	b.custom_minimum_size = Vector2(200, 40)
	b.pressed.connect(func() -> void:
		close_window()
		open_staff())
	var row := HBoxContainer.new()
	row.add_child(b)
	w.row(row)
	w.note(tr("Farm staff tend the crops, the animals and the orchard for you; each is paid every day."))


## Polish-02 #26: the farm's buildings, animals and waters, from the farm's build mode (Place…) or here.
func open_farm_buildings(tab: int = 0) -> void:
	var w := CatalogWindow.new()
	w.title = tr("Build on the farm")
	w.tab = clampi(tab, 0, BUILD_TABS.size() - 1)
	var fills: Array[Callable] = [_store_workshops, _store_animals, _store_waters]
	for i: int in BUILD_TABS.size():
		w.tabs.append([String(BUILD_TABS[i][0]), tr(String(BUILD_TABS[i][1])), fills[i]])
	open_window(w)


## Polish-01 item 28 (like Rosa's shop in Hibi Town: nets, clearing tools, the woodcutter's tools, fertilizer): Iwao's
## tool shop on the farm. Tools (the cleaning tool, the insect net) are bought once and kept; the farming items (Tama
## sells them too). (The axe, saw and pickaxe left with the market's obstacles: D295.)
const TOOL_SHOP_MODEL: String = "store_warehouse_tonya.glb"


## Polish-04 #29 (the owner: "the forest store sells the clearing and gathering tools"): `forest`: the store by the
## woods' way in: the same tools, nothing for the fields.
func open_tool_shop(forest: bool = false, highlight: String = "") -> void:
	guide("tool_shop")
	var w := CatalogWindow.new()
	w.highlight = highlight  # (D788: the tool asked for, blinking)
	w.title = tr("Forest store") if forest else tr("Iwao's tool shop")
	w.face = load("res://assets/textures/portraits/f06_iwao.png") as Texture2D
	w.info_for = open_info
	w.tabs = [["cleaning_tool", tr("Tools"), _tool_tools]] if forest else [["cleaning_tool", tr("Tools"), _tool_tools], ["fertilizer", tr("Farming items"), _store_items]]
	open_window(w)


## Polish-03 #15 (the owner: "tools are consumables: each has a number of uses and is bought in stacks"): each tool with
## the uses the player has left, bought several at a time in the quantity pop-up.
func _tool_tools(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to buy")  # (D846)
	var tools: Array = game.farm_item_types.values().filter(func(f: FarmItemData) -> bool: return f.effect == FarmItemData.Effect.TOOL)
	tools.sort_custom(func(a: FarmItemData, b: FarmItemData) -> bool: return a.unlock_level < b.unlock_level or (a.unlock_level == b.unlock_level and a.price < b.price))
	for f: FarmItemData in tools:
		var locked: bool = f.unlock_level > game.level
		var item: FarmItemData = f
		var left: int = MarketRules.tool_uses(game, String(f.id))
		var sub: String = (tr("Level %d") % f.unlock_level) if locked else Money.t("%d銭") % f.price
		if left > 0:
			sub += "  ·  " + tr("%d uses left") % left
		w.card(f.icon, tr(f.display_name), sub, not locked and game.coins >= f.price, func() -> void:
			BuyPopup.ask(hud, {"icon": item.icon, "title": tr(item.display_name), "owned": int(game.farm_items.get(String(item.id), 0)),
				"price": item.price, "coins": game.coins, "most": 99, "unit": Money.t(tr("%d銭 each · %d uses")) % [item.price, item.uses],
				"note": tr(item.description)}, func(n: int) -> void: _buy_item(item, n)))
	w.note(tr("Each tool wears out after its uses; the next one of your stack takes over."))


## A catalogue window over the place: every other pop-up closes; it closes when another opens (D85).
var _window: CatalogWindow = null


func open_window(w: CatalogWindow) -> void:
	if not w.info_for.is_valid():  # (D483, the owner: "in the farm, clicking an item in a window should show its details,
		w.info_for = open_info     # like in the market": every window's goods, seeds, tools and decorations get their "i")
	var parent: CatalogWindow = null
	var from: CatalogWindow = _open_from  # (D932: named by the window that opens it: always back there)
	_open_from = null
	if from != null and is_instance_valid(from) and not from.is_queued_for_deletion() and from == _window:
		parent = from
		hud.closers.erase(parent.get_meta(&"closer"))
	elif _window != null and is_instance_valid(_window) and not _window.is_queued_for_deletion() and _window.visible \
			and _window.title != w.title and _from_inside(_window):
		parent = _window
		hud.closers.erase(parent.get_meta(&"closer"))  # (the pop-ups close: not the window it is opened from)
	hud.close_popups()
	if parent != null:
		hud.closers.append(parent.get_meta(&"closer"))
	if hud.panel.visible:  # (one pop-up at a time, D85: even the sticky list goes when a window opens)
		hud.panel.sticky = false
		hud.panel.hide_panel()
	# D426 (the owner 12 Dec: "a window opened from another has a Back button, or closing it opens the previous one"):
	# opened from inside the open window (a button in it), that one stays, hidden, under the new one; closing the new
	# one (Back, ✕, Esc, a click outside) shows it again as it was. The same window opened again replaces itself.
	if parent != null:
		parent.visible = false
		parent.process_mode = Node.PROCESS_MODE_DISABLED
		w.back_to = parent
	elif _window != null and is_instance_valid(_window):
		_window.close()
	_window = w
	if not w.info_for.is_valid():  # (polish-02 #41: every store and the storehouse: each thing's details)
		w.info_for = open_info
	add_child(w)
	hud.overlay_open = true  # (the goals card steps aside while a window is open)
	w.closed.connect(func() -> void:
		if parent != null and is_instance_valid(parent) and not parent.is_queued_for_deletion():
			parent.visible = true  # (D426: back to the window it was opened from, refreshed)
			parent.process_mode = Node.PROCESS_MODE_INHERIT
			if _window == w:
				_window = parent
			parent.show_tab(parent.tab)
			return
		if not _overlay_busy and not (builder != null and builder.active):
			hud.overlay_open = false
		if _store_tab >= 0 and w.title == tr("Tama's farm store"):
			_store_tab = w.tab)
	var ref: WeakRef = weakref(w)  # (a closer may run after the window is gone)
	var closer := func() -> void:
		var win := ref.get_ref() as CatalogWindow
		if win != null:
			win.close()
	w.set_meta(&"closer", closer)  # (D426: kept while a window opened from it is on top)
	hud.closers.append(closer)


## D932 (the owner: "closing a shop's, a factory's or a pen's window opened from Your places should open Your places
## again"): the window a card opens from, set just before it opens the next one (open_window takes it as the parent,
## whatever the click: _from_inside could miss it).
var _open_from: CatalogWindow = null


## D426: whether the click that opens a new window was on the open one (a button in it), not on the HUD or the world.
func _from_inside(win: CatalogWindow) -> bool:
	return win.clicked_recently()


## The open window's page drawn again (its counts after a purchase).
func _refresh_window() -> void:
	if _window != null and is_instance_valid(_window) and not _window.is_queued_for_deletion():
		_window.show_tab(_window.tab)


func close_window() -> void:
	if _window != null and is_instance_valid(_window):
		_window.close()


func _store_seeds(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to buy")  # (D846)
	var season: String = Weather.season_of(game.now()).to_lower()
	# (D434, the owner 13 Dec: "in the store, the seeds that can be planted first, then the ones locked by level, then
	# the ones not in season")
	var now_ok: Array[ItemData] = []
	var by_level: Array[ItemData] = []
	var off: Array[ItemData] = []
	for item: ItemData in _sorted_items(ItemData.Kind.CROP):
		if item.rare:
			continue  # (D254: rare seeds only drop, or come by the trader ship)
		if item.season != &"" and String(item.season) != season:
			off.append(item)
		elif item.unlock_level > game.level:
			by_level.append(item)
		else:
			now_ok.append(item)
	for item: ItemData in now_ok + by_level + off:
		if item.season != &"" and String(item.season) != season:
			var card_b: Button = w.card(String(item.id), tr(item.display_name), tr("In %s") % tr(String(item.season).capitalize()), false,
				func() -> void: pass, Color(UiPanel.TEXT, 0.5))
			card_b.set_meta(&"locked", true)  # (kept after the level-locked ones)
			continue
		var locked: bool = item.unlock_level > game.level
		var have: int = int(game.seeds.get(String(item.id), 0))
		var crop: ItemData = item
		w.card(String(item.id), "%s  ×%d" % [tr(item.display_name), have],
			(tr("Level %d") % item.unlock_level) if locked else Money.t(tr("%d packets · %d銭")) % [SEED_PACK, item.seed_cost * SEED_PACK],
			not locked and game.coins >= item.seed_cost * SEED_PACK, func() -> void:  # (D188: Hibi Town's buy window: how many, then Buy)
				BuyPopup.ask(hud, {"icon": String(crop.id), "title": tr(crop.display_name), "owned": int(game.seeds.get(String(crop.id), 0)),
					"price": crop.seed_cost * SEED_PACK, "coins": game.coins, "most": 99,
					"unit": Money.t(tr("A packet of %d seeds · %d銭")) % [SEED_PACK, crop.seed_cost * SEED_PACK],
					"note": tr("Grows in %s; each plot gives %d to sell or cook.") % [_time_words(crop.grow_seconds), crop.harvest]},
					func(n: int) -> void: _buy_seeds(crop, n)))
	w.note(tr("Buying puts the seeds in hand: move over empty plots to plant."))
	_rare_cards(w, "seed")


## D417: Tama's rare corner: rare seeds (a packet) and rare trees, paid with the night customers' tips (kokorozuke).
func _rare_cards(w: CatalogWindow, kind: String) -> void:
	w.click_hint = tr("Click to buy")  # (D846)
	w.note(tr("Rare corner · paid with kokorozuke (night tips): you have %d") % game.kokorozuke)
	if kind == "seed":
		for item: ItemData in RareSeeds.rare_crops(game):
			var price: int = RareSeeds.seed_price(item)
			var id := String(item.id)
			w.card(id, "%s  ×%d" % [tr(item.display_name), int(game.seeds.get(id, 0))], Money.t(tr("%d seeds · %d狐")) % [RareSeeds.PACK, price],
				game.kokorozuke >= price, func() -> void: _ask_rare("seed", id, item.display_name, price,
					Money.t(tr("A packet of %d seeds · %d心付")) % [RareSeeds.PACK, price], int(game.seeds.get(id, 0))))
	else:
		for id: String in RareSeeds.TREES:
			var d: BuildPieceData = MarketGrid.piece_data(StringName(id))
			w.card(d.icon if d != null else "sapling", tr(d.display_name) if d != null else id, Money.t("%d狐") % RareSeeds.TREE_PRICE,
				game.kokorozuke >= RareSeeds.TREE_PRICE, func() -> void: _ask_rare("tree", id, d.display_name if d != null else id,
					RareSeeds.TREE_PRICE, Money.t(tr("One tree · %d心付")) % RareSeeds.TREE_PRICE, int(game.build_inventory.get(id, 0))))


## D505: how many, then Buy (the coin buy window, priced in kokorozuke).
func _ask_rare(kind: String, id: String, title: String, price: int, unit: String, owned: int) -> void:
	var d: BuildPieceData = MarketGrid.piece_data(StringName(id)) if kind == "tree" else null
	BuyPopup.ask(hud, {"icon": d.icon if d != null else id, "title": tr(title), "owned": owned, "price": price,
		"coins": game.kokorozuke, "kokoro": true, "most": 99, "unit": unit}, func(n: int) -> void: _buy_rare(kind, id, n))


func _buy_rare(kind: String, id: String, qty: int = 1) -> void:
	var r: BackendResult = await ask(&"buy_rare", {"kind": kind, "id": id, "qty": qty})
	if r.accepted:
		_sound(&"coin")
		hud.toast(tr("Bought: it waits in your storehouse. Place it with Build.") if kind == "tree" else tr("%d rare seeds in hand.") % int(r.data.count))
		_refresh_window()


func _buy_seeds(crop: ItemData, packets: int = 1) -> void:
	var r: BackendResult = await ask(&"buy_seeds", {"crop": String(crop.id), "count": SEED_PACK * maxi(1, packets), "confirmed": true})  # (its buy window showed it all)
	if not r.accepted:
		return
	_sound(&"coin")
	# polish-03 #12 (the owner: "the farm store stays open until the player closes it, the seed shop opened while
	# planting too"): the seeds are in hand for when the store closes; the store stays as it was, its counts fresh
	hold(String(crop.id))
	_refresh_window()
	hud.toast(tr("%d %s seeds in hand: move over empty plots to plant.") % [int(r.data.have), tr(crop.display_name)])


func _store_items(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to buy")  # (D846)
	for f: FarmItemData in game.farm_item_types.values():
		if f.effect == FarmItemData.Effect.TOOL:
			continue  # (polish-01 item 28: tools are Iwao's, at the tool shop)
		var locked: bool = f.unlock_level > game.level
		var have: int = int(game.farm_items.get(String(f.id), 0))
		var item: FarmItemData = f
		w.card(f.icon, "%s  ×%d" % [tr(f.display_name), have], (tr("Level %d") % f.unlock_level) if locked else Money.t("%d銭") % f.price,
			not locked and game.coins >= f.price, func() -> void:  # (D188: how many, then Buy)
				BuyPopup.ask(hud, {"icon": item.icon, "title": tr(item.display_name), "owned": int(game.farm_items.get(String(item.id), 0)),
					"price": item.price, "coins": game.coins, "most": 99, "unit": Money.t(tr("%d銭 each")) % item.price,
					"note": tr("Takes away half of a growing crop's time left.") if item.effect != FarmItemData.Effect.TRAP else tr("Set it at a fishing spot; after a while it holds 3 of that water's catch.")},
					func(n: int) -> void: _buy_item(item, n)))
	w.note(tr("Fertilizer: hold it and move over growing crops; each use takes away half of the time left."))
	w.note(tr("Fish trap: set it at an open water's fishing spot; after a while it holds 3 of that water's catch."))


func _buy_item(f: FarmItemData, n: int = 3) -> void:
	var r: BackendResult = await ask(&"buy_farm_item", {"item": String(f.id), "count": maxi(1, n), "confirmed": true})  # (its buy window showed it all)
	if not r.accepted:
		return
	_sound(&"coin")
	if f.effect == FarmItemData.Effect.TOOL:  # (a tool: in the stack, nothing to hold; polish-03 #12: the store stays open)
		hud.toast(tr("%s ×%d: %d uses in all.") % [tr(f.display_name), n, MarketRules.tool_uses(game, String(f.id))])
		_refresh_window()
		return
	hold(String(f.id))  # (polish-03 #12: the store stays open)
	_refresh_window()
	if f.effect == FarmItemData.Effect.TRAP:
		hud.toast(tr("A fish trap in hand: click a fishing spot to set it."))
	else:
		hud.toast(tr("%s in hand: move over growing crops.") % tr(f.display_name))


func _store_animals(w: CatalogWindow) -> void:
	_build_cards(w, true)
	w.note(tr("More animals and a bigger pen: click the pen on the farm."))


## D510c (the owner: "fix Tama's store's animal pens and factories, and build mode, to fit what changed"): one card a
## kind, as in Hibi Town: its picture and name, what it makes, how many stand, and its price, or why another can't be
## bought yet (the ones there fully upgraded first; the one bought placed first). The ones for sale first, then the ones
## waiting on an upgrade, then those for later levels. Upgrades and animals are in each building's own window.
func _build_cards(w: CatalogWindow, animals: bool) -> void:
	w.click_hint = tr("Click to buy")  # (D846)
	var rows: Array = []
	for d: FarmBuildingData in MarketRules.farm_buildings():
		if (d.kind == "pen") != animals:
			continue
		var id: String = String(d.id)
		var block: StringName = MarketRules.copy_block(game, id)
		var order: int = 2 if game.level < d.unlock_level else (1 if block != &"" else 0)
		rows.append([order, d.unlock_level, d])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for row: Array in rows:
		var d: FarmBuildingData = row[2]
		var id: String = String(d.id)
		var built: int = MarketRules.copies_built(game, id)
		var price: int = MarketRules.copy_price(game, id)
		var block: StringName = MarketRules.copy_block(game, id)
		var sub: String = (tr("Level %d") % d.unlock_level) if game.level < d.unlock_level else (tr("Place the one you have first")
			if block == &"waiting" else (tr("Upgrade it fully first") if block == &"upgrade" else Money.t("%d銭") % price))
		var bid: String = id
		var card: Button = w.card(String(FARM_ICONS.get(id, d.icon)), tr(d.display_name), sub,
			block == &"" and game.level >= d.unlock_level and game.coins >= price, func() -> void:
				var r: BackendResult = await ask(&"pay_build_cart", {"items": [{"key": "building:" + bid, "qty": 1}]})
				if r.accepted:
					_sound(&"coin")
					hud.toast(tr("Bought: it waits in your storehouse. Place it with Build."))
					_refresh_window(), Color("ffd27a"), func() -> void: open_building_info(bid, tr(d.display_name)))
		if built > 0:
			BuildShop.tag(card, tr("%d built") % built, Color("8a6a3a"))
		var line: String = farm_building_line(id)
		if not line.is_empty():
			BuildShop.what_line(card, line)


## D510c: what a farm building is for, in a few words: a factory's first goods ("Makes Iburigakko, Smoked ayu…"), a
## pen's animal and what it gives ("Hens · Egg").
func farm_building_line(id: String) -> String:
	var base: String = MarketRules.base_of(id)
	if MarketRules.ANIMALS.has(base):
		var product: ItemData = game.items.get(StringName(String(MarketRules.ANIMALS[base].product))) as ItemData
		return tr("Gives %s") % (tr(product.display_name) if product != null else String(MarketRules.ANIMALS[base].product))
	var made: Array[String] = []
	for r: RecipeData in _recipes_for(base):
		var out: ItemData = game.items.get(r.output) as ItemData
		if out != null and not made.has(tr(out.display_name)):
			made.append(tr(out.display_name))
	if made.is_empty():
		return ""
	return tr("Makes %s") % (", ".join(made.slice(0, 2)) + (" …" if made.size() > 2 else ""))


func _store_workshops(w: CatalogWindow) -> void:
	_build_cards(w, false)
	w.note(tr("Upgrades and what to make: click the factory on the farm."))


## D505 (the owner: "factory and pen cards should show that thing, not its goods"): an animal's own picture.
const _ANIMAL_ART: Dictionary = {"chicken_coop": "animal_a01_chicken", "cow_barn": "animal_a02_cow", "duck_house": "animal_a05_duck",
	"goat_shed": "animal_a07_goat", "sheep_fold": "animal_a08_sheep", "rabbit_hutch": "animal_a09_rabbit"}
func _animal_icon(pen: String, fallback: String) -> String:
	var art: String = String(_ANIMAL_ART.get(pen, ""))
	return art if not art.is_empty() and Icons.get_icon(art) != null else String(FARM_ICONS.get(pen, fallback))


## A workshop's picture: its first recipe's product.
func _workshop_icon(ws: StringName) -> String:
	var list: Array[RecipeData] = _recipes_for(String(ws))
	return String(list[0].output) if not list.is_empty() else "star"


## D505 (the owner: "a tree's details should show the tree, not the fruit"): the tree, what it bears and how often.
func _tree_info(t: TreeData) -> bool:
	var fruit: ItemData = game.items.get(t.fruit) as ItemData
	var lines: Array = []
	lines.append([String(t.fruit), tr("Bears"), "%s ×%d" % [tr(fruit.display_name) if fruit != null else String(t.fruit), t.fruit_count]])
	var also_item: ItemData = game.items.get(t.also) as ItemData
	if also_item != null and t.also_count > 0:  # (D583)
		lines.append([String(t.also), tr("Also gives"), "%s ×%d" % [tr(also_item.display_name), t.also_count]])
	lines.append(["clock", tr("First fruit, then again every"), "%s · %s" % [_time_words(t.first_seconds), _time_words(t.regrow_seconds)]])
	lines.append(["coin", tr("A sapling"), Money.t("%d銭") % t.sapling_cost])
	lines.append(["storehouse", tr("You have"), "×%d" % int(game.saplings.get(String(t.id), 0))])
	lines.append(["land", tr("Stands on"), tr("Grass and paths on the farm")])
	lines.append(["star", tr("Opens at"), tr("Level %d") % t.unlock_level])
	var card := InfoCard.new()
	card.icon_id = _tree_icon(t)
	card.title_text = tr(t.display_name)
	card.lines = lines
	card.preview = load(t.model) as PackedScene if ResourceLoader.exists(t.model) else null
	add_child(card)
	return true


## D505: a tree's own picture (tree_<id>, from its model), else its fruit.
func _tree_icon(t: TreeData) -> String:
	return "tree_" + String(t.id) if Icons.get_icon("tree_" + String(t.id)) != null else String(t.fruit)


func _store_decor(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to buy")  # (D846)
	for e: Dictionary in catalog.entries:
		if String(e.kind) != "decor":
			continue
		var locked: bool = int(e.unlock) > game.level
		w.card("catalog_" + String(e.id), tr(String(e.name)), (tr("Level %d") % int(e.unlock)) if locked else Money.t("%d銭") % int(e.cost),
			not locked and game.coins >= int(e.cost), func() -> void:
				_ask_buy_decor(e))  # (polish-03 #12: the store stays open; D901: how many first)
	_rare_cards(w, "tree")  # (D505: the rare trees, maple and cherry, are decorations)


func _store_sell(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to sell one")  # (D846)
	var any: bool = false
	for item: ItemData in _sorted_items(-1):
		var n: int = game.count(item.id)
		if n <= 0 or MarketRules.is_building_material(game, String(item.id)):
			continue  # (D750, the owner: materials are kept for upgrades and crafting: never sold)
		any = true
		var it: ItemData = item
		w.card(String(item.id), "%s  ×%d" % [tr(item.display_name), n], Money.t(tr("Sell 1 · %d銭")) % item.price, true,
			func() -> void: _sell_goods(it, 1))
	if not any:
		w.note(tr("The storehouse is empty."))
	else:
		w.note(tr("Click a good to sell one at its base price. Orders always pay more."))


func _sell_goods(item: ItemData, n: int) -> void:
	var r: BackendResult = await ask(&"sell_goods", {"item": String(item.id), "count": n})
	if r.accepted:
		_sound(&"coin")
		hud.toast(Money.t(tr("Sold %d %s: +%d銭")) % [n, tr(item.display_name), int(r.data.paid)])


# --- the orchard and the gathering edge (phase 4b, D89) ---------------------------------------------------------------

static func orchard_key(index: int) -> String:
	return "orchard:%d" % index


static func gather_key(index: int, place: StringName = &"farm") -> String:
	return "gather:%d" % index if place == &"farm" else "gather:%s:%d" % [place, index]  # (the farm's old keys stay)


func _gather(p: PlaceBase, index: int) -> void:
	var key := gather_key(index, p.place_id)
	if CatchRules.is_chased(game, key):  # (D512: an animal is chased, not just taken)
		await _chase(p, index)
		return
	var left: int = MarketRules.gather_left(game, key)
	if left > 0:
		hud.toast(tr("It grows back in %s.") % OrderRings.time_text(left))
		return
	var find: ForestFindData = MarketRules.forest_find(game, key) if p.place_id in [&"forest", &"mountain"] else null
	var r: BackendResult = await ask(&"gather", {"spot": key})  # (polish-02 #31: the rules know what stands there)
	_show_drop(r)  # (D223: a material or tool found)
	if not r.accepted:
		return
	if find != null:  # (D511: the tool at work on it, then it goes; it grows back on its own time)
		_tool_hint(p, p.piece_nodes[index], false)
		await _tool_work(p.piece_nodes[index], _tool_icon(find))
		_vanish(p.piece_nodes[index])
	if bool(r.data.get("nothing", false)):
		hud.toast(tr("Nothing this time."))
		_sound(&"click")
		return
	if bool(r.data.get("bonus", false)):
		hud.toast(tr("Lucky: twice as much!"))
	var material: String = String(r.data.item)
	var tier: int = int(r.data.get("tier", 0))
	if tier >= RarityTier.Tier.RARE:  # (a rare find told, in its tier's name)
		var t := load("res://data/rarity/%s.tres" % String(RarityTier.Tier.keys()[tier]).to_lower()) as RarityTier
		hud.toast(tr("%s find: %s!") % [tr(t.display_name) if t != null else "", Icons.name_of(material)])
		_sound(&"chime")
	_sound(&"pop")
	if p.place_id in [&"forest", &"mountain"]:  # (D471: what the forest and the mountain give, in a find card)
		notify("find", "%s ×%d" % [Icons.name_of(material), int(r.data.count)], _to_storehouse(material), "", material)  # (D598; D792: it, blinking)
	_shake(p.piece_nodes[index])  # (the spot rustles as it gives: after the rule said yes)
	var at: Vector3 = p.piece_nodes[index].position + Vector3(0, 1.2, 0)
	p.float_pop(at, material, "+%d" % int(r.data.count))
	_fly_from(p, at, material, "storehouse", int(r.data.count))
	var extra: String = String(r.data.get("extra", ""))
	if not extra.is_empty():  # (D599: an iron ore or clay with the stones)
		notify("find", "%s ×1" % Icons.name_of(extra), _to_storehouse(extra), "", extra)
		p.float_pop(at + Vector3(0.5, 0.4, 0), extra, "+1")
		_fly_from(p, at, extra, "storehouse", 1)


# --- D511 (the owner: "hovering shows the tool for that object; a click shows the tool working on it, then it goes
# small so the player knows it is done") -----------------------------------------------------------------------------

## The find standing at a node of the woods or the mountain (null elsewhere, or while it grows back).
func _find_at(p: PlaceBase, node: Node3D) -> ForestFindData:
	if p == null or node == null or not (p.place_id in [&"forest", &"mountain"]) or not p.piece_nodes.has(node):
		return null
	var i: int = p.piece_nodes.find(node)
	if p.layout.pieces[i].kind != PlacePiece.Kind.GATHER:
		return null
	var key: String = gather_key(i, p.place_id)
	return MarketRules.forest_find(game, key) if MarketRules.gather_left(game, key) <= 0 else null


## The picture of what a find takes: its tool's, or the food that calms an animal.
func _tool_icon(find: ForestFindData) -> String:
	var tool: FarmItemData = game.farm_item_types.get(find.tool) as FarmItemData
	return String(tool.icon) if tool != null else String(find.tool)


func _tool_name(find: ForestFindData) -> String:
	var tool: FarmItemData = game.farm_item_types.get(find.tool) as FarmItemData
	if tool != null:
		return tr(tool.display_name)
	var food: ItemData = game.items.get(find.tool) as ItemData
	return tr(food.display_name) if food != null else String(find.tool)


## The tool's picture floating over a find while the mouse is on it (on), gone again (off).
func _tool_hint(p: PlaceBase, node: Node3D, on: bool) -> void:
	if node == null or not is_instance_valid(node):
		return
	var old: Node = node.get_node_or_null("ToolHint")
	if old != null:
		old.queue_free()
	var find: ForestFindData = _find_at(p, node) if on else null
	if find == null:
		return
	var sp := Sprite3D.new()
	sp.name = "ToolHint"
	sp.texture = Icons.best(_tool_icon(find))
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.no_depth_test = true
	sp.render_priority = 10
	sp.pixel_size = 0.006
	# (D1065, the owner: "hovering a mountain animal, the goat feed over it is too big": an animal's node is drawn 3x
	# (D512) and the picture grew with it; now its own size whatever its holder's, and a little smaller over animals)
	sp.scale = Vector3.ONE / maxf(node.scale.y, 0.01) * (0.7 if node.has_meta(&"big") else 1.0)
	sp.position = Vector3(0, _top_of(node) + 0.6, 0) / maxf(node.scale.y, 0.01)
	node.add_child(sp)
	if not UiMotion.is_reduced():  # (a soft bob)
		var t := sp.create_tween().set_loops()
		t.tween_property(sp, ^"position:y", sp.position.y + 0.15, 0.5).set_trans(Tween.TRANS_SINE)
		t.tween_property(sp, ^"position:y", sp.position.y, 0.5).set_trans(Tween.TRANS_SINE)


## How tall a node's meshes stand (its own space), for what floats over it.
func _top_of(node: Node3D) -> float:
	var top: float = 1.0
	for m: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh != null and mi.is_visible_in_tree():
			top = maxf(top, (mi.transform * mi.get_aabb()).end.y)
	return minf(top, 6.0)


## The tool at work: its picture comes down on the find three times (a chop, a dig, a cut), the find shaking at
## each blow. Waits until it is done.
func _tool_work(node: Node3D, icon: String) -> void:
	if node == null or not is_instance_valid(node):
		return
	var sp := Sprite3D.new()
	sp.texture = Icons.best(icon)
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.no_depth_test = true
	sp.render_priority = 10
	sp.pixel_size = 0.0065
	var parent: Node3D = node.get_parent() as Node3D
	parent.add_child(sp)
	var top: float = _top_of(node) * node.scale.y
	var high: Vector3 = node.position + Vector3(0.6, top * 0.5 + 1.2, 0.3)
	var hit: Vector3 = node.position + Vector3(0.2, top * 0.35 + 0.3, 0.3)
	sp.position = high
	if not UiMotion.is_reduced():
		for k: int in 3:
			var t := sp.create_tween()
			t.tween_property(sp, ^"position", hit, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(sp, ^"position", high, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			await get_tree().create_timer(0.12).timeout
			_sound(&"knock")
			_shake(node)
			await t.finished
	sp.queue_free()


## The find shrinks away (and stays hidden until it grows back: _show_orchard).
func _vanish(node: Node3D) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.set_meta(&"vanishing", true)
	node.set_meta(&"grown", false)
	var rest: Vector3 = node.scale
	var t := node.create_tween()
	t.tween_property(node, ^"scale", rest * 0.05, 0.0 if UiMotion.is_reduced() else 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		node.visible = false
		node.scale = rest  # (its own size back for when it returns: an animal stays 3x, D512)
		if node.has_meta(&"home"):  # (a chased animal comes back where it lives)
			node.position = node.get_meta(&"home")
		var mo: AnimalMotion = _motion_of(node)  # (D1055: its model too, from wherever it ran)
		if mo != null:
			mo.go_home()
		node.remove_meta(&"vanishing"))


# --- D512 (the owner: "catching an animal: touched, it runs and hides; keep after it till you get it; sometimes it
# gets away; caught, keep it as a pet or sell it") ---------------------------------------------------------------------

var _chasing: bool = false
## D1055 (the owner: "caught one by one"): the animal being chased now (others wait until it is caught or gets away, or
## the player leaves it alone for a while)
var _chase_node: Node3D
var _chase_until: float = 0.0
const CHASE_HOLD: float = 25.0


## The model that moves for an animal's spot (its own model, the live one, or the bug on its tree), with its motion.
func _motion_of(node: Node3D) -> AnimalMotion:
	for path: String in ["Live/AnimalMotion", "AnimalMotion", "Bug/AnimalMotion"]:
		var m := node.get_node_or_null(path) as AnimalMotion
		if m != null:
			return m
	return null


func _chase(p: PlaceBase, index: int) -> void:
	if _chasing:
		return
	var key := gather_key(index, p.place_id)
	var left: int = MarketRules.gather_left(game, key)
	if left > 0:
		hud.toast(tr("It comes back in %s.") % OrderRings.time_text(left))
		return
	var node: Node3D = p.piece_nodes[index]
	var now_s: float = Time.get_ticks_msec() / 1000.0
	if _chase_node != null and is_instance_valid(_chase_node) and _chase_node != node and _chase_node.visible and now_s < _chase_until:
		var after: ForestFindData = _chase_node.get_meta(&"chase_find", null) as ForestFindData
		hud.toast(tr("One at a time: you're after the %s.") % (tr(after.display_name) if after != null else tr("animal")))
		return
	_chasing = true
	var r: BackendResult = await ask(&"chase", {"spot": key})
	if not r.accepted:
		_chasing = false
		_show_drop(r)
		return
	var find: ForestFindData = _find_by_id(String(r.data.find))
	_chase_node = node
	node.set_meta(&"chase_find", find)
	_chase_until = now_s + CHASE_HOLD
	var mo: AnimalMotion = _motion_of(node)
	var body: Node3D = mo.model if mo != null else node
	var bug: bool = find != null and find.group == &"critter"  # (D1061: by what it is, not by its model's parts)
	if r.data.has("fled"):  # (it runs off and hides, or a bug flies to another tree: after it again)
		_sound(&"click")
		p.float_text(p.to_local(body.global_position) + Vector3(0, 1.4, 0), "!", Color("ffd27a"))
		hud.toast(tr("It flew to another tree! After it.") if bug else tr("It ran off and hid! After it."))
		await _run_off(p, node, mo, bug, false)
		_chasing = false
		return
	if r.data.has("escaped"):
		_sound(&"click")
		var where: String = tr("It flew off over the trees.") if bug else (tr("It ran into the cave.") if p.place_id == &"mountain" else tr("It ran off into the undergrowth."))
		await _run_off(p, node, mo, bug, true)
		_chase_node = null
		_chasing = false
		if bug:  # (the spot is its tree: only the bug goes, the tree stays)
			_show_orchard(p)
		else:
			_vanish(node)
		if int(r.data.count) > 0:
			hud.toast(where + " " + tr("It left something behind."))
			var at0: Vector3 = node.position + Vector3(0, 1.2, 0)
			p.float_pop(at0, String(r.data.item), "+1")
			_fly_from(p, at0, String(r.data.item), "storehouse", 1)
		else:
			hud.toast(where + " " + tr("It got away."))
		return
	_chase_node = null
	_chasing = false
	_sound(&"chime")  # (caught: after the rules said yes)
	var at: Vector3 = p.to_local(body.global_position) + Vector3(0, 1.2, 0)
	if bug:
		_show_orchard(p)
	else:
		_vanish(node)
	if int(r.data.count) > 0:
		p.float_pop(at, String(r.data.item), "+%d" % int(r.data.count))
		_fly_from(p, at, String(r.data.item), "storehouse", int(r.data.count))
	if find != null and not bool(r.data.get("bug", false)):
		open_catch(find)


## D1055 (the owner: "they run, not teleport; into the cave means it got away; a bug jumps to another tree"): the
## animal runs (its walk at a run) a few metres away from the player and stops, watchful; one that gets away runs into
## the mountain's cave, or off into the woods; a bug flies in an arc to another tree, or away over the trees.
func _run_off(p: PlaceBase, node: Node3D, mo: AnimalMotion, bug: bool, away: bool) -> void:
	if mo == null or mo.model == null:
		if not away:
			_dash(p, node)
		return
	var body: Node3D = mo.model
	var from: Vector3 = body.global_position
	var cam: Camera3D = p.get_viewport().get_camera_3d()
	var off := Vector3(from.x - cam.global_position.x, 0, from.z - cam.global_position.z).normalized() if cam != null else Vector3.FORWARD
	var to: Vector3
	if bug:
		var tree: Vector3 = Vector3.INF if away else _other_tree(p, node, from)
		if tree == Vector3.INF:  # (away: up and off over the trees)
			to = from + off * 9.0 + Vector3.UP * 7.0
		else:
			to = tree
	elif away and p.place_id == &"mountain" and WILD_SITES.has(&"mountain"):  # (into the cave's mouth)
		var mouth: Vector2 = WILD_SITES[&"mountain"][0]
		to = p.to_global(Vector3(mouth.x, 0.0, mouth.y))
		if Vector2(to.x - from.x, to.z - from.z).length() > 45.0:
			to = from + off.rotated(Vector3.UP, randf_range(-0.6, 0.6)) * 14.0
	else:
		var a: float = randf_range(-0.9, 0.9)  # (away from the player, a little to one side)
		to = from + off.rotated(Vector3.UP, a) * (randf_range(4.5, 7.0) if not away else 14.0)
	if not bug and p.terrain != null:
		var local_to: Vector3 = p.to_local(to)
		to.y = p.to_global(Vector3(local_to.x, p.terrain.height(local_to.x, local_to.z), local_to.z)).y
	if UiMotion.is_reduced():
		body.global_position = to
		return
	_dust(p, p.to_local(from))
	mo.run_to(to, 6.0 if bug else (4.5 if not away else 5.5))
	var waited: float = 0.0
	while is_instance_valid(mo) and mo.model != null and waited < 4.0:  # (until it is there, or 4 s at most)
		var done: bool = false
		mo.ran.connect(func() -> void: done = true, CONNECT_ONE_SHOT)
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
		if done or body.global_position.distance_to(to) < 0.4:
			break
	if not bug and not away and is_instance_valid(body):
		_dust(p, p.to_local(body.global_position))


## A puff of dust where an animal sets off or stops (the woods' floor kicked up).
func _dust(p: PlaceBase, at: Vector3) -> void:
	for i: int in 5:
		var a: float = i * TAU / 5.0
		p.float_text(at + Vector3(cos(a) * 0.3, 0.2, sin(a) * 0.3), "·", Color(0.78, 0.7, 0.56, 0.8))


## D1055: another old tree near a bug, where it lands: the nearest other critter tree or woods tree 4–15 m away
## (INF if none): on its trunk, on the camera's side.
func _other_tree(p: PlaceBase, own: Node3D, from: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_d: float = INF
	for i: int in p.layout.pieces.size():
		if i >= p.piece_nodes.size() or p.piece_nodes[i] == null or p.piece_nodes[i] == own:
			continue
		var piece: PlacePiece = p.layout.pieces[i]
		var g: String = MarketRules.group_of(piece) if piece.kind == PlacePiece.Kind.GATHER else MarketRules.clearing_group(piece)
		if not g in ["critter", "wood", "tree"]:
			continue
		var n: Node3D = p.piece_nodes[i]
		if not n.is_visible_in_tree():
			continue
		var d: float = Vector2(n.global_position.x - from.x, n.global_position.z - from.z).length()
		if d >= 4.0 and d <= 15.0 and d < best_d:
			best_d = d
			best = n.global_position
	if best == Vector3.INF:
		return best
	var cam: Camera3D = p.get_viewport().get_camera_3d()
	var side := Vector3(cam.global_position.x - best.x, 0, cam.global_position.z - best.z).normalized() if cam != null else Vector3.BACK
	return best + side * 0.45 + Vector3.UP * 1.3


func _find_by_id(id: String) -> ForestFindData:
	for f: ForestFindData in MarketRules.all_finds():
		if String(f.id) == id:
			return f
	return null


## The animal's picture: animal_<its model's name> (animal_fox, animal_deer…), else what it gives.
func animal_icon(find: ForestFindData) -> String:
	return Icons.find_picture(find)


## D512: the choice for an animal just caught (or one still waiting): keep it as a pet, or sell it.
func open_catch(find: ForestFindData) -> void:
	var card := CatchCard.new()
	card.icon_id = animal_icon(find)
	card.title_text = tr("You caught a %s!") % tr(find.display_name)
	var t := load("res://data/rarity/%s.tres" % String(RarityTier.Tier.keys()[int(find.tier)]).to_lower()) as RarityTier
	if t != null:
		card.tier_text = tr(t.display_name)
		card.tier_colour = t.colour.lightened(0.2)
	card.price = CatchRules.SELL[clampi(int(find.tier), 0, CatchRules.SELL.size() - 1)]
	var id: String = String(find.id)
	card.on_keep = func() -> void:
		var r: BackendResult = await ask(&"keep_catch", {"find": id})
		if r.accepted:
			_sound(&"chime")
			hud.toast(tr("%s now lives on your farm.") % tr(find.display_name))
			var farm := places.places.get(&"farm") as FarmBase
			if farm != null and farm.life != null:
				farm.life.refresh_pets()
		else:
			_show_drop(r)
	card.on_sell = func() -> void:
		var r: BackendResult = await ask(&"sell_catch", {"find": id})
		if r.accepted:
			_sound(&"coin")
			hud.toast(Money.t(tr("Sold: +%d銭")) % int(r.data.paid))
	add_child(card)


## It dashes 3–5 m away, low and fast, and crouches there.
func _dash(p: PlaceBase, node: Node3D) -> void:
	if node == null or not is_instance_valid(node):
		return
	if not node.has_meta(&"home"):
		node.set_meta(&"home", node.position)
	var a: float = randf() * TAU
	var to: Vector3 = node.position + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 5.0)
	if p.terrain != null:
		to.y = p.terrain.height(to.x, to.z)
	var t := node.create_tween()
	t.tween_property(node, ^"position", to, 0.0 if UiMotion.is_reduced() else 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var rest: Vector3 = node.scale
	t.tween_property(node, ^"scale", Vector3(rest.x * 1.1, rest.y * 0.75, rest.z * 1.1), 0.12)  # (crouched, hiding)
	t.tween_property(node, ^"scale", rest, 0.4)


# --- D517 (the owner: "the player can use kokoro to wish for items, goods… at the temple") ------------------------------

## D933: the temple window's first wishes tab (Donations 0, Release 1 come before).
const WISH_TAB_FIRST: int = 2
const WISH_TABS: Array = [["shop", "Goods", ItemData.Kind.PRODUCT], ["daikon", "Crops", ItemData.Kind.CROP],
	["persimmon", "Fruit", ItemData.Kind.FRUIT], ["ayu", "Fish", ItemData.Kind.FISH], ["wood", "Materials", ItemData.Kind.MATERIAL]]


## D712 (the owner: "the town hall is where the player requests land deeds: materials, coins, kokorozuke and a wait"):
## one deed at a time: what it needs (have / need, red while short), the wait, Request; then its time left, and Collect.
## D1057 (the owner: "a floating icon over the building"): over the town hall, the paper waiting there (the deed or the
## permit), bobbing like the other ready markers; nothing while none is.
func _town_hall_marker(p: PlaceBase) -> void:
	if not p.has_meta(&"town_hall_index"):
		var found: int = -1
		for i: int in p.layout.pieces.size():
			var pc: PlacePiece = p.layout.pieces[i]
			if pc.has_meta(&"service") and String(pc.get_meta(&"service")) == "town_hall":
				found = i
		p.set_meta(&"town_hall_index", found)
	var idx: int = int(p.get_meta(&"town_hall_index"))
	if idx < 0 or idx >= p.piece_nodes.size() or p.piece_nodes[idx] == null:
		return
	var node: Node3D = p.piece_nodes[idx]
	if not node.has_meta(&"marker_top"):
		node.set_meta(&"marker_top", maxf(4.0, PlaceBase._size_of(node).y + 0.6))
	var icon: String = "land_deed" if _deed_ready() else ("mountain_permit" if _permit_ready() else "")
	_marker(node, icon, float(node.get_meta(&"marker_top")), "", false, true)


## D1057: the town hall's land deed / Mountain permit drawn up and waiting to be collected.
func _deed_ready() -> bool:
	return TownServices.deed_left(game) == 0


func _permit_ready() -> bool:
	return game.mountain.has("permit") and int((game.mountain.permit as Dictionary).get("ready_at", 0)) <= game.now()


func open_town_hall(at_tab: int = 0) -> void:
	var w := CatalogWindow.new()
	w.title = tr("Town hall")
	w.info_for = open_info
	w.tab_width = 180.0
	# (D1057, the owner: "a dot on the section when it's ready to collect"): each tab's dot when its paper is ready
	w.tabs = [["land_deed", tr("Land deeds"), _fill_town_hall, func() -> bool: return _deed_ready()],
		["land", tr("Mountain permits"), _fill_permits, func() -> bool: return _permit_ready()]]  # (D772)
	w.tab = at_tab
	open_window(w)


## D1069 (the owner: "this should have the mountain's area map to open, like the land office's map"): the mountain's
## 3 x 3 areas as a map (north at the top): open ones green with how much is cleared, the ones that can open next in gold
## (a click opens one with a permit, or says what it still needs), the rest dim (an open area beside them first).
func _mountain_map() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	box.add_child(_plain(tr("The mountain's areas"), 12, Color("ffd27a")))
	# D1075 (the owner: "like the land office's map"): the mountain from above (MountainMap), its areas over it
	var map: Control = MOUNTAIN_MAP.new()
	map.set(&"game", game)
	map.set(&"photo", _mountain_photo())
	var lv: int = MountainClear.level_for_next(game)
	map.set(&"on_pick", func(area: int) -> void:
		if game.level < lv:
			hud.toast(tr("The next area of the mountain needs Town level %d.") % lv)
			return
		if game.count(&"mountain_permit") < 1:
			hud.toast(tr("It takes a Mountain permit: request one below."))
			return
		var res: BackendResult = await ask(&"mountain_open", {"area": area})
		if res.accepted:
			_sound(&"fanfare")
			hud.toast(tr("A new area of the mountain is open: clear it!"))
			_refresh_window()
		else:
			hud.toast(_reason(res.error)))
	box.add_child(map)
	box.add_child(_plain(tr("Permits in hand: %d") % game.count(&"mountain_permit") + "  ·  " + tr("Click a gold area to open it."), 10,
		Color(UiPanel.TEXT, 0.75)))
	box.set_meta(&"no_card", true)
	return box


const MOUNTAIN_MAP: GDScript = preload("res://src/ui/game/mountain_map.gd")  # (D1075; by path: a new class)
const MOUNTAIN_PHOTO_FILE: String = "user://mountain_map.png"
var _mtn_photo: Texture2D = null
var _mtn_snap_place: Node = null


## The mountain's photo from above: the last one taken (kept in a file between plays), null before the first visit.
func _mountain_photo() -> Texture2D:
	if _mtn_photo == null and FileAccess.file_exists(MOUNTAIN_PHOTO_FILE):
		var img := Image.load_from_file(MOUNTAIN_PHOTO_FILE)
		if img != null:
			_mtn_photo = ImageTexture.create_from_image(img)
	return _mtn_photo


## D1075: on the mountain, a photo of it from straight above (north up, its terrace filling the frame), taken once a
## visit a moment after arriving (what is cleared shows) and kept.
func _snap_mountain(p: PlaceBase) -> void:
	if p == null or not p.is_inside_tree() or place() != p:
		return
	var t: Rect2 = MountainClear.TERRACE
	var vp := SubViewport.new()
	vp.size = Vector2i(900, int(round(900.0 * t.size.y / t.size.x)))
	vp.world_3d = p.get_world_3d()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = t.size.x
	cam.near = 1.0
	cam.far = 400.0
	vp.add_child(cam)
	add_child(vp)
	var mid: Vector3 = p.to_global(Vector3(t.get_center().x, 0.0, t.get_center().y))
	cam.global_position = Vector3(mid.x, mid.y + 150.0, mid.z)
	cam.rotation_degrees = Vector3(-90.0, 0.0, 0.0)  # (north up, as the areas are drawn)
	cam.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return
	img.save_png(MOUNTAIN_PHOTO_FILE)
	_mtn_photo = ImageTexture.create_from_image(img)


## D772: a Mountain permit (to open the next area of the mountain), drawn up like a land deed: what it takes, the wait,
## and Collect; the mountain's areas cleared so far.
func _fill_permits(w: CatalogWindow) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 14)
	var pic := TextureRect.new()
	pic.texture = Icons.best("mountain_permit")
	pic.custom_minimum_size = Vector2(72, 72)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_plain(tr("A Mountain permit, sealed by the town hall"), 13, Color("ffd27a")))
	var done: int = 0
	var opened: int = (game.mountain.get("open", [MountainClear.FIRST]) as Array).size()
	for a: int in MountainClear.GRID.x * MountainClear.GRID.y:
		if MountainClear.area_done(game, a):
			done += 1
	var why: Label = _wrapped(tr("Each permit opens a new area of the mountain, beside one you have cleared. You have %d.") % game.count(&"mountain_permit")
		+ "  " + tr("Areas cleared: %d/%d  ·  open: %d") % [done, MountainClear.GRID.x * MountainClear.GRID.y, opened]
		+ "  " + tr("The next needs Town level %d.") % MountainClear.level_for_next(game), 10, UiPanel.TEXT)
	why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(why)
	head.add_child(col)
	w.row(head)
	w.row(_mountain_map())  # (D1069: the mountain's areas, opened from here)
	var m: Dictionary = game.mountain
	if m.has("permit"):
		var left: int = maxi(0, int((m.permit as Dictionary).get("ready_at", 0)) - game.now())
		if left > 0:
			w.row(Icons.amount("clock", tr("Being drawn up: ready in %s") % OrderRings.time_text(left), 28.0, UiPanel.TEXT))
			return
		var take: Button = UiStyle.button(tr("Collect your permit"), 12)
		take.pressed.connect(func() -> void:
			var r: BackendResult = await ask(&"permit_collect", {})
			if r.accepted:
				_sound(&"fanfare")
				hud.toast(tr("A Mountain permit, sealed: into the storehouse."))
				_refresh_window())
		w.row(take)
		return
	w.row(_plain(tr("It needs"), 11, Color(UiPanel.TEXT, 0.7)))
	var bad := Color(1.0, 0.5, 0.45)
	var pairs: Array = [["coin", "%d/%d" % [mini(game.coins, MountainClear.PERMIT_COINS), MountainClear.PERMIT_COINS], UiStyle.GOOD if game.coins >= MountainClear.PERMIT_COINS else bad],
		["kokorozuke", "%d/%d" % [mini(game.fox, MountainClear.PERMIT_KOKORO), MountainClear.PERMIT_KOKORO], UiStyle.GOOD if game.fox >= MountainClear.PERMIT_KOKORO else bad]]
	var can: bool = game.coins >= MountainClear.PERMIT_COINS and game.fox >= MountainClear.PERMIT_KOKORO
	for id: Variant in MountainClear.PERMIT_ITEMS:
		var have: int = game.count(StringName(String(id)))
		var need: int = int(MountainClear.PERMIT_ITEMS[id])
		pairs.append([String(id), "%d/%d" % [mini(have, need), need], UiStyle.GOOD if have >= need else bad])
		can = can and have >= need
	var needs := HFlowContainer.new()
	needs.add_theme_constant_override(&"h_separation", 18)
	for pr: Array in pairs:
		needs.add_child(Icons.amount(String(pr[0]), String(pr[1]), 30.0, pr[2]))
	needs.set_meta(&"no_card", true)
	w.row(needs)
	w.row(Icons.amount("clock", tr("Drawn up in %s") % OrderRings.time_text(MountainClear.PERMIT_WAIT), 26.0, UiPanel.TEXT))
	var ask_b: Button = UiStyle.button(tr("Request a Mountain permit"), 12)
	ask_b.disabled = not can
	ask_b.pressed.connect(func() -> void:
		var r: BackendResult = await ask(&"permit_request", {})
		if r.accepted:
			_sound(&"chime")
			hud.toast(tr("The town hall is drawing up your Mountain permit."))
			_refresh_window())
	w.row(ask_b)


func _fill_town_hall(w: CatalogWindow) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 14)
	var pic := TextureRect.new()
	pic.texture = Icons.best("land_deed")
	pic.custom_minimum_size = Vector2(72, 72)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_plain(tr("A land deed, drawn up and sealed by the town hall"), 13, Color("ffd27a")))
	var why: Label = _wrapped(tr("Land deeds buy more land at the land office. You have %d.") % game.count(&"land_deed"), 10, UiPanel.TEXT)
	why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(why)
	head.add_child(col)
	w.row(head)
	var left: int = TownServices.deed_left(game)
	if left > 0:
		w.row(Icons.amount("clock", tr("Being drawn up: ready in %s") % OrderRings.time_text(left), 28.0, UiPanel.TEXT))
		return
	if left == 0:
		var take: Button = UiStyle.button(tr("Collect your land deed"), 12)
		take.icon = Icons.best("land_deed")
		take.add_theme_constant_override(&"icon_max_width", 26)
		take.pressed.connect(func() -> void:
			var r: BackendResult = await ask(&"deed_collect", {})
			if r.accepted:
				_sound(&"fanfare")
				hud.fly("land_deed", get_viewport().get_visible_rect().size * 0.5, "storehouse", 1)
				hud.toast(tr("A land deed, sealed: into the storehouse."))
				_refresh_window())
		w.row(take)
		return
	var price: Vector2i = TownServices.deed_price(game)
	w.row(_plain(tr("It needs"), 11, Color(UiPanel.TEXT, 0.7)))
	var bad := Color(1.0, 0.5, 0.45)
	var pairs: Array = [["coin", "%d/%d" % [mini(game.coins, price.x), price.x], UiStyle.GOOD if game.coins >= price.x else bad],
		["kokorozuke", "%d/%d" % [mini(game.fox, price.y), price.y], UiStyle.GOOD if game.fox >= price.y else bad]]
	var can: bool = game.coins >= price.x and game.fox >= price.y
	for id: Variant in TownServices.DEED_ITEMS:
		var have: int = game.count(StringName(String(id)))
		var need: int = int(TownServices.DEED_ITEMS[id])
		pairs.append([String(id), "%d/%d" % [mini(have, need), need], UiStyle.GOOD if have >= need else bad])
		can = can and have >= need
	var needs := HFlowContainer.new()
	needs.add_theme_constant_override(&"h_separation", 18)
	for pr: Array in pairs:
		needs.add_child(Icons.amount(String(pr[0]), String(pr[1]), 30.0, pr[2]))
	needs.set_meta(&"no_card", true)
	w.row(needs)
	var ask_b: Button = UiStyle.button(tr("Request a land deed"), 12)  # (D1016: sealed at once, no waiting)
	ask_b.icon = Icons.best("land_deed")
	ask_b.add_theme_constant_override(&"icon_max_width", 26)
	ask_b.disabled = not can
	ask_b.pressed.connect(func() -> void:
		var r: BackendResult = await ask(&"deed_request", {})
		if r.accepted:
			_sound(&"fanfare")
			hud.fly("land_deed", get_viewport().get_visible_rect().size * 0.5, "storehouse", 1)
			hud.toast(tr("A land deed, sealed: into the storehouse."))
			_refresh_window())
	w.row(ask_b)
	w.note(tr("Each deed the town hall issues makes the next a little dearer."))


var _permit_told: bool = false  # (D1057)
var _deed_told: bool = false


func open_temple(item_id: String = "", donations_first: bool = false) -> void:
	var w := CatalogWindow.new()
	w.title = tr("The old temple") + "  ·  " + tr("Wishes")
	w.info_for = open_info
	# (D830: the donation boxes of every temple and shrine, first when they hold something)
	w.tabs.append(["coin", tr("Donations"), _fill_donations, func() -> bool: return TempleRules.has_any(game)])
	w.tabs.append(["hotaru", tr("Release"), _fill_release])  # (D918: hōjōe)
	for t: Array in WISH_TABS:
		var kind: int = int(t[2])
		w.tabs.append([String(t[0]), tr(String(t[1])), func(win: CatalogWindow) -> void: _fill_wishes(win, kind)])
	var it: ItemData = game.items.get(StringName(item_id)) as ItemData
	# (D933: the wishes' tabs come after Donations and Release: WISH_TAB_FIRST; a wish link opens the first of them)
	w.tab = 0 if donations_first or (TempleRules.has_any(game) and it == null) else WISH_TAB_FIRST
	if it != null:  # (D811: on its tab, its card blinking)
		for k: int in WISH_TABS.size():
			if int(WISH_TABS[k][2]) == int(it.kind):
				w.tab = k + WISH_TAB_FIRST
		w.highlight = tr(it.display_name)
	open_window(w)


## D918 (the owner: "the animals and bugs in storage"): hōjōe, the old rite of setting creatures free at a temple:
## each a kokorozuke and a little more of the Mythic's favour (Blessed: crops grow faster…); fireflies light a firefly
## evening (more visitors at night).
func _fill_release(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to set them free")
	w.note(tr("Set caught creatures free at the temple (hōjōe): each gives kokorozuke and a little more blessing, every 4 a building material; fireflies light up a firefly evening, and more visitors come at night."))
	var any: bool = false
	for it: ItemData in game.items.values():
		var id: String = String(it.id)
		if not TempleRules.releasable(game, id) or game.count(it.id) <= 0:
			continue
		any = true
		var item: ItemData = it
		w.card(id, tr(it.display_name), "×%d" % game.count(it.id), true, func() -> void:
			BuyPopup.ask(hud, {"icon": String(item.id), "title": tr(item.display_name), "owned": game.count(item.id), "price": 0,
				"coins": 0, "most": game.count(item.id), "buy_text": tr("Set free"),
				"unit": Money.t(tr("Each: +%d心付, a little blessing")) % TempleRules.release_kokoro(String(item.id), 1),
				"gain": func(n: int) -> String:  # (D930: what comes back for n)
					var t: String = Money.t(tr("You get: +%d心付")) % TempleRules.release_kokoro(String(item.id), n)
					var mats: int = TempleRules.release_materials(n)
					return t + (("  " + tr("+%d building materials") % mats) if mats > 0 else ("  " + tr("(a material for every %d)") % TempleRules.RELEASE_PER_MATERIAL))},
				func(n: int) -> void: _release(String(item.id), n)))
	if not any:
		w.note(tr("No creatures in the storehouse: catch bugs and wild hares in the forest and the mountain (the net, the trap)."))


func _release(id: String, n: int) -> void:
	var r: BackendResult = await ask(&"temple_release", {"item": id, "count": n})
	if not r.accepted:
		return
	_sound(&"chime")
	var mats: String = ""
	for m: Variant in (r.data.get("items", {}) as Dictionary):
		mats += "  %s ×%d" % [Icons.name_of(String(m)), int(r.data.items[m])]
	hud.toast((tr("Set free: a firefly evening begins!") if bool(r.data.fireflies) else tr("Set free: the temple's blessing grows."))
		+ Money.t("  +%d心付") % int(r.data.kokoro) + mats)
	hud.fly("kokorozuke", get_viewport().get_visible_rect().size * 0.5, "kokorozuke", 4)
	_refresh_window()


## D830: what the temples' donation boxes hold (coins by day, kokorozuke by night, now and then a material), each
## temple's, and Collect.
func _fill_donations(w: CatalogWindow) -> void:
	var t: Dictionary = TempleRules.total(game)
	w.note(tr("Customers who pray at your temples and shrines leave a donation: coins by day, kokorozuke by night, now and then a material."))
	var row := HFlowContainer.new()  # (D919: what the boxes hold wraps inside the window)
	row.add_theme_constant_override(&"h_separation", 18)
	row.add_theme_constant_override(&"v_separation", 8)
	row.set_meta(&"no_card", true)
	row.add_child(Icons.amount("coin", Money.t("%d銭") % int(t.coins), 30.0, Color("ffd27a")))
	row.add_child(Icons.amount("kokorozuke", Money.t("%d心付") % int(t.kokoro), 30.0, Color(0.7, 0.85, 1.0)))
	for id: Variant in (t.items as Dictionary):
		row.add_child(Icons.item_tile(String(id), "×%d" % int(t.items[id]), 44.0))
	var b: Button = UiStyle.button(tr("Collect the donations"), 12)
	UiStyle.kind(b, &"primary")
	b.disabled = not TempleRules.has_any(game)
	b.pressed.connect(func() -> void:
		var r: BackendResult = await ask(&"temple_collect", {"temple": ""})
		if r.accepted:
			_sound(&"coin")
			hud.fly("coin", get_viewport().get_visible_rect().size * 0.5, "coins", 6)
			hud.toast(Money.t(tr("Donations collected: +%d銭 +%d心付")) % [int(r.data.coins), int(r.data.kokoro)])
			_temple_markers()
		_refresh_window())
	row.add_child(b)
	w.row(row)
	w.note(tr("Prayers so far: %d") % int(t.prayers))
	var market := places.places.get(&"market") as MarketBase if places != null else null
	if market == null or market.visitors == null:
		return
	if market.visitors.temples().is_empty():
		w.note(tr("No temple or shrine in your market yet: build the Inari shrine, a small shrine or a jizō (Build)."))
		return
	for tp: Array in market.visitors.temples():
		var bx: Dictionary = TempleRules.box(game, String(tp[0]))
		var d: BuildPieceData = (market.world.grid.pieces[tp[0]].data as BuildPieceData) if market.world.grid.pieces.has(tp[0]) else null
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 12)
		var art: String = MarketBuilder._art_id(d) if d != null else "shrine"  # (the market shop's own picture for it)
		line.add_child(Icons.amount(art, tr(d.display_name) if d != null else "", 36.0))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(sp)
		line.add_child(_plain(Money.t("%d銭  ·  %d心付") % [int(bx.get("coins", 0)), int(bx.get("kokoro", 0))] + "  ·  " + tr("%d prayers") % int(bx.get("prayers", 0)), 10, Color(UiPanel.TEXT, 0.8)))
		w.row(line)


## D832 (the owner: "first unlock the mother ship: add a ticket office to unlock it"): the ticket office: the island's
## ship and what chartering it takes, or, once chartered, the way across.
func open_ticket_office() -> void:
	var w := CatalogWindow.new()
	w.title = tr("Ship ticket office")
	w.tabs = [["ship", tr("The island's ship"), _fill_ticket_office]]
	if IslandRules.ship(game):  # (D839: its own tab, so the ship's button stays at the top of the first)
		w.tabs.append(["sea_glass", tr("Sea glass exchange"), _fill_sea_glass_exchange])
	open_window(w)


func _fill_ticket_office(w: CatalogWindow) -> void:
	w.note(tr("A ship sails from the port to the Lighthouse Island: an old fishing village across the sea, its lighthouse dark for years. Charter it once, and it carries you and the townsfolk across whenever you like."))
	if IslandRules.ship(game):
		var go: Button = UiStyle.button(tr("Sail to the island"), 13)
		UiStyle.kind(go, &"primary")
		go.pressed.connect(func() -> void:
			close_window()
			places.switch_to(&"island"))
		w.row(go)
		w.note(tr("Places restored: %d of %d") % [(game.island.get("restored", []) as Array).size(), IslandRules.places().size()])
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	row.add_child(Icons.amount("coin", Money.t("%d銭") % IslandRules.CHARTER_COINS, 28.0, Color("ffd27a")))
	for id: Variant in IslandRules.CHARTER_ITEMS:
		row.add_child(_info_amount(String(id), "%d/%d" % [game.count(StringName(String(id))), int(IslandRules.CHARTER_ITEMS[id])]))
	row.custom_minimum_size = Vector2(0, 84)  # (the goods' names under their pictures: room before the button)
	row.set_meta(&"no_card", true)
	w.row(row)
	var open_now: bool = IslandRules.is_open(game)
	if not open_now:
		w.row(Icons.amount("star", tr("Town level %d") % IslandRules.OPEN_LEVEL, 26.0, UiStyle.MUTED))
	var b: Button = UiStyle.button(tr("Charter the ship"), 13)
	UiStyle.kind(b, &"buy")
	b.disabled = not (open_now and game.coins >= IslandRules.CHARTER_COINS and Materials.has_all(game, IslandRules.CHARTER_ITEMS))
	b.pressed.connect(func() -> void:
		var r: BackendResult = await ask(&"island_charter", {})
		if r.accepted:
			_sound(&"fanfare")
			PlaceList.island_ship = true
			hud.toast(tr("The ship is yours: the Lighthouse Island is open (Map)."))
		_refresh_window())
	w.row(b)


## D839: the sea glass exchange: the island's own currency (gathered on its beaches, left by the sea's spirits at the
## temples at night, from the islet shrine) for its rare things.
func _fill_sea_glass_exchange(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to trade")  # (D846)
	w.note(tr("You have %d sea glass. Find it on the island's beaches; at night the sea's spirits leave it at your temples.") % game.count(&"sea_glass"))
	for k: int in IslandRules.TRADES.size():
		var t: Array = IslandRules.TRADES[k]
		var item := String(t[0])
		w.card(item, "%s ×%d" % [_name_of(item), int(t[1])], tr("%d sea glass") % int(t[2]), game.count(&"sea_glass") >= int(t[2]),
			func() -> void:
				var r: BackendResult = await ask(&"island_trade", {"trade": k})
				if r.accepted:
					_sound(&"coin")
					hud.toast("+%d %s" % [int(r.data.count), _name_of(item)])
				_refresh_window())


## D832: an island place's card: what it was and what restoring it gives, what it takes, Restore, its wait, Finish.
func open_island_place(p: IslandBase, id: String) -> void:
	var d: IslandPlaceData = IslandRules.place(id)
	if d == null:
		return
	var node: Node3D = p.view.node_of(id)
	var at: Vector3 = (node.global_position if node != null else Vector3.ZERO) + Vector3(0, 3.0, 0)
	hud.bubble.open(at, p.camera, func(b: ActionBubble) -> void: _island_card(b, p, id, d))


func _island_card(b: ActionBubble, p: IslandBase, id: String, d: IslandPlaceData) -> void:
	b.header("land", tr(d.display_name))
	b.text(tr(d.description))
	match IslandRules.status(game, id):
		"done":
			b.text(tr("Restored."))
			var yl: int = IslandRules.yield_left(game, id)  # (D836: what it makes)
			if yl == 0:
				b.action(d.yield_item, tr("Collect %d %s") % [d.yield_count, _name_of(d.yield_item)],
					func() -> void: _island_collect(p, id), true, "", &"primary")
			elif yl > 0:
				b.progress(1.0 - float(yl) / maxf(1.0, d.yield_hours * 3600.0), _time(yl))
		"working":
			b.progress(1.0 - float(IslandRules.left(game)) / maxf(1.0, float(d.seconds)), _time(IslandRules.left(game)))
		"ready":
			b.action("star", tr("Finish"), func() -> void: _island_finish(p, id), true, "", &"primary")
		"later":
			b.text(tr("Restore the places before it first."))
		"level":
			b.text(tr("Opens at Town level %d") % d.unlock_level)
		"open":
			var need_list: Array = [["coin", game.coins, d.coins]]  # (D914: one compact row, not a tall list)
			if d.kokoro > 0:
				need_list.append(["kokorozuke", game.fox, d.kokoro])
			for item: Variant in d.items:
				need_list.append([String(item), game.count(StringName(String(item))), int(d.items[item])])
			b.needs(need_list)
			var can: bool = game.coins >= d.coins and game.fox >= d.kokoro and Materials.has_all(game, d.items)
			b.action("build", tr("Restore") + "  ·  " + _time(d.seconds), func() -> void: _island_restore(p, id), can, "", &"primary")


## D925: the island's places in their order: restored (✓), being restored (its time left), the next one (what it
## asks, its Go there: to it on the island, the arrow over it), and the ones after (their level).
func _island_places_list(w: CatalogWindow, these: PackedStringArray = PackedStringArray()) -> void:
	w.row(_plain(tr("The island's places"), 11, Color(UiPanel.TEXT, 0.7)))
	for d: IslandPlaceData in IslandRules.places():
		var id: String = String(d.id)
		var st: String = IslandRules.status(game, id)
		var this_goal: bool = these.has(id)  # (D926: the goal's own places: marked)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		var mark: String = {"done": "check", "working": "clock", "ready": "star", "open": "build", "level": "star", "later": "land"}.get(st, "land")
		var pic := TextureRect.new()
		pic.texture = Icons.best(mark)
		pic.material = Icons.glow_material(&"active" if st in ["open", "ready"] else &"default")
		pic.custom_minimum_size = Vector2(26, 26)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(pic)
		var words: String = {"done": tr("Restored"), "working": tr("Being restored: %s left") % _time(IslandRules.left(game)),
			"ready": tr("Ready to finish"), "open": tr("Next to restore"), "level": tr("Next: opens at Town level %d") % d.unlock_level,
			"later": tr("Later")}.get(st, "")
		var name_l: Label = _plain(("▶ " if this_goal else "") + tr(d.display_name) + "  ·  " + words, 11,
			Color("ffd27a") if st in ["open", "ready"] else (UiStyle.GOOD if st == "done" else Color(UiPanel.TEXT, 0.6)))
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_l)
		if st in ["open", "ready", "working"]:
			var go: Button = UiStyle.button(tr("Go there"), 10)
			var pid: String = id
			go.pressed.connect(func() -> void: _go_island_place(pid))
			row.add_child(go)
		w.row(row)


## D925: to the island, the view on a place, the arrow over it (its card opens with a click).
func _go_island_place(id: String) -> void:
	close_window()
	if not IslandRules.can_go(game):
		open_ticket_office()
		return
	await _arrive(&"island")
	var isl := places.places.get(&"island") as IslandBase
	var n: Node3D = isl.view.node_of(id) if isl != null and isl.view != null else null
	if n == null:
		return
	isl.camera.target_position = Vector3(n.global_position.x, 0.0, n.global_position.z)
	isl.camera.target_zoom = minf(isl.camera.target_zoom, 0.35)
	_point_world(n)


func _island_collect(p: IslandBase, id: String) -> void:
	var r: BackendResult = await ask(&"island_collect", {"place": id})
	if r.accepted:
		hud.bubble.close()
		_sound(&"harvest")
		hud.toast("+%d %s" % [int(r.data.count), _name_of(String(r.data.item))])
		p.view.sync()


func _island_restore(p: IslandBase, id: String) -> void:
	var r: BackendResult = await ask(&"island_restore", {"place": id})
	if r.accepted:
		hud.bubble.close()
		_sound(&"knock")
		hud.toast(tr("The restoration has begun: come back when it is done."))
		p.view.sync()


func _island_finish(p: IslandBase, id: String) -> void:
	var r: BackendResult = await ask(&"island_finish", {"place": id})
	if not r.accepted:
		return
	hud.bubble.close()
	_sound(&"fanfare")
	p.view.sync()
	var d: IslandPlaceData = IslandRules.place(id)
	hud.toast(tr("%s is restored!") % tr(d.display_name) + ("  " + tr("%s has come back.") % _who_name(String(r.data.resident)) if not String(r.data.resident).is_empty() else ""))
	if bool(r.data.get("finale", false)):
		hud.toast(tr("The lighthouse shines again over the sea."))


## D838: the chartered island ship moored off the ticket office: a big Edo cargo ship (sengoku-bune) on the nearest
## open water (the sea or the lake), side on to the office; gone when there is no office or no charter.
const ISLAND_SHIP_MODEL: String = "res://assets/models/world/ship_sengoku_a.glb"
const ISLAND_SHIP_SCALE: float = 0.5  # (beside the town's buildings, not a giant)
const ISLAND_SHIP_ROOM: float = 6.5   # (open water all round it, metres)
var _island_ship: Node3D
var _island_ship_office: String = ""


func _sync_island_ship() -> void:
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.world == null or market.terrain == null:
		return
	var office: Node3D = null
	var office_uid: String = ""
	if IslandRules.ship(game):
		for uid: Variant in market.world.grid.pieces:
			var e: Dictionary = market.world.grid.pieces[uid]
			var d: BuildPieceData = e.data
			if d != null and d.id == &"ship_ticket_office" and not bool(e.get("bp", false)):
				office = market.world.nodes.get(uid) as Node3D
				office_uid = String(uid)
				break
	if office == null or not is_instance_valid(office):
		if _island_ship != null and is_instance_valid(_island_ship):
			_island_ship.queue_free()
		_island_ship = null
		_island_ship_office = ""
		return
	if _island_ship != null and is_instance_valid(_island_ship) and _island_ship_office == office_uid:
		_island_ship.position.y = LookDev.WATER_LEVEL - 0.15 + 0.05 * sin(Time.get_ticks_msec() / 1400.0)  # (rocking gently)
		return
	if _island_ship != null and is_instance_valid(_island_ship):
		_island_ship.queue_free()
	var at := Vector3.INF
	var from: Vector3 = office.position
	for ring: int in range(6, 40, 2):  # (the nearest open water, the sea or the lake: never the river's narrow bed)
		for k: int in 24:
			var a: float = k * TAU / 24.0
			var p := Vector3(from.x + cos(a) * ring, 0.0, from.z + sin(a) * ring)
			var deep := true
			for j: int in 9:
				var q: Vector3 = Vector3.ZERO if j == 8 else Vector3(cos(j * TAU / 8.0), 0, sin(j * TAU / 8.0)) * ISLAND_SHIP_ROOM
				if market.terrain.height(p.x + q.x, p.z + q.z) > LookDev.WATER_LEVEL - 0.35:
					deep = false
					break
			if deep:
				at = p
				break
		if at != Vector3.INF:
			break
	if at == Vector3.INF or not ResourceLoader.exists(ISLAND_SHIP_MODEL):
		return
	var ship: Node3D = (load(ISLAND_SHIP_MODEL) as PackedScene).instantiate()
	ship.name = "IslandShip"
	ship.scale = Vector3.ONE * ISLAND_SHIP_SCALE
	ship.position = Vector3(at.x, LookDev.WATER_LEVEL - 0.15, at.z)
	var to_office := Vector3(from.x - at.x, 0, from.z - at.z)
	ship.rotation.y = atan2(to_office.x, to_office.z) + PI / 2.0  # (side on to the office: moored)
	ship.set_meta(&"tooltip", tr("The island's ship"))
	market.add_child(ship)
	ToonMaterials.apply(ship)
	_island_ship = ship
	_island_ship_office = office_uid


## D832: the island's places' signs and a notice when a restoration is done.
var _island_told: String = ""


var _yields_told: Array[String] = []


func _island_tick() -> void:
	var full: Array[String] = IslandRules.yields_ready(game)  # (D836: told once when a basket fills)
	for id: String in full:
		if not _yields_told.has(id):
			var yd: IslandPlaceData = IslandRules.place(id)
			hud.toast(tr("On the island: %s has %s to collect.") % [tr(yd.display_name), _name_of(yd.yield_item)])
	_yields_told = full
	var w: Dictionary = game.island.get("working", {})
	if w.is_empty():
		_island_told = ""
		return
	var id := String(w.get("id", ""))
	if IslandRules.status(game, id) == "ready" and _island_told != id:
		_island_told = id
		var d: IslandPlaceData = IslandRules.place(id)
		notify("ready", tr("%s is ready to finish on the island") % tr(d.display_name) + "  ·  " + tr("click to go there"), func() -> void:
			places.switch_to(&"island"), "", "land")


## D830: a coin over a temple whose donation box holds something (shown at the market), gone when it is empty.
func _temple_markers() -> void:
	var market := places.places.get(&"market") as MarketBase if places != null else null
	if market == null or market.visitors == null or market.world == null:
		return
	for tp: Array in market.visitors.temples():
		var node := market.world.nodes.get(tp[0]) as Node3D
		if node == null:
			continue
		var bx: Dictionary = TempleRules.box(game, String(tp[0]))
		var has: bool = int(bx.get("coins", 0)) > 0 or int(bx.get("kokoro", 0)) > 0 or not (bx.get("items", {}) as Dictionary).is_empty()
		_marker(node, "coin" if has else "", 3.2, ("%d" % int(bx.get("coins", 0))) if has else "")


func _fill_wishes(w: CatalogWindow, kind: int) -> void:
	w.click_hint = tr("Click to wish for it")  # (D846)
	var left: int = WishRules.wishes_left(game)
	w.header(Icons.amount("kokorozuke", Money.t(tr("Offer kokorozuke and wish for one thing: %d心付 · wishes left today: %d")) % [game.kokorozuke, left], 24.0, Color(0.7, 0.85, 1.0)))
	for item: ItemData in _sorted_items(kind):
		if not WishRules.can_wish_for(game, item):
			continue
		var it: ItemData = item
		var price: int = WishRules.price(item)
		w.card(String(item.id), tr(item.display_name), Money.t("%d心付") % price, left > 0 and game.kokorozuke >= price, func() -> void:
			BuyPopup.ask(hud, {"icon": String(it.id), "title": tr(it.display_name), "owned": game.count(it.id), "price": price,
				"coins": game.kokorozuke, "kokoro": true, "most": WishRules.WISH_MOST, "buy_text": tr("Wish"),
				"unit": Money.t(tr("One · %d心付")) % price, "note": tr("Your wish is granted at once, into the storehouse.")},
				func(n: int) -> void: _make_wish(it, n)), Color(0.7, 0.85, 1.0))
	if left <= 0:
		w.note(tr("No wishes left today: the temple listens again tomorrow."))


func _make_wish(item: ItemData, n: int) -> void:
	var r: BackendResult = await ask(&"make_wish", {"item": String(item.id), "count": n})
	if not r.accepted:
		_show_drop(r)
		return
	_sound(&"rin")  # (the temple's bell: after the rules granted it)
	hud.toast(tr("Your wish is granted: %s ×%d") % [tr(item.display_name), n])
	hud.fly(String(item.id), get_viewport().get_visible_rect().size * 0.5, "storehouse", mini(n, 5))
	_refresh_window()


# --- D514 (the owner: "in the woods and the mountain, a lake and a cave where the player puts animal traps; success or
# not, by the skill points") -----------------------------------------------------------------------------------------

## Where each place's trap site is (x, z), its model and size, and its three trap spots' offsets.
const WILD_SITES: Dictionary = {
	&"forest": [Vector2(-44.0, -4.0), "res://assets/models/world/farm_fish_pond.glb", 1.7],
	&"mountain": [Vector2(-14.0, 6.0), "res://assets/models/world/cave_a.glb", 1.5],
}
const TRAP_OFFSETS: Array[Vector2] = [Vector2(-2.6, 2.4), Vector2(0.0, 3.4), Vector2(2.6, 2.4)]
var _wtrap_nodes: Dictionary = {}  # "wtrap:<place>:<n>" -> Node3D (the spot; its trap model while set)


func _show_wild_traps(p: PlaceBase) -> void:
	if not WILD_SITES.has(p.place_id):
		return
	var spec: Array = WILD_SITES[p.place_id]
	var at: Vector2 = spec[0]
	var ground: float = p.terrain.height(at.x, at.y) if p.terrain != null else 0.0
	if p.get_node_or_null("WildTrapSite") == null:
		var site := Node3D.new()
		site.name = "WildTrapSite"
		site.position = Vector3(at.x, ground, at.y)
		var model := (load(String(spec[1])) as PackedScene).instantiate() as Node3D
		model.scale = Vector3.ONE * float(spec[2])
		site.add_child(model)
		site.set_meta(&"tooltip", tr(String(WildTrapRules.SITE_NAMES[String(p.place_id)])))
		p.add_child(site)
		ToonMaterials.apply(site)
		MeshMerge.merge(model, true)  # (D958: the trap site's model (a lake shore, a cave mouth) ~1,400 pieces: one a material)
		for n: int in WildTrapRules.SPOTS:
			var spot := Node3D.new()
			spot.name = "TrapSpot%d" % n
			var off: Vector2 = TRAP_OFFSETS[n]
			var y: float = (p.terrain.height(at.x + off.x, at.y + off.y) if p.terrain != null else 0.0) - ground
			spot.position = Vector3(off.x, y, off.y)
			var pad := MeshInstance3D.new()  # (a little ring of trodden earth: where a trap goes)
			var disc := CylinderMesh.new()
			disc.top_radius = 0.55
			disc.bottom_radius = 0.6
			disc.height = 0.05
			pad.mesh = disc
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.42, 0.33, 0.22)
			pad.material_override = m
			spot.add_child(pad)
			site.add_child(spot)
			_wtrap_nodes[WildTrapRules.key(String(p.place_id), n)] = spot
	for n: int in WildTrapRules.SPOTS:
		var key: String = WildTrapRules.key(String(p.place_id), n)
		var spot: Node3D = _wtrap_nodes.get(key) as Node3D
		if spot == null or not is_instance_valid(spot):
			continue
		var left: int = WildTrapRules.left(game, key)
		var trap: Node3D = spot.get_node_or_null("Trap") as Node3D
		if left >= 0 and trap == null:
			trap = (load("res://assets/models/items/fish_trap.glb") as PackedScene).instantiate() as Node3D
			trap.name = "Trap"
			trap.scale = Vector3.ONE * 2.0
			spot.add_child(trap)
			ToonMaterials.apply(trap)
		elif left < 0 and trap != null:
			trap.queue_free()
		spot.set_meta(&"tooltip", tr("Set a trap here") if left < 0 else (tr("Ready to check!") if left == 0 else tr("Trap set · %s") % OrderRings.time_text(left)))
		_marker(spot, "animal_net" if left == 0 else "", 1.6, "", false, true)


## The trap spot under the mouse in the woods or on the mountain ("" for none).
func _wtrap_under(p: PlaceBase) -> String:
	if not WILD_SITES.has(p.place_id):
		return ""
	var mine: Dictionary = {}
	for k: Variant in _wtrap_nodes:
		if String(k).get_slice(":", 1) == String(p.place_id) and is_instance_valid(_wtrap_nodes[k]):
			mine[k] = _wtrap_nodes[k]
	return _id_under(mine)


func _wild_trap(p: PlaceBase, key: String) -> void:
	var left: int = WildTrapRules.left(game, key)
	if left > 0:
		hud.toast(tr("Trap set · %s") % OrderRings.time_text(left))
		return
	if left < 0:
		var r: BackendResult = await ask(&"set_wild_trap", {"spot": key})
		_show_drop(r)
		if r.accepted:
			_sound(&"knock")
			hud.toast(tr("Trap set: come back in %s.") % _time_words(int(r.data.ready) - game.now()))
			_show_wild_traps(p)
		return
	var c: BackendResult = await ask(&"check_wild_trap", {"spot": key})
	if not c.accepted:
		_show_drop(c)
		return
	_show_wild_traps(p)
	var spot: Node3D = _wtrap_nodes.get(key) as Node3D
	var at: Vector3 = spot.global_position + Vector3(0, 1.0, 0) if spot != null else Vector3.ZERO
	if c.data.has("empty"):
		_sound(&"click")
		hud.toast(tr("The trap was empty this time."))
		return
	if c.data.has("find"):
		_sound(&"chime")
		var find: ForestFindData = _find_by_id(String(c.data.find))
		if find != null:
			open_catch(find)
		return
	_sound(&"pop")
	p.float_pop(at, String(c.data.item), "+%d" % int(c.data.count))
	_fly_from(p, at, String(c.data.item), "storehouse", int(c.data.count))


## A short rustle: a wobble side to side and a small squash, back to rest (nothing when motion is reduced).
func _shake(node: Node3D) -> void:
	if node == null or not is_instance_valid(node) or UiMotion.is_reduced():
		return
	var rest_rot: Vector3 = node.rotation
	var rest_scale: Vector3 = node.scale
	var t := node.create_tween()
	for k: int in 4:
		t.tween_property(node, ^"rotation:z", rest_rot.z + (0.09 if k % 2 == 0 else -0.09) * (1.0 - k * 0.2), 0.06)
	t.tween_property(node, ^"rotation:z", rest_rot.z, 0.06)
	var sq := node.create_tween()
	sq.tween_property(node, ^"scale", rest_scale * Vector3(1.08, 0.9, 1.08), 0.08)
	sq.tween_property(node, ^"scale", rest_scale, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## An orchard plot's bubble: saplings owned to plant (and Buy saplings), a growing tree's time, Pick when it bears.
func open_orchard(p: PlaceBase, index: int) -> void:
	if fits_held(p, index):
		use_held(p, index)
		return
	var key := orchard_key(index)
	hud.bubble.open(p.piece_nodes[index].position + Vector3(0, 1.2, 0), p.camera, func(b: ActionBubble) -> void:
		var g: float = MarketRules.fruit_progress(game, key)
		if g < 0.0:
			var any: bool = false
			for t: TreeData in _sorted_trees():
				var have: int = int(game.saplings.get(String(t.id), 0))
				if have <= 0:
					continue
				any = true
				var tree: TreeData = t
				b.action(String(t.fruit), tr(t.display_name), func() -> void:
					hold("sapling:" + String(tree.id))
					_plant_tree(p, index, String(tree.id)), true, "×%d" % have, &"default", 46.0, true)
			if not any:
				b.header("sapling", tr("An empty orchard plot"))
			b.action("shop", tr("Buy saplings"), func() -> void: open_farm_store(1), true, "", &"buy", 46.0, true)
			return
		var t: TreeData = game.tree_types.get(StringName(game.orchard[key].tree)) as TreeData
		b.header(String(t.fruit), tr(t.display_name))
		if g < 1.0:
			var picked: bool = int(game.orchard[key].get("picked_at", 0)) > 0
			var total: float = float(t.regrow_seconds if picked else t.first_seconds)
			b.progress(g, _time(int(ceil((1.0 - g) * total))))
			_rush_actions(b, "tree", key)  # (D499: trees can be rushed too)
		else:
			b.action("sickle", tr("Pick the fruit"), func() -> void:
				hold("sickle")
				_pick(p, index), true, "+%d" % t.fruit_count, &"primary", 52.0, true))


## The planted tree on free ground nearest the point (within a tree's reach), or "".
func free_tree_at(point: Vector3) -> String:
	var best: String = ""
	var best_d: float = 1.4
	for key: String in game.orchard:
		if not key.begins_with("tree:"):
			continue
		var at: Vector3 = MarketRules.free_tree_position(key)
		var d: float = Vector2(at.x - point.x, at.z - point.z).length()
		if d < best_d:
			best_d = d
			best = key
	return best


## Why a tree can't be planted at a point of the farm (&"" when it can): not on water, a building, a field or a path.
func free_ground(p: PlaceBase, point: Vector3) -> StringName:
	if p.terrain != null and p.terrain.height(point.x, point.z) < -0.25:
		return &"not_here"
	if not Overlap.has_room(p, Rect2(point.x - 0.45, point.z - 0.45, 0.9, 0.9)):  # (polish-01 item 21: the trunk's ground)
		return &"not_here"
	var pts: PackedVector2Array = p.layout.walk_points
	var links: PackedInt32Array = p.layout.walk_links
	for i: int in range(0, links.size() - 1, 2):
		var a: Vector2 = pts[links[i]]
		var b: Vector2 = pts[links[i + 1]]
		if Geometry2D.get_closest_point_to_segment(Vector2(point.x, point.z), a, b).distance_to(Vector2(point.x, point.z)) < 1.5:
			return &"not_here"
	return &""


func _plant_free(p: PlaceBase, point: Vector3) -> void:
	var tree: String = held.trim_prefix("sapling:")
	var why: StringName = &"" if FarmLandRules.on_farm_land(game, Vector2(point.x, point.z)) else &"outside_land"  # (D630)
	if why != &"":
		hud.toast(_reason(why))
		return
	var r: BackendResult = await ask(&"plant_tree", {"plot": MarketRules.free_tree_key(point), "tree": tree})
	if r.accepted:
		_sound(&"knock")
		_show_orchard(p)
		if int(game.saplings.get(tree, 0)) <= 0 and held.begins_with("sapling:"):
			empty_hands()


## A tree on free ground: its fruit to pick, or how long it has left.
var _passed_tree: String = ""
var _busy_trees: Dictionary = {}


func open_free_tree(p: PlaceBase, key: String) -> void:
	var holder: Node3D = _free_tree_node(p, key)
	if holder == null:
		return
	if MarketRules.fruit_progress(game, key) >= 1.0 and MarketRules.care_needed(game, key).is_empty():
		hud.bubble.close()
		hold("sickle")  # (D815, the owner: "clicking a ripe tree puts the sickle in hand": then sweep the others)
		_passed_tree = key
		_pick_key(p, key, holder.position + Vector3(0, 2.2, 0))
		return
	hud.bubble.open(holder.position + Vector3(0, 2.4, 0), p.camera, func(b: ActionBubble) -> void:
		var t: TreeData = game.tree_types.get(StringName(game.orchard[key].tree)) as TreeData
		b.header(String(t.fruit), tr(t.display_name))
		var care: String = MarketRules.care_needed(game, key)
		if not care.is_empty():  # (polish-03 #18: what it needs, why, and the care itself)
			var icon: String = "care_" + care.replace("clear_shoots", "shoots")
			b.header(icon, tr("It needs care before it bears again: no fruit until then."))
			b.new_row()
			b.action(icon, tr(String(MarketRules.CARE_WORDS.get(care, GamePlay.plain_words(care)))) + "  ·  " + Money.t("%d銭") % MarketRules.CARE_COINS,
				func() -> void: _care(p, key, holder), game.coins >= MarketRules.CARE_COINS)  # (D631: a few coins)
			return
		var g: float = MarketRules.fruit_progress(game, key)
		var picked: bool = int(game.orchard[key].get("picked_at", 0)) > 0
		var total: float = float(t.regrow_seconds if picked else t.first_seconds)
		b.progress(g, _time(int(ceil((1.0 - g) * total))))
		if g < 1.0:
			_rush_actions(b, "tree", key))  # (D499: trees can be rushed too)


## Polish-03 #18: a plant's care given (after the rule said yes): a little sparkle, and it grows fruit again.
func _care(p: PlaceBase, key: String, holder: Node3D) -> void:
	var r: BackendResult = await ask(&"care_plant", {"plot": key})
	if not r.accepted:
		return
	if String(r.data.get("care", "")).is_empty():  # (D631: already done, by a keeper: nothing more to do)
		_show_orchard(p)
		hud.bubble.close()
		return
	_sound(&"chime")
	p.float_pop(holder.position + Vector3(0, 2.2, 0), "care_" + String(r.data.care).replace("clear_shoots", "shoots"), "")
	_shake(holder.get_node_or_null("Tree") as Node3D)
	_show_orchard(p)
	hud.bubble.close()


func _pick_key(p: PlaceBase, key: String, at: Vector3) -> void:
	var r: BackendResult = await ask(&"pick_fruit", {"plot": key})
	if not r.accepted:
		return
	var item: ItemData = game.items.get(StringName(r.data.item)) as ItemData
	_sound(&"harvest")  # (D621: a picking is a harvest)
	p.float_pop(at, String(item.id), "+%d" % int(r.data.count))
	_fly_from(p, at, String(item.id), "storehouse", int(r.data.count))
	if not String(r.data.get("also", "")).is_empty():  # (D583: the bamboo grove's bamboo too)
		p.float_pop(at + Vector3(0.6, 0.3, 0), String(r.data.also), "+%d" % int(r.data.also_count))
		_fly_from(p, at, String(r.data.also), "storehouse", int(r.data.also_count))
	_show_orchard(p)


## The holder node of a tree on free ground (made on first need), under the farm's "FreeTrees".
func _free_tree_node(p: PlaceBase, key: String) -> Node3D:
	var box: Node3D = p.get_node_or_null("FreeTrees") as Node3D
	if box == null:
		box = Node3D.new()
		box.name = "FreeTrees"
		p.add_child(box)
	var node_name: String = key.replace(":", "_").replace("-", "m")
	var holder: Node3D = box.get_node_or_null(node_name) as Node3D
	if holder == null and game.orchard.has(key):
		holder = Node3D.new()
		holder.name = node_name
		var at: Vector3 = MarketRules.free_tree_position(key)
		at.y = p.terrain.height(at.x, at.z) if p.terrain != null else 0.0
		holder.position = at
		holder.rotation.y = float(hash(key) % 628) / 100.0
		box.add_child(holder)
		p.apply_look(holder, key)  # (D570: the player's size for it)
	return holder


## A tree in its holder: the right model, its size as it grows (a sapling to full size before its first fruit), its
## fruit and the fruit's picture when it bears (D89; free ground too, D129).
func _grow_tree(holder: Node3D, key: String, hide_foot: bool) -> void:
	var t: TreeData = game.tree_types.get(StringName(game.orchard[key].tree)) as TreeData
	if t == null:
		return
	# D1014 (the owner: "the trees, bushes and flowers glow like the crops ready to harvest"): its fruit ready to pick
	# (no care wanted first): the ripe crops' twinkling stars over it
	_ready_sparkle(holder, MarketRules.fruit_progress(game, key) >= 1.0 and MarketRules.care_needed(game, key).is_empty())
	var tree_node := holder.get_node_or_null("Tree") as Node3D
	if tree_node == null or String(tree_node.get_meta(&"tree", "")) != String(t.id):
		if tree_node != null:
			tree_node.queue_free()
		var scene := load(t.model) as PackedScene
		if scene == null:
			return
		tree_node = scene.instantiate() as Node3D
		tree_node.name = "Tree"
		tree_node.set_meta(&"tree", String(t.id))
		holder.add_child(tree_node)
		ToonMaterials.apply(tree_node)
		if hide_foot:
			for foot: Node in tree_node.find_children("Foot*", "", true, false):  # (the plot is its foot)
				(foot as Node3D).visible = false
	var g: float = MarketRules.fruit_progress(game, key)
	var picked: bool = int(game.orchard[key].get("picked_at", 0)) > 0
	var size: float = 1.0 if picked else (0.5 if g < 0.34 else (0.75 if g < 0.67 else 1.0))  # (Hibi Town's three stages)
	tree_node.scale = Vector3.ONE * size
	var bears: bool = g >= 1.0
	for part: Node in tree_node.find_children("*", "Node3D", true, false):
		var n := String(part.name)
		if n.begins_with("Fruit") or n.begins_with("Calyx") or n.begins_with("Petal") or n.begins_with("Bloom"):
			(part as Node3D).visible = bears
	var care: String = MarketRules.care_needed(game, key)  # (polish-03 #18: the care it waits for, over it)
	_marker(holder, ("care_" + care.replace("clear_shoots", "shoots")) if not care.is_empty() else (String(t.fruit) if bears else ""),
		3.4 * size, "", false, true)


func _sorted_trees() -> Array[TreeData]:
	var out: Array[TreeData] = []
	for t: TreeData in game.tree_types.values():
		out.append(t)
	out.sort_custom(func(a: TreeData, b: TreeData) -> bool: return a.unlock_level < b.unlock_level)
	return out


func _plant_tree(p: PlaceBase, index: int, tree: String) -> void:
	var r: BackendResult = await ask(&"plant_tree", {"plot": orchard_key(index), "tree": tree})
	if r.accepted:
		_sound(&"knock")
		_show_orchard(p)
		if int(game.saplings.get(tree, 0)) <= 0 and held.begins_with("sapling:"):
			empty_hands()


func _pick(p: PlaceBase, index: int) -> void:
	var r: BackendResult = await ask(&"pick_fruit", {"plot": orchard_key(index)})
	if not r.accepted:
		return
	var item: ItemData = game.items.get(StringName(r.data.item)) as ItemData
	_sound(&"harvest")  # (D621: a picking is a harvest)
	var at: Vector3 = p.piece_nodes[index].position + Vector3(0, 2.2, 0)
	p.float_pop(at, String(item.id), "+%d" % int(r.data.count))
	_fly_from(p, at, String(item.id), "storehouse", int(r.data.count))
	if not String(r.data.get("also", "")).is_empty():  # (D583: the bamboo grove's bamboo too)
		p.float_pop(at + Vector3(0.6, 0.3, 0), String(r.data.also), "+%d" % int(r.data.also_count))
		_fly_from(p, at, String(r.data.also), "storehouse", int(r.data.also_count))
	_show_orchard(p)


## The trees on the orchard plots (a sapling grows to full size before its first fruit; the fruit shows only when it
## bears), the fruit's picture over a tree that bears, and the gathering spots smaller while they grow back.
func _show_orchard(p: PlaceBase) -> void:
	_show_wild_traps(p)  # (D514: the lake's and the cave's traps)
	for i: int in p.layout.pieces.size():
		var piece: PlacePiece = p.layout.pieces[i]
		if i >= p.piece_nodes.size() or p.piece_nodes[i] == null:
			continue
		var node: Node3D = p.piece_nodes[i]
		if piece.kind == PlacePiece.Kind.GATHER:
			@warning_ignore("confusable_local_declaration")
			var key: String = gather_key(i, p.place_id)
			var grown: bool = MarketRules.gather_left(game, key) <= 0
			var group: String = MarketRules.group_of(piece)
			if group == "wild_hive" and node.get_node_or_null("Bees") == null:  # (D515: wild bees buzz round their nest)
				var bees: Node3D = BeeSwarm.make()
				bees.name = "Bees"
				node.add_child(bees)
			if group == "wild_hive" and node.get_node_or_null("Bees") != null:
				(node.get_node("Bees") as GPUParticles3D).emitting = grown
			if p.place_id in [&"forest", &"mountain"] and not group in ["animal", "serow", "critter"]:
				# D511 (the owner: "after farming it disappears, and comes back after a cooldown"): gone while it grows
				# back; when it is back it grows in from small
				var was: bool = bool(node.get_meta(&"grown", true))
				if grown and not was:
					node.visible = true
					node.scale = Vector3.ONE * 0.2
					node.create_tween().tween_property(node, ^"scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				elif not grown and not node.has_meta(&"vanishing"):
					node.visible = false
				node.set_meta(&"grown", grown)
				continue
			# polish-03 #16: the thing itself: a tree or rock stays as it is (its cooldown only); plants grow back from
			# small; a hare runs off and comes back; an old tree's insect is shown on it while it is there
			if group in ["herb", "forage", "dig"]:
				node.scale = node.scale.lerp(Vector3.ONE * (1.0 if grown else 0.5), 0.2)
			elif group in ["animal", "serow"]:  # (a hare runs off, a serow wanders off; both come back)
				node.visible = grown
				if not node.has_meta(&"big"):  # (D512, the owner: "too small to see: 3x bigger")
					node.set_meta(&"big", true)
					node.scale *= 3.0
				if grown:  # (polish-04 #22: the animal that is there now, alive: its own model and motion)
					_live_at(p, node, MarketRules.forest_find(game, key), piece, 5.0 if group == "animal" else 4.0)  # (D1055: farther)
			if group == "critter":  # (polish-04 #22: the bug on its tree, fluttering, while it is there)
				_bug_at(node, MarketRules.forest_find(game, key) if grown else null)
			var find: ForestFindData = MarketRules.forest_find(game, key) if grown and group == "critter" and p is ForestBase else null
			_marker(node, String(find.item) if find != null else "", 3.6, "", false, true)
			continue
		if piece.kind == PlacePiece.Kind.FISHING:  # (a lock while its water is closed; its catch when it bites)
			var water: String = water_of(piece)
			var trap: int = MarketRules.trap_left(game, fishing_key(i))
			var trap_node: Node3D = node.get_node_or_null("Trap") as Node3D
			if trap >= 0 and trap_node == null:  # (the trap itself, at the pier's end, while it is set)
				trap_node = (load("res://assets/models/items/fish_trap.glb") as PackedScene).instantiate() as Node3D
				trap_node.name = "Trap"
				trap_node.scale = Vector3.ONE * 2.2
				trap_node.position = Vector3(0.0, 0.05, 1.0)
				trap_node.rotation_degrees = Vector3(0, 0, 70)
				node.add_child(trap_node)
				ToonMaterials.apply(trap_node)
			elif trap < 0 and trap_node != null:
				trap_node.queue_free()
			if not game.waters_open.has(water):
				_marker(node, "lock", 1.6, "", true)
			elif trap == 0:  # (a full trap: its catch, at any zoom: D99)
				_marker(node, _catch_icon(water), 1.6, "", false, true)
			elif trap > 0:
				_marker(node, "fish_trap", 1.6, "")
			elif MarketRules.fish_left(game, fishing_key(i), water) <= 0:
				_marker(node, _catch_icon(water), 1.6, "")
			else:
				_marker(node, "", 0.0, "")
			continue
		if piece.kind != PlacePiece.Kind.ORCHARD:
			continue
		var key := orchard_key(i)
		if not game.orchard.has(key):
			var gone := node.get_node_or_null("Tree") as Node3D
			if gone != null:
				gone.queue_free()
			_marker(node, "", 0.0, "")
			continue
		_grow_tree(node, key, true)
	if p is FarmBase:  # (the trees on free ground, D129; their own mound shows)
		for key: String in game.orchard:
			if key.begins_with("tree:"):
				var holder: Node3D = _free_tree_node(p, key)
				if holder != null:
					_grow_tree(holder, key, false)
		var box: Node3D = p.get_node_or_null("FreeTrees") as Node3D
		if box != null:
			for child: Node in box.get_children():
				var key: String = _free_key_of(String(child.name))
				if not game.orchard.has(key):
					child.queue_free()


## Polish-04 #22: a wild animal's spot shows the find that is there now, alive (AnimalMotion: it wanders a little
## round its spot, grazes, looks about, sleeps). The spot's own model is used when the find has none of its own.
func _live_at(p: PlaceBase, node: Node3D, find: ForestFindData, piece: PlacePiece, roam: float) -> void:
	var own: String = piece.model.resource_path if piece.model != null else ""
	var want: String = find.model if find != null and not find.model.is_empty() else own
	var live: Node3D = node.get_node_or_null("Live") as Node3D
	if want == own:
		if live != null:
			live.queue_free()
		_show_own(node, true)
		if node.get_node_or_null("AnimalMotion") == null and AnimalMotion.has_parts(node):
			_add_motion(p, node, node, roam)
		return
	if live != null and String(live.get_meta(&"model", "")) == want:
		return
	if live != null:
		live.queue_free()
	var scene := load(want) as PackedScene
	if scene == null:
		return
	live = scene.instantiate() as Node3D
	live.name = "Live"
	live.set_meta(&"model", want)
	node.add_child(live)
	ToonMaterials.apply(live)
	_show_own(node, false)
	_add_motion(p, live, live, roam)


func _show_own(node: Node3D, on: bool) -> void:
	for c: Node in node.get_children():
		if c is VisualInstance3D or (c is Node3D and String(c.name).begins_with("Anim")) or (c is Node3D and String(c.name) == "Body"):
			(c as Node3D).visible = on


func _add_motion(p: PlaceBase, model: Node3D, holder: Node, roam: float) -> void:
	var motion := AnimalMotion.new()
	motion.name = "AnimalMotion"
	motion.setup(model)
	motion.roam = roam
	motion.walk_speed = 0.6
	if p.place_id in [&"forest", &"mountain", &"island"]:  # (D1055: the woods' animals move wherever the camera sees them)
		motion.near = 400.0
	var terrain: WorldTerrain = p.terrain
	motion.ground = func(x: float, z: float) -> float: return terrain.height(x, z) if terrain != null else 0.0
	holder.add_child(motion)


## Polish-04 #22: the insect on an old tree while it is there: its own model on the trunk, its wings fluttering.
func _bug_at(node: Node3D, find: ForestFindData) -> void:
	var bug: Node3D = node.get_node_or_null("Bug") as Node3D
	var want: String = find.model if find != null else ""
	if want.is_empty():
		if bug != null:
			bug.queue_free()
		return
	if bug != null and String(bug.get_meta(&"model", "")) == want:
		return
	if bug != null:
		bug.queue_free()
	var scene := load(want) as PackedScene
	if scene == null:
		return
	bug = scene.instantiate() as Node3D
	bug.name = "Bug"
	bug.set_meta(&"model", want)
	bug.scale = Vector3.ONE * 4.0  # (a little bigger than life: seen from the farm's camera)
	bug.position = Vector3(0.3, 1.3, 0.3)
	bug.rotation.y = randf() * TAU
	node.add_child(bug)
	ToonMaterials.apply(bug)
	var motion := AnimalMotion.new()
	motion.name = "AnimalMotion"
	motion.setup(bug)
	motion.bug = true  # (D1061: a rigged bug has no wing parts to tell it by: it is one, it flies when chased)
	bug.add_child(motion)


static func _free_key_of(node_name: String) -> String:
	return node_name.replace("m", "-").replace("_", ":")


func _store_trees(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to buy")  # (D846)
	for t: TreeData in _sorted_trees():
		var locked: bool = t.unlock_level > game.level
		var have: int = int(game.saplings.get(String(t.id), 0))
		var tree: TreeData = t
		w.card(_tree_icon(t), "%s  ×%d" % [tr(t.display_name), have], (tr("Level %d") % t.unlock_level) if locked else Money.t("%d銭") % t.sapling_cost,
			not locked and game.coins >= t.sapling_cost, func() -> void:  # (D188: how many, then Buy)
				BuyPopup.ask(hud, {"icon": _tree_icon(tree), "title": tr(tree.display_name), "owned": int(game.saplings.get(String(tree.id), 0)),
					"price": tree.sapling_cost, "coins": game.coins, "most": 99, "unit": Money.t(tr("%d銭 a sapling")) % tree.sapling_cost,
					"note": tr("Plant it on any open grass: first fruit in %s, then %d fruit again every %s.") % [_time_words(tree.first_seconds), tree.fruit_count, _time_words(tree.regrow_seconds)]},
					func(n: int) -> void: _buy_saplings(tree, n)))
	w.note(tr("Saplings wait in your storehouse: plant them with Build (Place…). Each grows, then bears fruit again and again."))
	# (D505, the owner: "why are the maple and cherry trees here when they bear no fruit?": the rare trees are
	# decorations: they are sold in the Decorations tab)
	if place() is FarmBase:  # (polish-04 #12: tree build mode: only trees to place and move)
		var plant: Button = UiStyle.button(tr("Plant trees"), 11)
		plant.icon = Icons.best("sapling")
		plant.add_theme_constant_override(&"icon_max_width", 22)
		plant.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		plant.pressed.connect(func() -> void:
			close_window()
			build.start_tree_mode())
		w.row(plant)


## D188: several saplings, one request each (the server decides each).
func _buy_saplings(t: TreeData, n: int) -> void:
	for i: int in maxi(1, n):
		var r: BackendResult = await ask(&"buy_sapling", {"tree": String(t.id), "confirmed": true})  # (its buy window showed it all)
		if not r.accepted:
			break
	_sound(&"coin")
	# (polish-03 #10–12: bought into the storehouse, the store stays open; Build's Place… plants it, like any piece)
	hud.toast(tr("Bought: it waits in your storehouse. Place it with Build."))


## Words for a duration ("5 min", "2 h").
func _time_words(seconds: int) -> String:
	if seconds >= 3600:
		return tr("%d h") % int(round(seconds / 3600.0))
	return tr("%d min") % maxi(1, int(round(seconds / 60.0)))


func _buy_sapling(t: TreeData) -> void:
	var r: BackendResult = await ask(&"buy_sapling", {"tree": String(t.id)})
	if not r.accepted:
		return
	_sound(&"coin")
	# (polish-03 #10–12: bought into the storehouse, the store stays open; Build's Place… plants it, like any piece)
	hud.toast(tr("Bought: it waits in your storehouse. Place it with Build."))


# --- staff at work (game-flow.md v3 section 4; D90) -------------------------------------------------------------------
# Every few seconds each hired person does one thing of their job through the same requests the player makes (with
# "by": who, so the work teaches them): sellers take Common and Uncommon customers' orders and deliver them when the
# goods are in the storehouse (and restock: _helpers_restock); field hands harvest and replant the crop last grown; the
# orchard keeper picks fruit; the animal keeper feeds and collects; a workshop helper keeps its queue going (up to 20
# of a good); the gatherer gathers. Tsukumogami work every other round. Nothing here grants anything by itself.

var _staff_round: int = 0
var _staff_busy: bool = false


func _staff_work() -> void:
	if _staff_busy or game.staff.is_empty() or game.tutorial_active:
		return
	_staff_busy = true
	_staff_round += 1
	var farm := places.places.get(&"farm") as FarmBase
	for who: Variant in game.staff.keys():
		if not game.staff.has(who):
			continue
		var d: StaffData = game.staff_type(String(who))
		if d == null or (d.role == StaffData.Role.TSUKUMOGAMI and _staff_round % 2 == 1) or not game.on_shift(String(who)):
			continue  # (D527: off their shift)
		var job := String(game.staff[who].job)
		var times: int = 2 if int(game.staff[who].level) >= 4 else 1
		if farm != null and farm.layout != null and FarmLife.farm_job(job) or job == "gather" \
				or (job == "errands" and d.role == StaffData.Role.HELPER):
			continue  # (D402: the farm helpers have their own, faster round: _helpers_round; D407: delivery too)
		if job == "take_orders":
			_take_orders_work(String(who))  # (D433: on their own: walking to a customer takes its time)
			continue
		if not is_inside_tree():
			return  # (D562: the game reloaded while this round ran: it stops here)
		await get_tree().process_frame  # (D458: each one's turn in a frame of its own: the round was a 12-29 ms frame)
		if not is_inside_tree():
			return
		if not game.staff.has(who):
			continue
		for t: int in times:
			if job.begins_with("store:"):
				await _seller_work(String(who))
			elif job == "errands":
				await _run_errands(String(who))  # (D232: your orders, once their goods are ready)
	if farm != null and farm.life != null:
		farm.life.refresh_staff()  # (#29: the hired ones on the farm, the others gone)
	_staff_busy = false


var _helper_busy: Dictionary = {}
## D402 (the owner 12 Dec: "for helpers, ×3", then ×5: D404): farm helpers walk HELPER_PACE times faster (FarmLife)
## and take their next job as many times sooner: their own round every STAFF_ROUND / HELPER_PACE seconds, the time
## shown at the work divided by HELPER_PACE too.
const HELPER_PACE: float = 2.5  # (D404: ×5; D446, the owner 13 Dec: "reduce the farm helpers' speed to ×2.5")
const STAFF_ROUND: float = 4.0
var _helper_tick: float = 0.0
## #29: how long a helper is seen at the work before it is done.
const HELPER_WORK_SHOW: float = 1.6 / HELPER_PACE
const HELPER_WALK_MAX: float = 40.0


var _helpers_round_n: int = 0
var _rest_tags_in: float = 0.0


## D476: over a resting farm helper, "Resting" and the time left (under it nothing while they work); D1093 (the owner:
## "the gathering helper resting should show the status like the other helpers"): the forest's gatherers too.
func _show_rest_tags() -> void:
	var farm := places.places.get(&"farm") as FarmBase if places != null else null
	if farm != null and farm.life != null:
		for who: Variant in farm.life.helpers:
			_rest_tag(farm.life.helpers[who] as Node3D, MarketRules.resting_left(game, String(who)))
	for who: Variant in _forest_crew:
		var left: int = GatherHelper.rest_left(game, String(who)) if GatherHelper.status(game, String(who)) == "resting" else 0
		_rest_tag(_forest_crew[who] as Node3D, left)


func _rest_tag(c: Node3D, left: int) -> void:
	if not is_instance_valid(c):
		return
	var tag := c.get_node_or_null(^"RestTag") as Label3D
	if left <= 0:
		if tag != null:
			tag.visible = false
		return
	if tag == null:
		tag = Label3D.new()
		tag.name = "RestTag"
		# (D485, the owner: "the resting text is too big and keeps its size when zoomed out": a small word of the
		# world like the name plates, shrinking with the distance; under the plate, quieter)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.fixed_size = false
		tag.pixel_size = 0.0022
		tag.font = UiStyle.BODY_FONT
		tag.font_size = 28
		tag.outline_size = 8
		tag.modulate = Color(1.0, 0.89, 0.7, 0.92)
		tag.outline_modulate = Color(0.08, 0.06, 0.12, 0.85)
		var plate := c.get_node_or_null(^"RarityPlate") as Node3D
		tag.position = (plate.position if plate != null else Vector3(0, 1.4, 0)) + Vector3(0, 0.2, 0)
		c.add_child(tag)
	tag.visible = true
	tag.text = "%s · %d:%02d" % [tr("Resting"), left / 60, left % 60]


## D402: the farm helpers' round, HELPER_PACE times as often as the staff's: each helper not busy starts a turn
## (polish-03 #22: more keepers in a role make it go faster; tsukumogami every other round).
var _helper_stagger: int = 0


func _helpers_round() -> void:
	_helper_stagger = 0
	if game.staff.is_empty() or game.tutorial_active:
		return
	_helpers_round_n += 1
	var farm := places.places.get(&"farm") as FarmBase
	var crew: Array = []  # (D476: the farm helpers: their work and rest)
	for who: Variant in game.staff.keys():
		var job0 := String(game.staff[who].job)
		if FarmLife.farm_job(job0) or job0 == "gather" or job0 == "errands":
			crew.append(String(who))
	if not crew.is_empty():
		ask(&"staff_rest", {"who": crew})
	for who: Variant in game.staff.keys():
		if MarketRules.resting_left(game, String(who)) > 0:  # (D476: resting: no work this round)
			continue
		if not game.on_shift(String(who)):  # (D527: off their shift: home, or asleep)
			continue
		var d: StaffData = game.staff_type(String(who))
		if d == null or (d.role == StaffData.Role.TSUKUMOGAMI and _helpers_round_n % 2 == 1):
			continue
		var job := String(game.staff[who].job)
		if job == "errands" and d.role == StaffData.Role.HELPER:  # (D419: a delivery helper from before: an order keeper now)
			job = "orders"
		if not (farm != null and farm.layout != null and FarmLife.farm_job(job) or job == "gather"):
			continue
		var times: int = 2 if int(game.staff[who].level) >= 4 else 1
		if job == "fields" and StaffSkills.of(game, String(who)) == "double_plots":  # (D501: Hiro works two plots a trip)
			times += 1
		if StaffSkills.of(game, String(who)) == "night_owl":  # (D530: Geta, two jobs a trip)
			times += 1
		if job in MarketRules.HELPER_JOBS and MarketRules.role_count(game, job) > 1 and _helpers_round_n % 4 < MarketRules.role_count(game, job) - 1:
			times += 1
		if not _helper_busy.has(String(who)):  # (#29: each helper on their own: walking takes its time)
			_helper_turn(String(who), job, farm, times)


func _helper_turn(who: String, job: String, farm: FarmBase, times: int) -> void:
	if farm == null or farm.layout == null:
		return
	_helper_busy[who] = true
	_helper_stagger += 1  # (D456: each helper's turn in a frame of its own, not all of them in one: a hitch every round)
	for f: int in _helper_stagger:
		if not is_inside_tree():
			return  # (D562: the game reloaded meanwhile)
		await get_tree().process_frame
	for t: int in times:
		if not is_inside_tree() or not is_instance_valid(farm):
			return
		await _helper_work(who, job, farm)
	if not is_inside_tree() or not is_instance_valid(farm):
		return
	if farm.life != null:
		farm.life.release(who)
	_claims.erase(who)
	_helper_busy.erase(who)


## #29: the helper walks to `go` and works there a moment (only while the farm is on screen); then the rules act.
func _go_work(who: String, farm: FarmBase, go: Vector3, face: Vector3) -> void:
	if places.current != &"farm" or farm.life == null or not farm.life.send(who, go, face):
		return
	var waited: float = 0.0
	while waited < HELPER_WALK_MAX and not farm.life.arrived(who):
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	await get_tree().create_timer(HELPER_WORK_SHOW).timeout


## D429 (the owner 12 Dec: "two helpers of the same job do the same work at the same place"): the place a helper is
## going to work at (what they face: a plot, a tree, a pen, a factory), one per helper; another helper takes the next.
var _claims: Dictionary = {}  # who -> Vector3


func _claim_spot(who: String, at: Vector3) -> bool:
	for other: Variant in _claims:
		if String(other) != who and (_claims[other] as Vector3).distance_to(at) < 0.3:
			return false
	_claims[who] = at
	return true


## D456: has the pen an animal in this state ("ready" to collect, "hungry")?
func _pen_has(id: String, state: String) -> bool:
	for i: int in MarketRules.pen(game, id).size():
		if MarketRules.animal_state(game, id, i) == state:
			return true
	return false


## #29: would the rules accept this now (checked on a copy: nothing changes)?
func _would(action: StringName, payload: Dictionary) -> bool:
	return (StateDiff.dry_run(game, action, payload).result as BackendResult).accepted


func _staff_ask(action: StringName, payload: Dictionary, who: String) -> BackendResult:
	payload["by"] = who
	var r: BackendResult = await Backend.submit(BackendRequest.new(action, payload))
	if r.accepted and r.data.has("levelled"):
		_sound(&"chime")
		hud.toast(tr("%s learned a lot: level %d!") % [game.staff_name(String(r.data.levelled)),
			int(game.staff[String(r.data.levelled)].level)])
	return r


## D232 (the owner: "sellers stop taking orders: only by hand"): a seller serves and restocks; customers' orders are
## taken by the player only. (Orders a seller took in an older save are still delivered by them.)
func _seller_work(who: String) -> void:
	await _deliver_staff_orders(who)


## D232: an errand runner delivers one of the player's taken orders whose goods are all in the storehouse.
func _errand_turn(who: String) -> void:
	_helper_busy[who] = true
	await _run_errands(who)
	_helper_busy.erase(who)


## Delivers one order whose goods are ready (D407: the one that ends soonest first).
func _run_errands(who: String) -> void:
	var taken: Array = game.taken.duplicate()
	taken.sort_custom(func(a: Variant, b: Variant) -> bool: return int((a as Dictionary).get("ends", 0)) < int((b as Dictionary).get("ends", 0)))
	for o: Variant in taken:
		var order: Dictionary = o
		if not OrderRules.ready_to_deliver(game, order):
			continue
		var r: BackendResult = await _staff_ask(&"deliver_order", {"id": String(order.id)}, who)
		if r.accepted:
			_sound(&"coin")
			_heart_gift_told(String(r.data.who), r.data.get("heart_gift", {}))
			return


## Sellers' orders whose goods are in the storehouse: delivered (by that seller, or any with "" for errands).
func _deliver_staff_orders(only: String) -> void:
	for o: Variant in game.taken.duplicate():
		var order: Dictionary = o
		var by := String(order.get("staff", ""))
		if by.is_empty() or (not only.is_empty() and by != only) or not OrderRules.ready_to_deliver(game, order):
			continue
		var r: BackendResult = await _staff_ask(&"deliver_order", {"id": String(order.id)}, by)
		if r.accepted:
			_sound(&"coin")
			return


func _helper_work(who: String, job: String, farm: FarmBase) -> void:
	_first_turn += 1  # (D1003: each turn starts from the next marked good)
	_clear_reached_first()
	match job:
		"fields":
			# (D407: the factories' ingredients and the orders' crops, shared 70 / 30 by the weighted scheduler when a
			# plot is sown; ripe plots are harvested first whatever they grow)
			var want_orders: Dictionary = {}  # (D419: the orders are the order keeper's)
			# (D817: the marked goods first; D1002: a marked good's crops too, before anything else)
			var want_factory: Dictionary = _priority_crop_needs().merged(_first_wants()).merged(_factory_crop_needs(farm))
			var want: Dictionary = want_factory.merged(want_orders)
			var plots: Array[int] = []
			for i: int in farm.layout.pieces.size():
				plots.append(i)
			plots.sort_custom(func(a: int, b: int) -> bool:
				var fa: Dictionary = game.fields.get(field_key(a), {})
				var fb: Dictionary = game.fields.get(field_key(b), {})
				return want.has(String(fa.get("crop", ""))) and not want.has(String(fb.get("crop", ""))))
			# (D983, the owner: "the crop keeper needn't leave plots for the order keeper any more: he can rush": D450's bare
			# plots kept for the orders' crops are gone; the order keeper rushes a busy plot when he needs one)
			for i: int in plots:
				var k: PlacePiece.Kind = farm.layout.pieces[i].kind
				if k != PlacePiece.Kind.FIELD and k != PlacePiece.Kind.PADDY:
					continue
				if _plot_locked(farm, i) and MarketRules.growth(game, field_key(i)) < 1.0:
					continue  # (D429, the owner 12 Dec: "helpers work the plots not unlocked yet": a locked plot, or a paddy not bought (D539), is left alone)
				var key := field_key(i)
				var g: float = MarketRules.growth(game, key)
				var spot: Vector3 = farm.piece_nodes[i].position + Vector3(0, 0, 1.05 if k == PlacePiece.Kind.PADDY else 1.25)
				if g >= 1.0:
					var crop := String(game.fields[key].crop)
					if not _claim_spot(who, farm.piece_nodes[i].position):  # (D429: another helper is on it already)
						continue
					await _go_work(who, farm, spot, farm.piece_nodes[i].position)
					var r: BackendResult = await _staff_ask(&"harvest", {"field": key}, who)
					if r.accepted:
						game.field_last[key] = crop
						_staff_float(farm, farm.piece_nodes[i].position, "+%d" % int(r.data.count))
						return
				elif g < 0.0 and k == PlacePiece.Kind.FIELD and game.is_untilled(key) and MarketRules.plot_open(game, field_ordinal(farm, i)):
					if not _claim_spot(who, farm.piece_nodes[i].position):  # (D429: another helper is on it already)
						continue
					await _go_work(who, farm, spot, farm.piece_nodes[i].position)
					var rt: BackendResult = await _staff_ask(&"till", {"field": key, "ordinal": field_ordinal(farm, i)}, who)  # (D136)
					if rt.accepted:
						return
				elif g < 0.0 and not (k == PlacePiece.Kind.FIELD and game.is_untilled(key)) \
						and not _priority_seed_to_buy(k == PlacePiece.Kind.PADDY).is_empty():
					# D1002 (the owner: "a crop in priority: the helper buys its seeds himself when there are none; a good in
					# priority that needs crops: none stored, plant them; no seeds, buy them"): a priority crop with no
					# seeds: bought first, before sowing anything else
					var pri: String = _priority_seed_to_buy(k == PlacePiece.Kind.PADDY)
					var pit: ItemData = game.items.get(StringName(pri)) as ItemData
					if pit.rare:  # (D1103: a packet from the rare corner, for kokorozuke; the player told)
						if (await _buy_rare_seeds(who, farm, i, pri)).accepted:
							return
						continue
					var pn: int = mini(SEED_PACK, game.coins / maxi(1, pit.seed_cost))
					var rp: BackendResult = await _staff_ask(&"buy_seeds", {"crop": pri, "count": pn}, who)
					if rp.accepted:
						_staff_float(farm, farm.piece_nodes[i].position, "-%d" % (pit.seed_cost * pn))
						return
				elif g < 0.0 and (game.field_last.has(key) or not want.is_empty()) and _crop_to_plant(key, k == PlacePiece.Kind.PADDY, want) == "" \
						and _seeds_to_buy(key, k == PlacePiece.Kind.PADDY, want) != "":
					# (D402, the owner: "the crop keeper buys seeds himself when they run out, as long as the player has
					# enough coins": the same request as the shop's; the rules check the coins and the level)
					var by_kind: Dictionary = _crop_kinds(who, want_factory, want_orders)
					var buy: String = _seeds_to_buy(key, k == PlacePiece.Kind.PADDY, by_kind)
					if buy.is_empty():
						_weighted_done(who, CROP_WEIGHTS, "")
						return
					var it: ItemData = game.items.get(StringName(buy)) as ItemData
					if it.rare:  # (D1104: the rare corner, for kokorozuke)
						var rb2: BackendResult = await _buy_rare_seeds(who, farm, i, buy)
						_weighted_done(who, CROP_WEIGHTS, String(by_kind.get(buy, "")) if rb2.accepted else "")
						return
					var n: int = mini(SEED_PACK, game.coins / maxi(1, it.seed_cost))
					var rb: BackendResult = await _staff_ask(&"buy_seeds", {"crop": buy, "count": n}, who)
					if rb.accepted:
						_staff_float(farm, farm.piece_nodes[i].position, "-%d" % (it.seed_cost * n))
					_weighted_done(who, CROP_WEIGHTS, String(by_kind.get(buy, "")) if rb.accepted else "")
					return
				elif g < 0.0 and (game.field_last.has(key) or not want.is_empty()) and _crop_to_plant(key, k == PlacePiece.Kind.PADDY, want) != "":
					var kinds_now: Dictionary = _crop_kinds(who, want_factory, want_orders)
					var crop_now: String = _crop_to_plant(key, k == PlacePiece.Kind.PADDY, kinds_now)
					if not _claim_spot(who, farm.piece_nodes[i].position):  # (D429: another helper is on it already)
						continue
					await _go_work(who, farm, spot, farm.piece_nodes[i].position)
					var r2: BackendResult = await _staff_ask(&"plant", _plant_payload(farm, i, key, crop_now), who)
					_weighted_done(who, CROP_WEIGHTS, String(kinds_now.get(crop_now, "")) if r2.accepted else "")
					if r2.accepted:
						return
		"orchard":
			for key: String in game.orchard.keys():  # (polish-03 #22: the orchard keeper gives the plants their care first)
				if not MarketRules.care_needed(game, key).is_empty():
					var care_at: Vector3 = MarketRules.free_tree_position(key) if key.begins_with("tree:") else Vector3.ZERO
					if key.begins_with("tree:"):
						if not _claim_spot(who, care_at + Vector3(0, 1.5, 0)):  # (D429: another helper is on it already)
							continue
						await _go_work(who, farm, care_at + Vector3(0.9, 0, 1.0), care_at + Vector3(0, 1.5, 0))
					var rc: BackendResult = await _staff_ask(&"care_plant", {"plot": key}, who)
					if rc.accepted:
						_staff_float(farm, care_at + Vector3(0, 2, 0), tr(String(MarketRules.CARE_WORDS.get(String(rc.data.care), ""))))
						_show_orchard(farm)
						return
			var wanted_fruit: Dictionary = _first_wants()  # (D419: the orders are the order keeper's; D817: the marked goods first)
			var trees: Array = game.orchard.keys()
			trees.sort_custom(func(a: String, b: String) -> bool:  # (the fruit the orders need first)
				var ta: TreeData = game.tree_types.get(StringName(String(game.orchard[a].tree))) as TreeData
				var tb: TreeData = game.tree_types.get(StringName(String(game.orchard[b].tree))) as TreeData
				return ta != null and wanted_fruit.has(String(ta.fruit)) and not (tb != null and wanted_fruit.has(String(tb.fruit))))
			for key: String in trees:  # (the trees on free ground first, D129)
				if key.begins_with("tree:") and MarketRules.fruit_progress(game, key) >= 1.0:
					var tree_at: Vector3 = MarketRules.free_tree_position(key)
					if not _claim_spot(who, tree_at + Vector3(0, 1.5, 0)):  # (D429: another helper is on it already)
						continue
					await _go_work(who, farm, tree_at + Vector3(0.9, 0, 1.0), tree_at + Vector3(0, 1.5, 0))
					var rf: BackendResult = await _staff_ask(&"pick_fruit", {"plot": key}, who)
					if rf.accepted:
						_staff_float(farm, MarketRules.free_tree_position(key) + Vector3(0, 2, 0), "+%d" % int(rf.data.count))
						return
			for i: int in farm.layout.pieces.size():
				if farm.layout.pieces[i].kind == PlacePiece.Kind.ORCHARD and MarketRules.fruit_progress(game, orchard_key(i)) >= 1.0:
					var at: Vector3 = farm.piece_nodes[i].position
					if not _claim_spot(who, at + Vector3(0, 1.5, 0)):  # (D429: another helper is on it already)
						continue
					await _go_work(who, farm, at + Vector3(0.9, 0, 1.0), at + Vector3(0, 1.5, 0))
					var r: BackendResult = await _staff_ask(&"pick_fruit", {"plot": orchard_key(i)}, who)
					if r.accepted:
						_staff_float(farm, farm.piece_nodes[i].position + Vector3(0, 2, 0), "+%d" % int(r.data.count))
						return
		"fishing":
			for i: int in farm.layout.pieces.size():
				var fp: PlacePiece = farm.layout.pieces[i]
				var w: String = water_of(fp)
				if fp.kind == PlacePiece.Kind.FISHING and game.waters_open.has(w) and MarketRules.fish_left(game, fishing_key(i), w) <= 0:
					if not _claim_spot(who, farm.piece_nodes[i].position + Vector3(0, 0, -2)):  # (D429: another helper is on it already)
						continue
					await _go_work(who, farm, farm.piece_nodes[i].position, farm.piece_nodes[i].position + Vector3(0, 0, -2))
					var r3: BackendResult = await _staff_ask(&"fish", {"spot": fishing_key(i), "water": w}, who)
					if r3.accepted:
						_staff_float(farm, farm.piece_nodes[i].position + Vector3(0, 1, 0), "+%d" % int(r3.data.count))
						return
			# D651 (the owner: "a farm helper hired for fishing just stands there, I don't see any fishing"): the farm
			# has no fishing spots but ponds; the parts of its water the player owns are, fished from their shore
			for part: String in _owned_farm_parts():
				var water: String = String(MarketRules.farm_water_plots(farm.terrain)[part].water)
				var key: String = "fishing:" + part
				if not game.waters_open.has(water) or MarketRules.helper_fish_left(game, who) > 0:
					continue  # (D659: each helper's own catch time, shorter with their level, not the spot's rest)
				var shore: Vector3 = _part_shore(farm, part)
				if shore == Vector3.INF or not _claim_spot(who, shore):
					continue
				var c2: Vector2 = MarketRules.farm_water_plots(farm.terrain)[part].centre
				var into: Vector3 = Vector3(c2.x, LookDev.WATER_LEVEL, c2.y)
				await _go_work(who, farm, shore, into)
				# D1032 (the owner: "the farm's fisherman should fish like Tetsu"): seated on the shore with Tetsu's rig
				# (the rod, the float's ripples, bites and strikes, the cast; his creel, net rack and boat), a while
				var rig: Node = _fisher_sit(farm, who, shore, into)
				await get_tree().create_timer(8.0).timeout
				_fisher_rise(farm, who, rig)
				var r4: BackendResult = await _staff_ask(&"fish", {"spot": key, "water": water}, who)
				if r4.accepted:
					_staff_float(farm, shore + Vector3(0, 1.8, 0), "+%d" % int(r4.data.count))
					return
		"gather":  # (polish-01 item 26: the gatherers work in the forest; its layout is read even while it isn't shown)
			await _gatherer_turn(who)  # (D808: clearing the forest, at his pace, with the storehouse's tools, then his allowance)
		"animals":  # (collect what is ready, feed who is hungry: D97)
			var wanted_goods: Dictionary = _first_wants()  # (D419: the orders are the order keeper's; D817: the marked goods first)
			var pens: Array = MarketRules.ANIMALS.keys()
			pens.sort_custom(func(a: String, b: String) -> bool:  # (polish-03 #22: the pens whose goods the orders need first)
				return wanted_goods.has(String(MarketRules.ANIMALS[a].product)) and not wanted_goods.has(String(MarketRules.ANIMALS[b].product)))
			for id: String in pens:
				if not game.farm_built.has(id):
					continue
				var node: Node3D = farm.building_nodes.get(StringName(id)) as Node3D
				var pen_slot: BuildingSlot = farm.layout.building(StringName(id))
				var pen_at: Vector3 = pen_slot.buy_spot(pen_slot.level) if pen_slot != null else (node.position + Vector3(0, 0, 2) if node != null else Vector3.ZERO)
				var pen_face: Vector3 = node.position if node != null else pen_at
				if _pen_has(id, "ready"):  # (D456: a look at the pen, not a dry run of the whole game: ~5 ms each)
					if not _claim_spot(who, pen_face):  # (D429: another helper is on it already)
						continue
					await _go_work(who, farm, pen_at, pen_face)
				var r: BackendResult = await _staff_ask(&"collect_animal", {"pen": id, "index": -1}, who)
				if r.accepted:
					_staff_float(farm, (node.position if node != null else Vector3.ZERO) + Vector3(0, 2.4, 0), "+%d" % int(r.data.count))
					return
				if _pen_has(id, "hungry") and game.count(StringName(String(MarketRules.ANIMALS[id].feed))) > 0:
					if not _claim_spot(who, pen_face):  # (D429: another helper is on it already)
						continue
					await _go_work(who, farm, pen_at, pen_face)
				var r2: BackendResult = await _staff_ask(&"feed_animal", {"pen": id, "index": -1}, who)
				if r2.accepted:
					return
			# (the feed: made and collected; D412: its crops grown when short. D751, the owner: "why doesn't the animal
			# keeper plant, make the feed, collect what the animals need?": the feed mill is one of the farm's own
			# buildings, never in the built list, so it was never worked; and each pen's own feed, wherever it is made)
			var feed_shops: Array[String] = []
			var feeds: Array = []
			for id: String in pens:
				if not game.farm_built.has(id):
					continue
				var feed: String = String(MarketRules.ANIMALS[id].feed)
				if not feeds.has(feed):
					feeds.append(feed)
				for rc: RecipeData in game.recipes.values():
					if String(rc.output) == feed:
						var ws: String = String(rc.workshop)
						var have_ws: bool = _farm_has(ws) or (not MarketRules.FARM_BUILD.has(ws) and _farm_fixed(ws))
						if have_ws and not feed_shops.has(ws):
							feed_shops.append(ws)
						break
			for ws: String in feed_shops:
				if await _keep_workshop(who, ws, farm, feeds):
					return
			# (D751: a crop the animals eat (rice for the hens, soybeans for the pond's fish) planted when it runs low)
			var crop_feed: Dictionary = {}
			for f: Variant in feeds:
				var fit: ItemData = game.items.get(StringName(String(f))) as ItemData
				if fit != null and fit.kind == ItemData.Kind.CROP and game.count(fit.id) < 30:
					crop_feed[String(f)] = 30 - game.count(fit.id)
			if not crop_feed.is_empty():
				await _grow_for(who, farm, crop_feed)
			elif not feed_shops.is_empty():
				await _grow_for(who, farm, _ingredient_needs(feed_shops))
		"orders", "errands":  # (D419: the order keeper: deliver what is ready, else make, grow or collect what is missing)
			await _order_work(who, farm)
		"factories":  # (D407: a factory keeper: every built farm factory in turn, from where it left off)
			var shops: Array[String] = _farm_factories(farm)
			if shops.is_empty():
				return
			for ws0: String in shops.duplicate():  # (D817: a workshop making a marked good first)
				if _recipes_for(ws0).any(func(rc: RecipeData) -> bool: return PriorityRules.active_first(game).has(String(rc.output))):
					shops.erase(ws0)
					shops.push_front(ws0)
			# D1002: a marked good its workshop can't make for want of crops: those crops grown first (their seeds bought
			# when there are none), before the other workshops are kept
			# (D1003: the marked goods in turn: this turn's first one's workshop)
			var pri_need: Dictionary = _priority_crop_needs()
			var turn_first: Array = _first_in_turn()
			if not turn_first.is_empty():
				var lead: String = String(turn_first[0])
				for ws1: String in shops:
					if _recipes_for(ws1).any(func(rc: RecipeData) -> bool: return String(rc.output) == lead):
						if await _keep_workshop(who, ws1, farm):
							return
						if not pri_need.is_empty() and await _grow_for(who, farm, pri_need):
							return
						break
			var start: int = int(_factory_turn.get(who, 0))
			for k: int in shops.size():
				var ws: String = shops[(start + k) % shops.size()]
				if await _keep_workshop(who, ws, farm):
					_factory_turn[who] = (start + k + 1) % shops.size()
					return
			await _grow_for(who, farm, _ingredient_needs(shops))  # (D412: nothing to make: grow what is short)
		_:
			if job.begins_with("workshop:"):
				await _keep_workshop(who, job.trim_prefix("workshop:"), farm)


# --- D407: the helpers' priorities --------------------------------------------------------------------------------------
# The owner: "the crop keeper puts the factories' ingredients first, then the orders: find a way they don't get stuck in
# a loop, e.g. 70% factory and 30% orders; the factory helpers 40% orders, 60% market; the same for the others, you
# decide". A weighted credit scheduler (smooth weighted round robin): every turn each kind of work earns its weight in
# credit; the helper tries the kinds richest in credit first; the kind it did pays back the sum of the weights. Over
# many turns the shares come out as the weights; a kind with nothing to do is skipped (the next one is tried), so a
# helper is never stuck; a turn with nothing done takes its credit back. Per helper.
# D419 (the owner 12 Dec: "remove the priority for orders: a helper prepares the orders and delivers them"): the crop
# keeper's share is the factories' ingredients only, the factory keepers' the market's goods only; the order keeper
# does the orders.
const CROP_WEIGHTS: Dictionary = {"factory": 100.0}
const FACTORY_WEIGHTS: Dictionary = {"market": 100.0}
var _credit: Dictionary = {}       # who -> {kind: credit}
var _factory_turn: Dictionary = {}  # who -> the factory a factory keeper tries next


## The kinds of work in the order to try them this turn (credits added).
func _weighted_order(who: String, weights: Dictionary) -> Array:
	who = who + "|" + ",".join(weights.keys())  # (each helper, each set of shares: its own credits)
	var c: Dictionary = _credit.get(who, {})
	for k: Variant in weights:
		c[k] = float(c.get(k, 0.0)) + float(weights[k])
	_credit[who] = c
	var order: Array = weights.keys()
	order.sort_custom(func(a: Variant, b: Variant) -> bool: return float(c[a]) > float(c[b]))
	return order


## The kind done this turn pays back the sum of the weights; "" (nothing done): the turn's credit is taken back.
func _weighted_done(who: String, weights: Dictionary, kind: String) -> void:
	who = who + "|" + ",".join(weights.keys())
	var c: Dictionary = _credit.get(who, {})
	var total: float = 0.0
	for k: Variant in weights:
		total += float(weights[k])
	if kind.is_empty():
		for k: Variant in weights:
			c[k] = float(c.get(k, 0.0)) - float(weights[k])
	else:
		c[kind] = float(c.get(kind, 0.0)) - total
	_credit[who] = c


## The crops a crop keeper may sow this turn, in the order the weighted scheduler gives (crop -> its kind: "factory" or
## "orders"); _crop_to_plant and _seeds_to_buy take the first that fits. The caller pays back with _weighted_done.
func _crop_kinds(who: String, want_factory: Dictionary, want_orders: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for kind: Variant in _weighted_order(who, CROP_WEIGHTS):
		for id: Variant in (want_factory if String(kind) == "factory" else want_orders):
			if not out.has(String(id)):
				out[String(id)] = String(kind)
	return out


## The farm's factories (with recipes) the rules let it make in, in a steady order: the first ones (the sweets kitchen,
## the tea roaster, the tofu press: the farm's own from the start) and the ones built since (D414, the owner: "why don't I
## see the factory keeper do the sweets kitchen, the tofu press, the jam kitchen...?": only the built ones were
## counted, so the farm's first factories were never kept).
func _farm_factories(farm: FarmBase) -> Array[String]:
	var out: Array[String] = []
	for slot: BuildingSlot in farm.layout.buildings:
		var ws := String(slot.id)
		if (not MarketRules.FARM_BUILD.has(ws) or game.farm_built.has(ws)) and not _recipes_for(ws).is_empty() and not out.has(ws):
			out.append(ws)
	return out


## The crops the farm's factories need for their unlocked recipes (two batches' worth), short of what is stored.
func _factory_crop_needs(farm: FarmBase) -> Dictionary:
	var need: Dictionary = _ingredient_needs(_farm_factories(farm))
	for id: Variant in need.keys():
		var it: ItemData = game.items.get(StringName(id)) as ItemData
		if it == null or it.kind != ItemData.Kind.CROP:
			need.erase(id)
	return need


## D412: the crops and fruit these factories need for their unlocked recipes (two batches' worth), short of the store.
func _ingredient_needs(workshops: Array[String]) -> Dictionary:
	var need: Dictionary = {}
	for ws: String in workshops:
		for recipe: RecipeData in _recipes_for(ws):
			if recipe.unlock_level > game.level:
				continue
			for input: Variant in recipe.inputs:
				var it: ItemData = game.items.get(StringName(input)) as ItemData
				if it != null and it.kind in [ItemData.Kind.CROP, ItemData.Kind.FRUIT]:
					var short: int = 2 * int(recipe.inputs[input]) - game.count(StringName(input))
					if short > 0:
						need[String(input)] = maxi(int(need.get(String(input), 0)), short)
	return need


## D412 (the owner 12 Dec: "the animal keeper also plants and harvests the crops and trees the feed needs when they run
## out; the factory keeper the same for its ingredients"): a keeper grows what is short: a ripe plot of it harvested,
## a tree bearing it cared for or picked, else a bare plot sown with it (its seeds bought if out and the coins allow).
## D539 (the owner: "helpers plant and harvest in rice paddies not bought yet"): a plot not unlocked, or a paddy not
## bought: helpers leave it alone (only a crop already ripe there is picked).
func _plot_locked(farm: FarmBase, i: int) -> bool:
	var k: PlacePiece.Kind = farm.layout.pieces[i].kind
	if k == PlacePiece.Kind.PADDY:
		return not MarketRules.paddy_open(game, paddy_ordinal(farm, i))
	return k == PlacePiece.Kind.FIELD and not MarketRules.plot_open(game, field_ordinal(farm, i))


## D539: a helper's plant request, with the plot's or the paddy's number so the rules check it is bought.
func _plant_payload(farm: FarmBase, i: int, key: String, crop: String) -> Dictionary:
	var paddy: bool = farm.layout.pieces[i].kind == PlacePiece.Kind.PADDY
	var payload: Dictionary = {"field": key, "crop": crop, "paddy": paddy, "ordinal": 0 if paddy else field_ordinal(farm, i)}
	if paddy:
		payload["paddy_ordinal"] = paddy_ordinal(farm, i)
	return payload


## True when it did one thing.
func _grow_for(who: String, farm: FarmBase, need: Dictionary) -> bool:
	if need.is_empty():
		return false
	for i: int in farm.layout.pieces.size():  # (ripe plots of a needed crop)
		var k: PlacePiece.Kind = farm.layout.pieces[i].kind
		if k != PlacePiece.Kind.FIELD and k != PlacePiece.Kind.PADDY:
			continue
		var key := field_key(i)
		if MarketRules.growth(game, key) >= 1.0 and need.has(String((game.fields.get(key, {}) as Dictionary).get("crop", ""))):
			var crop := String(game.fields[key].crop)
			if not _claim_spot(who, farm.piece_nodes[i].position):  # (D429: another helper is on it already)
				continue
			await _go_work(who, farm, farm.piece_nodes[i].position + Vector3(0, 0, 1.25), farm.piece_nodes[i].position)
			var r: BackendResult = await _staff_ask(&"harvest", {"field": key}, who)
			if r.accepted:
				game.field_last[key] = crop
				_staff_float(farm, farm.piece_nodes[i].position, "+%d" % int(r.data.count))
				return true
	for key: Variant in game.orchard.keys():  # (trees bearing a needed fruit: their care, then their fruit)
		var t: TreeData = game.tree_types.get(StringName((game.orchard[key] as Dictionary).get("tree", ""))) as TreeData
		if t == null or not need.has(String(t.fruit)):
			continue
		var at: Vector3 = MarketRules.free_tree_position(String(key)) if String(key).begins_with("tree:") else _orchard_at(farm, String(key))
		if not MarketRules.care_needed(game, String(key)).is_empty():
			if not _claim_spot(who, at + Vector3(0, 1.5, 0)):  # (D429: another helper is on it already)
				continue
			await _go_work(who, farm, at + Vector3(0.9, 0, 1.0), at + Vector3(0, 1.5, 0))
			if (await _staff_ask(&"care_plant", {"plot": String(key)}, who)).accepted:
				return true
		elif MarketRules.fruit_progress(game, String(key)) >= 1.0:
			if not _claim_spot(who, at + Vector3(0, 1.5, 0)):  # (D429: another helper is on it already)
				continue
			await _go_work(who, farm, at + Vector3(0.9, 0, 1.0), at + Vector3(0, 1.5, 0))
			var rf: BackendResult = await _staff_ask(&"pick_fruit", {"plot": String(key)}, who)
			if rf.accepted:
				_staff_float(farm, at + Vector3(0, 2, 0), "+%d" % int(rf.data.count))
				return true
	for i: int in farm.layout.pieces.size():  # (a bare plot sown with a needed crop)
		var k: PlacePiece.Kind = farm.layout.pieces[i].kind
		if k != PlacePiece.Kind.FIELD and k != PlacePiece.Kind.PADDY:
			continue
		var key := field_key(i)
		if MarketRules.growth(game, key) >= 0.0 or _plot_locked(farm, i) or (k == PlacePiece.Kind.FIELD and game.is_untilled(key)):
			continue
		var paddy: bool = k == PlacePiece.Kind.PADDY
		var crop: String = ""
		for id: Variant in need:
			var it: ItemData = game.items.get(StringName(id)) as ItemData
			if _sowable(it, paddy):  # (D440: the needs already count what grows: MarketRules.coming)
				crop = String(id)
				break
		if crop.is_empty():
			continue
		if int(game.seeds.get(crop, 0)) <= 0:
			var seed_cost: int = (game.items.get(StringName(crop)) as ItemData).seed_cost
			var n: int = mini(SEED_PACK, game.coins / maxi(1, seed_cost))
			if n <= 0 or not (await _staff_ask(&"buy_seeds", {"crop": crop, "count": n}, who)).accepted:
				return false
			_staff_float(farm, farm.piece_nodes[i].position, "-%d" % (seed_cost * n))
		if not _claim_spot(who, farm.piece_nodes[i].position):  # (D429: another helper is on it already)
			continue
		await _go_work(who, farm, farm.piece_nodes[i].position + Vector3(0, 0, 1.25), farm.piece_nodes[i].position)
		var rp: BackendResult = await _staff_ask(&"plant", _plant_payload(farm, i, key, crop), who)
		return rp.accepted
	return false


## D419 (the owner 12 Dec: "a helper who prepares the orders and delivers them: plants, makes goods, buys seeds…,
## everything to make the orders"): one thing a turn: an order whose goods are all stored is delivered (the one ending
## soonest); else what the orders still lack is made: a good at its factory (its batch collected first, its
## ingredients made or grown in turn), an animal's good collected (the pen fed), a crop or fruit grown.
func _order_work(who: String, farm: FarmBase) -> void:
	# (D431: every kind of order, the order takers' first: MarketRules.keeper_queue)
	# D818 (the owner: "with Fill in the orders, the order keeper fills a good as soon as it is in stock, goes to
	# prepare the others, fills again until it is done, then delivers it"): a good an order still needs that the
	# storehouse has goes in first (then nobody else uses it), one a turn
	for e: Variant in MarketRules.keeper_queue(game):
		var entry: Dictionary = e
		if String(entry.kind) == "request":
			continue
		for id: Variant in (entry.items as Dictionary):
			if game.count(StringName(String(id))) > 0:
				var rf: BackendResult = await _staff_ask(&"fill_order_item", {"list": "taken" if String(entry.kind) == "taken" else "orders",
					"id": String(entry.id), "item": String(id)}, who)
				if rf.accepted:
					var farm_n: Node3D = farm.building_nodes.get(&"farm_store") as Node3D if farm != null else null
					if farm_n != null and places.current == &"farm":
						_staff_float(farm, farm_n.position + Vector3(0, 2.0, 0), "%s ×%d" % [Icons.name_of(String(id)), int(rf.data.count)])
					return
	var ready: Dictionary = MarketRules.keeper_ready(game)
	if not ready.is_empty():
		await _keeper_hand_over(who, ready)
		return
	var need: Dictionary = MarketRules.keeper_needs(game)
	if need.is_empty():
		return
	# D927 (the owner: "the order keeper wastes rush money: first an empty plot or slot is used, no need to rush; goods
	# in the storehouse fill the order; only then, when needed, rush"): the storehouse's goods went in above; now the
	# usual work on a free plot, a free workshop slot, a pen; a rush only when none of it could be done this turn
	var need_all: Dictionary = need.duplicate()
	var grow: Dictionary = {}
	for depth: int in 3:  # (a good's ingredients, and theirs: three steps down at most)
		var next: Dictionary = {}
		for id: Variant in need:
			var it: ItemData = game.items.get(StringName(id)) as ItemData
			if it == null:
				continue
			if it.kind in [ItemData.Kind.CROP, ItemData.Kind.FRUIT]:
				grow[String(id)] = int(need[id])
				continue
			for pen: String in MarketRules.ANIMALS.keys():  # (an animal's good: collect it, feed the pen)
				if String(MarketRules.ANIMALS[pen].product) == String(id) and game.farm_built.has(pen):
					if (await _staff_ask(&"collect_animal", {"pen": pen, "index": -1}, who)).accepted:
						return
					if (await _staff_ask(&"feed_animal", {"pen": pen, "index": -1}, who)).accepted:
						return
			var recipe: RecipeData = _recipe_making(String(id), farm)
			if recipe == null:
				continue
			var ws := String(recipe.workshop)
			if MarketRules.craft_progress(game, ws) >= 1.0 and (await _staff_ask(&"collect", {"workshop": ws}, who)).accepted:
				return
			var have: bool = true
			for input: Variant in recipe.inputs:
				var short: int = int(recipe.inputs[input]) - game.count(StringName(input))
				if short > 0:
					have = false
					next[String(input)] = maxi(int(next.get(String(input), 0)), short)
			if have:
				var slot: BuildingSlot = farm.layout.building(StringName(ws))
				if slot != null:
					if not _claim_spot(who, slot.position):  # (D429: another helper is on it already)
						continue
					await _go_work(who, farm, slot.buy_spot(slot.level), slot.position)
				if (await _staff_ask(&"craft", {"workshop": ws, "recipe": String(recipe.id), "level": slot.level if slot != null else 1}, who)).accepted:
					return
		need = next
		if need.is_empty():
			break
	if await _grow_for(who, farm, grow):
		return
	if bool((game.staff.get(who, {}) as Dictionary).get("rush", true)):
		# (D1090, the owner: "only the taken orders may be rushed": the neighbours' wishes and the board are worked on,
		# never rushed for)
		var taken_need: Dictionary = MarketRules.keeper_needs(game, true)
		if not taken_need.is_empty():
			await _keeper_rush(who, taken_need)  # (D499: one rush a turn, for what an order waits on: the last resort, D927)


## D431: the order keeper hands an order over: a customer's (deliver_order), a neighbour's (give_request), the order
## board's (fill_order).
func _keeper_hand_over(who: String, e: Dictionary) -> void:
	match String(e.kind):
		"taken":
			var r: BackendResult = await _staff_ask(&"deliver_order", {"id": String(e.id)}, who)
			if r.accepted:
				_sound(&"coin")
				_heart_gift_told(String(r.data.who), r.data.get("heart_gift", {}))
		"request":
			var rq: BackendResult = await _staff_ask(&"give_request", {"resident": String(e.id)}, who)
			if rq.accepted:
				_sound(&"coin")
				hud.toast(tr("%s gave %s their request.") % [game.staff_name(who), _who_name(String(e.id))])
		"board":
			var rb: BackendResult = await _staff_ask(&"fill_order", {"order": String(e.id)}, who)
			if rb.accepted:
				_sound(&"coin")
				hud.toast(tr("%s filled an order on the board.") % game.staff_name(who) + Money.t("  +%d銭") % int(rb.data.coins))


## The recipe at one of the farm's factories that makes `item` (null if none).
func _recipe_making(item: String, farm: FarmBase) -> RecipeData:
	var shops: Array[String] = _farm_factories(farm)
	for r: RecipeData in game.recipes.values():
		if String(r.output) == item and shops.has(String(r.workshop)) and r.unlock_level <= game.level:
			return r
	return null


func _orchard_at(farm: FarmBase, key: String) -> Vector3:
	var i: int = int(key.get_slice(":", 1))
	return farm.piece_nodes[i].position if i >= 0 and i < farm.piece_nodes.size() and farm.piece_nodes[i] != null else Vector3.ZERO


## The goods the market's stalls are set up to sell (their setup cards), for a factory keeper's "market" share.
func _market_goods() -> Dictionary:
	var out: Dictionary = {}
	for store: Variant in game.setups:
		for id: Variant in (game.setups[store] as Dictionary).get("order", []):
			out[String(id)] = true
	for store: Variant in game.stock:
		for id: Variant in (game.stock[store] as Dictionary):
			out[String(id)] = true
	return out


## D434 (the owner 13 Dec: "the crop keeper keeps going to a tilled plot and plants nothing: the season's seeds"): a
## crop that can be sown now: a crop, unlocked, in its season (or of every season), of the plot's ground.
func _sowable(it: ItemData, paddy: bool) -> bool:
	return it != null and it.kind == ItemData.Kind.CROP and it.paddy == paddy and it.unlock_level <= game.level \
		and (it.season == &"" or String(it.season) == Weather.season_of(game.now()).to_lower())


## Polish-03 #22: the crop a crop keeper sows on a bare plot: one the orders need (with seeds, the right ground) first,
## else what grew there last; D434: only what can be sown now, else the in-season crop most seeds are held of ("" if
## none).
func _crop_to_plant(field: String, paddy: bool, want: Dictionary) -> String:
	for id: String in want:
		var it: ItemData = game.items.get(StringName(id)) as ItemData
		if _sowable(it, paddy) and int(game.seeds.get(id, 0)) > 0:
			return id
	var last := String(game.field_last.get(field, ""))
	if not last.is_empty() and int(game.seeds.get(last, 0)) > 0 and _sowable(game.items.get(StringName(last)) as ItemData, paddy):
		return last
	if last.is_empty() and want.is_empty():
		return ""
	# D1104: a rare crop wanted, or grown here last, its seeds run out and the kokorozuke there: its seeds are bought
	# (the rare corner: _seeds_to_buy) rather than another crop sown in its place
	for id: Variant in want.keys() + [last]:
		var rit: ItemData = game.items.get(StringName(String(id))) as ItemData
		if rit != null and rit.rare and _sowable(rit, paddy) and int(game.seeds.get(String(id), 0)) <= 0 \
				and game.kokorozuke >= RareSeeds.seed_price(rit):
			return ""
	var best: String = ""
	for id: Variant in game.seeds:
		if int(game.seeds[id]) > int(game.seeds.get(best, 0)) and _sowable(game.items.get(StringName(String(id))) as ItemData, paddy):
			best = String(id)
	return best


## D402: the crop a field's keeper would plant but has no seeds of (an order's crop first, else the field's last),
## if the player can pay for at least one seed and it is unlocked; D434: in its season, else the cheapest crop that is
## ("" if none).
func _seeds_to_buy(field: String, paddy: bool, want: Dictionary) -> String:
	var choices: Array[String] = []
	for id: String in want:
		choices.append(id)
	var last := String(game.field_last.get(field, ""))
	if not last.is_empty():
		choices.append(last)
	var cheap: Array[ItemData] = []
	var held: bool = false  # (a seed in hand that can be sown now: no buying)
	for id: Variant in game.seeds:
		held = held or (int(game.seeds[id]) > 0 and _sowable(game.items.get(StringName(String(id))) as ItemData, paddy))
	var last_ok: bool = not last.is_empty() and _sowable(game.items.get(StringName(last)) as ItemData, paddy)
	for it: ItemData in game.items.values():
		if not held and not last_ok and _sowable(it, paddy) and it.seed_cost > 0 and not it.rare:
			cheap.append(it)
	cheap.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.seed_cost < b.seed_cost)
	for it: ItemData in cheap:
		choices.append(String(it.id))
	for id: String in choices:
		var it: ItemData = game.items.get(StringName(id)) as ItemData
		if _sowable(it, paddy) and int(game.seeds.get(id, 0)) <= 0 and it.seed_cost > 0 and game.coins >= it.seed_cost:
			return id
		# D1104 (the owner: "the crop helper can buy rare seeds too, as long as the player has enough night coins"): a
		# rare crop wanted or grown there last: a packet from the rare corner, for kokorozuke (the night customers' tips)
		if _sowable(it, paddy) and it.rare and int(game.seeds.get(id, 0)) <= 0 and game.kokorozuke >= RareSeeds.seed_price(it):
			return id
	return ""


## A workshop kept going: collect what is done, then queue the first recipe that can be made (while under 20 of it).


func _keep_workshop(who: String, ws: String, farm: FarmBase, only: Array = []) -> bool:
	var slot: BuildingSlot = farm.layout.building(StringName(ws))
	if slot == null:
		return false
	if MarketRules.craft_progress(game, ws) >= 1.0:
		if not _claim_spot(who, slot.position):  # (D429: another helper is on it already)
			return false
		await _go_work(who, farm, slot.buy_spot(slot.level), slot.position)
		var r: BackendResult = await _staff_ask(&"collect", {"workshop": ws}, who)
		if r.accepted:
			_staff_float(farm, slot.position + Vector3(0, 3, 0), "+%d" % int(r.data.count))
			return true
	var used: int = MarketRules.slots_used(game, ws)  # (D757: a priority order has its own place)
	var room: int = MarketRules.queue_size(MarketRules.factory_step(game, ws))
	# (D983: no places left for the order keeper's goods any more (D439): he rushes a full factory's front batch)
	if used >= room:
		return false
	# (D407: what to make: the orders' goods and the market's, shared 40 / 60 by the weighted scheduler; then any
	# recipe under 20 made, as before)
	var makeable: Array[RecipeData] = []
	var in_line: Dictionary = {}  # (D441, the owner 13 Dec: "the factory keeper makes one of each item in a factory, never
	if game.crafting.has(ws):  # the same one over and over": a recipe already cooking or queued here waits its turn)
		in_line[String(game.crafting[ws].get("recipe", ""))] = true
	for job: Variant in MarketRules.queued(game, ws):
		in_line[String((job as Dictionary).get("recipe", ""))] = true
	for recipe: RecipeData in _recipes_for(ws):
		if recipe.unlock_level > game.level or game.count(recipe.output) >= 20 or in_line.has(String(recipe.id)):
			continue
		if not only.is_empty() and not only.has(String(recipe.output)):
			continue  # (D751: the animal keeper makes only the animals' feed)
		var have: bool = true
		for item: Variant in recipe.inputs:
			have = have and game.count(StringName(item)) >= int(recipe.inputs[item])
		if have:
			makeable.append(recipe)
	if makeable.is_empty():
		return false
	var orders_want: Dictionary = {}  # (D419: the orders are the order keeper's)
	var market_want: Dictionary = _market_goods()
	var pick: RecipeData = null
	var kind: String = ""
	for recipe0: RecipeData in makeable:  # (D817: a good marked for the helpers comes first)
		if PriorityRules.active_first(game).has(String(recipe0.output)):
			pick = recipe0
			break
	for k: Variant in (_weighted_order(who, FACTORY_WEIGHTS) if pick == null else []):
		for recipe: RecipeData in makeable:
			if (orders_want if String(k) == "orders" else market_want).has(String(recipe.output)):
				pick = recipe
				kind = String(k)
				break
		if pick != null:
			break
	if pick == null:
		pick = makeable[0]
	if not _claim_spot(who, slot.position):  # (D429: another helper is on it already)
		return false
	await _go_work(who, farm, slot.buy_spot(slot.level), slot.position)
	var r2: BackendResult = await _staff_ask(&"craft", {"workshop": ws, "recipe": String(pick.id), "level": slot.level}, who)
	_weighted_done(who, FACTORY_WEIGHTS, kind if r2.accepted else "")
	return r2.accepted


## D931 (the owner: "the buttons aren't aligned"): Priority's buttons, every one the same width (words that are longer
## are clipped, the full words in its tooltip), so each column stands in line.
const PRIORITY_BUTTON_W: float = 156.0


## D817: "Helpers first" on a good: lit while marked; a click marks or unmarks it.
## D1007 (the owner: "when it reaches its limit, it leaves the helpers' first list"): any marked good at its limit
## taken off the list, with a line saying so.
func _clear_reached_first() -> void:
	if not game.helpers_first.any(func(id: Variant) -> bool: return PriorityRules.first_done(game, String(id))):
		return
	var r: BackendResult = await ask(&"clear_reached_first", {})
	for o: Variant in (r.data.get("off", []) as Array):
		var it: ItemData = game.items.get(StringName(String(o.item))) as ItemData
		hud.toast(tr("%s reached its limit (%d): off the helpers' first list.") % [tr(it.display_name) if it != null else String(o.item), int(o.limit)])
	_refresh_window()


## D1003: a marked good's "until" box: first until this many are made from its marking (D1042; 0: no limit).
func _until_box(id: String) -> SpinBox:
	var until := SpinBox.new()
	until.min_value = 0
	until.max_value = PriorityRules.FIRST_LIMIT_MOST
	until.step = 5
	until.value = int(game.helpers_first_limit.get(id, 0))
	until.custom_minimum_size = Vector2(96, 30)
	until.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # (the owner: "too tall": its own height, not the row's)
	until.tooltip_text = tr("The helpers do it first until they've made this many from now (0: off the list)")  # (D1080)
	until.get_line_edit().focus_mode = Control.FOCUS_ALL
	until.select_all_on_focus = true
	until.value_changed.connect(func(v: float) -> void:
		if not game.helpers_first.has(id):  # (D1054: already off the list: a late edit never puts it back)
			return
		var r: BackendResult = await ask(&"set_helpers_first", {"item": id, "on": true, "limit": int(v)})
		if r.accepted and bool(r.data.get("off", false)):
			var it: ItemData = game.items.get(StringName(id)) as ItemData
			var nm: String = tr(it.display_name) if it != null else id
			hud.toast(tr("%s is off the helpers' first list.") % nm if int(r.data.limit) <= 0 \
				else tr("%s reached its limit (%d): off the helpers' first list.") % [nm, int(r.data.limit)])
		_refresh_window())
	return until


## D1003 (the owner: "put the input here too"): on the Crops, Orchard, Animals and Workshops rows, a marked good's
## "Until" box before its Helpers first button.
func _add_first(row: Container, id: String) -> void:
	if game.helpers_first.has(id):
		var lbl: Label = _plain(tr("Until"), 10, Color(UiPanel.TEXT, 0.75))
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lbl)
		row.add_child(_until_box(id))
	row.add_child(_first_toggle(id))


func _first_toggle(id: String) -> Button:
	var on: bool = game.helpers_first.has(id)
	var b: Button = UiStyle.button(("★ " if on else "") + tr("Helpers first"), 10)
	b.custom_minimum_size.x = PRIORITY_BUTTON_W  # (D923; D931: one fixed width, marked or not, whatever the language)
	b.clip_text = true
	if on:
		UiStyle.kind(b, &"primary")
	b.tooltip_text = tr("The farm helpers sow, feed, make or pick this before anything else")
	b.pressed.connect(func() -> void:
		var r: BackendResult = await ask(&"set_helpers_first", {"item": id, "on": not game.helpers_first.has(id)})
		if r.accepted:
			_sound(&"pop")
		_refresh_window())
	return b


## D817: the goods marked for the helpers to do first, as a want list (item -> 1), in the order they were marked.
## D1002: the crops the marked goods need, in their order: a marked crop itself; a marked good made from crops, those
## of its recipe short of two batches (and, one step further, the crops of a made ingredient it lacks).
func _priority_crop_needs() -> Dictionary:
	var out: Dictionary = {}
	for id: Variant in _first_in_turn():
		_crops_for(String(id), 0, out)
	return out


func _crops_for(id: String, depth: int, out: Dictionary) -> void:
	var it: ItemData = game.items.get(StringName(id)) as ItemData
	if it == null or depth > 2:
		return
	if it.kind == ItemData.Kind.CROP:
		if not out.has(id):
			out[id] = 1
		return
	for rv: Variant in game.recipes.values():
		var rc := rv as RecipeData
		if rc == null or String(rc.output) != id or rc.unlock_level > game.level:
			continue
		for input: Variant in rc.inputs:
			if game.count(StringName(String(input))) < 2 * int(rc.inputs[input]):
				_crops_for(String(input), depth + 1, out)
		return


## D1103 / D1104: a packet of a rare crop's seeds from Tama's rare corner, paid with the player's kokorozuke (the night
## customers' tips), by a crop keeper (D1107: quietly, a float over the plot).
func _buy_rare_seeds(who: String, farm: FarmBase, i: int, crop: String) -> BackendResult:
	var r: BackendResult = await _staff_ask(&"buy_rare", {"kind": "seed", "id": crop, "qty": 1}, who)
	if r.accepted:  # (D1107, the owner: "no longer need this notification": a float over the plot only)
		_staff_float(farm, farm.piece_nodes[i].position, "+%d" % int(r.data.count))
	return r


## D1002: a priority crop to buy seeds of for this kind of plot: sowable now, none held, the coins for one ("" if none).
func _priority_seed_to_buy(paddy: bool) -> String:
	for id: Variant in _priority_crop_needs():
		var it: ItemData = game.items.get(StringName(String(id))) as ItemData
		if _sowable(it, paddy) and int(game.seeds.get(String(id), 0)) <= 0 and it.seed_cost > 0 and game.coins >= it.seed_cost:
			return String(id)
		# D1103 (the owner: "golden rice in priority, but the helper doesn't buy and plant it"): a rare crop's seeds
		# aren't sold for coins: a packet from Tama's rare corner, for kokorozuke, when the player has enough
		if _sowable(it, paddy) and it.rare and int(game.seeds.get(String(id), 0)) <= 0 and game.kokorozuke >= RareSeeds.seed_price(it):
			return String(id)
	return ""


## D1003 (the owner: "several priorities share, better"): the marked goods still first, starting from a different one
## each helper turn (round robin): the crop keeper sows and buys for each in turn, the factory keeper keeps each one's
## workshop in turn; a good past its limit is left out.
var _first_turn: int = 0


func _first_in_turn() -> Array:
	var active: Array = PriorityRules.active_first(game)
	if active.size() < 2:
		return active
	var at: int = _first_turn % active.size()
	return active.slice(at) + active.slice(0, at)


func _first_wants() -> Dictionary:
	var out: Dictionary = {}
	for id: Variant in _first_in_turn():
		out[String(id)] = 1
	return out


func _staff_float(p: PlaceBase, at: Vector3, text: String) -> void:
	if place() == p:
		p.float_text(at + Vector3(0, 1.0, 0), text, Color(0.75, 0.95, 0.8))


# --- the staff window (D90) --------------------------------------------------------------------------------------------
# Tabs: sellers, farm helpers, tsukumogami. Cards for who can be hired (portrait, hiring price and daily wage, the
# level that unlocks them); under them a row for each one hired: their portrait, level, a job to choose, Let go.

## D470 (the owner: "Tsukumogami: a shorter name"): Tsukumo.
const STAFF_TABS: Array = [["shop", "Sellers"], ["farm", "Farm helpers"], ["lantern", "Tsukumo"], ["guard", "Guards"]]  # (D1118: Guards)
const _WORDS_STAFF: Array = ["Sellers", "Farm helpers", "Tsukumo", "No job", "Fields", "Orchard", "Animals",  # i18n
	"Gathering", "Sweets kitchen", "Tea roaster", "Tofu press", "Atmosphere", "Storehouse", "Errands", "Fishing",  # i18n
	"Delivery", "Factory keeper", "Order keeper", "Order taker", "Guards", "Guard"]  # i18n
## D1097: JOB_NAMES' names, for the translation files (its keys are ids, not words).
const _WORDS_JOBS: Array = ["Crop keeper", "Orchard keeper", "Animal keeper", "Charcoal grill", "Sushi bench",  # i18n
	"Noodle stall", "Smokehouse", "Fisher"]  # i18n
const JOB_NAMES: Dictionary = {"": "No job", "fields": "Crop keeper", "orchard": "Orchard keeper", "animals": "Animal keeper", "gather": "Gathering",
	"workshop:sweets_kitchen": "Sweets kitchen", "workshop:tea_roaster": "Tea roaster", "workshop:tofu_press": "Tofu press",
	"workshop:grill": "Charcoal grill", "workshop:sushi_bench": "Sushi bench",
	"workshop:noodle_stall": "Noodle stall", "workshop:smokehouse": "Smokehouse", "atmosphere": "Atmosphere", "storehouse": "Storehouse", "errands": "Delivery", "fishing": "Fisher", "factories": "Factory keeper",
	"orders": "Order keeper", "take_orders": "Order taker", "guard": "Guard"}


## `tab`: 0 the hired, 1 sellers, 2 farm helpers, 3 guards (D1118); `night`: their By night side (D782).
func open_staff(tab: int = 0, night: bool = false) -> void:
	_staff_night = night
	var w := CatalogWindow.new()
	w.tab = tab
	w.title = tr("Staff") + "  ·  " + Money.t(tr("wages %d銭 a day")) % game.wages()
	# D470 (the owner: "sections: Hired staff, all who are hired; Sellers; Farm helpers; Tsukumo"): the hired first,
	# the three kinds after it to hire from
	w.tabs.append(["person", tr("Hired"), func(win: CatalogWindow) -> void: _staff_hired(win)])
	# D530 (the owner: "the night helpers are the tsukumo: Sellers and Farm helpers each with a day and a night
	# section; no Tsukumo or Night spirits tabs")
	for i: int in [0, 1, StaffData.Role.GUARD]:  # (D1118: the guards' tab after Farm helpers)
		var role: int = i
		w.tabs.append([String(STAFF_TABS[i][0]), tr(String(STAFF_TABS[i][1])), func(win: CatalogWindow) -> void: _staff_tab(win, role)])
	open_window(w)


var _staff_night: bool = false  # (D530: the Sellers / Farm helpers tab shows the day staff, or the night's tsukumo)


static func staff_portrait(id: String) -> String:
	var pic := "res://assets/textures/portraits/%s.png" % id
	return pic if ResourceLoader.exists(pic) else "person"


func _staff_tab(w: CatalogWindow, role: int) -> void:
	w.click_hint = tr("Click to hire")  # (D846)
	# (D530: By day | By night, kept over the list; D638, the owner: "it should show which one is chosen": the chosen
	# one lit, as Hired's filters)
	var seg: HBoxContainer = _seg([["day", tr("By day")], ["moon", tr("By night")]], 1 if _staff_night else 0,
		func(i: int) -> void: _staff_night = i == 1)
	seg.set_meta(&"state", _staff_night)
	w.header(seg)
	var list: Array[StaffData] = []
	for d: StaffData in game.staff_types.values():
		if int(d.role) == role and (d.shift == "night") == _staff_night:
			list.append(d)
	# D1031 (the owner: "in this window, farm helpers and sellers, show how many you hired"): the count first, by day and
	# by night, then on each card its own
	var all_here: Array = _hired_of(role)
	var by_night: int = all_here.filter(func(k: Variant) -> bool:
		var sd0: StaffData = game.staff_type(String(k))
		return sd0 != null and sd0.shift == "night").size()
	w.note(tr("Hired here: %d (%d by day, %d by night) · see Hired") % [all_here.size(), all_here.size() - by_night, by_night])
	w.note(tr("The tsukumo work by night (7 pm to 5 am), while the day staff are home.") if _staff_night
		else tr("They work by day (5 am to 7 pm). At night the tsukumo take over: see By night."))
	list.sort_custom(func(a: StaffData, b: StaffData) -> bool: return a.unlock_level < b.unlock_level or (a.unlock_level == b.unlock_level and String(a.id) < String(b.id)))
	for d: StaffData in list:  # (D406: every type can be hired again: another of the same)
		var locked: bool = d.unlock_level > game.level
		var who: StaffData = d
		var hc: Button = w.card(staff_portrait(String(d.id)), tr(d.display_name), (tr("Level %d") % d.unlock_level) if locked else Money.t(tr("%d銭 · %d a day")) % [d.hire_cost, d.wage],
			not locked and game.coins >= d.hire_cost, func() -> void: _hire(who), Color("ffd27a"), func() -> void: open_staff_type_info(d))
		BuildShop.what_line(hc, tr("Starts at") + " " + _start_words(d))  # (D500: what the price buys: the level they start at, its speed)
		var sk: Array = StaffSkills.words(d.special)  # (D501: their special skill, above it)
		if not String(sk[0]).is_empty():
			BuildShop.what_line(hc, "★ " + String(sk[0]))
			hc.tooltip_text = "%s\n★ %s: %s" % [tr(d.display_name), sk[0], sk[1]]
		if d.start_level > 1:
			BuildShop.tag(hc, tr("Lv%d") % d.start_level, Color("d8902e"))
		var mine: int = game.staff.keys().filter(func(k: Variant) -> bool: return GameState.staff_base(String(k)) == String(d.id)).size()
		if mine > 0:  # (D1031: how many of this one are hired)
			BuildShop.what_line(hc, tr("Hired ×%d") % mine)


func _hired_of(role: int) -> Array:
	var hired: Array = game.staff.keys().filter(func(k: Variant) -> bool:
		var t: StaffData = game.staff_type(String(k))
		return t != null and int(t.role) == role)
	hired.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a).naturalnocasecmp_to(String(b)) < 0)
	return hired


## D470: everyone hired, by kind (sellers, farm helpers, tsukumo), each with their job, wage, Details and Let go.
func _staff_hired(w: CatalogWindow) -> void:
	# D584 (the owner: "in Hired, tabs on top for farm and market, each with day, night and all"): the farm's helpers
	# or the market's sellers, then everyone, by day or by night
	var bar := VBoxContainer.new()  # (D587, the owner: "these three under Farm and Market, not beside them")
	bar.add_theme_constant_override(&"separation", 6)
	# (D596, the owner: "clicking Market, the chosen button doesn't change"): the window keeps a header whose state is
	# unchanged; the choice is its state, so a new choice builds it again
	bar.set_meta(&"state", "%d/%d" % [_hired_side, _hired_shift])
	bar.add_child(_seg([["farm", tr("Farm")], ["shop", tr("Market")]], _hired_side, func(i: int) -> void: _hired_side = i))
	var shifts: HBoxContainer = _seg([["goals", tr("All")], ["day", tr("By day")], ["moon", tr("By night")]], _hired_shift,
		func(i: int) -> void: _hired_shift = i, 10)
	bar.add_child(shifts)
	w.header(bar)
	var role: int = StaffData.Role.HELPER if _hired_side == 0 else StaffData.Role.SELLER
	var listed: Array = _hired_of(role) + (_hired_of(StaffData.Role.GUARD) if _hired_side == 1 else [])  # (D1118: guards at the market)
	var hired: Array = listed.filter(func(k: Variant) -> bool:
		var night: bool = game.staff_type(String(k)).shift == "night"
		return _hired_shift == 0 or night == (_hired_shift == 2))
	for who: Variant in hired:
		w.row(_staff_row(String(who)))
	if hired.is_empty():
		w.note(tr("No one hired here yet: choose someone in Sellers or Farm helpers."))
	w.note(tr("Staff do their job by themselves and learn with work. Wages are paid when each day closes (on its record)."))


var _hired_side: int = 0  # (D584: 0 the farm's helpers, 1 the market's sellers)
var _hired_shift: int = 0  # (D584: 0 all, 1 by day, 2 by night)


## D584: a row of buttons, the chosen one lit; `chose(i)` then the window refreshed.
func _seg(items: Array, chosen: int, chose: Callable, font: int = 11) -> HBoxContainer:
	var seg := HBoxContainer.new()
	seg.add_theme_constant_override(&"separation", 6)
	for i: int in items.size():
		var label: String = String(items[i][1])
		var b: Button = UiStyle.button(label, font) if i == chosen else UiStyle.night_button(label, font)
		if i == chosen:  # (D587: the chosen one lit, as a primary button)
			UiStyle.kind(b, &"primary")
		b.icon = Icons.best(String(items[i][0]))
		b.add_theme_constant_override(&"icon_max_width", 18)
		var k: int = i
		b.pressed.connect(func() -> void:
			chose.call(k)
			_refresh_window())
		seg.add_child(b)
	return seg


func _staff_row(who: String) -> Control:
	var d: StaffData = game.staff_type(who)
	var s: Dictionary = game.staff[who]
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)  # (D465: compact enough to fit the window on a 960-wide screen)
	var face := TextureRect.new()
	var pic := staff_portrait(GameState.staff_base(who))
	face.texture = load(pic) as Texture2D if pic.begins_with("res://") else Icons.best(pic)
	face.custom_minimum_size = Vector2(44, 44)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(face)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 0)
	col.custom_minimum_size = Vector2(150, 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_line: String = game.staff_name(who) + "  " + tr("Lv%d") % int(s.level)  # (D1098: translated)
	var n: Label = UiStyle.label(name_line, 11, UiPanel.TEXT)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(n)
	var desc: Label = UiStyle.label(tr(d.description), 8, Color(UiPanel.TEXT, 0.65))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(150, 0)
	col.add_child(desc)
	var sk: Array = StaffSkills.words(d.special)  # (D501: their special skill)
	if not String(sk[0]).is_empty():
		var skl: Label = UiStyle.label("★ %s: %s" % [sk[0], sk[1]], 8, Color("ffd27a"))
		skl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		skl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		skl.custom_minimum_size = Vector2(150, 0)
		col.add_child(skl)
	row.add_child(col)
	if d.fixed_job.is_empty():
		var jobs: Array[String] = _jobs_for(d)  # (D559: the game's own picker of cards, not a system dropdown)
		var pick: Button = CardPicker.button(_job_cards(jobs, d.favourite), jobs.find(String(s.job)),
			func(i: int) -> void: _assign(who, jobs[i]), tr("Job") + "  ·  " + game.staff_name(who), 170.0)
		row.add_child(pick)
	else:
		var job: Label = UiStyle.label(_job_name(d.fixed_job), 10, Color("ffd27a"))
		job.custom_minimum_size = Vector2(160, 0)
		row.add_child(job)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(Icons.amount("coin", tr("%d a day") % d.wage, 20.0))
	if String(s.job) == "take_orders":  # (D421: what this taker takes)
		var set_b: Button = UiStyle.night_button(tr("Settings"), 9)
		set_b.pressed.connect(func() -> void: open_taker_settings(who))
		row.add_child(set_b)
	var info: Button = UiStyle.night_button(tr("Details"), 9)  # (polish-02 #30; polish-03 #23: Details)
	info.pressed.connect(func() -> void: open_helper_info(who))
	row.add_child(info)
	var go: Button = UiStyle.night_button(tr("Let go"), 9)
	go.pressed.connect(func() -> void: _let_go(who))
	row.add_child(go)
	return row


# --- polish-02 #30: a helper's card (click them on the farm, or Info in Staff) ---------------------------------------
# The owner: "clicking a helper shows time left on the contract, price, and what they did in the last 24 minutes".
# The contract runs day by day (paid at the game day's midnight: a game day is 24 real minutes), so its time left is
# the time to that midnight.

const WORK_VERBS: Dictionary = {"harvest": "Harvested", "plant": "Planted", "till": "Tilled", "craft": "Started making",
	"collect": "Collected", "pick_fruit": "Picked", "fish": "Caught", "gather": "Gathered", "feed_animal": "Fed the animals",
	"collect_animal": "Collected from the animals", "stock": "Restocked", "sell": "Sold", "deliver_order": "Delivered an order",
	"buy_seeds": "Bought seeds", "care_plant": "Cared for", "take_order": "Took an order",
	"give_request": "Brought a neighbour's request", "fill_order": "Filled a board order", "rush": "Rushed"}
const _WORDS_VERBS: Array = ["Harvested", "Planted", "Tilled", "Started making", "Collected", "Picked", "Caught", "Gathered",  # i18n
	"Fed the animals", "Collected from the animals", "Restocked", "Sold", "Delivered an order", "Bought seeds",  # i18n
	"Cared for", "Took an order", "Brought a neighbour's request", "Filled a board order", "Rushed", "Did some work"]  # i18n


const WORK_ICONS: Dictionary = {"harvest": "sickle", "plant": "seed_bag", "till": "hoe", "craft": "build", "collect": "storehouse",
	"pick_fruit": "sapling", "fish": "fish_trap", "gather": "pickaxe", "feed_animal": "egg", "collect_animal": "egg", "stock": "shop",
	"sell": "coin", "deliver_order": "orders", "buy_seeds": "seed_bag", "care_plant": "care_water", "take_order": "orders",
	"give_request": "heart", "fill_order": "orders", "rush": "rush"}


## D657: any thing's picture and name: a good, a farm item (feed, fertilizer, a tool) or a decoration ("decor:<key>").
func _thing_icon(id: String) -> String:
	if id.begins_with("decor:"):
		return "catalog_" + String(_entry_for_key(id.trim_prefix("decor:")).get("id", ""))
	var tool: FarmItemData = game.farm_item_types.get(StringName(id)) as FarmItemData
	return tool.icon if tool != null else id


func _thing_name(id: String) -> String:
	if id.begins_with("decor:"):
		return tr(String(_entry_for_key(id.trim_prefix("decor:")).get("name", "Decoration")))
	var tool: FarmItemData = game.farm_item_types.get(StringName(id)) as FarmItemData
	if tool != null:
		return tr(tool.display_name)
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	if item != null:
		return tr(item.display_name)
	var recipe: RecipeData = game.recipes.get(StringName(id)) as RecipeData  # (a recipe's id logged: what it makes)
	return output_name(recipe) if recipe != null else Icons.name_of(id)


## D505 (the owner: "give_request ×14" in the order keeper's details: "make sure this never happens anywhere"): the
## words for a job in the work log; a job without words of its own says "Did some work", never its id.
static func work_words(action: String) -> String:
	return String(WORK_VERBS.get(action, "Did some work"))


func open_helper_info(who: String) -> void:
	var d: StaffData = game.staff_type(String(who))
	if d == null or not game.staff.has(who):
		return
	var w := CatalogWindow.new()
	w.title = game.staff_name(who)  # (D406: "Hōki 2" for the second)
	var guard: bool = d.role == StaffData.Role.GUARD  # (D1125: a guard's card, from a click on them in the market)
	w.tabs.append(["guard" if guard else "person", tr("Guard") if guard else tr("Helper"), func(win: CatalogWindow) -> void: _fill_helper_info(win, who)])
	open_window(w)


## D499: the order keeper rushes one thing an order waits on (a crop growing, a batch at a workshop, an animal's good,
## a tree's fruit), with coins; the rules check he is allowed and keep him to his day's limit. True when one went.
func _keeper_rush(who: String, need_in: Dictionary) -> bool:
	# (D721, the owner: "the order keeper allowed to rush has to use it"; D731: "he keeps rushing the same things: what he
	# makes is the orders', so he makes just enough for the orders in time, no more"): what the orders still lack right
	# now (all they want, less what is stored and what is ready to collect: a rushed hen's egg, a done batch, a ripe
	# field), and what that is made from when it too is short; each thing rushed takes its yield off what is lacking,
	# so nothing is rushed twice for the same need
	var short: Dictionary = _keeper_short_now()
	var on_way: Dictionary = MarketRules.coming(game)
	for _depth: int in 2:
		for id: Variant in short.keys():
			for rc0: RecipeData in game.recipes.values():
				if String(rc0.output) != String(id):
					continue
				var batches: int = int(ceil(float(int(short[id])) / float(maxi(1, rc0.output_count))))
				for input: Variant in rc0.inputs:
					var lack: int = int(rc0.inputs[input]) * batches - game.count(StringName(String(input))) - int(on_way.get(String(input), 0))
					if lack > 0:
						short[String(input)] = maxi(int(short.get(String(input), 0)), lack)
				break
	if short.is_empty():
		return false
	var tries: Array = []  # [kind, key, item, yield]
	for key: Variant in game.fields:
		var crop: ItemData = game.items.get(StringName(String((game.fields[key] as Dictionary).get("crop", "")))) as ItemData
		if crop != null and short.has(String(crop.id)) and MarketRules.rush_left(game, "field", String(key)) > 0:
			tries.append(["field", String(key), String(crop.id), crop.harvest])
	for ws: Variant in game.crafting:
		var rc: RecipeData = game.recipes.get(StringName(String((game.crafting[ws] as Dictionary).get("recipe", "")))) as RecipeData
		var wanted: String = String(rc.output) if rc != null and short.has(String(rc.output)) else ""
		if wanted.is_empty():
			for q: Variant in (game.queues.get(ws, []) as Array):
				var rq: RecipeData = game.recipes.get(StringName(String((q as Dictionary).get("recipe", "") if q is Dictionary else q))) as RecipeData
				if rq != null and short.has(String(rq.output)):
					wanted = String(rq.output)
					break
		if not wanted.is_empty() and MarketRules.rush_left(game, "craft", String(ws)) > 0:
			tries.append(["craft", String(ws), wanted, rc.output_count if rc != null and String(rc.output) == wanted else 0])
	for pen: String in MarketRules.ANIMALS.keys():
		for i: int in MarketRules.pen(game, pen).size():
			var product: String = MarketRules.animal_product(game, pen, i)
			if short.has(product) and MarketRules.animal_state(game, pen, i) == "eating" and MarketRules.rush_left(game, "animal", "%s:%d" % [pen, i]) > 0:
				tries.append(["animal", "%s:%d" % [pen, i], product, 1])
	for plot: Variant in game.orchard:
		var tt: TreeData = game.tree_types.get(StringName(String((game.orchard[plot] as Dictionary).get("tree", "")))) as TreeData
		if tt != null and short.has(String(tt.fruit)) and MarketRules.rush_left(game, "tree", String(plot)) > 0:
			tries.append(["tree", String(plot), String(tt.fruit), 2])
	for t: Array in tries:
		var item: String = String(t[2])
		if int(short.get(item, 0)) <= 0:
			continue  # (already covered by what was rushed before it)
		var r: BackendResult = await _staff_ask(&"rush", {"kind": String(t[0]), "key": String(t[1]), "pay": "coins"}, who)
		if r.accepted:
			return true
		if r.error == &"rush_cap" or r.error == &"not_allowed" or r.error == &"not_enough_coins":
			_rush_cap_reached(who, r.error)
			return false
	return await _keeper_make_room(who, need_in)


var _rush_cap_told: Dictionary = {}  # who -> when the player was last told the keeper's rush limit is used up


## D983 (the owner: "when he has spent all the rushes allowed in 24 minutes, a notification in the list and a pop-up
## saying so; from there the player opens their card to change the limit"): once per 24 minutes at most.
func _rush_cap_reached(who: String, error: StringName) -> void:
	if error != &"rush_cap":
		return
	if game.now() - int(_rush_cap_told.get(who, -100000)) < MarketRules.WORK_LOG_SECONDS:
		return
	_rush_cap_told[who] = game.now()
	var s: Dictionary = game.staff.get(who, {})
	var name_text: String = game.staff_name(who)
	var cap_text: String = Money.t("%d銭") % int(s.get("rush_cap", MarketRules.KEEPER_RUSH_CAP))
	notify("keeper_rush", tr("%s has used all the rushes allowed (%s in 24 minutes): click to change the limit") % [name_text, cap_text],
		func() -> void: open_helper_info(who), "", "coin")
	var card := NeedCard.new()  # (the pop-up, as a gatherer out of tools: its button opens their card)
	card.icon_id = "coin"
	card.title_text = tr("%s has used all their rushes") % name_text
	card.body = tr("%s spent the %s allowed for rushing in the last 24 minutes. Orders may wait until the limit frees up, or raise it on their card.") \
		% [name_text, cap_text]
	card.go_words = tr("Change the rush limit")
	card.on_go = func() -> void: open_helper_info(who)
	_show_overlay(card, card.closed)


## D731: what the keeper's orders want now, less what is stored and what is ready to collect: item -> how many short.
func _keeper_short_now() -> Dictionary:
	var want: Dictionary = {}
	for e: Variant in MarketRules.keeper_queue(game):
		for id: Variant in ((e as Dictionary).items as Dictionary):
			want[String(id)] = int(want.get(String(id), 0)) + int(e.items[id])
	var ready: Dictionary = {}
	for pen: String in MarketRules.ANIMALS.keys():
		for i: int in MarketRules.pen(game, pen).size():
			if MarketRules.animal_state(game, pen, i) == "ready":
				var p: String = MarketRules.animal_product(game, pen, i)
				ready[p] = int(ready.get(p, 0)) + 1
	for ws: Variant in game.crafting:
		var job: Dictionary = game.crafting[ws]
		var rc: RecipeData = game.recipes.get(StringName(String(job.get("recipe", "")))) as RecipeData
		if rc != null and game.now() >= int(job.get("start", 0)) + int(job.get("seconds", 0)):
			ready[String(rc.output)] = int(ready.get(String(rc.output), 0)) + rc.output_count
	for key: Variant in game.fields:
		var crop: ItemData = game.items.get(StringName(String((game.fields[key] as Dictionary).get("crop", "")))) as ItemData
		if crop != null and MarketRules.growth(game, String(key)) >= 1.0:
			ready[String(crop.id)] = int(ready.get(String(crop.id), 0)) + crop.harvest
	var out: Dictionary = {}
	for id: Variant in want:
		var lack: int = int(want[id]) - game.count(StringName(String(id))) - int(ready.get(String(id), 0))
		if lack > 0:
			out[String(id)] = lack
	return out


## D722 (the owner: "no free plot or factory slot: the order keeper rushes the plots and slots to free them for the
## order's goods, then rushes those"): a needed crop with every plot busy growing something else: one of those plots
## rushed and harvested; a needed good whose workshop has every slot busy: its batch rushed and collected. The freed
## plot or slot is then used by his usual work, and what he plants or starts is rushed on his next turns.
func _keeper_make_room(who: String, need: Dictionary) -> bool:
	var farm := places.places.get(&"farm") as FarmBase if places != null else null
	if farm == null or farm.layout == null:
		return false
	var crop_needed: bool = false
	for id: Variant in need:
		var it: ItemData = game.items.get(StringName(String(id))) as ItemData
		if it != null and it.kind == ItemData.Kind.CROP:
			crop_needed = true
	if crop_needed:
		var free_plot: bool = false
		var busy: Array[String] = []
		for i: int in farm.layout.pieces.size():
			var k: int = farm.layout.pieces[i].kind
			if k != PlacePiece.Kind.FIELD and k != PlacePiece.Kind.PADDY:
				continue
			var key := field_key(i)
			if _plot_locked(farm, i):
				continue
			if MarketRules.growth(game, key) < 0.0:
				free_plot = true
				break
			if not need.has(String((game.fields.get(key, {}) as Dictionary).get("crop", ""))):
				busy.append(key)
		if not free_plot:
			for key: String in busy:
				if MarketRules.rush_left(game, "field", key) <= 0:
					continue
				var r: BackendResult = await _staff_ask(&"rush", {"kind": "field", "key": key, "pay": "coins"}, who)
				if r.accepted:
					await _staff_ask(&"harvest", {"field": key}, who)
					return true
				if r.error in [&"rush_cap", &"not_allowed", &"not_enough_coins"]:
					_rush_cap_reached(who, r.error)
					return false
	for id: Variant in need:  # (a needed good's workshop full: its front batch rushed and collected)
		for rc: RecipeData in game.recipes.values():
			if String(rc.output) != String(id):
				continue
			var ws: String = String(rc.workshop)
			if not game.crafting.has(ws):
				break
			var step: int = MarketRules.factory_step(game, ws)
			if MarketRules.slots_used(game, ws) < MarketRules.queue_size(step):
				break  # (a slot is free)
			if MarketRules.rush_left(game, "craft", ws) > 0:
				var r2: BackendResult = await _staff_ask(&"rush", {"kind": "craft", "key": ws, "pay": "coins"}, who)
				if r2.accepted:
					await _staff_ask(&"collect", {"workshop": ws}, who)
					return true
				if r2.error in [&"rush_cap", &"not_allowed", &"not_enough_coins"]:
					_rush_cap_reached(who, r2.error)
					return false
			break
	return false


func _fill_helper_info(w: CatalogWindow, who: String) -> void:
	var d: StaffData = game.staff_type(String(who))
	var s: Dictionary = game.staff.get(who, {})
	if d == null or s.is_empty():
		w.note(tr("No longer working here."))
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 14)
	var tex: Texture2D = CustomerBook.portrait(StringName(GameState.staff_base(String(who))))  # (D423: "<id>#2": the same face)
	head.add_child(_row_picture(tex if tex != null else Icons.line_texture("person"), 64.0, Color("ffd27a")))
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	head.add_child(col)
	# (D423: their name, the player's to set: shown over their head and everywhere they are listed)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override(&"separation", 8)
	var field := LineEdit.new()
	field.text = game.staff_name(who)
	field.max_length = MarketRules.STAFF_NAME_MAX
	field.custom_minimum_size = Vector2(220, 34)
	field.add_theme_font_size_override(&"font_size", UiStyle.text_size(12))
	field.select_all_on_focus = true
	name_row.add_child(field)
	var rename := func() -> void:
		var r: BackendResult = await ask(&"rename_staff", {"who": who, "name": field.text})
		if r.accepted:
			_sound(&"pop")
			_refresh_name_plates()
			if is_instance_valid(_window):
				_window.title = game.staff_name(who)
			_refresh_window()
	field.text_submitted.connect(func(_t: String) -> void: rename.call())
	var save_b: Button = UiStyle.button(tr("Rename"), 10)
	save_b.pressed.connect(func() -> void: rename.call())
	name_row.add_child(save_b)
	col.add_child(name_row)
	col.add_child(_plain("%s  ·  %s  ·  %s" % [tr(d.display_name), tr("Level %d") % int(s.get("level", 1)), _job_name(String(s.get("job", "")))], 10, Color("ffd27a")))
	w.row(head)
	if String(s.get("job", "")) == "gather" or GatherHelper.allowance(game, who) > 0:  # (D808: his allowance, contract and shift)
		_gatherer_rows(w, who)
	if String(s.get("job", "")) == "orders":  # (D499: may the order keeper rush, and up to how much a day)
		var rush_row := HBoxContainer.new()
		rush_row.add_theme_constant_override(&"separation", 10)
		var on: bool = bool(s.get("rush", true))  # (D817, the owner: "this should be on by default")
		var cap: int = int(s.get("rush_cap", MarketRules.KEEPER_RUSH_CAP))
		var allow := CheckButton.new()
		allow.text = tr("Allow rushing with coins")
		allow.button_pressed = on
		allow.focus_mode = Control.FOCUS_NONE
		allow.toggled.connect(func(v: bool) -> void:
			await ask(&"set_keeper_rush", {"who": who, "on": v, "cap": cap})
			_refresh_window())
		rush_row.add_child(allow)
		rush_row.add_child(_plain(tr("Up to"), 10, Color(UiPanel.TEXT, 0.7)))
		# (D519, the owner: "the order keeper's rush: the player can type the amount"): coins a day, typed in
		var amount := SpinBox.new()
		amount.min_value = 0
		amount.max_value = MarketRules.KEEPER_RUSH_CAP_MAX
		amount.step = 10
		amount.value = cap
		# (D660, the owner: "can't type in this input, it doesn't focus": it was locked while rushing was off; the
		# limit may be set any time, rushing on or off)
		amount.editable = true
		amount.get_line_edit().focus_mode = Control.FOCUS_ALL
		amount.select_all_on_focus = true
		amount.custom_minimum_size = Vector2(110, 30)
		amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		amount.tooltip_text = tr("Coins a day the order keeper may spend on rushing")
		var sending: Array = [false]
		var send := func(v: float) -> void:
			if sending[0] or int(v) == cap:
				return
			sending[0] = true
			await ask(&"set_keeper_rush", {"who": who, "on": on, "cap": int(v)})
			sending[0] = false
			_refresh_window()
		amount.get_line_edit().text_submitted.connect(func(_t: String) -> void:
			amount.apply()
			send.call(amount.value))
		amount.get_line_edit().focus_exited.connect(func() -> void:
			amount.apply()
			send.call(amount.value))
		rush_row.add_child(amount)
		rush_row.add_child(Icons.amount("coin", tr("per 24 minutes"), 20.0, UiPanel.TEXT if on else Color(UiPanel.TEXT, 0.5)))
		var spent: int = MarketRules.keeper_rush_spent(game, who)  # (D941: the last 24 minutes)
		rush_row.add_child(_plain(tr("used %d in the last 24 min") % spent, 10, Color(UiPanel.TEXT, 0.6)))
		w.row(rush_row)
		w.note(tr("When allowed, the order keeper rushes what an order waits on (a crop, a batch, an animal, a tree), never more than this in any 24 minutes."))
	var actions := HBoxContainer.new()  # (D423: their job, their settings, letting them go: all here)
	actions.add_theme_constant_override(&"separation", 10)
	if d.fixed_job.is_empty():
		var jobs: Array[String] = _jobs_for(d)  # (D559)
		var pick: Button = CardPicker.button(_job_cards(jobs, d.favourite), jobs.find(String(s.get("job", ""))),
			func(i: int) -> void:
				await _assign(who, jobs[i])
				_refresh_name_plates()
				_refresh_window(), tr("Job") + "  ·  " + game.staff_name(who), 210.0)
		actions.add_child(pick)
	if String(s.get("job", "")) == "take_orders":
		var set_b: Button = UiStyle.button(tr("Settings"), 10)
		set_b.pressed.connect(func() -> void: open_taker_settings(who))
		actions.add_child(set_b)
	var up_cost: Dictionary = MarketRules.staff_upgrade_cost(game, who)  # (D447: their level is the player's to raise)
	if not up_cost.is_empty():
		var up_b: Button = UiStyle.button(tr("Upgrade to level %d") % (int(s.get("level", 1)) + 1) + "  " + Money.t("%d銭") % int(up_cost.coins)
			+ "  " + Money.t("%d狐") % int(up_cost.fox), 10)
		UiStyle.kind(up_b, &"buy")
		up_b.disabled = game.coins < int(up_cost.coins) or game.fox < int(up_cost.fox) or not Materials.has_all(game, up_cost.items)
		up_b.pressed.connect(func() -> void:
			var r: BackendResult = await ask(&"upgrade_staff", {"who": who})
			if r.accepted:
				_sound(&"chime")
				hud.toast(tr("%s learned a lot: level %d!") % [game.staff_name(who), int(r.data.level)])
				_refresh_name_plates()  # (D475: the new level over their head)
				_refresh_window())
		actions.add_child(up_b)
	var go_b: Button = UiStyle.button(tr("Let go"), 10)
	go_b.pressed.connect(func() -> void:
		await _let_go(who)
		close_window())
	actions.add_child(go_b)
	w.row(actions)
	if not up_cost.is_empty():
		w.row(_mats_row(up_cost.items))
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override(&"separation", 18)
	# polish-03 #23 (the owner: "Details: role, speed, price, contract time, work done in the last 24 min")
	facts.add_child(Icons.amount("person", tr(String(STAFF_TABS[int(d.role)][1])), 24.0))
	facts.add_child(Icons.amount("star", tr("Speed ×%.2f") % MarketRules.staff_speed(game, who), 24.0))
	# D996 (the owner: "hiring already prepays a period: why does it still count 24 minutes?"; chose to keep the fee and
	# the wage and make it clear): the hire price is a one-time fee, the clock counts to the next day's wage
	facts.add_child(Icons.amount("clock", Money.t(tr("Next wage (%d銭) in %s")) % [d.wage, _time(MarketRules.contract_left(game))], 24.0))
	facts.add_child(Icons.amount("coin", Money.t(tr("Hiring fee %d銭 (once)")) % d.hire_cost, 24.0))
	w.row(facts)
	w.note(tr("The hiring fee is paid once. Then a wage each game day (24 minutes), paid at midnight while you play; they stay until you let them go."))
	var log: Array = MarketRules.work_log(game, who)
	var sums: Dictionary = {}  # "action|item" -> count, in the order first done
	for e: Variant in log:
		var key: String = "%s|%s" % [String(e[1]), String(e[2])]
		sums[key] = int(sums.get(key, 0)) + int(e[3])
	w.row(_plain(tr("In the last 24 minutes"), 12, Color("ffd27a")))
	if String(s.get("job", "")) == "orders":  # (D940, the owner: "the order keeper's details: the orders, coins and night coins made in 24 minutes")
		var n_orders: int = 0
		var coins_made: int = 0
		var fox_made: int = 0
		for e: Variant in log:
			if String(e[1]) in ["deliver_order", "give_request", "fill_order"]:
				n_orders += 1
				coins_made += int(e[4]) if (e as Array).size() > 4 else 0
				fox_made += int(e[5]) if (e as Array).size() > 5 else 0
		var made := HBoxContainer.new()
		made.add_theme_constant_override(&"separation", 22)
		made.add_child(Icons.amount("orders", tr("%d orders delivered") % n_orders, 26.0))
		made.add_child(Icons.amount("coin", Money.t("+%d銭") % coins_made, 26.0, Color("ffd27a")))
		made.add_child(Icons.amount("kokorozuke", Money.t("+%d心付") % fox_made, 26.0, Color(0.7, 0.85, 1.0)))
		w.row(made)
	if sums.is_empty():
		w.note(tr("Nothing yet: they start when there is work to do."))
	for key: Variant in sums:
		var action: String = String(key).get_slice("|", 0)
		var item: String = String(key).get_slice("|", 1)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		var pic := TextureRect.new()
		# (D657, the owner: "Collected ×2", "Started making ×2" with no picture or name: a decoration, a farm item or
		# a good the log couldn't name; now each its own, and the job's own picture when there is no thing)
		var icon_id: String = _thing_icon(item) if not item.is_empty() else ""
		pic.texture = Icons.best(icon_id) if not icon_id.is_empty() and Icons.best(icon_id) != null \
			else Icons.best(String(WORK_ICONS.get(action, "goals")))
		if Icons.is_line(icon_id if not icon_id.is_empty() and Icons.best(icon_id) != null else String(WORK_ICONS.get(action, "goals"))):
			pic.material = Icons.glow_material(&"default")
		pic.custom_minimum_size = Vector2(36, 36)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(pic)
		var what: String = tr(work_words(action))
		if not item.is_empty():
			what += "  " + _thing_name(item)
		row.add_child(_plain("%s  ×%d" % [what, int(sums[key])], 11))
		w.row(row)


func _jobs_for(d: StaffData) -> Array[String]:
	var out: Array[String] = [""]
	if d.role == StaffData.Role.GUARD:  # (D1122: a guard post, the town's first)
		for p: Dictionary in ThiefRules.posts(game):
			out.append(ThiefRules.job_for_post(game, String(p.uid)))
		return out
	if d.role == StaffData.Role.SELLER:
		out.append("take_orders")  # (D421: taking the customers' orders round the market)
		for slot_id: Variant in game.lots:
			var t: TownBuildingData = game.lot_type(StringName(slot_id))
			if t != null and t.kind == TownBuildingData.Kind.SHOP:
				out.append("store:" + String(slot_id))
	else:
		out.append_array(MarketRules.HELPER_JOBS)
	return out


func _job_name(job: String) -> String:
	if ThiefRules.is_guard_job(job):  # (D1122: the guard post they are at)
		return post_name(ThiefRules.post_of(game, job))
	if job.begins_with("store:"):  # (D468: the place's own name, or its town name numbered when there are several)
		var id: String = job.trim_prefix("store:")
		var names: Dictionary = _place_names()
		if names.has(id):
			return String(names[id])
		var t: TownBuildingData = game.lot_type(StringName(id))
		return tr(t.display_name) if t != null else job
	return tr(String(JOB_NAMES.get(job, GamePlay.plain_words(job))))


## D524 (the owner: "when hiring a helper, an option to set the job right there"): hired, then their job chosen at once
## (a small card of the jobs they can do), or straight to `job` when it is known (hired from a stall's Staff tab).
func _hire(d: StaffData, job: String = "") -> void:
	var r: BackendResult = await ask(&"hire_staff", {"who": String(d.id)})
	if not r.accepted:
		return
	var who := String(r.data.get("who", String(d.id)))  # (D524: the one hired: "<id>#2" for a second one)
	_sound(&"fanfare")
	if not d.fixed_job.is_empty():
		_welcome(who, d, d.fixed_job)  # (D783)
		return
	if not job.is_empty():
		var a: BackendResult = await ask(&"assign_staff", {"who": who, "job": job})
		_refresh_window()
		if a.accepted:
			_welcome(who, d, job)
		else:
			hud.toast(tr("%s joins the market!") % game.staff_name(who))
		return
	_pick_job(who, d)


## D783 (the owner: "after hiring and choosing their position, a card of congratulations: where they work, at what
## time, their character and their role's special").
const _WORDS_ROLES: Array = ["A seller", "A farm helper", "A tsukumogami, a tool spirit"]  # i18n


func _welcome(who: String, d: StaffData, job: String) -> void:
	var card := WelcomeStaffCard.new()
	card.portrait = CustomerBook.portrait(StringName(GameState.staff_base(who)))
	card.who_name = game.staff_name(who)
	card.role_name = tr(["A seller", "A farm helper", "A tsukumogami, a tool spirit"][clampi(int(d.role), 0, 2)])
	card.work_name = _job_name(job)
	card.work_icon = String(JOB_ICONS.get(job, "person"))
	if job.begins_with("store:"):
		var t: TownBuildingData = game.lot_type(StringName(job.trim_prefix("store:")))
		if t != null and not t.icon.is_empty():
			card.work_icon = t.icon
	card.hours = tr("By night, 7 pm to 5 am") if d.shift == "night" else (tr("By day, 5 am to 7 pm") if d.shift == "day" else tr("Day and night"))
	if not d.special.is_empty():
		var sw: Array = StaffSkills.words(d.special)
		card.special_name = String(sw[0])
		card.special_words = String(sw[1]) if sw.size() > 1 else ""
	elif not d.fixed_job.is_empty():
		card.special_name = _job_name(d.fixed_job)
		card.special_words = tr("Does it all by itself")
	await _show_overlay(card, card.closed, true)  # (D1064: at once)
	staff_refresh_now()  # (D872, the owner: "remove going to the area after a hire: the pop-up is enough": D853/D864's tour is off)


## D853 (the owner: "after hiring a farm helper or market staff, show them right away; now it doesn't"): once the
## welcome card closes, the new one is brought in at once (not on the next staff round), the window closed, the view
## taken to where they work with the arrow over them; off their shift (a night spirit hired by day), a line says when
## they come.
func _show_new_staff(who: String, job: String) -> void:
	staff_refresh_now()
	var where: StringName = &"farm" if FarmLife.farm_job(job) else (&"market" if job.begins_with("store:") or job == "take_orders" else &"")
	if where.is_empty() or places == null or not places.places.has(where):
		return
	# (D864, the owner: "4 s, then open again the window that was open"): the window is set aside, not closed, and
	# comes back where it was once they have been shown
	var was_place: StringName = places.current
	var win: CatalogWindow = _window if _window != null and is_instance_valid(_window) else null
	if win != null:
		win.visible = false
	await _arrive(where)
	staff_refresh_now()  # (the place is in the world now: anyone still missing is brought in)
	var c: MarketCharacter = null
	if where == &"farm":
		var farm := places.places.get(&"farm") as FarmBase
		c = farm.life.helpers.get(who) as MarketCharacter if farm != null and farm.life != null else null
	else:
		c = (_seller_nodes.get(who) if _seller_nodes.has(who) else _taker_nodes.get(who)) as MarketCharacter
	if c != null and is_instance_valid(c):
		var p: PlaceBase = places.places[where]
		if p.camera != null:
			p.camera.target_position = Vector3(c.position.x, 0.0, c.position.z)
			p.camera.target_zoom = minf(p.camera.target_zoom, 0.35)
		if c._wanted_presence() < 0.5:
			var sd: StaffData = game.staff_type(who)
			hud.toast(tr("%s starts work at night (7 pm).") % game.staff_name(who) if sd != null and sd.shift == "night"
				else tr("%s starts work in the morning (5 am).") % game.staff_name(who))
		else:
			_point_world(c)
	await get_tree().create_timer(4.0).timeout
	if _hint_arrow != null and is_instance_valid(_hint_arrow):
		_hint_arrow.queue_free()
		_hint_arrow = null
	if win != null and is_instance_valid(win):
		if places.current != was_place:
			await _arrive(was_place)
		if is_instance_valid(win):
			win.visible = true
			win._refresh = 0.0


## D524: the jobs a new hire can do, one button each (the places still without a seller first), and Later.
func _pick_job(who: String, d: StaffData) -> void:
	# D607 (the owner: "improve the second like the first"): the same cards as the job field: each job's picture, name
	# (a star on their favourite) and what they will do; the places with nobody yet first; ✕ for later
	var jobs: Array[String] = _jobs_for(d).filter(func(j: String) -> bool: return not j.is_empty())
	jobs.sort_custom(func(a: String, b: String) -> bool:  # (the places with nobody yet first)
		var ea: bool = a.begins_with("store:") and game.sellers_at(a.trim_prefix("store:"), true).is_empty()
		var eb: bool = b.begins_with("store:") and game.sellers_at(b.trim_prefix("store:"), true).is_empty()
		return ea and not eb)
	var picker := CardPicker.new()
	picker.title_text = tr("%s joins! Their job:") % game.staff_name(who)
	picker.face = CustomerBook.portrait(StringName(GameState.staff_base(who)))
	picker.options = _job_cards(jobs, d.favourite)
	picker.current = -1
	picker.on_pick = func(i: int) -> void:
		var jb: String = jobs[i]
		var a: BackendResult = await ask(&"assign_staff", {"who": who, "job": jb})
		_refresh_window()
		if a.accepted:
			_sound(&"knock")
			_welcome(who, d, jb)  # (D783)
		else:
			_show_drop(a)
	get_tree().root.add_child(picker)


func _assign(who: String, job: String) -> void:
	var r: BackendResult = await ask(&"assign_staff", {"who": who, "job": job})
	if r.accepted:
		_sound(&"knock")


func _let_go(who: String) -> void:
	var r: BackendResult = await ask(&"let_go", {"who": who})
	if r.accepted:
		hud.toast(tr("They wave goodbye; you can hire them again any time."))


## D421: an order taker's turn: of the customers' offers in the market now, the one this taker accepts (their time of
## day, their settings) with the most preferred goods, then the dearest, taken for the player (if a slot is free); the
## taker walks over to that customer.
## D421: an order taker's settings window: how many goods an order may have, and each good: any, first (priority)
## or never (not taken); a tap on a good cycles it.
func open_taker_settings(who: String) -> void:
	var w := CatalogWindow.new()
	w.title = game.staff_name(who) + "  ·  " + tr("Order taker")
	w.tabs = [["orders", tr("Orders"), func(win: CatalogWindow) -> void: _fill_taker_settings(win, who)]]
	open_window(w)


func _fill_taker_settings(w: CatalogWindow, who: String) -> void:
	var s: Dictionary = MarketRules.taker_settings(game, who)
	var save := func(max_n: int, prefer: Array, exclude: Array) -> void:
		await ask(&"set_taking", {"who": who, "max": max_n, "prefer": prefer, "exclude": exclude})
		_refresh_window()
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 10)
	head.add_child(_plain(tr("Goods in an order, at most: %d") % int(s.max), 11))
	for step: int in [-1, 1]:
		var sign_text: String = "−" if step < 0 else "+"  # (not a game text)
		var b: Button = UiStyle.button(sign_text, 12)
		var k: int = step
		b.pressed.connect(func() -> void: save.call(clampi(int(s.max) + k, 1, 60), s.prefer, s.exclude))
		head.add_child(b)
	w.row(head)
	var tap_note: Label = _plain(tr("Tap a good: any → first → never."), 13, Color("ffd27a"))  # (D821: bigger, clearer)
	w.row(tap_note)
	for item: ItemData in _sorted_items(-1):
		if not OrderRules.orderable(game, item):
			continue
		var id := String(item.id)
		var first: bool = (s.prefer as Array).has(id)
		var never: bool = (s.exclude as Array).has(id)
		var state: String = ("★ " + tr("First")) if first else (("✕ " + tr("Never")) if never else tr("Any"))
		var tint: Color = Color("8fd694") if first else (Color("ff7a6a") if never else Color(UiPanel.TEXT, 0.6))
		var tc: Button = w.card(id, tr(item.display_name), state, true, func() -> void:
			var prefer: Array = (s.prefer as Array).duplicate()
			var exclude: Array = (s.exclude as Array).duplicate()
			if first:
				prefer.erase(id)
				exclude.append(id)
			elif never:
				exclude.erase(id)
			else:
				prefer.append(id)
			save.call(int(s.max), prefer, exclude),
			tint)
		# (D821, the owner: "a different colour highlight for each, the text bigger so it is clearer"): First green,
		# Never red, each its card tinted and framed in its colour; Any plain; the choice in large type
		if first or never:
			for st: String in ["normal", "hover", "pressed", "disabled"]:
				var box := (tc.get_theme_stylebox(StringName(st)) as StyleBoxFlat).duplicate() as StyleBoxFlat if tc.get_theme_stylebox(StringName(st)) is StyleBoxFlat else null
				if box != null:
					box.bg_color = Color(tint.darkened(0.55), 0.55 if st != "hover" else 0.75)
					box.border_color = tint
					box.set_border_width_all(3)
					tc.add_theme_stylebox_override(StringName(st), box)
		var labels: Array = tc.find_children("*", "Label", true, false)
		if not labels.is_empty():
			var sub_l := labels.back() as Label
			sub_l.add_theme_font_size_override(&"font_size", UiStyle.text_size(15))
			sub_l.add_theme_color_override(&"font_color", tint if (first or never) else Color(UiPanel.TEXT, 0.7))


## D433 (the owner 13 Dec: "the order takers walk to the customer to take the order, not stand in one place, and go to
## different customers, not the same"): one turn at a time per taker; a customer one taker is going to is left to them.
var _taker_busy: Dictionary = {}  # taker -> true during their turn
var _taker_for: Dictionary = {}  # taker -> the customer they are going to


func _take_orders_work(who: String) -> void:
	if _taker_busy.has(who):
		return
	_taker_busy[who] = true
	await _taker_turn(who)
	_taker_for.erase(who)
	_taker_busy.erase(who)


func _taker_turn(who: String) -> void:
	var s: Dictionary = MarketRules.taker_settings(game, who)
	var best: String = ""
	var best_score: float = -1.0
	for customer: Variant in game.offers:
		if _taker_for.values().has(String(customer)):
			continue  # (another taker is on their way to them)
		var offer: Dictionary = game.offers[customer]
		if not MarketRules.taker_accepts(game, who, String(customer), offer):
			continue
		var score: float = float(int(offer.get("coins", 0)))
		for id: Variant in offer.get("items", {}):
			if (s.prefer as Array).has(String(id)):
				score += 10000.0
		# (D722, the owner: "the order taker takes first what the farm has; if none, any"): all its goods in the storehouse
		# (beyond what the orders already hold) first, then the most of them
		var have_all: bool = true
		var have_some: int = 0
		for id: Variant in offer.get("items", {}):
			var free: int = game.count(StringName(String(id))) - MarketRules.held_for_orders(game, String(id))
			if free >= int(offer.items[id]):
				have_some += 1
			else:
				have_all = false
		score += (1000000.0 if have_all else 0.0) + 50000.0 * have_some
		if score > best_score:
			best_score = score
			best = String(customer)
	if best.is_empty():
		_taker_stroll(who)
		return
	_taker_for[who] = best
	if not await _taker_reach(who, best):  # (they walk over first; the order is taken when they are there)
		return
	if not game.offers.has(best):
		return
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"take_order", {"who": best, "taker": who}))
	if r.accepted:
		var c: MarketCharacter = _taker_nodes.get(who) as MarketCharacter
		var life: KeeperLife = KeeperLife.of(c) if c != null and is_instance_valid(c) else null
		if life != null:
			life.perform(&"wave")
		hud.toast(tr("%s took an order from %s.") % [game.staff_name(who), _who_name(best)])


## D433: the taker walks up to the customer (following them as they shop); true once there, or at once when the market
## isn't on screen; false if the customer left or stayed out of reach for 20 s.
func _taker_reach(who: String, customer: String) -> bool:
	var market := places.places.get(&"market") as MarketBase
	var c: MarketCharacter = _taker_nodes.get(who) as MarketCharacter
	if places.current != &"market" or market == null or c == null or not is_instance_valid(c) or not c.visible:
		return true
	var waited: float = 0.0
	var aim := Vector3.INF
	while waited < 20.0:
		var them: Node3D = market.present_ids.get(StringName(customer)) as Node3D
		if them == null or not is_instance_valid(them) or not game.offers.has(customer) or not is_instance_valid(c):
			return false
		if not c.is_inside_tree() or not them.is_inside_tree():  # (the player went to another place meanwhile)
			return true
		var to_them: Vector3 = them.global_position - c.global_position
		to_them.y = 0.0
		if to_them.length() < 1.4:
			c.walk(PackedVector3Array())
			c.face_point = them.global_position
			return true
		if aim == Vector3.INF or aim.distance_to(them.global_position) > 0.8:
			aim = them.global_position
			var way: PackedVector3Array = market.dry_route(c.position, them.global_position - to_them.normalized() * 1.0)
			if way.is_empty():
				return false  # (D438: no dry way to them: never across the water)
			c.walk(way, true)
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	return false


## D472 (the owner: "the order taker walks faster, ×1.75 instead of the customers' 1.5, so he catches them").
const TAKER_PACE: float = 1.75


## D433: no order to take: the taker strolls among the customers now and then (never standing still all day).
func _taker_stroll(who: String) -> void:
	var market := places.places.get(&"market") as MarketBase
	var c: MarketCharacter = _taker_nodes.get(who) as MarketCharacter
	if places.current != &"market" or market == null or c == null or not is_instance_valid(c) or randf() > 0.5:
		return
	var people: Array = market.present_ids.values().filter(func(n: Variant) -> bool: return n != null and is_instance_valid(n))
	if people.is_empty():
		return
	var them: Node3D = people[randi() % people.size()]
	var off := Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	var way: PackedVector3Array = market.dry_route(c.position, them.global_position + off)  # (D438: on dry ground)
	if not way.is_empty():
		c.walk(way, true)


var _taker_nodes: Dictionary = {}  # who -> MarketCharacter


## D421: the order takers in the market: each starts by the market's middle; when they take an order they walk to the
## customer and bow (their action), then wait there for the next.
func _show_takers(market: MarketBase) -> void:
	for who: Variant in _taker_nodes.keys():
		if not is_instance_valid(_taker_nodes[who]) or String(game.staff.get(who, {}).get("job", "")) != "take_orders":
			if is_instance_valid(_taker_nodes[who]):
				(_taker_nodes[who] as Node).queue_free()
			_taker_nodes.erase(who)
	var k: int = 0
	for who: Variant in game.staff:
		if String(game.staff[who].job) != "take_orders" or _taker_nodes.has(who):
			continue
		var data := load("res://data/characters/%s.tres" % GameState.staff_base(String(who))) as CastCharacterData
		if data == null or data.model == null:
			continue
		var c := MarketCharacter.new()
		c.name = "Taker_%s" % String(who).replace("#", "_")
		c.model_scene = data.model
		c.colour_texture = data.colour_texture  # (D834)
		c.lighting = market.lighting
		c.walk_speed = data.walk_speed_m_s
		c.pace = TAKER_PACE  # (D472: quicker than the customers' 1.5, so they catch them)
		c.pause_seconds = 9999.0
		c.still_face = data.still_face
		c.shadow_size = 0.42 * data.height_m
		var tsukumo: bool = game.staff_type(String(who)).role == StaffData.Role.TSUKUMOGAMI
		c.shown = MarketCharacter.Shown.NIGHT if tsukumo else MarketCharacter.Shown.DAY
		var at: Vector3 = market.camera.target_position if market.camera != null else Vector3.ZERO
		c.position = at + Vector3(1.5 * k, 0, 2.0)
		market.add_child(c)
		KeeperLife.attach(c, [&"look", &"wave"] as Array[StringName], Vector2(8.0, 16.0))
		_name_plate(c, String(who), data.height_m)  # (D423)
		_taker_nodes[who] = c
		k += 1


## D423: a working helper's name plate (made again after a rename).
func _name_plate(c: Node, who: String, height: float) -> void:
	var old: Node = c.get_node_or_null(^"RarityPlate")
	if old != null:
		old.free()
	var plate: RarityPlate = GameState.staff_plate(game, who, height)
	if plate != null:
		c.add_child(plate)


## D423: every working helper's plate says their name now (after a rename).
func _refresh_name_plates() -> void:
	var farm := places.places.get(&"farm") as FarmBase
	for nodes: Dictionary in [_seller_nodes, _taker_nodes, farm.life.helpers if farm != null and farm.life != null else {}]:
		for who: Variant in nodes:
			var c: Node = nodes[who]
			if not is_instance_valid(c):
				continue
			var data := load("res://data/characters/%s.tres" % GameState.staff_base(String(who))) as CastCharacterData
			_name_plate(c, String(who), data.height_m if data != null else 1.2)


## Hired sellers stand behind their store's counter (D90).
var _seller_nodes: Dictionary = {}  # who -> MarketCharacter


func _show_sellers(market: MarketBase) -> void:
	for who: Variant in _seller_nodes.keys():
		var c := _seller_nodes[who] as MarketCharacter
		var job := String(game.staff.get(who, {}).get("job", ""))
		var slot_now: BuildingSlot = market.layout.building(StringName(job.trim_prefix("store:"))) if job.begins_with("store:") else null
		var moved: bool = is_instance_valid(c) and slot_now != null and (c.get_meta(&"slot_at", slot_now.position) as Vector3).distance_to(slot_now.position) > 0.05 \
			or (is_instance_valid(c) and slot_now != null and not is_equal_approx(float(c.get_meta(&"slot_yaw", slot_now.yaw_degrees)), slot_now.yaw_degrees)) \
			or (is_instance_valid(c) and slot_now != null and int(c.get_meta(&"slot_level", slot_now.level)) != slot_now.level)  # (D909: upgraded, bigger)
		# (D724: their place moved in build mode: they stand at its counter again at once)
		if not is_instance_valid(c) or not job.begins_with("store:") or String(c.get_meta(&"store", "")) != job or moved:
			if is_instance_valid(c):
				c.queue_free()
			_seller_nodes.erase(who)
	var at_store: Dictionary = {}
	for who: Variant in game.staff:
		var job := String(game.staff[who].job)
		if not job.begins_with("store:") or _seller_nodes.has(who):
			continue
		var slot: BuildingSlot = market.layout.building(StringName(job.trim_prefix("store:")))
		var data := load("res://data/characters/%s.tres" % GameState.staff_base(String(who))) as CastCharacterData
		if slot == null or data == null or data.model == null:
			continue
		var n: int = int(at_store.get(job, 0))
		at_store[job] = n + 1
		var c := MarketCharacter.new()
		c.name = "Seller_%s" % String(who)
		c.model_scene = data.model
		c.colour_texture = data.colour_texture  # (D834)
		c.lighting = market.lighting
		c.pause_seconds = 9999.0
		var sd: StaffData = game.staff_type(String(who))  # (D527: each on their shift: by day, or the spirits by night)
		c.shown = MarketCharacter.Shown.DAY if sd != null and sd.shift == "day" else (MarketCharacter.Shown.NIGHT if sd != null and sd.shift == "night" else MarketCharacter.Shown.ALWAYS)
		# (D738, the owner: "the seller is too big: it covers the seats": at a shop's counter a night spirit is at most 1.3x)
		var tall_k: float = minf(FarmLife.size_of(sd), 1.3)
		if sd != null and sd.shift == "night":  # (D531: the night's tsukumo float at their counter)
			c.float_height = FarmLife.NIGHT_FLOAT
			c.model_scale = tall_k  # (D538: the model itself: the node's scale is the world's; D554 their own size)
			c.spirit_motion = true
		c.shadow_size = 0.42 * data.height_m * tall_k
		var side: Vector3 = slot.front().cross(Vector3.UP).normalized()
		var counter: Vector3 = slot.buy_spot(slot.level, 0.0)  # (beside the counter, toward the street: seen from above)
		c.position = counter - slot.front() * 0.4 + side * (0.95 + 0.65 * n)  # (D954: beside the counter, closer)
		# D909 (the owner: "the tofu stall's helper is inside the building: staff stand in front"): a building deeper
		# than its buy spot (a shop at level 2 or 3) had them inside: in front of the model's own front edge
		var bn := market.building_nodes.get(slot.id) as Node3D
		if bn != null and is_instance_valid(bn):
			# D954 (the owner: "the staff stand too far from the shops: closer, but not inside"): the building's own
			# front (its model's meshes, not the banner, sale bar, seats or dressing hung on it), and just in front of it
			var box: AABB = _body_box(bn)
			if box.size != Vector3.ZERO:
				var front_edge: float = box.end.z * bn.scale.z
				# D984 (the owner: "the sellers stand too far from the front of the shop: right in front, please"): at the
				# front edge itself, just off its middle (the counter's buyers keep the middle), more sellers on alternate sides
				var at_front: Vector3 = bn.global_position + slot.front() * (front_edge + 0.22)
				var off: float = (0.5 + 0.6 * float(n / 2)) * (1.0 if n % 2 == 0 else -1.0)
				c.position = Vector3(at_front.x, c.position.y, at_front.z) + side * off
		c.set_meta(&"store", job)
		c.set_meta(&"slot_at", slot.position)
		c.set_meta(&"slot_yaw", slot.yaw_degrees)
		c.set_meta(&"slot_level", slot.level)
		market.add_child(c)
		c.face_point = c.position + slot.front() * 3.0
		KeeperLife.attach(c, [&"call_out", &"idle_counter", &"look", &"wave"] as Array[StringName], Vector2(7.0, 14.0))  # (D413)
		_name_plate(c, String(who), data.height_m * tall_k)  # (D423; D714: the plate follows the float itself)
		_seller_nodes[who] = c


## D954: a building's own box (in its local space): its model's meshes only, not what the game hangs on it (the name
## banner, the sale bar, the stock display, the dressing, the seats: nodes with a script or those names).
const _HUNG_ON: Array[String] = ["NameBanner", "SaleBar", "StallDressing", "StockDisplay", "Seat", "Contact", "Badge", "Emblem"]


static func _body_box(node: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	var inv: Transform3D = node.global_transform.affine_inverse()
	for m: Node in node.find_children("*", "MeshInstance3D", true, false):
		var hung: bool = false
		var up: Node = m
		while up != null and up != node:
			if up != m and up.get_script() != null:
				hung = true
			for nm: String in _HUNG_ON:
				if String(up.name).begins_with(nm):
					hung = true
			up = up.get_parent()
		if hung:
			continue
		var mesh := m as MeshInstance3D
		var b: AABB = inv * mesh.global_transform * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box if not first else PlaceBase._local_box(node)


## D724 (the owner: "hired staff should appear right away; moving a building in build mode, its staff move at once"):
## the farm's helpers and the market's sellers and order takers shown as the staff are now, without waiting for the
## next staff round.
func staff_refresh_now() -> void:
	if places == null:
		return
	var farm := places.places.get(&"farm") as FarmBase
	if farm != null and farm.life != null:
		farm.life.refresh_staff()
	var market := places.places.get(&"market") as MarketBase
	if market != null and market.layout != null:
		_show_sellers(market)
		_show_takers(market)


## D413: the sellers at a store show its work: a sale served, stock put out.
func _sellers_act(store: String, action: StringName) -> void:
	for who: Variant in _seller_nodes:
		var c: Node = _seller_nodes[who]
		if is_instance_valid(c) and String(c.get_meta(&"store", "")) == "store:" + store:
			var life: KeeperLife = KeeperLife.of(c)
			if life != null:
				life.perform(action)


# --- decoration sets (D91) --------------------------------------------------------------------------------------------

func open_sets() -> void:
	var w := CatalogWindow.new()
	w.title = tr("Decoration sets")
	w.tabs = [["category_decor", tr("Sets"), _sets_tab]]
	open_window(w)


func _sets_tab(w: CatalogWindow) -> void:
	var counts: Dictionary = Attraction.piece_counts(game)
	for s: DecorSetData in Attraction.all_sets():
		var row := VBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		var done: bool = Attraction.set_done(s, counts)
		var head: Label = UiStyle.title(tr(s.display_name) + ("  ✓" if done else ""), 12, Color("8fd694") if done else Color("ffd27a"))
		row.add_child(head)
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 12)
		for id: Variant in s.pieces:
			var d: BuildPieceData = MarketGrid.piece_data(StringName(id))
			var have: int = int(counts.get(String(id), 0))
			var need: int = int(s.pieces[id])
			if d != null:
				line.add_child(Icons.amount(d.icon, "%d/%d" % [mini(have, need), need], 34.0, Color("8fd694") if have >= need else Color(UiPanel.TEXT, 0.8), true))
		line.add_child(Icons.amount("atmosphere", "+%d" % s.atmosphere_bonus, 24.0))
		for who: String in s.draws:
			var face := TextureRect.new()
			var pic := "res://assets/textures/portraits/%s.png" % who
			face.texture = load(pic) as Texture2D if ResourceLoader.exists(pic) else null
			face.custom_minimum_size = Vector2(30, 30)
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.modulate = Color.WHITE if game.met.has(who) else Color(0.1, 0.1, 0.15, 0.9)  # (a silhouette until met)
			line.add_child(face)
		row.add_child(line)
		w.row(row)
	w.note(tr("A complete set adds atmosphere and draws its customers three times as often. Place its pieces anywhere in the market."))


# --- the waters (D92) -------------------------------------------------------------------------------------------------

static func fishing_key(index: int) -> String:
	return "fishing:%d" % index


## Which water a fishing spot is on: the stream is the river; the lower shore the lake (west) and the cove (east).
static func water_of(piece: PlacePiece) -> String:
	return farm_water_at(piece.position.x, piece.position.z)


## The farm's water at a point (D619): the stream is the river; below it the lake (west) and the sea cove (east).
static func farm_water_at(x: float, z: float) -> String:
	if z < 40.0:  # (D812: the stream down to where it meets the lake)
		return "river"
	# (D892: the farm's lake (data/terrain/farm_world: centred (0, 64), 44 × 16 m), else the sea beyond)
	var lx: float = x / 46.0
	var lz: float = (z - 64.0) / 18.0
	return "lake" if lx * lx + lz * lz <= 1.0 else "sea"


func _catch_icon(water: String) -> String:
	for item: ItemData in _sorted_items(ItemData.Kind.FISH):
		if String(item.water) == water:
			return String(item.id)
	return "fish"


func _fishing(p: PlaceBase, index: int) -> void:
	var water: String = water_of(p.layout.pieces[index])
	if not game.waters_open.has(water):
		open_farm_buildings(2)  # (the Waters tab: polish-02 #26)
		return
	var key := fishing_key(index)
	var trap: int = MarketRules.trap_left(game, key)
	if trap == 0:  # (a full trap: emptied)
		var t: BackendResult = await ask(&"empty_trap", {"spot": key})
		if t.accepted:
			var caught: ItemData = game.items.get(StringName(t.data.item)) as ItemData
			_sound(&"pop")
			var where: Vector3 = p.piece_nodes[index].position + Vector3(0, 1.4, 0)
			p.float_pop(where, String(caught.id), "+%d" % int(t.data.count))
			_fly_from(p, where, String(caught.id), "storehouse", int(t.data.count))
		return
	if trap > 0:
		hud.toast(tr("The trap is filling: %s left.") % OrderRings.time_text(trap))
	if int(game.farm_items.get("fish_trap", 0)) > 0 and trap < 0 and held != "fish_trap":
		hold("fish_trap")  # (a trap in hand: click or move over the spots to set them)
		hud.toast(tr("A fish trap in hand: click a fishing spot to set it."))
	var left: int = MarketRules.fish_left(game, key, water)
	if left > 0:
		hud.toast(tr("The fish are shy: try again in %s.") % OrderRings.time_text(left))
		return
	var spot_at: Vector3 = p.piece_nodes[index].position  # (D665: the line cast from its edge into its middle)
	await _play_cast(p, key, water, spot_at + Vector3(0, 0, 2.2), spot_at, false)


## D665 (the owner: "fishing like Hibi Town: fish shadows, a collection; for the player it is the fun part, with a
## celebration for a rare catch or better"): the rules choose what will bite (cast_line, its shadow's size); the line
## plays out in the world (FishingCast: the shadow, its nibbles and tugs, the bite); a strike in time lands it and its
## card shows (FishCatchCard: rays and sparkles for rare and better, "New!" the first time); too early or too late it
## gets away.
var _casting: bool = false


func _play_cast(p: PlaceBase, spot: String, water: String, stand: Vector3, into: Vector3, rod: bool) -> void:
	if _casting:
		return
	_casting = true
	# D699 (the owner: "clicking the water should show a modal to start fishing, not start at once"): ask first
	var ask_card := FishStartCard.new()
	ask_card.water_name = tr(String(WATER_NAMES.get(water, "Fishing")))
	var pool: Array[ItemData] = CatchRoll.pool(game, water)
	ask_card.of = pool.size()
	for it: ItemData in pool:
		if int(game.lifetime.get("catch_" + String(it.id), 0)) > 0:
			ask_card.found += 1
	ask_card.rod_uses = MarketRules.tool_uses(game, "tool_rod")
	add_child(ask_card)
	var start: bool = await ask_card.decided
	if not start:
		_casting = false
		return
	# D699 ("only quit when Quit is clicked; otherwise keep fishing, even after a catch"): cast after cast, the view kept
	var cast: FishingCast = null
	while true:
		# D858 (the owner: "it doesn't cast again by itself: the player clicks the water or the button to cast again")
		if cast != null:
			if not is_instance_valid(cast) or not await cast.ask_cast():
				break
		var c: BackendResult = await ask(&"cast_line", {"spot": spot, "water": water, "rod": rod})
		if not c.accepted:
			break
		_sound(&"pop")
		var shadow: String = String(c.data.shadow)
		if cast == null:
			cast = FishingCast.new()
			hud.visible = false  # (D694: first person: the view to the water, the HUD away until the player quits)
			cast.stand = Vector3(stand.x, p.terrain.height(stand.x, stand.z) if p.terrain != null else stand.y, stand.z)
			cast.into = into
			cast.shadow_size = shadow
			p.add_child(cast)
		else:
			cast.next_round(shadow)
		var result: String = await cast.finished
		if result == "quit" or cast.quit_asked:
			break
		if result == "cancel":  # (reeled in: the line waits for the next cast)
			cast.say(tr("Reeled in."))
			continue
		if result in ["early", "late"]:
			await Backend.submit(BackendRequest.new(&"fish", {"spot": spot, "water": water, "timing": "miss", "rod": rod}))  # (it got away)
			cast.say(tr("Too early: it swam off.") if result == "early" else tr("Too late: it got away."))
			if not is_instance_valid(cast) or cast.quit_asked:
				break
			continue
		var r: BackendResult = await ask(&"fish", {"spot": spot, "water": water, "timing": result, "rod": rod})
		if not r.accepted:
			break
		var item: ItemData = game.items.get(StringName(String(r.data.item))) as ItemData
		if item == null:
			break
		var pic: Texture2D = Icons.best(String(item.id)) if Icons.get_icon(String(item.id)) != null else Icons.best("fish_trap")
		cast.show_catch(pic)  # (D694: it comes up on the line before its card)
		await get_tree().create_timer(1.3).timeout
		var rare: bool = CatchRoll.is_rare(item)
		_sound(&"fanfare" if rare else &"harvest")
		var card := FishCatchCard.new()
		card.item = item
		card.count = int(r.data.count)
		card.first = bool(r.data.get("new", false))
		card.picture = pic
		await _show_overlay(card, card.closed)
		hud.fly(String(item.id), get_viewport().get_visible_rect().size * 0.5, "storehouse", mini(4, int(r.data.count)))
		if not is_instance_valid(cast) or cast.quit_asked:
			break
		if rod and MarketRules.tool_uses(game, "tool_rod") <= 0:
			_need_tool("tool_rod")  # (D804, the owner: "everything that needs a tool: show the buying card")
			break
	if cast != null and is_instance_valid(cast):
		cast.tree_exited.connect(func() -> void: hud.visible = true)
		cast.leave()
	_casting = false


## D651: the farm's water parts the player owns.
func _owned_farm_parts() -> Array[String]:
	var out: Array[String] = []
	for part: Variant in game.water_plots:
		if String(part).begins_with("farm_"):
			out.append(String(part))
	return out


## D651: where to fish a part from: the dry ground nearest its middle (found once).
var _shores: Dictionary = {}


## D656: a place's water parts (the farm's or the market's).
static func parts_of(p: PlaceBase) -> Dictionary:
	return MarketRules.water_plots(p.terrain) if p is MarketBase else MarketRules.farm_water_plots(p.terrain)


func _part_shore(farm: PlaceBase, part: String) -> Vector3:
	if _shores.has(part):
		return _shores[part]
	var info: Dictionary = parts_of(farm).get(part, {})
	var best := Vector3.INF
	if info.is_empty() or farm.terrain == null:
		return best
	var c: Vector2 = info.centre
	var best_d: float = INF
	var r: Rect2 = (info.rect as Rect2).grow(10.0)
	var x: float = r.position.x
	while x < r.end.x:
		var z: float = r.position.y
		while z < r.end.y:
			var h: float = farm.terrain.height(x, z)
			if h > LookDev.WATER_LEVEL + 0.08 and h < LookDev.WATER_LEVEL + 1.2:
				var d: float = Vector2(x, z).distance_to(c)
				if d < best_d:
					best_d = d
					best = Vector3(x, h, z)
			z += 1.0
		x += 1.0
	_shores[part] = best
	return best


## D651: a fishing rod in someone's hands, its line out to a float on the water at `into` (a few metres out).
## `who`: a helper's id, or "player" (Hana when walking, else the shore itself).
## D1032: a farm helper fishing as Tetsu does: seated on the shore, facing the water, his FisherRig round him.
func _fisher_sit(farm: PlaceBase, who: String, shore: Vector3, into: Vector3) -> Node:
	var fb := farm as FarmBase
	if fb == null or not fb.is_inside_tree() or fb.life == null:
		return null  # (D689: fishing on while the player is elsewhere: nothing to show)
	var c := fb.life.helpers.get(who) as MarketCharacter
	if c == null or not is_instance_valid(c):
		return null
	var dir := Vector3(into.x - shore.x, 0.0, into.z - shore.z)
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	c.face_point = shore + dir * 5.0
	c.play_action(&"sit_ground")
	var rig := FisherRig.new()
	rig.name = "Rig_" + who
	rig.character = c
	rig.water_dir = dir
	rig.water_level = LookDev.WATER_LEVEL
	fb.add_child(rig)
	rig.build(Vector3(shore.x, fb.walk_height(shore.x, shore.z), shore.z), fb.walk_height)
	return rig


func _fisher_rise(farm: PlaceBase, who: String, rig: Node) -> void:
	if rig != null and is_instance_valid(rig):
		rig.queue_free()
	var fb := farm as FarmBase
	var c := fb.life.helpers.get(who) as MarketCharacter if fb != null and fb.life != null else null
	if c != null and is_instance_valid(c):
		c.stop_action()


func _cast_rod(farm: PlaceBase, who: String, into: Vector3, shore: Vector3 = Vector3.INF) -> Node3D:
	if farm == null or not farm.is_inside_tree():
		return null  # (D689: the helper fishes on while the player is elsewhere: nothing to show)
	var fb := farm as FarmBase
	var c: Node3D = fb.life.helpers.get(who) as Node3D if fb != null and fb.life != null and who != "player" else null
	if who == "player" and walk != null and walk.active and walk.hero != null:
		c = walk.hero
	var stand: Vector3 = c.global_position if c != null else shore
	if stand == Vector3.INF:
		return null
	var root := Node3D.new()
	root.name = "FishingRod"
	farm.add_child(root)
	var hand: Vector3 = stand + Vector3(0, 0.75, 0)
	var dir: Vector3 = Vector3(into.x - hand.x, 0, into.z - hand.z)
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
	var tip: Vector3 = hand + dir * 1.6 + Vector3(0, 1.1, 0)
	var bob: Vector3 = Vector3(hand.x, LookDev.WATER_LEVEL + 0.02, hand.z) + dir * 3.2
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.45, 0.30, 0.16)
	_stick(root, hand, tip, 0.025, wood)
	var line := StandardMaterial3D.new()
	line.albedo_color = Color(0.92, 0.92, 0.88)
	line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stick(root, tip, bob, 0.006, line)
	var f := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	f.mesh = ball
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.85, 0.2, 0.15)
	f.material_override = red
	root.add_child(f)
	f.global_position = bob
	var t := f.create_tween().set_loops(4)  # (the float bobs: a bite)
	t.tween_property(f, "position:y", bob.y - 0.06, 0.4)
	t.tween_property(f, "position:y", bob.y, 0.4)
	return root


func _stick(root: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.6
	cyl.bottom_radius = radius
	cyl.height = a.distance_to(b)
	m.mesh = cyl
	m.material_override = mat
	root.add_child(m)
	m.global_position = (a + b) * 0.5
	var up: Vector3 = (b - a).normalized()
	var side: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	m.global_basis = Basis(side, up, side.cross(up)).orthonormalized()


## D651 (the owner: "the player can fish too, with a rod"): a click on a part of the farm's water the player owns:
## with a rod, the timing catch, the line out from the shore; without one, where to buy one.
func _fish_part(farm: PlaceBase, part: String) -> void:
	var info: Dictionary = parts_of(farm).get(part, {})
	if info.is_empty():
		return
	var water: String = String(info.water)
	var key: String = "fishing:" + part
	if MarketRules.tool_uses(game, "tool_rod") <= 0:
		_need_tool("tool_rod")  # (D804)
		return
	var c2: Vector2 = info.centre  # (D689: a water part fishes on and on: no waiting)
	var shore: Vector3 = _part_shore(farm, part)
	var stand: Vector3 = walk.hero.global_position if walk != null and walk.active and walk.hero != null else shore
	if stand == Vector3.INF:
		return
	# (D665: the float lands a few metres out from the shore, toward the part's middle)
	var out: Vector3 = Vector3(c2.x - stand.x, 0, c2.y - stand.z)
	var dir: Vector3 = out.normalized() if out.length() > 0.1 else Vector3.FORWARD
	var into: Vector3 = stand + dir * minf(out.length(), 4.0)
	# D990 (the owner: "fishing on the farm: the rod and the float sit oddly, the stream is narrow: the view a little
	# back, natural"): the float in the middle of the water on that line (at most 3 m past the bank: a narrow stream's
	# middle, never its far bank), and the player a metre back from the edge, on dry land
	var terrain: WorldTerrain = farm.terrain
	if terrain != null:
		var wet_from: float = -1.0
		var wet_to: float = -1.0
		var t: float = 0.0
		while t <= 9.0:
			var q: Vector3 = stand + dir * t
			var wet: bool = terrain.height(q.x, q.z) < LookDev.WATER_LEVEL - 0.08
			if wet and wet_from < 0.0:
				wet_from = t
			if wet:
				wet_to = t
			elif wet_from >= 0.0:
				break
			t += 0.1
		if wet_from >= 0.0:
			into = stand + dir * minf((wet_from + wet_to) * 0.5, wet_from + 3.0)
		if walk == null or not walk.active:
			var back: Vector3 = stand - dir * 1.0
			if terrain.height(back.x, back.z) >= LookDev.WATER_LEVEL:
				stand = back
	await _play_cast(farm, key, water, stand, into, true)


const WATER_NAMES: Dictionary = {"river": "The river", "lake": "The lake", "sea": "The sea cove", "island": "The island's sea"}
const _WORDS_WATERS: Array = ["The river", "The lake", "The sea cove", "Waters", "Fishing", "The island's sea"]  # i18n


## D641 (the owner: "continue for the farm"): the farm's water in parts, bought like its land: each part a card (its
## water and number, its price or the level it opens at, yours or not); the part clicked in the world first.
var _farm_water_pick: String = ""


func _store_waters(w: CatalogWindow) -> void:
	# D645 (the owner, the parts as cards: "show the parts like the land office, which part"): the farm's water on a
	# map, each part painted and outlined (yours blue, for sale gold, later grey); pick one, buy it beside the map
	var terrain: WorldTerrain = _farm_terrain()
	var parts: Dictionary = MarketRules.farm_water_plots(terrain)
	var ids: Array = parts.keys()
	var by_x: Array = ids.duplicate()
	by_x.sort_custom(func(a: Variant, b: Variant) -> bool: return (parts[a].rect as Rect2).position.x < (parts[b].rect as Rect2).position.x)
	var numbers: Dictionary = {}
	var count: Dictionary = {}
	for id: Variant in by_x:  # (each water's parts numbered west to east)
		var wn: String = String(parts[id].water)
		count[wn] = int(count.get(wn, 0)) + 1
		numbers[id] = count[wn]
	if not parts.has(_farm_water_pick) or game.water_plots.has(_farm_water_pick):
		_farm_water_pick = ""
		by_x.sort_custom(func(a: Variant, b: Variant) -> bool:
			return MarketRules.WATER_ORDER.find(String(parts[a].water)) < MarketRules.WATER_ORDER.find(String(parts[b].water)))
		for id: Variant in by_x:
			if not game.water_plots.has(String(id)):
				_farm_water_pick = String(id)
				break
	var area: Rect2 = _farm_water_area(parts)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	var map := WaterMap.new()
	map.game = game
	map.terrain = terrain
	map.parts = parts
	map.part_at = func(x: float, z: float) -> String: return MarketRules.farm_water_plot_at(terrain, x, z)
	map.map_area = area
	map.photo = _farm_photo
	map.photo_rect = area
	map.selected = _farm_water_pick
	var size: Vector2 = WaterMap.size_for_area(area, 330.0 + LandMap.FRAME * 2.0 + LandMap.LEGEND_H)  # (D844: as the Land map)
	if size.x > 560.0:  # (a wide farm: as wide as fits, less tall)
		var inner_w: float = 560.0 - LandMap.FRAME * 2.0
		size = Vector2(560.0, inner_w * area.size.y / area.size.x + LandMap.FRAME * 2.0 + LandMap.LEGEND_H)
	map.custom_minimum_size = size
	map.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	map.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_map_view(map, "farm_water", (parts[_farm_water_pick].rect as Rect2) if parts.has(_farm_water_pick) else Rect2())
	map.picked.connect(func(chosen: String) -> void:
		_farm_water_pick = chosen
		w._refresh = 0.0)
	row.add_child(map)
	var side := VBoxContainer.new()
	side.add_theme_constant_override(&"separation", 8)
	side.custom_minimum_size = Vector2(200, 0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	w.row(row)
	_rod_row(w)
	var owned_n: int = ids.filter(func(id: Variant) -> bool: return game.water_plots.has(String(id))).size()
	side.add_child(_wrapped(tr("%d of %d parts of the water are yours.") % [owned_n, ids.size()], 9, Color(UiPanel.TEXT, 0.7)))
	if _farm_water_pick.is_empty():
		side.add_child(_wrapped(tr("All the waters are yours."), 12, UiPanel.TEXT))
		return
	var part: String = _farm_water_pick
	var water: String = String(parts[part].water)
	var spec: Array = MarketRules.WATERS[water]
	side.add_child(_wrapped(tr("%s · part %d") % [tr(String(WATER_NAMES.get(water, GamePlay.plain_words(water)))), int(numbers[part])], 14, Color("ffd27a")))
	var open_now: bool = game.level >= int(spec[0])
	side.add_child(Icons.amount("coin", Money.t("%d銭") % int(spec[1]), 24.0, Color("ffd27a")))
	if not open_now:
		side.add_child(Icons.amount("star", tr("Level %d") % int(spec[0]), 24.0, UiStyle.MUTED))
	side.add_child(_wrapped(tr("Once yours, things may go on this part of the water; its first part also opens its fishing."), 9,
		Color(UiPanel.TEXT, 0.7)))
	var buy_b: Button = UiStyle.button(tr("Buy this part"), 11)
	buy_b.disabled = not (open_now and game.coins >= int(spec[1]))
	buy_b.pressed.connect(func() -> void: _buy_farm_water_part(part))
	side.add_child(buy_b)


## D655 (the owner: "buying the rod in Tama's store too"): under the waters' map, the fishing rod: uses left and Buy
## (the same rod as the Tools tab and Iwao's).
func _rod_row(w: CatalogWindow) -> void:
	var rod: FarmItemData = game.farm_item_types.get(&"tool_rod") as FarmItemData
	if rod == null:
		return
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 10)
	var pic := TextureRect.new()
	pic.texture = Icons.best(rod.icon)
	pic.custom_minimum_size = Vector2(30, 30)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if Icons.is_line(rod.icon):
		pic.material = Icons.glow_material(&"default")
	line.add_child(pic)
	var left: int = MarketRules.tool_uses(game, "tool_rod")
	var words: String = tr(rod.display_name) + "  ·  " + (tr("%d uses left") % left if left > 0 else tr("Fish from the shore of the farm's waters you own: click the water."))
	var l: Label = _wrapped(words, 10, UiPanel.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(l)
	var buy_b: Button = UiStyle.button(Money.t(tr("Buy · %d銭")) % rod.price, 10)
	buy_b.disabled = game.coins < rod.price or rod.unlock_level > game.level
	buy_b.pressed.connect(func() -> void:
		BuyPopup.ask(hud, {"icon": rod.icon, "title": tr(rod.display_name), "owned": int(game.farm_items.get("tool_rod", 0)),
			"price": rod.price, "coins": game.coins, "most": 99, "unit": Money.t(tr("%d銭 each · %d uses")) % [rod.price, rod.uses],
			"note": tr(rod.description)}, func(n: int) -> void: _buy_item(rod, n)))
	line.add_child(buy_b)
	w.row(line)


func _farm_terrain() -> WorldTerrain:
	var farm := places.places.get(&"farm") as PlaceBase
	return farm.terrain if farm != null and farm.terrain != null else load(FarmBase.TERRAIN) as WorldTerrain


## D645: the farm's ground the waters' map shows: every part, with a little land around.
## D844 (the owner: "make this bigger, the same size as the other land map"): the whole farm, as the Land section's
## map shows it (only the river's strip made a tall, thin map).
func _farm_water_area(_parts: Dictionary) -> Rect2:
	return _farm_map_area()


var _farm_photo: Texture2D = null


func _buy_farm_water_part(part: String) -> void:
	var r: BackendResult = await ask(&"buy_water_plot", {"plot": part})
	if not r.accepted:
		return
	_sound(&"fanfare")
	hud.toast(tr("This part of %s is yours: things may go on it now.") % tr(String(WATER_NAMES.get(String(r.data.water), ""))).to_lower())
	_farm_water_pick = ""
	_water_signs_tick(true)
	_refresh_window()


func _open_water(water: String) -> void:
	var r: BackendResult = await ask(&"open_water", {"water": water})
	if r.accepted:
		_sound(&"fanfare")
		close_window()
		hud.toast(tr("%s is yours: things may go on it now.") % tr(String(WATER_NAMES[water])))
		_water_signs_tick(true)


## D619: the waters to buy (a water's sale board, the guide).
func open_waters() -> void:
	_map_views.erase("farm_water")
	var w := CatalogWindow.new()
	w.title = tr("Waters")
	# D645: the farm itself, live from above, under the waters' map (as the land office shows the market)
	_farm_photo = null
	var farm := places.places.get(&"farm") as PlaceBase
	if farm != null and farm.is_inside_tree():
		var area: Rect2 = _farm_water_area(MarketRules.farm_water_plots(_farm_terrain()))
		var live := SubViewport.new()
		live.name = "LiveMap"
		live.size = Vector2i(int(round(720.0 * area.size.x / area.size.y)), 720)
		live.world_3d = farm.get_world_3d()
		live.msaa_3d = Viewport.MSAA_2X
		live.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = area.size.y
		cam.near = 1.0
		cam.far = 300.0
		cam.cull_mask &= ~MarketWorld.VIEW_ONLY_LAYER  # (D857)
		live.add_child(cam)
		w.add_child(live)
		cam.global_position = Vector3(area.get_center().x, 80.0, area.get_center().y)
		cam.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		cam.current = true
		_farm_photo = live.get_texture()
	w.tabs = [["ayu", tr("Waters"), _store_waters]]
	open_window(w)


## D619: each place's sale boards in the waters not bought yet (made once, then kept up to date).
var _water_signs_t: float = 0.0


func _water_signs_tick(now: bool = false) -> void:
	_water_signs_t -= 1.0
	if not now and _water_signs_t > 0.0:
		return
	_water_signs_t = 5.0
	var mk := places.places.get(&"market") as PlaceBase
	if mk != null and mk.terrain != null and not game.water_parts_given:
		# (D640, D641: a save that bought a whole water before the parts has every part of it, at the market and on the
		# farm; once)
		game.water_parts_given = true
		var all_parts: Dictionary = MarketRules.water_plots(mk.terrain).duplicate()
		all_parts.merge(MarketRules.farm_water_plots(load(FarmBase.TERRAIN) as WorldTerrain))
		for part: Variant in all_parts:
			if game.waters_open.has(String(all_parts[part].water)) and not game.water_plots.has(String(part)):
				game.water_plots.append(String(part))
	for id: StringName in [&"market", &"farm"]:
		var p := places.places.get(id) as PlaceBase
		if p == null or p.terrain == null:
			continue
		var ws := p.get_node_or_null("WaterSigns") as WaterSigns
		if ws == null:
			ws = WaterSigns.new()
			ws.name = "WaterSigns"
			ws.place = p
			ws.game = game
			if p is MarketBase:
				var t: WorldTerrain = p.terrain
				ws.water_at = func(x: float, z: float) -> String: return t.water_body(x, z)
				ws.middle = (MarketGrid.PLOTS["west_town"][0] as Rect2).get_center()
				ws.parts = MarketRules.water_plots(t)  # (D640: a board for each part)
			else:
				ws.water_at = func(x: float, z: float) -> String: return farm_water_at(x, z)
				ws.middle = Vector2(-15.0, 0.0)
				ws.parts = MarketRules.farm_water_plots(p.terrain)  # (D641: a board for each part)
			p.add_child(ws)
		ws.refresh()


# --- extras (game-flow.md v3 section 13; D93) -------------------------------------------------------------------------

## A new day: its special (a good that sells for double) and, every 7th day, the market fair.
func _start_day() -> void:
	var day: int = int(game.today.get("day", 0))
	game.today["special"] = Extras.special_for(game, day)  # (told when the market opens: open_market)


func _extras_tick() -> void:
	var entries: Array = []
	var special := String(game.today.get("special", ""))
	if not special.is_empty():
		entries.append([special, tr("Special ×2")])
	var day: int = int(game.today.get("day", 0))
	if Extras.is_fair(day):
		var sold: int = DayRecord.total(game.today.get("sold", {}))
		entries.append(["lantern", tr("Fair") + " %d/%d" % [mini(sold, Extras.FAIR_PRIZE_SALES), Extras.FAIR_PRIZE_SALES]])
		if sold >= Extras.FAIR_PRIZE_SALES and not game.fair_prizes.has(day):
			_claim_fair_prize()
	if Extras.blessed(game):
		entries.append(["kitsunebi", tr("Blessed")])
	if TempleRules.firefly_evening(game):  # (D918)
		entries.append(["hotaru", tr("Firefly evening")])
	var market := places.places.get(&"market") as MarketBase
	if market != null and market.lighting != null and Extras.rush(market.lighting.hour()):
		entries.append(["person", tr("Rush hour")])
	hud.set_today(entries)
	# (D953: each achievement's progress only after something happened, or every 20 s: the milestones read the game's
	# content from disk, ~10 ms each look)
	var now_a: float = Time.get_ticks_msec() / 1000.0
	if not _ach_dirty and now_a - _ach_at < 20.0:
		return
	_ach_dirty = false
	_ach_at = now_a
	for a: Array in Extras.ACHIEVEMENTS:
		if not game.achievements.has(String(a[0])):
			var p: Vector2i = Extras.progress(game, a)
			if p.x >= p.y:
				_earn(a)
				_ach_dirty = true  # (D953: the next one looked at on the next tick)
				break


func _claim_fair_prize() -> void:
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"fair_prize", {}))
	if r.accepted:
		_sound(&"fanfare")
		var d: BuildPieceData = MarketGrid.piece_data(StringName(r.data.gift))
		hud.toast(tr("The fair's prize: %s (stored in build mode).") % (tr(d.display_name) if d != null else ""))


func _earn(a: Array) -> void:
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"earn_achievement", {"id": String(a[0])}))
	if not r.accepted:
		return
	_sound(&"fanfare")
	var t := String(r.data.title)
	var earned: Array = a
	notify("achievement", tr("Achievement: %s") % tr(String(a[1])) + ("  ·  " + tr("New title: %s") % tr(t) if not t.is_empty() else ""),
		func() -> void: open_achievements(Extras.page_of(earned), tr(String(earned[1]))))  # (D809: its page, its card blinking to claim)
	if not t.is_empty():
		places._show_names()
	if Extras.MILESTONES.has(String(a[3])):  # (D819: a milestone: a card of congratulations, its reward to claim on it)
		var rw: Dictionary = Extras.reward_of(a)
		var card := MilestoneCard.new()
		var pic: String = _achievement_picture(a)
		card.picture = Icons.get_icon(pic) if Icons.get_icon(pic) != null else Icons.best(pic)
		card.page = Extras.page_of(a)
		card.name_text = tr(String(a[1]))
		card.title_text = tr(t) if not t.is_empty() else ""
		card.reward_text = Money.t(tr("Reward: +%d銭 +%d心付")) % [int(rw.coins), int(rw.kokoro)]
		var aid: String = String(a[0])
		card.on_claim = func() -> void:
			var rc: BackendResult = await ask(&"claim_achievement", {"id": aid})
			if rc.accepted:
				_sound(&"fanfare")
				hud.fly("coin", get_viewport().get_visible_rect().size * 0.5, "coins", 8)
				hud.toast(Money.t(tr("Claimed: +%d銭 +%d心付")) % [int(rc.data.coins), int(rc.data.kokoro)])
			elif rc.error != &"cancelled":  # (D895: never silently: why it wasn't claimed)
				hud.toast(_reason(rc.error))
			_refresh_window()  # (D895, the owner: "claimed on the pop-up, why does it still show Claim?")
		_show_overlay(card, card.closed)


func open_achievements(at_page: String = "", blink: String = "") -> void:
	guide("achievements")
	var w := CatalogWindow.new()
	w.title = tr("Achievements") + "  %d/%d" % [game.achievements.size(), Extras.ACHIEVEMENTS.size()]
	w.tab_width = 140.0
	var icons: Dictionary = {"Farm": "sickle", "Market": "shop", "Customers": "person", "Waters": "fish", "Town": "home",
		"Story": "scroll", "Collections": "medal"}
	for page: String in Extras.PAGES:
		var pg: String = page
		w.tabs.append([String(icons.get(page, "star")), tr(page), func(win: CatalogWindow) -> void: _achievements_tab(win, pg),
			func() -> bool: return Extras.ACHIEVEMENTS.any(func(a: Array) -> bool:  # (D793: a reward waiting on this page)
				return Extras.page_of(a) == pg and game.achievements.has(String(a[0])) and not game.achievements_claimed.has(String(a[0])))])
	if not at_page.is_empty():  # (D809: opened at the earned one's page, its card blinking)
		w.tab = maxi(0, Extras.PAGES.find(at_page))
	elif blink.is_empty():  # (a page with a reward waiting first)
		for k: int in Extras.PAGES.size():
			if Extras.ACHIEVEMENTS.any(func(x: Array) -> bool:
					return Extras.page_of(x) == Extras.PAGES[k] and game.achievements.has(String(x[0])) and not game.achievements_claimed.has(String(x[0]))):
				w.tab = k
				break
	w.highlight = blink
	open_window(w)


## D261: one page of the achievements book: each with its picture, progress and the title it gives.
func _achievements_tab(w: CatalogWindow, page: String = "") -> void:
	# D850 (the owner: "achievements should have a claim all button"): every reward earned and not yet claimed, in
	# any section, claimed at once (each through claim_achievement, its own check)
	var ready_ids: Array[String] = []
	for a0: Array in Extras.ACHIEVEMENTS:
		if game.achievements.has(String(a0[0])) and not game.achievements_claimed.has(String(a0[0])):
			ready_ids.append(String(a0[0]))
	if not ready_ids.is_empty():
		var claim_all: Button = UiStyle.button(tr("Claim all") + " (%d)" % ready_ids.size(), 12)
		UiStyle.kind(claim_all, &"primary")
		claim_all.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		claim_all.pressed.connect(func() -> void:
			# (D883, the owner: "Claim all shows the reward pop-up": everything claimed, then one reward card)
			var before: Dictionary = StateDiff.snapshot(game)
			var any: bool = false
			for aid0: String in ready_ids:
				var r0: BackendResult = await ask(&"claim_achievement", {"id": aid0})
				any = any or r0.accepted
			if any:
				_sound(&"fanfare")
				hud.fly("coin", get_viewport().get_visible_rect().size * 0.5, "coins", 8)
				var got: Array = StateDiff.between(before, StateDiff.snapshot(game))
				if not got.is_empty():
					_reward_card(got)
			_refresh_window())
		w.header(claim_all)
	for a: Array in Extras.ACHIEVEMENTS:
		if not page.is_empty() and Extras.page_of(a) != page:
			continue
		var done: bool = game.achievements.has(String(a[0]))
		var p: Vector2i = Extras.progress(game, a)
		var sub: String = (tr("Title: %s") % tr(String(a[2])) if not String(a[2]).is_empty() else tr("Done")) if done else "%d/%d" % [p.x, p.y]
		# (D793, the owner: "achievements can also have a reward to claim": earned and not claimed, the card claims it)
		var claimable: bool = done and not game.achievements_claimed.has(String(a[0]))
		var rw: Dictionary = Extras.reward_of(a)
		if claimable:
			sub = Money.t(tr("Claim: +%d銭 +%d心付")) % [int(rw.coins), int(rw.kokoro)]
		var aid: String = String(a[0])
		var c: Button = w.card("medal" if done else "goals", tr(String(a[1])), sub, true, func() -> void:
			if not claimable:
				return
			var r: BackendResult = await ask(&"claim_achievement", {"id": aid})
			if r.accepted:
				_sound(&"fanfare")
				hud.fly("coin", get_viewport().get_visible_rect().size * 0.5, "coins", 6)
				hud.toast(Money.t(tr("Claimed: +%d銭 +%d心付")) % [int(r.data.coins), int(r.data.kokoro)])
				_refresh_window(), Color("ffd27a") if claimable else (Color("8fd694") if done else Color(UiPanel.TEXT, 0.7)))
		if claimable:  # (D846)
			c.tooltip_text += "\n" + tr("Click to claim")
		# (D802, the owner: "the bottom text has to be inside the card"): the crest's card a little taller, its words in it
		c.custom_minimum_size = CatalogWindow.CARD + Vector2(0, 22)
		# (D780, the owner: "drawn, Japanese style, all of them": the card's line icon gives way to the achievement's crest)
		var pics: Array = c.find_children("*", "TextureRect", true, false)
		if not pics.is_empty():
			var old: TextureRect = pics[0]
			var badge := AchievementBadge.new()
			badge.picture = Icons.get_icon(_achievement_picture(a)) if Icons.get_icon(_achievement_picture(a)) != null else Icons.best(_achievement_picture(a))
			badge.tier = Extras.tier(a)
			badge.progress = float(p.x) / maxf(1.0, p.y)
			badge.done = done
			badge.titled = not String(a[2]).is_empty()
			badge.page = Extras.page_of(a)
			badge.custom_minimum_size = Vector2(0, 80)  # (D793, D802: the words under it inside the card)
			badge.size_flags_horizontal = old.size_flags_horizontal
			badge.size_flags_vertical = old.size_flags_vertical
			old.get_parent().add_child(badge)
			old.get_parent().move_child(badge, old.get_index())
			old.visible = false
	var t: String = Extras.title(game)
	w.note(tr("Your title on the market gate: %s") % (tr(t) if not t.is_empty() else "—"))


## D780: what an achievement's crest shows (its subject's picture): by its id first, else by what it counts.
const ACHIEVEMENT_PICTURES: Dictionary = {"first_harvest": "daikon", "harvest_25": "daikon", "green_thumb": "tea_leaves",
	"harvest_500": "daikon", "planter": "seed_bag", "orchard": "persimmon", "animal_friend": "egg", "maker": "mochi",
	"maker_500": "yaki_onigiri", "new_plots": "sapling", "pond_keeper": "fac_fish_pond", "farm_grows": "land_deed",
	"first_stall": "town_vegetable_store", "seller_100": "coin", "seller_1000": "coin", "night_market": "kitsunebi",
	"first_order": "orders", "order_book": "orders", "order_200": "orders", "upgrader": "star", "rich": "coin",
	"tips_50": "kokorozuke", "level_10": "star", "level_20": "star", "friends": "maneki", "friends_25": "maneki",
	"all_met": "maneki", "rare_guest": "omamori", "epic_guest": "kitsune_mask", "mythic_guest": "animal_fox",
	"legendary_guest": "kitsunebi", "every_rare": "omamori", "wishes": "ema", "fisher": "ayu", "fisher_100": "ayu",
	"waters": "white_koi", "every_fish": "tai", "cargo": "catalog_crate_pile_a", "cargo_100": "catalog_crate_pile_a",
	"homes_3": "town_home_machiya_a", "homes_10": "town_home_machiya_b", "residents_10": "home", "staff": "furniture_maneki_neko",
	"sets": "catalog_lantern_string_a", "lantern_lit": "chochin_lantern", "land": "land_deed", "all_land": "land_deed",
	"lost_found": "lost_kanzashi", "doctor_help": "yomogi", "first_chapter": "book", "storyteller": "book",
	"all_stories": "furniture_kakejiku", "home_sweet": "furniture_chabudai", "home_all": "furniture_tansu",
	"rare_seed": "ancient_tea", "rare_seeds": "ancient_tea", "recipes_20": "onigiri", "recipes_all": "kitsune_udon",
	"decor_30": "catalog_stone_lantern_tall_a", "furniture_10": "furniture_andon", "prayers_10": "catalog_shrine_mini_a",
	"prayers_200": "catalog_inari_shrine",
	# (D819: the milestones)
	"all_market_land": "land_deed", "all_market_water": "white_koi", "all_farm_land": "fac_chicken_coop", "all_farm_water": "ayu",
	"all_mountain": "mountain_permit", "island_ship": "ship", "all_shops": "town_vegetable_store", "all_pens": "fac_cow_barn", "all_factories": "fac_craft_table"}


func _achievement_picture(a: Array) -> String:
	var id: String = String(ACHIEVEMENT_PICTURES.get(String(a[0]), "medal"))
	return "furniture_maneki_neko" if id == "maneki" else id


# --- notifications (D251) -----------------------------------------------------------------------------------------------

var notes: Notifications
var _warned_orders: Dictionary = {}  # order id -> true once "about to run out" was told


## Tell the player something (a notification, top right). `target` is called when it is tapped.
func notify(type: String, text: String, target: Variant = null, merge_text: String = "", icon: String = "", icon2: String = "") -> void:
	if notes == null:
		hud.toast(text)
		return
	var note: Dictionary = notes.post(type, text, target, icon, merge_text, -1, icon2)
	if not note.is_empty() and notes.os_alerts() and type in ["ship", "out_of_stock"] \
			and not DisplayServer.window_is_focused():
		DisplayServer.window_request_attention()  # (the Dock icon bounces: the closest a desktop game gets, D251)


## A tip of kokorozuke from a customer (D250): its picture over them and a notification.
func _kokorozuke_tip(p: PlaceBase, c: Node3D, _profile: CustomerProfile, n: int) -> void:
	if n <= 0:
		return
	if is_instance_valid(c):
		p.float_pop(c.position + Vector3(0, 2.1, 0), "kokorozuke", "+%d" % n, Color(1.0, 0.85, 0.4))
	# (D589, the owner: "remove the notification that a customer left a tip": the tip's pop over them is enough)


## A Rare (or rarer) customer has come to the market (D251). Polish-03 #28 (D353, the owner: "remove the 'rare customer
## arrived' notification"): no notification; the player finds them in the crowd (their sparkle, the Customer Book).
func rare_arrived(_profile: CustomerProfile, _c: Node3D) -> void:
	pass


## Someone has moved into a home (D251, D255): a notification and their welcome card.
func moved_in(_pick: CustomerProfile) -> void:
	pass  # (D632, the owner: "remove this notification" (who moved into town): no notice; the Residents list shows them)


## The camera goes to a node in the place shown (a notification tapped).
## D602 (the owner: "clicking the lost and found notification moves to the market if the player isn't there"): to the
## market first (out of walking), then the camera to where it lies.
func _go_to_lost(id: String) -> void:
	if walk != null and walk.active:
		walk.stop()
	if places.current != &"market":
		places.switch_to(&"market")
		await Later.after(self, 0.6)
	var market := places.places.get(&"market") as MarketBase
	if market != null:
		_show_lost(market)
	_look_at(_lost_nodes.get(id))


func _look_at(node: Variant) -> void:
	if node == null or not is_instance_valid(node):
		return
	var p: PlaceBase = place()
	if p != null and p.camera != null and node is Node3D:
		p.camera.target_position = (node as Node3D).global_position


## D671 (the owner: "after all the chapters, the orders of the day for 24 minutes: challenges with what the player's
## level can do; finished in time, a reward pack; the end game, make it good"): the chapter card shows the day's list,
## the time left in its title; each challenge green once done; all done, its pack to open. A new list each game day.
var _day_asking: bool = false
var _day_sig: String = ""
const DAY_ICONS: Dictionary = {"sell_family": "shop", "sell_any": "shop", "earn": "coin", "catch": "ayu", "catch_rare": "star",
	"gather": "pickaxe", "export": "orders", "import": "bundle", "orders": "orders", "sell_night": "daynight", "requests": "heart",
	"feed": "egg", "care": "care_water", "upgrade_town": "star", "hire_seller": "person", "plots": "seed_bag", "new_fish": "ayu",
	"new_animal": "net", "expand_pen": "fac_cow_barn", "buy_animals": "animal_a02_cow", "atmosphere": "atmosphere", "decorate": "category_decor", "furnish": "home", "hire_job": "person"}


func _story_still_going() -> void:
	if game == null:
		return
	# D871 (the owner: "I said chapter 13 starts from level 10: why does it still show?"): a save that went on before
	# the chapter's level gate (D870) goes back to the chapter before it, its own goals done (the next one waits); the
	# later chapter's progress is kept, its opening plays again when it really starts
	while game.chapter > 1 and game.level < MarketRules.chapter_level(game.chapter):
		game.story_seen.erase(game.chapter)
		game.chapter -= 1
		if game.chapter >= MarketRules.CHALLENGES_AFTER and not game.story_seen.has(-2):
			game.story_seen.append(-2)  # (the challenges open meanwhile)
	if game.story_seen.has(-1) and (_chapter_goals_left() > 0 or _chapter(game.chapter + 1) != null):
		game.story_seen.erase(-1)


func _chapter_goals_left() -> int:
	var n: int = 0
	for g: GoalData in goals:
		if g.chapter == game.chapter and not game.goals_done.has(String(g.id)):
			n += 1
	return n


func _show_day_orders() -> void:
	var d: Dictionary = game.day_orders
	if not DailyOrders.running(game) and not (bool(d.get("done", false)) and not bool(d.get("claimed", false))):  # (D928)
		if not _day_asking:
			_day_asking = true
			await Backend.submit(BackendRequest.new(&"daily_new", {}))
			_day_asking = false
		d = game.day_orders
	if int(d.get("fixed_day6", -1)) != int(d.get("day", -2)):  # (D1133: again, the smaller targets; D749, D752, D937: an old day's impossible challenge, once a day)
		d["fixed_day6"] = int(d.get("day", -2))
		Backend.submit(BackendRequest.new(&"daily_fix", {}))
	var rows: Array = []
	var tasks_now: Array = d.get("tasks", [])
	for ti: int in tasks_now.size():
		var task: Dictionary = tasks_now[ti]
		var have: int = DailyOrders.progress(game, task)
		var pic: String = String(task.item) if not String(task.item).is_empty() and Icons.get_icon(String(task.item)) != null \
			else String(DAY_ICONS.get(String(task.kind), "goals"))
		if String(task.kind) == "build_farm":
			pic = String(FARM_ICONS.get(String(task.item), "build"))
		elif String(task.kind) == "build_town":
			var tt: TownBuildingData = game.town_types.get(StringName(String(task.item))) as TownBuildingData
			pic = tt.icon if tt != null and not tt.icon.is_empty() else "shop"
		var guide_at: int = ti
		var row: Dictionary = {"icon": pic, "text": day_task_text(task), "have": have, "target": int(task.target),
			"done": have >= int(task.target), "guide": func() -> void: open_day_task_guide(guide_at)}  # (D688: like a chapter's)
		if task.has("reward"):  # (D696: its reward a picture at the right of its row, claimed there)
			row["reward_icon"] = _reward_icon(task.reward)
			row["reward_n"] = int(task.reward.n)
			row["reward_tip"] = _reward_words(task.reward)
			row["claimed"] = bool(task.get("claimed", false))
		if have >= int(task.target) and task.has("reward") and not bool(task.get("claimed", false)):
			var at: int = ti
			row["claim"] = func() -> void: _claim_day_task(at)  # (D683: its own reward, claimed from its row)
		rows.append(row)
	# (D910, the owner: "show the challenges not done first"): to do first, then those with a reward to claim, then the
	# claimed ones; each keeps its own guide
	var rank := func(r: Dictionary) -> int:
		if not bool(r.done):
			return 0
		return 1 if r.has("claim") else 2
	for ri: int in rows.size():
		rows[ri]["_i"] = ri  # (the list's own order within each group)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(rank.call(a))
		var rb: int = int(rank.call(b))
		return ra < rb if ra != rb else int(a._i) < int(b._i))
	var all: bool = DailyOrders.all_done(game)
	if all and not bool(d.get("done", false)) and DailyOrders.running(game):  # (D928)
		Backend.submit(BackendRequest.new(&"daily_check", {}))  # (finished within the day: the pack is earned)
	# D696 (the owner: "the pack reward on top too, with its claim button; clicking it opens its details"): the pack's
	# row first: how many of the day's tasks are done, its picture at the right (lit to claim once all are done)
	var done_n: int = 0
	for t: Variant in tasks_now:
		if DailyOrders.progress(game, t) >= int((t as Dictionary).target):
			done_n += 1
	var info: Callable = func() -> void: open_challenges_book(2)
	var pack_row: Dictionary = {"pack": true, "icon": "bundle", "have": done_n, "target": maxi(1, tasks_now.size()), "done": false,
		"guide": info, "info": info, "reward_icon": "bundle", "reward_n": 0,
		"reward_tip": tr("Reward pack: coins, kokorozuke, materials, decorations; sometimes a fine or a grand one")}
	if bool(d.get("done", false)) and not bool(d.get("claimed", false)):
		pack_row["text"] = tr("Every order done: open your reward pack!")
		pack_row["done"] = true
		pack_row["claim"] = _open_day_pack
	elif bool(d.get("claimed", false)):
		rows = [{"icon": "bundle", "text": tr("These orders are done. A new list comes when their time is up, or start one now."), "have": 1, "target": 1,
			"done": false, "note": true, "action": _ask_day_again, "action_text": tr("Start a new list now")}]  # (D890)
		pack_row = {}
	else:
		pack_row["text"] = tr("Finish them all for the day's reward pack")
	if not pack_row.is_empty():
		rows.push_front(pack_row)
	var chapter_waiting: Array = _waiting_chapter_packs()  # (D1036: after the story too, the chapters' packs over the challenges)
	if not chapter_waiting.is_empty():
		rows.push_front(_chapter_packs_row(chapter_waiting))
	var left: int = maxi(0, DailyOrders.seconds_left(game))
	var title: String = tr("Orders of the day") + "  ·  " + tr("%s left") % OrderRings.time_text(left)
	var sig: String = var_to_str(rows.map(func(r: Dictionary) -> String: return "%s|%d|%s|%s" % [r.text, int(r.have), str(r.has("claim")), str(r.get("claimed", false))]))
	if sig == _day_sig:  # (each second: the time only; the rows when they change, so a click is never lost)
		hud.set_goals_title(title)
		return
	_day_sig = sig
	hud.show_goals(rows, title)


## D890: a new list of challenges today, after a card with its price (coins, materials, a few kokorozuke).
func _ask_day_again() -> void:
	var price: Dictionary = DailyOrders.again_price(game)
	var need_list: Array = [["coin", game.coins, int(price.coins)], ["kokorozuke", game.kokorozuke, int(price.kokoro)]]  # (D893: pictures, have / need)
	for k: Variant in price.items:
		need_list.append([String(k), game.count(StringName(String(k))), int(price.items[k])])
	var text: String = tr("Another list of challenges for today, its own pack when all are done.")
	BuildConfirm.open(hud, tr("Start a new list now"), text, [], 0, 0, [["back", tr("Back")], ["go", tr("Start")]], func(choice: String) -> void:
		if choice != "go":
			return
		var r: BackendResult = await ask(&"daily_again", {})
		if r.accepted:
			_sound(&"fanfare")
			hud.toast(tr("A new list of challenges!"))
			_day_sig = ""
			_show_goals(), need_list)


## D683: what a challenge gives, after its words ("  ·  +6 Wood"); claimed: a tick.
func _reward_text(t: Dictionary) -> String:
	if not t.has("reward"):
		return ""
	if bool(t.get("claimed", false)):
		return "  ✓"
	return "  ·  " + _reward_words(t.reward)


func _reward_words(rw: Dictionary) -> String:
	var n: int = int(rw.n)
	match String(rw.kind):
		"kokoro":
			return Money.t("+%d心付") % n
		"seeds":
			return tr("+%d %s seeds") % [n, _thing_name(String(rw.id))]
		"decor":
			return "+" + tr(String(_entry_for_key(String(rw.id)).get("name", "Decoration")))
	return "+%d %s" % [n, _thing_name(String(rw.id))]


## D696: a reward's picture (kokorozuke, a seed bag, the thing itself).
func _reward_icon(rw: Dictionary) -> String:
	match String(rw.kind):
		"kokoro":
			return "kokorozuke"
		"seeds":
			return String(rw.id) + "_seeds" if Icons.get_icon(String(rw.id) + "_seeds") != null else "seed_bag"
		"decor":  # (a decoration's picture is its catalogue entry's)
			var e: Dictionary = _entry_for_key(String(rw.id))
			return "catalog_" + String(e.id) if not e.is_empty() and Icons.get_icon("catalog_" + String(e.id)) != null else "lantern"
	return _thing_icon(String(rw.id))


func _claim_day_task(i: int) -> void:
	var r: BackendResult = await ask(&"daily_task_claim", {"index": i})
	if not r.accepted:
		return
	_sound(&"coin")
	hud.toast(tr("Reward: %s") % _reward_words(r.data.reward))
	var rw: Dictionary = r.data.reward
	var icon: String = _reward_icon(rw)
	hud.fly(icon, get_viewport().get_visible_rect().size * 0.3, "storehouse" if String(rw.kind) != "kokoro" else "kitsunebi", mini(4, int(rw.n)))
	_day_sig = ""
	_show_goals()


## D989: how to fish, as the fishing challenges' steps.
const FISH_STEPS: Array = [
	"Get a rod: Iwao's tool shop or Tama's store sells them (each cast wears it a little).",  # i18n
	"Click water you own to cast (the market's river, lake and sea parts at the land office; the farm's at Tama's store).",  # i18n
	"Wait: a fish's shadow glides to the float and nibbles. Don't click on those small dips: that is too early.",  # i18n
	"When the float goes under and \"!\" shows, click (or press Space) at once to strike.",  # i18n
	"Click the water again to cast once more; Quit when you are done. At night a light round the float shows the shadows.",  # i18n
]


## D688 (the owner: "clicking a challenge opens its guide, like a chapter's"): the day's challenges in one window, a
## tab each: what it asks, how far it is, what it gives, how to do it, and where.
const DAY_STEPS: Dictionary = {
	"sell_item": ["Put it on a shelf: open a stall or store that sells it, Setup, and add it (or let its seller restock it).", "Each one a customer buys counts."],  # i18n
	"sell_family": ["Open each of those shops: Setup to fill its shelf, Staff to give it a seller.", "Every good sold there counts."],  # i18n
	"sell_any": ["Keep every stall and store stocked; more places, more sales.", "Every good sold counts, by day and by night."],  # i18n
	"earn": ["Sell your dearer goods and dishes: what customers pay counts.", "Tips and today's special prices help."],  # i18n
	"make_item": ["Click the workshop that makes it, choose its recipe, collect it when done.", "No workshop yet? Tama's store, Factories."],  # i18n
	"grow_item": ["Plant its seeds on your plots (seeds at Tama's store).", "Harvest when ripe: each one counts."],  # i18n
	# D989 (the owner, on "Land a rare catch": "this should tell how to fish"): the whole of it, step by step
	"catch": FISH_STEPS,
	"catch_rare": FISH_STEPS + ["Bigger shadows are more often rare, and a perfect strike gives better odds: right-click to reel in and cast again for a bigger one."],  # i18n
	"gather": ["Travel to the forest or the mountain (Map) and gather with the right tool.", "Tools at Iwao's shop."],  # i18n
	"export": ["When the trade ship is in port, load its crates (Orders, Ships).", "Each crate counts."],  # i18n
	"import": ["When the trade ship is in port, buy its goods.", "Each good bought counts."],  # i18n
	"orders": ["Take customers' orders in the market and deliver them.", "Each order delivered counts."],  # i18n
	"sell_night": ["Keep your shops stocked after 7 pm: night spirits come to buy.", "A night seller helps (Staff: Hire for the night)."],  # i18n
	"requests": ["Neighbours with a wish show it over their heads: bring what they ask.", "Each one counts."],  # i18n
	"feed": ["Feed your animals at their pens (feed from the feed mill).", "Each feeding counts."],  # i18n
	"care": ["Water, prune or brush your trees and flowers after picking.", "Each care counts."],  # i18n
	"build_farm": ["Buy it at Tama's store (Factories or Animal pens) and place it on your farm."],  # i18n
	"build_town": ["Buy it in the market shop (the button opens its card), then place it with Build (B) on your land."],  # i18n
	"upgrade_town": ["Click the place and open its Upgrade tab."],  # i18n
	"hire_seller": ["Open that shop's Staff tab and hire a seller for it."],  # i18n
	"plots": ["Buy plots at Tama's store (Land), or click a locked plot."],  # i18n
	"new_fish": ["The Fish Book shows what you haven't caught."],  # (D1101: where to fish: _fish_plan)  # i18n
	"new_animal": ["Set traps in the forest's lake or cave, or chase animals in the woods."],  # i18n
	"atmosphere": ["Place decorations, lanterns and attractions in the market."],  # i18n
	"decorate": ["Place decorations with Build, in the market or on the farm."],  # i18n
	"furnish": ["Open the farmhouse and its Build: place furniture."],  # i18n
	"hire_job": ["Open Staff: hire a farm helper, or pick one you have, and give them this job."],  # (D903)  # i18n
	"expand_pen": ["Open the pen on the farm: its Grow tab makes it bigger, with coins and materials."],  # (D950)  # i18n
	"buy_animals": ["Open the pen on the farm: its Grow tab, Buy: one more animal, while it has room."],  # (D950)  # i18n
}


func open_day_task_guide(at: int = 0) -> void:
	var tasks: Array = game.day_orders.get("tasks", [])
	if tasks.is_empty():
		return
	var w := CatalogWindow.new()
	w.title = tr("Orders of the day")
	for i: int in tasks.size():
		var t: Dictionary = tasks[i]
		var idx: int = i
		w.tabs.append([String(DAY_ICONS.get(String(t.kind), "star")), day_task_text(t), func(win: CatalogWindow) -> void: _fill_day_task(win, idx)])
	w.tab = clampi(at, 0, tasks.size() - 1)
	w.tab_width = 220.0
	w.set_meta(&"day", int(game.day_orders.get("day", -1)))
	open_window(w)


func _fill_day_task(w: CatalogWindow, i: int) -> void:
	# D696 (the owner's screenshot: the tab said one task, the page another): the day turned over while the guide was
	# open; it opens again on the new day's list
	if int(w.get_meta(&"day", -1)) != int(game.day_orders.get("day", -1)):
		w.set_meta(&"day", int(game.day_orders.get("day", -1)))
		w.close.call_deferred()
		open_day_task_guide.call_deferred(0)
		return
	var tasks: Array = game.day_orders.get("tasks", [])
	if i >= tasks.size():
		return
	var t: Dictionary = tasks[i]
	var have: int = DailyOrders.progress(game, t)
	var head: Label = _plain(day_task_text(t), 14, Color("ffd27a"))
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w.row(head)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 18)
	line.add_child(Icons.amount("star", "%d/%d" % [have, int(t.target)], 26.0, UiStyle.GOOD if have >= int(t.target) else UiPanel.TEXT))
	line.add_child(Icons.amount("clock", tr("%s left") % OrderRings.time_text(maxi(0, DailyOrders.seconds_left(game))), 26.0, UiPanel.TEXT))
	w.row(line)
	if String(t.kind) == "sell_item":  # (D1133: what is missing first, then its priority, then how)
		_get_first(w, t, have)
	var prio_item: ItemData = game.items.get(StringName(String(t.get("item", "")))) as ItemData
	# (D1009, the owner: "this kind of task (Make 8 Rope) needs the priority tip too": making and growing ones as well)
	if String(t.kind) in ["sell_item", "make_item", "grow_item"] and prio_item != null:
		# D994 (the owner: "a tip: put it in priority, first, clickable, for the selling tasks"; then "put this above the
		# sale tip"): the helpers grow or make it first; a click opens Priorities on its tab, its card blinking
		var prio_row := HBoxContainer.new()
		prio_row.add_theme_constant_override(&"separation", 10)
		var prio_head: Label = UiStyle.label(tr("Tip"), 10, Color("ffd27a"))
		prio_head.custom_minimum_size = Vector2(66, 0)
		prio_row.add_child(prio_head)
		# D1077 (the owner: "the new goods aren't in the priority list"): a good cooked or made at a stall as it is
		# bought (strawberry kakigōri) can't be made ahead by the helpers: its first ingredient they can is the priority
		var words: String = tr("Make it a priority: your helpers grow or make it first")
		var stall_rc: RecipeData = _stall_recipe_of(String(prio_item.id))
		if stall_rc != null:
			for k: Variant in stall_rc.inputs:
				var ing: ItemData = game.items.get(StringName(String(k))) as ItemData
				if ing != null and _prio_tab_of(ing) != 1:
					prio_item = ing
					words = tr("Made at the stall as it's bought: make its %s a priority, grown or made first") % tr(ing.display_name)
					break
		var fish: bool = prio_item.kind == ItemData.Kind.FISH
		if fish:  # (D1133, the owner: "selling crabs should point to Tetsu": his What to catch is a fish's priority)
			words = tr("Ask Old Tetsu to catch it: his What to catch list") if _tetsu_hired_any() else tr("Hire Old Tetsu: he catches it for you")
		var prio_b: Button = UiStyle.button(words + "  →", 11)
		prio_b.icon = Icons.best("person" if fish else "star")
		prio_b.add_theme_constant_override(&"icon_max_width", 22)
		var prio_tab: int = _prio_tab_of(prio_item)
		var prio_name: String = tr(prio_item.display_name)
		if fish:
			prio_b.pressed.connect(func() -> void: _go_tetsu_catch())
		else:
			prio_b.pressed.connect(func() -> void: open_priority(prio_tab, prio_name))
		prio_row.add_child(prio_b)
		w.row(prio_row)
	w.row(_plain(tr("How to do it"), 11, Color(UiPanel.TEXT, 0.7)))
	var steps: Array = DAY_STEPS.get(String(t.kind), []).duplicate()
	if String(t.kind) in ["catch", "catch_rare", "new_fish"]:
		steps = _fish_plan() + steps  # (D1101: the buttons' order, in words)
	if String(t.kind) == "gather":
		# D1102 (the owner: "this task should tip hiring a gathering helper as well"): his finds count for it too
		steps.append("A gathering helper gathers for you, and each find counts: Staff, a farm helper on the Gathering job (from Town level 8).")  # i18n
	for step: Variant in steps:
		var r := HBoxContainer.new()
		r.add_theme_constant_override(&"separation", 10)
		r.add_child(_plain("•", 12, Color("ffd27a")))
		var words: Label = _wrapped(tr(String(step)), 10, UiPanel.TEXT)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # (D696, the owner: "why does the text wrap for no reason?")
		r.add_child(words)
		w.row(r)
	# D1008 (the owner, on a "sell a good" challenge: "reorder it: tips, where to sell, where to make; remove Get it"):
	# its ways to get the good are under "Where to make", so no Get it button here
	if String(t.kind) in ["make_item", "grow_item"]:
		_needs_first(w, String(t.get("item", "")))  # (D1010: what must be built or planted before it can be made)
	if String(t.kind) != "sell_item":
		_task_goes(w, t)  # (D746, the owner: "clearer: a button to where to go; to buy: the right store, the right section, its card blinking")
	if String(t.kind) in ["sell_item", "sell_family", "sell_any"]:  # (D987, the owner: "a tip on this kind of task: put the item on sale, it sells faster")
		var tip_row := HBoxContainer.new()
		tip_row.add_theme_constant_override(&"separation", 10)
		var tip_head: Label = UiStyle.label(tr("Tip"), 10, Color("ffd27a"))
		tip_head.custom_minimum_size = Vector2(66, 0)
		tip_row.add_child(tip_head)
		var tip_words: Label = _wrapped(tr("Put it on sale to sell it faster: customers take goods on sale first, and the more off, the sooner they go.") \
			if String(t.kind) == "sell_item" else tr("Put goods on sale to sell them faster (Priorities, Market): customers take them first."), 10,
			Color(UiPanel.TEXT, 0.85))
		tip_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tip_row.add_child(tip_words)
		var sale_item: ItemData = game.items.get(StringName(String(t.get("item", "")))) as ItemData
		if String(t.kind) == "sell_item" and sale_item != null:  # (its Sale button right here)
			tip_row.add_child(_sale_button(sale_item))
		w.row(tip_row)
	if String(t.kind) == "sell_item":  # (D743, the owner: "not clear: which shop do I sell it in?")
		_where_to_sell(w, String(t.item))
	elif String(t.kind) == "sell_family":  # (D885: the shops of that kind, and what they sell, as for one good)
		_shops_panel(w, String(t.item))
	elif String(t.kind) == "sell_any":
		_shops_panel(w, "")
	if t.has("reward"):  # (D696, the owner: "and the reward info here too"): its picture, what it is, its claim
		w.row(_plain(tr("Reward"), 11, Color(UiPanel.TEXT, 0.7)))
		var rw: Dictionary = t.reward
		var claimed: bool = bool(t.get("claimed", false))
		var rr := HBoxContainer.new()
		rr.add_theme_constant_override(&"separation", 14)
		var pic := TextureRect.new()
		pic.texture = Icons.best(_reward_icon(rw))
		pic.custom_minimum_size = Vector2(56, 56)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rr.add_child(pic)
		var rc := VBoxContainer.new()
		rc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rc.alignment = BoxContainer.ALIGNMENT_CENTER
		rc.add_child(_plain(_reward_words(rw), 13, Color("ffd27a")))
		var state: String = tr("Claimed") if claimed else (tr("Done: claim it here or on the card.") if have >= int(t.target) \
			else tr("Finish the task to claim it."))
		rc.add_child(_plain(state, 10, UiStyle.GOOD if claimed or have >= int(t.target) else Color(UiPanel.TEXT, 0.7)))
		rr.add_child(rc)
		if have >= int(t.target) and not claimed:
			var claim: Button = UiStyle.button(tr("Claim"), 11)
			claim.icon = Icons.best(_reward_icon(rw))
			claim.add_theme_constant_override(&"icon_max_width", 24)
			claim.pressed.connect(func() -> void:
				await _claim_day_task(i)
				_refresh_window())
			rr.add_child(claim)
		w.row(rr)
	var all_row := HBoxContainer.new()  # (and the pack for the whole list)
	all_row.add_theme_constant_override(&"separation", 10)
	var bundle := TextureRect.new()
	bundle.texture = Icons.best("bundle")
	bundle.custom_minimum_size = Vector2(32, 32)
	bundle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bundle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	all_row.add_child(bundle)
	var all_words: Label = _wrapped(tr("Finish all %d tasks today for the day's reward pack.") % tasks.size(), 10, Color(UiPanel.TEXT, 0.8))
	all_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all_row.add_child(all_words)
	var see: Button = UiStyle.button(tr("What's in it"), 10)
	see.pressed.connect(func() -> void: open_challenges_book(2))
	all_row.add_child(see)
	all_row.set_meta(&"no_card", true)
	w.row(all_row)


## D688 (the owner: "the challenges' book button shows the challenges' book, not the chapters'"): today's list, the past
## days (how many done, the pack), and what a pack can hold.
func open_challenges_book(at: int = 0) -> void:
	var w := CatalogWindow.new()
	w.title = tr("The challenges' book")
	w.tabs = [["star", tr("Today"), _book_today], ["clock", tr("Past days"), _book_past], ["bundle", tr("Reward packs"), _book_packs]]
	w.tab = at
	open_window(w)


func _book_today(win: CatalogWindow) -> void:
	win.click_hint = tr("Click to see how")  # (D846)
	var tasks: Array = game.day_orders.get("tasks", [])
	for i: int in tasks.size():
		var t: Dictionary = tasks[i]
		var idx: int = i
		var have: int = DailyOrders.progress(game, t)
		win.card(String(DAY_ICONS.get(String(t.kind), "star")), day_task_text(t), "%d/%d" % [have, int(t.target)] + _reward_text(t),
			true, func() -> void: open_day_task_guide(idx), UiStyle.GOOD if have >= int(t.target) else Color("ffd27a"))


func _book_past(win: CatalogWindow) -> void:
	if game.day_log.is_empty():
		win.note(tr("No day has ended yet."))
	for e: Variant in game.day_log:
		var d: Dictionary = e
		var pack: String = String(d.get("pack", ""))
		win.row(_plain(tr("Day %d") % int(d.day) + "  ·  " + tr("%d of %d done") % [int(d.done), int(d.of)] + "  ·  "
			+ (tr(String(PackCard.NAMES.get(pack, "Reward pack"))) if not pack.is_empty() else tr("no pack")), 11,
			UiStyle.GOOD if int(d.done) >= int(d.of) else UiPanel.TEXT))


## D746: a challenge's "Go there" buttons: each straight to where it is done (a place's Upgrade tab, a store's section with
## the card to buy blinking, a workshop, the forest, Staff, the orders' list…).
func _task_goes(w: CatalogWindow, t: Dictionary) -> void:
	var goes: Array = _task_go_list(t)
	if goes.is_empty():
		return
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 10)
	row.add_theme_constant_override(&"v_separation", 8)
	for g: Array in goes:
		var b: Button = UiStyle.button("  " + String(g[0]) + "  →", 11)
		b.icon = Icons.best(String(g[1]))
		b.add_theme_constant_override(&"icon_max_width", 24)
		var act: Callable = g[2]
		b.pressed.connect(func() -> void: act.call())
		row.add_child(b)
	row.set_meta(&"no_card", true)
	w.row(row)


## D803: where one step of a goal's "How to do it" goes (Callable() when it is only advice): travel for the Map steps,
## the right window and section for the rest, by the step's picture and the goal's kind.
func _guide_step_go(g: GoalData, step: Array) -> Callable:
	var icon: String = String(step[0])
	var words: String = String(step[1])
	var kind: String = String(g.kind)
	var first := func(t: Dictionary) -> Callable:
		var list: Array = _task_go_list(t)
		return list[0][2] if not list.is_empty() else Callable()
	var travel := func(where: StringName) -> Callable:
		return func() -> void:
			close_window()
			places.switch_to(where)
	var to_build := func(where: StringName) -> Callable:
		return func() -> void:
			close_window()
			places.switch_to(where)
			if where == &"market":
				builder.toggle()
			else:
				build.toggle()
	var at_farm: bool = words.contains("farm") or kind in ["plant", "till", "plant_rice", "harvest", "plant_tree", "pens", "farm_plots",
		"waters", "fish", "rush_field", "rush_make", "build_chicken_coop"] or kind.begins_with("plant_") or kind.begins_with("grow_") \
		or kind.begins_with("make_")
	if kind == "gather" and icon in ["farm", "wood"]:  # (D810: the forest's own steps)
		return travel.call(&"forest")
	if kind.begins_with("made_at_"):  # (D966, the owner: "to the farm, pointing at the craft table, and a button to open it")
		var ws_id: String = kind.trim_prefix("made_at_")
		if icon == "farm":
			return func() -> void: _go_point_building(ws_id)
		return func() -> void:
			close_window()
			_go_farm_building(ws_id)
	if words.contains("Old Tetsu"):  # (D913, the owner: "this should zoom the camera to Tetsu")
		return _go_tetsu
	match icon:
		"farm":
			return travel.call(&"farm")
		"market":
			return travel.call(&"market")
		"storehouse":
			return func() -> void:
				close_window()
				open_storehouse()
		"orders":
			return first.call({"kind": "orders", "item": ""})
		"person":
			if words.contains("Staff") or words.contains("helper") or words.contains("Fishing"):
				return first.call({"kind": "staff", "item": "2"})
			if kind in ["sell", "collect", "meet"]:
				return travel.call(&"market")
		"moon", "day":
			if kind.begins_with("helpers_"):
				return first.call({"kind": "staff_night" if icon == "moon" else "staff", "item": "2"})
			return travel.call(&"farm") if words.contains("farm") else Callable()
		"deed", "land":
			if kind == "farm_plots":
				return first.call({"kind": "land_board", "item": ""})
			return first.call({"kind": "land_office", "item": "1" if kind == "market_water" else "0"})
		"ayu", "fish":
			if words.contains("Tetsu") or kind == "market_water":
				return first.call({"kind": "land_office", "item": "1"})
			if words.contains("Fishing") or words.contains("helper"):
				return first.call({"kind": "staff", "item": "2"})
			return first.call({"kind": "catch", "item": ""})
		"category_decor", "lantern":
			if kind in ["sell_night"]:
				return first.call({"kind": "decorate", "item": ""})
			return first.call({"kind": "decorate", "item": ""})
		"wood":
			return first.call({"kind": "farm_building", "item": "craft_table"})
		"star":
			if kind in ["upgrade", "stall_level"]:
				return first.call(_goal_as_task(g))
			return Callable()
		"home":
			return first.call({"kind": "shop_section", "item": str(BuildPieceData.Category.HOME)})
		"clock":
			if words.contains("time card"):
				return func() -> void:
					close_window()
					open_time()
			return travel.call(&"farm") if at_farm else Callable()
		"seed_bag", "hoe", "sickle", "rice", "egg", "sapling":
			if words.contains("Buy") or words.contains("store"):
				return first.call({"kind": "store", "item": "0"})
			return travel.call(&"farm")
		"coin":
			if kind == "waters":
				return first.call({"kind": "store", "item": "7"})
			return Callable()
		"shop":
			if words.contains("Tama") or words.contains("farm store"):
				var tab: int = 0
				if words.contains("Trees") or kind == "plant_tree":
					tab = 1
				elif words.contains("Factories") or kind.begins_with("make_"):
					tab = 5
				elif words.contains("Animal pens") or kind in ["pens", "build_chicken_coop"]:
					tab = 6
				elif words.contains("Waters") or kind == "waters":
					tab = 7
				return first.call({"kind": "store", "item": str(tab)})
			if words.contains("Upgrade"):
				return first.call({"kind": "upgrade_any", "item": ""})
			if kind == "restaurants":
				return travel.call(&"market")
			return first.call(_goal_as_task(g)) if not _goal_as_task(g).is_empty() else travel.call(&"market")
		"build":
			if words.contains("workshop") and kind.begins_with("make_"):
				return first.call({"kind": "make_item", "item": kind.trim_prefix("make_")})
			if words.contains("Bridges"):
				return first.call({"kind": "shop_section", "item": str(BuildPieceData.Category.BRIDGE)})
			if words.contains("Restaurants"):
				return first.call({"kind": "shop_section", "item": str(BuildPieceData.Category.RESTAURANT)})
			if words.contains("Homes"):
				return first.call({"kind": "shop_section", "item": str(BuildPieceData.Category.HOME)})
			if words.contains("Land"):
				return first.call({"kind": "land_board", "item": ""})
			if words.contains("job") or kind.begins_with("helpers_"):
				return first.call({"kind": "staff", "item": "2"})
			if words.contains("Build (G)") or words.contains("place it") or words.contains("Place it") or words.contains("Build it"):
				return to_build.call(&"farm" if at_farm and not words.contains("market") else &"market")
			return Callable()
	if icon == kind.trim_prefix("make_") and kind.begins_with("make_"):
		return first.call({"kind": "make_item", "item": icon})
	return Callable()


## Where a task's buttons go: [[words, icon, Callable]] (D803: the guide's steps use the first one too).
## D868: the farmhouse standing on the farm (null when the farm isn't there).
func _farmhouse_node(farm: FarmBase) -> Node3D:
	if farm == null or farm.layout == null:
		return null
	for i: int in mini(farm.layout.pieces.size(), farm.piece_nodes.size()):
		var piece: PlacePiece = farm.layout.pieces[i]
		if piece.model != null and piece.model.resource_path.ends_with("farm_farmhouse.glb") and farm.piece_nodes[i] != null:
			return farm.piece_nodes[i]
	return null


func _task_go_list(t: Dictionary) -> Array:
	var goes: Array = []  # [words, icon, Callable]
	var item: String = String(t.item)
	var market := places.places.get(&"market") as MarketBase if places != null else null
	match String(t.kind):
		"furnish":  # (D868, the owner: "go to the farm, pointing at the farmhouse: add that button")
			goes.append([tr("Go to the farmhouse"), "home", func() -> void:
				close_window()
				await _arrive(&"farm")
				var fm := places.places.get(&"farm") as FarmBase
				var house: Node3D = _farmhouse_node(fm)
				if house != null:
					fm.camera.target_position = Vector3(house.position.x, 0.0, house.position.z)
					fm.camera.target_zoom = minf(fm.camera.target_zoom, 0.35)
					_point_world(house)])
			goes.append([tr("Open the farmhouse"), "home", func() -> void:
				close_window()
				await _arrive(&"farm")
				var fm2 := places.places.get(&"farm") as FarmBase
				if fm2 != null:
					open_farmhouse(fm2)])
		"upgrade_town":
			if market != null and market.layout != null:
				for slot: BuildingSlot in market.layout.buildings:
					var tt: TownBuildingData = game.lot_type(slot.id)
					if tt != null and String(tt.id) == item:
						var target: BuildingSlot = slot
						goes.append([tr("Upgrade %s") % String(_place_names().get(String(slot.id), tr(tt.display_name))), "star", func() -> void:
							close_window()
							places.switch_to(&"market")
							market.camera.target_position = target.position
							open_store(market, target, 2)])
		"build_town":
			var town: TownBuildingData = game.town_types.get(StringName(item)) as TownBuildingData
			var want: String = tr(town.display_name) if town != null else ""
			var section: int = 3
			for d: BuildPieceData in MarketGrid.all_pieces():  # (D748: the shop card's own name, so it blinks)
				if String(d.town) == item and not d.fixed:
					want = tr(d.display_name)
					section = MarketBuilder.section_of(int(d.category))  # (D753: Services, Homes… not only Shops)
					break
			goes.append([tr("Buy it in the market shop"), "shop", func() -> void:
				close_window()
				places.switch_to(&"market")
				_open_build_shop(section, want)])
		"expand_pen", "buy_animals":  # (D950: the pen's window, on Grow or on its animals)
			var pen_id: String = item
			goes.append([tr("Open %s") % building_name(pen_id), "egg", func() -> void:
				close_window()
				await _arrive(&"farm")
				var fm := places.places.get(&"farm") as FarmBase
				var sl: BuildingSlot = fm.layout.building(StringName(pen_id)) if fm != null and fm.layout != null else null
				if sl == null:
					return
				fm.camera.target_position = sl.position
				open_pen(fm, sl)
				if _window != null and is_instance_valid(_window):
					_window.show_tab(1)])  # (its Grow tab: more animals, a bigger pen)
		"build_farm":
			var fname: String = building_name(item)
			goes.append([tr("Buy it in Tama's store"), "shop", func() -> void:
				close_window()
				_go_store(6 if MarketRules.ANIMALS.has(item) else 5, fname)])
		"make_item", "grow_item", "sell_item":
			var fix: Dictionary = short_fix(item)
			if true:  # (D880, the owner: "still no Get it button" (Matcha, 3 in the storehouse): always, more is always welcome)
				var fix_go: Callable = fix.go
				goes.append([tr("Get it"), String(fix.icon), func() -> void:
					close_window()
					fix_go.call()])
		"catch", "catch_rare", "new_fish":
			# D951 (the owner: "this can suggest Tetsu and fishing in the market as well"): the market's own water (a part
			# the player has: the view on it, the arrow over it) and Old Tetsu there, besides the farm's waters
			# D1101 (the owner: "first suggest Tetsu when he is there but not hired, then buying the water when it isn't
			# bought, then fishing at the market and the farm; buttons too"): in that order
			var market_parts: Array = game.water_plots.filter(func(k: Variant) -> bool: return not String(k).begins_with("farm_"))
			var has_market_water: bool = not market_parts.is_empty()
			var tetsu_free: bool = market_parts.any(func(k: Variant) -> bool:
				return not game.tetsu.has(String(k)) or not TownServices.tetsu_hired(game, game.tetsu[String(k)]))
			if tetsu_free:
				goes.append([tr("Hire Old Tetsu"), "person", func() -> void:
					_go_tetsu(true)])
			if not has_market_water:
				goes.append([tr("Buy market water (land office)"), "land", func() -> void:
					close_window()
					await _arrive(&"market")
					var mk := places.places.get(&"market") as MarketBase
					if mk != null:
						open_land_office(mk, 1)])
			else:
				goes.append([tr("Fish at the market"), "ayu", func() -> void:
					close_window()
					_go_market_water()])
			goes.append([tr("Fish on the farm"), "carp", func() -> void:
				close_window()
				_go_farm_water()])
			if has_market_water and not tetsu_free:
				goes.append([tr("Old Tetsu"), "person", func() -> void:
					_go_tetsu()])
		"gather", "new_animal":
			goes.append([tr("Go to the forest"), "sapling", func() -> void:
				close_window()
				places.switch_to(&"forest")])
			if String(t.kind) == "gather":  # (D1102: a gatherer's finds count too)
				goes.append([tr("Hire a gathering helper"), "basket", func() -> void:
					close_window()
					open_staff(2)])
		"hire_seller":  # (D756, the owner: "this should open the shop, its Staff section")
			var staff_at: BuildingSlot = null
			if market != null and market.layout != null:
				for slot: BuildingSlot in market.layout.buildings:
					var st: TownBuildingData = game.lot_type(slot.id)
					if String(slot.id) == item or (staff_at == null and st != null and String(st.id) == item):
						staff_at = slot
						if String(slot.id) == item:
							break
			if staff_at != null:
				var at_slot: BuildingSlot = staff_at
				var st2: TownBuildingData = game.lot_type(at_slot.id)
				goes.append([tr("Staff") + " · " + String(_place_names().get(String(at_slot.id), tr(st2.display_name) if st2 != null else "")), "person", func() -> void:
					close_window()
					places.switch_to(&"market")
					market.camera.target_position = at_slot.position
					open_store(market, at_slot, 1)])
			else:
				goes.append([tr("Staff"), "person", func() -> void:
					close_window()
					open_staff()])
		"atmosphere", "decorate":
			goes.append([tr("Decorations (market shop)"), "category_decor", func() -> void:
				close_window()
				places.switch_to(&"market")
				_open_build_shop(7)])
			if String(t.kind) == "decorate":  # (D897, the owner: "a button for the farm too": its store's Decorations)
				goes.append([tr("Decorations (Tama's farm store)"), "category_decor", func() -> void:
					close_window()
					_go_store(4, "")])
		"orders", "export", "import":
			goes.append([tr("Orders"), "orders", func() -> void:
				close_window()
				open_orders(2 if String(t.kind) != "orders" else 0)])
			if String(t.kind) == "orders":  # (D986: an order keeper fills them for you: Staff, Farm helpers)
				goes.append([tr("Hire an order keeper"), "person", func() -> void:
					close_window()
					open_staff(2)])
		"requests":
			goes.append([tr("Neighbours' wishes"), "heart", func() -> void:
				close_window()
				open_orders(1)])
		"feed", "care", "plots":
			goes.append([tr("Go to the farm"), "farm", func() -> void:
				close_window()
				places.switch_to(&"farm")])
		"sell_family":  # (D761: each of the player's shops of that kind, its window)
			if market != null and market.layout != null:
				for fslot: BuildingSlot in _family_shops(item).slice(0, 4):
					var at_f: BuildingSlot = fslot
					goes.append([tr("Open %s") % String(_place_names().get(String(at_f.id), tr(at_f.display_name))), "shop", func() -> void:
						close_window()
						places.switch_to(&"market")
						market.camera.target_position = at_f.position
						open_store(market, at_f, 0)])
			if goes.is_empty():
				goes.append([tr("Go to the market"), "shop", func() -> void:
					close_window()
					places.switch_to(&"market")])
		"sell_any", "sell_night", "earn":
			goes.append([tr("Go to the market"), "shop", func() -> void:
				close_window()
				places.switch_to(&"market")])
		"store":  # (D785: a tab of Tama's farm store: item "tab" or "tab:card to blink")
			var st_tab2: int = int(item.get_slice(":", 0))
			var st_card: String = item.get_slice(":", 1) if item.contains(":") else ""
			goes.append([tr("Buy it in Build (Place…)") if FARM_BUILD_TAB.has(st_tab2) else tr("Open Tama's store"), "shop", func() -> void:
				close_window()
				_go_store(st_tab2, st_card)])  # (D972: what is placed: in build mode)
		"farm_building":  # (D785: a building on the farm, its window)
			var fb_id: String = item
			goes.append([tr("Open %s") % building_name(fb_id), "build", func() -> void:
				close_window()
				_go_farm_building(fb_id)])
		"land_board":  # (D785: the farm's land board, to buy plots; D944: to the next locked plot, the arrow over it)
			goes.append([tr("Buy plots"), "land", func() -> void:
				close_window()
				await _arrive(&"farm")
				var fm := places.places.get(&"farm") as FarmBase
				if fm == null or fm.layout == null:
					return
				var next: int = MarketRules.first_unbought(game, false)
				for i: int in mini(fm.layout.pieces.size(), fm.piece_nodes.size()):
					if fm.layout.pieces[i].kind == PlacePiece.Kind.FIELD and field_ordinal(fm, i) == next and fm.piece_nodes[i] != null:
						fm.camera.target_position = Vector3(fm.piece_nodes[i].position.x, 0.0, fm.piece_nodes[i].position.z)
						fm.camera.target_zoom = minf(fm.camera.target_zoom, 0.3)
						_point_world(fm.piece_nodes[i])
						return
				open_land_sale(false)])  # (the whole field is yours: Land for sale, Place plots)
		"upgrade_any":  # (D784: each of the player's shops still below its top level, its Upgrade tab; none: the market shop)
			if market != null and market.layout != null:
				for slot: BuildingSlot in market.layout.buildings:
					var ut: TownBuildingData = game.lot_type(slot.id)
					if ut == null or ut.kind != TownBuildingData.Kind.SHOP or slot.level >= maxi(1, ut.levels.size()) or goes.size() >= 4:
						continue
					var target_u: BuildingSlot = slot
					goes.append([tr("Upgrade %s") % String(_place_names().get(String(slot.id), tr(ut.display_name))), "star", func() -> void:
						close_window()
						places.switch_to(&"market")
						market.camera.target_position = target_u.position
						open_store(market, target_u, 2)])
			# D859 (the owner: "add the farm's factories to this list as well"): each workshop on the farm still below
			# its top step, its Upgrade tab (a factory's upgrade counts as an upgrade too)
			var farm_u := places.places.get(&"farm") as FarmBase if places != null else null
			if farm_u != null and farm_u.layout != null:
				var shown_f: int = 0
				for fslot: BuildingSlot in farm_u.layout.buildings:
					var fid := String(fslot.id)
					var fd: FarmBuildingData = MarketRules.farm_building(fid)
					if fd == null or fd.kind != "workshop" or not game.farm_built.has(fid) or MarketRules.next_factory_step(game, fid).is_empty() or shown_f >= 4:
						continue
					shown_f += 1
					var target_f: BuildingSlot = fslot
					goes.append([tr("Upgrade %s") % tr(String(FARM_NAMES.get(fid, fd.display_name))), "star", func() -> void:
						close_window()
						await _arrive(&"farm")
						var fm := places.places.get(&"farm") as FarmBase
						if fm == null:
							return
						fm.camera.target_position = target_f.position
						open_workshop(fm, target_f)
						if _window != null and is_instance_valid(_window):
							_window.show_tab(1)])
			if goes.is_empty():
				goes.append([tr("Open the market shop"), "shop", func() -> void:
					close_window()
					places.switch_to(&"market")
					_open_build_shop(3)])
		"decor_card":  # (D785: the market shop's decorations, a card blinking)
			var dc: String = tr(item)
			goes.append([tr("Decorations (market shop)"), "category_decor", func() -> void:
				close_window()
				places.switch_to(&"market")
				_open_build_shop(7, dc)])
		"shop_section":  # (D779: a section of the market shop: item is its piece category)
			var sec: int = MarketBuilder.section_of(int(item))
			var grp: String = MarketBuilder.group_of(int(item))  # (D803: Restaurants chosen in Shops)
			goes.append([tr("Open the market shop"), "shop", func() -> void:
				close_window()
				places.switch_to(&"market")
				_open_build_shop(sec, "", grp)])
		"land_office":
			goes.append([tr("Open the land office"), "land", func() -> void:
				close_window()
				await _arrive(&"market")  # (D1038: there first: its map reads the market, which must be in view)
				var mk := places.places.get(&"market") as MarketBase
				if mk != null:
					open_land_office(mk, int(item) if item.is_valid_int() else 0)])
		"island":  # (D835: to the island, when its ship is chartered; D925: at the next place to restore)
			goes.append([tr("Sail to the island"), "ship", func() -> void:
				var nxt: String = IslandRules.next_place(game)
				var working: String = String((game.island.get("working", {}) as Dictionary).get("id", ""))
				_go_island_place(working if not working.is_empty() else nxt)])
		"hire_job":  # (D903: Staff, the farm helpers' side)
			goes.append([tr("Staff"), "person", func() -> void:
				close_window()
				open_staff(0)])
		"staff", "staff_night":  # (item: the tab; D782: the night side for night helpers)
			var st_tab: int = int(item) if item.is_valid_int() else 0
			var st_night: bool = String(t.kind) == "staff_night"
			goes.append([tr("Staff"), "person", func() -> void:
				close_window()
				open_staff(st_tab, st_night)])
	return goes


## D885 (the owner: "why doesn't this have what 'Sell a good' has? add it to every task of this kind"): a shop task's
## details: the player's shops of that kind (each its picture, name, what is on its shelf, Open: its Setup), then the
## goods it sells (stored, on shelves, Get it); `family` "" (sell anything): every shop, the emptiest first.
func _shops_panel(w: CatalogWindow, family: String) -> void:
	var market := places.places.get(&"market") as MarketBase if places != null else null
	if market == null or market.layout == null:
		return
	var mine: Array[BuildingSlot] = []
	for slot: BuildingSlot in market.layout.buildings:
		var tt: TownBuildingData = game.lot_type(slot.id)
		if tt != null and tt.kind == TownBuildingData.Kind.SHOP and (family.is_empty() or String(tt.sells) == family):
			mine.append(slot)
	var shelf_of := func(slot: BuildingSlot) -> int:
		var n: int = 0
		for k: Variant in (game.stock.get(String(slot.id), {}) as Dictionary):
			n += int(game.stock[String(slot.id)][k])
		return n
	if family.is_empty():
		mine.sort_custom(func(a: BuildingSlot, b: BuildingSlot) -> bool: return int(shelf_of.call(a)) < int(shelf_of.call(b)))
	w.row(_plain(tr("Your shops") if family.is_empty() else tr("Where to sell"), 11, Color(UiPanel.TEXT, 0.7)))
	if mine.is_empty():
		w.row(_wrapped(tr("None of your shops is of this kind yet: build one in the market (Build, Shops)."), 10, Color(1.0, 0.72, 0.5)))
	for slot: BuildingSlot in mine.slice(0, 8):
		var tt2: TownBuildingData = game.lot_type(slot.id)
		var r := HBoxContainer.new()
		r.add_theme_constant_override(&"separation", 12)
		var pic := TextureRect.new()
		pic.texture = Icons.best(tt2.icon if not tt2.icon.is_empty() else "shop")
		pic.custom_minimum_size = Vector2(44, 44)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.add_child(pic)
		var name_l: Label = _plain(String(_place_names().get(String(slot.id), tr(tt2.display_name))), 12, UiPanel.TEXT)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(name_l)
		var on_shelf: int = int(shelf_of.call(slot))
		r.add_child(_plain(tr("On its shelf: %d") % on_shelf, 10, UiStyle.GOOD if on_shelf > 0 else Color(1.0, 0.72, 0.5)))
		var go: Button = UiStyle.button(tr("Open"), 10)
		var target: BuildingSlot = slot
		go.pressed.connect(func() -> void:
			close_window()
			places.switch_to(&"market")
			market.camera.target_position = target.position
			open_store(market, target, 0))
		r.add_child(go)
		w.row(r)
	if family.is_empty():
		return
	var goods: Array[ItemData] = []
	for it: ItemData in game.items.values():
		if String(it.store) == family and it.unlock_level <= game.level:
			goods.append(it)
	goods.sort_custom(func(a: ItemData, b: ItemData) -> bool: return game.count(a.id) > game.count(b.id))
	if goods.is_empty():
		return
	w.row(_plain(tr("What it sells"), 11, Color(UiPanel.TEXT, 0.7)))
	var shelves: Dictionary = _on_shelves()
	for it2: ItemData in goods.slice(0, 10):
		var gid: String = String(it2.id)
		var fix: Dictionary = short_fix(gid)
		var fix_go: Callable = fix.go
		var get_b: Button = UiStyle.button(tr("Get it"), 10)
		get_b.pressed.connect(func() -> void:
			close_window()
			fix_go.call())
		_priority_row(w, gid, tr(it2.display_name), tr("stored %d  ·  on shelves %d") % [game.count(it2.id), int(shelves.get(gid, 0))],
			UiStyle.GOOD if game.count(it2.id) > 0 else Color(UiPanel.TEXT, 0.6), get_b)


## D743: where a good is sold: the player's own shops that sell it (each its picture, name and Open: its Setup), else the
## kinds of shop that would (built in the market with Build); how many the storehouse has, and how to get more.
## D1133 (the owner: "selling crabs: it should point to Tetsu and tell to get crabs first"): a sell task whose good the
## player hasn't enough of (in the storehouse and on the shelves): "First: get N more" with how, and its buttons (a
## fish: Old Tetsu first, then the waters; a good made or grown: where, and what to build or plant first).
func _get_first(w: CatalogWindow, t: Dictionary, have: int) -> void:
	var id: String = String(t.get("item", ""))
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	if item == null:
		return
	var on_shelves: int = 0
	for store: Variant in game.stock:
		on_shelves += int((game.stock[store] as Dictionary).get(id, 0))
	var need: int = int(t.target) - have - game.count(StringName(id)) - on_shelves
	if need <= 0:
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 10)
	var first_l: Label = UiStyle.label(tr("First"), 10, Color("ffd27a"))
	first_l.custom_minimum_size = Vector2(66, 0)
	head.add_child(first_l)
	var words: Label = _wrapped(tr("Get %d more %s: %s.") % [need, tr(item.display_name), why_short(id)], 11, Color(1.0, 0.82, 0.55))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	w.row(head)
	if item.kind == ItemData.Kind.FISH:  # (Old Tetsu first, then the waters)
		_task_goes(w, {"kind": "catch", "item": id, "target": need})
	else:  # (its Make or Plant buttons are under Where to make more, D1008; here what must come first)
		_needs_first(w, id)


## D1133: is Old Tetsu hired at any part of the market's water?
func _tetsu_hired_any() -> bool:
	for part: Variant in game.tetsu:
		if TownServices.tetsu_hired(game, game.tetsu[part]):
			return true
	return false


## D1133: to Old Tetsu's What to catch (a hired one), else to hire him.
func _go_tetsu_catch() -> void:
	if not _tetsu_hired_any():
		_go_tetsu(true)
		return
	close_window()
	await _arrive(&"market")
	var market := places.places.get(&"market") as MarketBase
	for part: Variant in _tetsu:
		if game.tetsu.has(part) and TownServices.tetsu_hired(game, game.tetsu[part]) and market != null:
			open_tetsu(market, String(part))
			if _window != null and is_instance_valid(_window):
				_window.show_tab(1)
			return
	_go_tetsu()


func _where_to_sell(w: CatalogWindow, id: String) -> void:
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	if item == null:
		return
	w.row(_plain(tr("Where to sell it"), 11, Color(UiPanel.TEXT, 0.7)))
	var market := places.places.get(&"market") as MarketBase if places != null else null
	var mine: Array[BuildingSlot] = []
	if market != null and market.layout != null:
		for slot: BuildingSlot in market.layout.buildings:
			var tt: TownBuildingData = game.lot_type(slot.id)
			if tt != null and tt.kind == TownBuildingData.Kind.SHOP and _sells(tt, String(item.id)):
				mine.append(slot)
	for slot: BuildingSlot in mine:
		var tt2: TownBuildingData = game.lot_type(slot.id)
		var r := HBoxContainer.new()
		r.add_theme_constant_override(&"separation", 12)
		var pic := TextureRect.new()
		pic.texture = Icons.best(tt2.icon if not tt2.icon.is_empty() else "shop")
		pic.custom_minimum_size = Vector2(44, 44)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.add_child(pic)
		var name_l: Label = _plain(String(_place_names().get(String(slot.id), tr(tt2.display_name))), 12, UiPanel.TEXT)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(name_l)
		var on_shelf: int = int((game.stock.get(String(slot.id), {}) as Dictionary).get(id, 0))
		r.add_child(_plain(tr("On its shelf: %d") % on_shelf, 10, UiStyle.GOOD if on_shelf > 0 else Color(UiPanel.TEXT, 0.6)))
		var go: Button = UiStyle.button(tr("Open"), 10)
		var target: BuildingSlot = slot
		go.pressed.connect(func() -> void:
			close_window()
			places.switch_to(&"market")
			market.camera.target_position = target.position
			open_store(market, target, 0))
		r.add_child(go)
		w.row(r)
	if mine.is_empty():
		var none: Label = _wrapped(tr("None of your shops sells it yet. Shops that do: %s (Build in the market, Shops).") % sold_at_names(item), 10, Color(1.0, 0.72, 0.5))
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.row(none)
	var have := HBoxContainer.new()
	have.add_theme_constant_override(&"separation", 10)
	have.add_child(Icons.amount(id, tr("In your storehouse: %d") % game.count(StringName(id)), 28.0, UiPanel.TEXT))
	if game.count(StringName(id)) <= 0:
		var how: Label = _wrapped("→ " + why_short(id), 10, Color(UiPanel.TEXT, 0.75))
		how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		have.add_child(how)
	have.set_meta(&"no_card", true)
	w.row(have)
	_where_to_make(w, id)


## D879: the Priorities tab for a good (its crops, orchard, workshops, animals, or the market's sale).
## D1077: the stall's recipe for a good made at a stall as it is bought (and nowhere else), null otherwise.
func _stall_recipe_of(id: String) -> RecipeData:
	var at_stall: RecipeData = null
	for rv: Variant in game.recipes.values():
		var rc := rv as RecipeData
		if rc == null or String(rc.output) != id:
			continue
		if rc.workshop != &"":
			return null
		if rc.stall != &"" and at_stall == null:
			at_stall = rc
	return at_stall


func _prio_tab_of(item: ItemData) -> int:
	match item.kind:
		ItemData.Kind.CROP:
			return 3
		ItemData.Kind.FRUIT:
			return 4
		ItemData.Kind.PRODUCT:
			for rv: Variant in game.recipes.values():
				if rv is RecipeData and String((rv as RecipeData).output) == String(item.id) and (rv as RecipeData).workshop != &"":
					return 2
			if _stall_recipe_of(String(item.id)) != null:  # (D1077: made at a stall as bought: its sale, the Market tab)
				return 1
			return 5
	return 1


## D878 (the owner: "these tasks should show a button to go to the factory to make it too"): where more of a good comes
## from: each farm workshop that makes it (Make at <name>: the farm, its Make tab), or the fields for a crop; a workshop
## not built yet: where to buy it.
func _where_to_make(w: CatalogWindow, id: String) -> void:
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	if item == null:
		return
	var goes := HFlowContainer.new()
	goes.add_theme_constant_override(&"h_separation", 10)
	goes.add_theme_constant_override(&"v_separation", 8)
	var farm := places.places.get(&"farm") as FarmBase if places != null else null
	var shown: Array[String] = []
	var missing: Array[String] = []
	for rv: Variant in game.recipes.values():
		var rc := rv as RecipeData
		if rc == null or String(rc.output) != id or rc.workshop == &"" or shown.has(String(rc.workshop)):
			continue
		var ws := String(rc.workshop)
		shown.append(ws)
		var slot: BuildingSlot = null
		if farm != null and farm.layout != null:
			for b: BuildingSlot in farm.layout.buildings:
				# (D880: the farm's own workshops (not bought) count too: only a site not built yet doesn't)
				if MarketRules.base_of(String(b.id)) == ws and not b.has_meta(&"site") \
						and (game.farm_built.has(String(b.id)) or not MarketRules.FARM_BUILD.has(MarketRules.base_of(String(b.id)))):
					slot = b
					break
		var ws_name: String = tr(String(FARM_NAMES.get(ws, GamePlay.plain_words(ws))))
		if slot == null:
			missing.append(ws_name)
			continue
		var target: BuildingSlot = slot
		var b2: Button = UiStyle.button("  " + tr("Make at %s") % ws_name + "  →", 11)
		b2.icon = Icons.best("fac_" + ws)
		b2.add_theme_constant_override(&"icon_max_width", 26)
		b2.pressed.connect(func() -> void:
			close_window()
			await _arrive(&"farm")
			var fm := places.places.get(&"farm") as FarmBase
			if fm != null:
				fm.camera.target_position = target.position
				open_workshop(fm, target))
		goes.add_child(b2)
	if shown.is_empty() and item.kind in [ItemData.Kind.CROP, ItemData.Kind.FRUIT]:  # (a crop or a fruit: on the farm)
		var plant: Button = UiStyle.button("  " + (tr("Plant it on the farm") if item.kind == ItemData.Kind.CROP else tr("Pick it from your trees")) + "  →", 11)
		plant.icon = Icons.best("seed_bag" if item.kind == ItemData.Kind.CROP else "sapling")
		plant.add_theme_constant_override(&"icon_max_width", 26)
		plant.pressed.connect(func() -> void:
			close_window()
			places.switch_to(&"farm"))
		goes.add_child(plant)
	if goes.get_child_count() > 0:
		w.row(_plain(tr("Where to make more"), 11, Color(UiPanel.TEXT, 0.7)))
		goes.set_meta(&"no_card", true)
		w.row(goes)
	if not missing.is_empty() and goes.get_child_count() == 0:
		w.row(_wrapped(tr("Made at: %s. Buy one at Tama's farm store (Factories), then place it on your farm.") % ", ".join(missing), 10, Color(1.0, 0.72, 0.5)))


## D1010 (the owner: "for making and growing tasks: when the trees, the factories to produce it don't exist, tell the
## player to build or plant them first"): a "First" section: a good none of whose workshops is built (each one: "First
## build the …", to Factories in build mode); a fruit with no tree of it ("First plant a … tree", to Trees); an animal's
## good with no pen ("First build the …", to Animal pens). Nothing when the farm can already make it.
func _needs_first(w: CatalogWindow, id: String) -> void:
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	if item == null:
		return
	var steps: Array = []  # [icon, words, tab of Tama's store, card to blink]
	var workshops: Array[String] = []
	for rv: Variant in game.recipes.values():
		var rc := rv as RecipeData
		if rc != null and String(rc.output) == id and rc.workshop != &"" and not workshops.has(String(rc.workshop)):
			workshops.append(String(rc.workshop))
	if not workshops.is_empty() and not workshops.any(func(ws: String) -> bool: return _farm_stands(ws)):
		for ws: String in workshops:
			var ws_name: String = tr(String(FARM_NAMES.get(ws, GamePlay.plain_words(ws))))
			steps.append(["fac_" + ws, tr("First build the %s") % ws_name, 5, ws_name])
	if item.kind == ItemData.Kind.FRUIT:
		var has_tree: bool = false
		var tree_name: String = ""
		for tt: Variant in game.tree_types.values():
			if String((tt as TreeData).fruit) == id:
				tree_name = tr((tt as TreeData).display_name)
		for plot: Variant in game.orchard:
			var tt2: TreeData = game.tree_types.get(StringName(String((game.orchard[plot] as Dictionary).get("tree", "")))) as TreeData
			has_tree = has_tree or (tt2 != null and String(tt2.fruit) == id)
		if not has_tree and not tree_name.is_empty():
			steps.append(["sapling", tr("First plant a %s") % tree_name, 1, tree_name])
	for pen: Variant in MarketRules.ANIMALS:
		if String(pen).contains("@") or String(MarketRules.ANIMALS[pen].product) != id:
			continue
		if not _farm_stands(String(pen)):
			var pen_name: String = building_name(String(pen))
			steps.append(["egg", tr("First build the %s") % pen_name, 6, pen_name])
	if steps.is_empty():
		return
	w.row(_plain(tr("First"), 11, Color(1.0, 0.72, 0.5)))
	var goes := HFlowContainer.new()
	goes.add_theme_constant_override(&"h_separation", 10)
	goes.add_theme_constant_override(&"v_separation", 8)
	for st: Array in steps:
		var b: Button = UiStyle.button("  " + String(st[1]) + "  →", 11)
		b.icon = Icons.best(String(st[0]))
		b.add_theme_constant_override(&"icon_max_width", 26)
		var tab: int = int(st[2])
		var card: String = String(st[3])
		b.pressed.connect(func() -> void:
			close_window()
			_go_store(tab, card))  # (D972: what is placed opens the farm's Place… in build mode, its card blinking)
		goes.add_child(b)
	goes.set_meta(&"no_card", true)
	w.row(goes)


## D1010: is this farm building (a workshop or a pen) on the farm, built (the farm's own first ones count)?
func _farm_stands(ws: String) -> bool:
	var farm := places.places.get(&"farm") as FarmBase if places != null else null
	if farm == null or farm.layout == null:
		return game.farm_built.has(ws) or not MarketRules.FARM_BUILD.has(ws)
	for b: BuildingSlot in farm.layout.buildings:
		if MarketRules.base_of(String(b.id)) == ws and not b.has_meta(&"site") \
				and (game.farm_built.has(String(b.id)) or not MarketRules.FARM_BUILD.has(MarketRules.base_of(String(b.id)))):
			return true
	return false


## D696 (the owner: "clicking the pack reward opens its details"): today's progress (its claim when earned), then each
## pack: how often it comes and what it holds at the town's level now (the same sums as DailyOrders._daily_claim).
func _book_packs(win: CatalogWindow) -> void:
	var d: Dictionary = game.day_orders
	var tasks: Array = d.get("tasks", [])
	var done_n: int = 0
	for t: Variant in tasks:
		if DailyOrders.progress(game, t) >= int((t as Dictionary).target):
			done_n += 1
	var today := HBoxContainer.new()
	today.add_theme_constant_override(&"separation", 14)
	today.add_child(Icons.amount("star", tr("Today: %d of %d done") % [done_n, tasks.size()], 28.0,
		UiStyle.GOOD if done_n >= tasks.size() and not tasks.is_empty() else UiPanel.TEXT))
	today.add_child(Icons.amount("clock", tr("%s left") % OrderRings.time_text(maxi(0, DailyOrders.seconds_left(game))), 28.0, UiPanel.TEXT))
	if bool(d.get("done", false)) and not bool(d.get("claimed", false)):
		var claim: Button = UiStyle.button(tr("Open your reward pack"), 11)
		claim.icon = Icons.best("bundle")
		claim.add_theme_constant_override(&"icon_max_width", 26)
		claim.pressed.connect(func() -> void:
			close_window()
			_open_day_pack())
		today.add_child(claim)
	elif bool(d.get("claimed", false)):
		today.add_child(_plain(tr("Today's pack is opened."), 10, UiStyle.GOOD))
	today.set_meta(&"no_card", true)
	win.row(today)
	win.note(tr("Finish every challenge of the day within its 24 minutes and its pack opens. Which pack it is, is drawn when you open it."))
	var lv: int = maxi(game.level, 1)
	for spec: Array in [["normal", "Reward pack", "7 in 10"], ["fine", "Fine reward pack", "1 in 4"], ["grand", "Grand reward pack", "1 in 20"]]:  # i18n
		var k: int = {"normal": 1, "fine": 2, "grand": 3}[spec[0]]
		var colour: Color = PackCard.COLOURS[spec[0]]
		var head := HBoxContainer.new()
		head.add_theme_constant_override(&"separation", 12)
		var pic := TextureRect.new()
		pic.texture = Icons.best("bundle")
		pic.custom_minimum_size = Vector2(52, 52)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.modulate = colour.lightened(0.3)
		head.add_child(pic)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(_plain(tr(String(spec[1])) + "  ·  " + tr(String(spec[2])), 13, colour.lightened(0.25)))
		var got := HFlowContainer.new()
		got.add_theme_constant_override(&"h_separation", 18)
		got.add_theme_constant_override(&"v_separation", 6)
		got.add_child(_pack_bit("coin", "%d" % ((500 + lv * 40) * k)))
		got.add_child(_pack_bit("kokorozuke", "%d" % [0, 15, 40, 90][k]))  # (D991: the reward pack gives 15 too: it was left out)
		got.add_child(_pack_bit("plank", tr("%d materials, %d–%d each") % [2 + k, 3 * k, 5 * k]))
		got.add_child(_pack_bit("lantern", tr("%d decorations") % k if k > 1 else tr("1 decoration")))
		if k == 3:
			got.add_child(_pack_bit("land_deed", tr("1 land deed")))
		col.add_child(got)
		head.add_child(col)
		win.row(head)


## D696: a picture and its words, side by side (what a pack holds).
func _pack_bit(icon: String, words: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon)
	pic.custom_minimum_size = Vector2(40, 40)  # (D765: never a tiny picture)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(pic)
	var l: Label = _plain(words, 11, UiPanel.TEXT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return row


func day_task_text(t: Dictionary) -> String:
	var n: int = int(t.target)
	var item: String = String(t.item)
	match String(t.kind):
		"sell_item":
			return tr("Sell %d %s") % [n, _thing_name(item)]
		"sell_family":  # (D761, the owner: "what are grill places?": the shops' own names)
			return tr("Sell %d goods at your %s") % [n, _family_kind_name(item)]
		"sell_any":
			return tr("Sell %d goods today") % n
		"earn":
			return Money.t(tr("Earn %d銭 from sales")) % n
		"make_item":
			return tr("Make %d %s") % [n, _thing_name(item)]
		"grow_item":
			return tr("Harvest %d %s") % [n, _thing_name(item)]
		"catch":
			return tr("Catch %d things in the waters") % n
		"catch_rare":
			return tr("Land a rare catch or better")
		"gather":
			return tr("Gather %d times in the forest or the mountain") % n
		"export":
			return tr("Load %d crates on the trade ship") % n
		"import":
			return tr("Buy %d goods from the trade ship") % n
		"orders":
			return tr("Deliver %d customers' orders") % n
		"sell_night":
			return tr("Sell %d goods to the spirits at night") % n
		"requests":
			return tr("Fill %d neighbours' requests") % n
		"feed":
			return tr("Feed the animals %d times") % n
		"care":
			return tr("Care for plants %d times") % n
		# (D673: what the town still lacks)
		"build_farm":
			return tr("Build a %s on the farm (you have none yet)") % building_name(item).to_lower()
		"build_town":
			var tt: TownBuildingData = game.town_types.get(StringName(item)) as TownBuildingData
			return tr("Build a %s in the market (you have none yet)") % (tr(tt.display_name).to_lower() if tt != null else item)
		"upgrade_town":
			var tu: TownBuildingData = game.town_types.get(StringName(item)) as TownBuildingData
			return tr("Upgrade your %s one level") % (tr(tu.display_name).to_lower() if tu != null else item)
		"hire_seller":
			return tr("Hire a seller for %s") % String(_place_names().get(item, item))
		"plots":
			return tr("Buy %d more farm plots") % n
		"new_fish":
			return tr("Catch something you have never caught (the Fish Book)")
		"new_animal":
			return tr("Catch a wild animal you have never caught")
		"atmosphere":
			return tr("Raise the market's atmosphere by %d") % n
		"decorate":
			return tr("Place %d decorations: make the market and the farm cozy") % n
		"furnish":
			return tr("Furnish the farmhouse: place %d pieces") % n
		"hire_job":  # (D903)
			return tr("Have a %s on the farm (a helper on that job)") % _job_name(item)
		"expand_pen":  # (D950)
			return tr("Make your %s bigger (its Grow tab)") % building_name(item).to_lower()
		"buy_animals":  # (D950)
			return tr("Buy %d more animals for your %s") % [n, building_name(item).to_lower()]
	return tr("Do some work")


func _open_day_pack() -> void:
	await _open_pack(&"daily_claim", {}, tr("Orders of the day: all done!"))


## D1036 (the owner: "after chapter 12 the player collects its pack too; two chapters done and not collected: +1 pack
## to collect, each collected one by one"): the finished chapters' packs still to open, the oldest first.
func _waiting_chapter_packs() -> Array:
	var out: Array = game.chapter_packs.keys().filter(func(k: Variant) -> bool: return String(game.chapter_packs[k]) == "waiting")
	out.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	return out


## D1036: one row for them all, with how many there are; its Claim opens the oldest, then the next, one by one.
func _chapter_packs_row(waiting: Array) -> Dictionary:
	var first: int = int(waiting[0])
	var words: String = tr("Chapter %d done: open your reward pack!") % first if waiting.size() == 1 \
		else tr("Chapter reward packs to open: %d (chapter %d first)") % [waiting.size(), first]
	return {"pack": true, "icon": "bundle", "text": words, "have": 1, "target": 1, "done": true,
		"claim": func() -> void: _open_chapter_pack(first), "guide": func() -> void: _open_chapter_pack(first),
		"reward_icon": "bundle", "reward_n": waiting.size() if waiting.size() > 1 else 0,
		"reward_tip": tr("Reward pack: coins, kokorozuke, materials, decorations; sometimes a fine or a grand one")}


## D997 (the owner: "finishing a chapter gives a pack reward too, the same as the challenges'"): a finished chapter's.
func _open_chapter_pack(chapter: int) -> void:
	await _open_pack(&"chapter_pack", {"chapter": chapter}, tr("Chapter %d: done!") % chapter)


## D991, D997: three cards (the packs and what they hold), Start shuffles them, a pick claims the pack (`action`): the
## rules draw it at its odds and give it then; closed before a pick, nothing is claimed and the pack still waits.
func _open_pack(action: StringName, payload: Dictionary, subtitle: String) -> void:
	var card := PackPick.new()
	card.subtitle = subtitle
	card.contents = _pack_contents
	card.sound = _sound
	card.claim = func(kind: String) -> Dictionary:
		var p2: Dictionary = payload.duplicate()
		p2["pick"] = kind  # (D1085: the card picked)
		var r: BackendResult = await ask(action, p2)
		if not r.accepted:
			return {}
		var got: Array = [["coin", "%d" % int(r.data.coins)]]
		if int(r.data.kokoro) > 0:
			got.append(["kokorozuke", "%d" % int(r.data.kokoro)])
		for id: Variant in (r.data.items as Dictionary):
			got.append([String(id), "%s ×%d" % [_thing_name(String(id)), int(r.data.items[id])]])
		for model: Variant in r.data.decor:
			var e: Dictionary = _entry_for_key(String(model))
			got.append(["catalog_" + String(e.get("id", "")), tr(String(e.get("name", "Decoration")))])
		if int(r.data.get("skill", 0)) > 0:  # (D1132: the grand pack's extra skill point, said on the card)
			got.append(["star", tr("+%d skill point") % int(r.data.skill)])
		return {"pack": String(r.data.pack), "got": got}
	await _show_overlay(card, card.closed)
	_day_sig = ""
	_show_goals()


## D991: what each pack holds, as the Reward packs tab says it (a picture and its words each).
func _pack_contents(kind: String) -> Array:
	var k: int = {"normal": 1, "fine": 2, "grand": 3}.get(kind, 1)
	var lv: int = maxi(game.level, 1)
	var out: Array = [["coin", "%d" % ((500 + lv * 40) * k)], ["kokorozuke", "%d" % [0, 15, 40, 90][k]]]  # (every pack gives some)
	out.append(["plank", tr("%d materials, %d–%d each") % [2 + k, 3 * k, 5 * k]])
	out.append(["lantern", tr("%d decorations") % k if k > 1 else tr("1 decoration")])
	if kind == "grand":  # (D1132)
		out.append(["star", tr("+%d skill point") % 1])
	if k == 3:
		out.append(["land_deed", tr("1 land deed")])
	return out


## D667 (the owner: "when a taken order can't be delivered, the notification should say why: missing items -> find the
## reason: can't make a matcha latte because there's no milk -> because there's no cow barn yet -> build a cow barn; so
## the player learns what more they can do in the game"): an order's first missing good, and why, back to the first
## thing the player can do. "" when everything is there.
func order_short_reason(order: Dictionary) -> String:
	for id: Variant in (order.get("items", {}) as Dictionary):
		var need: int = OrderRules.still_needed(order, String(id))  # (D816: what is in it already counts)
		var have: int = game.count(StringName(String(id)))
		if have < need:
			return tr("Missing %s ×%d") % [_thing_name(String(id)), need - have] + " → " + why_short(String(id))
	return ""


## D721: seconds until a good being made is done (0: done, waiting to be collected); -1 when none is being made or
## queued (a queued one counts from when its turn would end).
func _being_made(id: String) -> int:
	for ws: Variant in game.crafting:
		var job: Dictionary = game.crafting[ws]
		var rc: RecipeData = game.recipes.get(StringName(String(job.get("recipe", "")))) as RecipeData
		var end: int = int(job.get("start", 0)) + int(job.get("seconds", 0))
		if rc != null and String(rc.output) == id:
			return maxi(0, end - game.now())
		for q: Variant in (game.queues.get(ws, []) as Array):
			var rq: RecipeData = game.recipes.get(StringName(String((q as Dictionary).get("recipe", "") if q is Dictionary else q))) as RecipeData
			if rq != null:
				end += MarketRules.craft_seconds_for(game, rq, MarketRules.factory_step(game, String(ws)))
				if String(rq.output) == id:
					return maxi(1, end - game.now())
	return -1


## D727: every good the order still lacks is being made (or waits in a workshop's queue): it comes by itself.
func _order_coming(order: Dictionary) -> bool:
	var any: bool = false
	for id: Variant in (order.get("items", {}) as Dictionary):
		if game.count(StringName(String(id))) < int(order.items[id]):
			any = true
			if _being_made(String(id)) < 0:
				return false
	return any


static func _no_digits(text: String) -> String:
	var out: String = ""
	for ch: String in text.split(""):
		if not ch.is_valid_int():
			out += ch
	return out


## D703: the first missing good of an order, and what to do about it.
func _first_fix(order: Dictionary) -> Dictionary:
	for id: Variant in (order.get("items", {}) as Dictionary):
		if game.count(StringName(String(id))) < int(order.items[id]):
			return short_fix(String(id))
	return {"icon": "", "go": open_orders}


## Why there isn't a good, as far back as the first thing to do (at most three steps).
func why_short(id: String, depth: int = 0) -> String:
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	if item == null:
		return tr("find it")
	if item.unlock_level > game.level:
		return tr("it opens at level %d") % item.unlock_level
	for pen: Variant in MarketRules.ANIMALS:  # (an animal's good: its pen)
		if String(MarketRules.ANIMALS[pen].product) == id:
			var pen_name: String = building_name(String(pen))
			if not _farm_has(String(pen)):
				return tr("no %s yet: build one (Tama's store · Animal pens)") % pen_name.to_lower()
			return tr("collect it at the %s (feed the animals: %s)") % [pen_name.to_lower(), _thing_name(String(MarketRules.ANIMALS[pen].feed))]
	# (D743: a wild thing (matsutake, bamboo shoots, wild berries…) is gathered too; a crop out of season says its season)
	var wild: String = ""
	for place: String in ["forest", "mountain"]:
		for f: ForestFindData in MarketRules.forest_finds(place):
			if String(f.item) == id:
				wild = tr("gather it in the forest or on the mountain")
	if not wild.is_empty() and (item.seed_cost <= 0 or item.rare):
		return wild
	match item.kind:
		ItemData.Kind.CROP:
			var grow: String = tr("plant it at the farm (seeds at Tama's store)") if int(game.seeds.get(id, 0)) <= 0 else tr("plant your seeds and harvest")
			var season: String = String(item.season)
			if not season.is_empty() and season != "all" and season != Weather.season_of(game.now()):
				grow = tr("plant it in %s (seeds at Tama's store)") % tr(season.capitalize()).to_lower()
			return grow + (" · " + tr("or") + " " + wild if not wild.is_empty() else "")
		ItemData.Kind.FRUIT:
			for t: TreeData in game.tree_types.values():
				if t.fruit == item.id:
					return tr("plant a %s (Tama's store · Trees) and pick its fruit") % tr(t.display_name).to_lower()
			return tr("pick it from the orchard")
		ItemData.Kind.FISH:
			if not game.waters_open.has(String(item.water)):
				return tr("buy a part of %s (Tama's store · Waters, or the land office)") % tr(String(WATER_NAMES.get(String(item.water), ""))).to_lower()
			return tr("fish in %s (a rod, or a fisher)") % tr(String(WATER_NAMES.get(String(item.water), ""))).to_lower()
		ItemData.Kind.MATERIAL:
			return tr("gather it in the forest or the mountain")
	var recipe: RecipeData = null
	for r: RecipeData in game.recipes.values():
		if r.output == item.id:
			recipe = r
			break
	if recipe == null:
		return tr("buy it from the trade ships")
	if recipe.unlock_level > game.level:
		return tr("its recipe opens at level %d") % recipe.unlock_level
	var ws: String = String(recipe.workshop)
	# (D721, the owner: "wrong: the player has the tea roaster, the goods just come late": the farm's own workshops are
	# always there; one only bought is missing; what is being made, or waits in its queue, is said so)
	if not ws.is_empty() and MarketRules.FARM_BUILD.has(ws) and not _farm_has(ws):
		return tr("no %s yet: build one (Tama's store · Factories)") % building_name(ws).to_lower()
	var making: int = _being_made(id)
	if making >= 0:
		return tr("being made at the %s: ready in %s") % [building_name(ws).to_lower(), OrderRings.time_text(making)] if making > 0 \
			else tr("ready at the %s: collect it") % building_name(ws).to_lower()
	for input: Variant in recipe.inputs:
		var short: int = int(recipe.inputs[input]) - game.count(StringName(String(input)))
		if short > 0:
			var why: String = tr("make it: it needs %s ×%d") % [_thing_name(String(input)), short]
			return why + (" → " + why_short(String(input), depth + 1) if depth < 2 else "")
	return tr("make it at the %s") % building_name(ws).to_lower() if not ws.is_empty() else tr("make it")


var _short_told: Dictionary = {}  # taken order id -> the reason told (D667)


## D703 (the owner: "the notice needs a clear picture; clicking it goes to the right place and opens the store at the
## exact section, the card to buy blinking"): what to do about a missing good, as far back as why_short goes: {icon (what
## to get), go (opens it)}. Tama's store tabs: 0 seeds, 1 trees, 5 factories, 6 animal pens, 7 waters.
func short_fix(id: String, depth: int = 0) -> Dictionary:
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	# D884 (the owner: "Get it for a rare seed's good still has to open Tama's store: why does it open Orders? fix it and
	# check everything else"): with nothing better, the first way to get it from its details (the forest for a
	# material, a stall that cooks it, the ship, the temple's wishes…), else its details; never the orders' list
	var plain: Dictionary = {"icon": id, "go": func() -> void: open_info(id)}
	if item != null:
		for e: Array in _item_story(item):
			if e.size() >= 4 and (e[3] as Callable).is_valid():
				plain = {"icon": String(e[0]) if Icons.best(String(e[0])) != null else id, "go": e[3]}
				break
	if item == null:
		return {"icon": id, "go": open_orders}
	if item.unlock_level > game.level:
		return {"icon": id, "go": func() -> void: open_info(id)}
	for pen: Variant in MarketRules.ANIMALS:
		if String(MarketRules.ANIMALS[pen].product) == id:
			if not _farm_has(String(pen)):
				var pen_name: String = building_name(String(pen))
				return {"icon": _animal_icon(String(pen), "egg"), "go": func() -> void: _go_store(6, pen_name)}
			return {"icon": String(pen), "go": func() -> void: _go_farm_building(String(pen))}
	match item.kind:
		ItemData.Kind.CROP:
			if item.rare:  # (D884: its seeds in hand: to the fields; else the farm store's rare corner)
				if int(game.seeds.get(id, 0)) > 0:
					var paddy: bool = item.paddy
					return {"icon": id, "go": func() -> void: _go_fields(paddy)}
				return {"icon": id, "go": func() -> void: _go_store(0, tr(item.display_name))}
			var crop_name: String = tr(item.display_name)
			return {"icon": id, "go": func() -> void: _go_store(0, crop_name)}
		ItemData.Kind.FRUIT:
			for t: TreeData in game.tree_types.values():
				if t.fruit == item.id:
					var tree_name: String = tr(t.display_name)
					return {"icon": _tree_icon(t), "go": func() -> void: _go_store(1, tree_name)}
			return plain
		ItemData.Kind.FISH:
			return {"icon": id, "go": func() -> void: _go_store(7, "")}
	var recipe: RecipeData = null
	for r: RecipeData in game.recipes.values():
		if r.output == item.id:
			recipe = r
			break
	if recipe == null or recipe.unlock_level > game.level:
		return plain
	var ws: String = String(recipe.workshop)
	if not ws.is_empty() and MarketRules.FARM_BUILD.has(ws) and not _farm_has(ws):
		var ws_name: String = building_name(ws)
		return {"icon": String(FARM_ICONS.get(ws, "build")), "go": func() -> void: _go_store(5, ws_name)}
	for input: Variant in recipe.inputs:
		if int(recipe.inputs[input]) > game.count(StringName(String(input))) and depth < 2:
			return short_fix(String(input), depth + 1)
	if not ws.is_empty():
		return {"icon": String(FARM_ICONS.get(ws, "build")), "go": func() -> void: _go_farm_building(ws)}
	return plain


func _go_store(tab: int, card: String) -> void:
	# D972 (the owner: "tasks like plant a tree, flowers, build a factory or an animal pen should open the store in build
	# mode, and decorations, farm and market"): what is placed (trees, decorations, factories, pens) opens the farm's
	# Place… in build mode on that section, the card blinking; seeds, tools, farming items, waters and land: Tama's store
	if FARM_BUILD_TAB.has(tab):
		_open_farm_build_shop(int(FARM_BUILD_TAB[tab]), card)
		return
	places.switch_to(&"farm")
	open_farm_store(tab, card)


## D972: Tama's store's tab -> the farm's Place… tab (0 Owned, 1 Decorations, 2 Trees, 3 Factories, 4 Animal pens).
const FARM_BUILD_TAB: Dictionary = {1: 2, 4: 1, 5: 3, 6: 4}


func _open_farm_build_shop(tab: int, highlight: String = "") -> void:
	close_window()
	if places.current != &"farm":
		await _arrive(&"farm")
	build._place_tab = tab
	build.open_place(highlight)


## D703: to the farm, the camera on a building of its own place (bought there), glowing a moment.
## D969: a chapter goal's ? (the card's or its own): the Coach points out its steps, one by one.
func _hint_goal(g: GoalData) -> void:
	close_window()
	var coach := get_node_or_null("Coach") as Coach
	# D971 (the owner: "this task (rush the growing tea): ? shows no hint"): nothing to point at (no place to travel
	# to, no building, field or button): its details open instead, with their ways there
	var where: String = GoalGuide.where(g)
	# D976 (the owner: "after chapter 2, ? only opens the task's window: no pointer, no suggested button"): chapters 1-2
	# are guided step by step; from chapter 3 the details alone
	var pointable: bool = g.chapter <= 2 and (Coach.PIECE_FOR.has(String(g.kind)) or String(g.kind) == "stock" or hint_target(g) != null \
		or (not where.is_empty() and String(places.current) != where))
	if not pointable:
		var at: int = 0
		for o: GoalData in goals:
			if o == g:
				break
			if o.chapter == game.chapter and not game.goals_done.has(String(o.id)):
				at += 1
		open_goal_guide(at)
		if coach != null and g.chapter <= 2:
			coach.guide_window()
		return
	if coach != null:
		coach.guide(g)


## D969: a challenge's ?: its guide window, and its first way there pointed.
func _hint_task(i: int) -> void:
	open_day_task_guide(i)  # (D976: a challenge's ?: its window only, no pointer)


## D969: the market's shop in build mode (after the travel there, when needed).
func _open_build_shop(first: int = 0, highlight: String = "", group: String = "") -> void:
	if places.current != &"market":
		await _arrive(&"market")
	builder.open_build_shop(first, highlight, group)


## D966: to the farm, the camera on one of its buildings, the arrow over it (its window opens with a click).
func _go_point_building(building: String) -> void:
	close_window()
	await _arrive(&"farm")
	var farm := places.places.get(&"farm") as PlaceBase
	if farm == null or farm.layout == null:
		return
	for k: Variant in farm.building_nodes:
		if MarketRules.base_of(String(k)) == building:
			var n := farm.building_nodes[k] as Node3D
			if n != null:
				farm.camera.target_position = Vector3(n.global_position.x, 0.0, n.global_position.z)
				_point_world(n)
			return


func _go_farm_site(building: String) -> void:
	places.switch_to(&"farm")
	var farm := places.places.get(&"farm") as PlaceBase
	if farm == null or farm.layout == null:
		return
	var slot: BuildingSlot = farm.layout.building(StringName(building))
	if slot == null:
		return
	farm.camera.target_position = slot.position
	farm.camera.target_zoom = 0.16
	var node := farm.building_nodes.get(slot.id) as Node3D
	if node != null:
		_set_glow(node, true)
		get_tree().create_timer(4.0).timeout.connect(func() -> void:
			if is_instance_valid(node) and node != _hover_node:
				_set_glow(node, false))


func _go_farm_building(building: String) -> void:
	places.switch_to(&"farm")
	for k: Variant in game.farm_built:
		if MarketRules.base_of(String(k)) == building:
			open_farm_building(String(k))
			return
	open_farm_building(building)  # (D721: the farm's own workshop: always there, by its own id)


## D667: no order keeper at work now (they'd see to it themselves).
func _no_keeper_for(_order: Dictionary) -> bool:
	return _cover(["orders", "errands"]) != "now"


## D691: an amount (a picture and its count) that opens the thing's card when clicked, as every item's does.
func _info_amount(id: String, text: String) -> Control:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = tr("Click for details")
	var a: HBoxContainer = Icons.amount(id, text, 26.0, UiPanel.TEXT)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n: Node in a.find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(a)
	b.custom_minimum_size = a.get_combined_minimum_size()
	b.pressed.connect(func() -> void: open_info(id))
	return b


## D686: an id as plain words when it has no name of its own ("tea_roaster" → "Tea roaster"): never an underscore shown.
static func plain_words(id: Variant) -> String:
	var t: String = String(id)
	return t.replace("_", " ").replace(":", " ").strip_edges().capitalize() if t.contains("_") or t.contains(":") else t


## D686 (the owner: "a name with '_' (tea_roaster): check everywhere, I don't want to see it anywhere"): a building's
## name, translated, whatever kind it is: a farm building bought in the store, one of the farm's own (its layout's
## slot), a market place's kind; never its id (at worst its words: "Tea roaster").
func building_name(id: String) -> String:
	var base: String = MarketRules.base_of(id)
	if FARM_NAMES.has(base) and not String(FARM_NAMES[base]).is_empty():
		return tr(String(FARM_NAMES[base]))
	var farm := places.places.get(&"farm") as PlaceBase if places != null else null
	var slot: BuildingSlot = farm.layout.building(StringName(base)) if farm != null and farm.layout != null else null
	if slot != null and not slot.display_name.is_empty():
		return tr(slot.display_name)
	var t: TownBuildingData = game.town_types.get(StringName(base)) as TownBuildingData
	if t != null:
		return tr(t.display_name)
	return tr(base.replace("_", " ").capitalize())


## D686: one of the farm's own buildings (in its layout from the start: bought at its spot, not in the store).
func _farm_fixed(building: String) -> bool:
	var farm := places.places.get(&"farm") as PlaceBase if places != null else null
	return farm != null and farm.layout != null and farm.layout.building(StringName(building)) != null \
		and not FARM_NAMES.has(building)


func _farm_has(building: String) -> bool:
	for k: Variant in game.farm_built:
		if MarketRules.base_of(String(k)) == building:
			return true
	return false


## Watches what the player would want told: orders with under a minute left, workshops done, crops ripe (D251).
## Called each second.
## D629 (the owner, the out-of-stock notices: "the same kind of notification for the factories and the animal pens:
## ready to collect, and the player can open its window from anywhere"): a workshop with goods done or a pen with an
## animal ready is told once (again only after it is collected and ready anew); the notice opens its window wherever
## the player is.
var _ready_told: Dictionary = {}


func _ready_notes() -> void:
	var farm := places.places.get(&"farm") as FarmBase if places != null else null
	if farm == null or farm.layout == null:
		return
	for slot: BuildingSlot in farm.layout.buildings:
		var id := String(slot.id)
		var pen: bool = MarketRules.ANIMALS.has(id)
		var done: bool = false
		var pic: String = ""  # (D637, the owner: "the icons are not right" (a star): what is ready, its own picture)
		if pen:
			for i: int in MarketRules.pen(game, id).size():
				if MarketRules.animal_state(game, id, i) == "ready":
					done = true
					pic = String(MarketRules.ANIMALS[id].get("product", ""))
					break
		elif not id.begins_with(StallKitchen.COOKING):
			for job: Variant in MarketRules._jobs(game, id):
				if game.now() >= int((job as Dictionary).get("start", 0)) + int((job as Dictionary).get("seconds", 0)):
					done = true
					var recipe: RecipeData = game.recipes.get(StringName(String((job as Dictionary).get("recipe", "")))) as RecipeData
					pic = output_icon(recipe) if recipe != null else ""
					break
		if not done:
			_ready_told.erase(id)
			continue
		# D653 (the owner: "with a factory keeper on the farm there's no ready notice, and the same for the animals,
		# stalls, stores and restaurants; but when nobody works at this hour (day or night) the player still gets it,
		# saying no staff is on at night"): nothing while a helper for it is on their shift; else told, with why
		var cover: String = _cover(["animals"] if pen else ["factories", "workshop:" + id])
		if cover == "now" or _ready_told.has(id):
			continue
		_ready_told[id] = true
		var name_text: String = tr(String(FARM_NAMES.get(MarketRules.base_of(id), slot.display_name)))
		var line: String = (tr("%s: the animals are ready to collect") if pen else tr("%s is ready to collect")) % name_text
		line += _cover_why(cover)
		if pic.is_empty() or Icons.get_icon(pic) == null:
			pic = String(FARM_ICONS.get(MarketRules.base_of(id), "star"))
		notify("ready", line + "  ·  " + tr("click to open it"), func() -> void: open_farm_building(id), "", pic)


## D653: whether a job is covered: "now" (one of these jobs' staff is on shift now), "off" (they have someone, not on at
## this hour), "" (nobody).
func _cover(jobs: Array) -> String:
	var any: bool = false
	for who: Variant in game.staff:
		var job: String = String((game.staff[who] as Dictionary).get("job", ""))
		var d: StaffData = game.staff_type(String(who))
		if not (jobs.has(job) or (d != null and jobs.has(d.fixed_job))):
			continue
		if game.on_shift(String(who)):
			return "now"
		any = true
	return "off" if any else ""


## D653: the reason told with a notice: nobody on at this hour, or nobody for it at all.
func _cover_why(cover: String) -> String:
	var night: bool = not GameState.is_day_hour(GameClock.hour())
	if cover == "off":
		return "  ·  " + (tr("no staff on the night shift") if night else tr("no staff on the day shift"))
	return "  ·  " + (tr("no staff for it at night") if night else tr("no staff for it by day"))


## D629: a farm building's window, from wherever the player is (its pen, or its workshop).
func open_farm_building(id: String) -> void:
	var farm := places.places.get(&"farm") as FarmBase
	var slot: BuildingSlot = farm.layout.building(StringName(id)) if farm != null and farm.layout != null else null
	if slot == null:
		return
	if MarketRules.ANIMALS.has(id):
		open_pen(farm, slot)
	else:
		open_workshop(farm, slot)


## D695: the forest's and the mountain's day (WildsRules): made once a game day, shown where the player is.
var _wilds_asking: bool = false


func _wilds_tick() -> void:
	if places == null or not (places.current in [&"forest", &"mountain"]):
		return
	_mountain_view()
	if int(game.wilds.get("day", -1)) != WildsRules.today(game) and not _wilds_asking:
		_wilds_asking = true
		await Backend.submit(BackendRequest.new(&"wilds_new", {}))
		_wilds_asking = false
	var p: PlaceBase = place()
	if p == null or p.terrain == null:
		return
	var wv := p.get_node_or_null("Wilds") as WildsView
	if wv == null:
		wv = WildsView.new()
		wv.name = "Wilds"
		wv.place_id = String(p.place_id)
		wv.place = p
		wv.game = game
		p.add_child(wv)
	wv.sync()


## D792 (the owner: "clicking this notification, nothing opens"): a good found: the storehouse, on its own kind's tab,
## it blinking.
func _to_storehouse(id: String) -> Callable:
	var it: ItemData = game.items.get(StringName(id)) as ItemData
	var tab: int = 0
	if it != null:
		match it.kind:
			ItemData.Kind.CROP:
				tab = 1
			ItemData.Kind.FRUIT:
				tab = 2
			ItemData.Kind.FISH:
				tab = 3
			ItemData.Kind.MATERIAL:
				tab = 6
	var name_text: String = Icons.name_of(id)
	return func() -> void: open_storehouse(tab, name_text)


# --- D772: clearing the mountain (MountainClear, MountainView) -------------------------------------------------------

## A Gathering helper's turn on the mountain: some swings on the first object still standing in an open area whose tool
## the player has. False when there is nothing they can work on.
## D808: a gatherer's turn: his contract and shift first; then the next forest spot he clears, those whose tool the
## storehouse has first (all of them used), then the others (a tool bought from his allowance); none he can do for want
## of tools and money: a card and a notification, once until he works again.
var _gatherer_told: Dictionary = {}  # who -> "stuck" / "ended": what the player was told


func _gatherer_turn(who: String) -> void:
	var st: String = GatherHelper.status(game, who)
	if st == "contract_over" or st == "no_contract":  # (D1067: renewed by itself, as every helper's: never taken off)
		await Backend.submit(BackendRequest.new(&"assign_staff", {"who": who, "job": "gather"}))
		return
	if st == "resting" or game.now() < int((game.staff[who] as Dictionary).get("clear_next", 0)) or game.level < GatherHelper.UNLOCK_LEVEL:
		return
	if _crew_busy.has(who):  # (D1060: still walking to, or working, the last spot)
		return
	var forest := places.places.get(&"forest") as PlaceBase if places != null else null
	var spots: PlaceLayout = forest.layout if forest != null and forest.layout != null else load(ForestBase.LAYOUT) as PlaceLayout
	# D1060 (the owner: "first he walks to the object, does the animation, then goes on to the object nearby; don't forget
	# the resting"): while the forest is in view he takes the spots nearest to him first, walks there, works it with its
	# tool for the clearing's time, and only then is it gathered (it no longer vanishes before he gets there)
	var seen: MarketCharacter = _forest_crew.get(who) as MarketCharacter if forest != null and forest.is_inside_tree() and place() == forest else null
	var order: Array = []
	for i0: int in spots.pieces.size():
		if spots.pieces[i0].kind == PlacePiece.Kind.GATHER:
			order.append(i0)
	if seen != null and is_instance_valid(seen):
		var from: Vector3 = seen.position
		order.sort_custom(func(a: int, b: int) -> bool:
			var na: Node3D = forest.piece_nodes[a] if a < forest.piece_nodes.size() else null
			var nb: Node3D = forest.piece_nodes[b] if b < forest.piece_nodes.size() else null
			var da: float = from.distance_to(na.position) if na != null else INF
			var db: float = from.distance_to(nb.position) if nb != null else INF
			return da < db)
	var short: Array[String] = []
	for pass_n: int in 2:  # (0: tools in the storehouse; 1: one bought)
		for i: int in order:
			if spots.pieces[i].kind != PlacePiece.Kind.GATHER:
				continue
			var key: String = gather_key(i, &"forest")
			var find: ForestFindData = MarketRules.forest_find(game, key)
			if not GatherHelper.clears(game, find) or MarketRules.gather_left(game, key) > 0:
				continue
			if (MarketRules.tool_uses(game, String(find.tool)) > 0) != (pass_n == 0):
				continue
			var t: BackendResult = await Backend.submit(BackendRequest.new(&"gather_turn", {"by": who, "spot": key}))
			if not t.accepted:
				if t.error == &"needs_allowance" and not short.has(String(find.tool)):
					short.append(String(find.tool))
				continue
			var node_i: Node3D = forest.piece_nodes[i] if seen != null and i < forest.piece_nodes.size() else null
			if node_i != null and is_instance_valid(seen):  # (D1060: there first, the work seen, then the gathering)
				_crew_busy[who] = true
				await _crew_go_work(forest, seen, node_i, String(find.tool), maxf(3.0, float(t.data.get("seconds", 8))), _tool_icon(find))
				_crew_busy.erase(who)
			var r: BackendResult = await _staff_ask(&"gather", {"spot": key}, who)
			if r.accepted:
				_gatherer_told.erase(who)
				# D1087 (the owner: "the gathering helper only seems to work when I'm in the forest; I only get the found
				# notices there"): what each clearing gives is told wherever the player is, as their own finds are
				var got_id: String = String(r.data.get("item", ""))
				if not got_id.is_empty() and int(r.data.get("count", 0)) > 0:
					notify("find", "%s ×%d  ·  %s" % [Icons.name_of(got_id), int(r.data.count), game.staff_name(who)], _to_storehouse(got_id), "", got_id)
				_show_drop(r)
				if forest != null and forest.is_inside_tree() and i < forest.piece_nodes.size() and forest.piece_nodes[i] != null:
					if place() == forest and not got_id.is_empty():  # (D1089: the find pops and flies, as the player's)
						var at_f: Vector3 = forest.piece_nodes[i].position + Vector3(0, 1.2, 0)
						forest.float_pop(at_f, got_id, "+%d" % int(r.data.count))
						_fly_from(forest, at_f, got_id, "storehouse", int(r.data.count))
					else:
						_staff_float(forest, forest.piece_nodes[i].position + Vector3(0, 1, 0), "+%d" % int(r.data.count))
					_show_orchard(forest)
			return
	if not short.is_empty() and _gatherer_told.get(who, "") != "stuck":
		_gatherer_told[who] = "stuck"
		var name_text: String = game.staff_name(who)
		var tool_names: Array = short.map(func(id: String) -> String:
			var f: FarmItemData = game.farm_item_types.get(StringName(id)) as FarmItemData
			return tr(f.display_name) if f != null else id)
		# (D1092, the owner: "so much space on top of this card": its picture was asked for by the tool's id, which has
		# none: the tool's own icon now)
		var first_tool: FarmItemData = game.farm_item_types.get(StringName(short[0])) as FarmItemData
		var tool_icon: String = String(first_tool.icon) if first_tool != null and not String(first_tool.icon).is_empty() else short[0]
		notify("staff", tr("%s is out of tools and allowance (%s): give more coins on their card") % [name_text, ", ".join(tool_names)],
			func() -> void: open_helper_info(who), "", tool_icon)
		var card := NeedCard.new()
		card.icon_id = tool_icon
		card.title_text = tr("%s is out of tools and allowance") % name_text
		card.body = tr("The forest needs: %s. Give %s more coins to buy tools, or buy them at Iwao's tool shop.") % [", ".join(tool_names), name_text]
		card.go_words = tr("Give an allowance")
		card.on_go = func() -> void: open_helper_info(who)
		_show_overlay(card, card.closed)


# --- D1056 (the owner: "why don't I see the gathering helper in the forest?"): the gatherers drawn there -------------

var _forest_crew: Dictionary = {}  # who -> MarketCharacter
var _crew_busy: Dictionary = {}  # who -> true while walking to and working a spot (D1060)


## D1060: walks to the spot (beside it, seen side-on), works it with its tool for `secs`; returns when done (or given up
## after the walk takes too long, or he is gone).
func _crew_go_work(p: PlaceBase, c: MarketCharacter, spot_node: Node3D, tool_id: String, secs: float, icon: String = "") -> void:
	_crew_to(p, String(_forest_crew.find_key(c)), spot_node, "")
	var goal: Vector3 = c.waypoints[c.waypoints.size() - 1] if not c.waypoints.is_empty() else c.position
	var waited: float = 0.0
	# (a walk's points loop: he is stopped once at the last one, else he walks the way back and round again)
	while is_instance_valid(c) and Vector2(c.position.x - goal.x, c.position.z - goal.z).length() > 0.35 and waited < 25.0:
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	if not is_instance_valid(c) or not is_instance_valid(spot_node):
		return
	c.walk(PackedVector3Array())
	c.face_point = spot_node.position
	c.remove_meta(&"resting")
	GATHER_WORK.start(c, tool_id, spot_node, p, secs)
	# D1089 (the owner: "the helper's gathering doesn't show the animation the player's does"): the tool's picture comes
	# down on the spot, the spot shaking, as when the player clears it, again and again while he works
	var worked: float = 0.0
	while worked < secs and is_instance_valid(spot_node) and is_instance_valid(c) and place() == p:
		if not icon.is_empty():
			_tool_work(spot_node, icon)
		await get_tree().create_timer(minf(2.4, secs - worked)).timeout
		worked += 2.4
	if worked < secs:
		await get_tree().create_timer(secs - worked).timeout
const GATHER_WORK: GDScript = preload("res://src/world/characters/gather_work.gd")  # (D1059; by path: a new class)


## The forest's gatherers on contract, as characters: brought in when they start, sent away when the contract ends; one
## resting stands by the forest's entrance.
func _show_forest_crew(p: PlaceBase) -> void:
	for who: Variant in _forest_crew.keys():
		var c0: MarketCharacter = _forest_crew[who]
		if is_instance_valid(c0) and c0.get_parent() != p:  # (D1058: made in another place: made again here)
			c0.queue_free()
			_forest_crew.erase(who)
			continue
		var st0: String = GatherHelper.status(game, String(who)) if game.staff.has(String(who)) else "gone"
		if String((game.staff.get(String(who), {}) as Dictionary).get("job", "")) != "gather" or st0 in ["contract_over", "no_contract", "gone"]:
			if is_instance_valid(c0):
				c0.queue_free()
			_forest_crew.erase(who)
	for who: Variant in game.staff:
		var id: String = String(who)
		if String((game.staff[who] as Dictionary).get("job", "")) != "gather" or _forest_crew.has(id):
			continue
		if GatherHelper.status(game, id) in ["contract_over", "no_contract"]:
			continue
		var path: String = "res://data/characters/%s.tres" % GameState.staff_base(id)
		var data := load(path) as CastCharacterData if ResourceLoader.exists(path) else null
		if data == null or data.model == null:
			continue
		var c := MarketCharacter.new()
		c.name = "Crew_" + id.replace("#", "_")
		c.model_scene = data.model
		c.colour_texture = data.colour_texture
		c.lighting = p.lighting
		c.walk_speed = data.walk_speed_m_s
		c.pace = HELPER_PACE
		c.pause_seconds = 0.0
		c.still_face = data.still_face
		var sd: StaffData = game.staff_type(id) as StaffData
		var k: float = FarmLife.size_of(sd)
		c.shadow_size = 0.42 * data.height_m * k
		var shift: String = sd.shift if sd != null else "all"  # (D527: day staff by day, night spirits by night)
		c.shown = MarketCharacter.Shown.DAY if shift == "day" else (MarketCharacter.Shown.NIGHT if shift == "night" else MarketCharacter.Shown.ALWAYS)
		if sd != null and sd.shift == "night":  # (a night spirit floats, bigger, as on the farm)
			c.float_height = FarmLife.NIGHT_FLOAT
			c.model_scale = k
			c.spirit_motion = true
		c.position = _crew_rest(p, _forest_crew.size())
		p.add_child(c)
		if not data.effects.is_empty():
			c.add_child(SpiritEffects.from_data(data))
		var plate: RarityPlate = GameState.staff_plate(game, id, data.height_m * (k if sd != null and sd.shift == "night" else 1.0))
		if plate != null:
			c.add_child(plate)
		_forest_crew[id] = c
	for who: Variant in _forest_crew:  # (resting: back by the entrance, idle)
		var c1: MarketCharacter = _forest_crew[who]
		if is_instance_valid(c1) and GatherHelper.status(game, String(who)) == "resting" and c1.state != &"walk" \
				and not c1.has_meta(&"resting") and not _crew_busy.has(String(who)):
			c1.set_meta(&"resting", true)
			c1.stop_action()
			c1.walk(_crew_way(p, c1.position, _crew_rest(p, _forest_crew.keys().find(who))))
		elif is_instance_valid(c1) and c1.has_meta(&"resting") and c1.action == &"" \
				and Vector2(c1.position.x, c1.position.z).distance_to(Vector2(_crew_rest(p, _forest_crew.keys().find(who)).x, _crew_rest(p, _forest_crew.keys().find(who)).z)) < 0.8:
			# (D1060: there at the entrance, he stops and sits on the ground for his rest)
			c1.walk(PackedVector3Array())
			c1.face_point = c1.position + Vector3(0, 0, 1)
			c1.play_action(&"sit_ground" if c1.player != null and c1.player.has_animation(&"sit_ground") else &"sit")
		elif is_instance_valid(c1) and not c1.has_meta(&"resting") and c1.action in [&"sit", &"sit_ground"]:
			c1.stop_action()  # (rest over: up again)
		elif is_instance_valid(c1) and GatherHelper.status(game, String(who)) != "resting":
			c1.remove_meta(&"resting")


## Where a gatherer rests: by the forest's entrance, side by side.
func _crew_rest(p: PlaceBase, n: int) -> Vector3:
	var g: Vector3 = p.layout.gate_point if p.layout != null else Vector3.ZERO
	var at := Vector3(g.x - 2.0 + n * 1.4, 0.0, g.z - 4.0)
	at.y = p.terrain.height(at.x, at.z) if p.terrain != null else 0.0
	return at


## A walk over the forest's ground: points every 2 m at the ground's height (no floating over a rise or sinking in a dip).
func _crew_way(p: PlaceBase, from: Vector3, to: Vector3) -> PackedVector3Array:
	var way := PackedVector3Array()
	var steps: int = maxi(1, int(Vector2(to.x - from.x, to.z - from.z).length() / 2.0))
	for i: int in range(1, steps + 1):
		var q: Vector3 = from.lerp(to, float(i) / steps)
		q.y = p.terrain.height(q.x, q.z) if p.terrain != null else q.y
		way.append(q)
	return way


## He walks to the spot he cleared (to its camera side) and works at it a moment (his "special": swinging his tool).
func _crew_to(p: PlaceBase, who: String, spot_node: Node3D, tool_id: String = "") -> void:
	var spot: Vector3 = spot_node.position
	_show_forest_crew(p)
	var c: MarketCharacter = _forest_crew.get(who) as MarketCharacter
	if c == null or not is_instance_valid(c):
		return
	var cam: Camera3D = p.get_viewport().get_camera_3d() if p.is_inside_tree() else null
	var side := Vector3(c.position.x - spot.x, 0, c.position.z - spot.z).normalized()
	if cam != null:
		var cl: Vector3 = p.to_local(cam.global_position)
		side = Vector3(cl.x - spot.x, 0, cl.z - spot.z).normalized()
	# (D1059: beside the spot, across the camera's view, so he is seen side-on working it, not from behind)
	var across: Vector3 = side.cross(Vector3.UP).normalized()
	if across.dot(Vector3(c.position.x - spot.x, 0, c.position.z - spot.z)) < 0.0:
		across = -across
	var stand: Vector3 = spot + (across * 0.9 + side * 0.45).normalized() * 1.7  # (D1060: out from under a canopy)
	c.stop_action()
	c.remove_meta(&"resting")
	c.walk(_crew_way(p, c.position, stand))
	c.face_point = spot
	if not tool_id.is_empty():
		var t := get_tree().create_timer(0.4)
		t.timeout.connect(func() -> void: _crew_work(p, c, spot_node, tool_id))


## D1059 (the owner: "the animations: chopping the trees, digging the rock…"): there, he works the spot with its own
## tool (GatherWork: the saw, pickaxe, shovel, sickle or basket in his hand, used the way it is), for the clearing's time.
func _crew_work(p: PlaceBase, c: MarketCharacter, spot_node: Node3D, tool_id: String) -> void:
	if not is_instance_valid(c) or not is_instance_valid(spot_node):
		return
	if c.state == &"walk":  # (still on his way: look again soon)
		get_tree().create_timer(0.4).timeout.connect(func() -> void: _crew_work(p, c, spot_node, tool_id))
		return
	c.face_point = spot_node.position
	GATHER_WORK.start(c, tool_id, spot_node, p, 9.0)


## D808: on a gatherer's card: his allowance (typed in; coins move between the purse and it), what tools cost, his
## contract's time left (or Renew) and whether he works or rests.
func _gatherer_rows(w: CatalogWindow, who: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.add_child(_plain(tr("Allowance for tools"), 10, Color(UiPanel.TEXT, 0.8)))
	var have: int = GatherHelper.allowance(game, who)
	var amount := SpinBox.new()
	amount.min_value = 0
	amount.max_value = mini(GatherHelper.ALLOWANCE_MOST, have + game.coins)
	amount.step = 10
	amount.value = have
	amount.get_line_edit().focus_mode = Control.FOCUS_ALL
	amount.select_all_on_focus = true
	amount.custom_minimum_size = Vector2(120, 30)
	amount.tooltip_text = tr("Coins set aside for this helper to buy tools when the storehouse has none; what is left comes back if you let them go")
	var sending: Array = [false]
	var send := func(v: float) -> void:
		if sending[0] or int(v) == GatherHelper.allowance(game, who):
			return
		sending[0] = true
		var r: BackendResult = await ask(&"set_allowance", {"who": who, "coins": int(v)})
		sending[0] = false
		if r.accepted:
			_gatherer_told.erase(who)
			_sound(&"coin")
		_refresh_window()
	amount.get_line_edit().text_submitted.connect(func(_t: String) -> void:
		amount.apply()
		send.call(amount.value))
	amount.get_line_edit().focus_exited.connect(func() -> void:
		amount.apply()
		send.call(amount.value))
	row.add_child(amount)
	row.add_child(Icons.amount("coin", Money.t("%d銭") % have, 20.0))
	for add: int in [100, 500]:
		var plus_sign: String = "+%d" % add
		var b: Button = UiStyle.button(plus_sign, 10)
		b.disabled = game.coins < add
		var more: int = add
		b.pressed.connect(func() -> void: send.call(float(GatherHelper.allowance(game, who) + more)))
		row.add_child(b)
	w.row(row)
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override(&"separation", 18)
	var st: String = GatherHelper.status(game, who)
	var on_job: bool = String((game.staff[who] as Dictionary).get("job", "")) == "gather"
	# (D1062: no contract of his own to renew: paid by the day like every helper (the wage and fee rows above); only
	# whether he works or rests)
	if on_job:
		facts.add_child(Icons.amount("moon" if st == "resting" else "day", tr("Resting: back in %s") % _time(GatherHelper.rest_left(game, who))
			if st == "resting" else tr("Working (2 h on, 30 min rest)"), 22.0))
	w.row(facts)
	w.note(tr("A tree takes about %d s, a rock %d s; faster with their level and the Gathering skills.") % [
		GatherHelper.seconds_for(game, who, _a_find("tree")), GatherHelper.seconds_for(game, who, _a_find("rock"))])


func _a_find(group: String) -> ForestFindData:
	for f: ForestFindData in MarketRules.forest_finds("forest"):
		if String(f.group) == group:
			return f
	return MarketRules.forest_finds("forest")[0]


## D808: his one-day contract is over (it doesn't renew itself): a card and a notification, Renew on the card.
## D1067 (the owner: "remove this card: the gathering contract renews itself like the other farm helpers'"): no card,
## no line; kept as a no-op for older callers.
func _gatherer_ended(_who: String) -> void:
	pass


var _hold: Dictionary = {}   # {area, index, carry (swings not sent yet), sent_t}
## D1070 (the owner: "the percentage circle keeps appearing and disappearing: it should go only 2 s after no clicking or
## holding; when hovering it appears too"; "clicking a tree or a rock shows the clearing animation"):
const RING_KEEP: float = 2.0
var _ring_until: float = 0.0
var _strike_at: float = 0.0


## The ring over the object under the mouse (its progress so far), and hidden RING_KEEP after the last swing.
func _mountain_ring_tick() -> void:
	var p := place() as MountainBase
	if p == null:
		_mtn_snap_place = null
		return
	if _mtn_snap_place != p:  # (D1075: arrived: its photo for the town hall's map, a moment later)
		_mtn_snap_place = p
		var here: MountainBase = p
		get_tree().create_timer(1.5).timeout.connect(func() -> void: _snap_mountain(here))
	var mv := p.get_node_or_null("MountainClear") as MountainView
	if mv == null:
		return
	var now_s: float = Time.get_ticks_msec() / 1000.0
	if _hold.is_empty() and held.is_empty():
		var point: Vector3 = p.ground_point(get_viewport().get_mouse_position())
		var mh: Array = mv.hit(point) if point != Vector3.INF else []
		if not mh.is_empty() and String(mh[0]) == "object" and MountainClear.is_open(game, int(mh[1])) \
				and not MountainClear.is_cleared(game, int(mh[1]), int(mh[2])):
			var need: int = MountainClear.swings_of(int(mh[1]), int(mh[2]))
			mv.show_progress(int(mh[1]), int(mh[2]), float(MountainClear.hits(game, int(mh[1]), int(mh[2]))) / maxf(1.0, need), false)
			_ring_until = maxf(_ring_until, now_s + 0.15)
	if _hold.is_empty() and now_s > _ring_until:
		mv.hide_progress()


## D1089 (the owner: "clearing the mountain should show the same animation as the forest"): a click plays the
## forest's whole stroke of the tool (_tool_work: three blows, the object shaking); one at a time on an object, the held
## swings' single strokes between.
func _mountain_tool_work(mv: MountainView, area: int, index: int) -> void:
	var node: Node3D = mv._nodes.get("o:%d:%d" % [area, index]) as Node3D
	if node == null or not is_instance_valid(node) or node.has_meta(&"tool_working"):
		_tool_strike(mv, area, index)
		return
	var o: Dictionary = MountainClear.objects(area)[index]
	node.set_meta(&"tool_working", true)
	_strike_at = Time.get_ticks_msec() / 1000.0 + 0.9  # (no single strokes over it)
	await _tool_work(node, String(MountainClear.KINDS[String(o.kind)].tool))
	if is_instance_valid(node):
		node.remove_meta(&"tool_working")


## One stroke of the object's tool on it (its picture brought down once, the object shaking), at most 4 a second.
func _tool_strike(mv: MountainView, area: int, index: int) -> void:
	var now_s: float = Time.get_ticks_msec() / 1000.0
	if now_s < _strike_at + 0.3 or UiMotion.is_reduced():
		return
	_strike_at = now_s
	var node: Node3D = mv._nodes.get("o:%d:%d" % [area, index]) as Node3D
	if node == null or not is_instance_valid(node):
		return
	var o: Dictionary = MountainClear.objects(area)[index]
	var sp := Sprite3D.new()
	sp.texture = Icons.best(String(MountainClear.KINDS[String(o.kind)].tool))
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.no_depth_test = true
	sp.render_priority = 11
	sp.pixel_size = 0.0065  # (D1073: as the forest's tool at work, _tool_work: its size, its stroke, the knock)
	mv.add_child(sp)
	var top: float = _top_of(node) * node.scale.y
	var high: Vector3 = node.position + Vector3(0.6, top * 0.5 + 1.2, 0.3)
	var hit: Vector3 = node.position + Vector3(0.2, top * 0.35 + 0.3, 0.3)
	sp.position = high
	var t := sp.create_tween()
	t.tween_property(sp, ^"position", hit, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: _shake(node))
	t.tween_property(sp, ^"position", high, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(sp.queue_free)
var _hold_busy: bool = false


func _mountain_view() -> MountainView:
	var p := place() as MountainBase
	if p == null or p.terrain == null:
		return null
	var mv := p.get_node_or_null("MountainClear") as MountainView
	if mv == null:
		mv = MountainView.new()
		mv.name = "MountainClear"
		mv.place = p
		mv.game = game
		p.add_child(mv)
	mv.sync()
	return mv


## The press on an object of an open area, with its tool: the swings start (and go on while it is held).
func _mountain_press(at: Vector2) -> bool:
	var p := place() as MountainBase
	if p == null:
		return false
	var point: Vector3 = p.ground_point(at)
	var mv := _mountain_view()
	var mh: Array = mv.hit(point) if mv != null and point != Vector3.INF else []
	if mh.is_empty() or String(mh[0]) != "object" or not MountainClear.is_open(game, int(mh[1])):
		return false
	var o: Dictionary = MountainClear.objects(int(mh[1]))[int(mh[2])]
	if int(game.farm_items.get(String(MountainClear.KINDS[String(o.kind)].tool), 0)) <= 0:
		return false  # (the release explains what it takes)
	# D875 (the owner: "click count in the mountain": each click is one swing): the press itself is a swing at once
	# (holding goes on swinging, about 5 a second); quick clicks on the same object add up, none lost
	if not _hold.is_empty() and int(_hold.area) == int(mh[1]) and int(_hold.index) == int(mh[2]):
		_hold.carry = float(_hold.carry) + 1.0
	else:
		_hold = {"area": int(mh[1]), "index": int(mh[2]), "carry": 1.0, "sent_t": 0.0}
	_sound(&"knock")
	_mountain_tool_work(mv, int(mh[1]), int(mh[2]))  # (D1089: the forest's animation)
	_ring_until = Time.get_ticks_msec() / 1000.0 + RING_KEEP
	return true


func _mountain_click(p: PlaceBase, mv: MountainView, mh: Array) -> void:
	match String(mh[0]):
		"object":
			var area: int = int(mh[1])
			var index: int = int(mh[2])
			if not MountainClear.is_open(game, area):
				_mountain_area_card(p, area)
				return
			var o: Dictionary = MountainClear.objects(area)[index]
			var tool: String = String(MountainClear.KINDS[String(o.kind)].tool)
			if int(game.farm_items.get(tool, 0)) <= 0:
				_need_tool(tool)  # (D788)
				return
			_hold = {"area": area, "index": index, "carry": 0.0, "sent_t": 0.0}
			_sound(&"knock")
			_mountain_tool_work(mv, area, index)  # (D1089: the forest's animation)
			_ring_until = Time.get_ticks_msec() / 1000.0 + RING_KEEP
		"chest":
			var r: BackendResult = await ask(&"mountain_chest", {"area": int(mh[1])})
			if r.accepted:
				_sound(&"fanfare")
				var card := PackCard.new()
				card.pack = "fine"
				card.subtitle = tr("A chest hidden on the mountain")
				card.coins = int(r.data.coins)
				card.kokoro = int(r.data.kokoro)
				card.items = r.data.items
				await _show_overlay(card, card.closed)
			mv.sync()
		"animal":
			var r2: BackendResult = await ask(&"mountain_catch", {"area": int(mh[1])})
			if r2.accepted:
				_sound(&"chime")
				hud.toast(tr("Caught! +%d %s") % [int(r2.data.count), Icons.name_of(String(r2.data.item))])
			mv.sync()
		"sign":
			_mountain_area_card(p, int(mh[1]))


## While the player holds on an object: about 5 swings a second, sent a few at a time; let go, it stops. Cleared:
## its finds, the chest under it, the area done.
func _mountain_hold_tick(delta: float) -> void:
	_mountain_ring_tick()  # (D1070: the ring on hover, and kept 2 s after the last swing)
	if _hold.is_empty():
		return
	var mv := (place().get_node_or_null("MountainClear") as MountainView) if place() is MountainBase else null
	var area: int = int(_hold.area)
	var index: int = int(_hold.index)
	var holding: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and mv != null
	_hold.carry = float(_hold.carry) + (delta * MountainClear.SWINGS_A_SECOND if holding else 0.0)
	_hold.sent_t = float(_hold.sent_t) + delta
	var need: int = MountainClear.swings_of(area, index)
	if mv != null:
		mv.show_progress(area, index, float(MountainClear.hits(game, area, index) + int(_hold.carry)) / maxf(1.0, need))
		_ring_until = Time.get_ticks_msec() / 1000.0 + RING_KEEP
	if (_hold.sent_t >= 0.4 or not holding) and int(_hold.carry) > 0 and not _hold_busy:
		var n: int = int(_hold.carry)
		_hold.carry = float(_hold.carry) - n
		_hold.sent_t = 0.0
		_hold_busy = true
		var r: BackendResult = await Backend.submit(BackendRequest.new(&"mountain_swing", {"area": area, "index": index, "swings": n}))
		_hold_busy = false
		if not r.accepted:
			if r.error == &"needs_tool":  # (D804: its tool used up mid-swing: the buying card)
				_need_tool(String(MountainClear.KINDS[String(MountainClear.objects(area)[index].kind)].tool))
			else:
				hud.toast(_reason(r.error))
			_hold = {}
			if mv != null:
				mv.hide_progress()
			return
		_sound(&"knock")
		if mv != null:  # (D1070: the tool comes down on it)
			_tool_strike(mv, area, index)
		if mv != null and not (r.data.get("bits", {}) as Dictionary).is_empty():  # (D1073: bits as it gives way)
			var bnode: Node3D = mv._nodes.get("o:%d:%d" % [area, index]) as Node3D
			var bat: Vector3 = (bnode.position if bnode != null else Vector3.ZERO) + Vector3(0, 1.4, 0)
			var mp := place() as PlaceBase
			for bit: Variant in r.data.bits:
				mp.float_pop(bat, String(bit), "+%d" % int(r.data.bits[bit]))
				notify("find", "%s ×%d" % [Icons.name_of(String(bit)), int(r.data.bits[bit])], _to_storehouse(String(bit)), "", String(bit))  # (D1087)
				_fly_from(mp, bat, String(bit), "storehouse", int(r.data.bits[bit]))
		if bool(r.data.cleared):
			_mountain_cleared(r.data, mv)
			_hold = {}
			return
	if not holding and int(_hold.get("carry", 0.0)) <= 0:
		_hold = {}  # (D1070: the ring stays RING_KEEP seconds more: _mountain_ring_tick hides it)


func _mountain_cleared(data: Dictionary, mv: MountainView) -> void:
	_sound(&"pop")
	if mv != null:
		mv.hide_progress()
		mv.sync()
	for k: Variant in data.get("got", {}):  # (D1087: each find told as the forest's are, not a passing line)
		notify("find", "%s ×%d" % [Icons.name_of(String(k)), int(data.got[k])], _to_storehouse(String(k)), "", String(k))
	if bool(data.get("chest", false)):
		var chest_area: int = int(data.get("area", -1))
		notify("ship", tr("A chest was hidden under it!"), func() -> void:  # (D792; D811: an arrow over the chest)
			await _arrive(&"mountain")
			var chest_view := _mountain_view()
			if chest_view != null:
				_point_world(chest_view.node_of("c:%d" % chest_area)))
	if bool(data.get("whole", false)):
		_sound(&"fanfare")
		notify("ship", tr("The whole mountain is cleared!"), func() -> void: places.switch_to(&"mountain"))
	elif bool(data.get("area_done", false)):
		_sound(&"fanfare")
		notify("ship", tr("This area of the mountain is cleared: its gathering spots are out, and the next area can be opened."), func() -> void:
			places.switch_to(&"market")
			open_town_hall(1))  # (D792: the permits)


## A closed area: what opening it takes (a Mountain permit, the Town level), Open, or the town hall for a permit.
func _mountain_area_card(p: PlaceBase, area: int) -> void:
	var r: Rect2 = MountainClear.area_rect(area)
	var at := Vector3(r.get_center().x, (p.terrain.height(r.get_center().x, r.get_center().y) if p.terrain != null else 0.0) + 2.5, r.get_center().y)
	hud.bubble.open(at, p.camera, func(b: ActionBubble) -> void:
		b.header("land", tr("A new area of the mountain"))
		var ok_area: bool = MountainClear.openable(game).has(area)
		var lv: int = MountainClear.level_for_next(game)
		var permits: int = game.count(&"mountain_permit")
		b.wish("mountain_permit", permits, 1, [["star", tr("Level %d") % lv]])
		if not ok_area:  # (D1070: beside one cleared to the end: every tree, rock, plant, clay, and its animal caught)
			b.text(tr("Clear the area beside it first: every tree, rock and plant, and catch its animal."))
		b.action("land", tr("Open"), func() -> void:
			var res: BackendResult = await ask(&"mountain_open", {"area": area})
			if res.accepted:
				_sound(&"fanfare")
				hud.toast(tr("A new area of the mountain is open: clear it!"))
				_mountain_view(), ok_area and permits >= 1 and game.level >= lv, "", &"primary")
		b.action("catalog_town_hall", tr("Town hall"), func() -> void:
			places.switch_to(&"market")
			open_town_hall(1)))


func _wilds_click(p: PlaceBase, wv: WildsView, kind: String, id: String) -> void:
	var n: Node3D = wv.node_of(id)
	var at: Vector3 = (n.global_position if n != null else Vector3.ZERO) + Vector3(0, 1.2, 0)
	match kind:
		"forage":
			var r: BackendResult = await ask(&"wilds_pick", {"id": id})
			if r.accepted:
				_sound(&"fanfare" if bool(r.data.rare) else &"harvest")
				p.float_pop(at, String(r.data.item), "+%d" % int(r.data.count))
				_fly_from(p, at, String(r.data.item), "storehouse", int(r.data.count))
				if bool(r.data.rare):
					hud.toast(tr("A rare find: %s!") % _thing_name(String(r.data.item)))
		"dig":
			if MarketRules.tool_uses(game, "tool_shovel") <= 0:
				_need_tool("tool_shovel")  # (D804, the owner's screenshot: a passing line before)
				return
			var r2: BackendResult = await ask(&"wilds_dig", {"id": id})
			if r2.accepted:
				_sound(&"pop")
				p.float_pop(at, String(r2.data.item), "+%d" % int(r2.data.count))
				_fly_from(p, at, String(r2.data.item), "storehouse", int(r2.data.count))
				if bool(r2.data.rare):
					_sound(&"fanfare")
					hud.toast(tr("You dug up %s!") % _thing_name(String(r2.data.item)))
		"chest":
			var r3: BackendResult = await ask(&"wilds_chest", {})
			if r3.accepted:
				_sound(&"fanfare")
				p.float_pop(at, "coin", Money.t("+%d銭") % int(r3.data.coins))
				hud.toast(tr("A hidden chest! %s, %s and more.") % [Money.t("%d銭") % int(r3.data.coins), Money.t("%d心付") % int(r3.data.kokoro)])
				for id2: Variant in (r3.data.items as Dictionary):
					_fly_from(p, at, String(id2), "storehouse", mini(4, int(r3.data.items[id2])))
		"kodama":
			var r4: BackendResult = await ask(&"wilds_kodama", {})
			if r4.accepted:
				wv.farewell(id)  # (D702: it bows and fades away)
				_sound(&"rin")
				p.float_pop(at, String(r4.data.item), "+%d" % int(r4.data.count))
				hud.toast(tr("The kodama bows and leaves you a gift: %s and %s.") % [Money.t("%d心付") % int(r4.data.kokoro), _thing_name(String(r4.data.item))])
	wv.sync()


func _notify_tick() -> void:
	_wilds_tick()  # (D695)
	if TownServices.deed_left(game) == 0 and not _deed_told:  # (D712: the town hall's deed is ready)
		_deed_told = true
		notify("ready", tr("Your land deed is ready at the town hall") + "  ·  " + tr("click to open it"), func() -> void:
			places.switch_to(&"market")
			open_town_hall(), "", "land_deed")
	elif TownServices.deed_left(game) != 0:  # (D1057: told again for the next one)
		_deed_told = false
	if _permit_ready() and not _permit_told:  # (D1057: the Mountain permit too)
		_permit_told = true
		notify("ready", tr("Your Mountain permit is ready at the town hall") + "  ·  " + tr("click to open it"), func() -> void:
			places.switch_to(&"market")
			open_town_hall(1), "", "mountain_permit")
	elif not _permit_ready():
		_permit_told = false
	_water_signs_tick()  # (D619)
	notes.prune(game.now())  # (polish-01 item 11: 24 real minutes, then gone)
	if not game.moved_out.is_empty():  # (D526: a home put back: its people moved out)
		var names: Array = []
		for id: Variant in game.moved_out:
			names.append(_who_name(String(id)))
		game.moved_out.clear()
		notify("resident", tr("%s moved out: their home is gone.") % ", ".join(names), func() -> void:
			places.switch_to(&"market")
			_open_build_shop(MarketBuilder.section_of(BuildPieceData.Category.HOME)))  # (D792: homes to build)
	# polish-01 items 9, 12: crops and goods ready are no notification; the Farm button counts them
	var ready: int = 0
	for key: Variant in game.fields:
		if MarketRules.growth(game, String(key)) >= 1.0:
			ready += 1
	for ws: Variant in game.crafting:
		if String(ws).begins_with(StallKitchen.COOKING):
			continue
		var job: Dictionary = game.crafting[ws]
		if int(job.get("start", 0)) + int(job.get("seconds", 0)) <= game.now():
			ready += 1
	for id: String in MarketRules.ANIMALS:
		var list: Array = MarketRules.pen(game, id)
		for i: int in list.size():
			if MarketRules.animal_state(game, id, i) == "ready":
				ready += 1
	if places != null and places.switch_ui != null:
		places.switch_ui.set_farm_ready(ready)
		hud.set_map_badge(ready)  # (D493: on the bottom bar's Map)
	# (D802; D953: the books' and achievements' dots counted again after something happened, at most every 2 s, else
	# every 15 s: every book's pages were made again each second, ~17 ms)
	var now_s: float = Time.get_ticks_msec() / 1000.0
	if (_menu_dirty and now_s - _menu_at >= 2.0) or now_s - _menu_at >= 15.0:
		_menu_dirty = false
		_menu_at = now_s
		hud.set_menu_waiting(_menu_waiting())
	var prio_n: int = game.on_sale.size() + game.helpers_first.size()  # (D902: the Priority button's green dot)
	var seen_ws: Dictionary = {}
	for ws: Variant in game.crafting.keys() + game.queues.keys():
		if seen_ws.has(ws):
			continue
		seen_ws[ws] = true
		for j: Variant in MarketRules._jobs(game, String(ws)):
			if bool((j as Dictionary).get("priority", false)):
				prio_n += 1
	hud.set_priority_dot(prio_n)
	_ready_notes()  # (D629)
	if MarketRules.challenges_open(game) and (hud.view == "challenges" or (game.story_seen.has(-1) and _chapter_goals_left() == 0)):
		_show_day_orders()  # (D671: its time left, its progress)
	for o: Variant in game.taken:
		var order: Dictionary = o
		var left: int = int(order.ends) - game.now()
		var id: String = str(order.get("id", ""))
		# (D667: a taken order that can't be delivered now and won't come by itself: told once, with why, so the player
		# knows what to do; again only if it changes)
		if not order.has("staff") and left > 60:
			var short: String = order_short_reason(order)
			# (D727, the owner: "why does it keep sending this notification?": the reason's countdown changed each second
			# and each change was told again; and a good being made comes by itself: nothing to tell. Told once a reason,
			# its numbers aside)
			var gist: String = _no_digits(short)
			if short.is_empty() or _order_coming(order):
				_short_told.erase(id)
			elif String(_short_told.get(id, "")) != gist and _no_keeper_for(order):
				_short_told[id] = gist
				var fix: Dictionary = _first_fix(order)  # (D703: what to get, its picture; a click goes there)
				notify("order_short", tr("%s's order can't be delivered yet") % _who_name(String(order.get("who", ""))) + ":  " + short,
					fix.go, "", "portrait:" + String(order.get("who", "")), String(fix.icon))
		if left > 0 and left <= 60 and not _warned_orders.has(id) and not order.has("staff"):
			_warned_orders[id] = true
			var why: String = order_short_reason(order)  # (D667: what is missing, and what to do about it)
			notify("order_expiring", tr("%s's order runs out in a minute") % _who_name(String(order.get("who", ""))) + ("  ·  " + why if not why.is_empty() else ""), open_orders, "",
				"portrait:" + String(order.get("who", "")))
	# polish-01 item 9: a stall that sold out while the market is open (told once until it is restocked)
	var market := places.places.get(&"market") as MarketBase if places != null else null
	if market != null and market.layout != null and game.market_open_at > 0:
		for slot: BuildingSlot in market.layout.buildings:
			if not slot.in_menu:
				continue
			var key: String = String(slot.id)
			var empty: bool = game.stock_total(slot.id) <= 0
			# (D473: its seller sees to it: no notification; D653: only while that seller is on their shift)
			var staffed: bool = not game.sellers_at(key).is_empty()
			if empty and _stocked.has(key) and not _out_told.has(key) and not staffed:
				_out_told[key] = true
				# (D600, the owner: "show which stall, so the player clicks it and it opens to fill the stock"): one note a
				# stall, its name and picture, never merged; a click opens its Setup
				var kind_t: TownBuildingData = game.lot_type(slot.id)
				var why: String = _cover_why("off" if not game.sellers_at(key, true).is_empty() else "")
				notify("out_of_stock", tr("%s is out of stock: click to fill it") % String(_place_names().get(key, tr(slot.display_name))) + why,
					func() -> void: open_store(market, slot, stall_tab("setup")), "", ("town_" + String(kind_t.id)) if kind_t != null else "")
			elif not empty:
				_stocked[key] = true
				_out_told.erase(key)


var _stocked: Dictionary = {}   # store -> true once it had goods (so an empty new stall isn't "out of stock")
var _out_told: Dictionary = {}  # store -> true while its "out of stock" is told


## The bell's list: every notification, newest first (tap one to go there), and their settings.
func open_notifications() -> void:
	guide("notifications")
	var w := CatalogWindow.new()
	w.title = tr("Notifications")
	w.tabs = [["bell", tr("Notifications"), _notifications_tab], ["settings", tr("Settings"), _notification_settings]]
	open_window(w)


## Polish-01 items 10, 37: a scrolling list, newest first: each note's picture, words, how long ago, a dot while
## unread; Read all and Delete all on top. Tapping one marks it read and goes there.
func _notifications_tab(w: CatalogWindow) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 10)
	head.add_child(_plain(tr("%d unread") % notes.unread(), 11, Color("ffd27a") if notes.unread() > 0 else UiPanel.TEXT))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var read_all: Button = UiStyle.button(tr("Read all"), 11)
	read_all.disabled = notes.unread() == 0
	read_all.pressed.connect(func() -> void:
		notes.mark_all_read()
		hud.set_unread(0))
	head.add_child(read_all)
	var delete_all: Button = UiStyle.button(tr("Delete all"), 11)
	UiStyle.kind(delete_all, &"cancel")
	delete_all.disabled = notes.list.is_empty()
	delete_all.pressed.connect(func() -> void:
		notes.delete_all()
		hud.set_unread(0))
	head.add_child(delete_all)
	w.row(head)
	if notes.list.is_empty():
		w.note(tr("Nothing new. Tips, rare finds, stalls out of stock and ships are told here; they clear themselves after a game day."))
		return
	for n: Dictionary in notes.list:
		w.row(_note_row(n))


## Polish-02 #22: a note's picture: the person's face when it is about someone ("portrait:<id>"), else its kind's
## filled picture in the new art (never a line icon).
const NOTE_PICTURES: Dictionary = {"tip": "kokorozuke", "order_expiring": "clock", "ship": "orders",
	"out_of_stock": "shop", "rare_find": "seed_bag", "lost_item": "lost_pouch", "achievement": "star", "resident": "home",
	"story": "goals"}


static func note_picture(icon: String, type: String, size: float = 44.0) -> Control:
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(size, size)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon.begins_with("portrait:"):
		var face := "res://assets/textures/portraits/%s.png" % icon.trim_prefix("portrait:")
		if ResourceLoader.exists(face):
			pic.texture = load(face) as Texture2D
			pic.name = "Portrait"
			return pic
	var art: Texture2D = Icons.get_icon(icon)  # (a full-art picture of its own: a tier badge, an item…)
	if art == null:
		art = Icons.get_icon(String(NOTE_PICTURES.get(type, "goals")))
	pic.texture = art
	return pic


func _note_row(note: Dictionary) -> Control:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(0, 52)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = String(note.text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var unread: bool = not bool(note.read)
	var dot: Label = _plain("●" if unread else " ", 10, Color("ffd27a"))
	dot.custom_minimum_size = Vector2(14, 0)
	dot.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(dot)
	row.add_child(note_picture(String(note.icon), String(note.type)))
	if not String(note.get("icon2", "")).is_empty():  # (D598: who, then what: a customer's face and the thing they left)
		row.add_child(note_picture(String(note.icon2), String(note.type)))
	var words: Label = _plain(String(note.text), 11, UiPanel.TEXT if unread else Color(UiPanel.TEXT, 0.6))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(words)
	var ago: int = maxi(0, game.now() - int(note.at))
	var when: Label = _plain(tr("just now") if ago < 60 else (_time(ago) + " " + tr("ago")), 9, Color(UiPanel.TEXT, 0.55))
	when.custom_minimum_size = Vector2(90, 0)
	when.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	when.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(when)
	b.pressed.connect(func() -> void:
		close_window()
		notes.open(note)
		hud.set_unread(notes.unread()))
	return b


func _notification_settings(w: CatalogWindow) -> void:
	var dnd: bool = notes.dnd()
	w.card("eye_off" if dnd else "bell", tr("Do not disturb"), tr("On") if dnd else tr("Off"), true, func() -> void:
		notes.set_dnd(not notes.dnd()), Color("ff9a8a") if dnd else Color("8fd694"))
	var os_on: bool = notes.os_alerts()
	w.card("ship", tr("Alert me in the background (ships, stalls out of stock)"), tr("On") if os_on else tr("Off"), true, func() -> void:
		notes.set_os_alerts(not notes.os_alerts()), Color("8fd694") if os_on else Color("ffd27a"))
	for type: String in Notifications.TYPES:
		var on: bool = notes.is_on(type)
		var t: String = type
		w.card(String(Notifications.TYPES[type][0]), tr(String(Notifications.TYPES[type][1])), tr("On") if on else tr("Off"), true,
			func() -> void: notes.set_on(t, not notes.is_on(t)), Color("8fd694") if on else Color("ff9a8a"))


## D247: scenes set up for tools/overnight_shots.sh (pictures of the overnight list's items). Debug only.
func overnight_shot(name: String) -> void:
	for n: Node in find_children("*", "CanvasLayer", true, false):  # (polish-04: a card left by the shot before goes)
		if n is LevelUpCard or n is TradeCard:
			n.queue_free()
	close_window()
	if name in ["g3_skills", "g3_stats"]:  # (polish-03 #24: the skill tree and every stat)
		game.level = 9
		game.skills = ["farming_1", "farming_1", "farming_1", "farming_2", "farming_b", "market_1"]
		open_town()
		_window.show_tab(1 if name == "g3_skills" else 2)
		if name == "g3_skills":  # (D409: the tree full screen, a skill hovered: its card)
			open_skill_tree()
			Later.after(self, 1.0).connect(func() -> void:
				var view: SkillTreeView = _skill_screen.view()
				for sk: SkillData in view.skills:
					if sk.grid.y == 1 and String(sk.branch) == "farming":
						view._show_card(sk)
						break)
		return
	if name.begins_with("f3_"):  # (polish-03 #17–21: the new buildings and plants on the farm)
		_content_shot(name)
		return
	if name.begins_with("b3_") or name.begins_with("b5_"):  # (polish-03 #4–11: the shared build mode)
		_build_shot(name)
		return
	if name.begins_with("rush_card"):  # (polish-03 #2: the day's extras card, today's special and rush hour; rush_card_<lang>)
		places.switch_to(&"market")
		var lang: String = name.trim_prefix("rush_card").trim_prefix("_")
		TranslationServer.set_locale(lang if not lang.is_empty() else "en")
		game.today["special"] = "rice"
		Later.after(self, 1.0).connect(func() -> void:
			var m := places.places[&"market"] as MarketBase
			m.set_hour(12.0)
			_extras_tick())
		return
	match name:
		"notifications":
			places.switch_to(&"market")
			notify("tip", Money.t(tr("%s left you %d心付")) % [tr("Hana"), 2], null, Money.t(tr("%d心付 today")), "portrait:c01_hana")
			notify("out_of_stock", tr("%s is out of stock") % tr("Sweets stall"), null)
			hud.set_unread(notes.unread())
			game.guides_seen.append("notifications")
			open_notifications()
		"plate":
			places.switch_to(&"market")
			var m: MarketBase = places.places.get(&"market") as MarketBase
			for i: int in 600:
				await get_tree().process_frame
				m = places.places.get(&"market") as MarketBase
				if m != null and m.visitors != null and not m.visitors.walking.is_empty():
					break
			if m != null and m.visitors != null and not m.visitors.walking.is_empty():
				var c: MarketCharacter = m.visitors.walking.keys()[0]
				for k: int in 30:
					m.camera.target_position = c.global_position
					m.camera.target_zoom = 0.0
					await get_tree().process_frame
				for pl: Node in c.get_children():
					if pl is RarityPlate:
						print("SHOT plate text ", (pl as RarityPlate).label.text, " font ", (pl as RarityPlate).label.font_size,
							" scale ", c.scale, " ", (pl as RarityPlate).global_transform.basis.get_scale())
		"stall_recipes":
			places.switch_to(&"market")
			game.level = 8
			for id: String in ["noodle_dough", "soy_sauce", "egg", "aburaage", "miso", "kabocha", "shijimi"]:
				game.add_item(StringName(id), 12)
			Later.after(self, 1.0).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				var pick := BuildingSlot.new()  # (the picture only, in a test save: a noodle shop's window)
				pick.id = &"shot_noodle"
				pick.display_name = "Noodle shop"
				pick.in_menu = true
				game.lots["shot_noodle"] = "noodle"
				open_store(m, pick, stall_tab("setup")))
		"seasonal":
			places.switch_to(&"farm")
			var crops: Array[String] = ["bamboo_shoot", "sakura_leaf", "edamame", "cucumber", "eggplant", "watermelon", "chestnut",
				"matsutake", "napa_cabbage", "yuzu", "black_soybean", "white_strawberry", "purple_carrot", "ancient_tea"]
			Later.after(self, 1.0).connect(func() -> void:
				var f: PlaceBase = places.places[&"farm"]
				var n: int = 0
				for i: int in f.layout.pieces.size():
					if f.layout.pieces[i].kind == PlacePiece.Kind.FIELD and n < crops.size():
						game.fields[field_key(i)] = {"crop": crops[n], "planted_at": game.now() - 99999}
						game.set_tilled(field_key(i), true)
						if n == 0:
							f.camera.target_position = f.piece_nodes[i].position + Vector3(2.5, 0, 1.5)
						n += 1
				if f.has_method("set_hour"):
					f.set_hour(11.0)
				f.camera.target_zoom = 0.12)
		"market_night":
			places.switch_to(&"market")
			Later.after(self, 1.0).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				m.set_hour(21.5)
				if m.lake_lamps != null and not m.lake_lamps.lamps.is_empty():
					print("SHOT lamps ", m.lake_lamps.lamps.size())
					m.camera.target_position = m.lake_lamps.lamps[m.lake_lamps.lamps.size() / 2].global_position)
		"npc_card":
			places.switch_to(&"market")
			Later.after(self, 1.0).connect(func() -> void:
				game.hearts["c05_genzo"] = 4
				open_npc_card("c05_genzo"))
		"home_card":
			places.switch_to(&"market")
			Later.after(self, 1.0).connect(func() -> void:
				open_npc_card("c01_hana", true))
		"l3_world_map", "l3_map_card", "l3_map_locked":  # (the owner, 12 Dec: the list of places, no map)
			close_window()
			places.switch_to(&"farm")
			game.level = 1 if name == "l3_map_locked" else 6
			Later.after(self, 1.5).connect(func() -> void:
				places.open_world_map())
		"l3_mountain", "l3_mountain_close":  # (polish-03 #39: the Mountain's first floor)
			close_window()
			game.level = 6
			places.switch_to(&"mountain")
			Later.after(self, 2.0).connect(func() -> void:
				var mt: PlaceBase = places.places[&"mountain"]
				if name == "l3_mountain_close":
					for i: int in mt.layout.pieces.size():
						if MarketRules.group_of(mt.layout.pieces[i]) == "serow" and mt.layout.pieces[i].kind == PlacePiece.Kind.GATHER:
							mt.camera.target_position = mt.layout.pieces[i].position
							mt.camera.target_zoom = 0.05
							break
				else:
					mt.camera.target_zoom = 0.7)
		"k3_book_animals", "k3_book_decor", "k3_book_rare":  # (polish-03 #37: the book's new sections)
			places.switch_to(&"farm")
			game.animals_bought["duck_house"] = 2
			game.animals_bought["chicken_coop"] = 4
			game.record(&"find_hare_a")
			game.record(&"place_decor_lantern_post", 3)
			game.house_rooms["_items"] = [{"id": "h1", "piece": "andon", "x": -2.0, "z": -2.0, "turn": 0, "paid": 0}]
			game.house_rooms["_v2"] = true
			for pg: Dictionary in Books.pages(game, "rare").slice(0, 4):
				game.met[String(pg.id)] = 2
			var tab: int = (1 if MARKET_EXTRAS else 0) + Books.ORDER.find({"k3_book_animals": "animals", "k3_book_decor": "decor", "k3_book_rare": "rare"}[name])
			Later.after(self, 2.5).connect(func() -> void:
				hud.close_popups()
				for card: Node in get_children():  # (the level card the shot's achievements raised)
					if card is CanvasLayer and card.has_method("close"):
						card.call("close")
				open_books(tab))
		"f4_ship", "f4_temple", "f4_market_far":  # (polish-04 #25–27: the luxury ship, the temple's bridge, the market ×2)
			places.switch_to(&"market")
			Later.after(self, 2.0).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				m.set_hour(10.5)
				m.camera.target_position = {"f4_ship": Vector3(80, 0, 44), "f4_temple": Vector3(18, 0, -70), "f4_market_far": Vector3(12, 0, -28)}[name]
				m.camera.target_zoom = {"f4_ship": 0.75, "f4_temple": 0.35, "f4_market_far": 1.0}[name]
				for uid: Variant in m.world.grid.pieces:
					var pid: StringName = (m.world.grid.pieces[uid].data as BuildPieceData).id
					if pid in [&"ruin_temple_gate", &"arched_bridge", &"ruin_temple"] and m.world.nodes.has(uid):
						var n3: Node3D = m.world.nodes[uid]
						var box := AABB()
						for mi: Node in n3.find_children("*", "MeshInstance3D", true, false):
							var b3: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
							box = b3 if box.size == Vector3.ZERO else box.merge(b3)
						print("SHOT piece ", pid, " at ", m.world.grid.pieces[uid].at, " node ", n3.global_position, " box centre ", box.get_center()))
		"f4_guard":  # (polish-04 #31: the Lost & Found desk with two things to return)
			places.switch_to(&"market")
			for it: String in ["fan", "comb"]:
				game.lost_items.append({"id": "shot_" + it, "owner": "c01_hana" if it == "fan" else "c02_kenta", "item": it, "x": 0.0, "z": 0.0,
					"at": game.now() - 400, "carried": true})
			game.lost_returned = [{"item": "letter", "owner": "c05_genzo", "at": game.now() - 900, "found": game.now() - 1200}]
			Later.after(self, 1.0).connect(func() -> void: open_bansho())
		"f4_unowned":  # (polish-04 #28: land not bought yet: the small card with Open land office)
			places.switch_to(&"market")
			Later.after(self, 2.0).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				m.camera.target_position = Vector3(-74, 0, -20)
				m.camera.target_zoom = 0.4
				Later.after(self, 1.5).connect(func() -> void: open_unowned(m, "west_wood", Vector3(-74, 0, -20))))
		"f4_forest_store":  # (polish-04 #29: the store by the woods' way in)
			places.switch_to(&"forest")
			Later.after(self, 2.0).connect(func() -> void:
				var f: PlaceBase = places.places[&"forest"]
				f.camera.target_position = Vector3(7.5, 0, 30)
				f.camera.target_zoom = 0.25)
		"j3_market_far", "j3_market_west", "j3_market_north":  # (polish-03 #25: the market ×3, its new land)
			places.switch_to(&"market")
			Later.after(self, 2.0).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				m.set_hour(11.0)
				m.camera.target_position = {"j3_market_far": Vector3(12, 0, -48), "j3_market_west": Vector3(-74, 0, -40),
					"j3_market_north": Vector3(10, 0, -112)}[name]
				m.camera.target_zoom = 1.0 if name == "j3_market_far" else 0.6)
		"j3_land_office":  # (polish-03 #27: the redesigned map, plots for rent at level 6)
			places.switch_to(&"market")
			game.level = 6
			game.guides_seen.append("land_office")
			_office_pick = "east_town"
			Later.after(self, 1.0).connect(func() -> void: open_land_office(places.places[&"market"]))
		"j3_office_building":  # (polish-03 #27: the land office, a real building by the main street)
			places.switch_to(&"market")
			Later.after(self, 2.0).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				m.set_hour(10.0)
				for uid: Variant in m.world.grid.pieces:
					if (m.world.grid.pieces[uid].data as BuildPieceData).id == &"land_office":
						m.camera.target_position = (m.world.nodes[uid] as Node3D).global_position
						m.camera.target_zoom = 0.12
						m.camera.turn(-1)
						print("SHOT office at ", (m.world.nodes[uid] as Node3D).global_position))
		"land_office":
			places.switch_to(&"market")
			game.guides_seen.append("land_office")
			Later.after(self, 1.0).connect(func() -> void: open_land_office(places.places[&"market"]))
		"lost_item":
			places.switch_to(&"market")
			Later.after(self, 1.0).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				var at: Vector3 = m.camera.target_position + Vector3(1.5, 0, 1.0)
				game.lost_items.append({"id": "lost_shot", "owner": "c01_hana", "item": "fan", "x": at.x, "z": at.z, "at": game.now(), "carried": false})
				_show_lost(m)
				m.camera.target_zoom = 0.15
				Later.after(self, 1.0).connect(func() -> void:  # (the mouse on its picture: it lights up)
					var pic := (_lost_nodes["lost_shot"] as Node3D).get_node("Pic") as Sprite3D
					_mouse = m.camera.get_viewport().get_camera_3d().unproject_position(pic.global_position)
					print("SHOT lost under mouse: ", _lost_under(_mouse)))
				)
		"ships":
			places.switch_to(&"market")
			game.waters_open = ["river", "lake", "sea"]
			Later.after(self, 1.0).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				for ship: String in Ships.SCHEDULE:
					_show_ship(m, ship, {"docked": true})
					var n: Node3D = _ship_nodes.get(ship)
					if n != null:
						n.position = _ship_spots[ship]
						n.visible = true
				var berth: Vector3 = _ship_spots.get("cargo", Vector3.ZERO)
				var stall := (load("res://assets/models/world/boat_stall_a.glb") as PackedScene).instantiate() as Node3D
				m.add_child(stall)
				ToonMaterials.apply(stall)
				stall.position = berth + Vector3(-10, LookDev.WATER_LEVEL + 0.25, 4)
				m.camera.target_position = berth + Vector3(-4, 0, -4)
				m.camera.target_zoom = 0.3
				m.set_hour(12.0)
				print("SHOT berths ", _ship_spots))
		"boats":  # (polish-02 #36: the fishing boats home at the port, the sea's life round them)
			places.switch_to(&"market")
			game.waters_open = ["river", "lake", "sea"]
			await get_tree().create_timer(1.5).timeout
			var bm: MarketBase = places.places[&"market"]
			_show_boats(bm)
			for k: int in 2:
				var n: Node3D = _boat_nodes.get("boat%d" % k)
				if n != null:
					n.position = bm.harbour.moorings[k] + Vector3(0, LookDev.WATER_LEVEL, 0)
					n.visible = true
			bm.camera.target_position = bm.harbour.moorings[0].lerp(bm.harbour.moorings[1], 0.5)
			bm.camera.target_zoom = 0.35
			bm.set_hour(10.0)
		"j3_gate", "j3_gate_far":  # (polish-03 #26: the way in by the gate and the bridge, at night)
			places.switch_to(&"market")
			Later.after(self, 2.0).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				m.set_hour(20.5)
				for uid: Variant in m.world.grid.pieces:
					if (m.world.grid.pieces[uid].data as BuildPieceData).id == &"ruin_gate":
						var at: Vector3 = (m.world.nodes[uid] as Node3D).global_position
						m.camera.target_position = at + (Vector3(-6, 0, 2) if name == "j3_gate" else Vector3(-12, 0, -4))
						m.camera.target_zoom = 0.18 if name == "j3_gate" else 0.4
						print("SHOT gate at ", at))
		"i3_house", "i3_house_dark", "i3_house_new":  # (polish-03 #29: the bigger house, its rooms, the lights)
			places.switch_to(&"farm")
			game.level = 12
			var put: Array = [["kamado", -7.5, -6.4], ["kome_bitsu", -9.3, -6.5], ["chabudai", -7.5, -3.0], ["kakejiku", -3.5, -6.9],
				["kotatsu", -0.5, -3.0], ["zabuton", -0.5, -1.8], ["andon", -4.5, -1.5], ["hashira_dokei", 0.5, -6.8], ["tea_set", 3.0, -4.0],
				["go_ban", 2.0, -6.4], ["ikebana", 5.0, -6.6], ["chochin", 4.9, -1.5], ["bookshelf", 7.0, -6.7], ["fuzukue", 8.0, -4.0],
				["shamisen", 9.5, -6.7], ["bonsai", 9.4, -2.0], ["maneki_neko", -9.5, 0.0], ["kingyo_bachi", -7.0, 0.0], ["futon", -3.5, 2.5],
				["tansu", -4.5, -0.6], ["shokudai", -1.5, 4.5], ["hotaru_kago", -5.5, 4.5], ["ofuro", 0.75, 2.0], ["byobu", 4.5, -0.8],
				["kimono_rack", 4.5, 4.5], ["cat_bed", 8.0, 2.0], ["furin", 9.5, 4.5]]
			var items: Array = []
			for k: int in put.size():
				items.append({"id": "s%d" % k, "piece": String(put[k][0]), "x": float(put[k][1]), "z": float(put[k][2]), "turn": 0, "paid": 0})
			game.house_rooms = {"_items": items if name != "i3_house_new" else items.slice(0, 7), "_next": 99, "_v2": true,
				"_level": 1 if name == "i3_house_new" else 4, "_lights": name != "i3_house_dark"}
			if _interior != null and is_instance_valid(_interior):
				_interior.close()
				_interior = null
			if places.places[&"farm"].has_method("set_hour"):
				places.places[&"farm"].set_hour(10.0 if name == "i3_house_new" else 21.5)
			Later.after(self, 1.0).connect(func() -> void:
				open_farmhouse(places.places[&"farm"]))
		"farmhouse":
			places.switch_to(&"farm")
			game.house_rooms = {"living": {"0": "kakejiku", "1": "ikebana", "3": "zabuton", "4": "kotatsu", "5": "cat_bed"},
				"kitchen": {"0": "kamado", "4": "chabudai"}, "bedroom": {"0": "tansu", "4": "futon"}, "bathroom": {"4": "ofuro"}}
			game.guides_seen.append("farmhouse")
			Later.after(self, 1.0).connect(func() -> void:
				open_farmhouse(places.places[&"farm"])
				await get_tree().create_timer(0.5).timeout
				if _interior != null:  # (polish-02 #2: a tansu in hand over the bedroom, its footprint showing)
					_interior.start_build()
					_interior._take("tansu", "")
					_interior._mouse = _interior._camera.unproject_position(_interior._root.global_position + Vector3(5.0, 0, -3.5))
					_interior._follow())
		"g4_house_room", "g4_house_build":  # (polish-04 #24: the room with Build and Lights; the interior build mode)
			places.switch_to(&"farm")
			game.level = 8
			game.guides_seen.append("farmhouse")
			Later.after(self, 1.0).connect(func() -> void:
				open_farmhouse(places.places[&"farm"])
				await get_tree().create_timer(0.6).timeout
				if name == "g4_house_build" and _interior != null:
					_interior.start_build()
					await _interior._set_look("living", "floor", "wood_honey")
					await _interior._set_look("living", "wall", "plaster_ochre")
					await _interior._set_look("bedroom", "wall", "indigo_cloth"))
		"farmhouse_back":
			places.switch_to(&"farm")
			game.guides_seen.append("farmhouse")
			Later.after(self, 1.0).connect(func() -> void:
				open_farmhouse(places.places[&"farm"])
				_interior._turn(170.0))
		"sale_bar":
			places.switch_to(&"market")
			Later.after(self, 6.0).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				var best: String = ""
				for store: Variant in m.visitors.queues:
					if best.is_empty() or m.visitors.line_length(String(store)) > m.visitors.line_length(best):
						best = String(store)
				if not best.is_empty():
					m.camera.target_position = (m.building_nodes[StringName(best)] as Node3D).global_position
					m.camera.target_zoom = 0.25
					print("SHOT sale bar at ", best, " line ", m.visitors.line_length(best))
				for k: int in 12:
					await get_tree().create_timer(0.5).timeout
					var line: Array = []
					for store: Variant in m.visitors.queues:
						if m.visitors.line_length(String(store)) > 0:
							line.append("%s:%d@%.2f" % [store, m.visitors.line_length(String(store)), m.visitors.sale_progress(String(store))])
					print("SHOT progress ", " ".join(line)))
		"workshop":
			places.switch_to(&"farm")
			var fw := places.places.get(&"farm") as PlaceBase
			for i: int in 60:
				if fw != null and fw.layout != null and not fw.building_nodes.is_empty():
					break
				await get_tree().process_frame
				fw = places.places.get(&"farm") as PlaceBase
			game.guides_seen.append("workshop")
			game.add_item(&"rice", 40)
			for i: int in 4:
				await ask(&"craft", {"workshop": "sweets_kitchen", "recipe": "mochi"})
			for slot: BuildingSlot in fw.layout.buildings:
				if slot.id == &"sweets_kitchen":
					open_workshop(fw, slot)
		"guide":
			places.switch_to(&"market")
			game.guides_seen.erase("lost_item")
			guide("lost_item")
		"tree_hover":
			places.switch_to(&"farm")
			var ft := places.places.get(&"farm") as PlaceBase
			for i: int in 90:
				await get_tree().process_frame
			ft = places.places.get(&"farm") as PlaceBase
			var tree_id: String = String(game.tree_types.keys()[0])
			game.saplings[tree_id] = 3
			game.level = maxi(game.level, 10)
			hold("sapling:" + tree_id)
			for at: Vector3 in [Vector3(4, 0, 12), Vector3(-6, 0, 14), Vector3(10, 0, 6), Vector3(0, 0, 18)]:
				await _plant_free(ft, at)
				if not _tree_nodes(ft).is_empty():
					break
			empty_hands()
			await get_tree().create_timer(0.5).timeout
			var trees: Dictionary = _tree_nodes(ft)
			var target: Node3D = null
			if not trees.is_empty():
				target = trees.values()[0]
			else:
				for i: int in ft.layout.pieces.size():
					if ft.layout.pieces[i].kind == PlacePiece.Kind.ORCHARD and ft.piece_nodes[i] != null:
						target = ft.piece_nodes[i]
						break
			if target != null:
				ft.camera.target_position = target.global_position
				ft.camera.target_zoom = 0.1
				await get_tree().create_timer(0.6).timeout
				_set_glow(target, true)
				print("SHOT tree hover on ", target.name)
		"paddies":
			places.switch_to(&"farm")
			var fp := places.places.get(&"farm") as PlaceBase
			for i: int in 60:
				await get_tree().process_frame
			fp = places.places.get(&"farm") as PlaceBase
			MarketRules.grant_land(game, 0, 8)
			_refresh_land(fp)
			for at: Vector2 in [Vector2(10.85, -2.25), Vector2(10.85, -7.95), Vector2(2.15, -2.25), Vector2(2.15, -7.95), Vector2(5.05, -9.85), Vector2(7.95, -11.75), Vector2(5.05, -0.35)]:
				print("SHOT paddy spot ", at, " ground ", fp.walk_height(at.x, at.y), " wet ", fp.crosses_water(at + Vector2(-1.3, -0.85), at + Vector2(1.3, 0.85)))
			fp.camera.target_position = Vector3(8.0, 0, -5.0)
			fp.camera.target_zoom = 0.15
		"foot_farm":  # (the owner: "the footprint is too large": a bench in hand among the trees)
			places.switch_to(&"farm")
			game.guides_seen.append("build_farm")
			game.decor_owned["res://assets/models/world/bench_wood_a.glb"] = 2
			Later.after(self, 1.2).connect(func() -> void:
				var f := places.places[&"farm"] as PlaceBase
				if f.has_method("set_hour"):
					f.set_hour(11.0)
				f.camera.target_position = Vector3(31.5, 0, -15.5)
				f.camera.target_zoom = 0.16
				build.toggle()
				for e: Dictionary in catalog.entries:
					if String(e.get("model", "")).ends_with("bench_wood_a.glb"):
						build.start_placing(e)
						break
				get_viewport().warp_mouse(get_viewport().get_visible_rect().size / 2.0))
		"build_farm":
			places.switch_to(&"farm")
			game.guides_seen.append("build_farm")
			game.decor_owned["res://assets/models/world/bench_wood_a.glb"] = 2
			Later.after(self, 1.2).connect(func() -> void:
				build.toggle()
				build.open_place())
		"home_people":  # (polish-02 #21: a home's people with their faces)
			places.switch_to(&"market")
			game.lots["zz_test_home"] = "home_machiya_a"
			game.residents = ["c01_hana", "c04_fumi"]
			Later.after(self, 1.2).connect(func() -> void:
				var slot := BuildingSlot.new()
				slot.id = &"zz_test_home"
				slot.level = 1
				slot.set_meta(&"type", game.town_types.get(&"home_machiya_a"))
				open_home_info(slot))
		"land_sale":  # (polish-02 #24: the land sale window, opened from a plot)
			places.switch_to(&"farm")
			game.coins = 3000
			Later.after(self, 1.2).connect(func() -> void: open_land_sale(false, 18))
		"helper_work", "helper_card":  # (polish-02 #29/#30: a hired helper walks to a ripe field and harvests it; their card)
			places.switch_to(&"farm")
			game.level = 8
			game.coins = 5000
			await get_tree().create_timer(1.2).timeout
			var hf := places.places[&"farm"] as FarmBase
			if hf.has_method("set_hour"):
				hf.set_hour(11.0)
			await Backend.submit(BackendRequest.new(&"hire_staff", {"who": "f01_hiro"}))
			await Backend.submit(BackendRequest.new(&"assign_staff", {"who": "f01_hiro", "job": "fields"}))
			var fi: int = -1
			for i: int in hf.layout.pieces.size():
				if hf.layout.pieces[i].kind == PlacePiece.Kind.FIELD and MarketRules.plot_open(game, field_ordinal(hf, i)):
					fi = i
					break
			if fi >= 0:
				game.set_tilled(field_key(fi), true)
				game.fields[field_key(fi)] = {"crop": "daikon", "planted_at": game.now() - 100000}
				hf.camera.target_position = hf.piece_nodes[fi].position + Vector3(1.5, 0, 1.5)
				hf.camera.target_zoom = 0.0
			hf.life.refresh_staff()
			var hiro: MarketCharacter = hf.life.helpers.get("f01_hiro") as MarketCharacter
			if hiro != null and fi >= 0:
				hiro.position = hf.piece_nodes[fi].position + Vector3(4.0, 0, 3.0)
			for k: int in 6:  # (the camera follows them)
				await get_tree().create_timer(1.5).timeout
				if hiro != null and is_instance_valid(hiro):
					hf.camera.target_position = hiro.position
			if name == "helper_card":
				open_helper_info("f01_hiro")
		"decor_info":  # (polish-02 #42: a piece's details with its model turning)
			places.switch_to(&"market")
			game.level = 20
			Later.after(self, 1.2).connect(func() -> void: open_info("build:rest_pavilion"))
		"weather_tips":  # (polish-02 #39: what customers need in this weather)
			places.switch_to(&"market")
			get_tree().create_timer(1.2).timeout.connect(open_weather_tips)
		"today_tasks":  # (polish-02 #10/#11: 15–30 tasks, Claim all)
			places.switch_to(&"farm")
			game.level = 6
			game.daily = {}
			Later.after(self, 1.2).connect(func() -> void:
				var qs: Array = DailyQuests.draw(game).quests
				for k: int in mini(4, qs.size()):
					game.record(StringName(qs[k].kind), int(qs[k].target))
				open_today())
		"orders_tabs":  # (polish-02 #23: the orders window, its sections as tabs)
			places.switch_to(&"farm")
			game.add_item(&"rice", 20)
			Later.after(self, 1.2).connect(func() -> void:
				var rng := RandomNumberGenerator.new()
				rng.seed = 3
				for k: int in 2:
					var o: Dictionary = OrderRules.make_board_order(game, rng)
					if not o.is_empty():
						game.orders.append(o)
				open_orders(2))
		"hud_menus":  # (polish-02 #17, #18: the burger's menu and the dock unfolded)
			places.switch_to(&"market")
			Later.after(self, 1.5).connect(func() -> void:
				hud._burger_card.visible = true
				hud._dock_card.visible = true)
		"markers":  # (polish-02 #48: the number tucked on its icon: a stall's size and a person's half size)
			places.switch_to(&"market")
			Later.after(self, 2.5).connect(func() -> void:
				var m := places.places[&"market"] as MarketBase
				if m.has_method("set_hour"):
					m.set_hour(11.0)
				var at: Vector3 = m.camera.target_position
				m.camera.target_zoom = 0.08
				for k: int in 2:
					var n := Node3D.new()
					m.add_child(n)
					n.global_position = at + Vector3(-1.5 + 3.0 * k, 0.0, 0.0)
					_marker(n, "shop" if k == 0 else "orders", 2.0, "0" if k == 0 else "3", k == 0, true)
					if k == 1:
						_half_marker(n))
		"grass_base", "grass_farm":  # (polish-02 #6: the grass right up to what stands on it)
			places.switch_to(&"market" if name == "grass_base" else &"farm")
			Later.after(self, 2.0).connect(func() -> void:
				var pl := places.places[&"market" if name == "grass_base" else &"farm"] as PlaceBase
				if pl.has_method("set_hour"):
					pl.set_hour(11.0)
				var focus := Vector3.ZERO
				if name == "grass_base":
					for slot: BuildingSlot in pl.layout.buildings:
						if slot.in_menu and pl.building_nodes.has(slot.id):
							focus = (pl.building_nodes[slot.id] as Node3D).global_position
							break
				else:
					for i: int in pl.layout.pieces.size():
						var pc: PlacePiece = pl.layout.pieces[i]
						if pc.model != null and pc.model.resource_path.ends_with("farm_well.glb") and i < pl.piece_nodes.size():
							focus = pl.piece_nodes[i].global_position
				pl.camera.target_position = focus
				pl.camera.target_zoom = 0.07)
		"water_light", "water_light_off":  # (item 39: lanterns on a bridge paint their light on the water at night)
			for gid: String in ["night"]:
				game.guides_seen.append(gid)
			places.switch_to(&"market")
			game.coins = 5000
			game.level = 20
			Later.after(self, 1.5).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				var grid: MarketGrid = game.rules.market_grid()
				var placed: int = 0
				var focus := Vector3.ZERO
				for uid: Variant in grid.pieces:
					var bp: Dictionary = grid.pieces[uid]
					if not (bp.data as BuildPieceData).bridge:
						continue
					for c: Vector2i in (bp.data as BuildPieceData).footprint(bp.at, bp.turn):
						if placed >= 2 or grid.kind(c) not in ["shallow", "deep"]:
							continue
						var r: BackendResult = await ask(&"place_piece", {"id": "decor_lantern_post", "x": c.x, "z": c.y, "turn": 0, "confirmed": true})
						if r.accepted:
							placed += 1
							var cc: Vector2 = grid.center(c)
							focus = Vector3(cc.x, 0, cc.y)
					if placed >= 2:
						break
				m.world.sync()
				print("SHOT water_light lanterns ", placed, " streaks ", m.world._reflections.size())
				if not m.world._reflections.is_empty():
					focus = m.world._reflections[0].get_meta(&"base", m.world._reflections[0].global_position)
				if name == "water_light_off":
					for card: MeshInstance3D in m.world._reflections:
						card.visible = false
				if m.has_method("set_hour"):
					m.set_hour(21.5)
				m.camera.target_position = Vector3(focus.x, 0, focus.z)
				m.camera.target_zoom = 0.08)
		"sits_on":
			places.switch_to(&"market")
			game.coins = 5000
			game.level = 20
			Later.after(self, 1.5).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				var grid: MarketGrid = game.rules.market_grid()
				var centre: Vector2i = grid.cell_of(m.camera.target_position)
				for r: int in 14:
					for dy: int in range(-r, r + 1):
						for dx: int in range(-r, r + 1):
							var at: Vector2i = centre + Vector2i(dx, dy)
							if grid.check(MarketGrid.piece_data(&"decor_koi_pond_a"), at, 0) == &"":
								var pond: BackendResult = await ask(&"place_piece", {"id": "decor_koi_pond_a", "x": at.x, "z": at.y, "turn": 0, "confirmed": true})
								if pond.accepted:
									var lamp: BackendResult = await ask(&"place_piece", {"id": "decor_lantern_post", "x": at.x, "z": at.y, "turn": 0, "confirmed": true})
									print("SHOT pond at ", at, " lantern ", lamp.accepted, " ", lamp.error)
									m.world.sync()
									m.camera.target_position = m.world.grid.piece_center(MarketGrid.piece_data(&"decor_koi_pond_a"), at, 0)
									m.camera.target_zoom = 0.05
									return)
		"hug":  # (polish-02 #1: stalls side by side, no gap; the next one held beside them)
			places.switch_to(&"market")
			game.coins = 20000
			game.level = 20
			await get_tree().create_timer(1.5).timeout
			var hm: MarketBase = places.places[&"market"]
			if hm.has_method("set_hour"):
				hm.set_hour(11.0)
			var hg: MarketGrid = game.rules.market_grid()
			var stall: BuildPieceData = MarketGrid.piece_data(&"goldfish_stall")
			var near: Vector2i = hg.cell_of(hm.camera.target_position)
			var best: Vector2i = Vector2i(-1, -1)
			var best_turn: int = 0
			var best_d: int = 1 << 30
			for c: Variant in hg.connected():  # (a straight bit of path with free land beside it: north of it, or west)
				var cell: Vector2i = c
				for t: int in [0, 3]:
					var along: Vector2i = Vector2i(1, 0) if t == 0 else Vector2i(0, 1)
					var back: Vector2i = Vector2i(0, -1) if t == 0 else Vector2i(-1, 0)
					var ok: bool = true
					for k: int in 4:
						var pc: Vector2i = cell + along * k
						ok = ok and hg.walkable(pc)
						for b: int in [1, 2]:
							ok = ok and not hg.taken(pc + back * b) and hg.owned_cell(pc + back * b) and hg.kind(pc + back * b) == "land"
					var dist: int = absi(cell.x - near.x) + absi(cell.y - near.y)
					if ok and dist < best_d:
						best_d = dist
						best = cell
						best_turn = t
			if best.x >= 0:
				var hs: Vector2i = stall.hsize(best_turn)
				var step: Vector2i = Vector2i(hs.x, 0) if best_turn == 0 else Vector2i(0, hs.y)
				var first: Vector2i = Vector2i(best.x * 2, best.y * 2 - hs.y) if best_turn == 0 else Vector2i(best.x * 2 - hs.x, best.y * 2)
				for k: int in 2:
					var aq: Array = MarketGrid.at_q(first + step * k)
					await ask(&"place_piece", {"id": "goldfish_stall", "x": aq[0].x, "z": aq[0].y, "turn": best_turn, "q": aq[1], "confirmed": true})
				hm.world.sync()
				var third: Array = MarketGrid.at_q(first + step * 2)
				var mid: Vector3 = hm.world.grid.piece_center(stall, third[0], best_turn, third[1])
				hm.camera.target_position = mid - Vector3(step.x, 0, step.y) * MarketGrid.HALF
				hm.camera.target_zoom = 0.06
				builder.toggle()
				builder.close_catalogue()
				builder.turn = best_turn
				builder.selected = stall
				builder._make_ghost(stall, false)
				await get_tree().create_timer(0.8).timeout
				var screen: Vector2 = hm.camera.camera.unproject_position(mid) if hm.camera.camera != null else Vector2.ZERO
				get_viewport().warp_mouse(screen)
				builder._mouse = screen
		"quarters":  # (D297: four small things on one market cell)
			places.switch_to(&"market")
			game.coins = 5000
			game.level = 20
			Later.after(self, 1.5).connect(func() -> void:
				var m: MarketBase = places.places[&"market"]
				if m.has_method("set_hour"):
					m.set_hour(11.0)
				var grid: MarketGrid = game.rules.market_grid()
				var centre: Vector2i = grid.cell_of(m.camera.target_position)
				var pot: BuildPieceData = MarketGrid.piece_data(&"decor_pot_plant_a")
				for r: int in 14:
					for dy: int in range(-r, r + 1):
						for dx: int in range(-r, r + 1):
							var at: Vector2i = centre + Vector2i(dx, dy)
							var nxt := at + Vector2i(1, 0)
							var open_round: bool = true
							for oy: int in range(-2, 3):
								for ox: int in range(-2, 4):
									open_round = open_round and not grid.taken(at + Vector2i(ox, oy))
							if open_round and grid.check(pot, at, 0, "", 0) == &"" and grid.check(pot, nxt, 0, "", 0) == &"":
								for q: int in 4:
									await ask(&"place_piece", {"id": ["decor_pot_plant_a", "decor_lantern_post", "decor_pot_plant_b", "decor_stone_lantern_small_a"][q],
										"x": at.x, "z": at.y, "turn": 0, "q": q, "confirmed": true})
								m.world.sync()
								m.camera.target_position = m.world.grid.piece_center(pot, at, 0) + Vector3(1.0, 0, 0)
								m.camera.target_zoom = 0.07
								builder.toggle()
								builder.close_catalogue()
								builder.selected = MarketGrid.piece_data(&"decor_bench_wood")
								builder._make_ghost(builder.selected, false)
								await get_tree().create_timer(0.6).timeout
								var spot: Vector2 = grid.quarter_center(nxt, 1)
								var screen: Vector2 = m.camera.camera.unproject_position(Vector3(spot.x, 0.2, spot.y)) if m.camera.camera != null else Vector2.ZERO
								get_viewport().warp_mouse(screen)
								builder._mouse = screen
								return)
		"pen":
			places.switch_to(&"farm")
			game.farm_built["chicken_coop"] = true
			game.coins = 2000
			Later.after(self, 1.2).connect(func() -> void:
				var fp := places.places.get(&"farm") as PlaceBase
				for slot: BuildingSlot in fp.layout.buildings:
					if slot.id == &"chicken_coop":
						open_pen(fp, slot)
						_window.show_tab(1))
		"staff":
			places.switch_to(&"market")
			var sid: String = String(game.staff_types.keys()[0])
			game.staff[sid] = {"job": "", "level": 1, "xp": 0}
			Later.after(self, 1.0).connect(func() -> void:
				open_staff()
				await get_tree().create_timer(0.6).timeout
				for ob: Node in get_tree().root.find_children("*", "OptionButton", true, false):
					(ob as OptionButton).show_popup()
					break)
		"info":
			places.switch_to(&"farm")
			game.guides_seen.append("farm_store")
			Later.after(self, 1.2).connect(func() -> void:
				open_farm_store(0)
				open_info("mochi"))
		"confirm":
			places.switch_to(&"farm")
			game.add_item(&"daikon", 6)
			Later.after(self, 1.0).connect(func() -> void: ask(&"sell_goods", {"item": "daikon", "count": 4}))
		"forest":
			game.guides_seen.append("forest")
			places.switch_to(&"forest")
			Later.after(self, 1.0).connect(func() -> void:
				var fp := places.places[&"forest"] as PlaceBase
				if fp.has_method("set_hour"):
					fp.set_hour(10.5)
				fp.camera.target_position = Vector3(0.0, 0, 2.0)
				fp.camera.target_zoom = 0.62)
		"river", "river_b":  # (polish-02 #37: the canal's natural banks)
			places.switch_to(&"market")
			await get_tree().create_timer(1.5).timeout
			var rm := places.places[&"market"] as MarketBase
			if rm.has_method("set_hour"):
				rm.set_hour(11.0)
			rm.camera.target_position = Vector3(40.0, 0, -22.0) if name == "river" else Vector3(-12.0, 0, -64.0)
			rm.camera.target_zoom = 0.28
		"forest_finds":  # (polish-02 #31: an old tree with its animal shown over it, close)
			game.guides_seen.append("forest")
			places.switch_to(&"forest")
			await get_tree().create_timer(1.5).timeout
			var ff := places.places[&"forest"] as PlaceBase
			if ff.has_method("set_hour"):
				ff.set_hour(10.5)
			_show_orchard(ff)
			for i: int in ff.layout.pieces.size():
				var piece: PlacePiece = ff.layout.pieces[i]
				var find: ForestFindData = MarketRules.forest_find(game, gather_key(i, &"forest")) if piece.kind == PlacePiece.Kind.GATHER else null
				if find != null and find.group == &"critter" and find.tier >= RarityTier.Tier.UNCOMMON:
					ff.camera.target_position = ff.piece_nodes[i].position
					ff.camera.target_zoom = 0.1
					break
		"fishermen":  # (polish-01 item 30: Old Tetsu and Sota fishing)
			places.switch_to(&"market")
			Later.after(self, 2.5).connect(func() -> void:
				var m := places.places[&"market"] as MarketBase
				if m.has_method("set_hour"):
					m.set_hour(11.0)
				_show_fishers(m)
				var c := _fishers.get("fisher_lake") as Node3D
				if c != null:
					m.camera.target_position = c.position
					m.camera.target_zoom = 0.1)
		"tool_shop_farm":
			places.switch_to(&"farm")
			Later.after(self, 1.0).connect(func() -> void:
				var f := places.places[&"farm"] as PlaceBase
				if f.has_method("set_hour"):
					f.set_hour(11.0)
				f.camera.target_position = Vector3(31.0, 0, -16.0)
				f.camera.target_zoom = 0.3)
		"tool_shop":
			places.switch_to(&"farm")
			game.guides_seen.append("tool_shop")
			Later.after(self, 1.2).connect(func() -> void: open_tool_shop())
		"farm_store":
			places.switch_to(&"farm")
			game.guides_seen.append("farm_store")
			Later.after(self, 1.2).connect(func() -> void: open_farm_store(0))
		"town":
			places.switch_to(&"market")
			open_town()
		"i4_gallery", "i4_gallery_wild":  # (polish-04 #22: every animal side by side, alive)
			places.switch_to(&"farm")
			Later.after(self, 1.5).connect(func() -> void:
				var fb: PlaceBase = places.places[&"farm"]
				var ids: Array = ["a02_cow", "a07_goat", "a08_sheep", "a03_shiba", "a04_cat", "a01_chicken", "a05_duck", "a09_rabbit", "a06_heron"] \
					if name == "i4_gallery" else ["deer_a", "fox_a", "tanuki_a", "macaque_a", "boar_piglet_a", "white_hare_a", "squirrel_a", "bug_swallowtail_a", "bug_beetle_a"]
				var x: float = -6.0
				for id: String in ids:
					var path: String = ("res://assets/models/animals/%s.glb" % id)
					var scene := load(path) as PackedScene
					if scene == null:
						continue
					var n: Node3D = scene.instantiate()
					fb.add_child(n)
					ToonMaterials.apply(n)
					n.position = Vector3(x, fb.terrain.height(x, 16.0) if fb.terrain != null else 0.0, 16.0)
					if id.begins_with("bug_"):
						n.scale = Vector3.ONE * 5.0
						n.position.y += 0.4
					n.rotation.y = 0.5
					var motion := AnimalMotion.new()
					motion.setup(n)
					n.add_child(motion)
					x += 1.6 if not id in ["a02_cow", "deer_a"] else 2.2
				fb.camera.target_position = Vector3(0.0, 0, 16.0)
				fb.camera.target_zoom = 0.12)
		"i4_ship_night", "i4_ship_day":  # (D413: the pleasure ship's lanterns by night, unlit by day)
			places.switch_to(&"market")
			Later.after(self, 1.5).connect(func() -> void:
				var m: PlaceBase = places.places[&"market"]
				m.set_hour(21.0 if name == "i4_ship_night" else 12.0)
				m.camera.target_position = Vector3(LUXURY_AT.x, 0, LUXURY_AT.y)
				m.camera.target_zoom = 0.6)
		"i4_pens", "i4_cows", "i4_hens", "i4_wild", "i4_bug":  # (polish-04 #22: live realistic animals and bugs)
			if name in ["i4_pens", "i4_cows", "i4_hens"]:
				places.switch_to(&"farm")
				game.level = 12
				for id: String in ["chicken_coop", "cow_barn", "duck_house", "goat_shed", "sheep_fold", "rabbit_hutch"]:
					game.farm_built[id] = true
				Later.after(self, 1.5).connect(func() -> void:
					var fb: FarmBase = places.places[&"farm"] as FarmBase
					if fb.life != null:
						fb.life.refresh_animals()
					var at: Vector3 = (fb.building_nodes.get(&"cow_barn" if name == "i4_cows" else &"chicken_coop") as Node3D).global_position \
						if fb.building_nodes.has(&"cow_barn" if name == "i4_cows" else &"chicken_coop") else Vector3(22, 0, -10)
					fb.camera.target_position = at + Vector3(0, 0, 3.5)
					fb.camera.target_zoom = 0.08
					if fb.has_method("set_hour"):
						fb.set_hour(11.0)
					for card: Node in hud.find_children("*Card*", "", true, false):
						if card is CanvasItem and card.has_method("close"):
							card.call("close")
					var model: String = "a01_chicken.glb" if name == "i4_hens" else "a02_cow.glb"
					var cows: Array = fb.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.scene_file_path.ends_with(model))
					for c: Node in cows:
						var ap: AnimationPlayer = AnimalMotion.player_of(c)
						print("SHOT cow at ", (c as Node3D).global_position, " playing ", str(ap.current_animation) if ap != null else "none")
					if name in ["i4_cows", "i4_hens"] and not cows.is_empty():
						fb.camera.target_position = (cows[0] as Node3D).global_position + (Vector3(1.0, 0, 0.5) if name == "i4_cows" else Vector3(0.4, 0, 0.2))
						fb.camera.target_zoom = 0.03 if name == "i4_cows" else 0.015)
			else:
				places.switch_to(&"forest")
				Later.after(self, 2.0).connect(func() -> void:
					var f: PlaceBase = places.places[&"forest"]
					var want: String = "animal" if name == "i4_wild" else "critter"
					for i: int in f.layout.pieces.size():
						if f.layout.pieces[i].kind == PlacePiece.Kind.GATHER and MarketRules.group_of(f.layout.pieces[i]) == want and f.piece_nodes[i] != null:
							f.camera.target_position = f.piece_nodes[i].global_position
							f.camera.target_zoom = 0.05
							print("SHOT ", want, " at ", f.piece_nodes[i].global_position, " find ", MarketRules.forest_find(game, gather_key(i, f.place_id)).id)
							break)
		"h4_font_maru", "h4_font_kiwi", "h4_font_zen", "h4_lang_ja", "h4_lang_zh_CN", "h4_lang_ko", "h4_lang_ru", "h4_lang_vi", "h4_lang_de":
			# (polish-04 #7: the three looks on the same screens; then the chosen one in the other scripts)
			var lk: String = name.trim_prefix("h4_font_") if name.begins_with("h4_font_") else UiFonts.DEFAULT_LOOK
			var code: String = name.trim_prefix("h4_lang_") if name.begins_with("h4_lang_") else "en"
			GameLanguage.set_language(code, false)
			UiFonts.apply(lk, code)
			places.switch_to(&"market")
			Later.after(self, 1.0).connect(func() -> void:
				hud._burger_card.visible = true
				open_town())
		"a4_menu":  # (polish-04 #5, #33–35: the burger's fixed cells, the dock column, the Map button)
			places.switch_to(&"market")
			Later.after(self, 1.0).connect(func() -> void: hud._burger_card.visible = true)
		"a4_level":  # (polish-04 #36: Got it, and the staff this level opens)
			places.switch_to(&"market")
			_level_card(5)
		"a4_hint":  # (polish-04 #38: the hint at the market for a farm goal: the Map button)
			places.switch_to(&"market")
			get_tree().create_timer(1.0).timeout.connect(show_chapter_hint)
		"a4_hint_farm":
			places.switch_to(&"farm")
			get_tree().create_timer(1.5).timeout.connect(show_chapter_hint)
		"a4_make":  # (polish-04 #3: a job on its place at once)
			places.switch_to(&"farm")
			game.add_item(&"rice", 20)
			Later.after(self, 1.0).connect(func() -> void:
				var fb: PlaceBase = place()
				for id: Variant in fb.building_nodes:
					if not _recipes_for(String(id)).is_empty():
						var slot := BuildingSlot.new()
						slot.id = StringName(String(id))
						slot.display_name = String(id)
						open_workshop(fb, slot)
						var r: RecipeData = _recipes_for(String(id))[0]
						for item: Variant in r.inputs:
							game.add_item(StringName(item), 10)
						_craft(fb, slot, r)
						break)
		"level_card":
			places.switch_to(&"market")
			_level_card(game.level)
		"bubble":
			places.switch_to(&"farm")
			var fb := places.places.get(&"farm") as PlaceBase
			for i: int in 60:
				if fb != null and fb.layout != null and not fb.piece_nodes.is_empty():
					break
				await get_tree().process_frame
				fb = places.places.get(&"farm") as PlaceBase
			for i: int in fb.layout.pieces.size():
				if fb.layout.pieces[i].kind == PlacePiece.Kind.FIELD and fb.piece_nodes[i] != null and game.fields.has(field_key(i)):
					fb.camera.target_position = fb.piece_nodes[i].position
					open_field(fb, i, fb.layout.pieces[i])
					break
		"achievements":
			game.lifetime["harvest"] = 30
			game.achievements.append_array(["first_harvest", "harvest_25", "first_order"])
			get_tree().create_timer(0.6).timeout.connect(open_achievements)
		"news":
			get_tree().create_timer(0.6).timeout.connect(open_news)
		"farm_ground":
			places.switch_to(&"farm")
			var f: PlaceBase = places.places[&"farm"]
			f.camera.target_position = Vector3(16, 0, 2)
			if f.has_method("set_hour"):
				f.set_hour(11.0)
		"bridge_a", "bridge_b", "bridge_c", "bridge_d":
			places.switch_to(&"market")
			var mk := places.places.get(&"market") as MarketBase
			for i: int in 60:
				if mk != null and mk.world != null:
					break
				await get_tree().process_frame
				mk = places.places.get(&"market") as MarketBase
			var bridges: Array[Node3D] = []
			for uid: String in mk.world.grid.pieces:
				var bd: BuildPieceData = mk.world.grid.pieces[uid].data
				if bd != null and bd.bridge and mk.world.nodes.has(uid):
					bridges.append(mk.world.nodes[uid] as Node3D)
			var which: int = ["bridge_a", "bridge_b", "bridge_c", "bridge_d"].find(name)
			if which < bridges.size():
				mk.camera.target_position = bridges[which].global_position
				print("SHOT bridge at ", bridges[which].global_position)
			if mk.has_method("set_hour"):
				mk.set_hour(11.0)
		"farm_plots", "farm_land":
			places.switch_to(&"farm")
			var f2: PlaceBase = places.places.get(&"farm") as PlaceBase
			for i: int in 60:
				if f2 != null and f2.layout != null and not f2.piece_nodes.is_empty():
					break
				await get_tree().process_frame
				f2 = places.places.get(&"farm") as PlaceBase
			_refresh_land(f2)
			if name == "farm_plots":
				f2.camera.target_position = Vector3(-27.0, 0, -5.5)
				f2.camera.target_zoom = 0.05
				if f2.has_method("set_hour"):
					f2.set_hour(11.0)
				return
			var bd: Node3D = f2.get_meta(&"field_board") if f2.has_meta(&"field_board") else null
			print("SHOT board ", str(bd.global_position) if bd != null else "none", " land ", game.farm_land, " paddy ", game.paddy_land)
			f2.camera.target_position = bd.global_position if bd != null else Vector3(-26, 0, -3)
			if f2.has_method("set_hour"):
				f2.set_hour(11.0)


# --- the farm's land boards and extra plots (D252) ----------------------------------------------------------------------

## The two 売地 boards, outside the field's fence and beside the paddies (D252, the owner: "the sign to buy plots stands
## outside the field's fence and buys plots inside it"). Built once; their words follow what is for sale.
func _land_boards(p: PlaceBase) -> void:
	for paddy: bool in [false, true]:
		var key: StringName = &"paddy_board" if paddy else &"field_board"
		var board := p.get_meta(key) as Node3D if p.has_meta(key) else null
		if board == null or not is_instance_valid(board):
			var scene := load(LandSigns.MODEL) as PackedScene
			if scene == null:
				return
			board = scene.instantiate()
			board.name = "PaddyBoard" if paddy else "FieldBoard"
			board.scale = Vector3.ONE * 1.15
			p.add_child(board)
			var at: Vector3 = _board_spot(p, paddy)
			if p.terrain != null:
				at.y = p.terrain.height(at.x, at.z)
			board.position = at
			board.rotation.y = 0.35 if paddy else -0.35
			ToonMaterials.apply(board)
			p.set_meta(key, board)
		for old: Node in board.find_children("Words*", "Label3D", false, false):
			old.free()
		var font: Font = PlaceBase._sign_font()
		var blocks: Array = MarketRules.PADDY_BLOCKS if paddy else MarketRules.LAND_BLOCKS
		var bought: int = game.paddy_land if paddy else game.farm_land
		var line2: String
		if bought < blocks.size():
			var spec: Array = blocks[bought]
			line2 = (Money.t("%d銭") % int(spec[0])) if game.level >= int(spec[1]) else (tr("Level %d") % int(spec[1]))
		else:
			var pr: Vector2i = FarmLandRules.price(game, paddy)
			line2 = (Money.t("%d銭") % pr.x) if game.level >= pr.y else (tr("Level %d") % pr.y)
		for line: Array in [["売地", 1.38, 64], [line2, 1.12, 40]]:
			var l := Label3D.new()
			l.name = "Words%d" % int(line[2])
			l.text = String(line[0])
			l.font = font
			l.font_size = int(line[2])
			l.pixel_size = 0.0042
			l.modulate = Color(0.16, 0.1, 0.08)
			l.outline_size = 0
			l.position = Vector3(0, float(line[1]), 0.06)
			board.add_child(l)
		board.set_meta(&"tooltip", tr("Rice paddies for sale") if paddy else tr("Land for sale"))


## Outside the fence: by the field's south-west corner, or the paddies' west side.
func _board_spot(p: PlaceBase, paddy: bool) -> Vector3:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var n: int = 0
	for piece: PlacePiece in p.layout.pieces:
		if piece.has_meta(&"extra") or piece.kind != (PlacePiece.Kind.PADDY if paddy else PlacePiece.Kind.FIELD):
			continue
		lo = Vector2(minf(lo.x, piece.position.x), minf(lo.y, piece.position.z))
		hi = Vector2(maxf(hi.x, piece.position.x), maxf(hi.y, piece.position.z))
		n += 1
	if n == 0:
		return Vector3.ZERO
	return Vector3(lo.x - 2.6, 0, hi.y + 1.0) if paddy else Vector3(lo.x - 2.2, 0, hi.y + 2.4)


## The sale board the mouse is on, by the board's own model (the owner, 11 Dec: "hover on the object, not the
## footprint"): [board, "field" / "paddy"] on the farm, [board, plot id] at the market; [] for none.
func _board_under(p: PlaceBase, at: Vector2) -> Array:
	var cam: Camera3D = p.get_viewport().get_camera_3d() if p != null and p.is_inside_tree() else null
	if cam == null or at.x < 0.0:
		return []
	var boards: Array = []
	var wsigns := p.get_node_or_null("WaterSigns") as WaterSigns if p != null else null
	if wsigns != null:  # (D619: a water's sale board)
		for water: String in wsigns.signs:
			boards.append([wsigns.signs[water], "water:" + water])
	if p is FarmBase:
		for kind: String in ["field", "paddy"]:
			var key := StringName(kind + "_board")
			if p.has_meta(key) and is_instance_valid(p.get_meta(key)):
				boards.append([p.get_meta(key), kind])
	elif p is MarketBase and (p as MarketBase).land_signs != null:
		var signs: Dictionary = (p as MarketBase).land_signs.signs
		for id: String in signs:
			boards.append([signs[id], id])
	var from: Vector3 = cam.project_ray_origin(at)
	var dir: Vector3 = cam.project_ray_normal(at)
	var best: Array = []
	var best_d: float = INF
	for b: Array in boards:
		var d: float = _ray_hits(b[0] as Node3D, from, dir)
		if d < best_d:
			best_d = d
			best = b
	return best


## The board's card: the next block of the fenced land; once all is bought, a new plot to place anywhere on the farm.
func open_land_board(_p: FarmBase, paddy: bool) -> void:
	guide("land_board")
	open_land_sale(paddy)  # (polish-02 #24: the board opens the land sale window on its section)


## Polish-02 #24 (the owner: "clicking an unbought plot or a land-for-sale sign opens a Land sale modal with sections on
## the left (Crop land, Rice land); it opens on the section that matches what was clicked, and the player can keep
## buying"): every plot (or paddy) not bought yet, the clicked one first, each priced by how many were bought (#14,
## economy.md), bought with the confirmation; past the field, plots placed anywhere; ponds and new farm areas too.
var _sale_first: int = -1


func open_land_sale(paddy: bool, clicked: int = -1) -> void:
	_sale_first = clicked
	var w := CatalogWindow.new()
	w.title = tr("Land for sale")
	w.tabs = [["seed_bag", tr("Crop land"), func(win: CatalogWindow) -> void: _land_sale_tab(win, false)],
		["rice", tr("Rice land"), func(win: CatalogWindow) -> void: _land_sale_tab(win, true)]]  # (D812: more land is in Tama's store)
	w.tab = 1 if paddy else 0
	open_window(w)


## Polish-03 #30 (the owner: "plot buying works like Hibi Town"; its Buy Land window): the field's next plot (or paddy),
## bought one at a time, each confirmed, each making the next dearer (the price and the next one's said); how much of
## the field is yours; and once it is all yours, "Place plots": build mode with plots in hand, as many as wanted, the
## cart paid on Done. (Replaces polish-02 #24's every-plot cards.)
func _land_sale_tab(w: CatalogWindow, paddy: bool) -> void:
	var steps: Array = MarketRules.PADDY_BLOCKS if paddy else MarketRules.LAND_BLOCKS
	var bought: int = game.paddy_land if paddy else game.farm_land
	var farm := places.places.get(&"farm") as FarmBase
	var total: int = steps.size()
	if bought < steps.size():
		var cost: int = int(steps[bought][0])
		var need: int = int(steps[bought][1])
		var next_cost: int = int(steps[bought + 1][0]) if bought + 1 < steps.size() else 0
		w.note(tr("Next plot: %s · each plot you buy makes the next one dearer") % (Money.t("%d銭") % cost if game.level >= need else tr("Level %d") % need))
		var which: int = MarketRules.first_unbought(game, paddy)
		var tab_paddy: bool = paddy
		w.card("rice" if paddy else "seed_bag", tr("Next paddy · joins your paddies") if paddy else tr("Next plot · joins your field"),
			Money.t("%d銭") % cost if game.level >= need else tr("Level %d") % need, game.level >= need and game.coins >= cost, func() -> void:
				var r: BackendResult = await ask(&"buy_paddy" if tab_paddy else &"buy_land", {"paddy" if tab_paddy else "plot": which})
				if r.accepted:
					_sound(&"chime")
					hud.toast(Money.t(tr("Plot bought for %d銭! The next one costs %d銭.")) % [cost, next_cost] if next_cost > 0 else Money.t(tr("Plot bought for %d銭!")) % cost)
					if farm != null:
						_refresh_land(farm)
					_refresh_window())
	var open: int = MarketRules.PADDIES_OPEN if paddy else MarketRules.OPEN_PLOTS  # (the ones a new farm has, counted too)
	w.card("land", tr("Your paddies") if paddy else tr("Your field"), tr("%d of %d plots yours") % [open + bought, open + total], false, func() -> void: pass,
		UiPanel.TEXT)
	if bought >= steps.size():
		var pr: Vector2i = FarmLandRules.price(game, paddy)
		w.note(tr("All the field's land is yours. More can be placed anywhere on the farm: place as many as you like, Done pays for them."))
		var tab_p: bool = paddy
		w.card("plus", tr("Place rice paddies") if paddy else tr("Place plots"), (tr("Lv%d") % pr.y) if game.level < pr.y else Money.t("%d銭") % pr.x,
			game.level >= pr.y, func() -> void:
				close_window()
				if places.current != &"farm":
					await places.switch_to(&"farm")
				build.start()
				build.start_placing(build.plot_entry("paddy" if tab_p else "plot")))


var _plot_turn: float = 0.0
var _plot_ghost: Node3D = null


## The ghost of the plot being placed follows the mouse (D252).
func _show_plot_ghost(p: PlaceBase) -> void:
	if not held.begins_with("place_plot:"):
		if _plot_ghost != null and is_instance_valid(_plot_ghost):
			_plot_ghost.queue_free()
		_plot_ghost = null
		return
	var kind: String = _held_plot_kind()
	if _plot_ghost == null or not is_instance_valid(_plot_ghost) or String(_plot_ghost.get_meta(&"kind", "")) != kind:
		if _plot_ghost != null and is_instance_valid(_plot_ghost):
			_plot_ghost.queue_free()
		var model: PackedScene = _plot_model(p, kind == "paddy", kind)
		if model == null:
			return
		_plot_ghost = model.instantiate()
		_plot_ghost.set_meta(&"kind", kind)
		p.add_child(_plot_ghost)
		ToonMaterials.apply(_plot_ghost)
		for m: Node in _plot_ghost.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).transparency = 0.45
	var point: Vector3 = p.ground_point(_mouse)
	_plot_ghost.visible = point != Vector3.INF
	if point != Vector3.INF:
		point.y = p.walk_height(point.x, point.z)
		_plot_ghost.position = point
		_plot_ghost.rotation.y = deg_to_rad(_plot_turn)


const POND_MODEL: String = "res://assets/models/world/koi_pond_a.glb"


func _held_plot_kind() -> String:
	return ["plot", "paddy", "pond"][clampi(int(held.get_slice(":", 1)), 0, 2)] if held.begins_with("place_plot:") else "plot"


func _plot_model(p: PlaceBase, paddy: bool, kind: String = "") -> PackedScene:
	if kind == "pond":
		return load(POND_MODEL) as PackedScene
	for piece: PlacePiece in p.layout.pieces:
		if piece.kind == (PlacePiece.Kind.PADDY if paddy else PlacePiece.Kind.FIELD) and piece.model != null:
			return piece.model
	return null


func _place_extra_plot(p: FarmBase, point: Vector3) -> void:
	var kind: String = _held_plot_kind()
	var paddy: bool = kind == "paddy"
	var at := Vector2(point.x, point.z)
	var clear: bool = not p.crosses_water(at + Vector2(-1, -1), at + Vector2(1, 1)) and not p.crosses_water(at + Vector2(-1, 1), at + Vector2(1, -1))
	if clear:  # (polish-01 item 21: its own footprint over nothing else's)
		var half: Vector2 = (Vector2(2.6, 1.7) if paddy else (Vector2(2.0, 2.0) if kind == "pond" else Vector2(1.34, 1.34))) / 2.0
		var turn: float = deg_to_rad(_plot_turn)
		var ext := Vector2(absf(cos(turn)) * half.x + absf(sin(turn)) * half.y, absf(sin(turn)) * half.x + absf(cos(turn)) * half.y)
		clear = Overlap.has_room(p, Rect2(at - ext, ext * 2.0))
	if not clear:
		hud.toast(tr("Not there: choose free grass, away from water and buildings."))
		return
	if not FarmLandRules.on_farm_land(game, Vector2(point.x, point.z)):
		hud.toast(tr("That land isn't the farm's yet: buy it in Tama's store (Land)."))
		return
	var r: BackendResult = await ask(&"place_extra_plot", {"x": point.x, "z": point.z, "r": _plot_turn, "paddy": paddy, "kind": kind})
	if not r.accepted:
		return
	_sound(&"chime")
	_spawn_extra_plot(p, r.data.entry)
	p.float_pop(point + Vector3(0, 1.0, 0), {"plot": "seed_bag", "paddy": "rice", "pond": "fish"}[kind], "+1")
	_land_boards(p)
	if kind != "pond" and not FarmLandRules.can_place_more(game, paddy) or game.coins < FarmLandRules.price(game, paddy, kind).x or kind == "pond":
		empty_hands()


## The extra plots of the save, put on the farm once (after the layout's own pieces: their keys never move).
func _restore_extra_plots(p: PlaceBase) -> void:
	if p.has_meta(&"extras_restored"):
		return
	p.set_meta(&"extras_restored", true)
	if not game.extras_first:  # (polish-03 #1: an older save had them after the decorations: their field keys move)
		var old_base: int = p.own_pieces + (game.place_edits(p.place_id).added as Array).size()
		var moved: Dictionary = {}
		for j: int in game.extra_plots.size():
			var old_key: String = field_key(old_base + j)
			if game.fields.has(old_key):
				moved[field_key(p.own_pieces + j)] = game.fields[old_key]
				game.fields.erase(old_key)
		for k: String in moved:
			game.fields[k] = moved[k]
		game.extras_first = true
	for e: Variant in game.extra_plots:
		_spawn_extra_plot(p, e)


func _spawn_extra_plot(p: PlaceBase, e: Dictionary) -> void:
	var kind: String = FarmLandRules.kind_of(e)
	var paddy: bool = kind == "paddy"
	var model: PackedScene = _plot_model(p, paddy, kind)
	if model == null:
		return
	var piece := PlacePiece.new()
	piece.model = model
	piece.kind = PlacePiece.Kind.FISHING if kind == "pond" else (PlacePiece.Kind.PADDY if paddy else PlacePiece.Kind.FIELD)
	piece.position = Vector3(float(e.x), 0, float(e.z))
	piece.yaw_degrees = float(e.get("r", 0.0))
	piece.set_meta(&"extra", true)
	var saved: Dictionary = e
	for x: Variant in game.extra_plots:  # (the save's own entry, so a move is kept)
		if x == e:
			saved = x
	piece.set_meta(&"entry", saved)
	# (polish-03 #1: right after the layout's own pieces and the extras before it, before the player's decorations: the
	# same place in play and after loading, so its field key never changes)
	var at_index: int = p.own_pieces
	while at_index < p.layout.pieces.size() and p.layout.pieces[at_index].has_meta(&"extra"):
		at_index += 1
	p.layout.pieces.insert(at_index, piece)
	var at: Transform3D = piece.transform()
	if p.terrain != null:
		at.origin.y = p.terrain.height(at.origin.x, at.origin.z)
	p._place_scene(model, at, "Piece")
	var node: Node3D = p.get_child(p.get_child_count() - 1) as Node3D
	while p.piece_nodes.size() < at_index:
		p.piece_nodes.append(null)
	p.piece_nodes.insert(at_index, node)
	if p.clears_grass:
		p.clear_grass_under(node)


# --- stall cooking (D253) -----------------------------------------------------------------------------------------------

var _portions: Dictionary = {}  # store -> portions chosen in its Cook tab


## A food stall's Cook tab: what is cooking (its time, or plate it), then each recipe with its ingredients from the
## storehouse, how many portions (−/+) and Cook. Cooked portions go straight onto the shelf.
## D416: a food stall's Ingredients tab: its dishes and how many of each its shelf makes now; each ingredient on the
## shelf and in the storehouse, loaded five at a time or all at once (as much as the player likes). Its sellers keep a
## few portions' worth by themselves.
func _fill_stall_ingredients(w: CatalogWindow, _p: PlaceBase, slot: BuildingSlot) -> void:
	var store := String(slot.id)
	var town: TownBuildingData = game.lot_type(slot.id)
	var shelf: Dictionary = game.stock.get(store, {})
	w.note(tr("Load what it takes: each one is made when a customer buys it."))  # (D529: umbrellas and masks too, not only dishes)
	# (D763, the owner: "restaurants and stores should have sale too": each dish its own row, with its Sale button)
	# (D767, the owner: "the numbered list too: what is first, and on sale, sells first": the dishes in the player's
	# order, a number each (tap: first); the locked ones after)
	var order: Array[String] = StallKitchen.dish_order(game, store)
	var recipes: Array[RecipeData] = StallKitchen.recipes_for(game, town.id)
	recipes.sort_custom(func(a: RecipeData, b: RecipeData) -> bool:
		var ia: int = order.find(String(a.output))
		var ib: int = order.find(String(b.output))
		return (ia if ia >= 0 else 999) < (ib if ib >= 0 else 999))
	for r: RecipeData in recipes:
		var it: ItemData = game.items.get(r.output) as ItemData
		if it == null:
			continue
		var locked: bool = r.unlock_level > game.level
		var n: int = 0 if locked else StallKitchen.portions(shelf, r)
		var line: String = (tr("Level %d") % r.unlock_level) if locked else ("×%d" % n)
		var dish_row := HBoxContainer.new()
		dish_row.add_theme_constant_override(&"separation", 12)
		var at: int = order.find(String(it.id))
		if at >= 0:
			var num_text: String = tr("First") if at == 0 else tr("Put first")  # (D916: as the shelves' D887)
			var num: Button = UiStyle.button(num_text, 10)
			num.custom_minimum_size = Vector2(84, 0)
			num.disabled = at <= 0
			num.tooltip_text = tr("First on the shelf: sells first") if at == 0 else tr("Move to the front: sell it first")
			var dish_id: String = String(it.id)
			num.pressed.connect(func() -> void:
				await ask(&"dish_order", {"store": store, "item": dish_id})
				_refresh_window())
			dish_row.add_child(num)
		var link: Control = _good_link(Icons.amount(String(it.id), "%s  %s" % [tr(it.display_name), line], 30.0,
			Color(UiPanel.TEXT, 0.45) if locked else (Color("8fd694") if n > 0 else Color(UiPanel.TEXT, 0.75))), String(it.id))  # (D454)
		link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dish_row.add_child(link)
		if not locked:
			dish_row.add_child(_sale_button(it))
			dish_row.add_child(_price_label(it))  # (D764, the owner: "stores like this don't show the price")
		w.row(dish_row)
	var all := HBoxContainer.new()
	all.add_theme_constant_override(&"separation", 10)
	var load_all: Button = UiStyle.button(tr("Load everything"), 11)
	load_all.pressed.connect(func() -> void:
		for id: Variant in StallKitchen.ingredients(game, town.id):
			if game.count(StringName(id)) > 0:
				await ask(&"stock", {"store": store, "item": String(id), "count": game.count(StringName(id)), "level": slot.level})
		_refresh_window())
	all.add_child(load_all)
	w.row(all)
	for id: Variant in StallKitchen.ingredients(game, town.id):
		var it: ItemData = game.items.get(StringName(id)) as ItemData
		if it == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		row.add_child(_good_link(Icons.amount(String(id), tr(it.display_name), 30.0), String(id)))  # (D454)
		var counts: Label = _plain(tr("on the shelf %d  ·  stored %d") % [int(shelf.get(String(id), 0)), game.count(StringName(id))], 10)
		counts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(counts)  # (D590: the counts beside the good, the buttons at the right)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
		for k: int in [5, -1]:
			var count: int = game.count(StringName(id)) if k < 0 else mini(k, game.count(StringName(id)))
			var b: Button = UiStyle.button(tr("Load all") if k < 0 else tr("Load %d") % k, 10)
			b.disabled = count <= 0
			var item_id := String(id)
			b.pressed.connect(func() -> void:
				var r: BackendResult = await ask(&"stock", {"store": store, "item": item_id, "count": count, "level": slot.level})
				if r.accepted:
					_sound(&"pop")
				_refresh_window())
			row.add_child(b)
		w.row(row)


func _fill_stall_cook(w: CatalogWindow, p: PlaceBase, slot: BuildingSlot) -> void:
	guide("stall_cook")
	var store := String(slot.id)
	var town := game.lot_type(slot.id)
	var job: Dictionary = StallKitchen.job(game, store)
	if not job.is_empty():
		var item: ItemData = game.items.get(StringName(String(job.recipe))) as ItemData
		var left: int = int(job.start) + int(job.seconds) - game.now()
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		row.add_child(_row_picture(Icons.best(String(job.recipe)), 44.0))
		row.add_child(_plain("%s ×%d" % [tr(item.display_name) if item != null else String(job.recipe), int(job.portions)], 12))
		if left > 0:
			row.add_child(_plain(tr("Cooking… %s") % _time(left), 11, Color("ffd27a")))
		else:
			var plate: Button = UiStyle.button(tr("Put on the shelf"), 12)
			UiStyle.kind(plate, &"primary")
			plate.pressed.connect(func() -> void: _plate(p, slot))
			row.add_child(plate)
		w.row(row)
	else:
		w.note(tr("Cook dishes from your storehouse's ingredients: they go straight onto the shelf."))
	var n: int = int(_portions.get(store, 5))
	for recipe: RecipeData in StallKitchen.recipes_for(game, town.id):
		w.row(_cook_row(p, slot, recipe, n, not job.is_empty()))
	var pick := HBoxContainer.new()
	pick.add_theme_constant_override(&"separation", 8)
	pick.add_child(_plain(tr("Portions"), 11))
	for k: int in [1, 5, 10, 20]:
		var b: Button = UiStyle.button(str(k), 11)
		b.toggle_mode = true
		b.button_pressed = k == n
		b.custom_minimum_size = Vector2(44, 0)
		var kk: int = k
		b.pressed.connect(func() -> void: _portions[store] = kk)
		pick.add_child(b)
	w.row(pick)


func _cook_row(_p: PlaceBase, slot: BuildingSlot, recipe: RecipeData, portions: int, busy: bool) -> Control:
	var out: ItemData = game.items.get(recipe.output) as ItemData
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.add_child(_row_picture(Icons.best(String(recipe.output)), 44.0))
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(160, 0)
	col.add_child(_plain(tr(out.display_name) if out != null else String(recipe.output), 12))
	col.add_child(_plain(_time(StallKitchen.batch_seconds(recipe, portions, slot.level)), 9, Color(UiPanel.TEXT, 0.65)))
	row.add_child(col)
	var needs := HBoxContainer.new()
	needs.add_theme_constant_override(&"separation", 10)
	needs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var have: bool = true
	for item: Variant in recipe.inputs:
		var n: int = game.count(StringName(item))
		var want: int = int(recipe.inputs[item]) * portions
		have = have and n >= want
		needs.add_child(Icons.amount(String(item), "%d/%d" % [n, want], 28.0, UiStyle.GOOD if n >= want else UiStyle.ERROR))
	row.add_child(needs)
	var locked: bool = recipe.unlock_level > game.level
	var cook: Button = UiStyle.button(tr("Cook") if not locked else tr("Lv%d") % recipe.unlock_level, 12)
	UiStyle.kind(cook, &"primary")
	cook.custom_minimum_size = Vector2(84, 0)
	cook.disabled = locked or busy or not have
	cook.tooltip_text = tr("The stall is cooking") if busy else ""
	cook.pressed.connect(func() -> void:
		var r: BackendResult = await ask(&"cook", {"store": String(slot.id), "recipe": String(recipe.id), "portions": portions, "level": slot.level})
		if r.accepted:
			_sound(&"pop"))
	row.add_child(cook)
	return row


func _plate(p: PlaceBase, slot: BuildingSlot) -> void:
	var r: BackendResult = await ask(&"plate", {"store": String(slot.id)})
	if r.accepted:
		_sound(&"pop")
		var node: Node3D = p.building_nodes.get(slot.id) as Node3D if p != null else null
		if node != null and place() == p:
			p.float_pop(node.position + Vector3(0, 3.0, 0), String(r.data.item), "+%d" % int(r.data.count))


## Finished batches go onto their shelves by themselves (the stall's keeper plates them): each second.
func _plate_ready() -> void:
	var market := places.places.get(&"market") as MarketBase if places != null else null
	if market == null or market.layout == null:
		return
	for key: Variant in game.crafting.keys():
		if not String(key).begins_with(StallKitchen.COOKING):
			continue
		var store: String = String(key).trim_prefix(StallKitchen.COOKING)
		if StallKitchen.is_done(game, store):
			var slot: BuildingSlot = market.layout.building(StringName(store))
			if slot != null:
				_plate(market, slot)
			else:
				ask(&"plate", {"store": store})



## D254: a rare seed or tree came with a customer: a notification (tap: the storehouse's seeds, or build mode).
## D598 (the owner: "this notification should show the customer's face and the item's picture"): `who` (a customer's
## id) gives the face first, then the seed's or the tree's own picture.
func _rare_found(drop: Variant, from: String, who: String = "") -> void:
	if not (drop is Dictionary) or (drop as Dictionary).is_empty():
		return
	var d: Dictionary = drop
	_sound(&"chime")
	var face: String = ("portrait:" + who) if not who.is_empty() else ""
	if String(d.kind) == "seed":
		var crop: ItemData = game.items.get(StringName(String(d.id))) as ItemData
		var seed_pic: String = String(d.id) if Icons.get_icon(String(d.id)) != null else "seed_rare"
		var seed_name: String = tr(crop.display_name) if crop != null else String(d.id)
		var to_seeds: Callable = func() -> void: open_storehouse(8, seed_name)  # (D719: the Seeds section, it blinking)
		notify("rare_find", tr("%s left a rare seed: %s ×%d") % [from, seed_name, int(d.count)],
			to_seeds, "", face if not face.is_empty() else seed_pic, seed_pic if not face.is_empty() else "")
	else:
		var piece: BuildPieceData = MarketGrid.piece_data(StringName(String(d.id)))
		var tree_pic: String = "sapling"
		for pic: String in [String(d.id), "catalog_" + String(d.id), "build:" + String(d.id)]:
			if Icons.get_icon(pic) != null:
				tree_pic = pic
				break
		var tree_name: String = tr(piece.display_name) if piece != null else String(d.id)
		var to_place: Callable = func() -> void:  # (D792, the owner: "clicking this notice, nothing opens"): Build, Place, it blinking
			places.switch_to(&"market")
			Later.after(self, 0.3).connect(func() -> void: builder.open_catalogue(tree_name))
		notify("rare_find", tr("%s left a rare sapling: %s (stored in build mode)") % [from, tree_name],
			to_place, "", face if not face.is_empty() else tree_pic, tree_pic if not face.is_empty() else "")


# --- NPC cards, stories, homes (D255, D256) -----------------------------------------------------------------------------

## A customer in the market near the point (any, with or without an order), "" for none.
func _npc_at(p: PlaceBase, point: Vector3) -> String:
	var market := p as MarketBase
	if market == null or point == Vector3.INF:
		return ""
	var nodes: Dictionary = {}
	for who: Variant in market.present_ids:
		if _profile(String(who)) != null:
			nodes[who] = market.present_ids[who]
	return _id_under(nodes)


## Someone's card (D256, the owner: "tapping any NPC shows a story line, not only orders"): portrait, name, who they
## are, hearts, today's little picture scene, their order if they have one; their story's chapters in a second tab.
func open_npc_card(who: String, welcome: bool = false) -> void:
	guide("customer_card")
	var pr: CustomerProfile = _profile(who)
	if pr == null:
		return
	var w := CatalogWindow.new()
	w.face = CustomerBook.portrait(StringName(who))
	w.title = ("%s  ·  " % tr("Moved in!") if welcome else "") + "%s   %s" % [tr(pr.character.display_name), _hearts_text(who)]
	w.tab_width = 120.0
	w.tabs = [["heart", tr("Today"), func(win: CatalogWindow) -> void: _npc_today(win, who, pr, welcome)],
		["scroll", tr("Story"), func(win: CatalogWindow) -> void: _npc_story(win, who)]]
	open_window(w)
	_read_story(who)


func _npc_today(w: CatalogWindow, who: String, pr: CustomerProfile, welcome: bool) -> void:
	if welcome:
		w.note(tr("%s moved into town! Residents come to the market every day and ask for things now and then.") % tr(pr.character.display_name))
	var role: String = tr(pr.tier.display_name) + ("  ·  " + tr("Regular") if pr.regular else "") \
		+ ("  ·  " + tr("Resident") if game.residents.has(who) else "") + ("  ·  " + tr("Night") if pr.night else "")
	w.note(role)
	# today's scene, wordless: what they're thinking of (favourite goods, what they like) in a bubble of pictures
	var scene := HBoxContainer.new()
	scene.add_theme_constant_override(&"separation", 12)
	var bubble: UiPanel = UiPanel.make(&"tag", Vector4(14, 8, 14, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	bubble.add_child(row)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(who + str(game.market_days))
	var goods: Array = Array(pr.favourite_goods).filter(func(g: String) -> bool: return Icons.best(g) != null)
	var start: int = rng.randi() % maxi(1, goods.size())
	for i: int in mini(2, goods.size()):
		row.add_child(Icons.line(String(goods[(start + i) % goods.size()]), 44.0))
	var moods: Array[String] = ["heart", "star", "lantern", "moon" if pr.night else "day", "rain" if Weather.label(game.now()).contains(tr("Rain")) else "heart"]
	row.add_child(Icons.line(moods[rng.randi() % moods.size()], 36.0, &"active"))
	scene.add_child(bubble)
	w.row(scene)
	var pages: Array[StoryPage] = StoryPage.pages_for(StringName(who))
	var open_n: int = StoryPage.open_count(StringName(who), game.hearts_total(who))
	if open_n > 0:
		w.note(tr(pages[open_n - 1].text))
	if game.offers.has(who) or game.requests.has(who):
		var b: Button = UiStyle.button(tr("See their order"), 12)
		UiStyle.kind(b, &"primary")
		b.pressed.connect(func() -> void:
			close_window()
			var m := places.places.get(&"market") as MarketBase
			if game.offers.has(who):
				open_offer(m, who)
			else:
				open_request(m, who))
		w.row(b)
	if not pr.likes.is_empty():
		var likes: PackedStringArray = []
		for t: String in pr.likes:
			likes.append(Attraction.tag_name(t))
		w.note(tr("Likes: %s") % ", ".join(likes))
	var keep: String = MarketRules.keepsake_of(who)  # (D422: their keepsake ema, a gift when their hearts are full)
	if not keep.is_empty():
		var got: int = int(game.lifetime.get("keepsake_" + who, 0))
		var keep_row := HBoxContainer.new()
		keep_row.add_theme_constant_override(&"separation", 10)
		var pic := TextureRect.new()
		pic.texture = Icons.best("keepsake")
		pic.custom_minimum_size = Vector2(52, 52)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		keep_row.add_child(pic)
		var words: String = (tr("Their keepsake ema: received ×%d") % got) if got > 0 else tr("Their keepsake ema: a gift when their hearts are full")
		keep_row.add_child(_plain(words + "  ·  " + tr("hearts filled ×%d") % int(game.lifetime.get("hearts_full_" + who, 0)), 10))
		w.row(keep_row)


func _npc_story(w: CatalogWindow, who: String) -> void:
	var hearts: int = game.hearts_total(who)  # (D422: every heart given, also before their last gift)
	var pages: Array[StoryPage] = StoryPage.pages_for(StringName(who))
	if pages.is_empty():
		w.note(tr("Their story will come."))
		return
	var read: Button = UiStyle.button(tr("Read their story"), 13)  # (D497: the story as a book)
	UiStyle.kind(read, &"primary")
	read.icon = Icons.line_texture("book")
	read.add_theme_constant_override(&"icon_max_width", 20)
	read.pressed.connect(func() -> void: open_story_book(who))
	w.row(read)
	for page: StoryPage in pages:
		if hearts >= page.hearts:
			w.note("%s %d\n%s" % [tr("Chapter"), page.number, tr(page.text)])
		else:
			w.note("%s %d  ·  %s" % [tr("Chapter"), page.number, tr("Opens at %d hearts") % page.hearts])
	w.note(tr("Hearts come from delivered orders and wishes given."))


## D627 (the owner: "the player can move the time forward or back by clicking the time card, paying coins"): the
## parts of the day to go to: forward (the next dawn, morning, noon, afternoon, dusk, night: past midnight is a new day)
## or back to an earlier hour of today; each with its price. Growing and making run on real time: only the day's light,
## its customers and its market day move.
const TIME_STOPS: Array = [[5.0, "Dawn"], [8.0, "Morning"], [12.0, "Noon"], [16.0, "Afternoon"], [19.0, "Dusk"], [22.0, "Night"]]
const _WORDS_TIME: Array = ["Dawn", "Morning", "Noon", "Afternoon", "Dusk", "Night", "Change the time", "Forward", "Back"]  # i18n


func open_time() -> void:
	var w := CatalogWindow.new()
	w.title = tr("Change the time")
	w.tabs = [["clock", tr("Forward"), func(win: CatalogWindow) -> void: _time_tab(win, true)],
		["clock", tr("Back"), func(win: CatalogWindow) -> void: _time_tab(win, false)]]
	open_window(w)


func _time_tab(w: CatalogWindow, forward: bool) -> void:
	var now: float = GameClock.minute_of_day()
	w.note(tr("Now %s. Crops and workshops keep their own time; the light, the customers and the market day move.")
		% GameClock.clock_text(now, GameLanguage.current()))
	var any: bool = false
	for stop: Array in TIME_STOPS:
		var minutes: float = MarketRules.shift_minutes(now, float(stop[0]), forward)
		if minutes == 0.0:
			continue
		any = true
		var cost: int = MarketRules.shift_price(game, minutes)
		var hours: int = ceili(absf(minutes) / 60.0)
		var to_hour: float = float(stop[0])
		var label: String = "%s · %s" % [tr(String(stop[1])), GameClock.clock_text(to_hour * 60.0, GameLanguage.current())]
		var sub: String = (tr("%d hours on") if forward else tr("%d hours back")) % hours + "  ·  " + Money.t("%d銭") % cost
		if forward and now + minutes >= 1440.0:
			sub += "  ·  " + tr("a new day")
		w.card("moon" if to_hour >= 19.0 or to_hour < 5.0 else "day", label, sub, game.coins >= cost, func() -> void:
			var r: BackendResult = await ask(&"shift_time", {"to_hour": to_hour, "forward": forward})
			if r.accepted:
				_sound(&"chime")
				close_window()
				hud.toast(tr("The time moves to %s.") % GameClock.clock_text(to_hour * 60.0, GameLanguage.current()))
				game.apply_time_shift()  # (D921, the owner: "changing the time doesn't change the challenges' time": the
				_day_sig = ""             # day's end moved with the clock, the card drawn again at once)
				_show_goals())
	if not any:
		w.note(tr("Nothing earlier today to go back to.") if not forward else tr("Nothing to move to."))


## D497 (the owner: "the character story like a book with pages"): someone's story as a book (StoryBook), at chapter
## `at` (0: its first spread, the contents).
## D594 (the owner: "when every chapter is finished, Chapters shows the book of chapters, like the people's"): the
## town's story as a book: a page for each chapter read (its number, its title, its scenes' words, who said them).
func open_chapters_book(at: int = 0) -> void:
	# D606 (the owner: "the book even before the chapter is done, with details: characters and decorations"): every
	# chapter has its page: its people's faces and its pictures, its words (a chapter under way: only how it begins), and
	# its tasks, each ticked when done; a chapter not reached yet is closed until then
	var book := StoryBook.new()
	book.who_name = tr("HIBI Market")
	book.book_title = tr("The story")
	book.portrait = CustomerBook.portrait(&"x01_kuroda")
	book.hearts = -1
	var finished: bool = game.story_seen.has(-1)
	var n: int = 1
	while _chapter(n) != null:
		var ch: StoryChapter = _chapter(n)
		var done: bool = finished or n < game.chapter
		var open: bool = done or n == game.chapter
		var words: PackedStringArray = PackedStringArray()
		var lines: Array = []  # (D899: [who, their name, the words]: each line with its speaker's face in the book)
		for line: String in (Array(ch.intro) + Array(ch.outro)) if done else Array(ch.intro):
			var parts: PackedStringArray = line.split("|", true, 1)
			var said: String = tr(parts[1] if parts.size() > 1 else parts[0])
			var who_path: String = "res://data/characters/%s.tres" % parts[0] if parts.size() > 1 else ""
			var data := load(who_path) as CastCharacterData if not who_path.is_empty() and ResourceLoader.exists(who_path) else null
			words.append(("%s:  %s" % [tr(data.display_name), said]) if data != null else said)
			lines.append([parts[0] if data != null else "", tr(data.display_name) if data != null else "", said])
		var tasks: PackedStringArray = PackedStringArray()
		for g: GoalData in goals:
			if g.chapter == n:
				var ticked: bool = done or game.goals_done.has(String(g.id))
				tasks.append(("✓  " if ticked else "○  ") + tr(g.text))
		var text: String = "\n\n".join(words) + ("\n\n" + tr("Tasks") + "\n" + "\n".join(tasks) if not tasks.is_empty() else "")
		book.chapters.append([n, text, 0, open, tr(ch.title), ch.people, ch.pictures,
			tr("Opens after chapter %d") % (n - 1), lines, (tr("Tasks") + "\n" + "\n".join(tasks)) if not tasks.is_empty() else ""])
		n += 1
	book.start_at = at
	hud.close_popups()
	add_child(book)


func open_story_book(who: String, at: int = 0) -> void:
	var pr: CustomerProfile = _profile(who)
	var book := StoryBook.new()
	book.who_name = tr(pr.character.display_name) if pr != null else who
	book.portrait = CustomerBook.portrait(StringName(who))
	book.hearts = int(game.hearts.get(who, 0))
	if pr != null:
		book.likes = Array(pr.favourite_goods).filter(func(g: String) -> bool: return Icons.get_icon(g) != null)
	var total: int = game.hearts_total(who)
	for page: StoryPage in StoryPage.pages_for(StringName(who)):
		book.chapters.append([page.number, tr(page.text), page.hearts, total >= page.hearts])
	book.start_at = at
	hud.close_popups()
	add_child(book)
	_read_story(who)


## The chapters read so far (D256): a "story" notification when a new one opens.
func _read_story(who: String) -> void:
	game.story_chapters[who] = StoryPage.open_count(StringName(who), game.hearts_total(who))


func _check_new_chapter(who: String) -> void:
	var open_n: int = StoryPage.open_count(StringName(who), game.hearts_total(who))
	if open_n > int(game.story_chapters.get(who, 0)):
		notify("story", tr("%s has a new story chapter") % _who_name(who), func() -> void: open_story_book(who, open_n), "", "portrait:" + who)  # (D497: the book, at the new chapter)


## The new resident's welcome card (D255): their portrait, name and first chapter.
func open_resident_card(who: String) -> void:
	open_npc_card(who, true)


## Who lives in a home (D255): the town's residents shared out over its homes in order, each home its level's room.
func _home_residents(slot: BuildingSlot) -> Array[String]:
	var homes: Array = []
	for slot_id: Variant in game.lots:
		var t: TownBuildingData = game.lot_type(StringName(slot_id))
		if t != null and t.kind == TownBuildingData.Kind.HOME:
			homes.append(String(slot_id))
	homes.sort()
	var out: Array[String] = []
	var at: int = 0
	for h: String in homes:
		var t: TownBuildingData = game.lot_type(StringName(h))
		var room: int = t.residents_at(game.building_level(&"market", StringName(h), 1))
		for i: int in room:
			if at < game.residents.size() and h == String(slot.id):
				out.append(String(game.residents[at]))
			at += 1
	return out


## A home's card (D255, the owner: "tapping a home shows its info: residents, their hearts, needs, what they like").
func open_home_info(slot: BuildingSlot, p: PlaceBase = null) -> void:
	var t: TownBuildingData = slot.get_meta(&"type")
	var w := CatalogWindow.new()
	w.title = "%s  ·  %s %d" % [tr(t.display_name), tr("Level"), slot.level]
	w.tabs = [["home", tr("Residents") + "  %d/%d" % [_home_residents(slot).size(), t.residents_at(slot.level)],
		func(win: CatalogWindow) -> void: _home_tab(win, slot)]]
	if p != null and slot.level < slot.levels.size():  # (its upgrade: more room)
		w.tabs.append(["star", tr("Upgrade"), func(win: CatalogWindow) -> void:
			var cost: Dictionary = GameState.upgrade_cost(slot.level)
			win.note(tr("Level %d holds %d residents.") % [slot.level + 1, t.residents_at(slot.level + 1)])
			var mats: Dictionary = Materials.upgrade_items(slot.level)
			for id: Variant in mats:  # (the materials it takes, with what the storehouse has)
				win.row(Icons.amount(String(id), "%d/%d" % [game.count(StringName(String(id))), int(mats[id])], 36.0,
					UiStyle.GOOD if game.count(StringName(String(id))) >= int(mats[id]) else UiStyle.ERROR))
			win.card("home", tr("Upgrade to level %d") % (slot.level + 1), Money.t("%d銭") % int(cost.coins),
				game.coins >= int(cost.coins) and game.fox >= int(cost.fox) and Materials.has_all(game, mats),
				func() -> void:
					close_window()
					_upgrade(p, slot))])
	open_window(w)


func _home_tab(w: CatalogWindow, slot: BuildingSlot) -> void:
	w.click_hint = tr("Click to see details")  # (D846)
	var here: Array[String] = _home_residents(slot)
	if here.is_empty():
		w.note(tr("Nobody lives here yet: someone moves in soon while there is room."))
		return
	for who: String in here:
		var pr: CustomerProfile = _profile(who)
		var need: String = ""
		if game.requests.has(who):
			var item: ItemData = game.items.get(StringName(String(game.requests[who].item))) as ItemData
			need = tr("Would like: %s") % (tr(item.display_name) if item != null else String(game.requests[who].item))
		var likes: PackedStringArray = []
		if pr != null:
			for tag: String in pr.likes:
				likes.append(Attraction.tag_name(tag))
		# (polish-02 #21: short: their hearts, and their wish if they have one, else what they like)
		var sub: String = need if not need.is_empty() else (tr("Likes: %s") % ", ".join(likes) if not likes.is_empty() else "")
		var id: String = who
		var face: String = "res://assets/textures/portraits/%s.png" % (String(pr.character.id) if pr != null else who)
		var card: Button = w.card(face if ResourceLoader.exists(face) else "person", tr(pr.character.display_name) if pr != null else who, sub, true,
			func() -> void:
				close_window()
				open_npc_card(id))
		_hearts_on_card(card, int(game.hearts.get(who, 0)))


## The owner's screenshot (D555: a row of tiny ♡ characters, a gap under the name): a resident card's hearts as one heart
## picture with the count, right under the name; their wish or likes under it, up to two lines.
func _hearts_on_card(card: Button, hearts: int) -> void:
	var col: VBoxContainer = null
	for c: Node in card.get_children():
		if c is VBoxContainer:
			col = c
	if col == null or col.get_child_count() < 3:
		return
	(col.get_child(1) as Control).custom_minimum_size.y = 0.0  # (the name: no empty second line)
	var sub := col.get_child(2) as Label
	sub.clip_text = false
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.max_lines_visible = 2
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge: HBoxContainer = Icons.amount("heart", "%d/10" % clampi(hearts, 0, 10), 18.0, Color("ff8a8a"))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(badge)
	col.add_child(row)
	col.move_child(row, 2)


# --- the guard post, lost items, the pharmacy, the fishermen (D258) ------------------------------------------------------

var _lost_nodes: Dictionary = {}   # lost id -> Node3D (the glowing bundle)
var _fishers: Dictionary = {}      # fisherman id -> MarketCharacter
var _services_wait: float = 0.0
const LOST_CHANCE: float = 0.25    # (each check, every 20 s while customers are about)


func _services_tick() -> void:
	var market := places.places.get(&"market") as MarketBase if places != null else null
	if market == null or not market.is_inside_tree():
		return
	_show_lost(market)
	_show_fishers(market)
	_services_wait -= 1.0
	if _services_wait > 0.0:
		return
	_services_wait = 20.0
	if game.herbal.is_empty() or (not game.herbal.has("item") and int(game.herbal.get("next", 0)) <= game.now()):
		Backend.submit(BackendRequest.new(&"herbal_new", {}))
	if randf() < LOST_CHANCE and not market.present_ids.is_empty():
		var ids: Array = market.present_ids.keys()
		var who: String = String(ids[randi() % ids.size()])
		var c := market.present_ids[StringName(who)] as Node3D
		if c != null and is_instance_valid(c) and c.visible and _profile(who) != null:
			var items: Array = TownServices.BELONGINGS.keys()
			var item: String = String(items[randi() % items.size()])
			var at: Vector3 = c.position + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
			if market.walk_height(at.x, at.z) < LookDev.WATER_LEVEL + 0.1:
				return
			# (D716, the owner: "the notice 'The town has one already' is old code": a customer's dropped thing, refused
			# because enough lie about already, said so to the player; asked quietly now, as the world's own doing)
			var r: BackendResult = await Backend.submit(BackendRequest.new(&"drop_lost", {"owner": who, "item": item, "x": at.x, "z": at.z}))
			if r.accepted:
				var e: Dictionary = r.data.entry
				notify("lost_item", tr("%s dropped something: a %s. It glows where it fell.") % [_who_name(who), tr(String(TownServices.BELONGINGS[item])).to_lower()],
					func() -> void: _go_to_lost(String(e.id)), "", "portrait:" + String(who))


## The lost belongings lying in the market, each a softly glowing bundle that bobs (a line icon: nothing heavy).
func _show_lost(market: MarketBase) -> void:
	var lying: Dictionary = {}
	for e: Dictionary in game.lost_items:
		if not bool(e.get("carried", false)):
			lying[String(e.id)] = e
	for id: Variant in _lost_nodes.keys():
		if not lying.has(id):
			var gone: Node = _lost_nodes[id]
			if is_instance_valid(gone):
				gone.queue_free()
			_lost_nodes.erase(id)
	for id: String in lying:
		var node: Node3D = _lost_nodes.get(id) as Node3D
		if node == null or not is_instance_valid(node):
			node = Node3D.new()
			node.name = "Lost_" + id
			market.add_child(node)
			var e: Dictionary = lying[id]
			node.position = Vector3(float(e.x), market.walk_height(float(e.x), float(e.z)), float(e.z))
			var pic := Sprite3D.new()  # (11 Dec: the thing's own full art, not a line icon)
			pic.name = "Pic"
			pic.texture = Icons.best("lost_" + String(e.item))
			pic.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			pic.pixel_size = 0.0034
			pic.position.y = 0.6
			node.set_meta(&"tooltip", tr("Lost: %s") % tr(String(TownServices.BELONGINGS.get(String(e.item), "Letter"))))
			pic.render_priority = 2
			node.add_child(pic)
			var glow := Sprite3D.new()
			glow.name = "Glow"
			glow.texture = SpiritEffects.soft_disc()
			glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			glow.pixel_size = 0.012
			glow.modulate = Color(1.0, 0.8, 0.4, 0.55)
			glow.position.y = 0.6
			node.add_child(glow)
			var t := node.create_tween().set_loops()
			t.tween_property(pic, ^"position:y", 0.8, 0.9).set_trans(Tween.TRANS_SINE)
			t.tween_property(pic, ^"position:y", 0.6, 0.9).set_trans(Tween.TRANS_SINE)
			_lost_nodes[id] = node


## The lost thing whose picture is under the mouse (the owner, 11 Dec: "hover and click by the art object, not the
## footprint"), "" for none.
func _lost_under(at: Vector2) -> String:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or at.x < 0.0:
		return ""
	for id: Variant in _lost_nodes:
		var n := _lost_nodes[id] as Node3D
		var pic := n.get_node_or_null("Pic") as Sprite3D if n != null and is_instance_valid(n) else null
		if pic == null or cam.is_position_behind(pic.global_position):
			continue
		var centre: Vector2 = cam.unproject_position(pic.global_position)
		var edge: Vector2 = cam.unproject_position(pic.global_position + cam.global_basis.x * 0.44)
		if at.distance_to(centre) <= maxf(centre.distance_to(edge), 14.0):
			return String(id)
	return ""


func _pick_lost(market: MarketBase, id: String) -> void:
	guide("lost_item")
	var r: BackendResult = await ask(&"pick_lost", {"id": id})
	if not r.accepted:
		return
	_sound(&"pop")
	var e: Dictionary = r.data.entry
	market.float_pop(Vector3(float(e.x), 1.0, float(e.z)), "lost_" + String(e.item))
	hud.toast(tr("You picked up %s's %s. Return it at the guard post.") % [_who_name(String(e.owner)),
		tr(String(TownServices.BELONGINGS.get(String(e.item), "Letter"))).to_lower()])


## The guard post. Polish-04 #31 (the owner: "the guard post modal works like Hibi Town's lost & found modal"): the
## Lost & Found desk: what it is for and what a return earns, then each thing you found (its picture, whose it is,
## when you found it) with its own Return, a Return all, and the last things given back.
func open_bansho(_market: MarketBase = null, _node: Node3D = null) -> void:
	guide("guard_post")
	var w := CatalogWindow.new()
	w.title = tr("Guard post") + "  ·  " + tr("Lost & Found")
	w.tabs = [["bundle", tr("Lost & Found"), _lost_found_tab]]
	var town_post: String = ThiefRules.post_of(game, "guard")  # (D1122: the town's own guard post keeps guards too)
	if not town_post.is_empty():
		w.tabs.append(["guard", tr("Guards"), func(win: CatalogWindow) -> void: _guard_post_tab(win, town_post),
			Callable(), func() -> Dictionary: return {"n": ThiefRules.guards_at(game, town_post).size(),
				"colour": Color("9fd88a"), "icons": []}])
		w.tabs.append(["bundle", tr("Thieves' bags"), func(win: CatalogWindow) -> void: _post_bags_tab(win, town_post),
			Callable(), func() -> Dictionary: return _bags_tag(town_post)])
	open_window(w)


## D1122 (the owner: "the player can build guard posts too; each secures its area and has at most 4 guards; the
## guards go round the market day and night"): a guard post the player built: its guards.
func open_guard_post(uid: String) -> void:
	if ThiefRules.job_for_post(game, uid).is_empty():
		return
	var w := CatalogWindow.new()
	w.title = post_name(uid)
	w.tabs = [["guard", tr("Guards"), func(win: CatalogWindow) -> void: _guard_post_tab(win, uid)],
		["bundle", tr("Thieves' bags"), func(win: CatalogWindow) -> void: _post_bags_tab(win, uid), Callable(),
			func() -> Dictionary: return _bags_tag(uid)]]
	open_window(w)


## D1124: a guard post's window, whichever it is, on its Thieves' bags tab.
func open_post(uid: String) -> void:
	var town: String = ThiefRules.post_of(game, "guard")
	if uid == town or ThiefRules.job_for_post(game, uid).is_empty():
		open_bansho()
		var w: CatalogWindow = _window
		if w != null and is_instance_valid(w) and w.tabs.size() > 2:
			w.show_tab(2)  # (its Thieves' bags)
		return
	open_guard_post(uid)
	var pw: CatalogWindow = _window
	if pw != null and is_instance_valid(pw) and pw.tabs.size() > 1:
		pw.show_tab(1)


## D1124: a guard post's Thieves' bags tab: the bags its guards caught (and the player's unopened ones, at the town's
## post), each opened here in the reward-pack card.
func _post_bags_tab(w: CatalogWindow, uid: String) -> void:
	var bags: Array[Dictionary] = ThiefRules.bags_at(game, uid)
	w.note(tr("When this post's guards catch a thief, its bag waits here for you."))
	if bags.is_empty():
		w.note(tr("No bags waiting."))
		return
	for bag: Dictionary in bags:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		row.add_child(_row_picture(Icons.best("bundle"), 44.0))
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k: ThiefData = ThiefRules.kind_of(String(bag.kind))
		var thief_name: String = tr(k.display_name) if k != null else ""
		col.add_child(_plain(tr("The %s's bag") % thief_name, 12))
		var who: Array[String] = []
		for x: Variant in bag.get("by", []):
			who.append(game.staff_name(String(x)))
		var line: String = (tr("caught by %s") % ", ".join(who)) if not who.is_empty() else tr("caught by you")
		col.add_child(_plain(line + "  ·  " + tr("%s ago") % OrderRings.time_text(maxi(1, game.now() - int(bag.get("at", game.now())))), 9, Color(UiPanel.TEXT, 0.65)))
		row.add_child(col)
		var claim: Button = UiStyle.button(tr("Claim"), 11)
		UiStyle.kind(claim, &"primary")
		claim.custom_minimum_size = Vector2(110, 34)
		var bag_id: String = String(bag.id)
		claim.pressed.connect(func() -> void: open_thief_bag(bag_id, thief_name, ""))
		row.add_child(claim)
		w.row(row)


## D1124: a thief's bag in the reward-pack card: Open (thief_bag_open), what was in it, ✕ or Esc to close. `waits_at`:
## where it stays when closed unopened ("" when opened at its post).
func open_thief_bag(bag_id: String, thief_name: String, waits_at: String) -> void:
	var card: CanvasLayer = (load("res://src/ui/game/thief_bag_card.gd") as GDScript).new()
	card.set(&"thief_name", thief_name)
	card.set(&"waits_at", waits_at)
	card.set(&"opener", func() -> BackendResult:
		var r: BackendResult = await ask(&"thief_bag_open", {"id": bag_id})
		if r.accepted:
			_sound(&"coin")
			_refresh_window()
		return r)
	_show_overlay(card, Signal(card, &"closed"), true)


func _bags_tag(uid: String) -> Dictionary:
	var n: int = ThiefRules.bags_at(game, uid).size()
	return {"n": n, "colour": Color("ffd27a"), "icons": []}


## A guard post's name: the town's own (the bansho), or "Guard post 2"… in the order they were built.
func post_name(uid: String) -> String:
	var n: int = 0
	for p: Dictionary in ThiefRules.posts(game):
		if String(p.id) == ThiefRules.TOWN_POST:
			if String(p.uid) == uid:
				return tr("Town guard post")
			continue
		n += 1
		if String(p.uid) == uid:
			return tr("Guard post %d") % n
	return tr("Guard post")


## D1122: a guard post's guards (at most guards_per_post), guards free or at other posts to move here, and guards to
## hire straight to this post. The area it secures, on top.
func _guard_post_tab(w: CatalogWindow, uid: String) -> void:
	var cfg: EventsConfig = ThiefRules.config()
	var job: String = ThiefRules.job_for_post(game, uid)
	var here: Array[String] = ThiefRules.guards_at(game, uid)
	w.note(tr("Secures the area within %d m round it: its guards go round it day and night and chase any thief there. Up to %d guards.") % [int(cfg.post_radius), cfg.guards_per_post])
	w.row(Icons.amount("guard", tr("Guards here: %d/%d") % [here.size(), cfg.guards_per_post], 22.0, Color("ffd27a")))
	for who: String in here:
		var row: HBoxContainer = _staff_pick_row(who, _plain(tr("On rounds"), 10, Color("9fd88a")))
		var off: Button = UiStyle.night_button(tr("Take off"), 9)
		var wk: String = who
		off.pressed.connect(func() -> void:
			await _assign(wk, "")
			_refresh_window())
		row.add_child(off)
		w.row(row)
	var room: bool = here.size() < cfg.guards_per_post
	if not room:
		w.note(tr("This post is full: build another guard post (Build, Services) for more guards."))
	else:  # (D1124, the owner: "the ones to hire on top, the other guards at the bottom")
		for d: StaffData in game.staff_types.values():
			if d.role != StaffData.Role.GUARD:
				continue
			var dd: StaffData = d
			var row := HBoxContainer.new()
			row.add_theme_constant_override(&"separation", 12)
			var tex: Texture2D = CustomerBook.portrait(d.id)
			row.add_child(_row_picture(tex if tex != null else Icons.line_texture("guard"), 44.0, Color(1, 1, 1, 0.6)))
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_child(_plain(tr(d.display_name), 12))
			col.add_child(_plain(tr(d.description), 9, Color(UiPanel.TEXT, 0.65)))
			row.add_child(col)
			row.add_child(Icons.amount("coin", tr("%d a day") % d.wage, 20.0))
			var hire: Button = UiStyle.button(tr("Hire here") + "  " + Money.t("%d銭") % d.hire_cost, 10)
			UiStyle.kind(hire, &"primary")
			hire.disabled = d.unlock_level > game.level
			if hire.disabled:
				hire.tooltip_text = tr("Opens at Town level %d") % d.unlock_level
			hire.pressed.connect(func() -> void:
				await _hire(dd, job)
				_refresh_window())
			row.add_child(hire)
			w.row(row)
	var others: Array[String] = []
	for who: Variant in game.staff:
		var d: StaffData = game.staff_type(String(who))
		if d != null and d.role == StaffData.Role.GUARD and not here.has(String(who)):
			others.append(String(who))
	if not others.is_empty():
		w.row(_plain(tr("Your other guards"), 12, Color("ffd27a")))
		for who: String in others:
			var now_job: String = String(game.staff[who].get("job", ""))
			var row: HBoxContainer = _staff_pick_row(who, _plain(tr("Now: %s") % (_job_name(now_job) if not now_job.is_empty() else tr("No job")), 9, Color(UiPanel.TEXT, 0.7)))
			var put: Button = UiStyle.button(tr("Work here"), 10)
			put.disabled = not room
			var wk: String = who
			put.pressed.connect(func() -> void:
				await _assign(wk, job)
				_refresh_window())
			row.add_child(put)
			w.row(row)


func _lost_found_tab(w: CatalogWindow) -> void:
	var carried: Array = game.lost_items.filter(func(e: Dictionary) -> bool: return bool(e.get("carried", false)))
	var lying: int = game.lost_items.size() - carried.size()
	var intro: Label = _plain(Money.t(tr("Found something around the market? Bring it here. Things turn up on the streets, by the water and near the stalls. Every return earns %d銭 and its owner's thanks (♥ +1).")) % TownServices.LOST_COINS, 10, Color(UiPanel.TEXT, 0.75))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(600, 0)
	w.row(intro)
	if carried.is_empty():
		w.note(tr("You haven't found anything yet.") + "  " + (tr("%d lying about") % lying if lying > 0 else ""))
	for e: Dictionary in carried:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		row.add_child(_row_picture(Icons.best("lost_" + String(e.item)) if Icons.get_icon("lost_" + String(e.item)) != null else Icons.best("bundle"), 44.0))
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(_plain(tr(String(TownServices.BELONGINGS.get(String(e.item), "Letter"))), 12))
		var when: String = tr("found %s ago") % OrderRings.time_text(maxi(1, game.now() - int(e.get("at", game.now()))))
		col.add_child(_plain(tr("%s's") % _who_name(String(e.owner)) + "  ·  " + when if not String(e.owner).is_empty() else when, 9, Color(UiPanel.TEXT, 0.65)))
		row.add_child(col)
		var give: Button = UiStyle.button(tr("Return"), 11)
		UiStyle.kind(give, &"primary")
		give.custom_minimum_size = Vector2(110, 34)
		var id: String = String(e.id)
		give.pressed.connect(func() -> void: _return_lost(id))
		row.add_child(give)
		w.row(row)
	if carried.size() > 1:
		var all: Button = UiStyle.button(tr("Return all") + "  (%d)" % carried.size(), 11)
		all.size_flags_horizontal = Control.SIZE_SHRINK_END
		all.pressed.connect(func() -> void: _return_lost(""))
		w.row(all)
	if not game.lost_returned.is_empty():
		w.note(tr("Returned"))
		for e: Variant in game.lost_returned.slice(0, 6):
			var d: Dictionary = e
			# (D661, the owner: "show the items and the avatar": the thing's picture, then whose face it went back to)
			# (D865, the owner: "the avatars aligned, and the reward the player got": fixed columns, the reward at the end)
			var done := HBoxContainer.new()
			done.add_theme_constant_override(&"separation", 10)
			var thing: String = "lost_" + String(d.item)
			done.add_child(_row_picture(Icons.best(thing) if Icons.get_icon(thing) != null else Icons.best("bundle"), 34.0))
			var what: Label = _plain(tr(String(TownServices.BELONGINGS.get(String(d.item), "Letter"))), 10, UiStyle.GOOD)
			what.custom_minimum_size = Vector2(120, 0)
			what.clip_text = true
			done.add_child(what)
			var arrow: Label = _plain("→", 10, Color(UiPanel.TEXT, 0.6))
			arrow.custom_minimum_size = Vector2(16, 0)
			done.add_child(arrow)
			var owner: String = String(d.get("owner", ""))
			var face := "res://assets/textures/portraits/%s.png" % owner
			var face_box := Control.new()  # (the same place for every face, a face or not)
			face_box.custom_minimum_size = Vector2(38, 38)
			if not owner.is_empty() and ResourceLoader.exists(face):
				var pic: Control = _row_picture(load(face) as Texture2D, 34.0, Color("ffd27a"))
				face_box.add_child(pic)
			done.add_child(face_box)
			var who_l: Label = _plain(_who_name(owner) if not owner.is_empty() else "—", 10, UiStyle.GOOD)
			who_l.custom_minimum_size = Vector2(110, 0)
			who_l.clip_text = true
			done.add_child(who_l)
			var reward: Array[String] = [Money.t("+%d銭") % int(d.get("coins", TownServices.LOST_COINS))]
			if int(d.get("kokorozuke", 0)) > 0:
				reward.append(Money.t("+%d心付") % int(d.kokorozuke))
			if int(d.get("hearts", 1 if not owner.is_empty() else 0)) > 0:
				reward.append("♥ +1")
			reward.append("+%d XP" % int(d.get("xp", 5)))
			done.add_child(_plain("  ".join(reward), 10, Color("ffd27a")))
			w.row(done)


func _return_lost(id: String = "") -> void:
	var r: BackendResult = await ask(&"return_lost", {"id": id} if not id.is_empty() else {})
	if not r.accepted:
		return
	hud.bubble.close()
	_refresh_window()
	_sound(&"fanfare")
	var names: PackedStringArray = []
	for who: Variant in r.data.owners:
		names.append(_who_name(String(who)))
		_check_new_chapter(String(who))
	hud.toast(tr("Returned to %s: ♥ +1 each") % ", ".join(names) + Money.t("  +%d銭") % int(r.data.coins)
		+ (Money.t("  +%d心付") % int(r.data.kokorozuke) if int(r.data.kokorozuke) > 0 else ""))


## The pharmacy (D258, the owner: "a story point, and the player can deliver goods to it"): Midori-sensei's herbal
## request (deliver it), and the newest chapter of her story.
func open_pharmacy() -> void:
	guide("pharmacy")
	var w := CatalogWindow.new()
	w.face = CustomerBook.portrait(StringName(TownServices.DOCTOR))
	w.title = tr("Pharmacy") + "  ·  " + _who_name(TownServices.DOCTOR) + "   " + _hearts_text(TownServices.DOCTOR)
	w.tabs = [["herbs", tr("Herbal request"), _pharmacy_tab], ["scroll", tr("Story"), func(win: CatalogWindow) -> void: _npc_story(win, TownServices.DOCTOR)]]
	open_window(w)


func _pharmacy_tab(w: CatalogWindow) -> void:
	if not game.herbal.has("item"):
		w.note(tr("No request right now: Midori-sensei will need something again soon."))
	else:
		var item: ItemData = game.items.get(StringName(String(game.herbal.item))) as ItemData
		var have: int = game.count(StringName(String(game.herbal.item)))
		var n: int = int(game.herbal.count)
		w.note(tr("Midori-sensei needs %d %s for her remedies.") % [n, tr(item.display_name) if item != null else String(game.herbal.item)])
		w.card(String(game.herbal.item), "%d / %d" % [have, n], Money.t("+%d銭") % int(game.herbal.coins) + "  ♥ +1", have >= n, func() -> void:
			var r: BackendResult = await ask(&"deliver_herbal", {})
			if r.accepted:
				_sound(&"fanfare")
				hud.toast(tr("Midori-sensei thanks you.") + Money.t("  +%d銭  ♥") % int(r.data.coins))
				_check_new_chapter(TownServices.DOCTOR))
	var pages: Array[StoryPage] = StoryPage.pages_for(StringName(TownServices.DOCTOR))
	var open_n: int = StoryPage.open_count(StringName(TownServices.DOCTOR), game.hearts_total(TownServices.DOCTOR))
	if open_n > 0:
		w.note(tr(pages[open_n - 1].text))


## The fishermen on the banks (polish-02 #32/#33): each seated where the land meets his water, facing it, fishing
## with his rod (FisherRig), his creel, net rack and boat round him; the two from the start by the lake's lanterns,
## one more at each plot by the water once the player hires him; an empty spot waits at owned plots ("Fisherman
## wanted"). They sell part of the day's catch cheaply.


func _show_fishers(market: MarketBase) -> void:
	# D656 (the owner: "remove the market's fishermen; Old Tetsu at every water part bought, hired there, one a part"):
	# the old sellers by the water are gone (paid back once); Old Tetsu stands at each part, or fishes there once hired
	if not game.fishers_refunded:
		var rf: BackendResult = await ask(&"refund_fishers", {})
		if rf.accepted and int(rf.data.coins) > 0:
			hud.toast(Money.t(tr("The old fishermen have gone: their hire, %d銭, is paid back.")) % int(rf.data.coins))
	_show_tetsu(market)


# --- Old Tetsu at the market's water parts (D656) ------------------------------------------------------------------

const TETSU_MODEL: String = "res://assets/models/characters/c08_tetsu/char_customer_c08_tetsu.glb"
const TETSU_LINES: Array = ["I'm Old Tetsu, a fisherman.", "Hire me: I'll fish this water for you.", "The fish are biting today!",  # i18n
	"Forty years on this water. I know where they hide."]  # i18n
var _tetsu: Dictionary = {}        # part -> {node, rig, state, seat, dir, busy}
var _tetsu_ended_told: Dictionary = {}  # part -> true: told his hire ran out (D717)


func _show_tetsu(market: MarketBase) -> void:
	if market.terrain == null:
		return
	var parts: Dictionary = MarketRules.water_plots(market.terrain)
	for part: Variant in _tetsu.keys():
		if not game.water_plots.has(String(part)):
			_drop_tetsu(String(part))
	for id: Variant in game.water_plots:
		var part: String = String(id)
		if part.begins_with("farm_") or not parts.has(part):
			continue
		var state: String = "hired" if game.tetsu.has(part) and TownServices.tetsu_hired(game, game.tetsu[part]) else "free"
		var e: Dictionary = _tetsu.get(part, {})
		if not e.is_empty() and String(e.state) != state:
			_drop_tetsu(part)
			e = {}
		if e.is_empty():
			var seat: Array = _shore_seat(market, parts[part].centre)
			if seat.is_empty():
				continue
			e = _add_tetsu(market, part, state, seat[0], seat[1], String(parts[part].get("water", "")) == "sea")
			_tetsu[part] = e
		_tetsu_look(market, part, e)
	market.busy_ids[&"c08_tetsu"] = true  # (at the water: never also a customer)


func _add_tetsu(market: MarketBase, part: String, state: String, seat: Vector3, dir: Vector3, at_sea: bool = false) -> Dictionary:
	var c := MarketCharacter.new()
	c.name = "tetsu_" + part
	c.model_scene = load(TETSU_MODEL) as PackedScene
	c.lighting = market.lighting
	c.pause_seconds = 0.0
	c.shown = MarketCharacter.Shown.ALWAYS
	c.position = seat
	market.add_child(c)
	c.rotation.y = atan2(dir.x, dir.z)
	c.face_point = seat + dir * 5.0
	var e: Dictionary = {"node": c, "rig": null, "state": state, "seat": seat, "dir": dir, "busy": false, "chat": null, "line": 0, "t": 0.0,
		"dock": seat}
	if state == "hired" and at_sea:
		# D935 (the owner: "he stands on the water: a boat for him, he fishes from it; a full bag, the boat goes to the
		# shore, then he walks to the shops"): his rowboat out on the water, him sitting in it
		var out: Vector3 = _boat_spot(market, seat, dir)
		var sit := Vector3(out.x, LookDev.WATER_LEVEL + 0.2 - 0.14, out.z)
		c.position = sit
		c.set_meta(&"in_boat", true)
		e.seat = sit
		e.boat_at = out
		c.play_action(&"sit_ground")
		var rig := FisherRig.new()
		rig.name = "Rig_tetsu_" + part
		rig.character = c
		rig.water_dir = dir
		rig.water_level = LookDev.WATER_LEVEL
		rig.on_boat = true
		market.add_child(rig)
		rig.build(out, market.walk_height)
		e.rig = rig
	elif state == "hired":  # (D942, the owner: "the one on the pond is fine, he can sit to fish": the river and the lake: on the bank)
		c.play_action(&"sit_ground")
		var bank_rig := FisherRig.new()
		bank_rig.name = "Rig_tetsu_" + part
		bank_rig.character = c
		bank_rig.water_dir = dir
		bank_rig.water_level = LookDev.WATER_LEVEL
		market.add_child(bank_rig)
		bank_rig.build(seat, market.walk_height)
		e.rig = bank_rig
	else:
		# (D935: a step up the bank, on dry ground: never at the water's edge, feet in the waves)
		var dry: Vector3 = seat - dir * 1.6
		dry.y = market.walk_height(dry.x, dry.z)
		if dry.y >= LookDev.WATER_LEVEL + 0.25:
			c.position = dry
			e.seat = dry
		c.face_point = (e.seat as Vector3) - dir * 5.0  # (facing the town: he calls to the player)
		var chat := Label3D.new()
		chat.name = "Chat"
		chat.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		chat.font = UiStyle.BODY_FONT
		chat.font_size = 40
		chat.pixel_size = 0.006
		chat.outline_size = 14
		chat.modulate = Color(1.0, 0.97, 0.88)
		chat.outline_modulate = Color(0.16, 0.10, 0.07, 0.92)
		chat.position = Vector3(0, 2.25, 0)
		chat.width = 420.0
		chat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chat.text = tr(String(TETSU_LINES[0])) if not game.tetsu.has(part) else tr("My 30 days are up. Hire me again?")
		c.add_child(chat)
		e.chat = chat
	_fishers["tetsu_" + part] = c
	return e


func _drop_tetsu(part: String) -> void:
	var e: Dictionary = _tetsu.get(part, {})
	for key: String in ["node", "rig"]:
		var n := e.get(key) as Node
		if n != null and is_instance_valid(n):
			n.queue_free()
	_fishers.erase("tetsu_" + part)
	_tetsu.erase(part)


## What shows on him: the chat lines while free; at work by day (or at night with the skill), away at night without it;
## his basket's count over him (level 1).
func _tetsu_look(market: MarketBase, part: String, e: Dictionary) -> void:
	var c := e.node as MarketCharacter
	if c == null or not is_instance_valid(c):
		return
	if String(e.state) == "free" and game.tetsu.has(part):  # (D717: his hire ran out: he asks again, and the player is told once)
		if not _tetsu_ended_told.has(part):
			_tetsu_ended_told[part] = true
			var ask_again: Callable = func() -> void:
				places.switch_to(&"market")
				market.camera.target_position = c.position
				open_tetsu(market, part)
			notify("ready", tr("Old Tetsu's 30 days are up: hire him again to keep him fishing"), ask_again, "", "portrait:c08_tetsu")
		return
	if String(e.state) == "free":
		e.t = float(e.t) + 1.0
		if float(e.t) >= 6.0 and e.chat != null and is_instance_valid(e.chat):
			e.t = 0.0
			e.line = (int(e.line) + 1) % TETSU_LINES.size()
			(e.chat as Label3D).text = tr(String(TETSU_LINES[int(e.line)]))
		return
	var at_work: bool = TownServices.tetsu_at_work(game, part)
	var t: Dictionary = game.tetsu.get(part, {})
	if t.is_empty():
		return
	var n: int = TownServices.basket_count(t)
	if not bool(e.busy):
		c.visible = at_work or n > 0 or not TownServices.tetsu_fishing(t)
	var rig := e.rig as FisherRig
	if rig != null:
		rig.idle = not at_work
	var basket: Dictionary = t.get("basket", {})
	# (D701: a fish over his head while his bag has some, with how many: a click collects them, even while he walks)
	_marker(c, String(basket.keys()[0]) if n > 0 else "", 2.5, "%d/%d" % [n, TownServices.TETSU_BASKET] if n > 0 else "")
	if at_work and not bool(e.busy) and game.now() >= int(t.get("next", 0)):
		_tetsu_fish(market, part, e)
	elif not bool(e.busy) and n >= TownServices.TETSU_BASKET and _tetsu_delivers(market, part) \
			and game.now() >= int(e.get("next_round", 0)):
		_tetsu_round(market, part, e)  # (a full bag at level 3: walked round the places that take his fish)


func _tetsu_fish(market: MarketBase, part: String, e: Dictionary) -> void:
	e.busy = true
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"tetsu_catch", {"part": part}))  # (his own doing: quiet)
	var c := e.node as MarketCharacter
	if not r.accepted or c == null or not is_instance_valid(c):
		e.busy = false
		return
	var fish: String = String(r.data.fish)
	var rig := e.rig as FisherRig
	if rig != null and is_instance_valid(rig):  # (D701: the fish comes up on his line)
		rig.land(Icons.best(fish))
	if places.current == &"market":
		market.float_pop(c.position + Vector3(0, 1.8, 0), fish, "+%d" % int(r.data.count))
	if bool(r.data.get("full", false)):
		await get_tree().create_timer(2.4).timeout  # (the last one off his line first)
		if _tetsu_delivers(market, part):
			await _tetsu_round(market, part, e)
		if TownServices.basket_count(game.tetsu.get(part, {})) > 0:
			var water: String = tr(String(WATER_NAMES.get(String(MarketRules.water_plots(market.terrain).get(part, {}).get("water", "")), "")))
			var go_there: Callable = func() -> void:
				places.switch_to(&"market")
				var en: Dictionary = _tetsu.get(part, {})
				if en.has("node") and is_instance_valid(en.node):
					market.camera.target_position = (en.node as Node3D).position
			notify("ready", tr("Old Tetsu's bag is full (%s): click him to collect his fish") % water + "  ·  " + tr("click to go there"),
				go_there, "", fish)
	e.busy = false


## D701: whether he walks his bag round himself: level 3, and a stall, store or restaurant that takes one of his fish.
func _tetsu_delivers(market: MarketBase, part: String) -> bool:
	var t: Dictionary = game.tetsu.get(part, {})
	if int(t.get("level", 1)) < 3:
		return false
	return not _tetsu_places(market, (t.get("basket", {}) as Dictionary).keys()).is_empty()


## D701: his round with a full bag. D717 (the owner: "some level-3 Tetsu don't go and deliver; a full bag walks to all
## the stalls, stores and restaurants, not just one"): every place that takes any of his fish, the nearest next each
## time, while his bag has some (the player may collect from him on the way); then back to his rod.
func _tetsu_round(market: MarketBase, part: String, e: Dictionary) -> void:
	e.busy = true
	var c := e.node as MarketCharacter
	var rig := e.rig as FisherRig
	if rig != null:
		rig.paused = true
	if c != null and is_instance_valid(c):
		c.stop_action()
	var boat_rig: bool = rig != null and is_instance_valid(rig) and rig.on_boat
	if boat_rig and c != null and is_instance_valid(c):  # (D935: rowed to the shore first, then on foot)
		var landing: Vector3 = (e.dock as Vector3) + (e.dir as Vector3) * 1.4
		await rig.row_to(landing, 3.5)
		if c != null and is_instance_valid(c):
			c.set_meta(&"in_boat", false)
			c.position = e.dock
	var done: Array = []  # (the places visited)
	for _step: int in 16:
		var basket: Dictionary = (game.tetsu.get(part, {}) as Dictionary).get("basket", {})
		if basket.is_empty() or c == null or not is_instance_valid(c):
			break
		var go: BuildingSlot = null
		var best_d: float = INF
		for slot: BuildingSlot in _tetsu_places(market, basket.keys()):
			if done.has(String(slot.id)):
				continue
			var d: float = slot.buy_spot(slot.level).distance_to(c.position)
			if d < best_d:
				best_d = d
				go = slot
		if go == null:
			break
		done.append(String(go.id))
		var door: Vector3 = go.buy_spot(go.level)
		await _tetsu_walk(market, c, door)
		if c == null or not is_instance_valid(c):
			break
		for f: Variant in ((game.tetsu.get(part, {}) as Dictionary).get("basket", {}) as Dictionary).keys():
			if not _tetsu_takes(market, go, String(f)):
				continue
			var have: int = int(((game.tetsu.get(part, {}) as Dictionary).get("basket", {}) as Dictionary).get(f, 0))
			if have <= 0:
				continue  # (the player collected them on the way)
			var h: BackendResult = await Backend.submit(BackendRequest.new(&"tetsu_hand", {"part": part, "fish": String(f), "count": have}))
			if not h.accepted:
				continue
			var r: BackendResult = await Backend.submit(BackendRequest.new(&"stock", {"store": String(go.id), "item": String(f),
				"count": int(h.data.count), "level": go.level, "by": "tetsu"}))
			if r.accepted:
				if places.current == &"market":
					market.float_pop(door + Vector3(0, 1.8, 0), String(f), "+")
			# (what the shelf had no room for stays in the storehouse: the player's)
	if c != null and is_instance_valid(c):
		await _tetsu_walk(market, c, (e.dock if boat_rig else e.seat) as Vector3)
	if boat_rig and c != null and is_instance_valid(c) and rig != null and is_instance_valid(rig):  # (D935: back out in his boat)
		c.set_meta(&"in_boat", true)
		c.position = Vector3(rig.boat.global_position.x, (e.seat as Vector3).y, rig.boat.global_position.z) if rig.boat != null else e.seat
		c.rotation.y = atan2((e.dir as Vector3).x, (e.dir as Vector3).z)
		c.play_action(&"sit_ground")
		await rig.row_to(e.boat_at as Vector3, 3.5)
	if c != null and is_instance_valid(c):
		c.position = e.seat
		c.rotation.y = atan2((e.dir as Vector3).x, (e.dir as Vector3).z)
		c.face_point = (e.seat as Vector3) + (e.dir as Vector3) * 5.0
		c.play_action(&"sit_ground")
	if rig != null and is_instance_valid(rig):
		rig.paused = false
	# (every place full: he waits by his rod and tries again in a minute; the player may collect them meanwhile)
	if TownServices.basket_count(game.tetsu.get(part, {})) >= TownServices.TETSU_BASKET:
		e.next_round = game.now() + 60
	e.busy = false


## D717: every place (stall, store, restaurant) that takes one of these fish.
func _tetsu_places(market: MarketBase, fish: Array) -> Array[BuildingSlot]:
	var out: Array[BuildingSlot] = []
	if market.layout == null:
		return out
	for slot: BuildingSlot in market.layout.buildings:
		for f: Variant in fish:
			if _tetsu_takes(market, slot, String(f)):
				out.append(slot)
				break
	return out


func _tetsu_takes(_market: MarketBase, slot: BuildingSlot, fish: String) -> bool:
	var item: ItemData = game.items.get(StringName(fish)) as ItemData
	var t: TownBuildingData = game.lot_type(slot.id)
	if item == null or t == null or not slot.in_menu:
		return false
	return game.family_of(String(slot.id)) == String(item.store) \
		or (StallKitchen.is_kitchen(game, t.id) and StallKitchen.ingredients(game, t.id).has(fish))


## D717: a walk that always goes somewhere: the dry way when there is one, else the town's own paths (his seat at the
## water's edge could find no dry way at all, and he never left it); arrived near enough, or after a fair while.
func _tetsu_walk(market: MarketBase, c: MarketCharacter, to: Vector3) -> bool:
	var way: PackedVector3Array = market.dry_route(c.position, to)
	if way.is_empty() or Vector2(way[way.size() - 1].x - to.x, way[way.size() - 1].z - to.z).length() > 1.5:
		way = PackedVector3Array()
		if market.layout != null and not market.layout.walk_points.is_empty():
			for p: Vector2 in market.layout.path(Vector2(c.position.x, c.position.z), Vector2(to.x, to.z)):
				way.append(Vector3(p.x, 0, p.y))
		way.append(to)
	c.walk(way, true)
	var end: Vector3 = way[way.size() - 1]
	var waited: float = 0.0
	var most: float = 12.0 + Vector2(c.position.x - to.x, c.position.z - to.z).length() * 1.2
	while waited < most and is_instance_valid(c) and Vector2(c.position.x - end.x, c.position.z - end.z).length() > 1.2:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	if is_instance_valid(c):
		c.walk(PackedVector3Array())
	return waited < most


## D723 (the owner: "make a proper modal for Tetsu"): his window: Old Tetsu (how he is, his bag fish by fish, Collect,
## Hire when his days are up, his level and training), What to catch (from the Fish Book), Night fishing (what it
## needs, have / need, and Teach).
## D913: to the market, the view on Old Tetsu at its water (the one hired, else the first), the arrow over him.
## D951: to the market, the view on a part of its water the player has (the open water, not a farm part), an arrow
## over it: a rod in hand, a click there fishes.
## D1101: a fishing challenge's plan, in the buttons' order: Tetsu (there, not hired), the market's water (not bought),
## then fishing at the market and on the farm.
func _fish_plan() -> Array:
	var market_parts: Array = game.water_plots.filter(func(k: Variant) -> bool: return not String(k).begins_with("farm_"))
	var out: Array = []
	if market_parts.any(func(k: Variant) -> bool:
			return not game.tetsu.has(String(k)) or not TownServices.tetsu_hired(game, game.tetsu[String(k)])):
		out.append("First, hire Old Tetsu by the market's water: he fishes it for you.")  # i18n
	if market_parts.is_empty():
		out.append("Buy a part of the market's water at the land office.")  # i18n
	out.append("Fish at the market's water and on the farm's: each has its own catches.")  # i18n
	return out


## D1101: the farm's water, pointed at, to fish there (always allowed: the farm's own waters).
func _go_farm_water() -> void:
	await _arrive(&"farm")
	var farm := places.places.get(&"farm") as PlaceBase
	if farm == null or farm.terrain == null:
		return
	var parts: Dictionary = MarketRules.farm_water_plots(farm.terrain)
	if parts.is_empty():
		return
	var pick: String = String(parts.keys()[0])
	for k: Variant in game.water_plots:  # (a part of it the player has, first)
		if parts.has(String(k)):
			pick = String(k)
			break
	var c: Vector2 = parts[pick].centre
	var mark := Node3D.new()
	mark.name = "FishHere"
	farm.add_child(mark)
	mark.global_position = Vector3(c.x, LookDev.WATER_LEVEL, c.y)
	farm.camera.target_position = Vector3(c.x, 0.0, c.y)
	_point_world(mark)
	hud.toast(tr("A rod in hand (Tools), click this water to fish."))
	get_tree().create_timer(12.0).timeout.connect(func() -> void:
		if is_instance_valid(mark):
			mark.queue_free())


func _go_market_water() -> void:
	await _arrive(&"market")
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.terrain == null:
		return
	var parts: Dictionary = MarketRules.water_plots(market.terrain)
	for k: Variant in game.water_plots:
		if String(k).begins_with("farm_") or not parts.has(String(k)):
			continue
		var c: Vector2 = parts[String(k)].centre
		var mark := Node3D.new()
		mark.name = "FishHere"
		market.add_child(mark)
		mark.global_position = Vector3(c.x, LookDev.WATER_LEVEL, c.y)
		_point_world(mark)
		hud.toast(tr("A rod in hand (Tools), click this water to fish."))
		get_tree().create_timer(12.0).timeout.connect(func() -> void:
			if is_instance_valid(mark):
				mark.queue_free())
		return


func _go_tetsu(to_hire: bool = false) -> void:
	close_window()
	await _arrive(&"market")
	var market := places.places.get(&"market") as MarketBase
	var best: Node3D = null
	for part: Variant in _tetsu:
		var n := (_tetsu[part] as Dictionary).get("node") as Node3D
		var hired: bool = game.tetsu.has(part) and TownServices.tetsu_hired(game, game.tetsu[part])
		if n != null and is_instance_valid(n) and (best == null or hired != to_hire):  # (D1101: to hire, one not hired)
			best = n
	if best == null or market == null:
		hud.toast(tr("Old Tetsu waits by the market's water once a part of it is yours."))
		return
	market.camera.target_position = Vector3(best.global_position.x, 0.0, best.global_position.z)
	market.camera.target_zoom = minf(market.camera.target_zoom, 0.3)
	_point_world(best)


func open_tetsu(market: MarketBase, part: String) -> void:
	var e: Dictionary = _tetsu.get(part, {})
	if (e.get("node") as Node3D) == null:
		return
	var info: Dictionary = MarketRules.water_plots(market.terrain).get(part, {})
	_tetsu_pick = (game.tetsu.get(part, {}) as Dictionary).get("order", []).duplicate()
	var w := CatalogWindow.new()
	w.title = tr("Old Tetsu") + "  ·  " + tr(String(WATER_NAMES.get(String(info.get("water", "")), "")))
	w.face = load("res://assets/textures/portraits/c08_tetsu.png") as Texture2D if ResourceLoader.exists("res://assets/textures/portraits/c08_tetsu.png") else null
	w.info_for = open_info
	w.tabs = [["fishing_rod", tr("Old Tetsu"), func(win: CatalogWindow) -> void: _fill_tetsu_main(win, market, part)],
		["ayu", tr("What to catch"), func(win: CatalogWindow) -> void: _fill_tetsu_order(win, market, part)],
		["daynight", tr("Night fishing"), func(win: CatalogWindow) -> void: _fill_tetsu_night(win, part)]]
	open_window(w)


func _fill_tetsu_main(w: CatalogWindow, _market: MarketBase, part: String) -> void:
	var t: Dictionary = game.tetsu.get(part, {})
	var hired: bool = not t.is_empty() and TownServices.tetsu_hired(game, t)
	var n: int = TownServices.basket_count(t) if not t.is_empty() else 0
	var level: int = int(t.get("level", 1))
	if not hired:  # (D717: hired again only once his 30 days are over)
		var ask_l: Label = _wrapped(tr("My 30 days are up. Hire me again?") if not t.is_empty() else
			tr("A fisherman. Hire him for 30 days and he fishes this part of the water by day, until his bag holds 12; you collect his catch."), 12, Color("ffd27a"))
		ask_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.row(ask_l)
		var hire_b: Button = UiStyle.button(tr("Hire for 30 days") + "  ·  " + Money.t("%d銭") % TownServices.TETSU_HIRE, 12)
		hire_b.icon = Icons.best("person")
		hire_b.add_theme_constant_override(&"icon_max_width", 24)
		hire_b.disabled = game.coins < TownServices.TETSU_HIRE
		hire_b.pressed.connect(func() -> void:
			var r: BackendResult = await ask(&"hire_tetsu", {"part": part})
			if r.accepted:
				_tetsu_ended_told.erase(part)
				_sound(&"chime")
				hud.toast(tr("Old Tetsu fishes here for %d days.") % TownServices.tetsu_days_left(game, game.tetsu[part]))
				_refresh_window())
		w.row(hire_b)
	else:
		var facts := HFlowContainer.new()
		facts.add_theme_constant_override(&"h_separation", 22)
		facts.add_child(Icons.amount("star", tr("Level %d") % level, 26.0, UiPanel.TEXT))
		facts.add_child(Icons.amount("clock", tr("Hired: %d days left.") % TownServices.tetsu_days_left(game, t), 26.0, UiPanel.TEXT))
		facts.add_child(Icons.amount("daynight", tr("Fishes by day and night.") if bool(t.get("night", false)) else tr("Fishes by day only."), 26.0, UiPanel.TEXT))
		facts.set_meta(&"no_card", true)
		w.row(facts)
		var does: Label = _wrapped([tr("Level 1: he fishes until his bag holds 12, then waits for you to collect it."),
			tr("Level 2: quicker, and two kinds to order."),
			tr("Level 3: quicker still; with a full bag he walks his fish to the stores, stalls and restaurants that take them.")][level - 1], 10, Color(UiPanel.TEXT, 0.8))
		does.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.row(does)
	if t.is_empty():
		return
	# his bag, fish by fish
	w.row(_plain((tr("Fishing: %d of %d in his bag.") if TownServices.tetsu_fishing(t) else tr("His bag is full: %d of %d.")) % [n, TownServices.TETSU_BASKET],
		12, Color("ffd27a")))
	var bag := HFlowContainer.new()
	bag.add_theme_constant_override(&"h_separation", 16)
	bag.add_theme_constant_override(&"v_separation", 8)
	for f: Variant in (t.get("basket", {}) as Dictionary):
		var fish_b := HBoxContainer.new()  # (each fish big enough to see: its picture, name and how many)
		fish_b.add_theme_constant_override(&"separation", 8)
		var fp := TextureRect.new()
		fp.texture = Icons.best(String(f))
		fp.custom_minimum_size = Vector2(52, 52)
		fp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fish_b.add_child(fp)
		var fl: Label = _plain(_thing_name(String(f)) + "  ×%d" % int(t.basket[f]), 12, UiPanel.TEXT)
		fl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fish_b.add_child(fl)
		bag.add_child(fish_b)
	if n == 0:
		bag.add_child(_plain(tr("Empty for now."), 10, Color(UiPanel.TEXT, 0.6)))
	bag.set_meta(&"no_card", true)
	w.row(bag)
	if n > 0:
		var take: Button = UiStyle.button(tr("Collect") + "  ×%d" % n, 12)
		take.icon = Icons.best("storehouse")
		take.add_theme_constant_override(&"icon_max_width", 24)
		take.pressed.connect(func() -> void:
			var rc: BackendResult = await ask(&"tetsu_collect", {"part": part})
			if rc.accepted:
				_sound(&"harvest")
				for f: Variant in (rc.data.items as Dictionary):
					hud.fly(String(f), get_viewport().get_visible_rect().size * 0.5, "storehouse", mini(4, int(rc.data.items[f])))
				_refresh_window())
		w.row(take)
	if hired and level < 3:  # (his training)
		var cost: int = TownServices.TETSU_LEVEL_COST[level + 1]
		var train: Button = UiStyle.button(tr("Train to level %d") % (level + 1) + "  ·  " + Money.t("%d銭") % cost, 11)
		train.icon = Icons.best("star")
		train.add_theme_constant_override(&"icon_max_width", 22)
		train.disabled = game.coins < cost
		train.pressed.connect(func() -> void:
			var rl: BackendResult = await ask(&"tetsu_level", {"part": part})
			if rl.accepted:
				_sound(&"fanfare")
				hud.toast(tr("Old Tetsu is level %d now.") % int(rl.data.level))
				_refresh_window())
		w.row(train)


func _fill_tetsu_night(w: CatalogWindow, part: String) -> void:
	var t: Dictionary = game.tetsu.get(part, {})
	if bool(t.get("night", false)):
		w.note(tr("Old Tetsu fishes by lantern light at night now."))
		return
	if t.is_empty():
		w.note(tr("Hire him first."))
		return
	w.row(_plain(tr("Night fishing needs:"), 12, Color("ffd27a")))
	var bad := Color(1.0, 0.5, 0.45)
	var can: bool = game.fox >= TownServices.TETSU_NIGHT_FOX
	var needs := HFlowContainer.new()
	needs.add_theme_constant_override(&"h_separation", 20)
	needs.add_child(Icons.amount("kokorozuke", "%d/%d" % [mini(game.fox, TownServices.TETSU_NIGHT_FOX), TownServices.TETSU_NIGHT_FOX], 32.0,
		UiStyle.GOOD if game.fox >= TownServices.TETSU_NIGHT_FOX else bad))
	for id: Variant in TownServices.TETSU_NIGHT_ITEMS:
		var have: int = game.count(StringName(String(id)))
		var want: int = int(TownServices.TETSU_NIGHT_ITEMS[id])
		can = can and have >= want
		needs.add_child(Icons.amount(String(id), "%d/%d" % [mini(have, want), want], 32.0, UiStyle.GOOD if have >= want else bad))
	needs.set_meta(&"no_card", true)
	w.row(needs)
	var teach: Button = UiStyle.button(tr("Teach night fishing"), 12)
	teach.icon = Icons.best("daynight")
	teach.add_theme_constant_override(&"icon_max_width", 22)
	teach.disabled = not can
	teach.pressed.connect(func() -> void:
		var rn: BackendResult = await ask(&"tetsu_night", {"part": part})
		if rn.accepted:
			_sound(&"fanfare")
			hud.toast(tr("Old Tetsu fishes by lantern light at night now."))
			_refresh_window())
	w.row(teach)


## Where to sit by the water near a point: [seat (on dry land at the very edge), the flat way to the water]; [] none.
## D935: where his boat lies: out from the bank along `dir`, on water deep enough (else a few metres out).
func _boat_spot(market: MarketBase, seat: Vector3, dir: Vector3) -> Vector3:
	for k: int in range(8, 21):
		var p: Vector3 = seat + dir * (float(k) * 0.5)
		if market.walk_height(p.x, p.z) < LookDev.WATER_LEVEL - 0.6:
			var q: Vector3 = p + dir * 1.5  # (a little further: clear of the bank)
			return Vector3(q.x, LookDev.WATER_LEVEL, q.z)
	var f: Vector3 = seat + dir * 5.0
	return Vector3(f.x, LookDev.WATER_LEVEL, f.z)


func _shore_seat(market: MarketBase, near: Vector2) -> Array:
	var water: float = LookDev.WATER_LEVEL
	var best: Array = []
	var best_d: float = INF
	for r: int in range(0, 34, 2):
		for k: int in maxi(1, r * 3):
			var a: float = TAU * float(k) / float(maxi(1, r * 3))
			var p: Vector2 = near + Vector2(cos(a), sin(a)) * float(r)
			var h: float = market.walk_height(p.x, p.y)
			if h < water + 0.12:
				continue
			for d: int in 8:  # (water within two metres, deep enough for a line)
				var b: float = TAU * float(d) / 8.0
				var q: Vector2 = p + Vector2(cos(b), sin(b)) * 2.0
				if market.walk_height(q.x, q.y) < water - 0.35:
					var dist: float = p.distance_to(near)
					if dist < best_d:
						best_d = dist
						best = [Vector3(p.x, h, p.y), Vector3(cos(b), 0, sin(b))]
					break
		if not best.is_empty():
			return best
	return best


func _fisher_at(_market: MarketBase, _point: Vector3) -> String:
	return _id_under(_fishers)


## D690 (the owner: "order only what is in the collection book; his level decides how many kinds at once"): his water's
## catches as cards: those the player has caught can be chosen (up to his level's number), the others shown as "？"
## ("catch it yourself first").
var _tetsu_pick: Array = []


func open_tetsu_order(market: MarketBase, part: String) -> void:
	_tetsu_pick = (game.tetsu.get(part, {}) as Dictionary).get("order", []).duplicate()
	open_tetsu(market, part)
	if _window != null:
		_window.show_tab(1)


func _fill_tetsu_order(w: CatalogWindow, market: MarketBase, part: String) -> void:
	var t: Dictionary = game.tetsu.get(part, {})
	var info: Dictionary = MarketRules.water_plots(market.terrain).get(part, {})
	var most: int = TownServices.tetsu_kinds(int(t.get("level", 1)))
	w.note(tr("Choose up to %d kinds (his level). Only what is in your Fish Book: catch new ones yourself first.") % most
		+ "  " + tr("Chosen: %d/%d") % [_tetsu_pick.size(), most])
	w.note(tr("About half of what he catches is what you chose; the rest is his usual catch."))  # (D755)
	for item: ItemData in _sorted_items(ItemData.Kind.FISH):
		if String(item.water) != String(info.get("water", "")):
			continue
		var known: bool = int(game.lifetime.get("catch_" + String(item.id), 0)) > 0
		var id: String = String(item.id)
		var chosen: bool = _tetsu_pick.has(id)
		# (D739, the owner: "this Tetsu doesn't go to deliver his fish: why?": his bag was full of pond turtles, which no
		# shop sells: such a catch is marked, so the player knows they collect it themselves)
		var no_shop: bool = known and _tetsu_places(market, [id]).is_empty()
		var c: Button = w.card(id, tr(item.display_name) if known else "？", ((tr("Chosen") if chosen else tr("Choose"))
			+ ("  ·  " + tr("you collect") if no_shop else "")) if known
			else tr("Catch it yourself first"), known and (chosen or _tetsu_pick.size() < most), func() -> void:
				if _tetsu_pick.has(id):
					_tetsu_pick.erase(id)
				elif _tetsu_pick.size() < most:
					_tetsu_pick.append(id)
				await ask(&"tetsu_order", {"part": part, "fish": _tetsu_pick})
				_refresh_window(), UiStyle.GOOD if chosen else (FishCatchCard.RARITY_COLOURS.get(item.rarity, Color.WHITE) as Color))
		if not known:
			for pic: Node in c.find_children("*", "TextureRect", true, false):
				(pic as TextureRect).modulate = Color(0.12, 0.12, 0.2, 0.85)
		if no_shop:
			c.tooltip_text = tr(item.display_name) + "\n" + tr("No shop takes it: you collect")
		if chosen:  # (D701, the owner: "the selected ones aren't clear: highlight them"): a green glowing frame and a tick
			_mark_chosen(c)


## D701: a chosen card: its frame green and glowing, a tick at its top left.
static func _mark_chosen(c: Button) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.2, 0.42, 0.24, 0.5)
		box.border_color = UiStyle.GOOD
		box.set_border_width_all(3)
		box.set_corner_radius_all(14)
		box.shadow_color = Color(UiStyle.GOOD, 0.45)
		box.shadow_size = 10
		box.anti_aliasing = true
		c.add_theme_stylebox_override(state, box)
	var tick := TextureRect.new()
	tick.name = "ChosenTick"
	tick.texture = Icons.line_texture("check")
	tick.material = Icons.glow_material(&"active")
	tick.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tick.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tick.position = Vector2(10, 10)
	tick.size = Vector2(28, 28)
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(tick)


# --- the sea's ships (D259) ---------------------------------------------------------------------------------------------

## Polish-02 #36 (the owner: "the big trade ship much bigger and beautiful: a realistic old Japanese merchant ship,
## sengoku-bune style"): both trade ships are sengoku-bune (about 22 m), the trader's a little smaller.
const SHIP_MODELS: Dictionary = {"cargo": "res://assets/models/world/ship_sengoku_b.glb", "trader": "res://assets/models/world/ship_sengoku_b.glb"}
const SHIP_SCALE: Dictionary = {"cargo": 1.0, "trader": 0.8}
const SHIP_NAMES: Dictionary = {"cargo": "The cargo ship", "trader": "The trader ship"}
const _WORDS_SHIPS: Array = ["The cargo ship", "The trader ship"]  # i18n
var _ship_nodes: Dictionary = {}    # ship -> Node3D
var _ship_spots: Dictionary = {}    # ship -> Vector3 (its berth)
var _ship_told: Dictionary = {}     # "ship:visit:leaving|back" -> true


func _ships_tick() -> void:
	var lux_market := places.places.get(&"market") as MarketBase if places != null else null
	if lux_market != null and lux_market.is_inside_tree():
		_show_luxury_ship(lux_market)
	if not Ships.open(game):
		return
	var market := places.places.get(&"market") as MarketBase if places != null else null
	for ship: String in Ships.SCHEDULE:
		var ph: Dictionary = Ships.phase(ship, game.now())
		var key: String = "%s:%d" % [ship, int(ph.visit)]
		if bool(ph.docked) and not _ship_told.has(key + ":back"):
			_ship_told[key + ":back"] = true
			if game.now() - (int(Ships.SCHEDULE[ship][0]) - int(ph.left)) >= 0:
				var s: String = ship
				notify("ship", tr("%s is in port") % tr(String(SHIP_NAMES[ship])), func() -> void: open_ship(s))
		if bool(ph.docked) and int(ph.left) <= Ships.WARN_BEFORE and not _ship_told.has(key + ":leaving"):
			_ship_told[key + ":leaving"] = true
			var s2: String = ship
			notify("ship", tr("%s leaves in 5 minutes") % tr(String(SHIP_NAMES[ship])), func() -> void: open_ship(s2))
		if market != null and market.is_inside_tree():
			_show_ship(market, ship, ph)
	if market != null and market.is_inside_tree():
		_show_boats(market)


## Polish-04 #27 (the owner: "a luxury ship always sits in the sea, about 4× bigger than the current ship; a big
## beautiful landmark, separate from the trade ships; it must use LOD"): a lord's pleasure ship (gozabune, ~40 m: twice
## the trade ship's length, four times its size on the water) lies at anchor off the port, all the time, rocking
## gently. Its meshes are merged (few draw calls) and carry the import's LOD levels; past 260 m it is not drawn.
const LUXURY_SHIP: String = "res://assets/models/world/ship_gozabune_a.glb"
const LUXURY_AT: Vector2 = Vector2(84.0, 56.0)  # (~33 m off the shore, south-east of the port: in the camera's reach)
var _luxury: Node3D = null


func _show_luxury_ship(market: MarketBase) -> void:
	if _luxury == null or not is_instance_valid(_luxury):
		var scene := load(LUXURY_SHIP) as PackedScene
		if scene == null:
			return
		_luxury = scene.instantiate()
		_luxury.name = "LuxuryShip"
		market.add_child(_luxury)
		market.set_glows(_luxury, ToonMaterials.apply(_luxury))
		MeshMerge.merge(_luxury)
		for mi: Node in _luxury.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).visibility_range_end = 260.0
			(mi as GeometryInstance3D).lod_bias = 0.6  # (its far LODs a little sooner: it is big on screen)
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # (on the water: no shadow to see)
		_luxury.rotation.y = 0.75  # (broadside to the town: its bow along the shore, a little turned)
		_luxury.position = Vector3(LUXURY_AT.x, LookDev.WATER_LEVEL + 0.2, LUXURY_AT.y)
		_light_luxury_ship()


## D413 (the owner 12 Dec: "add a light glow to the mother ship at the sea"): warm lanterns along the pleasure ship,
## lit from evening to dawn: small bright globes (the glow's bloom takes them) and a soft light round each on the deck
## and the water. Along its longest side, at its deck's height.
var _luxury_lights: Array[Node3D] = []


func _light_luxury_ship() -> void:
	var box := AABB()
	var first: bool = true
	for m: Node in _luxury.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b: AABB = _luxury.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var along_x: bool = box.size.x >= box.size.z
	var length: float = box.size.x if along_x else box.size.z
	var deck_y: float = box.position.y + box.size.y * 0.42
	var globe := SphereMesh.new()
	globe.radius = 0.4
	globe.height = 0.8
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = Color(1.0, 0.78, 0.45)
	lit.emission_enabled = true
	lit.emission = Color(1.0, 0.62, 0.3)
	lit.emission_energy_multiplier = 6.0
	globe.material = lit
	var n: int = 7
	for i: int in n:
		var f: float = -0.42 + 0.84 * float(i) / float(n - 1)
		var c: Vector3 = box.get_center()
		var at := Vector3(c.x + (f * length if along_x else 0.0), deck_y + (0.6 if i % 2 == 0 else 0.0), c.z + (0.0 if along_x else f * length))
		var lamp := MeshInstance3D.new()
		lamp.mesh = globe
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.position = at
		_luxury.add_child(lamp)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.66, 0.36)
		light.omni_range = 9.0
		light.light_energy = 1.8
		light.shadow_enabled = false
		light.position = at
		_luxury.add_child(light)
		_luxury_lights.append_array([lamp, light])
	_luxury_lit(false)


func _luxury_lit(on: bool) -> void:
	for n: Node3D in _luxury_lights:
		if is_instance_valid(n):
			n.visible = on


func _rock_luxury_ship() -> void:  # (every frame, only while the market is shown)
	if _luxury == null or not is_instance_valid(_luxury) or not _luxury.is_visible_in_tree():
		return
	var t: float = Time.get_ticks_msec() / 1000.0
	var market := _luxury.get_parent() as PlaceBase
	if market != null and market.lighting != null and Engine.get_process_frames() % 30 == 0:  # (D413: lit from evening to dawn)
		var h: float = market.lighting.hour()
		_luxury_lit(h >= 17.5 or h < 6.0)
	_luxury.position.y = LookDev.WATER_LEVEL + 0.2 + 0.08 * sin(t * 0.7)
	_luxury.rotation.z = 0.01 * sin(t * 0.55)


## A ship at its berth by the port while in port, sailing in from the open sea and out again (a few seconds' glide).
func _show_ship(market: MarketBase, ship: String, ph: Dictionary) -> void:
	if not _ship_spots.has(ship):
		var spot: Vector3 = _berth(market, ship)
		if spot == Vector3.INF:
			return
		_ship_spots[ship] = spot
	var node: Node3D = _ship_nodes.get(ship) as Node3D
	if node == null or not is_instance_valid(node):
		var scene := load(String(SHIP_MODELS[ship])) as PackedScene
		if scene == null:
			return
		node = scene.instantiate()
		node.name = "Ship_" + ship
		market.add_child(node)
		market.set_glows(node, ToonMaterials.apply(node))
		MeshMerge.merge(node)
		node.rotation.y = atan2(-Harbour.SEA_DIR.x, -Harbour.SEA_DIR.y) + PI / 2.0  # (#36: alongside the jetty, bow out to sea)
		node.scale = Vector3.ONE * float(SHIP_SCALE.get(ship, 1.0))
		node.position = (_ship_spots[ship] as Vector3) + Vector3(0, 0, 60)
		node.visible = false
		_ship_nodes[ship] = node
	var berth: Vector3 = _ship_spots[ship]
	var want: Vector3 = berth if bool(ph.docked) else berth + Vector3(0, 0, 60)
	if node.position.distance_to(want) > 0.5:
		node.visible = true
		node.position = node.position.move_toward(want, 2.0)  # (2 m a second: it glides in and out)
	elif not bool(ph.docked):
		node.visible = false
	node.position.y = LookDev.WATER_LEVEL + 0.25 + 0.05 * sin(Time.get_ticks_msec() / 900.0)


## A berth in deep water near the port (each ship its own, apart).
func _berth(market: MarketBase, ship: String) -> Vector3:
	if market.harbour != null and market.harbour.berths.has(ship):  # (polish-02 #35: alongside the port's jetty)
		return market.harbour.berths[ship]
	if market.world == null or market.world.grid == null:
		return Vector3.INF
	var grid: MarketGrid = market.world.grid
	var port: Rect2 = (MarketGrid.PLOTS["port"][0] as Rect2)
	var aim: Vector2 = port.get_center() + Vector2(0, port.size.y * 0.5 + 6.0) + (Vector2(-8, 0) if ship == "cargo" else Vector2(10, 0))
	var best := Vector3.INF
	var best_d: float = INF
	for y: int in MarketGrid.SIZE.y:
		for x: int in MarketGrid.SIZE.x:
			var cell := Vector2i(x, y) + MarketGrid.MIN
			if grid.kind(cell) != "deep":
				continue
			var c: Vector2 = grid.center(cell)
			var d: float = c.distance_to(aim)
			var other: Variant = _ship_spots.get("trader" if ship == "cargo" else "cargo")
			if other != null and Vector2((other as Vector3).x, (other as Vector3).z).distance_to(c) < 12.0:
				continue
			if d < best_d:
				best_d = d
				best = Vector3(c.x, 0, c.y)
	return best


# --- polish-02 #36: the fishing boats home from the sea while the cargo ship is away ----------------------------------

var _boat_nodes: Dictionary = {}  # "boat0".. -> Node3D
const BOAT_MODEL: String = "res://assets/models/world/boat_fishing_a.glb"
const _WORDS_BOATS: Array = ["Fishing boats", "Fresh from the sea: %d left", "Back when the cargo ship sails again.",  # i18n
	"The fishing boats are in: fresh sea fish at the port"]  # i18n


func _show_boats(market: MarketBase) -> void:
	if market.harbour == null or market.harbour.moorings.size() < 2:
		return
	var home: bool = Ships.boats_in(game)
	var out := Vector3(Harbour.SEA_DIR.x, 0, Harbour.SEA_DIR.y)
	for k: int in 2:
		var key := "boat%d" % k
		var node: Node3D = _boat_nodes.get(key) as Node3D
		var spot: Vector3 = market.harbour.moorings[k] + Vector3(0, LookDev.WATER_LEVEL, 0)  # (alongside the jetty)
		if node == null or not is_instance_valid(node):
			var scene := load(BOAT_MODEL) as PackedScene
			if scene == null:
				return
			node = scene.instantiate()
			node.name = "FishingBoat%d" % k
			market.add_child(node)
			ToonMaterials.apply(node)
			node.rotation.y = atan2(-out.x, -out.z)
			node.position = spot + out * 70.0
			node.visible = false
			_boat_nodes[key] = node
		var want: Vector3 = spot if home else spot + out * 70.0
		if node.position.distance_to(want) > 0.5:
			node.visible = true
			node.position = node.position.move_toward(want, 2.4)
		elif not home:
			node.visible = false
	var visit: int = int(Ships.phase("cargo", game.now()).visit)
	if home and not _ship_told.has("boats_told:%d" % visit):
		_ship_told["boats_told:%d" % visit] = true
		notify("ship", tr("The fishing boats are in: fresh sea fish at the port"), open_boats)


## D766 (the owner: "the fishing boats: import, export, import requests: the player imports goods and exports their
## own, and asks for up to 3 goods to come next time"): three tabs. Import: the sea's catch and the trader's imports, a
## lot of each this time (what was asked for, three times as many); a click buys. Export: what the boats want from the
## farm this time, each with how many are wanted, sold and in the storehouse, and Sell. Requests: up to 3 goods for next
## time, chosen as cards.
func open_boats(at_tab: int = 0) -> void:
	open_port(at_tab)


## D769 (the owner: "why don't I see import, export, requests?" on the trader ship's window; chose one port window):
## every boat and ship opens the Port: Import, Export and Requests (the fishing boats), the trader ship and the cargo
## ship, each tab saying when its boat is back if it is away. `at_tab`: 0–2 the boats', 3 the trader, 4 the cargo.
func open_port(at_tab: int = 0, highlight: String = "") -> void:
	guide("ship")
	var w := CatalogWindow.new()
	w.highlight = highlight  # (D811: a good's card blinking)
	w.title = tr("Port")
	w.info_for = open_info
	w.tab_width = 170.0
	w.tabs = [["ship", tr("Import"), _fill_boats_import], ["boat_stall", tr("Export"), _fill_boats_export],
		["orders", tr("Requests"), _fill_boats_requests],
		["ship", tr(String(SHIP_NAMES["trader"])), func(win: CatalogWindow) -> void: _ship_tab(win, "trader")],
		["ship", tr(String(SHIP_NAMES["cargo"])), func(win: CatalogWindow) -> void: _ship_tab(win, "cargo")]]
	w.tab = at_tab
	open_window(w)


func _boats_away_note(win: CatalogWindow) -> bool:
	if Ships.boats_in(game):
		return false
	win.note(tr("The fishing boats are at sea: they come in when the cargo ship sails, in %s.") % _time(int(Ships.phase("cargo", game.now()).left)))
	return true


func _fill_boats_import(win: CatalogWindow) -> void:
	win.click_hint = tr("Click to buy")  # (D846)
	if _boats_away_note(win):
		return
	win.search_box(tr("Search goods"))
	win.header(_wrapped(tr("Fresh from the sea and from other lands. What you asked for comes three times as many."), 9, Color(UiPanel.TEXT, 0.7)))  # (D774: above the cards)
	for id: String in Ships.boat_goods(game):
		var item: String = id
		var left: int = Ships.boat_left(game, item)
		var price: int = Ships.boat_price(game, item)
		var asked: bool = Ships.requested_now(game, item)
		var c: Button = win.card(item, Icons.name_of(item), Money.t("%d銭") % price + "  ·  " + tr("%d left") % left
			+ ("  ·  " + tr("you asked") if asked else ""), left > 0 and game.coins >= price, func() -> void:
				BuyPopup.ask(hud, {"icon": item, "title": Icons.name_of(item), "owned": game.count(StringName(item)), "price": price,
					"coins": game.coins, "most": left, "unit": Money.t(tr("%d銭 each")) % price},
					func(n: int) -> void:
						var r: BackendResult = await ask(&"buy_boat_fish", {"item": item, "count": n, "confirmed": true})
						if r.accepted:
							_sound(&"coin")
							hud.toast(Icons.name_of(item) + "  +%d" % n)
						_refresh_window()))
		if asked:
			_mark_chosen(c)


func _fill_boats_export(win: CatalogWindow) -> void:
	if _boats_away_note(win):
		return
	var wants: Array = Ships.boat_wants(game)
	if wants.is_empty():
		win.note(tr("The boats want goods you make or grow: make some on the farm first."))
		return
	win.search_box(tr("Search goods"))
	win.note(tr("This time the boats buy these from you, at more than their price. A new list each time."))
	for wv: Variant in wants:
		var item: String = String((wv as Array)[0])
		var need: int = int((wv as Array)[1])
		var sold: int = Ships.exported(game, item)
		var have: int = game.count(StringName(item))
		var price: int = Ships.export_price(game, item)
		var n: int = mini(need - sold, have)
		var b: Button = UiStyle.button(tr("Done") if sold >= need else tr("Sell %d") % maxi(1, n), 11)
		b.disabled = sold >= need or n <= 0
		b.pressed.connect(func() -> void:
			var r: BackendResult = await ask(&"boat_export", {"item": item, "count": n})
			if r.accepted:
				_sound(&"coin")
				hud.toast(Money.t(tr("Sold %d %s: +%d銭")) % [int(r.data.count), Icons.name_of(item), int(r.data.coins)])
			_refresh_window())
		_priority_row(win, item, Icons.name_of(item), Money.t(tr("wanted %d  ·  sold %d  ·  stored %d  ·  %d銭 each")) % [need, sold, have, price],
			UiStyle.GOOD if sold >= need else Color(UiPanel.TEXT, 0.75), b)


func _fill_boats_requests(win: CatalogWindow) -> void:
	win.click_hint = tr("Click to choose or unchoose")  # (D846)
	var next: Array = Ships.requests_next(game)
	win.search_box(tr("Search goods"))
	win.header(_wrapped(tr("Choose up to %d goods: next time the boats bring three times as many of each.") % Ships.MOST_REQUESTS
		+ "  " + tr("Chosen: %d/%d") % [next.size(), Ships.MOST_REQUESTS], 9, Color(UiPanel.TEXT, 0.7)))  # (D774: above the cards)
	for id: String in Ships.boat_goods(game):
		var item: String = id
		var chosen: bool = next.has(item)
		var c: Button = win.card(item, Icons.name_of(item), tr("Chosen") if chosen else tr("Choose"), chosen or next.size() < Ships.MOST_REQUESTS,
			func() -> void:
				var now_list: Array = Ships.requests_next(game).duplicate()
				if now_list.has(item):
					now_list.erase(item)
				elif now_list.size() < Ships.MOST_REQUESTS:
					now_list.append(item)
				await ask(&"boat_request", {"items": now_list})
				_refresh_window(), UiStyle.GOOD if chosen else Color("ffd27a"))
		if chosen:
			_mark_chosen(c)


func _ship_at(_point: Vector3) -> String:
	return _id_under(_ship_nodes)


func open_ship(ship: String) -> void:
	open_port(3 if ship == "trader" else 4)  # (D769: the Port, on that ship's tab)


func _ship_tab(w: CatalogWindow, ship: String) -> void:
	var ph: Dictionary = Ships.phase(ship, game.now())
	if not bool(ph.docked):
		w.note(tr("At sea. It comes back in %s.") % _time(int(ph.left)))
		return
	w.search_box(tr("Search goods"))  # (D768)
	w.note(tr("In port: it leaves in %s.") % _time(int(ph.left)))
	if ship == "cargo":
		w.note(tr("Fill its crates from your storehouse before it sails: each pays well, all of them a bonus."))
		var list: Array = Ships.crates(game)
		# (D848, the owner: "loading a cargo crate should give a reward": what each pays on its card, the bonus for all)
		var bonus_got: bool = bool((game.ships.get("cargo", {}) as Dictionary).get("bonus", false))
		w.note((tr("Every crate loaded: the bonus is yours.") if bonus_got else Money.t(tr("Load every crate: a bonus of %d心付 and a rare seed.")) % Ships.ALL_CRATES_KOKOROZUKE))
		w.click_hint = tr("Click to load it")
		for i: int in list.size():
			var e: Dictionary = list[i]
			var item: ItemData = game.items.get(StringName(String(e.item))) as ItemData
			var have: int = game.count(StringName(String(e.item)))
			var idx: int = i
			var pay: int = Ships.crate_coins(game, e)
			w.card(String(e.item), "%s ×%d" % [tr(item.display_name) if item != null else String(e.item), int(e.count)],
				(tr("Loaded") + Money.t("  ·  +%d銭") % pay) if bool(e.filled) else "%d / %d" % [have, int(e.count)] + Money.t("  ·  +%d銭") % pay,
				not bool(e.filled) and have >= int(e.count), func() -> void:
					var r: BackendResult = await ask(&"fill_crate", {"index": idx})
					if r.accepted:
						_sound(&"coin")
						hud.fly("coin", get_viewport().get_visible_rect().size * 0.5, "coins", 5)
						hud.toast(tr("Crate loaded") + Money.t("  +%d銭") % int(r.data.coins))
						if bool(r.data.all):
							_sound(&"fanfare")
							notify("ship", tr("Every crate loaded! A bonus of kokorozuke."), null)
							_rare_found(r.data.get("rare", {}), tr(String(SHIP_NAMES["cargo"]))),
				Color("8fd694") if bool(e.filled) else Color("ffd27a"))
	else:
		w.note(tr("Goods from other lands, for kokorozuke."))
		var stock: Array = Ships.trader_stock(game)
		for i: int in stock.size():
			var e: Dictionary = stock[i]
			var name_text: String
			if String(e.kind) == "seed":
				var crop: ItemData = game.items.get(StringName(String(e.id))) as ItemData
				name_text = tr(crop.display_name) if crop != null else String(e.id)
			else:
				var piece: BuildPieceData = MarketGrid.piece_data(StringName(String(e.id)))
				name_text = tr(piece.display_name) if piece != null else String(e.id)
			var idx: int = i
			if String(e.kind) == "import":  # (polish-02 #34: goods from other lands, for coins: how many, then buy)
				var good: String = String(e.id)
				var price: int = int(e.price)
				var left: int = int(e.left)
				w.card(good, Icons.name_of(good), Money.t("%d銭") % price + "  ·  ×%d" % left, left > 0 and game.coins >= price, func() -> void:
					BuyPopup.ask(hud, {"icon": good, "title": Icons.name_of(good), "owned": game.count(StringName(good)), "price": price,
						"coins": game.coins, "most": left, "unit": Money.t(tr("%d銭 each")) % price,
						"note": tr("Sells in the Import shop.")}, func(n: int) -> void:
							var r: BackendResult = await ask(&"buy_trader", {"index": idx, "count": n, "confirmed": true})
							if r.accepted:
								_sound(&"chime")
								hud.toast(tr("Bought from the trader ship: %s") % (Icons.name_of(good) + " ×%d" % n))))
				continue
			w.card(String(e.id) if String(e.kind) == "seed" else "sapling", name_text,
				Money.t("%d心付") % int(e.price) + "  ·  ×%d" % int(e.left), int(e.left) > 0 and game.kokorozuke >= int(e.price), func() -> void:
					var r: BackendResult = await ask(&"buy_trader", {"index": idx})
					if r.accepted:
						_sound(&"chime")
						hud.toast(tr("Bought from the trader ship: %s") % name_text))


# --- the farmhouse inside (D260) ----------------------------------------------------------------------------------------

var _interior: FarmhouseInterior


func open_farmhouse(p: PlaceBase) -> void:
	# (polish-03 #29: "remove the text inside: players discover things themselves": no first-time card here)
	if _interior != null and is_instance_valid(_interior):
		return
	hud.close_popups()
	_interior = FarmhouseInterior.new()
	_interior.play = self
	_interior.game = game
	_interior.farm = p
	add_child(_interior)


func _buy_farm_area(p: FarmBase, area: String) -> void:
	var r: BackendResult = await ask(&"buy_farm_area", {"area": area})
	if r.accepted:
		if p != null:
			p.refresh_boundary()  # (D812: the fence moves out round the new land)
		hud.bubble.close()
		_sound(&"fanfare")
		hud.toast(tr("The farm grows: %s is yours. Place plots and ponds there.") % tr(String(FarmLandRules.AREA_NAMES[area])))


# --- the town news board (D261) -----------------------------------------------------------------------------------------

const SEASON_FESTIVALS: Dictionary = {"spring": "Hanami: the cherry blossom festival", "summer": "Natsu matsuri: the summer festival",
	"autumn": "Tsukimi: the moon-viewing festival", "winter": "Fuyu no ichi: the winter market"}
const _WORDS_NEWS: Array = ["Hanami: the cherry blossom festival", "Natsu matsuri: the summer festival",  # i18n
	"Tsukimi: the moon-viewing festival", "Fuyu no ichi: the winter market"]  # i18n


## The town news (the owner's free additions: "a town news board listing today's weather tip, ships and festivals"):
## today's weather and what it calls for, the season's festival and its crops, the next fair, the ships, rare guests.
func open_news() -> void:
	guide("news")
	game.news_seen = game.market_days  # (D802: today's news read: Menu's dot goes)
	game.save_game()  # (D934: kept at once, so the dot stays gone after a restart)
	var w := CatalogWindow.new()
	w.title = tr("Town news")
	w.tabs = [["news", tr("Today"), _news_tab]]
	open_window(w)


func _news_tab(w: CatalogWindow) -> void:
	w.note(Weather.label(game.now()))
	var tip: String = Demand.tip(game.now(), func(id: String) -> String:
		var item: ItemData = game.items.get(StringName(id)) as ItemData
		return tr(item.display_name) if item != null else id)
	if not tip.is_empty():
		w.note(tip)
	var season: String = Weather.season_of(game.now()).to_lower()
	w.note(tr(String(SEASON_FESTIVALS.get(season, ""))) + "  ·  " + tr("Wanted: %s") % ", ".join(
		(Demand.BY_SEASON.get(Weather.season_of(game.now()), []) as Array).slice(0, 5).map(func(id: String) -> String:
			var item: ItemData = game.items.get(StringName(id)) as ItemData
			return tr(item.display_name) if item != null else id)))
	for item: ItemData in _sorted_items(ItemData.Kind.CROP):
		if String(item.season) == season:
			w.card(String(item.id), tr(item.display_name), tr("In season"), true, Callable(), Color("8fd694"))
	var day: int = game.market_days
	for d: int in 7:
		if Extras.is_fair(day + d):
			w.note(tr("The market fair: today!") if d == 0 else tr("The market fair in %d days") % d)
			break
	if Ships.open(game):
		for ship: String in Ships.SCHEDULE:
			var ph: Dictionary = Ships.phase(ship, game.now())
			w.note(tr(String(SHIP_NAMES[ship])) + ": " + ((tr("leaves in %s") % _time(int(ph.left))) if bool(ph.docked) else (tr("back in %s") % _time(int(ph.left)))))
	else:
		w.note(tr("When the sea opens, ships will call at the port."))


# --- picking by the art itself (the owner, 11 Dec: "everything should be hovered and clicked by its art object, not
# its footprint") ---------------------------------------------------------------------------------------------------
var _pick_screen: Vector2 = Vector2(-1, -1)  # (where the mouse is for this hover or click)


## How far along the mouse's ray it meets the node's own visible body (its meshes' boxes; flat ground shades, shadow
## discs and soft glows don't count), INF if it misses.
func _body_hit(node: Node3D) -> float:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or node == null or not is_instance_valid(node) or not node.is_visible_in_tree() or _pick_screen.x < 0.0:
		return INF
	return shape_hit(node, cam.project_ray_origin(_pick_screen), cam.project_ray_normal(_pick_screen))


## D403: how far along the ray it meets the node's own shape (its meshes' triangles; an animated body's box), INF if
## it misses. Flat shades and discs on the ground don't count.
static func shape_hit(node: Node3D, from: Vector3, dir: Vector3) -> float:
	var best: float = INF
	for m: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.name == "Contact" or mi.name == "Glow":
			continue
		var local: AABB = mi.get_aabb()
		if local.size.y < 0.06 or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and local.size.y < 0.2:
			continue  # (a flat shade or disc on the ground)
		var box: AABB = mi.global_transform * local
		var hit: Variant = box.intersects_ray(from, dir)
		if hit == null:
			continue
		if mi.skin != null:  # (an animated body: its triangles move; its box)
			best = minf(best, from.distance_to(hit as Vector3))
			continue
		var tri: TriangleMesh = mi.get_meta(&"tri") if mi.has_meta(&"tri") else null  # (D403: its own shape, not its box)
		if tri == null:
			tri = mi.mesh.generate_triangle_mesh()
			mi.set_meta(&"tri", tri)
		var gt: Transform3D = mi.global_transform
		var inv: Transform3D = gt.affine_inverse()
		var th: Dictionary = tri.intersect_ray(inv * from, (inv.basis * dir).normalized())
		if not th.is_empty():
			best = minf(best, from.distance_to(gt * (th["position"] as Vector3)))
	return best


## The id whose node the mouse is on, nearest first; "" for none. `nodes`: id -> Node3D.
func _id_under(nodes: Dictionary) -> String:
	var best: String = ""
	var best_d: float = INF
	for id: Variant in nodes:
		var d: float = _body_hit(nodes[id] as Node3D)
		if d < best_d:
			best_d = d
			best = String(id)
	return best


func _pet_nodes(f: FarmBase) -> Dictionary:
	var out: Dictionary = f.life.wild.duplicate()  # (D513: the kept animals too)
	for c: Variant in f.life.rounds:
		var ch := c as Node3D
		if ch != null and is_instance_valid(ch) and MarketRules.PETS.has(String(ch.name)):
			out[String(ch.name)] = ch
	return out


func _animal_nodes(f: FarmBase) -> Dictionary:
	var out: Dictionary = {}
	for id: String in f.life._penned:
		var group: Array = f.life._penned[id]
		for i: int in group.size():
			out["%s:%d" % [id, i]] = group[i]
	return out


func _tree_nodes(p: PlaceBase) -> Dictionary:
	var out: Dictionary = {}
	var box: Node3D = p.get_node_or_null("FreeTrees") as Node3D
	if box == null:
		return out
	for key: String in game.orchard:
		if key.begins_with("tree:"):
			var n := box.get_node_or_null(key.replace(":", "_").replace("-", "m")) as Node3D
			if n != null:
				out[key] = n
	return out


# --- first-time guides (D267) ---------------------------------------------------------------------------------------

## The first time the player meets something, a short card says what to do (once ever; over whatever just opened).
func guide(id: String) -> void:
	if game == null or not Guides.pending(game, id) or (game.tutorial_active):
		return
	game.guides_seen.append(id)
	game.save_game()
	var g: GuideData = Guides.get_guide(id)
	await get_tree().create_timer(0.35).timeout  # (what was clicked opens first; the guide comes over it)
	while _overlay_busy or _held_back():  # (after a level card or story scene; D1011, D1052: not while building or at the title)
		if _overlay_busy:
			await _overlay_done
		else:
			await get_tree().create_timer(0.3).timeout
	var card := GuideCard.new()
	card.icon_id = g.icon
	card.title_text = tr(g.title)
	card.lines = tr(g.text).split("\n")
	add_child(card)


# --- the town overview (polish-01 item 44) and the player's stalls and stores (item 8) ------------------------------

## The level badge's window: the whole town at a glance. Citizens, Progress, Market, Farm, each with a way there.
## Reads what the game already keeps: no new per-frame work.
func open_town() -> void:
	var w := CatalogWindow.new()
	w.title = tr("Your town") + "  ·  " + tr("Town level") + " %d" % game.level
	# polish-03 #24 (the owner: "clicking the Town level card shows all current stats (skills, staff bonuses, speeds,
	# patience), together with the town overview"): the skills to learn and every stat, beside the overview
	w.tabs = [["chart", tr("Overview"), _town_overview], ["star", tr("Skills"), _town_skills, func() -> bool: return game.skill_points() > 0],
		["clock", tr("Stats"), _town_stats], ["person", tr("Citizens"), _town_citizens], ["medal", tr("Progress"), _town_progress],
		["shop", tr("Market"), _town_market], ["hoe", tr("Farm"), _town_farm]]
	open_window(w)


const SKILL_BRANCHES: Array = [["farming", "Farming", "sickle"], ["orchard", "Orchard", "sapling"], ["animals", "Animals", "egg"],
	["market", "Market", "shop"], ["crafting", "Crafting", "build"], ["gathering", "Gathering", "pickaxe"]]
const _WORDS_SKILLS: Array = ["Farming", "Orchard", "Animals", "Market", "Crafting", "Gathering", "Skills", "Stats"]  # i18n


## Polish-04 #40, D408: the skill tree: every branch in one round tree (SkillTreeView), a card on each skill when
## hovered; a click learns one rank (the rules decide).


func _town_skills(w: CatalogWindow) -> void:
	# (D409, the owner: "the window overflows; the tree zooms and drags like Path of Exile": the tree opens on its own
	# full screen; this tab says what there is to spend and opens it)
	# (D647, the owner: "put this button on top": first, above the points and the branches)
	var open_tree: Button = UiStyle.button(tr("Open the skill tree"), 12)
	open_tree.icon = Icons.best("star")
	open_tree.add_theme_constant_override(&"icon_max_width", 24)
	open_tree.custom_minimum_size = Vector2(260, 44)
	open_tree.pressed.connect(open_skill_tree)
	var holder := CenterContainer.new()
	holder.add_child(open_tree)
	w.row(holder)
	w.note(tr("Skill points: %d  ·  two each Town level") % game.skill_points())
	for b: Array in SKILL_BRANCHES:
		_town_line(w, String(b[2]), tr(String(b[1])), str(MarketRules.branch_spent(game, String(b[0]))))


var _skill_screen: SkillTreeScreen


## D408–D409: the skill tree, full screen: every branch round a hub; a click learns one rank (the rules decide).
func open_skill_tree() -> void:
	if is_instance_valid(_skill_screen):
		return
	_skill_screen = SkillTreeScreen.new()
	_skill_screen.title_text = _skills_title()
	_skill_screen.zoom = _skill_zoom
	_skill_screen.pan = _skill_pan
	_skill_screen.build = _fill_skill_tree
	var behind: CatalogWindow = _window if is_instance_valid(_window) else null
	var closer: Variant = null
	if behind != null:
		behind.visible = false  # (the tree alone on the screen; the window comes back when it closes)
		# D505 (the owner: "closing the skill tree closes the Town window"): the window waits, deaf to Esc and to
		# clicks, while the tree is open, as a window opened from another does (D426)
		behind.process_mode = Node.PROCESS_MODE_DISABLED
		closer = behind.get_meta(&"closer", null)
		if closer != null:
			hud.closers.erase(closer)
	_skill_screen.closed.connect(func() -> void:
		if is_instance_valid(behind):
			behind.visible = true
			behind.process_mode = Node.PROCESS_MODE_INHERIT
			if closer != null and not hud.closers.has(closer):
				hud.closers.append(closer)
		if _skill_screen.view() != null:
			_skill_zoom = _skill_screen.view().zoom
			_skill_pan = _skill_screen.view().pan
		_refresh_window())
	add_child(_skill_screen)


func _skills_title() -> String:
	return tr("Skills") + "  ·  " + tr("Skill points: %d  ·  two each Town level") % game.skill_points()


func _fill_skill_tree(view: SkillTreeView) -> void:
	view.points = game.skill_points()
	for b: Array in SKILL_BRANCHES:
		view.branches.append([String(b[0]), "%s  %d" % [tr(String(b[1])), MarketRules.branch_spent(game, String(b[0]))], String(b[2])])
	for s: SkillData in MarketRules.skill_tree():
		view.skills.append(s)
		view.ranks[String(s.id)] = MarketRules.skill_rank(game, String(s.id))
		view.open_why[String(s.id)] = MarketRules.skill_block(game, s)
	view.names = func(id: String) -> String:
		var d: SkillData = MarketRules.skill(id)
		return tr(d.display_name) if d != null else id
	view.learn_pressed.connect(func(id: String) -> void:
		var r: BackendResult = await ask(&"learn_skill", {"id": id})
		if r.accepted:
			_sound(&"chime")
			if is_instance_valid(_skill_screen):
				_skill_screen.refresh(_skills_title()))
	view.unlearn_pressed.connect(func(id: String) -> void:  # (D484)
		var r: BackendResult = await ask(&"unlearn_skill", {"id": id})
		if r.accepted:
			_sound(&"pop")
			if is_instance_valid(_skill_screen):
				_skill_screen.refresh(_skills_title())
		elif r.error == &"needed_by_others":
			hud.toast(tr("A skill learned after it still needs it: take that one back first.")))


var _skill_zoom: float = 0.62
var _skill_pan: Vector2 = Vector2.ZERO


## Polish-03 #24: every stat in one place: the skills' bonuses, the staff by role and how fast each role goes, the
## customers' patience and the stalls' serving, the factories, the tools.
func _town_stats(w: CatalogWindow) -> void:
	var pct := func(v: float) -> String: return "+%d%%" % int(round(v * 100.0))
	w.note(tr("Skills"))
	_town_line(w, "sickle", tr("Crops grow faster"), pct.call(MarketRules.skill_bonus(game, "crop_speed")))
	_town_line(w, "sapling", tr("Trees and bushes fruit faster"), pct.call(MarketRules.skill_bonus(game, "fruit_speed")))
	_town_line(w, "egg", tr("Animals ready sooner"), pct.call(MarketRules.skill_bonus(game, "animal_speed")))
	_town_line(w, "build", tr("Factories work faster"), pct.call(MarketRules.skill_bonus(game, "craft_speed")))
	_town_line(w, "pickaxe", tr("More from gathering"), pct.call(MarketRules.skill_bonus(game, "gather_yield")))
	_town_line(w, "sickle", tr("Tools last longer"), pct.call(MarketRules.skill_bonus(game, "tool_save")))
	w.note(tr("Customers and stalls"))
	var patience: float = (MarketVisitors.PATIENCE.x + MarketVisitors.PATIENCE.y) / 2.0 * (1.0 + MarketRules.skill_bonus(game, "patience"))
	_town_line(w, "clock", tr("Customers wait in line"), tr("about %d s") % int(patience))
	_town_line(w, "shop", tr("A sale at a level-1 stall"), "%.1f s" % (MarketVisitors.SALE_SECONDS / (1.0 + MarketRules.skill_bonus(game, "serve_speed"))))
	w.note(tr("Staff"))
	for job: String in MarketRules.HELPER_JOBS:
		var n: int = MarketRules.role_count(game, job)
		_town_line(w, "person", tr(String(JOB_NAMES.get(job, GamePlay.plain_words(job)))), "%d  ·  ×%.2f" % [n, MarketRules.role_speed(game, job)] if n > 0 else "0")
	var sellers: int = 0
	for who: Variant in game.staff:
		sellers += 1 if String(game.staff[who].get("job", "")).begins_with("store:") else 0
	_town_line(w, "shop", tr("Sellers in stalls"), str(sellers))
	w.note(tr("Tools"))
	for f: Variant in game.farm_item_types.values():
		var tool: FarmItemData = f
		if tool.effect == FarmItemData.Effect.TOOL:
			_town_line(w, tool.icon, tr(tool.display_name), tr("%d uses left") % MarketRules.tool_uses(game, String(tool.id)))


## Polish-02 #20 (the owner: "the Town level card → an overview: analytics of the town"): everything at a glance:
## what stands in town, who lives there and came today, money today and the last days, the farm, the next level.
func _town_overview(w: CatalogWindow) -> void:
	var counts: Dictionary = {"STALL": 0, "STORE": 0, "RESTAURANT": 0, "HOME": 0, "DECORATION": 0}
	for p: Variant in game.market_pieces:
		if bool((p as Dictionary).get("bp", false)):
			continue
		var d: BuildPieceData = MarketGrid.piece_data(StringName(String((p as Dictionary).get("id", ""))))
		if d == null:
			continue
		var cat: String = BuildPieceData.Category.keys()[d.category]
		if counts.has(cat):
			counts[cat] = int(counts[cat]) + 1
	w.note(tr("The town"))
	_town_line(w, "shop", tr("Stalls"), str(counts.STALL))
	_town_line(w, "shop", tr("Stores"), str(counts.STORE))
	_town_line(w, "oden", tr("Restaurants"), str(counts.RESTAURANT))
	_town_line(w, "home", tr("Homes"), str(maxi(counts.HOME, game.built_now("home"))))
	_town_line(w, "person", tr("Citizens"), "%d / %d" % [game.residents.size(), game.housing()])
	_town_line(w, "lantern", tr("Atmosphere"), str(game.atmosphere))
	w.note(tr("Today"))
	var served: int = DayRecord.total(game.today.get("served_at", {}))
	_town_line(w, "person", tr("Customers served today"), str(served))
	_town_line(w, "heart", tr("Walked away from a line"), str(int(game.today.get("walked_away", 0))))
	var earned: int = DayRecord.income(game.today)
	var spent: int = DayRecord.spending(game.today)
	_town_line(w, "coin", tr("Earned today"), Money.t("%d銭") % earned)
	_town_line(w, "coin", tr("Spent today"), Money.t("%d銭") % spent)
	_town_line(w, "coin", tr("Profit today"), Money.t("%d銭") % (earned - spent))
	if not game.records.is_empty():  # (the last days' income, a small bar each)
		w.note(tr("The last days"))
		var bars := HBoxContainer.new()
		bars.add_theme_constant_override(&"separation", 6)
		var last: Array = game.records.slice(maxi(0, game.records.size() - 7))
		var top: int = 1
		for r: Variant in last:
			top = maxi(top, DayRecord.income(r))
		for r: Variant in last:
			var col := VBoxContainer.new()
			col.alignment = BoxContainer.ALIGNMENT_END
			col.custom_minimum_size = Vector2(46, 90)
			var bar := ColorRect.new()
			bar.color = Color("ffd27a")
			bar.custom_minimum_size = Vector2(30, maxf(3.0, 64.0 * DayRecord.income(r) / float(top)))
			bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			col.add_child(bar)
			col.add_child(_plain(tr("Day %d") % (int((r as Dictionary).get("day", 0)) + 1), 8))
			bars.add_child(col)
		w.row(bars)
	w.note(tr("The farm"))
	var growing: int = 0
	var ripe: int = 0
	for key: Variant in game.fields:
		if MarketRules.growth(game, String(key)) >= 1.0:
			ripe += 1
		else:
			growing += 1
	_town_line(w, "hoe", tr("Plots"), "%d / %d" % [MarketRules.open_plots(game), MarketRules.all_plots()])
	_town_line(w, "seed_bag", tr("Crops growing"), str(growing))
	_town_line(w, "sickle", tr("Ready to harvest"), str(ripe))
	_town_line(w, "sickle", tr("Harvested today"), str(int(game.today.get("harvests", 0))))
	w.note(tr("Next level"))
	var need: int = GameState.xp_for(game.level)
	var bar2 := ProgressBar.new()
	bar2.max_value = need
	bar2.value = game.xp
	bar2.show_percentage = false
	bar2.custom_minimum_size = Vector2(0, 14)
	w.row(bar2)
	w.note(tr("%d more experience to level %d.") % [maxi(0, need - game.xp), game.level + 1])


func _town_line(w: CatalogWindow, icon: String, words: String, value: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var pic := TextureRect.new()
	var line_tex: Texture2D = Icons.line_texture(icon)  # (D495: a stats list is the interface: its line icons, all alike)
	pic.texture = line_tex if line_tex != null else Icons.best(icon)
	pic.custom_minimum_size = Vector2(36, 36)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if line_tex != null or Icons.is_line(icon):
		pic.material = Icons.glow_material(&"default")
	row.add_child(pic)
	var l: Label = _plain(words, 12)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(_plain(value, 13, Color("ffd27a")))
	w.row(row)


func _town_go(w: CatalogWindow, words: String, action: Callable) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	var b: Button = UiStyle.button(words, 11)
	UiStyle.kind(b, &"primary")
	b.pressed.connect(action)
	row.add_child(b)
	w.row(row)


func _town_citizens(w: CatalogWindow) -> void:
	_town_line(w, "home", tr("Residents living in town"), "%d / %d" % [game.residents.size(), game.housing()])
	var served: int = DayRecord.total(game.today.get("served_at", {}))
	_town_line(w, "person", tr("Customers served today"), str(served))
	var night: int = 0
	for e: Variant in game.today.get("sales", []):
		night += 1 if bool((e as Dictionary).get("fox", false)) else 0
	_town_line(w, "kitsunebi", tr("Spirits served at night today"), str(night))
	_town_line(w, "heart", tr("Customers met so far"), str(game.met.size()))
	_town_go(w, tr("Open the Customer Book"), func() -> void:
		close_window()
		open_books())


func _town_progress(w: CatalogWindow) -> void:
	var need: int = GameState.xp_for(game.level)
	_town_line(w, "star", tr("Town level"), str(game.level))
	var bar := ProgressBar.new()
	bar.max_value = need
	bar.value = game.xp
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	w.row(bar)
	w.note(tr("%d more experience to level %d: harvest, make goods, serve customers and fill orders.") % [maxi(0, need - game.xp), game.level + 1])
	var next: Array = unlocks_at(game.level + 1)
	if next.is_empty():
		w.note(tr("Level %d opens nothing new.") % (game.level + 1))
		return
	w.note(tr("Level %d opens:") % (game.level + 1))
	for u: Array in next.slice(0, 18):
		w.card(String(u[0]), String(u[1]), tr("Level %d") % (game.level + 1), false, func() -> void: pass)


func _town_market(w: CatalogWindow) -> void:
	var places_owned: int = 0
	var market := places.places.get(&"market") as MarketBase
	if market != null and market.layout != null:
		for slot: BuildingSlot in market.layout.buildings:
			places_owned += 1 if slot.in_menu else 0
	var sellers: int = 0
	for who: Variant in game.staff:
		sellers += 1 if not String((game.staff[who] as Dictionary).get("job", "")).is_empty() else 0
	_town_line(w, "shop", tr("Stalls and stores"), str(places_owned))
	_town_line(w, "person", tr("Sellers and helpers at work"), str(sellers))
	_town_line(w, "lantern", tr("Atmosphere"), str(game.atmosphere))
	_town_line(w, "coin", tr("Earned today"), Money.t("%d銭") % DayRecord.total(game.today.get("income", {})))
	_town_go(w, tr("My stalls and stores"), func() -> void:
		close_window()
		open_my_places())


func _town_farm(w: CatalogWindow) -> void:
	_town_line(w, "hoe", tr("Plots"), "%d / %d" % [MarketRules.open_plots(game), MarketRules.all_plots()])
	_town_line(w, "rice", tr("Rice paddies"), str(_paddies_open()))
	var animals: int = 0
	for id: String in MarketRules.ANIMALS:
		animals += MarketRules.pen(game, id).size()
	_town_line(w, "egg", tr("Animals"), str(animals))
	var workshops: int = 0
	for ws: Variant in MarketRules.FACTORY_PRICE:
		workshops += 1 if (not MarketRules.FARM_BUILD.has(String(ws)) or game.farm_built.has(String(ws))) else 0
	_town_line(w, "star", tr("Workshops"), str(workshops))
	_town_go(w, tr("Go to the farm"), func() -> void:
		close_window()
		places.switch_to(&"farm"))


## Polish-01 item 8: everything the player sells from, from the farm or the market: each place's stock, how it is
## doing now (open, out of stock, a line) and today's earnings, with a way into it.
func open_my_places() -> void:
	var w := CatalogWindow.new()
	w.title = tr("My stalls and stores")
	w.tabs = [["shop", tr("My stalls and stores"), _my_places]]
	open_window(w)


func _my_places(w: CatalogWindow) -> void:
	w.click_hint = tr("Click to go there")  # (D846)
	var market := places.places.get(&"market") as MarketBase
	if market == null or market.layout == null:
		w.note(tr("Open the market once to see your places here."))
		return
	var any: bool = false
	for slot: BuildingSlot in market.layout.buildings:
		if not slot.in_menu:
			continue
		any = true
		var key: String = String(slot.id)
		var stock: int = game.stock_total(slot.id)
		var line: int = market.visitors.line_length(key) if market.visitors != null else 0
		var earned: int = 0
		for e: Variant in MarketRules.sales_at(game, key):
			earned += int((e as Dictionary).get("paid", 0))
		var state: String = tr("Out of stock") if stock <= 0 else (tr("%d waiting") % line if line > 0 else tr("Selling"))
		var s: BuildingSlot = slot
		w.card("shop", String(_place_names().get(key, tr(slot.display_name))), "%s · ×%d · %s" % [state, stock, Money.t("%d銭") % earned],
			true, func() -> void:
				close_window()
				places.switch_to(&"market")
				open_store(market, s), Color("ff8a6a") if stock <= 0 else Color("ffd27a"))
	if not any:
		w.note(tr("No stalls or stores yet: build one at the market (Build)."))


# --- details of anything (polish-01 items 5, 38) ---------------------------------------------------------------------

## The details card for a good, a farm item or a decoration by its picture's id. `check_only`: whether there are
## details for it (a store card's "i" shows only then).
func open_info(id: String, check_only: bool = false) -> bool:
	if id.begins_with("tree_") and game.tree_types.has(StringName(id.trim_prefix("tree_"))):
		return check_only or _tree_info(game.tree_types[StringName(id.trim_prefix("tree_"))] as TreeData)
	var lines: Array = []
	var title: String = ""
	var icon: String = id
	var item: ItemData = game.items.get(StringName(id)) as ItemData
	var farm_item: FarmItemData = game.farm_item_types.get(StringName(id)) as FarmItemData
	if farm_item == null:
		for f: Variant in game.farm_item_types.values():
			if String((f as FarmItemData).icon) == id:
				farm_item = f
	var decor: Dictionary = {}
	if catalog != null and id.begins_with("catalog_"):
		for e: Dictionary in catalog.entries:
			if "catalog_" + String(e.id) == id:
				decor = e
	var piece: BuildPieceData = MarketGrid.piece_data(StringName(id.trim_prefix("build:"))) if id.begins_with("build:") else null
	if item == null and farm_item == null and decor.is_empty() and piece == null:
		return false
	if check_only:
		return true
	var preview: PackedScene = null  # (polish-02 #42: a decoration or building turns in a small 3D view)
	if item != null:
		title = tr(item.display_name)
		lines.append_array(_item_story(item))  # (polish-03 #34: what it is, how it is used, where it comes from)
		var mult: int = MarketRules.special(game, id)
		lines.append(["coin", tr("Sells for") + ("  (" + tr("special ×%d") % mult + ")" if mult > 1 else ""),
			Money.t("%d銭") % MarketRules.sell_price(game, item)])
		if item.kind == ItemData.Kind.CROP:
			if item.seed_cost > 0:
				lines.append(["seed_bag", tr("Seeds"), Money.t("%d銭") % item.seed_cost + " " + tr("each")])
			lines.append(["clock", tr("Grows in"), _time_words(item.grow_seconds)])
			lines.append(["sickle", tr("Harvest per plot"), "×%d" % item.harvest])
			if not String(item.season).is_empty():
				lines.append(["leaf", tr("Season"), tr(String(item.season).capitalize())])
		# (D504: where it is made, from what and how long: told once, at the top, by _item_story)
		var used: PackedStringArray = []
		for r: RecipeData in game.recipes.values():
			if r.inputs.has(String(item.id)) or r.inputs.has(item.id):
				var out: ItemData = game.items.get(r.output) as ItemData
				if out != null and not used.has(tr(out.display_name)):
					used.append(tr(out.display_name))
		if not used.is_empty():
			lines.append(["build", tr("Used to make"), ", ".join(used.slice(0, 4))])
	elif farm_item != null:
		title = tr(farm_item.display_name)
		lines.append(["coin", tr("Buy for"), Money.t("%d銭") % farm_item.price])
		if farm_item.effect == FarmItemData.Effect.TOOL:  # (polish-03 #15, #34: what it does and how long it lasts)
			lines.append(["star", tr(farm_item.description), ""])
			lines.append(["clock", tr("Uses before it wears out"), str(farm_item.uses)])
			lines.append(["storehouse", tr("Uses you have left"), str(MarketRules.tool_uses(game, String(farm_item.id)))])
			var fi_name: String = tr(farm_item.display_name)
			var fi_tab: int = 2 if String(farm_item.id).begins_with("tool_") else 3
			lines.append(["shop", tr("Sold at"), tr("Tama's farm store"), func() -> void: _go_store(fi_tab, fi_name)])  # (D786)
		else:
			lines.append(["star", tr("Set it at a fishing spot; after a while it holds 3 of that water's catch.") if farm_item.effect == FarmItemData.Effect.TRAP
				else tr("Takes away half of a growing crop's time left."), ""])
	elif piece != null:  # (polish-02 #41/#42: a market piece from the build catalogue)
		title = tr(piece.display_name)
		icon = String(builder._art_id(piece)) if builder != null else "build"
		preview = load(piece.models[0]) as PackedScene if not piece.models.is_empty() and ResourceLoader.exists(piece.models[0]) else null
		lines.append(["coin", tr("Buy for"), Money.t("%d銭") % piece.cost])
		var fs: Vector2 = Vector2(piece.hsize(0)) * MarketGrid.HALF if piece.half() else Vector2(piece.size) * MarketGrid.CELL
		lines.append(["build", tr("Takes"), tr("%s × %s m") % [str(snappedf(fs.x, 0.5)), str(snappedf(fs.y, 0.5))]])
		lines.append(["land", tr("Stands on"), ", ".join(Array(piece.sits_on).map(func(x: String) -> String: return tr(String(SURFACE_WORDS.get(x, GamePlay.plain_words(x))))))])
		if not piece.surfaces.is_empty():
			lines.append(["star", tr("Holds"), ", ".join(piece.surfaces.keys().map(func(k: Variant) -> String:
				return "%s ×%d" % [tr(String(SURFACE_WORDS.get(String(k), GamePlay.plain_words(String(k))))), int(piece.surfaces[k])]))])
		if piece.atmosphere > 0:
			lines.append(["lantern", tr("Atmosphere"), "+%d" % piece.atmosphere])
		if piece.needs_path:
			lines.append(["dirt_path", tr("Its front needs a path"), ""])
		lines.append(["star", tr("Opens at"), tr("Level %d") % piece.unlock_level])
	else:
		title = tr(String(decor.name))
		var model_path: String = String(decor.get("model", ""))
		preview = load(model_path) as PackedScene if ResourceLoader.exists(model_path) else null
		lines.append(["coin", tr("Buy for"), Money.t("%d銭") % int(decor.get("cost", 0))])
		lines.append(["star", tr("A decoration: place it with Build. Sell it back for half, or put it back in the storehouse."), ""])
		if int(decor.get("atmosphere", 0)) > 0:
			lines.append(["lantern", tr("Atmosphere"), "+%d" % int(decor.atmosphere)])
		lines.append(["storehouse", tr("You have"), "×%d" % int(game.decor_owned.get(String(decor.get("model", "")), 0))])
		lines.append(["land", tr("Stands on"), tr("Grass and paths on the farm")])
		lines.append(["star", tr("Opens at"), tr("Level %d") % int(decor.get("unlock", 1))])
	var card := InfoCard.new()
	card.icon_id = icon
	card.title_text = title
	card.lines = lines
	card.preview = preview
	add_child(card)
	return true


## D454 (the owner 13 Dec: "in the market store, everything has a details button"): a build catalogue entry's
## details: a piece's (open_info), a town building's (what it is, sells, homes, atmosphere, price), a plot's.
func open_entry_info(e: Dictionary) -> void:
	var key := String(e.get("key", ""))
	var kind: String = key.get_slice(":", 0)
	var id: String = key.get_slice(":", 1)
	if kind == "piece":
		open_info("build:" + id)
		return
	var lines: Array = []
	if kind == "building":
		var t: TownBuildingData = game.town_types.get(StringName(id)) as TownBuildingData
		if t != null:
			if not String(t.sells).is_empty():
				lines.append(["shop", tr("Sells"), tr(String(FAMILY_NAMES.get(String(t.sells), GamePlay.plain_words(String(t.sells)))))])
				if not t.stock_each.is_empty():
					lines.append(["storehouse", tr("Of each good, by level"), " / ".join(Array(t.stock_each).map(func(n: int) -> String: return str(n)))])
			if t.residents > 0:
				lines.append(["person", tr("Residents"), str(t.residents)])
			lines.append(["lantern", tr("Atmosphere"), "+%d" % t.appeal])
			lines.append(["star", tr("Opens at"), tr("Level %d") % t.unlock_level])
	elif kind == "plot" and MarketGrid.PLOTS.has(id):
		var r: Rect2 = MarketGrid.PLOTS[id][0]
		lines.append(["land", tr("Takes"), tr("%s × %s m") % [str(int(r.size.x)), str(int(r.size.y))]])
		lines.append(["star", tr("Deeds"), str(Materials.deeds_for(id))])
	lines.append(["coin", tr("Buy for"), Money.t("%d銭") % int(e.get("price", 0))])
	if not String(e.get("note", "")).is_empty():
		lines.append(["star", String(e.note), ""])
	var card := InfoCard.new()
	card.icon_id = String(e.get("icon", "build"))
	card.title_text = String(e.get("name", ""))
	card.lines = lines
	add_child(card)


## D451: a farm building's details (a factory or a pen): what it is, what it makes or what its animals give, its step.
func open_building_info(id: String, title: String) -> void:
	var lines: Array = []
	var fb: FarmBuildingData = null
	for d: FarmBuildingData in MarketRules.farm_buildings():
		if String(d.id) == id:
			fb = d
	if fb != null and not fb.description.is_empty():
		lines.append(["star", tr(fb.description), ""])
	if MarketRules.ANIMALS.has(id):
		var spec: Dictionary = MarketRules.ANIMALS[id]
		var feed: ItemData = game.items.get(StringName(String(spec.feed))) as ItemData
		var product: ItemData = game.items.get(StringName(String(spec.product))) as ItemData
		lines.append(["egg", tr("Gives"), tr(product.display_name) if product != null else String(spec.product)])
		lines.append(["clock", tr("After a meal of %s, every") % (tr(feed.display_name) if feed != null else String(spec.feed)), _time_words(int(spec.seconds))])
		lines.append(["storehouse", tr("Animals"), "%d/%d" % [MarketRules.pen(game, id).size(), MarketRules.pen_capacity(game, id)]])
	else:
		var made: PackedStringArray = []
		for r: RecipeData in _recipes_for(id):
			var out: ItemData = game.items.get(r.output) as ItemData
			if out != null and not made.has(tr(out.display_name)):
				made.append(tr(out.display_name))
		if not made.is_empty():
			lines.append(["build", tr("Makes"), ", ".join(made.slice(0, 8)) + (" …" if made.size() > 8 else "")])
		if MarketRules.FACTORY_PRICE.has(MarketRules.base_of(id)):
			var step: int = MarketRules.factory_step(game, id)
			lines.append(["star", tr("Step %d/%d") % [step, MarketRules.FACTORY_STEPS.size()], tr("Places %d") % MarketRules.queue_size(step)])
	if fb != null:
		lines.append(["coin", tr("Build for"), Money.t("%d銭") % fb.cost])
		lines.append(["star", tr("Opens at"), tr("Level %d") % fb.unlock_level])
	var card := InfoCard.new()
	card.icon_id = String(FARM_ICONS.get(id, _workshop_icon(StringName(id))))
	card.title_text = title
	card.lines = lines
	add_child(card)


## D451: a helper's details before hiring: what they do, their price and wage, when they open.
## D500: what a staff type's price buys, in words: the level a new one starts at and how much faster than level 1.
func _start_words(d: StaffData) -> String:
	var lv: int = maxi(1, d.start_level)
	var faster: int = roundi(0.15 * float(lv - 1) * 100.0)
	return (tr("Lv%d · %d%% faster") % [lv, faster]) if faster > 0 else tr("Lv%d") % lv


func open_staff_type_info(d: StaffData) -> void:
	var lines: Array = []
	if not d.description.is_empty():
		lines.append(["star", tr(d.description), ""])
	lines.append(["person", tr(String(STAFF_TABS[int(d.role)][1])), _job_name(d.fixed_job) if not d.fixed_job.is_empty() else ""])
	lines.append(["coin", tr("Hire for"), Money.t("%d銭") % d.hire_cost])
	lines.append(["star", tr("Starts at"), _start_words(d)])  # (D500: a dearer one starts higher)
	var sk: Array = StaffSkills.words(d.special)  # (D501: their special skill)
	if not String(sk[0]).is_empty():
		lines.append(["star", "★ " + String(sk[0]), String(sk[1])])
	lines.append(["clock", tr("Wage"), Money.t(tr("%d銭 a day")) % d.wage])
	lines.append(["star", tr("Opens at"), tr("Level %d") % d.unlock_level])
	var card := InfoCard.new()
	card.icon_id = "person"
	card.picture = CustomerBook.portrait(d.id)  # (D531: their face)
	card.title_text = tr(d.display_name)
	card.lines = lines
	add_child(card)


## Polish-03 #34 (the owner: "details modals say everything: what the item does and how it's used, times and yields,
## where it's sold or used"): the story of a good, before its prices: what it is, where it comes from (a crop's plot, a
## tree, an animal, the forest and its tool, the sea or a river), how long, how many, and where it sells.
## D597: a fish's water, on its card.
const _WORDS_WATER_PLAIN: Array = ["river", "lake", "sea"]  # i18n


func _item_story(item: ItemData) -> Array:
	# D597 (the owner: "the item window that tells how and where to get it should be full details"): everything that
	# brings it: seeds and their ground, season, time and yield; saplings; every workshop or stall that makes it, from
	# what and how long, and where that workshop is bought; animals; the woods; waters and traps; the merchant ship;
	# the rare corner; then its level, its price and where it sells.
	var out: Array = []
	var id := String(item.id)
	match item.kind:
		ItemData.Kind.CROP:
			out.append(["shop", tr("Seeds at Tama's farm store (Shop at the farm)"), "", func() -> void: _go_store(0, tr(item.display_name))])
			out.append(["rice" if item.paddy else "seed_bag", tr("Sown in a rice paddy") if item.paddy else tr("Sown on a tilled plot"), "",
				func() -> void: _go_fields(item.paddy)])  # (D811)
			if item.rare:
				out.append(["kokorozuke", tr("Rare seeds: in the farm store's rare corner, paid with kokorozuke"), "", func() -> void: _go_store(0, "")])
		ItemData.Kind.FRUIT:
			for t: Variant in game.tree_types.values():
				var tree: TreeData = t
				if tree.fruit == item.id or tree.also == item.id:
					var tree_id: String = String(tree.id)
					out.append(["sapling", tr("Grows on the %s") % tr(tree.display_name), "", func() -> void: _go_tree(tree_id)])  # (D811)
					var tree_name: String = tr(tree.display_name)
					out.append(["shop", tr("Saplings at Tama's farm store (Trees)"), Money.t("%d銭") % tree.sapling_cost, func() -> void: _go_store(1, tree_name)])
					out.append(["clock", tr("First fruit, then again every"), "%s · %s" % [_time_words(tree.first_seconds), _time_words(tree.regrow_seconds)]])
					out.append(["sickle", tr("Fruit per picking"), "×%d" % (tree.fruit_count if tree.fruit == item.id else tree.also_count)])
					if tree.fruit == item.id and tree.also_count > 0 and game.items.has(tree.also):  # (D583: what else it gives)
						out.append([String(tree.also), tr("Also gives"), "%s ×%d" % [tr((game.items[tree.also] as ItemData).display_name), tree.also_count]])
		ItemData.Kind.FISH:
			if item.water != &"":
				var water_id: String = String(item.water)
				out.append(["ayu", tr("Caught at the %s: click a fishing spot there (open the water first: Waters)") % tr(String(item.water)), "", func() -> void:
					if game.waters_open.has(water_id):
						places.switch_to(&"market")
					else:
						_go_store(7, "")])
			else:
				out.append(["ayu", tr("Caught at the farm's waters: click a fishing spot"), "", func() -> void: places.switch_to(&"farm")])
			out.append(["fish_trap" if Icons.best("fish_trap") != null else "ayu", tr("A fish trap (Tama's farm store, Farming items) catches some by itself"), "",
				func() -> void: _go_store(3, "")])
	if item.kind != ItemData.Kind.CROP:
		# (D504: which workshop makes it, specifically; D597: every one, and where the workshop is bought)
		for r: RecipeData in game.recipes.values():
			if r.output != item.id:
				continue
			var parts: Array[String] = []
			for k: Variant in r.inputs:
				var it: ItemData = game.items.get(StringName(String(k))) as ItemData
				parts.append("%s ×%d" % [tr(it.display_name) if it != null else String(k), int(r.inputs[k])])
			if r.stall != &"":
				var t: TownBuildingData = game.town_types.get(r.stall) as TownBuildingData
				var stall_id: String = String(r.stall)
				var cooked: bool = t == null or not t.take_away  # (D1040: the craft shops (take-away goods: a lantern) make, not cook)
				var made_words: String = tr("Cooked at the %s, as it is bought") if cooked else tr("Made at the %s, as it is bought")
				out.append(["shop", made_words % (tr(t.display_name) if t != null else String(r.stall)), "", func() -> void: _go_kind_shop(stall_id)])
			else:
				var ws: String = String(r.workshop)
				var ws_go: String = ws
				out.append(["build", tr("Made at the %s") % building_name(ws),
					_time_words(r.seconds) + (" · ×%d" % r.output_count if r.output_count > 1 else ""), func() -> void: _go_workshop(ws_go)])
				if ws != "craft_table" and MarketRules.FARM_BUILD.has(ws):
					# (D759, the owner: "it should tell the name of the workshop")
					out.append(["star", tr("The %s: bought at Tama's farm store (Factories), placed with Build") % building_name(ws), "",
						func() -> void: _go_store(5, building_name(ws_go))])
			if not parts.is_empty():
				out.append(["storehouse", tr("From"), ", ".join(parts)])
			if r.unlock_level > game.level:
				out.append(["star", tr("The recipe opens at"), tr("Level %d") % r.unlock_level])
	for pen: Variant in MarketRules.ANIMALS:  # (an animal's product)
		if String(pen).contains("@"):
			continue  # (D510: a copy says nothing new)
		var spec: Dictionary = MarketRules.ANIMALS[pen]
		if String(spec.product) == id:
			var feed: ItemData = game.items.get(StringName(String(spec.feed))) as ItemData
			var pen_id: String = String(pen)
			out.append(["egg", tr("Given by the animals of the %s") % building_name(String(pen)), "", func() -> void: _go_workshop(pen_id)])
			out.append(["clock", tr("After a meal of %s, every") % (tr(feed.display_name) if feed != null else String(spec.feed)), _time_words(int(spec.seconds))])
			out.append(["shop", tr("The %s: bought at Tama's farm store (Animal pens), placed with Build") % building_name(String(pen)), "",
				func() -> void: _go_store(6, building_name(pen_id))])
	if item.kind != ItemData.Kind.FRUIT:  # (D1033, the owner: "bamboo is missing a way: plant bamboo on the farm and
		# pick it": a tree that gives a good of another kind (the bamboo grove's bamboo), with its sapling and its picking)
		for t2: Variant in game.tree_types.values():
			var tree2: TreeData = t2
			if tree2.fruit == item.id or tree2.also == item.id:
				var tree2_id: String = String(tree2.id)
				var tree2_name: String = tr(tree2.display_name)
				out.append(["sapling", tr("Grows on the %s: plant one on your farm, then pick it") % tree2_name, "", func() -> void: _go_tree(tree2_id)])
				out.append(["shop", tr("Saplings at Tama's farm store (Trees)"), Money.t("%d銭") % tree2.sapling_cost, func() -> void: _go_store(1, tree2_name)])
				out.append(["sickle", tr("Per picking"), "×%d" % (tree2.fruit_count if tree2.fruit == item.id else tree2.also_count)])
	for f: ForestFindData in MarketRules.all_finds():  # (found in the woods or on the mountain, with its tool)
		if f.item == item.id:
			var tool: FarmItemData = game.farm_item_types.get(f.tool) as FarmItemData
			var wild_place: StringName = &"mountain" if f.resource_path.contains("/mountain/") else &"forest"
			var find_id: String = String(f.id)
			var tool_name: String = tr(tool.display_name) if tool != null else ""
			out.append(["forest" if Icons.best("forest") != null else "sapling", tr("In the forest: %s, with the %s") % [tr(f.display_name),
				tr(tool.display_name) if tool != null else String(f.tool)], "", func() -> void: _go_find(wild_place, find_id)])  # (D811: to a spot of it)
			out.append(["shop", tr("Tools at Iwao's shop in the forest and on the mountain"), "", func() -> void:
				places.switch_to(&"forest")
				open_tool_shop(true, tool_name)])  # (D811: its tool's card blinking)
			out.append(["clock", tr("Comes back after"), _time_words(f.respawn_seconds)])
			break
	if Ships.IMPORTS.has(id):
		var port_name: String = tr(item.display_name)
		out.append(["ship", tr("Brought by the merchant ship"), "", func() -> void:
			places.switch_to(&"market")
			open_port(0, port_name)])  # (D811: Import, its card blinking)
	if Materials.DROPS.has(id):  # (D604: the farm's chance finds)
		out.append(["star", tr("Found now and then when harvesting, collecting a workshop's goods, serving a customer or gathering"), ""])
	if item.kind in WishRules.KINDS and not item.rare and item.price > 0:
		# (D604, the owner: "for materials, add that they can be wished for at the temple; every way, how and where")
		out.append(["kokorozuke", tr("Wish for it at the old temple (the market), %d a day") % WishRules.WISHES_A_DAY,
			Money.t("%d心付") % WishRules.price(item), func() -> void:
				places.switch_to(&"market")
				open_temple(id)])  # (D811: its tab, its card blinking)  # (the currency's own sign, never its word by a number)
	var upgrades: Array[String] = []
	for lv: int in Materials.UPGRADE_ITEMS.size():
		if (Materials.UPGRADE_ITEMS[lv] as Dictionary).has(id):
			upgrades.append(str(lv + 2))
	if not upgrades.is_empty():  # (D604: what it is for)
		out.append(["star", tr("Needed to upgrade a building to level"), ", ".join(upgrades), func() -> void:  # (D811)
			var ups: Array = _task_go_list({"kind": "upgrade_any", "item": ""})
			if not ups.is_empty():
				(ups[0][2] as Callable).call()])
	if id == "land_deed":  # (D691, the owner: "where do I get land deeds?")
		out.append(["land", tr("Needed to buy more land at the market (the land office)"), "", func() -> void:
			places.switch_to(&"market")
			var mk := places.places.get(&"market") as MarketBase
			if mk != null:
				open_land_office(mk)])
		out.append(["catalog_town_hall", tr("Requested at the town hall in the market: coins, kokorozuke, materials and a wait"), "", func() -> void:
			places.switch_to(&"market")
			open_town_hall(0)])
		out.append(["star", tr("Now and then from the day's challenges, the grand reward packs and digging in the wilds"), ""])
	if out.is_empty():
		match item.kind:
			ItemData.Kind.MATERIAL:
				out.append(["wood", tr("A material: for building, upgrades and crafting."), ""])
			ItemData.Kind.PRODUCT:
				out.append(["build", tr("Made in a workshop or cooked at a stall."), ""])
	if item.unlock_level > game.level:
		out.append(["star", tr("Opens at"), tr("Level %d") % item.unlock_level])
	# (its price, a crop's seeds, time, yield and season: the item window adds them after this)
	if not String(item.store).is_empty():
		var sold_id: String = id
		out.append(["shop", tr("Sold at"), sold_at_names(item), func() -> void: _go_seller_of(sold_id)])
	# D879 (the owner: "this kind of window also has a line, clickable, to the priority window"): Priority, on the tab
	# for this good (its crops, orchard, workshops, animals, or the market's sale), its card blinking
	var prio_tab: int = _prio_tab_of(item)
	var prio_name: String = tr(item.display_name)
	out.append(["star", tr("Make it a priority: on sale, or first in line"), "", func() -> void: open_priority(prio_tab, prio_name)])
	return out


## D811: travels there and waits until it is shown (the curtain lifted), at most about 10 s.
func _arrive(where: StringName) -> void:
	places.switch_to(where)
	for k: int in 600:
		if places.current == where and not places._switching:
			break
		await get_tree().process_frame
	await get_tree().process_frame


## D811: to a spot of a forest (or mountain) find: travel there, the camera on the nearest one, an arrow over it.
func _go_find(where: StringName, find_id: String) -> void:
	await _arrive(where)
	var p: PlaceBase = places.places.get(where) as PlaceBase
	if p == null or p.layout == null:
		return
	var best: Node3D = null
	for i: int in mini(p.layout.pieces.size(), p.piece_nodes.size()):
		if p.layout.pieces[i].kind != PlacePiece.Kind.GATHER or p.piece_nodes[i] == null:
			continue
		var f: ForestFindData = MarketRules.forest_find(game, gather_key(i, where))
		if f != null and String(f.id) == find_id:
			best = p.piece_nodes[i]
			if MarketRules.gather_left(game, gather_key(i, where)) <= 0:
				break  # (a ready one first)
	if best != null:
		_point_world(best)


## D811: to the fields (or the paddies) at the farm, an arrow over the first free one.
func _go_fields(paddy: bool) -> void:
	await _arrive(&"farm")
	var farm: PlaceBase = places.places.get(&"farm") as PlaceBase
	if farm == null or farm.layout == null:
		return
	for i: int in mini(farm.layout.pieces.size(), farm.piece_nodes.size()):
		var kind: int = farm.layout.pieces[i].kind
		if kind == (PlacePiece.Kind.PADDY if paddy else PlacePiece.Kind.FIELD) and farm.piece_nodes[i] != null:
			_point_world(farm.piece_nodes[i])
			return


## D811: to a tree of that kind on the farm (an arrow over it), else Tama's Trees with its sapling blinking.
func _go_tree(tree_id: String) -> void:
	var tree: TreeData = game.tree_types.get(StringName(tree_id)) as TreeData
	await _arrive(&"farm")
	var farm: PlaceBase = places.places.get(&"farm") as PlaceBase
	if farm != null:
		for n: Node in farm.find_children("*", "Node3D", true, false):
			if String((n as Node3D).get_meta(&"tree", "")) == tree_id:
				_point_world(n as Node3D)
				return
	_go_store(1, tr(tree.display_name) if tree != null else "")


## D786: the info card's lines lead there. A farm building's window (Tama's store when there is none yet).
func _go_workshop(ws: String) -> void:
	places.switch_to(&"farm")
	if _farm_has(ws) or (not MarketRules.FARM_BUILD.has(ws) and _farm_fixed(ws)):
		_go_farm_building(ws)
	else:
		_go_store(6 if MarketRules.ANIMALS.has(MarketRules.base_of(ws)) else 5, building_name(ws))


## A kind of market shop: the player's own one (its window), else the market shop with its card blinking.
func _go_kind_shop(town_id: String) -> void:
	var market := places.places.get(&"market") as MarketBase
	places.switch_to(&"market")
	if market != null and market.layout != null:
		for slot: BuildingSlot in market.layout.buildings:
			var t: TownBuildingData = game.lot_type(slot.id)
			if t != null and String(t.id) == town_id:
				market.camera.target_position = slot.position
				open_store(market, slot, 0)
				return
	for d: BuildPieceData in MarketGrid.all_pieces():
		if String(d.town) == town_id and not d.fixed:
			_open_build_shop(MarketBuilder.section_of(int(d.category)), tr(d.display_name))
			return
	_open_build_shop(3)


## Where a good sells: the player's shop that sells it (its window), else the kind of shop to build.
func _go_seller_of(item_id: String) -> void:
	for t: TownBuildingData in game.town_types.values():
		if t.kind == TownBuildingData.Kind.SHOP and _sells(t, item_id):
			var market := places.places.get(&"market") as MarketBase
			if market != null and market.layout != null:
				for slot: BuildingSlot in market.layout.buildings:
					var lt: TownBuildingData = game.lot_type(slot.id)
					if lt != null and lt.id == t.id:
						_go_kind_shop(String(t.id))
						return
	for t2: TownBuildingData in game.town_types.values():
		if t2.kind == TownBuildingData.Kind.SHOP and _sells(t2, item_id):
			_go_kind_shop(String(t2.id))
			return


## D504, D635: the places that sell `item`, by name ("Vegetable stall, Farm stand"; at most three), "" for none.
func sold_at_names(item: ItemData) -> String:
	if item == null or String(item.store).is_empty():
		return ""
	var sellers: Array[String] = []
	var buildable: Dictionary = {}  # (D759: only the kinds a market-shop piece builds)
	for d: BuildPieceData in MarketGrid.all_pieces():
		if d.town != &"" and not d.fixed:
			buildable[String(d.town)] = true
	for t: Variant in game.town_types.values():
		var tt: TownBuildingData = t
		if tt.kind == TownBuildingData.Kind.SHOP and _sells(tt, String(item.id)) and sellers.size() < 3 and buildable.has(String(tt.id)):
			sellers.append(tr(tt.display_name))
	return ", ".join(sellers) if not sellers.is_empty() else tr(String(FAMILY_NAMES.get(String(item.store), GamePlay.plain_words(String(item.store)))))


## Polish-02 #42: the surfaces a piece stands on or holds, in words.
const SURFACE_WORDS: Dictionary = {"ground": "Ground", "path": "Paths", "water": "Water", "rim": "A pond's rim", "deck": "Decks",
	"rail": "Railings", "wall": "Walls", "counter": "Counters", "fence_top": "Fence tops"}
const _WORDS_SURFACES: Array = ["Ground", "Paths", "Water", "A pond's rim", "Decks", "Railings", "Walls", "Counters", "Fence tops",  # i18n
	"%s × %s m", "Stands on", "Holds", "Grass and paths on the farm", "Drag to turn it"]  # i18n


## A placed piece's catalogue id when it is a decoration bought from the shop ("" otherwise).
var _decor_ids: Dictionary = {}


func _decor_id(piece: PlacePiece) -> String:
	if catalog == null or piece == null or piece.model == null or piece.kind in [PlacePiece.Kind.FIELD, PlacePiece.Kind.PADDY,
			PlacePiece.Kind.ORCHARD, PlacePiece.Kind.GATHER, PlacePiece.Kind.FISHING]:
		return ""
	var path: String = piece.model.resource_path
	if _decor_ids.is_empty():
		for e: Dictionary in catalog.entries:
			if String(e.get("kind", "")) == "decor":
				_decor_ids[String(e.get("model", ""))] = String(e.id)
	return String(_decor_ids.get(path, ""))


## Polish-01 item 13: the seats a stall bought, as little benches out to the sides of its line (made once per count).
func _show_seats(market: MarketBase, slot: BuildingSlot, _node: Node3D) -> void:
	if market == null or market.visitors == null:
		return
	# D487: a restaurant's seats are real benches too (they sat on the air), full height (the sitting pose's)
	var restaurant: bool = MarketVisitors.is_restaurant(slot)
	var n: int = market.visitors.seats_of(slot) if restaurant else market.visitors.eat_seats(slot)  # (D735: eating seats only at food or drink shops)
	var holder := market.get_node_or_null("Seats_" + String(slot.id)) as Node3D
	var waits: int = 0 if restaurant else market.visitors.wait_seats(slot)
	if n == 0 and waits == 0:
		if holder != null:
			holder.queue_free()
		return
	# (D741, the owner: "moving the shop, its seats must move too": redrawn when the shop stands somewhere else)
	var where: String = "%.2f,%.2f,%.1f" % [slot.position.x, slot.position.z, slot.yaw_degrees]
	if holder != null and int(holder.get_meta(&"count", 0)) == n * 100 + waits and int(holder.get_meta(&"look", 0)) == 6 \
			and String(holder.get_meta(&"where", "")) == where:
		return  # (D730: look 2: eating seats with their tray tables, the waiting bench apart)
	if holder != null:
		holder.free()
	holder = Node3D.new()
	holder.name = "Seats_" + String(slot.id)
	holder.set_meta(&"count", n * 100 + waits)
	holder.set_meta(&"look", 6)
	holder.set_meta(&"where", where)
	market.add_child(holder)
	for i: int in n:
		var at: Vector3 = market.visitors.seat_spot(slot, i) if restaurant else market.visitors.stall_seat_spot(slot, i)
		if market.walk_height(at.x, at.z) < LookDev.WATER_LEVEL + 0.05:
			continue
		var ground := Vector3(at.x, market.walk_height(at.x, at.z), at.z)
		# (D737: a restaurant's diners too: each their own stool and tray table, drawn where they sit)
		# (D737, the owner: "the seat art needs fixing": the bench model crossed the sitter; an eating seat drawn to fit:
		# a round stool where they sit, a little red lacquer tray table before them, both facing out)
		holder.add_child(_seat_stool(ground))
		holder.add_child(_seat_table(ground + slot.front() * 0.5))
	if not restaurant:  # (D730: the waiting bench by the line: plain wood, a 待 plaque, apart from the eating seats)
		var right: Vector3 = slot.front().cross(Vector3.UP).normalized()
		for k: int in market.visitors.wait_seats(slot):
			var wat: Vector3 = market.visitors.wait_seat_spot(slot, k)
			if market.walk_height(wat.x, wat.z) < LookDev.WATER_LEVEL + 0.05:
				continue
			var wground := Vector3(wat.x, market.walk_height(wat.x, wat.z), wat.z)
			holder.add_child(_seat_bench(wground, right))
			if k == 0:
				var plaque := Label3D.new()
				plaque.text = "待"
				plaque.font = UiStyle.TITLE_FONT
				plaque.font_size = 48
				plaque.pixel_size = 0.006
				plaque.modulate = Color(0.2, 0.12, 0.08)
				plaque.outline_size = 10
				plaque.outline_modulate = Color(0.95, 0.88, 0.72)
				plaque.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
				plaque.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				holder.add_child(plaque)
				plaque.position = wground + Vector3(0, 0.95, 0)


## D737: a round wooden stool, its top at sitting height (Seats.POSE_HEIGHT), on four legs.
func _seat_stool(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var wood := _seat_mat(Color(0.55, 0.38, 0.22), 0.8)
	var top := CylinderMesh.new()
	top.top_radius = 0.19
	top.bottom_radius = 0.19
	top.height = 0.05
	_seat_part(root, top, Vector3(0, Seats.POSE_HEIGHT - 0.025, 0), wood)
	for k: int in 4:
		var a: float = TAU * (k + 0.5) / 4.0
		var leg := CylinderMesh.new()
		leg.top_radius = 0.022
		leg.bottom_radius = 0.026
		leg.height = Seats.POSE_HEIGHT - 0.05
		_seat_part(root, leg, Vector3(cos(a) * 0.13, (Seats.POSE_HEIGHT - 0.05) * 0.5, sin(a) * 0.13), wood)
	return root


## D737: a low tray table in red lacquer, its top below the sitter's hands.
func _seat_table(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var lacquer := _seat_mat(Color(0.62, 0.12, 0.1), 0.35)
	var top := BoxMesh.new()
	top.size = Vector3(0.4, 0.04, 0.3)
	_seat_part(root, top, Vector3(0, 0.5, 0), lacquer)
	for x: float in [-0.16, 0.16]:
		for z: float in [-0.11, 0.11]:
			var leg := BoxMesh.new()
			leg.size = Vector3(0.035, 0.48, 0.035)
			_seat_part(root, leg, Vector3(x, 0.24, z), lacquer)
	return root


## D737: a plain wooden waiting bench, its long side across `along`, its board at sitting height.
func _seat_bench(at: Vector3, along: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.basis = Basis(along.normalized(), Vector3.UP, along.normalized().cross(Vector3.UP).normalized())
	var wood := _seat_mat(Color(0.48, 0.34, 0.22), 0.85)
	var board := BoxMesh.new()
	board.size = Vector3(1.1, 0.06, 0.34)
	_seat_part(root, board, Vector3(0, Seats.POSE_HEIGHT - 0.03, 0), wood)
	for x: float in [-0.44, 0.44]:
		var leg := BoxMesh.new()
		leg.size = Vector3(0.07, Seats.POSE_HEIGHT - 0.06, 0.28)
		_seat_part(root, leg, Vector3(x, (Seats.POSE_HEIGHT - 0.06) * 0.5, 0), wood)
	return root


static func _seat_mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _seat_part(root: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	root.add_child(mi)


## Polish-01 item 18: Rush buttons on a bubble: finish now for coins, or for kokorozuke (night customers' tips).
func _rush_actions(b: ActionBubble, kind: String, key: String) -> void:
	var price: Vector2i = MarketRules.rush_price(game, kind, key)
	if price == Vector2i.ZERO:
		return
	b.rush(price.x, false, func() -> void: _rush(key, kind, "coins"), game.coins >= price.x)  # (polish-04 #19)
	b.rush(price.y, true, func() -> void: _rush(key, kind, "kokorozuke"), game.kokorozuke >= price.y)


func _rush(key: String, kind: String, pay: String) -> void:
	var r: BackendResult = await ask(&"rush", {"kind": kind, "key": key, "pay": pay})
	if r.accepted:
		_sound(&"chime")
		hud.toast(tr("Done now!"))
		if _window != null and is_instance_valid(_window):
			_window._refresh = 0.0
