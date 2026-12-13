class_name CustomerRarity
extends RefCounted
## The one entry point for a customer's rarity pieces (docs/rarity.md sections 1-2): given its CustomerProfile and its
## MarketCharacter, adds its name plate (RarityPlate) and, for Mythic and Legendary, its idle aura (RarityAura), and
## plays its arrival (RarityArrival) as it appears: at once if it is shown now, else when it next appears (a spirit at
## dusk). Everything comes from the profile's tier data.
##
##   var arrival := CustomerRarity.present(profile, character, ArrivalContext.for_profile(profile, crowd, lighting, camera))
##
## Calling it again on the same character replaces its plate and aura (and plays the arrival again).


## Adds the plate and aura and plays the arrival. Returns the arrival when it plays now (null for Common, when it waits
## for the character to appear, or without a tier). `context` null: one from the profile (no crowd, lights or camera).
## D459 (the owner 13 Dec: "remove the rare guest's arrival effect"): no arrival plays (its particles, sound, music
## dip, brighter lanterns, people turning); the plate and the Mythic / Legendary aura stay. RarityArrival is kept.
const PLAY_ARRIVALS: bool = false


static func present(profile: CustomerProfile, character: MarketCharacter, context: ArrivalContext = null,
		with_plate: bool = true) -> RarityArrival:
	if profile == null or profile.tier == null or character == null:
		push_warning("CustomerRarity: a profile with a tier and a character are needed")
		return null
	if context == null:
		context = ArrivalContext.for_profile(profile)
	var height: float = profile.character.height_m if profile.character != null else 1.35
	clear(character)
	if with_plate:
		var plate: RarityPlate = RarityPlate.make(profile.tier, context.display_name, height)
		character.add_child(plate)
	var aura: RarityAura = RarityAura.make(profile.tier)
	if aura != null:
		character.add_child(aura)
	if not PLAY_ARRIVALS or profile.tier.arrival == &"":
		return null
	if character.is_inside_tree() and character.visible:
		return RarityArrival.play(profile.tier, character, context, height)
	character.presence_turned.connect(_on_appeared.bind(profile.tier, character, context, height), CONNECT_ONE_SHOT)
	return null


## Removes a character's plate and aura (and a waiting arrival).
static func clear(character: MarketCharacter) -> void:
	for child: Node in character.get_children():
		if child is RarityPlate or child is RarityAura:
			character.remove_child(child)
			child.queue_free()
	for connection: Dictionary in character.presence_turned.get_connections():
		var callable: Callable = connection[&"callable"]
		if callable.get_method() == &"_on_appeared":
			character.presence_turned.disconnect(callable)


static func _on_appeared(appearing: bool, tier: RarityTier, character: MarketCharacter, context: ArrivalContext,
		height: float) -> void:
	if appearing:
		RarityArrival.play(tier, character, context, height)
	else:  # it went away first: wait for the next time it appears
		character.presence_turned.connect(_on_appeared.bind(tier, character, context, height), CONNECT_ONE_SHOT)
