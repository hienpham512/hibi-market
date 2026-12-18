class_name DayRecord
extends RefCounted
## The day's record (日報, game-flow.md v3 section 5): one game day runs 06:00 → 06:00 (24 real minutes); every
## accepted request that brings in or spends money writes to today's ledger (GameState.today), and the customers,
## orders, hearts, harvests and best sellers are counted. At 06:00 the day closes into GameState.records (the last
## RECORDS_KEPT days) and its scroll is shown; every seventh day, the week too.

const DAY_MINUTES: int = 1440
const DAY_STARTS_AT_MINUTE: int = 360   # 06:00
const RECORDS_KEPT: int = 28
## Income and spending kinds, in the order the scroll shows them (English keys, translated on the scroll).
const INCOME: Array[String] = ["orders", "sales", "tips", "requests", "crates", "goals", "quests", "gifts", "farm_sales", "thieves", "giants"]
const SPENDING: Array[String] = ["wages", "hiring", "seeds", "farm_items", "trees", "animals", "buildings", "upgrades", "decorations", "land",
	"order_changes"]
const INCOME_NAMES: Dictionary = {"orders": "Special requests", "sales": "Queue sales", "tips": "Tips", "requests": "Neighbours' requests",
	"crates": "Merchant boat", "goals": "Goals", "quests": "Today's tasks", "gifts": "Gifts", "farm_sales": "Sold at the farm store",
	"thieves": "Thieves caught", "giants": "Giant spirits fed"}  # (D1117, D1126)
const SPENDING_NAMES: Dictionary = {"order_changes": "Order changes", "wages": "Staff wages", "seeds": "Seeds", "buildings": "Buildings", "upgrades": "Upgrades",
	"decorations": "Decorations", "land": "Land", "farm_items": "Farming items", "trees": "Saplings", "hiring": "Hiring", "animals": "Animals",
	"rent": "Land rent"}  # (D257: rent for land from the land office)
const _WORDS: Array = ["Order changes", "Special requests", "Queue sales", "Tips", "Neighbours' requests", "Merchant boat", "Goals", "Staff wages",  # i18n
	"Seeds", "Buildings", "Upgrades", "Decorations", "Land", "Sold at the farm store", "Farming items", "Saplings", "Hiring", "Animals", "Today's tasks", "Gifts", "Land rent",  # i18n
	"Thieves caught", "Giant spirits fed"]  # i18n


## The game day a clock time belongs to (it turns at 06:00).
static func day_key(total_minutes: float) -> int:
	return int(floor((total_minutes - DAY_STARTS_AT_MINUTE) / DAY_MINUTES))


static func fresh(day: int) -> Dictionary:
	return {"day": day, "income": {}, "fox_in": 0, "spending": {}, "fox_out": 0, "served": {}, "delivered": 0,
		"expired": 0, "hearts_won": 0, "hearts_lost": 0, "sold": {}, "book_new": 0, "harvests": 0, "atmosphere": 0}


static func earn(record: Dictionary, kind: String, coins: int, fox: int = 0) -> void:
	var income: Dictionary = record.get("income", {})
	income[kind] = int(income.get(kind, 0)) + coins
	record["income"] = income
	record["fox_in"] = int(record.get("fox_in", 0)) + fox


static func spend(record: Dictionary, kind: String, coins: int, fox: int = 0) -> void:
	var out: Dictionary = record.get("spending", {})
	out[kind] = int(out.get(kind, 0)) + coins
	record["spending"] = out
	record["fox_out"] = int(record.get("fox_out", 0)) + fox


static func count(record: Dictionary, key: String, n: int = 1) -> void:
	record[key] = int(record.get(key, 0)) + n


static func count_in(record: Dictionary, key: String, sub: String, n: int = 1) -> void:
	var d: Dictionary = record.get(key, {})
	d[sub] = int(d.get(sub, 0)) + n
	record[key] = d


static func total(d: Variant) -> int:
	var t: int = 0
	if d is Dictionary:
		for k: Variant in d:
			t += int(d[k])
	return t


static func income(record: Dictionary) -> int:
	return total(record.get("income", {}))


static func spending(record: Dictionary) -> int:
	return total(record.get("spending", {}))


static func profit(record: Dictionary) -> int:
	return income(record) - spending(record)


## The place that earned most this market day, from the sales log ("" if none).
static func best_place(record: Dictionary) -> String:
	var coins: Dictionary = by_place(record)
	var best: String = ""
	for store: Variant in coins:
		if best.is_empty() or int(coins[store].coins) > int(coins[best].coins):
			best = String(store)
	return best


## Each place's market day: {store: {sold, coins, fox}} from the sales log.
static func by_place(record: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for e: Variant in record.get("sales", []):
		var s := String((e as Dictionary).s)
		var d: Dictionary = out.get(s, {"sold": 0, "coins": 0, "fox": 0})
		d.sold = int(d.sold) + ((e as Dictionary).get("items", [0]) as Array).size()  # (D224: a customer's goods, each counted)
		d.coins = int(d.coins) + int(e.paid)  # (D589: every sale is coins; its tip apart)
		d.fox = int(d.fox) + int((e as Dictionary).get("tip", 0))
		out[s] = d
	return out


## Customers served by tier (a customer buying two goods counts once): {tier: count}.
static func served_by_tier(record: Dictionary) -> Dictionary:
	var seen: Dictionary = {}
	var out: Dictionary = {}
	for e: Variant in record.get("sales", []):
		var key: String = "%s@%d" % [String(e.who), int(e.t)]
		if seen.has(key):
			continue
		seen[key] = true
		out[int(e.tier)] = int(out.get(int(e.tier), 0)) + 1
	return out


## The best seller of the day ("" if nothing sold).
static func best_seller(record: Dictionary) -> String:
	var best: String = ""
	var most: int = 0
	var sold: Dictionary = record.get("sold", {})
	for id: Variant in sold:
		if int(sold[id]) > most or (int(sold[id]) == most and String(id) < best):
			best = String(id)
			most = int(sold[id])
	return best


## Does this record end a week (every seventh day)?
static func ends_week(records: Array) -> bool:
	return not records.is_empty() and records.size() % 7 == 0


## The last seven records' profits, oldest first.
static func week_profits(records: Array) -> Array[int]:
	var out: Array[int] = []
	for r: Variant in records.slice(maxi(0, records.size() - 7)):
		out.append(profit(r))
	return out
