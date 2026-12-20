class_name BuildMode
extends Node
## The farm's build mode. Polish-03 #4–11 (the owner: "same build mode for farm, market and farmhouse; match Hibi
## Town's flow"), on the shared BuildSession and BuildBar:
## - entering it, only the build bar is on screen (the HUD steps aside);
## - Place…: the player's own things (decorations, stalls, saplings), and a Shop button: the shop's sections, a quantity
##   pop-up, "Add to cart" (paid on Done, one request); closing the shop returns to Place;
## - the chosen thing stays in hand to place several in a row: its footprint green while one is left, red when none is
##   (or where it can't stand); the × over it stops placing; R turns it (15°, 1° with Shift; buildings a quarter);
## - a click on a placed thing: Move, Put back, Sell (50%), Destroy (trees: Move, or Clear with the cleaning tool for
##   half back; plots and buildings: Move);
## - Undo, Redo, Discard, Done: everything is pending until Done (its confirmation lists what the cart holds, to pay
##   for or not); Discard (asked first) puts everything back as it was.
## Moves go straight into the game's saved layout changes (GameState.edits); what costs or pays is a request on Done.

## D576 (the owner: "free move, following the mouse exactly"): placing and moving follow the mouse (a centimetre step).
const GRID: float = 0.01
const GRID_BUILDING: float = 0.01

var game: GameState
var hud: GameHud
var play: GamePlay
var active: bool = false
## What is in the hand: {type: "piece" | "building" | "new", index, slot, entry, node, from: Transform3D, yaw}
var held: Dictionary = {}
var session := BuildSession.new()
## Polish-03 #8: the placed thing the pill is over: {type: "piece" | "building", index, slot, node}.
var chosen: Dictionary = {}
var _ring: MeshInstance3D
var _valid: bool = false
var _ops: Array = []   # every step of the session that Done acts on: {kind, alive, ...}
var _bar: BuildBar
var _start_owned: Dictionary = {}  # key -> how many the player had when the session began
var _place_window: CatalogWindow
## Polish-04 #12 (the owner: "in tree build mode (planting trees), only trees can be placed"): Place and the shop show
## only trees, and only trees can be picked up.
var tree_mode: bool = false
## D1319 (polish-05 §1, Project 2: "island build mode"): building on Hoshimi-jima, once the keeper's house is repaired:
## decorations only, set down in the village on dry land; the island's own rocks and trees stay where they are.
var island: bool = false
var _op_ids: int = 0
var _right_at: Vector2 = Vector2.INF  # (where the right button went down: a click, not a turn of the camera)


func toggle() -> void:
	if active:
		ask_done()
		return
	start()


func start() -> void:
	if active:
		return
	island = play != null and play.place() is IslandBase
	if island and not island_allowed(game):
		if hud != null:
			hud.toast(tr("Repair the keeper's house first: then you can decorate the island."))
		return
	if play != null and not island and not play.place() is FarmBase:  # (polish-04 #15: build mode only on the farm and in the market)
		return
	active = true
	session.clear()
	_ops.clear()
	_start_owned.clear()
	chosen = {}
	_show_bar(true)
	_update_hint()


## D1319: the island's build mode opens with its keeper's house repaired.
static func island_allowed(state: GameState) -> bool:
	return state != null and IslandRules.restored(state, "keeper_house")


## D1319: what can go on the island: the catalogue's decorations (no stalls, trees, plots, workshops or pens).
static func island_entry(e: Dictionary) -> bool:
	return String(e.get("kind", "")) == "decor"


# --- the player's things and the shop -------------------------------------------------------------------------------

## Polish-04 #12: build mode for planting trees only (Tama's Trees → Plant).
func start_tree_mode() -> void:
	if active and not tree_mode:
		ask_done()
		return
	start()
	if not active:
		return
	tree_mode = true
	_update_hint()
	open_place()


## What the player has to place here: [{key, name, icon, price, owned, kind, entry | tree}].
func owned_entries() -> Array:
	var out: Array = []
	if tree_mode:
		for t: Variant in game.tree_types.values():
			var tree_only: TreeData = t
			var tkey: String = "sapling:" + String(tree_only.id)
			if _owned(tkey) > 0 or session.in_cart(tkey) > 0:
				out.append(_entry_from_tree(tree_only, _owned(tkey)))
		return out
	for e: Dictionary in play.catalog.entries:
		if island and not island_entry(e):
			continue
		var key: String = _key_of(e)
		var have: int = _owned(key)
		if have > 0 or session.in_cart(key) > 0:
			out.append(_entry_from_catalog(e, have))
	if island:
		return out
	for t: Variant in game.tree_types.values():
		var tree: TreeData = t
		var key: String = "sapling:" + String(tree.id)
		var have: int = _owned(key)
		if have > 0 or session.in_cart(key) > 0:
			out.append(_entry_from_tree(tree, have))
	for kind: String in ["plot", "paddy", "pond"]:  # (polish-03 #30: plots bought to place anywhere)
		if _owned("plot:" + kind) > 0:
			out.append(plot_entry(kind))
	for d: FarmBuildingData in MarketRules.farm_buildings():  # (polish-03 #14: a workshop or pen bought, to place)
		var key: String = "building:" + String(d.id)
		var have: int = _owned(key)
		if have > 0 or session.in_cart(key) > 0:
			out.append(_entry_from_building(d, have))
	return out


## Polish-03 #30 (Hibi Town's land: "single plots you place anywhere free on your farm; place several, then Save buys
## them there"): a plot, paddy or pond to place. In hand, each one set down past what the player has goes into the
## cart at its price (each a little dearer for paddies and ponds); Done pays for them all, then sets them down.
func plot_entry(kind: String) -> Dictionary:
	var pr: Vector2i = FarmLandRules.price(game, kind == "paddy", kind)
	return {"key": "plot:" + kind, "name": tr({"plot": "A new plot", "paddy": "A new rice paddy", "pond": "A pond to fish in"}[kind]),
		"icon": {"plot": "seed_bag", "paddy": "rice", "pond": "fish"}[kind], "price": pr.x, "unlock": pr.y, "owned": _owned("plot:" + kind),
		"kind": "plot", "plot_kind": kind, "auto_cart": true}


func _entry_from_building(d: FarmBuildingData, have: int) -> Dictionary:
	var block: StringName = MarketRules.copy_block(game, String(d.id))
	return {"key": "building:" + String(d.id), "name": tr(d.display_name), "icon": d.icon,
		"price": MarketRules.copy_price(game, String(d.id)), "built": MarketRules.copies_built(game, String(d.id)),
		"blocked": tr("Place the one you have first") if block == &"waiting" else (tr("Upgrade it fully first") if block == &"upgrade" else ""),
		"what": play.farm_building_line(String(d.id)) if play != null else "",
		"unlock": d.unlock_level, "owned": have, "kind": "building", "building": d, "note": tr(d.description)}


func _entry_from_catalog(e: Dictionary, have: int) -> Dictionary:
	return {"key": _key_of(e), "name": tr(String(e.name)), "icon": "catalog_" + String(e.id), "price": int(e.cost),
		"unlock": int(e.get("unlock", 1)), "owned": have, "kind": String(e.kind), "entry": e}


func _entry_from_tree(tree: TreeData, have: int) -> Dictionary:
	return {"key": "sapling:" + String(tree.id), "name": tr(tree.display_name), "icon": play._tree_icon(tree) if play != null else String(tree.fruit),  # (D505: the tree)
		"price": tree.sapling_cost, "unlock": tree.unlock_level, "owned": have, "kind": "sapling", "tree": tree,
		"note": tr("A sapling: plant it anywhere on your meadow; it bears fruit again and again.")}


static func _key_of(e: Dictionary) -> String:
	return "decor:" + GamePlay.entry_key(e) if String(e.kind) == "decor" else GamePlay.entry_key(e)


