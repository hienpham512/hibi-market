class_name LandRent
extends RefCounted
## D257 (overnight list 2.9, the land office run by Ishida): land can be rented by the day instead of bought: the
## first day's rent now, then each day's at midnight (a line in the day report). Renting needs no deeds; buying
## (the plot's price and deeds, as before) ends the rent and the land is the player's for good.
##   rent_plot {plot}     rents it (first day paid)
## Rent left unpaid at midnight (not enough coins) is simply owed as far as the coins go: the land is never taken
## back (cozy, no punishment); the report says so.

## A day's rent: this share of the plot's price (at least 10 coins).
const DAILY_SHARE: float = 0.06

var game: GameState


func _init(state: GameState) -> void:
	game = state


func register(_backend: LocalBackend) -> void:
	pass  # (polish-04 #28, the owner: "remove renting: land is only bought": rent_plot is no longer an action)


static func daily(plot: String) -> int:
	return maxi(10, int(round(float(MarketGrid.PLOTS[plot][1]) * DAILY_SHARE)))


func _rent_plot(r: BackendRequest) -> BackendResult:
	var id := String(r.payload.get("plot", ""))
	if not MarketGrid.PLOTS.has(id) or game.land_plots.has(id):
		return BackendResult.refuse("", &"bad_request")
	var spec: Array = MarketGrid.PLOTS[id]
	if game.level < int(spec[2]):
		return BackendResult.refuse("", &"locked")
	if id == "port" and not game.waters_open.has("sea"):
		return BackendResult.refuse("", &"water_closed")
	var rent: int = daily(id)
	if game.coins < rent:
		return BackendResult.refuse("", &"not_enough_coins")
	game.coins -= rent
	game.spend("rent", rent)
	game.land_plots.append(id)
	game.rented[id] = {"since": game.now(), "rent": rent}
	game.add_xp(10)
	game.notify()
	return BackendResult.accept("", {"rent": rent})


## At midnight (MarketRules end_day): each rented plot's day; returns [paid, owed].
static func charge(state: GameState) -> Array:
	var due: int = 0
	for id: Variant in state.rented:
		due += int((state.rented[id] as Dictionary).get("rent", 0))
	var paid: int = mini(due, state.coins)
	state.coins -= paid
	if paid > 0:
		state.spend("rent", paid)
	return [paid, due - paid]
