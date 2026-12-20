class_name SeaUi
extends RefCounted
## Polish-05 (D1258): the windows of the sea and the island trip, a view only (SeaTrade, ImportRequests, Voyages,
## MarketMood decide): the Port's Trade tab (the port's repair, this ship's partner and friendship, pre-orders), the
## Import shop's requests, the ticket office (the mothership, tickets and passengers, voyages, upgrades, the crew and
## its debt), the mood's "Why?", the trip between the mainland and the island (Leave the island? → the voyage card),
## and the tick that runs the sea's time (sea_tick every few seconds, its news as notifications).

const TICK_SECONDS: float = 4.0

var play: GamePlay
var _tick_left: float = 2.0
var _told_requests: Dictionary = {}


func _init(p: GamePlay) -> void:
	play = p


func _game() -> GameState:
	return play.game


# --- the tick -------------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_tick_left -= delta
	if _tick_left > 0.0:
		return
	_tick_left = TICK_SECONDS
	var game: GameState = _game()
	if not SeaTrade.sea_open(game) and game.sea.is_empty() and game.mood.is_empty():
		return
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"sea_tick", {}))
	if not r.accepted:
		return
	var d: Dictionary = r.data
	for item: Variant in (d.get("delivered", {}) as Dictionary):
		play.notify("ship", tr("Your pre-order came in on the trade ship: %s") % (Icons.name_of(String(item)) + " ×%d" % int(d.delivered[item])),
			func() -> void: play.open_storehouse(), "", String(item))
	if not (d.get("liner", {}) as Dictionary).is_empty():
		play.notify("ship", tr("The tourist liner is in port: %d tourists in town!") % int(d.liner.tourists), null, "", "ship")
	var imp: Dictionary = d.get("imports", {})
	if not (imp.get("made", {}) as Dictionary).is_empty():
		var req: Dictionary = imp.made
		play.notify("order", tr("A new import request: %s") % _goods_words(req.goods), func() -> void: open_requests(), "", "ship")
	for id: Variant in imp.get("missed", []):
		play.notify("order_expiring", tr("An import request ran out: 30% of its value paid back, a heart lost."), func() -> void: open_requests())
	var voy: Dictionary = d.get("voyages", {})
	if int(voy.get("sold", 0)) > 0 and Voyages.waiting(game) >= Voyages.capacity(game) and not Voyages.crew_sails(game):
		if not bool(game.sea.get("full_told", false)):
			game.sea["full_told"] = true
			play.notify("ship", tr("The mothership is full of passengers: set sail from the ticket office."), func() -> void: play.open_ticket_office(), "", "ship")
	elif Voyages.waiting(game) < Voyages.capacity(game):
		game.sea.erase("full_told")
	if int((voy.get("wages", {}) as Dictionary).get("unpaid", 0)) > 0:
		play.notify("order_expiring", tr("The crew's wage couldn't be paid: they stopped work. Pay the debt at the ticket office."),
			func() -> void: play.open_ticket_office())
	if not (voy.get("sailed", {}) as Dictionary).is_empty():
		play.hud.toast(Money.t(tr("The crew sailed a full trip to the island: +%d銭")) % int(voy.sailed.income))


func _goods_words(goods: Dictionary) -> String:
	var parts: Array[String] = []
	for k: Variant in goods:
		parts.append(Icons.name_of(String(k)) + " ×%d" % int(goods[k]))
	return ", ".join(parts)


# --- the Port's Trade tab -------------------------------------------------------------------------------------------