## What the player owned of `key` (their storehouse; saplings in hand), as it was when the session began.
func _owned(key: String) -> int:
	if _start_owned.has(key):
		return int(_start_owned[key])
	var n: int = 0
	if key.begins_with("sapling:"):
		n = int(game.saplings.get(key.trim_prefix("sapling:"), 0))
	elif key.begins_with("building:") or key.begins_with("plot:"):
		n = int(game.decor_owned.get(key, 0))
	else:
		n = int(game.decor_owned.get(key.trim_prefix("decor:"), 0))
	_start_owned[key] = n
	return n


## The shop's sections here: decorations (and stalls) and trees. Polish-03 #11: planting, it opens on the trees.
func shop_sections() -> Array:
	var decor: Array = []
	for e: Dictionary in play.catalog.entries:
		if island and not island_entry(e):
			continue
		decor.append(_entry_from_catalog(e, _owned(_key_of(e))))
	if island:
		return [["category_decor", tr("Decorations"), decor]]
	var trees: Array = []
	for t: Variant in game.tree_types.values():
		trees.append(_entry_from_tree(t as TreeData, _owned("sapling:" + String((t as TreeData).id))))
	var factories: Array = []
	var pens: Array = []
	for d: FarmBuildingData in MarketRules.farm_buildings():  # (D510c: every kind; another once the ones there are fully upgraded)
		(pens if d.kind == "pen" else factories).append(_entry_from_building(d, 0))
	for list: Array in [factories, pens]:  # (for sale first, then waiting on an upgrade, then later levels)
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ka: int = 2 if int(a.unlock) > game.level else (1 if not String(a.get("blocked", "")).is_empty() else 0)
			var kb: int = 2 if int(b.unlock) > game.level else (1 if not String(b.get("blocked", "")).is_empty() else 0)
			return ka < kb or (ka == kb and int(a.unlock) < int(b.unlock)))
	var land: Array = []
	# D611 (the owner, the Land tab empty: "this is so wrong"): it showed plots to place only once every plot of the
	# field and the paddies was bought; now the field's next plot, the next paddy and the meadows (each opening the land
	# for sale at its tab), then the plots to place anywhere once those are all yours
	for paddy: bool in [false, true]:
		var steps: Array = MarketRules.PADDY_BLOCKS if paddy else MarketRules.LAND_BLOCKS
		var bought: int = game.paddy_land if paddy else game.farm_land
		if bought < steps.size():
			var tab_paddy: bool = paddy
			land.append({"key": "land:" + ("paddy" if paddy else "field"), "icon": "rice" if paddy else "seed_bag",
				"name": tr("Next paddy · joins your paddies") if paddy else tr("Next plot · joins your field"),
				"price": int(steps[bought][0]), "unlock": int(steps[bought][1]), "owned": 0,
				"what": tr("%d of %d bought") % [bought, steps.size()],
				"open": func() -> void: play.open_land_sale(tab_paddy)})
	var areas_left: int = FarmLandRules.AREAS.keys().filter(func(a: Variant) -> bool: return not game.farm_areas.has(String(a))).size()
	if areas_left > 0:
		var first_area: Array = FarmLandRules.AREAS[FarmLandRules.AREAS.keys().filter(func(a: Variant) -> bool: return not game.farm_areas.has(String(a)))[0]]
		land.append({"key": "land:area", "icon": "land", "name": tr("More land: a meadow for the farm"), "price": int(first_area[1]),
			"unlock": int(first_area[2]), "owned": 0, "what": tr("%d meadows left") % areas_left,
			"open": func() -> void:
				play.open_land_sale(false)
				if is_instance_valid(play._window):
					play._window.show_tab(2)})
	for kind: String in ["plot", "paddy"]:  # (D489: no ponds to fish in for sale)
		if FarmLandRules.can_place_more(game, kind == "paddy"):
			land.append(plot_entry(kind))
	if tree_mode:
		return [["sapling", tr("Trees"), trees]]
	return [["category_decor", tr("Decorations"), decor], ["sapling", tr("Trees"), trees], ["star", tr("Factories"), factories],
		["egg", tr("Animal pens"), pens], ["land", tr("Land"), land]]


## Place…: the player's own things, and the Shop button.
func open_place(highlight: String = "") -> void:
	if not active:
		start()
	_cancel_hand()
	_choose({})
	_place_window = BuildShop.open_place(play, session, tr("Place"), owned_entries, start_placing, shop_sections(), _place_tab,
		func(e: Dictionary, qty: int) -> void: _bought(String(e.key), qty), highlight)  # (D977: the card asked for, blinking)
	_place_tab = 0


var _place_tab: int = 0  # (the tab Place… opens on: 0 Owned, then the shop's sections)


## Bought at once while building (`qty` of `key`, already granted by the rules): counted with what the player had
## when building began (_owned keeps that count for the session).
func _bought(key: String, qty: int) -> void:
	if _start_owned.has(key):
		_start_owned[key] = int(_start_owned[key]) + qty


## The shop while building: Place… on the shop's sections (the trees while a sapling is in hand or `trees`).
func open_shop(trees: bool = false) -> void:
	var planting: bool = trees or (not held.is_empty() and String(held.get("entry", {}).get("kind", "")) == "sapling")
	_place_tab = (1 if tree_mode else 2) if planting else 1
	open_place()


# --- the bar -----------------------------------------------------------------------------------------------------------

func _show_bar(on: bool) -> void:
	if play.place() != null:
		play.place().set_people_shown(not on)  # (the owner, 12 Dec: no NPC while building)
	if _bar == null or not is_instance_valid(_bar):
		_bar = BuildBar.make()
		_bar.place_pressed.connect(open_place)
		_bar.undo_pressed.connect(func() -> void: session.undo())
		_bar.redo_pressed.connect(func() -> void: session.redo())
		_bar.discard_pressed.connect(ask_discard)
		_bar.done_pressed.connect(ask_done)
		_bar.drop_pressed.connect(_cancel_hand)
		_bar.action_pressed.connect(_on_action)
		_bar.save_pressed.connect(save_now)
		_bar.buy_more_pressed.connect(_buy_one_more)
		_bar.current_pressed.connect(_take_another)
		_bar.remove_placed.connect(_remove_placed)
		_bar.bind(session)
		_bar.show_coins(game)
		hud.add_child(_bar)
	_bar.visible = on
	_bar.hide_pill()
	_bar.show_x(Vector2.INF)
	_bar.show_current(null)
	_bar.clear_session_xs()
	hud.set_build_mode(on)
	if play.places != null and play.places.switch_ui != null:
		play.places.switch_ui.visible = not on and not hud.hidden_ui


func ask_done() -> void:
	_cancel_hand()
	_choose({})
	play.close_window()
	BuildBar.ask_done(hud, session, game.coins, _on_done_choice)


func _on_done_choice(choice: String) -> void:
	if choice == "keep" or choice == "pay":
		finish(true, choice == "pay")
	elif choice == "skip":
		await _drop_cart_placements()
		finish(true, false)


func ask_discard() -> void:
	_cancel_hand()
	BuildBar.ask_discard(hud, session, func(choice: String) -> void:
		if choice == "discard":
			finish(false, false))


## Done (keep) or Discard (undo everything of this session). `pay`: buy the cart first, in one request.
func finish(keep: bool, pay: bool) -> void:
	_cancel_hand()
	_choose({})
	var p: PlaceBase = play.place()
	if keep and pay and not session.cart.is_empty():
		var r: BackendResult = await play.ask(&"pay_build_cart", {"items": session.cart_items()})
		if not r.accepted:
			hud.toast(tr("Not enough coins for what is in the cart."))
			return
		play._sound(&"coin")
	if keep:
		await _commit(p)
	else:
		await session.undo_all()
		for op: Dictionary in _ops:  # (what was only shown, never placed: gone)
			if String(op.kind) in ["tree", "building", "plot"] and is_instance_valid(op.get("node")):
				(op.node as Node3D).queue_free()
	session.clear()
	_ops.clear()
	_start_owned.clear()
	_last_entry = {}
	active = false
	tree_mode = false
	island = false
	_show_bar(false)
	if p != null:
		play.hud.atmosphere = p.atmosphere()
	game.save_game()
	_update_hint()


