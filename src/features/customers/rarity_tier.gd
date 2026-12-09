class_name RarityTier
extends Resource
## One customer rarity tier (docs/rarity.md section 1 and 2): how it looks and what it changes. One file per tier in
## data/rarity/; balance lives here, never in code.

enum Tier { COMMON, UNCOMMON, RARE, EPIC, MYTHIC, LEGENDARY }

@export var tier: Tier = Tier.COMMON
@export var display_name: String = ""
## The kanji on its badge (並, 稀, 珍, 秘, 幻, 伝説).
@export var badge: String = ""


## The badge as shown: its kanji in Japanese; in other languages none (the tier's colour tells it, and its name where
## there is room: the owner, 9 Dec, no Japanese text outside Japanese).
func shown_badge() -> String:
	return badge if GameLanguage.current() == "ja" else ""
## Name plate and Customer Book card colour; `edge` for Mythic's gold edge (transparent: none).
@export var colour: Color = Color(0.96, 0.92, 0.82)
@export var edge: Color = Color(0, 0, 0, 0)
## A soft glow round the plate and card (Legendary).
@export var glow: bool = false
## The arrival effect (RarityArrival): "", "leaf_swirl", "blue_sparkle", "sparkle_chime", "petals_foxfire", "legendary".
@export var arrival: StringName = &""
## An aura while it idles (Mythic, Legendary).
@export var idle_aura: bool = false
## Its base share of visits among the customers whose conditions are met (0..1).
@export var base_share: float = 0.5
## Spending and basket size against a normal customer.
@export var spend_multiplier: float = 1.0
## Tips: 0 never, a chance (Rare, Epic), 1 always (Mythic, Legendary).
@export var tip_chance: float = 0.0
## A gift's chance per visit (Rare+).
@export var gift_chance: float = 0.0
## Orders (game-flow.md section 3.3): how many goods (lines) it asks for, the real seconds it allows, what it pays
## against a common customer.
@export var order_goods: Vector2i = Vector2i(1, 2)
@export var order_seconds: Vector2 = Vector2(180, 240)
@export var order_pay: float = 1.0
