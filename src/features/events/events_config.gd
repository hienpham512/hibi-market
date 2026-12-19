class_name EventsConfig
extends Resource
## The market events' shared numbers (docs/events.md "Rules for every event"; D1117), tuned here, never in code.

## Thieves come from this Town level (the request: 5; D1182, the owner: from level 3).
@export var thief_level: int = 3
## How many thieves a game day: a random number in this range, at seeded times (the request: 3–6).
@export var thieves_per_day: Vector2i = Vector2i(3, 6)
## The game hours thieves come in (D1122, the owner: "the thief can come at night too": all day and night).
@export var thief_hours: Vector2 = Vector2(0.0, 24.0)
## Shortest real seconds between two planned thieves.
@export var thief_gap_seconds: int = 60
## A planned thief not met within this many real seconds of its time (the player away from the market, the game
## closed) does not come: events happen only while the game runs, at the market.
@export var thief_late_seconds: int = 180
## D1118: the guards: how far each sees a running thief (metres), how fast they run (times their walk) and how near they
## get before the net and the grab. D1122: guards belong to guard posts (the town's bansho and the ones the player
## builds): at most guards_per_post at each, each post securing the area within post_radius.
@export var guards_per_post: int = 4
@export var post_radius: float = 16.0
@export var guard_radius: float = 12.0
@export var guard_run_pace: float = 2.6
@export var guard_reach: float = 1.3
## Giants come every night from this Town level (Phase 2, D1126: 8; D1182, the owner: from level 3).
@export var giant_level: int = 3
## The nightly arrival window: it starts between these game hours, and lasts this many game hours.
@export var giant_start_hours: Vector2 = Vector2(19.0, 22.5)
## D1138 (the owner: "the giant comes every night at a random time"): or after midnight, in these hours of the day (its
## window starts in the evening or the small hours, at random: the whole night).
@export var giant_early_hours: Vector2 = Vector2(0.0, 3.5)
@export var giant_window_hours: float = 1.5
## Strength: weights of calm, normal and strong nights, and how much each scales the hunger and the reward.
@export var giant_strength_weights: Vector3 = Vector3(50, 35, 15)
@export var giant_strength_scale: Vector3 = Vector3(0.7, 1.0, 1.4)
## Warnings: the dusk hint at this game hour, the near warning this many game minutes before the window.
@export var giant_dusk_hour: float = 18.0
@export var giant_warn_minutes: float = 30.0
## Real seconds Mikoshi-nyūdō takes to grow to its full height while it stands (D1128; it was also the patience
## before a rampage, replaced by the time limit, D1139).
@export var giant_patience: int = 60
## D1131: the defences. A calm night in a town with this many defences the giant is weak to ends by itself (it bows
## at the edge and goes, a small reward); the temple bell's push (metres), its stun (s), its cooldown (real s).
@export var defended_score: int = 3
## D1160 (the owner saw a calm-night giant walk a few steps in and vanish: "a bug"): the defended town's turning away
## is off; shrines and the temple work through their circles and bells instead. On, it comes back as D1131 made it.
@export var giant_defended_ends: bool = false
@export var bell_push: float = 6.0
@export var bell_stun: float = 4.0
@export var bell_cooldown: int = 120

## D1139 (the owner: "feeding fills too fast: make it longer; a time-out for the giant to disappear: in time the grand
## (pink) pack, almost the fine (blue) one, not the normal (yellow) one; the giant destroys shops and buildings, which
## must be repaired to work again"):
## the visit's time (real seconds; calm nights a little longer, strong ones shorter), the share that counts as "almost",
## how long it takes to eat one good, the buildings it may smash (calm, normal, strong) and how near, and a repair's
## price for each level of the building.
@export var giant_time_limit: int = 150
@export var giant_time_scale: Vector3 = Vector3(1.2, 1.0, 0.85)
@export var giant_almost: float = 0.6
@export var giant_eat_seconds: float = 0.7
## How long its walk from the market's edge to its middle takes (real seconds), whatever the distance: its time is
## mostly for feeding it.
@export var giant_walk_in: float = 35.0
## D1146 (the owner: "a plain click on the giant counts too, very slowly: fair when the player has no food"): each
## click fills this share of its need; at most this many clicks a second count.
@export var giant_click_share: float = 0.000667  # (D1166: about 1,500 taps: three times slower again, the owner)
@export var giant_click_rate: float = 6.0
## D1169: how long an unguarded building holds once the giant has reached it (real seconds; × a guardian's level_hits).
@export var giant_smash_seconds: int = 6
@export var giant_smash_reach: float = 7.0  # (D1148: from a building's middle: big buildings are reached too)
@export var repair_coins: int = 150
@export var repair_planks: int = 3
@export var repair_nails: int = 2