## Polish-04 #13 (the owner: "Save saves the layout without leaving build mode and with no confirmation; Done and
## Discard keep theirs"): what was bought into the cart is paid (the player chose each with its quantity), everything
## placed, moved, put back or sold is kept, and a new session starts; the thing in hand comes back into the hand.
func save_now() -> void:
	if not active:
		return
	var again: Dictionary = held.get("entry", {}) if String(held.get("type", "")) == "new" else {}
	_cancel_hand()
	_choose({})
	var p: PlaceBase = play.place()
	if not session.cart.is_empty():
		var r: BackendResult = await play.ask(&"pay_build_cart", {"items": session.cart_items(), "confirmed": true})
		if not r.accepted:
			hud.toast(tr("Not enough coins for what is in the cart."))
			return
		play._sound(&"coin")
	await _commit(p)
	session.clear()
	_ops.clear()
	_start_owned.clear()
	if p != null:
		play.hud.atmosphere = p.atmosphere()
	game.save_game()
	hud.toast(tr("Saved."))
	if not again.is_empty():
		var key: String = String(again.key)
		if session.left(key, _owned(key)) > 0 or bool(again.get("auto_cart", false)):
			var fresh: Dictionary = again.duplicate()
			fresh.owned = _owned(key)
			start_placing(fresh)


## Polish-04 #14: one more of the thing in hand (or the last one placed), paid at once (the owner, 12 Dec: no cart);
## then it is in hand.
func _buy_one_more() -> void:
	var e: Dictionary = held.entry if String(held.get("type", "")) == "new" else _last_entry
	if e.is_empty() or bool(e.get("auto_cart", false)) or int(e.get("unlock", 1)) > game.level:
		return
	var key: String = String(e.key)
	var r: BackendResult = await play.ask(&"pay_build_cart", {"items": [{"key": key, "qty": 1}], "confirmed": true})
	if not r.accepted:
		return
	play._sound(&"coin")
	_bought(key, 1)
	if held.is_empty():
		_choose({})
		start_placing(e)


## The thing last taken in hand from Place…: after it is set down the hand lets go (the owner, 12 Dec: the next one in
## hand over the one just placed looked like a copy); the bar keeps it beside Place… to take another or buy one more.
var _last_entry: Dictionary = {}


## The bar's picture of the last thing placed: another one in hand.
func _take_another() -> void:
	if _last_entry.is_empty() or not active or not held.is_empty():
		return
	var key: String = String(_last_entry.key)
	if session.left(key, _owned(key)) <= 0 and not bool(_last_entry.get("auto_cart", false)):
		hud.toast(tr("None left: buy one more, or buy more in Place…"))
		return
	_choose({})
	start_placing(_last_entry)


## Polish-04 #10: the ✕ over a thing placed this session: it goes back (its own undo step, so Undo brings it again).
func _remove_placed(id: String) -> void:
	for op: Dictionary in _ops:
		if str(op.get("xid", -1)) == id and bool(op.alive):
			await (op.undo as Callable).call()
			session.push(op.redo, op.undo)
			play._sound(&"pop")
			return


## Polish-04 #10: where each thing placed this session is on the screen (for its ✕).
func _session_spots() -> Dictionary:
	var out: Dictionary = {}
	var p: PlaceBase = play.place()
	for op: Dictionary in _ops:
		if not bool(op.alive) or not op.has("xid"):
			continue
		var n: Node3D = op.get("node") as Node3D
		if op.has("slot_id") and p != null:
			n = p.building_nodes.get(op.slot_id) as Node3D
		if n != null and is_instance_valid(n) and n.visible:
			out[str(op.xid)] = _screen_top(n)
	return out


## Don't buy: the things placed from the cart go away (newest first); the rest of the session stays.
func _drop_cart_placements() -> void:
	for i: int in range(_ops.size() - 1, -1, -1):
		var op: Dictionary = _ops[i]
		if bool(op.alive) and bool(op.get("cart", false)):
			await (op.undo as Callable).call()
	session.cart.clear()


## Done: the things placed are used up from the storehouse, saplings planted, things put away stored, sold ones paid.
func _commit(p: PlaceBase) -> void:
	for op: Dictionary in _ops:
		if not bool(op.alive):
			continue
		match String(op.kind):
			"new":
				var r: BackendResult = await Backend.submit(BackendRequest.new(&"use_decor", {"model": String(op.key).trim_prefix("decor:")}))
				if not r.accepted:
					await (op.undo as Callable).call()
				elif bool(op.get("lantern", false)):
					game.record(&"place_lantern")
			"plot":
				(op.node as Node3D).queue_free()
				var rp: BackendResult = await play.ask(&"place_extra_plot", {"x": op.at.x, "z": op.at.z, "r": float(op.yaw), "kind": String(op.plot_kind),
					"paddy": String(op.plot_kind) == "paddy", "owned": true, "confirmed": true})
				if rp.accepted and p is FarmBase:
					play._spawn_extra_plot(p, rp.data.entry)
					play._land_boards(p)
			"building":
				(op.node as Node3D).queue_free()
				var rb: BackendResult = await play.ask(&"place_farm_building", {"id": String(op.id), "x": op.at.x, "z": op.at.z, "yaw": float(op.yaw)})
				if rb.accepted and p != null and p.has_method("add_farm_building"):
					p.add_farm_building(String(rb.data.get("id", op.id)))  # (D510: the copy's own id)
					var farm := p as FarmBase
					if farm != null and farm.life != null:
						farm.life.refresh_animals()
			"tree":
				(op.node as Node3D).queue_free()
				var r2: BackendResult = await play.ask(&"plant_tree", {"plot": MarketRules.free_tree_key(op.at), "tree": String(op.tree)})
				if not r2.accepted:
					hud.toast(tr("A sapling could not be planted there."))
			"store":
				await Backend.submit(BackendRequest.new(&"store_decor", {"model": String(op.model)}))
			"clear":
				var r3: BackendResult = await play.ask(&"remove_tree", {"model": String(op.model), "confirmed": true})
				if r3.accepted:
					hud.toast(Money.t(tr("Tree cleared: %d銭 back")) % int(r3.data.coins))
			"sell":
				var payload: Dictionary = {"model": String(op.model), "x": float(op.x), "z": float(op.z), "yaw": float(op.yaw)}
				if op.has("entry_ref"):
					payload["added"] = (game.place_edits(p.place_id).added as Array).find(op.entry_ref)
					payload["place"] = String(p.place_id)
				else:
					payload["index"] = int(op.index)
				var r4: BackendResult = await play.ask(&"sell_decor", payload)
				if r4.accepted:
					play._sound(&"coin")
	if p != null and play.has_method("_show_orchard"):
		play._show_orchard(p)


func _update_hint() -> void:
	if not active:
		hud.hint("")
	elif held.is_empty() and tree_mode:
		hud.hint(tr("Planting trees: Place... a sapling, or click a tree to move it · Save or Done keeps it all"))
	elif held.is_empty() and not chosen.is_empty():  # (D572: the keys for the chosen thing)
		hud.hint(tr("Drag to move · %s turn, Shift+%s turn back · %s %s size · %s put back · %s sell") % [Controls.key_text(&"hibi_turn"), Controls.key_text(&"hibi_turn"), Controls.key_text(&"hibi_bigger"), Controls.key_text(&"hibi_smaller"), Controls.key_text(&"hibi_put_back"), Controls.key_text(&"hibi_sell")])  # (D615: the player's keys)
	elif held.is_empty():
		hud.hint(tr("Click something to move it, or Place... · Done keeps it all, Discard undoes it"))
	else:
		hud.hint(tr("Click to place · %s turn, Shift+%s turn back · %s %s size · %s put back · %s sell · Esc stops") % [Controls.key_text(&"hibi_turn"), Controls.key_text(&"hibi_turn"), Controls.key_text(&"hibi_bigger"), Controls.key_text(&"hibi_smaller"), Controls.key_text(&"hibi_put_back"), Controls.key_text(&"hibi_sell")])  # (D615)


