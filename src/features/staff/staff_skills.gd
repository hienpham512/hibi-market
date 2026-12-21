class_name StaffSkills
extends RefCounted
## D501 (the owner: "they should also have different special skills"; chose the list): each seller and farm helper type
## has a skill of its own (StaffData.special), shown on its hire card, its details and the Hired list. A seller's works
## at the place they run; a farm helper's while they work their job (or on what they do themselves). The numbers are
## modest, to tune. Tsukumogami: their own job is their skill.

## id -> [name, what it does]
const SKILLS: Dictionary = {
	"generous": ["Generous", "1 in 5 buyers takes one more"],
	"sweet_tooth": ["Sweet tooth", "Sweets sell for 10% more"],
	"calm": ["Calm", "The line waits 30% longer"],
	"early_riser": ["Early riser", "Refills before a good runs low"],
	"crowd_puller": ["Crowd puller", "20% more customers come"],
	"booming_voice": ["Booming voice", "20% more customers, one more in line"],
	"quick_hands": ["Quick hands", "Serves 20% faster"],
	"counts_twice": ["Counts twice", "10% more coins on each sale"],
	"double_plots": ["Sings while hoeing", "Works two plots each trip"],
	"perfect_rows": ["Perfect rows", "One more rice from each paddy"],
	"tree_talker": ["Talks to trees", "Trees bear 20% sooner"],
	"animal_friend": ["Names every animal", "Animals are ready 20% sooner"],
	"gentle_giant": ["Gentle giant", "One more from each gathering"],
	# D527: the night spirits'
	"fox_fire": ["Lantern glow", "Night customers give 20% more"],
	"shrewd_trader": ["Full measure", "Sales fetch 10% more coins"],
	"cats_eyes": ["Quick pour", "Serves 20% faster"],
	"house_luck": ["Calls them in", "Rare customers come 15% more often"],
	"night_owl": ["Night owl", "Two jobs each trip"],
	"loves_water": ["Loves water", "Crops ripen 20% sooner"],
	"trees_listen": ["Trees listen", "Fruit comes 20% sooner"],
	"gentle_night": ["Gentle at night", "Animals are ready 20% sooner"],
	"strong_arms": ["Strong arms", "One more from each gathering"],
}
const _WORDS: Array = ["Generous", "1 in 5 buyers takes one more", "Sweet tooth", "Sweets sell for 10% more", "Calm",  # i18n
	"The line waits 30% longer", "Early riser", "Refills before a good runs low", "Crowd puller", "20% more customers come",  # i18n
	"Booming voice", "20% more customers, one more in line", "Quick hands", "Serves 20% faster", "Counts twice",  # i18n
	"10% more coins on each sale", "Sings while hoeing", "Works two plots each trip", "Perfect rows",  # i18n
	"One more rice from each paddy", "Talks to trees", "Trees bear 20% sooner", "Names every animal",  # i18n
	"Animals are ready 20% sooner", "Gentle giant", "One more from each gathering",  # i18n
	"Lantern glow", "Night customers give 20% more", "Full measure", "Sales fetch 10% more coins", "Quick pour",  # i18n
	"Calls them in", "Rare customers come 15% more often", "Loves water", "Crops ripen 20% sooner", "Trees listen",  # i18n
	"Fruit comes 20% sooner", "Gentle at night", "Strong arms", "Night owl", "Two jobs each trip"]  # i18n

const SWEETS_PRICE: float = 1.1
const CALM_PATIENCE: float = 1.3
const CROWD_DRAW: float = 1.2
const QUICK_SERVE: float = 1.2
const COUNTS_TWICE_PRICE: float = 1.1
const TREE_SOONER: float = 1.2
const ANIMAL_SOONER: float = 1.2
const FOX_FIRE_TIPS: float = 1.2
const SHREWD_PRICE: float = 1.1
const HOUSE_LUCK: float = 1.15
const WATER_SOONER: float = 1.2


## D527: is someone with this skill at work now (on their shift, with any job)?
static func anyone(state: GameState, skill: String) -> bool:
	if state == null:
		return false
	for who: Variant in state.staff:
		if of(state, String(who)) == skill and not String((state.staff[who] as Dictionary).get("job", "")).is_empty() \
				and state.on_shift(String(who)):
			return true
	return false


## A hired one's skill ("" none).
static func of(state: GameState, who: String) -> String:
	var d: StaffData = state.staff_type(who) if state != null else null
	return d.special if d != null else ""


## Is one of this place's sellers someone with this skill?
static func at_store(state: GameState, store: String, skill: String) -> bool:
	if state == null:
		return false
	for who: String in state.sellers_at(store):
		if of(state, who) == skill:
			return true
	return false


## Is someone with this skill hired and working one of `jobs`?
static func working(state: GameState, skill: String, jobs: Array) -> bool:
	if state == null:
		return false
	for who: String in _with_skill(state, skill):
		if state.staff.has(who) and jobs.has(String((state.staff[who] as Dictionary).get("job", ""))) \
				and state.on_shift(who):  # (D527: only while on their shift)
			return true
	return false


## D1374 (the owner's market lagging): who on the staff has each skill, worked out again only when the staff change
## (working() is asked for every tree and plot several times a second; 49 staff each looked up every time).
static var _skill_staff: Dictionary = {}
static var _skill_staff_of: int = 0


static func _with_skill(state: GameState, skill: String) -> Array:
	var stamp: int = hash([state.get_instance_id(), state.staff.keys()])
	if stamp != _skill_staff_of:
		_skill_staff_of = stamp
		_skill_staff.clear()
		for who: Variant in state.staff:
			var k: String = of(state, String(who))
			if not k.is_empty():
				if not _skill_staff.has(k):
					_skill_staff[k] = []
				(_skill_staff[k] as Array).append(String(who))
	return _skill_staff.get(skill, [])


## A skill's name and what it does, translated: [name, words] (["", ""] for none).
static func words(skill: String) -> Array:
	if not SKILLS.has(skill):
		return ["", ""]
	return [GameLanguage.t(String(SKILLS[skill][0])), GameLanguage.t(String(SKILLS[skill][1]))]
