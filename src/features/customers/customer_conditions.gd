class_name CustomerConditions
extends Resource
## When a customer may come (docs/rarity.md sections 3–5). Empty means "any". Spawn logic (Milestone 2) reads these.

## Times of day: morning, noon, afternoon, evening, night, late_night.
@export var times: PackedStringArray = PackedStringArray()
## Weather: clear, rain, snow, fog, wind, mist, storm, cold.
@export var weather: PackedStringArray = PackedStringArray()
## Seasons: spring, summer, autumn, winter.
@export var seasons: PackedStringArray = PackedStringArray()
## "full" for full moon only.
@export var moon: StringName = &""
## Festival ids (festival = any festival day).
@export var festivals: PackedStringArray = PackedStringArray()
## Stores, zones or places that must be open: fishmonger, tea_house, bridge, ferry, pier, beach, islet_shrine,
## all_store_types ...; "island:<place>": that island place restored (D841: its person comes over on the ship).
@export var needs: PackedStringArray = PackedStringArray()
## Decoration tags that draw it: kitsune_statue, tanuki_statue, shrine, lanterns, benches, trees, koi_pond ...
@export var decoration_tags: PackedStringArray = PackedStringArray()
## The area's atmosphere it needs at least (0 none .. 5 top).
@export var atmosphere_min: int = 0
## Goods that must be in stock (beyond its favourites raising the chance).
@export var needs_in_stock: PackedStringArray = PackedStringArray()
## Comes only after another customer has visited this many times: {"y23_aka_oni": 5}.
@export var after_visits: Dictionary = {}
## Other triggers: after_building, with_family, travellers, errands, haggles ...
@export var tags: PackedStringArray = PackedStringArray()