# --- placing --------------------------------------------------------------------------------------------------------

## Takes one of a thing in hand (from Place…); after it is set down, the next one is in hand.
func start_placing(entry: Dictionary) -> void:
	var p: PlaceBase = play.place()
	if p == null:
		return
	if not active:
		start()
	_cancel_hand()
	_choose({})
	if not entry.has("key"):  # (an old caller with a catalog entry)
		entry = _entry_from_catalog(entry, _owned(_key_of(entry)))
	var node: Node3D = _model_of(entry)
	if node == null:
		return
	p.add_child(node)
	ToonMaterials.apply(node)
	held = {"type": "new", "entry": entry, "node": node, "yaw": 0.0}
	_last_entry = entry
	_update_hint()


func _show_last() -> void:
	if _last_entry.is_empty() or _bar == null:
		if _bar != null:
			_bar.show_current(null)
		return
	var e: Dictionary = _last_entry
	var left: int = session.left(String(e.key), _owned(String(e.key)))
	_bar.show_current(Icons.best(String(e.icon)), "%s  ×%d" % [String(e.name), maxi(0, left)],
		not bool(e.get("auto_cart", false)) and int(e.get("unlock", 1)) <= game.level, int(e.get("price", -1)))


func _model_of(entry: Dictionary) -> Node3D:
	var path: String = ""
	match String(entry.kind):
		"decor":
			path = String(entry.entry.model)
		"sapling":
			path = (entry.tree as TreeData).model
		"building":
			path = String((entry.building as FarmBuildingData).models[0])
		"plot":
			var plot_scene: PackedScene = play._plot_model(play.place(), String(entry.plot_kind) == "paddy", String(entry.plot_kind))
			return plot_scene.instantiate() as Node3D if plot_scene != null else null
		_:
			path = String((entry.entry.levels as Array)[0])
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var n: Node3D = scene.instantiate()
	if String(entry.kind) == "sapling":
		n.scale = Vector3.ONE * 0.45  # (a young tree)
	if String(entry.kind) == "building":
		# (D894, the owner: "in hand it shows bigger than when placed": placed, a farm building loses its yard, edge
		# stones and banner pole (PlaceBase._place_scene): the same off it in hand; and its own size)
		for part: Node in n.find_children("Yard*", "", true, false) + n.find_children("EdgeStone*", "", true, false) \
				+ n.find_children("BannerPole*", "", true, false):
			part.get_parent().remove_child(part)
			part.free()
		n.scale = Vector3.ONE * (entry.building as FarmBuildingData).model_scale
	return n


func click(point: Vector3) -> void:
	var p: PlaceBase = play.place()
	if p == null or point == Vector3.INF:
		return
	if held.is_empty():
		# (the owner, 12 Dec: "clicking on the object counts, not its footprint": its own model under the mouse; a
		# field or paddy, flat, also by the ground under it)
		var hit: Dictionary = play._object_under(p, play._pick_screen)
		if hit.is_empty():
			var flat: Dictionary = p.pick_at(point, false)
			if not flat.is_empty() and flat.type == "piece":
				hit = flat
		var tree_key: String = play.free_tree_at(point) if p is FarmBase else ""
		if not tree_key.is_empty() and (hit.is_empty() or hit.type != "piece" or (p.layout.pieces[int(hit.index)] as PlacePiece).kind != PlacePiece.Kind.TREE):
			var holder: Node3D = play._free_tree_node(p, tree_key)  # (polish-04 #12: a tree planted on the grass)
			if holder != null:
				_choose({"type": "tree", "key": tree_key, "node": holder})
				return
		if tree_mode and (hit.is_empty() or hit.type != "piece" or (p.layout.pieces[int(hit.index)] as PlacePiece).kind != PlacePiece.Kind.TREE):
			_choose({})
			return
		if hit.is_empty():
			_choose({})
			return
		if hit.type == "piece":
			var i: int = int(hit.index)
			if island and not (p.layout.pieces[i] as PlacePiece).has_meta(&"entry"):
				_choose({})  # (D1319: the island's own rocks and trees are not the player's to move)
				return
			_choose({"type": "piece", "index": i, "node": p.piece_nodes[i]})
		elif island:
			_choose({})  # (D1319: the island's places are restored through their projects, not moved)
		else:
			_choose({"type": "building", "slot": hit.slot, "node": p.building_nodes[(hit.slot as BuildingSlot).id]})
		return
	if not _valid:
		if held.type == "new" and session.left(String(held.entry.key), _owned(String(held.entry.key))) <= 0:
			hud.toast(tr("None left: Buy one more (bottom left)"))
		return  # (the owner, 12 Dec: not allowed there; it stays in hand, red)
	_put_down(p)


## Polish-03 #8: a placed thing chosen: the pill over it with what can be done to it.
func _choose(c: Dictionary) -> void:
	chosen = c
	if _bar == null:
		return
	if c.is_empty():
		_bar.hide_pill()
		_update_hint()
		return
	# polish-04 #11 (the owner: "small buttons above it, no card: X, Move, Sell, Put back, only those possible")
	var actions: Array = ["x", "move", "size"]  # (D570: its size)
	if _look_node(c) != null and play.place().terrain != null:
		var n: Node3D = _look_node(c)
		if play.place().terrain.height(n.position.x, n.position.z) < LookDev.WATER_LEVEL + 0.3:
			actions.append("water")  # (D570: on the water or under it)
	if c.type == "piece":
		var piece: PlacePiece = play.place().layout.pieces[int(c.index)]
		if piece.kind == PlacePiece.Kind.TREE:
			actions.append("clear")  # (polish-01 #23: trees are moved, or cleared with the tool for half back)
		elif _storable(piece):
			actions.append_array(["sell", "store"])
	elif c.type == "building" and MarketRules.farm_building_sellable(game, String((c.slot as BuildingSlot).id)) != &"fixed":
		actions.append("sell")  # (D860: a pen or a workshop, for half of what it cost)
	_bar.show_pill(_screen_top(c.node as Node3D), actions)
	_update_hint()


## D570: the chosen thing's key in the farm's looks, and its node.
func _look_key(c: Dictionary) -> String:
	match String(c.type):
		"piece":
			return "piece:%d" % int(c.index)
		"building":
			return "building:%s" % (c.slot as BuildingSlot).id
		"tree":
			return String(c.key)
	return ""


func _look_node(c: Dictionary) -> Node3D:
	if String(c.type) == "tree":
		var holder: Node3D = (c.node as Node3D).get_parent() as Node3D if c.node != null else null
		return holder if holder != null and holder.name != "FreeTrees" else c.node as Node3D
	return c.node as Node3D


func _storable(piece: PlacePiece) -> bool:
	if piece.has_meta(&"extra") or piece.kind in [PlacePiece.Kind.FIELD, PlacePiece.Kind.PADDY, PlacePiece.Kind.ORCHARD]:
		return false
	var key: String = piece.model.resource_path if piece.model != null else ""
	if key.ends_with(GamePlay.TOOL_SHOP_MODEL) or play._entry_for_key(key).is_empty():
		return false  # (the farmhouse, the tool shop, the well…: part of the farm, moved but kept)
	return true


## D572: + or − on the chosen or held thing: the next size (through the rules).
func _resize(step: int) -> void:
	var c: Dictionary = chosen if not chosen.is_empty() else held
	var key: String = _look_key(c) if not c.is_empty() and String(c.get("type", "")) != "new" else ""
	if key.is_empty():
		return
	var looks: Dictionary = game.place_edits(&"farm").get("looks", {})
	var i: int = MarketRules.PIECE_SIZES.find(float((looks.get(key, {}) as Dictionary).get("size", 1.0)))
	var j: int = clampi((i if i >= 0 else 2) + step, 0, MarketRules.PIECE_SIZES.size() - 1)
	if j == i:
		return
	var r: BackendResult = await play.ask(&"set_piece_look", {"key": key, "size": MarketRules.PIECE_SIZES[j]})
	if r.accepted:
		play.place().apply_look(_look_node(c) if c.has("node") else null, key)
		hud.toast("%s  ·  %d%%" % [BuildBar.SIZE_NAMES[j], roundi(MarketRules.PIECE_SIZES[j] * 100.0)])