func fill_trade(w: CatalogWindow) -> void:
	var game: GameState = _game()
	if not SeaTrade.sea_open(game):
		w.note(tr("Buy a stretch of the sea (Town level %d) and the old port is yours to mend.") % SeaTrade.SEA_LEVEL)
		return
	if not SeaTrade.port_ready(game):
		w.note(tr("The old port is in ruins. Mend it and ships from three far ports will call: export contracts, imports, and the tourist liner."))
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 16)
		row.set_meta(&"no_card", true)
		row.custom_minimum_size = Vector2(0, 84)
		row.add_child(Icons.amount("coin", Money.t("%d銭") % int(SeaTrade.PORT_COST.coins), 28.0, Color("ffd27a")))
		for id: String in SeaTrade.PORT_COST:
			if id != "coins":
				row.add_child(play._info_amount(id, "%d/%d" % [game.count(StringName(id)), int(SeaTrade.PORT_COST[id])]))
		w.row(row)
		var b: Button = UiStyle.button(tr("Repair the port"), 13)
		UiStyle.kind(b, &"buy")
		b.pressed.connect(func() -> void:
			var r: BackendResult = await play.ask(&"repair_port", {})
			if r.accepted:
				play._sound(&"fanfare")
				play.hud.toast(tr("The port stands again! Ships will call."))
				play._refresh_window())
		w.row(b)
		return
	var p: TradePartnerData = SeaTrade.partner_now(game)
	var ph: Dictionary = Ships.phase("cargo", game.now())
	if p != null:
		w.header(play._wrapped("%s %s  ·  %s" % [tr(p.display_name), p.kanji, tr(p.description)], 11, Color(UiPanel.TEXT, 0.9)))
		w.note((tr("The trade ship is in port: it leaves in %s.") % play._time(int(ph.left))) if bool(ph.docked)
			else (tr("The trade ship is at sea: back in %s.") % play._time(int(ph.left))))
	w.note(tr("Each visit sails for one port in turn. Fill all of a contract's crates for a big bonus and its friendship."))
	for q: TradePartnerData in SeaTrade.partners():
		var lv: int = SeaTrade.friend_level(game, String(q.id))
		w.note("%s %s  ·  %s" % [tr(q.display_name), q.kanji, tr("Friendship %d/5 (%d contracts filled)") % [lv, SeaTrade.friend_count(game, String(q.id))]])
	w.note(tr("Pre-order: pay now (75% of the price), the goods come when their port's ship docks."))
	w.click_hint = tr("Click to pre-order")
	for id: String in SeaTrade.import_goods():
		var good: String = id
		var it: ItemData = game.items.get(StringName(good)) as ItemData
		if it == null:
			continue
		var price: int = SeaTrade.preorder_price(game, good, 1)
		var who: TradePartnerData = SeaTrade.partner(SeaTrade.seller_of(good))
		w.card(good, Icons.name_of(good), Money.t("%d銭") % price + "  ·  " + (tr(who.display_name) if who != null else ""),
			game.coins >= price, func() -> void:
				BuyPopup.ask(play.hud, {"icon": good, "title": Icons.name_of(good), "owned": game.count(StringName(good)), "price": price,
					"coins": game.coins, "most": SeaTrade.PREORDER_MOST, "unit": Money.t(tr("%d銭 each")) % price,
					"note": tr("Comes with the next ship from its port.")}, func(n: int) -> void:
						var r: BackendResult = await play.ask(&"preorder_import", {"item": good, "count": n, "confirmed": true})
						if r.accepted:
							play._sound(&"chime")
							play.hud.toast(tr("Pre-ordered: %s") % (Icons.name_of(good) + " ×%d" % n))))


# --- the Import shop's requests -------------------------------------------------------------------------------------

func open_requests() -> void:
	var w := CatalogWindow.new()
	w.title = tr("Import requests")
	w.info_for = play.open_info
	w.tabs = [["orders", tr("Import requests"), fill_requests]]
	play.open_window(w)


