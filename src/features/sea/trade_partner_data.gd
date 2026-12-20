class_name TradePartnerData
extends Resource
## Polish-05 §3 (D1250): one of the three made-up overseas ports the trade ship sails for (no real countries): what it
## wants from the player (export contracts) and what it sells (imports), its flag. Data only: data/sea/partners/.

@export var id: StringName = &""
@export var display_name: String = ""
@export var kanji: String = ""
@export var order: int = 0
@export var description: String = ""
@export var flag_colour: Color = Color.WHITE
## Goods it asks for in export contracts (item ids; only those unlocked and in season are asked).
@export var wants: PackedStringArray = PackedStringArray()
## Goods it sells (item ids), at the trade ship and through the Import shop's requests.
@export var sells: PackedStringArray = PackedStringArray()
## Wanted only after the island (pearls…): item ids added to `wants` once the island's reef pier is restored.
@export var wants_later: PackedStringArray = PackedStringArray()
