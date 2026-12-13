class_name BuildShop
extends RefCounted
## The build mode's Place window and the shop outside build mode, the same in every place (polish-03 #5, reworked by
## the owner on 12 Dec: no cart, no separate shop while building: Place holds Owned and the shop's sections).
## A place gives its things as entries: {key, name, icon, price, unlock, owned, note, kind}.

## Place… (the owner, 12 Dec: "the Place modal is like the shop modal but with the Owned section on top; clicking
## an item there, the player pays directly, and what is bought goes to the Owned section"): one window, Owned as its
## first tab, then the shop's sections. An owned card takes one in hand (`on_pick(entry)`); a shop card asks how many
## (BuyPopup) and pays at once (one `pay_build_cart` request): what was bought waits in Owned. No cart.
## `owned_fn`: Callable -> [entries the player has] (asked again each refresh, so a purchase shows at once);
## `sections`: [[icon, title, entries]] as the shop's; `first`: the tab to open on (0 Owned); `on_bought(entry, qty)`:
## after an accepted purchase (a place that keeps counts of its own adds them).
static func open_place(play: GamePlay, session: BuildSession, title_text: String, owned_fn: Callable, on_pick: Callable,
		sections: Array = [], first: int = 0, on_bought: Callable = Callable()) -> CatalogWindow:
	var w := CatalogWindow.new()
	w.title = title_text
	w.head_extra = CoinsTag.make(play.game, 14)  # (the owner, 12 Dec: the coins left, in the title row)
	# D482 (the owner: "in build mode, the Owned section should have filters"): a row of chips, All and each of the
	# shop's sections the player owns something from; the choice is kept while the window is open
	var section_of: Dictionary = {}  # entry key -> its shop section's index
	for i: int in sections.size():
		for e: Dictionary in (sections[i][2] as Array):
			section_of[String(e.key)] = i
	w.tabs = [["storehouse", GameLanguage.t("Owned"), func(win: CatalogWindow) -> void:
		var any: bool = false
		var owned: Array = (owned_fn.call() as Array).filter(func(e: Dictionary) -> bool:
			return session.left(String(e.key), int(e.get("owned", 0))) > 0 or bool(e.get("auto_cart", false)))
		var pick: int = int(win.get_meta(&"owned_filter", -1))
		var present: Array = []
		for e: Dictionary in owned:
			var si: int = int(section_of.get(String(e.key), -2))
			if si >= 0 and not present.has(si):
				present.append(si)
		present.sort()
		if present.size() > 1:
			var chips := HFlowContainer.new()
			chips.add_theme_constant_override(&"h_separation", 6)
			chips.add_theme_constant_override(&"v_separation", 6)
			for si: int in [-1] + present:
				var b: Button = UiStyle.button(GameLanguage.t("All") if si < 0 else String(sections[si][1]), 10)
				b.toggle_mode = true
				b.button_pressed = si == pick
				b.focus_mode = Control.FOCUS_NONE
				var choice: int = si
				b.pressed.connect(func() -> void:
					win.set_meta(&"owned_filter", choice)
					win.show_tab(win.tab))
				chips.add_child(b)
			chips.set_meta(&"state", pick)
			win.header(chips)  # (D490: on top, staying while the list scrolls)
		elif pick >= 0 and not present.has(pick):
			pick = -1
		for e: Dictionary in owned:
			var have: int = session.left(String(e.key), int(e.get("owned", 0)))
			if pick >= 0 and int(section_of.get(String(e.key), -2)) != pick:
				continue
			any = true
			var entry: Dictionary = e
			win.card(String(e.icon), String(e.name), "×%d" % maxi(0, have), true, func() -> void:
				win.close()
				on_pick.call(entry), Color("ffd27a"), func() -> void: play.open_entry_info(entry))  # (D454: its details)
		if not any:
			win.note(GameLanguage.t("Nothing to place yet: buy things in the sections below Owned."))]]
	for s: Array in sections:
		var entries: Array = s[2]
		w.tabs.append([String(s[0]), String(s[1]), func(win: CatalogWindow) -> void:
			win.note(GameLanguage.t("What you buy is paid at once and waits in Owned."))
			for e: Dictionary in entries:
				_shop_card(play, win, e, on_bought)])
	w.tab = clampi(first, 0, w.tabs.size() - 1)
	play.open_window(w)
	return w


## One shop card: locked (its level) or its price; a click asks how many and pays at once.
static func _shop_card(play: GamePlay, win: CatalogWindow, e: Dictionary, on_bought: Callable) -> void:
	var entry: Dictionary = e
	var locked: bool = int(e.get("unlock", 1)) > play.game.level
	var sub: String = (GameLanguage.t("Level %d") % int(e.unlock)) if locked else Money.t("%d銭") % int(e.price)
	if not locked and int(e.get("owned", 0)) > 0:
		sub += "  ·  " + GameLanguage.t("owned ×%d") % int(e.owned)
	win.card(String(e.icon), String(e.name), sub, not locked, func() -> void:
		BuyPopup.ask(play.hud, {"icon": String(entry.icon), "title": String(entry.name), "owned": int(entry.get("owned", 0)),
			"price": int(entry.price), "coins": play.game.coins, "most": 1 if String(entry.key).get_slice(":", 0) in ["building", "plot"] else 99,
			"note": String(entry.get("note", "")), "buy_text": GameLanguage.t("Buy")}, func(qty: int) -> void:
				var r: BackendResult = await play.ask(&"pay_build_cart", {"items": [{"key": String(entry.key), "qty": qty}], "confirmed": true})
				if not r.accepted:
					return
				play._sound(&"coin")  # (rule 7: after the rules took it)
				entry["owned"] = int(entry.get("owned", 0)) + qty
				if on_bought.is_valid():
					on_bought.call(entry, qty)
				play.hud.toast(GameLanguage.t("Bought: it waits in Owned."))
				if is_instance_valid(win):
					win.show_tab(win.tab)), Color("ffd27a"), func() -> void: play.open_entry_info(entry))  # (D454: its details)


## The shop outside build mode (polish-03 #10: "clicking an item in a shop only buys it into inventory; it never
## opens build mode"): `sections`: [[icon, title, entries]]; "Buy" pays at once and the things wait in Owned.
static func open_shop(play: GamePlay, title_text: String, sections: Array, first: int = 0) -> CatalogWindow:
	var w := CatalogWindow.new()
	w.title = title_text
	w.head_extra = CoinsTag.make(play.game, 14)
	for s: Array in sections:
		var entries: Array = s[2]
		w.tabs.append([String(s[0]), String(s[1]), func(win: CatalogWindow) -> void:
			win.note(GameLanguage.t("What you buy waits in your storehouse: place it with Build (Place…)."))
			for e: Dictionary in entries:
				_shop_card(play, win, e, Callable())])
	w.tab = clampi(first, 0, maxi(0, sections.size() - 1))
	play.open_window(w)
	return w
