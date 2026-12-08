class_name CustomerProfile
extends Resource
## A customer's place in the game (docs/rarity.md section 7): its tier, when it comes, what it likes, how often it may
## come and its Customer Book hint. One file per customer in data/customers/<id>.tres, apart from its character data
## (data/characters/<id>.tres, rewritten by the art pipeline): adding a customer needs no code.

## Visit limits (rarity.md section 2).
enum VisitLimit { NONE, ONCE_PER_GAME_DAY, ONCE_PER_REAL_DAY, ONCE_PER_REAL_WEEK }

@export var character: CastCharacterData
@export var tier: RarityTier
## Night customers are spirits (they pay kitsunebi and some coins).
@export var night: bool = false
## A regular has story cards (any tier).
@export var regular: bool = false
@export var conditions: CustomerConditions
## Its 2–3 favourite goods (goods ids, economy.md); in stock they raise its chance.
@export var favourite_goods: PackedStringArray = PackedStringArray()
@export var visit_limit: VisitLimit = VisitLimit.NONE
## The Customer Book's hint before it is met ("comes on rainy afternoons").
@export var book_hint: String = ""
## The attraction tags it likes (D91): the more of them in the market, the likelier it comes.
@export var likes: PackedStringArray = PackedStringArray()
## A gift on its first visit (Legendary): a decoration id.
@export var first_visit_gift: StringName = &""

var id: StringName:
	get:
		return character.id if character != null else &""