func fill_requests(w: CatalogWindow) -> void:
	var game: GameState = _game()
	if not ImportRequests.active(game):
		w.note(tr("Requests come once the port is repaired and an Import shop stands in the market."))
		return
	w.note(tr("Customers ask for imported goods by themselves: at most 5 in 48 minutes. They can't be refused. In time: their price, tips and a heart. Missed: 30% paid back and a heart lost."))
	var list: Array = ImportRequests.open_requests(game)
	if list.is_empty():
		w.note(tr("No requests right now.") + " " + _next_request_words(game))
	for e: Variant in list:
		# (D1368, the owner: "should have the items' icons: the player can't tell which goods are needed"): one row a
		# request: who and its price, each good as its picture with have/needed (and its ship's time), the time left
		# and Deliver
		var req: Dictionary = e
		var ok: bool = true
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 14)
		var who := String(req.who)
		var head := VBoxContainer.new()
		head.custom_minimum_size = Vector2(170, 0)
		head.add_child(UiStyle.label(play._who_name(who) if not who.is_empty() else tr("A traveller"), 11, UiPanel.TEXT))
		head.add_child(Icons.amount("coin", Money.t("%d銭") % int(req.value), 20.0, Color("ffd27a")))
		head.add_child(UiStyle.label(tr("%s left") % play._time(maxi(0, int(req.due) - game.now())), 9, Color(UiPanel.TEXT, 0.7)))
		row.add_child(head)
		for k: Variant in req.goods:
			var have: int = game.count(StringName(String(k)))
			var need: int = int(req.goods[k])
			ok = ok and have >= need
			var good := VBoxContainer.new()
			good.add_child(play._info_amount(String(k), "%d/%d" % [have, need]))
			if (req.ships as Dictionary).has(k) and int(req.ships[k]) > game.now() and have < need:
				var gap := Control.new()  # (the picture's name hangs below its box: the ship's line under it, not over)
				gap.custom_minimum_size = Vector2(0, 14)
				good.add_child(gap)
				var ship_l: Label = UiStyle.label(tr("ship in %s") % play._time(int(req.ships[k]) - game.now()), 9, Color("8fd6ff"))
				ship_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				good.add_child(ship_l)
			row.add_child(good)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
		var rid: int = int(req.id)
		var b: Button = UiStyle.button(tr("Deliver"), 12)
		UiStyle.kind(b, &"buy")
		b.disabled = not ok
		b.tooltip_text = "" if ok else tr("Not enough in the storehouse yet.")
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void:
			var r: BackendResult = await play.ask(&"deliver_import_request", {"id": rid})
			if r.accepted:
				play._sound(&"coin")
				play.hud.toast(Money.t(tr("Delivered: +%d銭, +%d心付")) % [int(r.data.coins), int(r.data.kokoro)])
				play._refresh_window())
		row.add_child(b)
		w.row(row)


## The owner (20 Dec: "where to get the import request?"): when the next one may come, in play time.
func _next_request_words(game: GameState) -> String:
	if ImportRequests.made_lately(game) >= ImportRequests.WINDOW_MOST:
		var first: int = int((game.sea.get("made_at", []) as Array).min()) if not (game.sea.get("made_at", []) as Array).is_empty() else game.now()
		return tr("Five came lately: the next in about %s.") % play._time(maxi(60, first + ImportRequests.WINDOW - game.now()))
	var at: int = int(game.sea.get("next_at", 0))
	if at > game.now():
		return tr("The next comes in about %s of play.") % play._time(at - game.now())
	return tr("The next comes soon.")


# --- the ticket office: the mothership, tickets, voyages, crew -------------------------------------------------------

func fill_mothership(w: CatalogWindow) -> void:
	var game: GameState = _game()
	if not Voyages.mothership(game):
		w.note(tr("Grandmother's old ship, the mothership, waits under its tarp at the port. It is the only way to Hoshimi-jima."))
		var cost: Dictionary = Voyages.MOTHERSHIP_COST
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 14)
		row.set_meta(&"no_card", true)
		row.custom_minimum_size = Vector2(0, 84)
		row.add_child(Icons.amount("coin", Money.t("%d銭") % int(cost.coins), 26.0, Color("ffd27a")))
		row.add_child(Icons.amount("kokorozuke", Money.t("%d心付") % int(cost.kokoro), 26.0, Color("ffd27a")))
		for id: Variant in cost.items:
			row.add_child(play._info_amount(String(id), "%d/%d" % [game.count(StringName(String(id))), int(cost.items[id])]))
		w.row(row)
		var why: String = Voyages.can_unlock(game)
		if why == "locked":
			w.row(Icons.amount("star", tr("Town level %d and the port repaired") % Voyages.OPEN_LEVEL, 24.0, UiStyle.MUTED))
		var b: Button = UiStyle.button(tr("Unlock the mothership"), 13)
		UiStyle.kind(b, &"buy")
		b.disabled = not why.is_empty()
		# (D1367, the owner: "why is Unlock not clickable when I have enough materials?": what is short, said)
		if why == "not_enough_coins":
			b.tooltip_text = Money.t(tr("Still short: %d / %d銭")) % [game.coins, int(cost.coins)]
		elif why == "not_enough_fox":
			b.tooltip_text = Money.t(tr("Still short: %d / %d心付")) % [game.kokorozuke, int(cost.kokoro)]
		elif why == "not_enough_materials":
			b.tooltip_text = tr("Not enough materials yet.")
		if not b.tooltip_text.is_empty():
			w.row(Icons.amount("kokorozuke" if why == "not_enough_fox" else ("coin" if why == "not_enough_coins" else "storehouse"),
				b.tooltip_text, 24.0, Color("ffb38a")))
		b.pressed.connect(func() -> void:
			var r: BackendResult = await play.ask(&"unlock_mothership", {})
			if r.accepted:
				play._sound(&"fanfare")
				PlaceList.island_ship = true
				play.notify("ship", tr("The tarp is off and the sails are up: Grandmother's mothership is yours. Sail to Hoshimi-jima from here."), null, "", "ship")
				play._refresh_window())
		w.row(b)
		return
	var on_island: bool = Voyages.on_island(game)
	var go: Button = UiStyle.button(tr("Return to the mainland") if on_island else tr("Go to the island"), 13)
	UiStyle.kind(go, &"primary")
	go.pressed.connect(func() -> void:
		play.close_window()
		sail(not on_island))
	w.row(go)
	w.note(tr("Passengers waiting: %d/%d  ·  in the queue: %d  ·  a ticket %s") % [Voyages.waiting(game), Voyages.capacity(game),
		Voyages.queue(game), Money.t("%d銭") % Voyages.ticket_price(game)])
	if not Voyages.office_built(game):
		w.note(tr("Build the ship ticket office in the market to sell island tickets."))
	if Voyages.crew_sails(game):
		w.note(tr("The captain sails full trips by himself."))
	if (game.sea.get("voyage", {}) as Dictionary).is_empty() and Voyages.waiting(game) > 0:
		var s: Button = UiStyle.button(tr("Set sail with the passengers"), 12)
		s.pressed.connect(func() -> void:
			play.close_window()
			sail(not on_island))
		w.row(s)


