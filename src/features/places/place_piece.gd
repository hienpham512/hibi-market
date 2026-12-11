class_name PlacePiece
extends Resource
## One placed model of a place (a bench, a railing module, a lantern, the gate, a tree, a field, a paddy, the water
## wheel): what, where, which way.
## Content, not code (architecture rule 2): new pieces are new entries in a PlaceLayout.

enum Kind { DECORATION, BENCH, RAILING, LANTERN, GATE, TREE, FIELD, PADDY, WHEEL, ORCHARD, GATHER, FISHING }  # (ORCHARD, GATHER: D89; FISHING: D92)

@export var model: PackedScene
@export var kind: Kind = Kind.DECORATION
@export var position: Vector3 = Vector3.ZERO
@export var yaw_degrees: float = 0.0
## Taken away by the player (back into their inventory): not built.
var removed: bool = false
## How much the piece adds to its place's atmosphere (draws more and rarer visitors); -1: by its kind.
@export var atmosphere: int = -1
## Its build piece's tags (attraction, and polish-02 #39's shelter from the weather: covered, shade, cool, warm).
@export var tags: PackedStringArray = PackedStringArray()


## Its atmosphere value: given, or by kind (benches and lanterns 2, trees 3, other decorations 1, the rest 0).
func atmosphere_value() -> int:
	if atmosphere >= 0:
		return atmosphere
	match kind:
		Kind.BENCH, Kind.LANTERN:
			return 2
		Kind.TREE:
			return 3
		Kind.DECORATION:
			return 1
	return 0


## The world transform of the piece.
func transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), position)