## D572 (the owner: "select an object then drag it: move mode is on"): pressing on the chosen thing and dragging picks it
## up (the camera holds still); letting go sets it down there (when it may stand there).
var _drag_from: Vector2 = Vector2.INF
var _dragging: bool = false
const DRAG_PX: float = 8.0


func _input(event: InputEvent) -> void:
	if not active or play == null or play.place() is MarketBase:
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed and not chosen.is_empty() and held.is_empty() and _over_chosen(mb.position):
			_drag_from = mb.position
		elif not mb.pressed:
			_drag_from = Vector2.INF
			if _dragging:
				_dragging = false
				_camera_input(true)
				if not held.is_empty():
					if _valid:
						_put_down(play.place())
					else:
						_cancel_hand()
		return
	var mm := event as InputEventMouseMotion
	if mm != null and _drag_from != Vector2.INF and not _dragging and mm.position.distance_to(_drag_from) > DRAG_PX \
			and mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_dragging = true
		_camera_input(false)
		_on_action("move")


func _over_chosen(at: Vector2) -> bool:
	var p: PlaceBase = play.place()
	var hit: Dictionary = play._object_under(p, at)
	if hit.is_empty():  # (a tree: by the ground under the mouse, close to its trunk; D581: not anywhere)
		if String(chosen.type) != "tree" or not is_instance_valid(chosen.node):
			return false
		var g: Vector3 = p.ground_point(at)
		var t: Vector3 = (chosen.node as Node3D).global_position
		return g != Vector3.INF and Vector2(g.x - t.x, g.z - t.z).length() < 1.5
	if String(hit.type) == "piece" and String(chosen.type) == "piece":
		return int(hit.index) == int(chosen.index)
	if String(hit.type) == "building" and String(chosen.type) == "building":
		return (hit.slot as BuildingSlot).id == (chosen.slot as BuildingSlot).id
	return false


func _camera_input(on: bool) -> void:
	var p: PlaceBase = play.place()
	if p != null and p.camera != null:
		p.camera.input_enabled = on
		if not on:
			p.camera.set("_panning", false)


func _on_action(id: String) -> void:
	var c: Dictionary = chosen
	if c.is_empty() and id in ["sell", "store"] and String(held.get("type", "")) == "piece":
		c = {"type": "piece", "index": int(held.index), "node": held.node}  # (D572: from the pill over a piece being moved)
		_cancel_hand()
	if c.is_empty():
		return
	_choose({})
	var p: PlaceBase = play.place()
	match id:
		"x":
			pass  # (polish-04 #11: just let go of the choice)
		"size":  # (D570: the player's size for it)
			var key: String = _look_key(c)
			var node: Node3D = _look_node(c)
			var looks: Dictionary = game.place_edits(&"farm").get("looks", {})
			BuildBar.pick_size(float((looks.get(key, {}) as Dictionary).get("size", 1.0)), func(s: float) -> void:
				var r: BackendResult = await play.ask(&"set_piece_look", {"key": key, "size": s})
				if r.accepted:
					p.apply_look(node, key))
		"water":  # (D570: on the water, or set down under it)
			var key2: String = _look_key(c)
			var looks2: Dictionary = game.place_edits(&"farm").get("looks", {})
			var next: String = "top" if String((looks2.get(key2, {}) as Dictionary).get("water", "under")) == "under" else "under"  # (D576)
			var r2: BackendResult = await play.ask(&"set_piece_look", {"key": key2, "water": next})
			if r2.accepted:
				p.apply_look(_look_node(c), key2)
				play.hud.toast(tr("Under the water") if next == "under" else tr("On the water"))
		"move" when c.type == "tree":
			var tnode: Node3D = c.node
			held = {"type": "tree", "key": String(c.key), "node": tnode, "from": tnode.transform, "yaw": rad_to_deg(tnode.rotation.y)}
			_update_hint()
		"move":
			if c.type == "piece":
				var i: int = int(c.index)
				var node: Node3D = p.piece_nodes[i]
				held = {"type": "piece", "index": i, "node": node, "from": node.transform, "yaw": (p.layout.pieces[i] as PlacePiece).yaw_degrees}
			else:
				var slot: BuildingSlot = c.slot
				var bnode: Node3D = p.building_nodes[slot.id]
				held = {"type": "building", "slot": slot, "node": bnode, "from": bnode.transform, "yaw": slot.yaw_degrees}
			_update_hint()
		"sell":  # (the owner, 12 Dec: at once, after "Sell it?")
			if c.type == "piece":
				_ask_sell_now(p, int(c.index))
			elif c.type == "building":
				_ask_sell_building(p, c.slot as BuildingSlot)
		"store", "destroy", "clear":
			if c.type == "piece":
				_take_away(p, int(c.index), id)


func _process(_delta: float) -> void:
	var p: PlaceBase = play.place()
	if not active or p == null:
		if _ring != null:
			_ring.visible = false
		return
	_bar.show_session_xs(_session_spots())
	if held.is_empty():
		_show_last()
	if not chosen.is_empty() and is_instance_valid(chosen.node):
		_bar.place_pill(_screen_top(chosen.node as Node3D))
		if held.is_empty():  # (polish-04 #11: a green outline round the chosen thing's footprint, as while placing)
			_valid = true
			_show_ring_at(p, chosen.node as Node3D)
	if held.is_empty():
		if _ring != null and chosen.is_empty():
			_ring.visible = false
		if chosen.is_empty() and _bar._pill.visible:
			_bar.hide_pill()  # (D572: the moved piece's Sell / Put back go once it is set down)
		_bar.show_x(Vector2.INF)
		return
	var node: Node3D = held.node
	if not is_instance_valid(node):
		held = {}
		return
	var point: Vector3 = p.ground_point(get_viewport().get_mouse_position())
	if point == Vector3.INF:
		return
	var grid: float = GRID_BUILDING if held.type == "building" or (held.type == "new" and String(held.entry.kind) in ["stall", "building"]) else GRID
	var at := Vector3(snappedf(point.x, grid), 0.0, snappedf(point.z, grid))
	at.y = _ground(p, at)
	node.position = at + Vector3(0, 0.12, 0)
	node.rotation.y = deg_to_rad(float(held.yaw))
	var in_stock: bool = held.type != "new" or bool(held.entry.get("auto_cart", false)) \
		or session.left(String(held.entry.key), _owned(String(held.entry.key))) > 0
	_valid = in_stock and _room(p, at)
	_show_ring(p, at)
	_bar.show_x(Vector2.INF if _dragging else _screen_top(node))  # (D587, the owner: "while dragging, no Sell, Put back or ✕")
	if _dragging and _bar._pill.visible:
		_bar.hide_pill()
	if String(held.type) == "piece" and not _dragging:  # (D572: Sell and Put back over a placed piece being moved)
		var top: Vector2 = _screen_top(node)
		if not _bar._pill.visible:
			var piece: PlacePiece = p.layout.pieces[int(held.index)]
			if _storable(piece):
				_bar.show_pill(top, ["sell", "store"])
		_bar.place_pill(top - Vector2(0, 44) if top != Vector2.INF else top)
	if held.type == "new":  # (polish-04 #14: what is in hand, beside Place…, how many are left)
		var e: Dictionary = held.entry
		var left: int = session.left(String(e.key), _owned(String(e.key)))
		_bar.show_current(Icons.best(String(e.icon)), "%s  ×%d" % [String(e.name), maxi(0, left)],
			not bool(e.get("auto_cart", false)) and int(e.get("unlock", 1)) <= game.level, int(e.get("price", -1)))
	else:
		_bar.show_current(null)


