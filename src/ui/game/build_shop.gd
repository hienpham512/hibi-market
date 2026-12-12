class_name BuildShop
extends RefCounted
## Polish-03 #5 (the owner: "the Place modal: one section, Owned, plus a Shop button. Shop opens the shop directly,
## where the player can buy several items. Clicking an item opens a quantity modal (like buying seeds). Closing the
## shop returns to the Place modal"): the build mode's two windows, the same in every place.
## - Place: what the player has to place (what they own, plus what is in the session's cart, less what was placed),
##   and a Shop button at the top;
## - the shop: the place's sections as tabs; a card opens the quantity pop-up; "Add to cart" puts them in the
##   session's cart (paid on Done, BuildRules.pay_build_cart). Closing it goes back to Place.
## A place gives its things as entries: {key, name, icon, price, unlock, owned, note, kind}.

## Place…: `owned`: entries the player has (owned counts); `on_pick(entry)` takes one in hand; `open_shop()`.
static func open_place(play: GamePlay, session: BuildSession, title_text: String, owned: Array, on_pick: Callable,
		open_shop: Callable) -> CatalogWindow:
	var w := CatalogWindow.new()
	w.title = title_text
	# polish-04 #8 (the owner: "opening Place shows the owned items first; the Shop button sits at the top and is a
	# normal small button"): a small Shop button in the window's title row; the owned things are the cards
	var shop: Button = UiStyle.button(GameLanguage.t("Shop"), 10)
	shop.name = "OpenShop"
	shop.icon = Icons.line_texture("shop")
	shop.add_theme_constant_override(&"icon_max_width", 18)
	shop.custom_minimum_size = Vector2(96, 30)
	shop.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shop.pressed.connect(func() -> void:
		w.close()
		open_shop.call())
	w.head_extra = shop
	w.tabs = [["storehouse", GameLanguage.t("Owned"), func(win: CatalogWindow) -> void:
		var any: bool = false
		for e: Dictionary in owned:
			var have: int = session.left(String(e.key), int(e.get("owned", 0)))
			if have <= 0:
				continue
			any = true
			var entry: Dictionary = e
			var sub: String = "×%d" % have
			if session.in_cart(String(e.key)) > 0:
				sub += "  " + GameLanguage.t("(in cart)")
			win.card(String(e.icon), String(e.name), sub, true, func() -> void:
				win.close()
				on_pick.call(entry))
		if not any:
			win.note(GameLanguage.t("Nothing to place yet: buy things in the Shop."))]]
	play.open_window(w)
	return w


## The shop: `sections`: [[icon, title, entries]]; `first`: the tab to open on (the trees when planting).
## Polish-03 #10 (the owner: "outside build mode, clicking an item in a shop only buys it into inventory; it never
## opens build mode"): with no `session`, "Buy" pays at once (one request) and the things wait in the player's stock.
static func open_shop(play: GamePlay, session: BuildSession, title_text: String, sections: Array, first: int,
		on_close: Callable) -> CatalogWindow:
	if session == null:
		session = BuildSession.new()
		session.set_meta(&"direct", true)
	var w := CatalogWindow.new()
	w.title = title_text
	for s: Array in sections:
		var entries: Array = s[2]
		w.tabs.append([String(s[0]), String(s[1]), func(win: CatalogWindow) -> void:
			var cart: int = session.total()
			if session.has_meta(&"direct"):
				win.note(GameLanguage.t("What you buy waits in your storehouse: place it with Build (Place…)."))
			elif cart > 0:
				win.note(Money.t(GameLanguage.t("In your cart: %d銭 (paid when you press Done)")) % cart)
			for e: Dictionary in entries:
				var entry: Dictionary = e
				var locked: bool = int(e.get("unlock", 1)) > play.game.level
				var sub: String = (GameLanguage.t("Level %d") % int(e.unlock)) if locked else Money.t("%d銭") % int(e.price)
				var c: int = session.in_cart(String(e.key))
				if c > 0 and not locked:
					sub += "  ·  " + GameLanguage.t("cart ×%d") % c
				var direct: bool = session.has_meta(&"direct")
				win.card(String(e.icon), String(e.name), sub, not locked, func() -> void:
					var left: int = play.game.coins - session.total()
					BuyPopup.ask(play.hud, {"icon": String(entry.icon), "title": String(entry.name), "owned": int(entry.get("owned", 0)) + session.in_cart(String(entry.key)),
						"price": int(entry.price), "coins": left, "most": 99, "note": String(entry.get("note", "")),
						"buy_text": GameLanguage.t("Buy") if direct else GameLanguage.t("Add to cart")}, func(qty: int) -> void:
							if direct:
								var r: BackendResult = await play.ask(&"pay_build_cart", {"items": [{"key": String(entry.key), "qty": qty}]})
								if r.accepted:
									play._sound(&"coin")
									play.hud.toast(GameLanguage.t("Bought: it waits in your storehouse. Place it with Build."))
									entry["owned"] = int(entry.get("owned", 0)) + qty
							else:
								session.add_to_cart(String(entry.key), String(entry.name), String(entry.icon), int(entry.price), qty)
								play._sound(&"pop")
							win.show_tab(win.tab)))])
	w.tab = clampi(first, 0, maxi(0, sections.size() - 1))
	w.closed.connect(func() -> void: on_close.call_deferred())  # (after the window is gone: Place opens next)
	play.open_window(w)
	return w
