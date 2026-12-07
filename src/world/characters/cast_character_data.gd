class_name CastCharacterData
extends Resource
## One character of the fixed cast (docs/cast.md): its model, painted face and the numbers the world needs to move
## it. Written by tools/blender/cast_character.py into data/characters/<id>.tres; adding a character never needs code.

@export var id: StringName
@export var display_name: String = ""
@export var role: String = ""
## docs/cast.md proportion class (small_child, child, teen, adult, big_adult, tall, elder, tall_elder).
@export var proportion_class: StringName
## Its height in the game (the class height, hat or topknot not counted).
@export var height_m: float = 1.35
@export var model: PackedScene
## The layered face atlas (face_layers.gdshader), also embedded in the model.
@export var face_atlas: Texture2D
## No painted face card: the model keeps the face painted on it (the owner, 7 Dec: Old Tetsu).
@export var keeps_model_face: bool = false
## The face its own act ("special" animation, its personality from docs/cast.md) shows: a MarketCharacter
## FaceExpression name (HAPPY, SLEEPY, ...); empty when it has none.
@export var special_face: StringName = &""
## The walking speed that keeps the planted foot still with its walk animation.
@export var walk_speed_m_s: float = 0.55
## Height of its seat above the ground in the sitting pose (where a bench top must be).
@export var seat_height_m: float = 0.13
## The head bone's scale that brings its head to its class (within +-15%), already keyed in the animations.
@export var head_scale: float = 1.0