## Where a thing's top is on the screen (for the × and the pill).
func _screen_top(node: Node3D) -> Vector2:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or node == null or not is_instance_valid(node):
		return Vector2.INF
	var top: Vector3 = node.global_position + Vector3(0, maxf(PlaceBase._size_of(node).y, 0.6) + 0.2, 0)
	if cam.is_position_behind(top):
		return Vector2.INF
	return cam.unproject_position(top)


func _ground(p: PlaceBase, at: Vector3) -> float:
	if p.terrain == null:
		return 0.0
	var h: float = p.terrain.height(at.x, at.z)
	if h < LookDev.WATER_LEVEL:  # (D576: over water it rests on the bed unless set afloat (the Water button))
		return h
	return maxf(h, 0.0) if p.terrain.flatness(at.x, at.z) < 0.99 else 0.0


## Room to set it down: on dry land, and its footprint over nothing else's (polish-01 item 21: footprints, not
## distances; a path tile is floor and may go under or round anything). A sapling: where a tree can grow.
func _room(p: PlaceBase, at: Vector3) -> bool:
	if held.type == "new" and String(held.entry.kind) == "plot":  # (polish-03 #30: the farm's rules for a plot's place)
		var at2 := Vector2(at.x, at.z)
		if not FarmLandRules.FARM_RECT.has_point(at2) or FarmLandRules.FIELD_RECT.has_point(at2) or not FarmLandRules.on_farm_land(game, at2):
			return false
		for e: Variant in game.extra_plots:
			if Vector2(float(e.x), float(e.z)).distance_to(at2) < FarmLandRules.MIN_GAP:
				return false
		for op: Dictionary in _ops:
			if bool(op.alive) and String(op.kind) == "plot" and Vector2(op.at.x, op.at.z).distance_to(at2) < FarmLandRules.MIN_GAP:
				return false
		var pnode: Node3D = held.node
		pnode.remove_meta(&"foot_key")
		return Overlap.has_room(p, Overlap.footprint(pnode), [pnode])
	if held.type == "tree" or (held.type == "new" and String(held.entry.kind) == "sapling"):
		# D630 (the owner: "why can't a tree be planted anywhere like the objects? change it"): a tree goes anywhere on
		# the farm's land like any object (no tree meadow, no room round it); on water only a bought water
		if not FarmLandRules.on_farm_land(game, Vector2(at.x, at.z)):
			return false
		return not (p.terrain != null and p.terrain.height(at.x, at.z) < LookDev.WATER_LEVEL
			and not game.water_plots.has(MarketRules.farm_water_plot_at(p.terrain, at.x, at.z)))  # (D641)
	if island:  # (D1319: in the village, on dry land)
		return IslandBase.VILLAGE.has_point(Vector2(at.x, at.z)) and not (p.terrain != null and p.terrain.height(at.x, at.z) < LookDev.WATER_LEVEL)
	var tile: bool = held.type == "new" and String((held.entry.get("entry", {}) as Dictionary).get("id", "")).begins_with("tile_")
	# D582 (the owner: "anywhere they want, on condition they have bought that land"): on the farm's own land (the
	# base land and the meadows bought)
	if not FarmLandRules.on_farm_land(game, Vector2(at.x, at.z)):
		return false
	# D619 (the owner: "the water must be bought too, then things may go on it"): on the water, that water bought
	if p.terrain != null and p.terrain.height(at.x, at.z) < LookDev.WATER_LEVEL \
			and not game.water_plots.has(MarketRules.farm_water_plot_at(p.terrain, at.x, at.z)):  # (D641: that part bought)
		return false
	if tile:
		return true
	# D570 (the owner: "the footprint isn't important: the player puts things anywhere, even on water"): anywhere on the
	# farm's ground or water; only the farm's plots keep their own rules (above)
	return FarmLandRules.FARM_RECT.has_point(Vector2(at.x, at.z))


func _show_ring(p: PlaceBase, at: Vector3) -> void:
	if _ring == null or not is_instance_valid(_ring):  # (11 Dec: the market's footprint look: a soft patch, see Footprint)
		_ring = Footprint.patch()
	if _ring.get_parent() != p:
		if _ring.get_parent() != null:
			_ring.get_parent().remove_child(_ring)
		p.add_child(_ring)
	var foot: Rect2 = Footprint.object_rect(held.node as Node3D)  # (D571: under its whole base)
	_ring.scale = Vector3(maxf(foot.size.x, 0.4) + 0.2, 1.0, maxf(foot.size.y, 0.4) + 0.2)
	var c: Vector2 = foot.get_center()
	_ring.position = Vector3(c.x, at.y + 0.05, c.y)
	_ring.visible = true
	Footprint.tint(_ring, Footprint.OK if _valid else Footprint.BAD)  # (D571: an outline round its true size)


## Polish-04 #11: the footprint patch round a placed thing (green).
func _show_ring_at(p: PlaceBase, node: Node3D) -> void:
	if _ring == null or not is_instance_valid(_ring):
		_ring = Footprint.patch()
	if _ring.get_parent() != p:
		if _ring.get_parent() != null:
			_ring.get_parent().remove_child(_ring)
		p.add_child(_ring)
	var foot: Rect2 = Footprint.object_rect(node)  # (D571)
	_ring.scale = Vector3(maxf(foot.size.x, 0.4) + 0.2, 1.0, maxf(foot.size.y, 0.4) + 0.2)
	var c: Vector2 = foot.get_center()
	_ring.position = Vector3(c.x, _ground(p, Vector3(c.x, 0, c.y)) + 0.17, c.y)
	_ring.visible = true
	Footprint.tint(_ring, Footprint.OK)


func _put_down(p: PlaceBase) -> void:
	p.decks_changed()  # (D573: the snow's shelter and the walkable decks gathered again where it stands now)
	var node: Node3D = held.node
	var at: Vector3 = node.position - Vector3(0, 0.12, 0)
	match String(held.type):
		"piece":
			var i: int = int(held.index)
			var piece: PlacePiece = p.layout.pieces[i]
			var was := [piece.position, piece.yaw_degrees, held.from as Transform3D]
			var now := [Vector3(at.x, piece.position.y, at.z), float(held.yaw), Transform3D(node.basis, at)]
			var set_to := func(v: Array) -> void:
				piece.position = v[0]
				piece.yaw_degrees = float(v[1])
				if is_instance_valid(node):
					node.transform = v[2]
					p.moved(node)  # (D742: its grass, its pond's water, with it)
				_save_piece(p, game.place_edits(p.place_id), i)
			set_to.call(now)
			session.push(func() -> void: set_to.call(was), func() -> void: set_to.call(now))
		"building":
			var slot: BuildingSlot = held.slot
			var was_b := [slot.position, slot.yaw_degrees, held.from as Transform3D]
			var now_b := [Vector3(at.x, 0, at.z), float(held.yaw), Transform3D(node.basis, at)]
			var set_b := func(v: Array) -> void:
				slot.position = v[0]
				slot.yaw_degrees = float(v[1])
				if is_instance_valid(node):
					node.transform = v[2]
					p.moved(node)  # (D742: its grass, its pond's water, with it)
				_save_building(p, slot)
			set_b.call(now_b)
			session.push(func() -> void: set_b.call(was_b), func() -> void: set_b.call(now_b))
			play.staff_refresh_now()  # (D724: its staff where it stands now)
		"new":
			_place_new(p, at)
			return
		"tree":  # (polish-04 #12: a planted tree to its new spot, a request; undone by moving it back)
			var from_key: String = String(held.key)
			var to_key: String = MarketRules.free_tree_key(at)
			var tnode: Node3D = node
			var move_to := func(a: String, b: String) -> bool:
				var r: BackendResult = await play.ask(&"move_tree", {"from": a, "to": b})
				if r.accepted and is_instance_valid(tnode):
					tnode.name = b.replace(":", "_").replace("-", "m")
					var pos: Vector3 = MarketRules.free_tree_position(b)
					pos.y = p.terrain.height(pos.x, pos.z) if p.terrain != null else 0.0
					tnode.position = pos
				return r.accepted
			held = {}
			if not await move_to.call(from_key, to_key):
				if is_instance_valid(tnode):
					tnode.transform = Transform3D(tnode.basis, MarketRules.free_tree_position(from_key))
			else:
				session.push(func() -> void: await move_to.call(to_key, from_key), func() -> void: await move_to.call(from_key, to_key))
			if _ring != null:
				_ring.visible = false
			play._sound(&"knock")
			_update_hint()
			return
	held = {}
	if _ring != null:
		_ring.visible = false
	play._sound(&"knock")
	play.hud.atmosphere = p.atmosphere()
	_update_hint()


