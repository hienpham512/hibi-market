extends "res://tests/test_case.gd"
## The customers' rarity data (docs/rarity.md): data/rarity/<tier>.tres and data/customers/<id>.tres
## (written by tools/data/customers_from_doc.py).

const CUSTOMERS: String = "res://data/customers"
const TIER_FILES: Array[String] = ["common", "uncommon", "rare", "epic", "mythic", "legendary"]


func _profiles() -> Array[CustomerProfile]:
	var out: Array[CustomerProfile] = []
	var names: Array = Array(ResourceLoader.list_directory(CUSTOMERS))
	names.sort()
	for file: String in names:
		if file.ends_with(".tres"):
			out.append(load(CUSTOMERS.path_join(file)) as CustomerProfile)
	return out


func test_six_tiers_in_order_with_rising_spend() -> void:
	var last_spend: float = 0.0
	var shares: float = 0.0
	for i: int in TIER_FILES.size():
		var tier := load("res://data/rarity/%s.tres" % TIER_FILES[i]) as RarityTier
		assert_true(tier != null, "%s loads" % TIER_FILES[i])
		if tier == null:
			continue
		assert_eq(int(tier.tier), i, "%s is tier %d" % [TIER_FILES[i], i])
		assert_true(tier.spend_multiplier > last_spend, "%s spends more than the tier below" % TIER_FILES[i])
		last_spend = tier.spend_multiplier
		shares += tier.base_share
		assert_true(not tier.badge.is_empty(), "%s has its badge" % TIER_FILES[i])
	assert_true(is_equal_approx(shares, 1.0), "the base shares add up to 100% (rarity.md section 1)")


func test_every_customer_has_a_complete_profile() -> void:
	var profiles: Array[CustomerProfile] = _profiles()
	assert_eq(profiles.size(), 48, "the 24 day customers and 24 spirits (rarity.md sections 4 and 5)")
	for p: CustomerProfile in profiles:
		assert_true(p.character != null, "a profile points at its character")
		if p.character == null:
			continue
		var id := String(p.id)
		assert_true(p.tier != null, "%s has a tier" % id)
		assert_true(p.conditions != null, "%s has conditions" % id)
		assert_true(p.favourite_goods.size() >= 1 and p.favourite_goods.size() <= 3, "%s has 1-3 favourites" % id)
		assert_true(not p.book_hint.is_empty(), "%s has a book hint" % id)
		assert_eq(p.night, id.begins_with("y"), "%s: spirits come by night" % id)


func test_tier_counts_and_visit_limits_follow_the_doc() -> void:
	var counts: Dictionary = {}
	for p: CustomerProfile in _profiles():
		var t: int = int(p.tier.tier)
		counts[t] = int(counts.get(t, 0)) + 1
		var limit: int = {3: CustomerProfile.VisitLimit.ONCE_PER_GAME_DAY, 4: CustomerProfile.VisitLimit.ONCE_PER_REAL_DAY,
			5: CustomerProfile.VisitLimit.ONCE_PER_REAL_WEEK}.get(t, CustomerProfile.VisitLimit.NONE)
		assert_eq(int(p.visit_limit), limit, "%s: its tier's visit limit" % p.id)
	assert_eq(counts, {0: 11, 1: 14, 2: 10, 3: 7, 4: 5, 5: 1}, "the tier counts in rarity.md")


func test_special_conditions() -> void:
	var by_id: Dictionary = {}
	for p: CustomerProfile in _profiles():
		by_id[p.id] = p
	assert_eq((by_id[&"y08_moon_rabbit"] as CustomerProfile).conditions.moon, &"full", "Usagi: full moon only")
	assert_eq((by_id[&"y22_ao_oni"] as CustomerProfile).conditions.after_visits, {"y23_aka_oni": 5}, "Ao after Akko x5")
	assert_true((by_id[&"c15_chiyo"] as CustomerProfile).conditions.weather.has("rain"), "Chiyo: only in the rain")
	var nura := by_id[&"y24_nurarihyon"] as CustomerProfile
	assert_eq(int(nura.tier.tier), RarityTier.Tier.LEGENDARY, "Nurarihyon is the one Legendary")
	assert_true(not String(nura.first_visit_gift).is_empty(), "a Legendary gives a unique decoration on its first visit")
