class_name SeaUi
extends RefCounted
## Polish-05 (D1258), D1375: the windows of the sea and the island trip, a view only (SeaTrade, Voyages, MarketMood
## decide): the Port's Harbour tab (the port's repair), the mothership's window (unlock, crew, sail), the mood's "Why?",
## the trip between the mainland and the island (at once: no voyage screen).

var play: GamePlay


func _init(p: GamePlay) -> void:
	play = p


func _game() -> GameState:
	return play.game


# --- the Port's Harbour tab -------------------------------------------------------------------------------------------

func fill_trade(w: CatalogWindow) -> void:
	var game: GameState = _game()
	if not SeaTrade.sea_open(game):
		w.note(tr("Buy a stretch of the sea (Town level %d) and the old port is yours to mend.") % SeaTrade.SEA_LEVEL)
		return
	if not SeaTrade.port_ready(game):
		w.note(tr("The old port is in ruins. Mend it and the fishing boats will call, and Grandmother's mothership can be moored there."))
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
				play.hud.toast(tr("The port stands again! The fishing boats will call."))
				play._refresh_window())
		w.row(b)
		return
	w.note(tr("The port is mended: the fishing boats call here (Import, Export, Requests), and Grandmother's mothership is moored by the left jetty."))
	var b2: Button = UiStyle.button(tr("Show the mothership"), 12)
	b2.pressed.connect(func() -> void:
		play.close_window()
		play._show_mothership())
	w.row(b2)


# --- the mothership: unlock, crew, sail (D1375) ------------------------------------------------------------------

## D1375 (the owner: "to unlock the ship to the island just click the mothership at the port; first unlock it, then
## hire the captain and sailors, then it's ready"): the mothership's window, opened by clicking the ship at the port.
func open_mothership() -> void:
	var w := CatalogWindow.new()
	w.title = tr("Mothership")
	w.info_for = play.open_info
	w.tabs = [["ship", tr("Mothership"), fill_mothership], ["person", tr("Crew"), fill_crew]]
	if IslandRules.ship(_game()):  # (D839: the sea glass exchange stays with the ship)
		w.tabs.append(["sea_glass", tr("Sea glass exchange"), play._fill_sea_glass_exchange])
	w.tab = 1 if Voyages.mothership(_game()) and not Voyages.ready(_game()) else 0
	play.open_window(w)


func fill_mothership(w: CatalogWindow) -> void:
	var game: GameState = _game()
	if not Voyages.mothership(game):
		w.note(tr("Grandmother's old ship, the mothership, waits under its tarp at the port. It is the only way to Hoshimi-jima."))
		w.note(tr("1. Unlock the mothership  ·  2. Hire the captain and the sailors  ·  3. Sail to the island"))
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
				play.notify("ship", tr("The tarp is off: Grandmother's mothership is yours. Now hire a captain and sailors."), null, "", "ship")
				w.tab = 1
				play._refresh_window())
		w.row(b)
		return
	if not Voyages.ready(game):
		w.note(tr("The mothership is ready, but it needs a crew: hire the captain, then the sailors (Crew tab)."))
		var c: Button = UiStyle.button(tr("Hire the crew"), 13)
		UiStyle.kind(c, &"primary")
		c.pressed.connect(func() -> void:
			w.tab = 1
			play._refresh_window())
		w.row(c)
		return
	var on_island: bool = Voyages.on_island(game)
	w.note(tr("The captain and the sailors are aboard. The island is a short trip away."))
	var go: Button = UiStyle.button(tr("Return to the mainland") if on_island else tr("Sail to Hoshimi-jima"), 13)
	UiStyle.kind(go, &"primary")
	go.pressed.connect(func() -> void:
		play.close_window()
		sail(not on_island))
	w.row(go)