## A building's place saved: a bought one in its stall entry, the farm's own in the buildings' moves.
func _save_building(p: PlaceBase, slot: BuildingSlot) -> void:
	var e: Dictionary = game.place_edits(p.place_id)
	for st: Dictionary in e.stalls:
		if String(st.id) == String(slot.id):
			st.x = slot.position.x
			st.z = slot.position.z
			st.yaw = slot.yaw_degrees
			return
	e.buildings[String(slot.id)] = [slot.position.x, slot.position.z, slot.yaw_degrees]


## A new thing set down; the next one of the same comes into the hand.
func _place_new(p: PlaceBase, at: Vector3) -> void:
	var entry: Dictionary = held.entry
	var key: String = String(entry.key)
	var node: Node3D = held.node
	var yaw: float = float(held.yaw)
	if bool(entry.get("auto_cart", false)) and session.left(key, _owned(key)) <= 0:  # (polish-03 #30: bought as it is set down)
		var kind: String = String(entry.plot_kind)
		var spec: Array = {"plot": FarmLandRules.EXTRA_FIELD, "paddy": FarmLandRules.EXTRA_PADDY, "pond": FarmLandRules.EXTRA_POND}[kind]
		session.add_to_cart(key, String(entry.name), String(entry.icon), int(entry.price), 1)
		var q: int = session.in_cart(key)
		session.cart[key].price = int(entry.price) + int(spec[1]) * (q - 1) / 2  # (the average: the total is each one's own price)
	var cart: bool = session.take(key, _owned(key))
	_op_ids += 1
	var op: Dictionary = {"kind": "new", "key": key, "alive": true, "cart": cart, "xid": _op_ids, "node": node}
	node.position = at
	match String(entry.kind):
		"decor":
			var piece := PlacePiece.new()
			piece.model = load(String(entry.entry.model)) as PackedScene
			piece.kind = int(entry.entry.piece_kind) as PlacePiece.Kind
			piece.atmosphere = int(entry.entry.atmosphere)
			piece.position = Vector3(at.x, 0, at.z)
			piece.yaw_degrees = yaw
			var added: Dictionary = {"model": String(entry.entry.model), "kind": int(entry.entry.piece_kind), "x": at.x, "z": at.z,
				"yaw": yaw, "atmosphere": int(entry.entry.atmosphere)}
			piece.set_meta(&"entry", added)  # (polish-03 #1: its moves go into its own entry)
			op["lantern"] = int(entry.entry.get("piece_kind", 0)) == PlacePiece.Kind.LANTERN
			var show := func() -> void:
				piece.removed = false
				node.visible = true
				p.layout.pieces.append(piece)
				while p.piece_nodes.size() < p.layout.pieces.size() - 1:
					p.piece_nodes.append(null)
				p.piece_nodes.append(node)
				(game.place_edits(p.place_id).added as Array).append(added)
			var hide := func() -> void:
				var idx: int = p.layout.pieces.find(piece)
				if idx >= 0:
					p.layout.pieces.remove_at(idx)
					if idx < p.piece_nodes.size():
						p.piece_nodes.remove_at(idx)
				node.visible = false
				(game.place_edits(p.place_id).added as Array).erase(added)
			show.call()
			op["undo"] = func() -> void:
				hide.call()
				op.alive = false
				session.give_back(key)
			op["redo"] = func() -> void:
				show.call()
				op.alive = true
				session.take(key, _owned(key))
		"building":  # (polish-03 #14: built on Done, where it stands)
			op.kind = "building"
			op["id"] = String((entry.building as FarmBuildingData).id)
			op["at"] = at
			op["yaw"] = yaw
			op["node"] = node
			op["undo"] = func() -> void:
				node.visible = false
				op.alive = false
				session.give_back(key)
			op["redo"] = func() -> void:
				node.visible = true
				op.alive = true
				session.take(key, _owned(key))
		"plot":
			op.kind = "plot"
			op["plot_kind"] = String(entry.plot_kind)
			op["at"] = at
			op["yaw"] = yaw
			op["node"] = node
			op["undo"] = func() -> void:
				node.visible = false
				op.alive = false
				session.give_back(key)
			op["redo"] = func() -> void:
				node.visible = true
				op.alive = true
				session.take(key, _owned(key))
		"sapling":
			op.kind = "tree"
			op["tree"] = String((entry.tree as TreeData).id)
			op["at"] = at
			op["node"] = node
			op["undo"] = func() -> void:
				node.visible = false
				op.alive = false
				session.give_back(key)
			op["redo"] = func() -> void:
				node.visible = true
				op.alive = true
				session.take(key, _owned(key))
		_:  # (a stall or building from the catalogue)
			node.queue_free()
			var slot := BuildingSlot.new()
			slot.id = StringName("player_%s_%d" % [entry.entry.id, Time.get_ticks_msec()])
			for path: Variant in entry.entry.levels:
				slot.levels.append(load(String(path)) as PackedScene)
			slot.level = 1
			slot.in_menu = false
			slot.buy_distance = [1.5, 1.8, 2.1, 2.3]
			slot.level_forward = [0.0, 0.0, 0.0, 0.0]
			slot.position = Vector3(at.x, 0, at.z)
			slot.yaw_degrees = yaw
			var st: Dictionary = {"id": String(slot.id), "levels": entry.entry.levels, "x": at.x, "z": at.z, "yaw": yaw}
			op.erase("node")
			op["slot_id"] = slot.id
			var add_slot := func() -> void:
				p.layout.buildings.append(slot)
				p.set_building_level(slot.id, 1)
				(game.place_edits(p.place_id).stalls as Array).append(st)
			var remove_slot := func() -> void:
				p.layout.buildings.erase(slot)
				var bn := p.building_nodes.get(slot.id) as Node3D
				if bn != null:
					bn.queue_free()
				p.building_nodes.erase(slot.id)
				(game.place_edits(p.place_id).stalls as Array).erase(st)
			add_slot.call()
			op["undo"] = func() -> void:
				remove_slot.call()
				op.alive = false
				session.give_back(key)
			op["redo"] = func() -> void:
				add_slot.call()
				op.alive = true
				session.take(key, _owned(key))
	_ops.append(op)
	session.push(op.undo, op.redo)
	play._sound(&"knock")
	play.hud.atmosphere = p.atmosphere()
	held = {}
	if _ring != null:
		_ring.visible = false
	if _bar != null:
		_bar.show_x(Vector2.INF)
	start_placing(entry)  # (the owner, 12 Dec: the next one stays in hand; red when none is left: Buy one more)
	if not held.is_empty():
		held.yaw = yaw


func _save_piece(p: PlaceBase, e: Dictionary, i: int) -> void:
	var piece: PlacePiece = p.layout.pieces[i]
	if piece.has_meta(&"entry"):  # (polish-03 #1: an extra plot or a placed decoration: its own save entry)
		var d: Dictionary = piece.get_meta(&"entry")
		d.x = piece.position.x
		d.z = piece.position.z
		if piece.has_meta(&"extra"):
			d.r = piece.yaw_degrees
		else:
			d.yaw = piece.yaw_degrees
			d.removed = piece.removed
	elif i < p.own_pieces:
		e.pieces[str(i)] = [piece.position.x, piece.position.z, piece.yaw_degrees, piece.removed]