func fill_office(w: CatalogWindow) -> void:
	var game: GameState = _game()
	if not Voyages.mothership(game):
		w.note(tr("Tickets go on sale once the mothership is unlocked."))
		return
	w.note(tr("Upgrades: more windows, faster sellers, a longer queue, a dearer ticket, a bigger ship."))
	var names: Dictionary = {"windows": tr("Ticket windows"), "speed": tr("Faster sellers"), "queue": tr("A longer queue area"),
		"price": tr("A higher ticket price"), "capacity": tr("Ship capacity")}
	for what: String in Voyages.UPGRADES:
		var lv: int = Voyages.up(game, what)
		var key: String = what
		if lv >= 2:
			w.card("star", "%s  %d/3" % [names[what], lv + 1], tr("Done"), false, func() -> void: pass, UiStyle.GOOD)
			continue
		var cost: Array = Voyages.UPGRADES[what][lv]
		var parts: Array[String] = [Money.t("%d銭") % int(cost[0])]
		for k: Variant in cost[1]:
			parts.append(Icons.name_of(String(k)) + " ×%d" % int(cost[1][k]))
		w.card("star", "%s  %d/3" % [names[what], lv + 1], "  ·  ".join(parts), game.coins >= int(cost[0]) and Materials.has_all(game, cost[1]),
			func() -> void:
				var r: BackendResult = await play.ask(&"office_upgrade", {"what": key})
				if r.accepted:
					play._sound(&"chime")
					play._refresh_window())


func fill_crew(w: CatalogWindow) -> void:
	var game: GameState = _game()
	if not Voyages.mothership(game):
		w.note(tr("A crew can be hired once the mothership is unlocked."))
		return
	w.note(tr("Hire once, then a daily wage at midnight. A captain sails full trips by himself; sailors and a lookout keep pirates off; a cook makes passengers happier."))
	var owed: int = Voyages.debt(game)
	if owed > 0:
		w.note(tr("The crew stopped: unpaid wages are a debt growing 10% a day (up to double)."))
		var pay: Button = UiStyle.button(Money.t(tr("Pay the debt: %d銭")) % owed, 13)
		UiStyle.kind(pay, &"buy")
		pay.disabled = game.coins < owed
		pay.pressed.connect(func() -> void:
			var r: BackendResult = await play.ask(&"pay_debt", {})
			if r.accepted:
				play.hud.toast(tr("The crew is back at work."))
				play._refresh_window())
		w.row(pay)
	var roles: Dictionary = {"captain": tr("Captain"), "sailor": tr("Sailors"), "lookout": tr("Lookout"), "cook": tr("Cook")}
	for role: String in Voyages.CREW:
		var spec: Dictionary = Voyages.CREW[role]
		var r_id: String = role
		var wage: Array = spec.wage
		var wage_words: String = Money.t(tr("wage %d銭 a day")) % int(wage[0])
		for k: Variant in wage[1]:
			wage_words += " + " + Icons.name_of(String(k)) + " ×%d" % int(wage[1][k])
		if Voyages.crew_hired(game, role):
			w.card("person", roles[role], tr("Hired") + "  ·  " + wage_words, false, func() -> void: pass, UiStyle.GOOD)
			continue
		var parts: Array[String] = []
		for k: Variant in spec.hire:
			parts.append(Money.t("%d銭") % int(spec.hire[k]) if String(k) == "coins" else Icons.name_of(String(k)) + " ×%d" % int(spec.hire[k]))
		var can: bool = (role == "captain" or Voyages.crew_hired(game, "captain")) and game.coins >= int(spec.hire.get("coins", 0))
		w.card("person", roles[role], "  ·  ".join(parts) + "  ·  " + wage_words, can, func() -> void:
			var r: BackendResult = await play.ask(&"hire_crew", {"role": r_id})
			if r.accepted:
				play._sound(&"chime")
				play._refresh_window())


