class_name LanternStrings
extends Node3D
## Strings of paper lanterns over the market's streets while the market is open (D106: the owner's "real anime world,
## Japanese ancient town"; the lantern-lit evening of a festival street): along the streets the customers walk, a cord
## sags between poles of air with round chōchin hung on it, red and white by turns; lit at dusk and night like the
## town's other lanterns (the toon "__glow" look). They come up with a little pop when the market opens and go when it
## closes. A look only.

const HEIGHT: float = 3.1
const SAG: float = 0.35
const GAP: float = 1.5
const MAX_LANTERNS: int = 72
const MIN_LINK: float = 3.0

var market: MarketBase
var _built: bool = false


## Hangs the strings over the market's streets (its walk network's links), at most MAX_LANTERNS lanterns.
func build() -> void:
	if _built or market == null or market.layout == null:
		return
	_built = true
	var pts: PackedVector2Array = market.layout.walk_points
	var red := _mat("LanternRed__glow", Color(0.92, 0.36, 0.26))
	var white := _mat("LanternWhite__glow", Color(0.98, 0.92, 0.80))
	var cord := _mat("Cord", Color(0.30, 0.22, 0.16))
	var count: int = 0
	var used: Dictionary = {}
	var way: PackedVector2Array = GateLamps.way_in(market)  # (polish-03 #26: none along the way in: its own lanterns)
	for i: int in pts.size():
		if GateLamps.near(way, pts[i]):
			used[i] = true
	for i: int in pts.size():  # (a string from a street point to another 4–9 m away along the street: its middle on a path too)
		if count >= MAX_LANTERNS:
			break
		if used.has(i):
			continue
		var best: int = -1
		for j: int in pts.size():
			if j == i or used.has(j):
				continue
			var d: float = pts[i].distance_to(pts[j])
			if d < 4.0 or d > 9.0 or not _on_street(pts, (pts[i] + pts[j]) / 2.0) or GateLamps.near(way, (pts[i] + pts[j]) / 2.0) or GateLamps.near(way, pts[j]):
				continue
			if best < 0 or absf(d - 6.5) < absf(pts[i].distance_to(pts[best]) - 6.5):
				best = j
		if best < 0:
			continue
		used[i] = true
		used[best] = true
		count += _hang(pts[i], pts[best], red, white, cord, count)
	market.set_glows(self, ToonMaterials.apply(self))  # (the lantern light pool: RichLight)
	scale = Vector3(1, 0.01, 1)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(self, ^"scale", Vector3.ONE, 0.6)


## Is this spot on a street (near one of its points)?
static func _on_street(pts: PackedVector2Array, at: Vector2) -> bool:
	for p: Vector2 in pts:
		if p.distance_to(at) < 1.6:
			return true
	return false


## One string from a to b with its lanterns; how many were hung.
func _hang(a: Vector2, b: Vector2, red: Material, white: Material, cord: Material, count: int) -> int:
	var n: int = maxi(2, int(a.distance_to(b) / GAP))
	var prev := Vector3(a.x, HEIGHT, a.y)
	for k: int in range(1, n + 1):
		var t: float = float(k) / float(n + 1)
		var at := Vector3(lerpf(a.x, b.x, t), HEIGHT - SAG * 4.0 * t * (1.0 - t), lerpf(a.y, b.y, t))
		_segment(prev, at, cord)
		prev = at
		var lantern := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = 0.17
		shape.height = 0.4
		shape.radial_segments = 10
		shape.rings = 6
		shape.material = red if (k + count) % 2 == 0 else white
		lantern.mesh = shape
		lantern.position = at + Vector3(0, -0.24, 0)
		lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lantern)
	_segment(prev, Vector3(b.x, HEIGHT, b.y), cord)
	return n


## The strings come down (the market closed).
func take_down() -> void:
	var tween := create_tween()
	tween.tween_property(self, ^"scale", Vector3(1, 0.01, 1), 0.35)
	tween.tween_callback(queue_free)


func _segment(from: Vector3, to: Vector3, mat: Material) -> void:
	var length: float = from.distance_to(to)
	if length < 0.01:
		return
	var seg := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.02, 0.02, length)
	box.material = mat
	seg.mesh = box
	seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seg)
	seg.position = (from + to) / 2.0
	seg.look_at_from_position(seg.position, to, Vector3.UP)


static func _mat(name: String, colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = colour
	return m
