class_name CustomerBookState
extends RefCounted
## What the player has filled in the Customer Book (お客さま図鑑, docs/rarity.md section 6): who they have met, how
## often each has come and which of its favourite goods they have found by serving it. The Book (CustomerBook) only
## shows it; the game (Milestone 2: spawn logic and serving) writes it and saves it.

## Customer ids met at least once.
var discovered: Dictionary[StringName, bool] = {}
## Visits per customer id.
var visits: Dictionary[StringName, int] = {}
## The favourite goods found per customer id (goods ids from its CustomerProfile.favourite_goods).
var favourites_found: Dictionary[StringName, PackedStringArray] = {}


func is_discovered(id: StringName) -> bool:
	return discovered.get(id, false)


func visits_of(id: StringName) -> int:
	return visits.get(id, 0)


func found_favourites(id: StringName) -> PackedStringArray:
	return favourites_found.get(id, PackedStringArray())


## Fills a customer's page: met, `count` visits, these favourites found.
func meet(id: StringName, count: int = 1, found: PackedStringArray = PackedStringArray()) -> void:
	discovered[id] = true
	visits[id] = maxi(count, 1)
	favourites_found[id] = found


## Empties the Book.
func reset() -> void:
	discovered.clear()
	visits.clear()
	favourites_found.clear()


## A Book with every customer met, every favourite found (the debug "Discover all").
static func everyone(profiles: Array[CustomerProfile]) -> CustomerBookState:
	var state := CustomerBookState.new()
	for profile: CustomerProfile in profiles:
		state.meet(profile.id, 6 + _roll(profile.id, 40), profile.favourite_goods)
	return state


## A Book part-way through (the mock-up's demo): rarer customers less often met, fewer visits, some favourites
## found. The same every time (from each id), so screenshots and tests can rely on it.
static func demo(profiles: Array[CustomerProfile]) -> CustomerBookState:
	const MET_PERCENT: Array[int] = [85, 65, 50, 34, 25, 0]  # (per tier, Common .. Legendary)
	var state := CustomerBookState.new()
	for profile: CustomerProfile in profiles:
		var tier: int = int(profile.tier.tier) if profile.tier != null else 0
		if _roll(profile.id, 100) >= MET_PERCENT[clampi(tier, 0, MET_PERCENT.size() - 1)]:
			continue
		var count: int = 1 + _roll(StringName(String(profile.id) + "v"), maxi(24 - tier * 4, 2))
		var found_count: int = _roll(StringName(String(profile.id) + "f"), profile.favourite_goods.size() + 1)
		state.meet(profile.id, count, profile.favourite_goods.slice(0, found_count))
	return state


## A number 0 .. range-1 from an id, the same every run.
static func _roll(id: StringName, range_size: int) -> int:
	var total: int = 7
	for code: int in String(id).to_utf8_buffer():
		total = (total * 31 + code) % 100003
	return total % maxi(range_size, 1)
