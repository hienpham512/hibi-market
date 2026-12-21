class_name IslandUi
extends RefCounted
## D1378: Hoshimi-jima's town windows, a view only (IslandTown decides): the town's own window (Town, Wishes,
## Helpers, Workshop tabs, from the wish board by the port) and each shop's (its shelves, its till).

var play: GamePlay
var _tick_t: float = 0.0
var _sold_out: Dictionary = {}  # shop id -> true (told)


func _init(p: GamePlay) -> void:
	play = p


func _game() -> GameState:
	return play.game


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	row.set_meta(&"no_card", true)
	row.custom_minimum_size = Vector2(0, 72)
	return row


func _label(text: String, width: float = 220.0, colour: Color = Color(UiPanel.TEXT, 0.92)) -> Label:
	var l: Label = play._wrapped(text, 12, colour)
	l.custom_minimum_size = Vector2(width, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _button(text: String, kind: StringName, on: Callable, enabled: bool = true) -> Button:
	var b: Button = UiStyle.button(text, 12)
	UiStyle.kind(b, kind)
	b.disabled = not enabled
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(on)
	return b


## The tourists since the last look, worked out now and then while the game runs (game_play's island tick).
func tick(delta: float) -> void:
	_tick_t -= delta
	if _tick_t > 0.0 or _game() == null or not IslandTown.is_open(_game()):
		return
	_tick_t = 20.0
	var r: BackendResult = await play.ask(&"island_tick", {})
	if r.accepted and int(r.data.get("sold", 0)) > 0:  # (a shop sold out: said once, till it is stocked again)
		for d: IslandShopData in IslandTown.shops():
			var sid: String = String(d.id)
			if d.workshop or not IslandTown.shop_open(_game(), sid):
				continue
			var left: int = 0
			for sh: Variant in IslandTown.shelves(_game(), sid):
				left += int((sh as Array)[1])
			if left == 0 and not _sold_out.has(sid):
				_sold_out[sid] = true
				play.notify("shop", tr("On the island: the %s is sold out. Stock its shelves again.") % tr(d.display_name),
					func() -> void: open_shop(sid), "", "shop")
			elif left > 0:
				_sold_out.erase(sid)
	if r.accepted and bool(r.data.get("renown_up", false)):
		play._sound(&"fanfare")
		play.notify("star", tr("Hoshimi-jima's renown grew: %d stars. More tourists will come.") % IslandTown.renown(_game()),
			func() -> void: open_town(), "", "land")


# --- the town's window ----------------------------------------------------------------------------------------------

func open_town(tab: int = 0) -> void:
	var w := CatalogWindow.new()
	w.title = tr("Hoshimi-jima")
	w.info_for = play.open_info
	w.tabs = [["land", tr("Town"), fill_town], ["orders", tr("Wishes"), fill_wishes], ["person", tr("Helpers"), fill_helpers],
		["build", tr("Workshop"), fill_workshop]]
	w.tab = tab
	play.open_window(w)


func _stars(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(maxi(0, IslandTown.RENOWN.size() - n))


func fill_town(w: CatalogWindow) -> void:
	var game: GameState = _game()
	if not IslandTown.is_open(game):
		w.note(tr("No tourists come yet. Restore the island port and the keeper's house, and the island opens to visitors."))
		return
	IslandTown.tick(game)
	w.row(_label(tr("Renown  %s") % _stars(IslandTown.renown(game)), 420, Color("ffd27a")))
	var nxt: int = IslandTown.renown_next(game)
	w.note(tr("%d tourists have come so far.") % IslandTown.visitors(game) + "  " + (tr("%d more for the next star.") % nxt if nxt > 0 else tr("The island is famous.")))
	w.note(tr("About %d tourists an hour now. Every project restored brings more; the onsen and the lodge most of all.") % roundi(IslandTown.rate(game)))
	if IslandTown.hanabi_night(game, game.now()):
		w.row(_label(tr("Tonight is a fireworks night: twice the tourists until midnight."), 420, Color("ffb38a")))
	elif IslandRules.restored(game, "lodge"):
		w.note(tr("Fireworks nights: new-moon and quarter-moon nights, from six in the evening."))
	else:
		w.note(tr("Restore the lodge and tourists stay the night: fireworks festivals over the bay."))
	w.row(play._plain(tr("Shops"), 11, Color(UiPanel.TEXT, 0.7)))
	for d: IslandShopData in IslandTown.shops():
		var sid: String = String(d.id)
		var row := _row()
		var open: bool = IslandTown.shop_open(game, sid)
		var what: String = tr(d.display_name)
		if not open:
			var p: IslandPlaceData = IslandRules.place(d.opens_after)
			what += "\n" + tr("Opens when %s is done.") % (tr(p.display_name) if p != null else "")
		elif not d.workshop:
			what += "\n" + tr("Till: %s") % Money.t("%d銭" % IslandTown.till(game, sid))
		row.add_child(_label(what, 300, Color(UiPanel.TEXT, 0.92 if open else 0.5)))
		if open:
			row.add_child(_button(tr("Open"), &"primary", func() -> void:
				play.close_window()
				if d.workshop:
					open_town(3)
				else:
					open_shop(sid)))
		w.row(row)
	if IslandTown.all_restored(game) and not IslandTown.festival_done(game):
		w.row(play._plain(tr("The Hoshimi Grand Festival"), 11, Color(UiPanel.TEXT, 0.7)))
		if IslandTown.festival_ready(game):
			w.note(tr("Every place is restored and the island is famous. Hold the grand festival!"))
			w.row(_button(tr("Hold the Grand Festival"), &"primary", func() -> void:
				play.close_window()
				play.grand_festival()))
		else:
			w.note(tr("Every place is restored. When the island's renown reaches %d stars, the grand festival can be held.") % IslandTown.RENOWN_FESTIVAL)
	elif IslandTown.festival_done(game):
		w.note(tr("The Hoshimi Grand Festival was held. The island is alive again."))


func fill_wishes(w: CatalogWindow) -> void:
	var game: GameState = _game()
	if not IslandTown.is_open(game):
		w.note(tr("The tourists' wishes are pinned here once they come."))
		return
	w.note(tr("Tourists' wishes: grant one for coins and sea glass, and word of the island goes round."))
	var list: Array = IslandTown.wishes(game)
	for k: int in list.size():
		var wish: Dictionary = list[k]
		var kk: int = k
		var row := _row()
		var back: int = int(wish.get("back", 0)) - game.now()
		if back > 0:
			row.add_child(_label(tr("A new tourist comes in %s.") % play._time_words(back), 420, Color(UiPanel.TEXT, 0.6)))
			w.row(row)
			continue
		var item: String = String(wish.item)
		row.add_child(play._info_amount(item, "%d/%d" % [game.count(StringName(item)), int(wish.n)]))
		row.add_child(_label(play._name_of(item), 170))
		row.add_child(Icons.amount("coin", Money.t("%d銭") % int(wish.coins), 22.0, Color("ffd27a")))
		row.add_child(Icons.amount("sea_glass", "%d" % int(wish.glass), 22.0, Color("a8e0e0")))
		row.add_child(_button(tr("Give"), &"buy", func() -> void:
			var r: BackendResult = await play.ask(&"island_wish", {"wish": kk})
			if r.accepted:
				play._sound(&"coin")
				play.hud.toast(tr("A wish granted: %s and %d sea glass.") % [Money.t("%d銭" % int(r.data.coins)), int(r.data.glass)])
			else:
				play.hud.toast(play._reason(r.error))
			play._refresh_window(), game.count(StringName(item)) >= int(wish.n)))
		w.row(row)


const JOBS: Dictionary = {"": "Resting", "workshop": "At the workshop", "gather": "Gathering"}  # (words: _JOB_WORDS)
const _JOB_WORDS: Array = ["Resting", "At the workshop", "Gathering", "Keeps the %s"]  # i18n


func _job_name(job: String) -> String:
	if job.begins_with("shop:"):
		var d: IslandShopData = IslandTown.shop(job.trim_prefix("shop:"))
		return tr("Keeps the %s") % (tr(d.display_name) if d != null else "")
	return tr(String(JOBS.get(job, "Resting")))


func fill_helpers(w: CatalogWindow) -> void:
	var game: GameState = _game()
	var hs: Array[String] = IslandTown.helpers(game)
	if hs.is_empty():
		w.note(tr("The islanders come home as their places are restored; each will help here."))
		return
	w.note(tr("Each islander home takes one job: keep a shop (its prices +25%), work at the workshop (souvenirs 30% quicker) or gather on the shore (a basket every 3 hours)."))
	var jobs: Array[String] = ["", "workshop", "gather"]
	for d: IslandShopData in IslandTown.shops():
		if not d.workshop and IslandTown.shop_open(game, String(d.id)):
			jobs.append("shop:" + String(d.id))
	for who: String in hs:
		var w_id: String = who
		var data := load("res://data/characters/%s.tres" % who) as CastCharacterData if ResourceLoader.exists("res://data/characters/%s.tres" % who) else null
		var row := _row()
		var job: String = IslandTown.job(game, who)
		row.add_child(_label("%s\n%s" % [tr(data.display_name) if data != null else who, _job_name(job)], 200))
		var pick := OptionButton.new()
		for j: String in jobs:
			pick.add_item(_job_name(j))
			pick.set_item_metadata(pick.item_count - 1, j)
			if j == job:
				pick.select(pick.item_count - 1)
		pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pick.item_selected.connect(func(i: int) -> void:
			var r: BackendResult = await play.ask(&"island_helper", {"who": w_id, "job": String(pick.get_item_metadata(i))})
			if r.accepted:
				play._sound(&"chime")
			play._refresh_window())
		row.add_child(pick)
		if job == "gather":
			var left: int = IslandTown.gather_left(game, who)
			if left == 0:
				row.add_child(_button(tr("Collect the basket"), &"primary", func() -> void:
					var r: BackendResult = await play.ask(&"island_gathered", {"who": w_id})
					if r.accepted:
						play._sound(&"pop")
						var words: Array = []
						for it: String in r.data.got:
							words.append("%d %s" % [int(r.data.got[it]), play._name_of(it)])
						play.hud.toast(tr("From the shore: %s") % ", ".join(words))
					play._refresh_window()))
			else:
				row.add_child(_label(tr("Basket in %s") % play._time_words(left), 140, Color(UiPanel.TEXT, 0.6)))
		w.row(row)


func fill_workshop(w: CatalogWindow) -> void:
	var game: GameState = _game()
	if not IslandTown.shop_open(game, "workshop"):
		w.note(tr("The souvenir workshop opens with the tourists (the island port and the keeper's house restored)."))
		return
	var q: Array = IslandTown.queue(game)
	if not q.is_empty():
		var row := _row()
		for e: Variant in q:
			var a: Array = e
			var left: int = int(a[1]) - game.now()
			row.add_child(play._info_amount(String(a[0]), tr("Ready") if left <= 0 else play._time(left)))
		if IslandTown.crafts_done(game) > 0:
			row.add_child(_button(tr("Collect"), &"primary", func() -> void:
				var r: BackendResult = await play.ask(&"island_craft_collect", {})
				if r.accepted:
					play._sound(&"pop")
				play._refresh_window()))
		w.row(row)
	w.note(tr("Souvenirs from island goods, %d at a time. Stock them in the souvenir shop: tourists love them.") % IslandTown.QUEUE)
	for d: IslandCraftData in IslandTown.crafts():
		var rid: String = String(d.id)
		var row := _row()
		row.add_child(play._info_amount(rid, play._name_of(rid)))
		if not IslandTown.craft_open(game, rid):
			var p: IslandPlaceData = IslandRules.place(d.opens_after)
			row.add_child(_label(tr("Learnt when %s is done.") % (tr(p.display_name) if p != null else ""), 260, Color(UiPanel.TEXT, 0.5)))
			w.row(row)
			continue
		for item: Variant in d.inputs:
			row.add_child(play._info_amount(String(item), "%d/%d" % [game.count(StringName(String(item))), int(d.inputs[item])]))
		row.add_child(_label(play._time(IslandTown.craft_seconds(game, d)), 70, Color(UiPanel.TEXT, 0.7)))
		row.add_child(_button(tr("Make"), &"buy", func() -> void:
			var r: BackendResult = await play.ask(&"island_craft", {"recipe": rid})
			if r.accepted:
				play._sound(&"chime")
			else:
				play.hud.toast(play._reason(r.error))
			play._refresh_window(), Materials.has_all(game, d.inputs) and q.size() < IslandTown.QUEUE))
		w.row(row)


# --- a shop's window ------------------------------------------------------------------------------------------------

func open_shop(id: String) -> void:
	var d: IslandShopData = IslandTown.shop(id)
	if d == null:
		return
	if d.workshop:
		open_town(3)
		return
	var w := CatalogWindow.new()
	w.title = tr(d.display_name)
	w.info_for = play.open_info
	w.tabs = [["shop", tr(d.display_name), func(win: CatalogWindow) -> void: fill_shop(win, id)]]
	play.open_window(w)


func fill_shop(w: CatalogWindow, id: String) -> void:
	var game: GameState = _game()
	var d: IslandShopData = IslandTown.shop(id)
	if not IslandTown.shop_open(game, id):
		var p: IslandPlaceData = IslandRules.place(d.opens_after)
		w.note(tr("Opens when %s is done.") % (tr(p.display_name) if p != null else ""))
		return
	IslandTown.tick(game)
	w.note(tr(d.description))
	var keeper: String = IslandTown.helper_at(game, "shop:" + id)
	if not keeper.is_empty():
		var data := load("res://data/characters/%s.tres" % keeper) as CastCharacterData if ResourceLoader.exists("res://data/characters/%s.tres" % keeper) else null
		w.note(tr("%s keeps the shop: prices +25%%.") % (tr(data.display_name) if data != null else keeper))
	var till_row := _row()
	till_row.add_child(Icons.amount("coin", Money.t("%d銭") % IslandTown.till(game, id), 26.0, Color("ffd27a")))
	till_row.add_child(_button(tr("Collect the till"), &"primary", func() -> void:
		var r: BackendResult = await play.ask(&"island_till", {"shop": id})
		if r.accepted:
			play._sound(&"coin")
			play.hud.toast(tr("The till: %s") % Money.t("%d銭" % int(r.data.coins)))
		play._refresh_window(), IslandTown.till(game, id) > 0))
	w.row(till_row)
	w.row(play._plain(tr("Shelves (%d each)") % IslandTown.SLOT_SIZE, 11, Color(UiPanel.TEXT, 0.7)))
	var shelves: Array = IslandTown.shelves(game, id)
	for k: int in shelves.size():
		var s: Array = shelves[k]
		var kk: int = k
		var row := _row()
		if int(s[1]) <= 0:
			row.add_child(_label(tr("An empty shelf"), 220, Color(UiPanel.TEXT, 0.5)))
		else:
			row.add_child(play._info_amount(String(s[0]), "%d/%d" % [int(s[1]), IslandTown.SLOT_SIZE]))
			row.add_child(_label("%s  ·  %s" % [play._name_of(String(s[0])), Money.t("%d銭" % IslandTown.price(game, d, String(s[0])))], 220))
			row.add_child(_button(tr("Take back"), &"", func() -> void:
				await play.ask(&"island_unstock", {"shop": id, "slot": kk})
				play._refresh_window()))
		w.row(row)
	w.row(play._plain(tr("From the storehouse"), 11, Color(UiPanel.TEXT, 0.7)))
	var any: bool = false
	var ids: Array = game.storehouse.keys()
	ids.sort()
	for item: Variant in ids:
		var iid: String = String(item)
		if game.count(StringName(iid)) <= 0 or not IslandTown.sells(game, d, iid):
			continue
		any = true
		var row := _row()
		row.add_child(play._info_amount(iid, "%d" % game.count(StringName(iid))))
		row.add_child(_label("%s  ·  %s" % [play._name_of(iid), Money.t("%d銭" % IslandTown.price(game, d, iid))], 220))
		row.add_child(_button(tr("Stock"), &"buy", func() -> void:
			var r: BackendResult = await play.ask(&"island_stock", {"shop": id, "item": iid, "n": IslandTown.SLOT_SIZE})
			if r.accepted:
				play._sound(&"pop")
			else:
				play.hud.toast(play._reason(r.error))
			play._refresh_window()))
		w.row(row)
	if not any:
		w.note(tr("Nothing in the storehouse this shop sells yet."))