func fill_crew(w: CatalogWindow) -> void:
	var game: GameState = _game()
	if not Voyages.mothership(game):
		w.note(tr("Unlock the mothership first: then hire its crew here."))
		return
	w.note(tr("Hired once, they stay: the captain first, then the sailors."))
	var roles: Dictionary = {"captain": [tr("Captain"), tr("Steers the mothership to Hoshimi-jima.")],
		"sailors": [tr("Sailors"), tr("Work the sails and the lines.")]}
	for role: String in Voyages.CREW_ORDER:
		var r_id: String = role
		var hired: bool = Voyages.crew_hired(game, role)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 14)
		row.set_meta(&"no_card", true)
		row.custom_minimum_size = Vector2(0, 84)
		var who: Label = play._wrapped("%s\n%s" % [roles[role][0], tr("Aboard") if hired else roles[role][1]], 12,
			UiStyle.GOOD if hired else Color(UiPanel.TEXT, 0.9))
		who.custom_minimum_size = Vector2(230, 0)
		who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(who)
		if hired:
			w.row(row)
			continue
		var cost: Dictionary = Voyages.CREW[role]
		for k: Variant in cost:
			if String(k) == "coins":
				row.add_child(Icons.amount("coin", Money.t("%d銭") % int(cost[k]), 26.0, Color("ffd27a")))
			else:
				row.add_child(play._info_amount(String(k), "%d/%d" % [game.count(StringName(String(k))), int(cost[k])]))
		var why: String = Voyages.can_hire(game, role)
		var b: Button = UiStyle.button(tr("Hire"), 12)
		UiStyle.kind(b, &"buy")
		b.disabled = not why.is_empty()
		if why == "captain_first":
			b.tooltip_text = tr("Hire the captain first.")
		elif why == "not_enough_coins":
			b.tooltip_text = Money.t(tr("Still short: %d / %d銭")) % [game.coins, int(cost.coins)]
		elif why == "not_enough_materials":
			b.tooltip_text = tr("Not enough materials yet.")
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void:
			var r: BackendResult = await play.ask(&"hire_crew", {"role": r_id})
			if r.accepted:
				play._sound(&"chime")
				if bool(r.data.ready):
					play._sound(&"fanfare")
					play.notify("ship", tr("The crew is aboard: the mothership can sail to Hoshimi-jima. Click it at the port."), null, "", "ship")
			else:
				play.hud.toast(play._reason(r.error))
			play._refresh_window())
		row.add_child(b)
		w.row(row)
		if not b.tooltip_text.is_empty():
			w.note(b.tooltip_text)


# --- the trip -------------------------------------------------------------------------------------------------------

var _sailing: bool = false


## D1375 (the owner: "remove the loading screen of the ship"): to the island (`to_island`) or back, at once: the
## mothership seen leaving the harbour the first time only, then the place.
func sail(to_island: bool) -> void:
	var game: GameState = _game()
	if _sailing or not Voyages.mothership(game):
		return
	_sailing = true
	var r: BackendResult = await play.ask(&"travel", {"to": "island" if to_island else "mainland"})
	if not r.accepted:
		_sailing = false
		play.hud.toast(play._reason(r.error))
		return
	var ship: Node3D = play._island_ship if is_instance_valid(play._island_ship) else null
	var motion: ShipMotion = ship.get_node_or_null("ShipMotion") as ShipMotion if ship != null else null
	if motion != null and to_island and bool(r.data.get("first", false)) and ship.is_visible_in_tree():
		await motion.sail_out()
		motion.moored()
	_sailing = false
	play.places.switch_to(&"island" if to_island else &"market")
	if to_island and bool(r.data.get("first", false)):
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
	w.note(tr("Customers ×%.2f  ·  tips ×%.2f") % [float(eff.customers), float(eff.tips)])
	w.note(tr("The mood drifts slowly back to Calm."))
	for e: Variant in MarketMood.history(game):
		var line: Array = e
		w.note("%+d · %s  (%s)" % [roundi(float(line[1])), tr(String(line[2])), tr("%s ago") % play._time(maxi(0, game.now() - int(line[0])))])
	for tip: String in MarketMood.tips(game):
		w.note("• " + tr(tip))
	var scores: Dictionary = Beauty.all(game)
	w.note(tr("Beauty: market %d · farm tidiness %d · farmhouse coziness %d") % [int(scores.market), int(scores.farm), int(scores.house)])
