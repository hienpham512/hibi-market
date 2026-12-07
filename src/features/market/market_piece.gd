class_name MarketPiece
extends Resource
## One placed model of the market (a bench, a railing module, a lantern, the gate, a tree): what, where, which way.
## Content, not code (architecture rule 2): new pieces are new entries in a MarketLayout.

enum Kind { DECORATION, BENCH, RAILING, LANTERN, GATE, TREE }

@export var model: PackedScene
@export var kind: Kind = Kind.DECORATION
@export var position: Vector3 = Vector3.ZERO
@export var yaw_degrees: float = 0.0


## The world transform of the piece.
func transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), position)
