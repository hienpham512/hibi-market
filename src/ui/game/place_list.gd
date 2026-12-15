class_name PlaceList
extends RefCounted
## The owner, 12 Dec ("remove the map; clicking the Map button shows the list of places the player can go"): the
## places as cards in one window (Hibi Town's CatalogWindow look), replacing the painted (polish-03 #38) and 3D
## (polish-04 #32) world maps. Each card: the place's picture and name, then "You are here", "Travel", the Town level
## it opens at, or "Later" (the island); its tooltip says what is there. Only an open place that is not the current
## one travels (`on_travel(place)`; Places switches, the noren curtain like every place switch). A view only.

## place -> [name, picture id, what is there, the Town level it opens at (0: open; -1: later)]
const PLACES: Dictionary = {
	&"farm": ["Farm", "daikon", "Your fields, animals, orchard and workshops, and the farmhouse.", 0],
	&"market": ["Market", "shop", "The town on the water: stalls, stores and customers by day and night.", 0],
	&"forest": ["Forest", "matsutake", "Wood, stone, herbs and little creatures, gathered with tools.", 0],
	&"mountain": ["Mountain", "iron_ore", "Rocks, ore, mountain herbs, chestnuts and shy serows: the foothills, the first floor of the mountain.", MarketRules.MOUNTAIN_LEVEL],
	&"island": ["Lighthouse Island", "ship", "An old fishing village across the sea, its lighthouse dark: reached by the ship once it is chartered at the ticket office in the market.", IslandRules.OPEN_LEVEL],
}
const _WORDS: Array = ["Farm", "Market", "Forest", "Mountain", "Island", "Places", "You are here", "Travel", "Later",  # i18n
	"Your fields, animals, orchard and workshops, and the farmhouse.", "The town on the water: stalls, stores and customers by day and night.",  # i18n
	"Wood, stone, herbs and little creatures, gathered with tools.",  # i18n
	"Rocks, ore, mountain herbs, chestnuts and shy serows: the foothills, the first floor of the mountain.",  # i18n
	"A green island across the sea. Not open yet: later.", "Opens at Town level %d", "Lighthouse Island",  # i18n
	"An old fishing village across the sea, its lighthouse dark: reached by the ship once it is chartered at the ticket office in the market.",  # i18n
	"Charter the ship at the market's ticket office"]  # i18n
## D832: whether the island's ship is chartered (set by the game as it changes: the island needs it besides its level).
static var island_ship: bool = false


## Is the place open at this Town level?
static func is_open_place(id: StringName, level: int) -> bool:
	var spec: Array = PLACES[id]
	if id == &"island" and not island_ship:
		return false
	return int(spec[3]) >= 0 and level >= int(spec[3])


## What a place's card says under its name.
static func line_for(id: StringName, current: StringName, level: int) -> String:
	var spec: Array = PLACES[id]
	if id == current:
		return GameLanguage.t("You are here")
	if int(spec[3]) < 0:
		return GameLanguage.t("Later")
	if level < int(spec[3]):
		return GameLanguage.t("Opens at Town level %d") % int(spec[3])
	if id == &"island" and not island_ship:
		return GameLanguage.t("Charter the ship at the market's ticket office")
	return GameLanguage.t("Travel")


## Opens the list; a card of an open place (not the one you are in) closes it and calls `on_travel(place)`.
static func open(play: GamePlay, current: StringName, level: int, on_travel: Callable) -> CatalogWindow:
	var w := CatalogWindow.new()
	w.name = "PlaceList"
	w.title = GameLanguage.t("Places")
	w.info_for = func(_id: String, _asking: bool) -> bool: return false  # (a place's picture is not an item: no "i")
	w.tabs = [["map", GameLanguage.t("Places"), func(win: CatalogWindow) -> void:
		for id: StringName in PLACES:
			var spec: Array = PLACES[id]
			var place: StringName = id
			var can_go: bool = is_open_place(id, level) and id != current
			var card: Button = win.card(String(spec[1]), GameLanguage.t(String(spec[0])), line_for(id, current, level), can_go,
				func() -> void:
					win.close()
					on_travel.call(place))
			card.tooltip_text = GameLanguage.t(String(spec[2]))]]
	play.open_window(w)
	return w