# --- the trip -------------------------------------------------------------------------------------------------------

var _sailing: bool = false


## The ship to the island (`to_island`) or back: the waiting passengers aboard, the voyage card, then the place.
func sail(to_island: bool) -> void:
	var game: GameState = _game()
	if _sailing or not Voyages.mothership(game):
		return
	_sailing = true
	var r: BackendResult = await play.ask(&"set_sail", {"ride": true})
	if not r.accepted:
		_sailing = false
		return
	# (D1266: from the market, the mothership is seen leaving the harbour first; skipped after the first voyage)
	var ship: Node3D = play._island_ship if is_instance_valid(play._island_ship) else null
	var motion: ShipMotion = ship.get_node_or_null("ShipMotion") as ShipMotion if ship != null else null
	if motion != null and to_island and ship.is_visible_in_tree() and int(game.sea.get("trips", 0)) <= 1:
		await motion.sail_out()
	var card := VoyageCard.new()
	card.play = play
	card.voyage = r.data
	card.can_skip = int(game.sea.get("trips", 0)) > 1
	play.add_child(card)
	var got: Dictionary = await card.arrived
	_sailing = false
	if int(got.get("income", 0)) > 0:
		play.hud.toast(Money.t(tr("The passengers' island spending: +%d銭")) % int(got.income))
	if motion != null and is_instance_valid(motion):
		motion.moored()
	var target: StringName = &"island" if to_island else &"market"
	play.places.switch_to(target)
	if to_island and not bool(game.sea.get("told_island", false)):
		game.sea["told_island"] = true
		play.notify("ship", tr("You're on Hoshimi-jima. To manage the farm or market, sail back first."), null, "", "ship")


## Asked before going anywhere on the mainland while on the island: "Leave the island?" (true: the ship sails back).
func ask_leave() -> bool:
	var card := AskCard.new()
	card.title_text = tr("Leave the island?")
	card.body_text = tr("The farm and the market are on the mainland. The mothership will sail you back to the port.")
	card.yes_text = tr("Sail back")
	card.no_text = tr("Stay")
	play.add_child(card)
	return await card.decided


# --- the mood's "Why?" ----------------------------------------------------------------------------------------------

func open_mood() -> void:
	var w := CatalogWindow.new()
	w.title = tr("Market mood")
	w.tabs = [["lantern", tr("Why?"), fill_mood]]
	play.open_window(w)


func fill_mood(w: CatalogWindow) -> void:
	var game: GameState = _game()
	var t: int = MarketMood.tier(game)
	w.header(play._wrapped("%s %s  ·  %+d" % [MarketMood.TIER_KANJI[t], tr(MarketMood.TIER_NAMES[t]), roundi(MarketMood.value(game))], 14,
		GameHud.MOOD_COLOURS[t]))
	var eff: Dictionary = MarketMood.EFFECTS[t]
	w.note(tr("Customers ×%.2f  ·  tips ×%.2f  ·  tourists ×%.2f") % [float(eff.customers), float(eff.tips), float(eff.tourists)])
	w.note(tr("The mood drifts slowly back to Calm."))
	for e: Variant in MarketMood.history(game):
		var line: Array = e
		w.note("%+d · %s  (%s)" % [roundi(float(line[1])), tr(String(line[2])), tr("%s ago") % play._time(maxi(0, game.now() - int(line[0])))])
	for tip: String in MarketMood.tips(game):
		w.note("• " + tr(tip))
	var scores: Dictionary = Beauty.all(game)
	w.note(tr("Beauty: market %d · farm tidiness %d · farmhouse coziness %d") % [int(scores.market), int(scores.farm), int(scores.house)])