## The thing in hand let go: a new one goes (nothing used), a placed one goes back where it was.
func _cancel_hand() -> void:
	if held.is_empty():
		return
	var node: Node3D = held.node
	if held.type == "new":
		node.queue_free()
	elif is_instance_valid(node):
		node.transform = held.from
	if _bar != null:
		_bar.show_current(null)
	held = {}
	if _ring != null:
		_ring.visible = false
	if _bar != null:
		_bar.show_x(Vector2.INF)
	_update_hint()


## The owner, 12 Dec ("Sell takes effect right away, with the confirmation"): "Sell it?" with half its price, then
## sold at once (one request); it can't be undone, so it is not an Undo step.
## D860: a pen or a workshop sold, after a card that says it gives back half of all it cost (the building, its
## upgrades, its animals); not while it is making something.
func _ask_sell_building(p: PlaceBase, slot: BuildingSlot) -> void:
	var id := String(slot.id)
	if MarketRules.farm_building_sellable(game, id) == &"busy":
		hud.toast(tr("It is still making something: collect its work first."))
		return
	var spent: int = MarketRules.farm_building_spent(game, id)
	var back: int = MarketRules.farm_building_resale(game, id)
	var name_text: String = tr(String(GamePlay.FARM_NAMES.get(MarketRules.base_of(id), slot.display_name)))
	var text: String = Money.t(tr("%s: you spent %d銭 on it (the building, its upgrades and animals); you get half back, %d銭. Its animals and upgrades go with it. It can't be undone.")) % [name_text, spent, back]
	BuildConfirm.open(hud, tr("Sell it?"), text, [], 0, 0, [["back", tr("Back")], ["sell", tr("Sell")]], func(choice: String) -> void:
		if choice != "sell":
			return
		var r: BackendResult = await play.ask(&"sell_farm_building", {"id": id})
		if not r.accepted:
			return
		play._sound(&"coin")
		hud.toast(Money.t(tr("Sold: +%d銭")) % int(r.data.coins))
		p.remove_farm_building(id)
		var farm := p as FarmBase
		if farm != null and farm.life != null:
			farm.life.refresh_animals()
			farm.life.refresh_staff()
		game.save_game())


func _ask_sell_now(p: PlaceBase, i: int) -> void:
	var piece: PlacePiece = p.layout.pieces[i]
	var model := String(piece.model.resource_path)
	var e: Dictionary = {}
	for c: Dictionary in play.catalog.entries:
		if String(c.get("model", "")) == model:
			e = c
	if e.is_empty():
		return
	BuildBar.ask_sell(hud, tr(String(e.name)), int(e.cost) / 2, func() -> void:
		var payload: Dictionary = {"model": model, "x": piece.position.x, "z": piece.position.z, "yaw": piece.yaw_degrees}
		var at_place: StringName = play.place().place_id if play.place() != null else &"farm"
		if piece.has_meta(&"entry"):
			payload["added"] = (game.place_edits(at_place).added as Array).find(piece.get_meta(&"entry"))
			payload["place"] = String(at_place)
		else:
			payload["index"] = i
		var r: BackendResult = await play.ask(&"sell_decor", payload)
		if not r.accepted:
			return
		play._sound(&"coin")
		piece.removed = true
		var node: Node3D = p.piece_nodes[i]
		if is_instance_valid(node):
			node.visible = false
		play.hud.atmosphere = p.atmosphere()
		game.save_game())


## Polish-03 #8: put back (stored), sold for half, destroyed, or (a tree) cleared with the tool: it leaves the farm now;
## what it pays or returns happens on Done (a sold one is taken off by the sell rule itself).
func _take_away(p: PlaceBase, i: int, how: String) -> void:
	var piece: PlacePiece = p.layout.pieces[i]
	var node: Node3D = p.piece_nodes[i]
	var model := String(piece.model.resource_path)
	if how == "clear" and int(game.farm_items.get("cleaning_tool", 0)) <= 0:
		if play != null:  # (D804: the tool's buying card)
			play._need_tool("cleaning_tool")
		else:
			hud.toast(tr("Trees can't be stored. Clear one with the cleaning tool (the tool shop) for half its price back."))
		return
	var op: Dictionary = {"kind": how, "alive": true, "model": model, "x": piece.position.x, "z": piece.position.z, "yaw": piece.yaw_degrees}
	if how == "sell":
		if piece.has_meta(&"entry"):
			op["entry_ref"] = piece.get_meta(&"entry")  # (its index in the save is found on Done)
		else:
			op["index"] = i
	var gone := func(on: bool) -> void:
		piece.removed = on
		if is_instance_valid(node):
			node.visible = not on
		if how != "sell":  # (a sold one stays in the save until the rule takes it)
			_save_piece(p, game.place_edits(p.place_id), i)
		play.hud.atmosphere = p.atmosphere()
	gone.call(true)
	op["undo"] = func() -> void:
		gone.call(false)
		op.alive = false
	op["redo"] = func() -> void:
		gone.call(true)
		op.alive = true
	_ops.append(op)
	session.push(op.undo, op.redo)
	play._sound(&"pop")


func _unhandled_input(event: InputEvent) -> void:
	if play != null and play.place() is MarketBase:
		return  # (the market has its own build mode on the grid: MarketBuilder)
	var mb := event as InputEventMouseButton
	if active and mb != null and mb.button_index == MOUSE_BUTTON_RIGHT:  # (polish-04 #9, #11: a right click lets go)
		if mb.pressed:
			_right_at = mb.position
		elif _right_at != Vector2.INF and mb.position.distance_to(_right_at) < 6.0:
			_right_at = Vector2.INF
			if not held.is_empty():
				_cancel_hand()
			elif not chosen.is_empty():
				_choose({})
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	# (D615: the player's own keys, Controls)
	if active and key.keycode in [KEY_ENTER, KEY_KP_ENTER] and held.is_empty() and not Controls.typing() \
			and not ModalGate.blocking(get_viewport()):  # (D782, the owner: "in build mode, Enter is Done")
		ask_done()
		get_viewport().set_input_as_handled()
		return
	if Controls.pressed(event, &"hibi_build"):
		if play != null and (play.place() is FarmBase or play.place() is IslandBase) or active:  # (polish-04 #15; D1319 the island)
			toggle()
	elif Controls.pressed(event, &"hibi_turn"):
		if active and held.is_empty() and not chosen.is_empty() and String(chosen.type) != "":
			_on_action("move")  # (D572: R on a chosen thing picks it up to turn it)
		if active and not held.is_empty():
			# (D252: 15° a press; D572: Shift+R turns back; D860, the owner: "a placed pen or factory turned only a few
			# ways when moved": buildings too, all the way round, as when first placed)
			var step: float = 15.0
			held.yaw = fposmod(float(held.yaw) + (-step if key.shift_pressed else step), 360.0)
	elif Controls.pressed(event, &"hibi_bigger"):  # (D572: + and − step through the sizes)
		if active:
			_resize(1)
	elif Controls.pressed(event, &"hibi_smaller"):
		if active:
			_resize(-1)
	elif (key.ctrl_pressed or key.meta_pressed) and Controls.pressed(event, &"hibi_undo"):
		if active:
			if key.shift_pressed:
				session.redo()
			else:
				session.undo()
	elif (key.ctrl_pressed or key.meta_pressed) and Controls.pressed(event, &"hibi_redo"):
		if active:
			session.redo()
	elif Controls.pressed(event, &"hibi_put_back"):  # (D572: X puts it back, Delete sells it)
		if active and (not chosen.is_empty() or String(held.get("type", "")) == "piece"):
			_on_action("store")
	elif Controls.pressed(event, &"hibi_sell"):
		if active and (not chosen.is_empty() or String(held.get("type", "")) == "piece"):
			_on_action("sell")
	match key.keycode:
		KEY_ESCAPE:
			if active and not held.is_empty():
				_cancel_hand()
				get_viewport().set_input_as_handled()
			elif active and not chosen.is_empty():
				_choose({})
				get_viewport().set_input_as_handled()
			elif active:
				ask_discard()
				get_viewport().set_input_as_handled()
