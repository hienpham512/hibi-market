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
		sections: Array = [], first: int = 0, on_bought: Callable = Callable(), highlight: String = "") -> CatalogWindow:
	var w := CatalogWindow.new()
	w.title = title_text
	w.highlight = highlight  # (D977: set before the window is built: set after, its blinking frame and scroll were lost)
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
			win.click_hint = GameLanguage.t("Click to place it")  # (D846)
			win.card(String(e.icon), String(e.name), "×%d" % maxi(0, have), true, func() -> void:
				win.close()
				on_pick.call(entry), Color("ffd27a"), func() -> void: play.open_entry_info(entry))  # (D454: its details)
		if not any:
			win.note(GameLanguage.t("Nothing to place yet: buy things in the sections below Owned."))]]
	for s: Array in sections:
		var entries: Array = s[2]
		w.tabs.append([String(s[0]), String(s[1]), func(win: CatalogWindow) -> void:
			win.note(GameLanguage.t("What you buy is paid at once and waits in Owned."))
			_section_cards(play, win, entries, on_bought)])
	w.tab = clampi(first, 0, w.tabs.size() - 1)
	w.set_meta(&"has_owned", true)  # (D973: what is bought flies into Owned)
	play.open_window(w)
	return w


## D973 (the owner: "after buying in build mode, an animation of the item going into the Owned section"): its picture
## lifts off its card, arcs over to the Owned tab, shrinking, and the tab gives a little bounce and glow.
static func fly_to_owned(win: CatalogWindow, from: Rect2, icon_id: String) -> void:
	if win == null or not is_instance_valid(win) or win._tab_buttons.is_empty():
		return
	var tab: Button = win._tab_buttons[0]
	var pic := TextureRect.new()
	pic.texture = Icons.best(icon_id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.z_index = 60
	var size := Vector2(96, 96)
	pic.size = size
	pic.pivot_offset = size * 0.5
	win.add_child(pic)
	var start: Vector2 = from.get_center() - size * 0.5
	var end: Vector2 = tab.get_global_rect().get_center() - size * 0.5
	pic.global_position = start
	var t := pic.create_tween()
	t.tween_property(pic, ^"scale", Vector2.ONE * 1.15, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(func(k: float) -> void:
		if not is_instance_valid(pic):
			return
		var p: Vector2 = start.lerp(end, k)
		p.y -= sin(k * PI) * 90.0  # (an arc)
		pic.global_position = p
		pic.scale = Vector2.ONE * lerpf(1.15, 0.3, k), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		if is_instance_valid(pic):
			pic.queue_free()
		if is_instance_valid(tab):
			tab.pivot_offset = tab.size * 0.5
			var b := tab.create_tween()
			b.tween_property(tab, ^"scale", Vector2.ONE * 1.12, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			b.parallel().tween_property(tab, ^"modulate", Color(1.4, 1.25, 0.9), 0.1)
			b.tween_property(tab, ^"scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_SINE)
			b.parallel().tween_property(tab, ^"modulate", Color.WHITE, 0.3))


## D725 (the owner: "stalls, restaurants and stores in one section, Shops, with a filter on top"): a section whose
## cards have a "group" shows chips on top (All and each group, kept while the window is open), then its cards.
static func _section_cards(play: GamePlay, win: CatalogWindow, entries: Array, on_bought: Callable) -> void:
	var groups: Array = []
	for e: Dictionary in entries:
		var g: String = String(e.get("group", ""))
		if not g.is_empty() and not groups.has(g):
			groups.append(g)
	var meta := StringName("group_filter_%d" % win.tab)
	var pick: String = String(win.get_meta(meta, ""))
	if groups.size() > 1:
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override(&"h_separation", 6)
		chips.add_theme_constant_override(&"v_separation", 6)
		for g: String in [""] + groups:
			var b: Button = UiStyle.button(GameLanguage.t("All") if g.is_empty() else g, 10)
			b.toggle_mode = true
			b.button_pressed = g == pick
			b.focus_mode = Control.FOCUS_NONE
			var choice: String = g
			b.pressed.connect(func() -> void:
				win.set_meta(meta, choice)
				win.show_tab(win.tab))
			chips.add_child(b)
		chips.set_meta(&"state", pick)
		win.header(chips)
	for e: Dictionary in entries:
		if not pick.is_empty() and String(e.get("group", "")) != pick:
			continue
		_shop_card(play, win, e, on_bought)


## One shop card: locked (its level) or its price; a click asks how many and pays at once.
static func _shop_card(play: GamePlay, win: CatalogWindow, e: Dictionary, on_bought: Callable) -> void:
	var entry: Dictionary = e
	var locked: bool = int(e.get("unlock", 1)) > play.game.level
	var blocked: String = String(e.get("blocked", ""))  # (D510c: a farm building can't be bought again yet: why)
	var sub: String = (GameLanguage.t("Level %d") % int(e.unlock)) if locked else (blocked if not blocked.is_empty() else Money.t("%d銭") % int(e.price))
	if not locked and blocked.is_empty() and e.has("built"):  # (D747: always: how many the player has, placed and stored)
		sub += "  ·  " + GameLanguage.t("you have %d") % (int(e.get("owned", 0)) + int(e.built))
	elif not locked and blocked.is_empty() and int(e.get("owned", 0)) > 0:
		sub += "  ·  " + GameLanguage.t("owned ×%d") % int(e.owned)
	if e.has("open"):  # (D611: a card that opens where it is bought: the land for sale)
		var opens: Callable = e.open
		var oc: Button = win.card(String(e.icon), String(e.name), sub, not locked, func() -> void: opens.call(), Color("ffd27a"))
		if not String(e.get("what", "")).is_empty():
			what_line(oc, String(e.what))
		return
	win.click_hint = GameLanguage.t("Click to buy")  # (D846)
	var c: Button = win.card(String(e.icon), String(e.name), sub, not locked and blocked.is_empty(), func() -> void:
		BuyPopup.ask(play.hud, {"icon": String(entry.icon), "title": String(entry.name), "owned": int(entry.get("owned", 0)),
			"price": int(entry.price), "coins": play.game.coins, "most": 1 if String(entry.key).get_slice(":", 0) in ["building", "plot"] else 99,
			"note": String(entry.get("note", "")), "buy_text": GameLanguage.t("Buy")}, func(qty: int) -> void:
				# (D975: where its card is, taken before paying: paying redraws the window and frees that card)
				var from := Rect2(win.get_viewport().get_visible_rect().get_center(), Vector2.ZERO)
				var card_v: Variant = entry.get("_card")
				if is_instance_valid(card_v) and card_v is Control:
					from = (card_v as Control).get_global_rect()
				var r: BackendResult = await play.ask(&"pay_build_cart", {"items": [{"key": String(entry.key), "qty": qty}], "confirmed": true})
				if not r.accepted:
					return
				play._sound(&"coin")  # (rule 7: after the rules took it)
				if is_instance_valid(win) and win.has_meta(&"has_owned"):  # (D973: from its card into Owned)
					fly_to_owned(win, from, String(entry.icon))
				entry["owned"] = int(entry.get("owned", 0)) + qty
				if on_bought.is_valid():
					on_bought.call(entry, qty)
				play.hud.toast(GameLanguage.t("Bought: it waits in Owned."))
				if is_instance_valid(win):
					win.show_tab(win.tab)), Color("ffd27a"), func() -> void: play.open_entry_info(entry))  # (D454: its details)
	entry["_card"] = c  # (D973: the card the bought thing flies from)
	if int(e.get("built", 0)) > 0 and e.get("piece") == null:  # (D510c: how many stand on the farm; D747: a market piece says it in its line)
		tag(c, GameLanguage.t("%d built") % int(e.built), Color("8a6a3a"))
	if not String(e.get("what", "")).is_empty():
		what_line(c, String(e.what))
	var piece_v: Variant = e.get("piece")  # (D813: a farmhouse card's "piece" is its furniture id, not a building piece)
	var piece: BuildPieceData = piece_v as BuildPieceData if piece_v is BuildPieceData else null
	if piece != null:
		var info: Array = kind_info(play.game, piece)
		if not String(info[0]).is_empty():
			tag(c, String(info[0]), info[1] as Color)
			c.tooltip_text = String(e.name) + ("\n" + String(info[2]) if not String(info[2]).is_empty() else "")
		if not String(info[2]).is_empty():
			what_line(c, String(info[2]))


## D498 (the owner: "in the store, the stalls, restaurants, services, stores… it isn't clear what they are and what they
## sell: make it clear on the card"): what kind of place a building is [tag, its colour, what it sells / cooks / does].
const _KIND_WORDS: Array = ["Stall", "Store", "Restaurant", "Service", "Home"]  # i18n


static func kind_info(game: GameState, d: BuildPieceData) -> Array:
	if MarketRules.ATTRACTION_PIECES.has(String(d.id)):  # (D520: an attraction says so on its card)
		return [GameLanguage.t("Attraction"), Color("9a5ab8"), GameLanguage.t("An attraction: people come to enjoy it")]
	var kinds: Dictionary = {BuildPieceData.Category.STALL: ["Stall", Color("d8452e")],
		BuildPieceData.Category.STORE: ["Store", Color("4f6fb8")], BuildPieceData.Category.RESTAURANT: ["Restaurant", Color("d8902e")],
		BuildPieceData.Category.SERVICE: ["Service", Color("5a9a5a")], BuildPieceData.Category.HOME: ["Home", Color("8a6a4a")]}
	if not kinds.has(d.category):
		return ["", Color.WHITE, ""]
	var spec: Array = kinds[d.category]
	var line: String = ""
	var t: TownBuildingData = game.town_types.get(d.town) as TownBuildingData if game != null and d.town != &"" else null
	if t != null:
		var dishes: Array[String] = []
		for r: RecipeData in StallKitchen.recipes_for(game, t.id):
			var it: ItemData = game.items.get(r.output) as ItemData
			if it != null and dishes.size() < 2:
				dishes.append(GameLanguage.t(it.display_name))
		if not dishes.is_empty():
			line = GameLanguage.t("Cooks: %s") % ", ".join(dishes)
		elif t.kind == TownBuildingData.Kind.SHOP and t.sells != &"":
			var goods: Array[ItemData] = []
			for it: ItemData in game.items.values():
				if String(it.store) == String(t.sells):
					goods.append(it)
			goods.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.unlock_level < b.unlock_level)
			var names: Array[String] = []
			for it: ItemData in goods.slice(0, 2):
				names.append(GameLanguage.t(it.display_name))
			if not names.is_empty():
				line = GameLanguage.t("Sells: %s") % (", ".join(names) + ("…" if goods.size() > 2 else ""))
		elif t.kind == TownBuildingData.Kind.HOME:
			line = GameLanguage.t("Home for %d residents") % maxi(1, t.residents)
		elif t.kind == TownBuildingData.Kind.ATTRACTION:
			line = GameLanguage.t("Draws visitors to the market")
		if t.kind == TownBuildingData.Kind.ATTRACTION:  # (D520: it counts as an attraction: the tag says so)
			return [GameLanguage.t("Attraction"), Color("9a5ab8"), (line + "  ·  " if not line.is_empty() else "") + GameLanguage.t(String(spec[0]))]
	return [GameLanguage.t(String(spec[0])), spec[1], line]


## D498: what a card's place sells or cooks, a small line under its name (the picture a little smaller for it).
static func what_line(card: Control, text: String) -> void:
	var col: VBoxContainer = null
	for c: Node in card.get_children():
		if c is VBoxContainer:
			col = c
	if col == null or col.get_child_count() < 2:
		return
	var pic := col.get_child(0) as Control  # (one line: 72 px; two: 58)
	pic.custom_minimum_size.y = 58.0 if pic.custom_minimum_size.y <= 72.0 else 72.0
	var l := Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.custom_minimum_size = Vector2(CatalogWindow.CARD.x - 14, 0)
	l.add_theme_font_override(&"font", UiStyle.BODY_FONT)
	l.add_theme_font_size_override(&"font_size", UiStyle.text_size(8))
	l.add_theme_color_override(&"font_color", Color(UiPanel.TEXT, 0.68))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	col.move_child(l, 2)


## D498: a small coloured tag in a card's top left corner (its kind: Stall, Store, Restaurant…).
static func tag(card: Control, text: String, colour: Color) -> void:
	var pill := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(colour, 0.9)
	box.set_corner_radius_all(7)
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 1
	box.content_margin_bottom = 2
	pill.add_theme_stylebox_override(&"panel", box)
	pill.position = Vector2(6, 6)
	pill.z_index = 2
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_override(&"font", UiStyle.TITLE_FONT)
	l.add_theme_font_size_override(&"font_size", UiStyle.text_size(8))
	l.add_theme_color_override(&"font_color", Color("fff6e6"))
	pill.add_child(l)
	card.add_child(pill)


## The shop outside build mode (polish-03 #10: "clicking an item in a shop only buys it into inventory; it never
## opens build mode"): `sections`: [[icon, title, entries]]; "Buy" pays at once and the things wait in Owned.
static func open_shop(play: GamePlay, title_text: String, sections: Array, first: int = 0, highlight: String = "", group: String = "") -> CatalogWindow:
	var w := CatalogWindow.new()
	w.title = title_text
	w.highlight = highlight  # (D746: the card to buy, blinking)
	w.head_extra = CoinsTag.make(play.game, 14)
	for s: Array in sections:
		var entries: Array = s[2]
		w.tabs.append([String(s[0]), String(s[1]), func(win: CatalogWindow) -> void:
			win.note(GameLanguage.t("What you buy waits in your storehouse: place it with Build (Place…)."))
			_section_cards(play, win, entries, Callable())])
	w.tab = clampi(first, 0, maxi(0, sections.size() - 1))
	if not group.is_empty():  # (D803: opened with that kind's filter chosen, e.g. Shops → Restaurants)
		w.set_meta(StringName("group_filter_%d" % w.tab), group)
	play.open_window(w)
	return w
