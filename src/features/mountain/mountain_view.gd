class_name MountainView
extends Node3D
## D772: the mountain's clearing as it stands (MountainClear): the objects covering each open area and the areas beside
## them (the rest of the mountain keeps its own scenery, for the Mac's sake), a closed area's sign (a permit to open
## it), the area's chest once the thing hiding it is cleared, its rare animal once half is cleared, and the old gathering
## spots only where an area is cleared. While the player holds on an object, a ring over it fills with its swings and
## it shakes. `hit(point)` says what is under a click: ["object", area, index], ["chest", area], ["animal", area],
## ["sign", area] or [].

const REACH: float = 1.8
const SIGN_MODEL: String = "res://assets/models/world/farm_signpost.glb"
## D797 (the owner: "on the mountain I can't tell which area is open and which isn't: add fences or something"): a bamboo
## fence along every edge between an open area and a closed one.
const FENCE_MODEL: String = "res://assets/models/world/fence_bamboo_a.glb"
const FENCE_STEP: float = 2.1
const FINDS_DIR: String = "res://data/mountain/finds/"
const KIND_NAMES: Dictionary = {"big_tree": "Big tree", "tree": "Tree", "rock": "Rock", "bush": "Bush", "bees": "Wild bees",
	"cave": "Cave", "pond": "Wild pond"}
const _WORDS_KINDS: Array = ["Big tree", "Tree", "Rock", "Bush", "Wild bees", "Cave", "Wild pond"]  # i18n

var place: PlaceBase
var game: GameState
var _nodes: Dictionary = {}     # "o:a:i", "c:a", "n:a", "s:a" -> Node3D
var _ring: Label3D
var _shake_key: String = ""
var _shake_t: float = 0.0


func _area_of_node(key: String) -> int:
	return int(key.get_slice(":", 1))


func sync() -> void:
	var want: Dictionary = {}
	var shown: Array[int] = []
	for a: Variant in game.mountain.get("open", [MountainClear.FIRST]):
		if not shown.has(int(a)):
			shown.append(int(a))
		for n: int in MountainClear.neighbours(int(a)):
			if not shown.has(n):
				shown.append(n)
	for area: int in shown:
		for o: Dictionary in MountainClear.objects(area):
			if not MountainClear.is_cleared(game, area, int(o.i)):
				want["o:%d:%d" % [area, int(o.i)]] = o
		if MountainClear.chest_shown(game, area):
			want["c:%d" % area] = {"pos": (MountainClear.objects(area)[MountainClear.chest_under(area)] as Dictionary).pos}
		if MountainClear.animal_out(game, area):
			want["n:%d" % area] = {"pos": MountainClear.area_rect(area).get_center() + Vector2(2.5, 1.5)}
	for area: int in MountainClear.openable(game):
		want["s:%d" % area] = {"pos": _sign_spot(area)}
	for a2: Variant in game.mountain.get("open", [MountainClear.FIRST]):  # (D797: the fences round what is open)
		for n2: int in MountainClear.neighbours(int(a2)):
			if not MountainClear.is_open(game, n2):
				want["e:%d:%d" % [int(a2), n2]] = {"pos": Vector2.ZERO}
	for key: Variant in _nodes.keys():
		if not want.has(key):
			var gone: Node3D = _nodes[key]
			if is_instance_valid(gone):
				if String(key).begins_with("o:"):
					_poof(gone)
				else:
					gone.queue_free()
			_nodes.erase(key)
	for key: Variant in want:
		if _nodes.has(key):
			continue
		var e: Dictionary = want[key]
		if String(key).begins_with("e:"):
			var fence: Node3D = _fence(int(String(key).get_slice(":", 1)), int(String(key).get_slice(":", 2)))
			if fence != null:
				add_child(fence)
				_nodes[key] = fence
			continue
		var n: Node3D = _make(String(key), e)
		if n == null:
			continue
		add_child(n)
		var p: Vector2 = e.pos
		n.position = Vector3(p.x, place.terrain.height(p.x, p.y) if place.terrain != null else 0.0, p.y)
		if e.has("yaw"):
			n.rotation_degrees.y = float(e.yaw)
		_nodes[key] = n
	_gather_spots()


func _make(key: String, e: Dictionary) -> Node3D:
	match key[0]:
		"o":
			var scene := load(String(e.model)) as PackedScene
			if scene == null:
				return null
			var n: Node3D = scene.instantiate()
			ToonMaterials.apply(n)
			MeshMerge.merge(n, true, false)  # (D958: a tree's or rock's parts, one mesh a material: ~2,500 pieces on the mountain)
			n.scale = Vector3.ONE * float(e.scale)
			var spec: Dictionary = MountainClear.KINDS[String(e.kind)]
			var tool: FarmItemData = game.farm_item_types.get(StringName(String(spec.tool))) as FarmItemData
			n.set_meta(&"tooltip", "%s  ·  %s" % [tr(String(KIND_NAMES.get(String(e.kind), "Tree"))), tr(tool.display_name) if tool != null else ""])
			return n
		"c":
			var wv := WildsView.new()
			var chest: Node3D = wv._chest()
			wv.free()
			chest.set_meta(&"tooltip", tr("A hidden chest"))
			return chest
		"n":
			var animal: String = MountainClear.ANIMALS[_area_of_node(key)]
			var find := load(FINDS_DIR + animal + ".tres") as ForestFindData
			var scene2 := load(find.model) as PackedScene if find != null and not find.model.is_empty() else null
			if scene2 == null:
				return null
			var a: Node3D = scene2.instantiate()
			ToonMaterials.apply(a)
			a.set_meta(&"tooltip", tr(find.display_name) + "  ·  " + tr("Bug net"))
			return a
		"s":
			var scene3 := load(SIGN_MODEL) as PackedScene
			if scene3 == null:
				return null
			var s: Node3D = scene3.instantiate()
			ToonMaterials.apply(s)
			MeshMerge.merge(s, true)  # (D958)
			var l := Label3D.new()
			l.text = tr("Mountain permit")
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.font_size = 56
			l.pixel_size = 0.014  # (D773: readable from the camera, not shouting)
			l.outline_size = 18
			l.outline_modulate = Color(0.1, 0.07, 0.05)
			l.modulate = Color("ffd27a")
			l.position = Vector3(0, 2.8, 0)
			s.add_child(l)
			s.set_meta(&"tooltip", tr("Open this area"))
			return s
	return null


## D797: the bamboo fence along the edge between open `a` and closed `b`, a piece every FENCE_STEP, on the ground.
func _fence(a: int, b: int) -> Node3D:
	var scene := load(FENCE_MODEL) as PackedScene
	if scene == null:
		return null
	var ra: Rect2 = MountainClear.area_rect(a)
	var rb: Rect2 = MountainClear.area_rect(b)
	var from: Vector2
	var to: Vector2
	if is_equal_approx(ra.end.x, rb.position.x) or is_equal_approx(rb.end.x, ra.position.x):  # (side by side: a line along z)
		var x: float = ra.end.x if is_equal_approx(ra.end.x, rb.position.x) else ra.position.x
		from = Vector2(x, ra.position.y)
		to = Vector2(x, ra.end.y)
	else:  # (one above the other: a line along x)
		var z: float = ra.end.y if is_equal_approx(ra.end.y, rb.position.y) else ra.position.y
		from = Vector2(ra.position.x, z)
		to = Vector2(ra.end.x, z)
	var holder := Node3D.new()
	holder.name = "Fence_%d_%d" % [a, b]
	var along: Vector2 = (to - from).normalized()
	var yaw: float = -atan2(along.y, along.x)
	var count: int = int(from.distance_to(to) / FENCE_STEP)
	for k: int in count:
		var p: Vector2 = from + along * (k + 0.5) * FENCE_STEP
		var piece: Node3D = scene.instantiate()
		ToonMaterials.apply(piece)
		piece.position = Vector3(p.x, place.terrain.height(p.x, p.y) if place.terrain != null else 0.0, p.y)
		piece.rotation.y = yaw
		holder.add_child(piece)
	MeshMerge.merge(holder, true)  # (D958: the whole fence line one mesh a material)
	holder.set_meta(&"tooltip", tr("Beyond: a closed area (a Mountain permit opens it)"))
	return holder


## A closed area's sign: on its side toward a cleared area.
func _sign_spot(area: int) -> Vector2:
	var r: Rect2 = MountainClear.area_rect(area)
	for n: int in MountainClear.neighbours(area):
		if MountainClear.is_open(game, n) and MountainClear.area_done(game, n):
			var toward: Vector2 = (MountainClear.area_rect(n).get_center() - r.get_center()).normalized()
			return r.get_center() + toward * (minf(r.size.x, r.size.y) * 0.5 - 1.5)
	return r.get_center()


## The mountain's own gathering spots (they grow back) show only where an area is cleared (or outside the areas); its
## natural scenery (rocks, trees, grass) gives way to the objects of an area shown and not cleared yet, and comes back
## once it is. Its paths, signs, lanterns and shrine always stay.
func _gather_spots() -> void:
	if place == null or place.layout == null:
		return
	var shown: Array[int] = []
	for a: Variant in game.mountain.get("open", [MountainClear.FIRST]):
		shown.append(int(a))
		for n: int in MountainClear.neighbours(int(a)):
			shown.append(n)
	for i: int in place.layout.pieces.size():
		var piece: PlacePiece = place.layout.pieces[i]
		if i >= place.piece_nodes.size() or place.piece_nodes[i] == null or MountainClear.is_man_made(piece):
			continue
		var area: int = MountainClear.area_at(Vector2(piece.position.x, piece.position.z))
		var done: bool = area < 0 or MountainClear.area_done(game, area)
		if piece.kind == PlacePiece.Kind.GATHER:
			# D1341 (the owner: "when I interact with anything on the mountain, the animal blinks"): shown only when its
			# area is done AND it is there now, as the game's own refresh (_show_orchard) shows it: this showed a caught
			# animal (still growing back) at every interaction, and the game hid it again a moment later. A bug's tree
			# stays (only the bug goes); one vanishing is left to its tween.
			var node: Node3D = place.piece_nodes[i]
			if node.has_meta(&"vanishing") or MarketRules.group_of(piece) in ["animal", "serow"]:
				continue  # (D1341: an animal's showing is the game's alone (_show_orchard): it lives in an open area)
			var away: bool = MarketRules.gather_left(game, "gather:mountain:%d" % i) > 0 \
				and MarketRules.group_of(piece) != "critter"
			node.visible = done and not away
		else:
			(place.piece_nodes[i] as Node3D).visible = done or not shown.has(area)


## Whether a gathering spot is out (its area cleared).
static func spot_out(state: GameState, at: Vector3) -> bool:
	var area: int = MountainClear.area_at(Vector2(at.x, at.z))
	return area < 0 or MountainClear.area_done(state, area)


## D1344: what the mouse's ray meets first among the objects, signs, chests and the area's animal, by their own
## shapes: [what, area, index, distance], or [] if none (then `hit` by the ground point is the fallback).
var last_key: String = ""  # (D1344: the node's key of the last hit, for its glow)


func hit_ray(from: Vector3, dir: Vector3) -> Array:
	var best: Array = []
	var best_d: float = INF
	last_key = ""
	for key: Variant in _nodes:
		var n := _nodes[key] as Node3D
		var k: String = String(key)
		if n == null or not is_instance_valid(n) or k.begins_with("e:"):
			continue
		var d: float = RayPick.distance(n, from, dir)
		if d < best_d:
			best_d = d
			last_key = k
			match k[0]:
				"o":
					best = ["object", int(k.get_slice(":", 1)), int(k.get_slice(":", 2))]
				"c":
					best = ["chest", _area_of_node(k)]
				"n":
					best = ["animal", _area_of_node(k)]
				"s":
					best = ["sign", _area_of_node(k)]
	if not best.is_empty():
		best.append(best_d)
	return best


func hit(point: Vector3) -> Array:
	var best: Array = []
	var best_d: float = REACH
	last_key = ""
	for key: Variant in _nodes:
		var n := _nodes[key] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var k: String = String(key)
		if k.begins_with("e:"):
			continue  # (a fence: nothing to click)
		var reach: float = REACH * (1.6 if k.begins_with("o:") and n.scale.x > 1.0 else 1.0)
		var d: float = Vector2(n.global_position.x - point.x, n.global_position.z - point.z).length()
		if d < minf(best_d, reach):
			best_d = d
			last_key = k
			match k[0]:
				"o":
					best = ["object", int(k.get_slice(":", 1)), int(k.get_slice(":", 2))]
				"c":
					best = ["chest", _area_of_node(k)]
				"n":
					best = ["animal", _area_of_node(k)]
				"s":
					best = ["sign", _area_of_node(k)]
	return best


func node_of(key: String) -> Node3D:
	return _nodes.get(key) as Node3D


## While held: a ring over the object filling with its swings (drawn: a dark track, a gold arc turning green as it
## fills, the percent in the middle), and a little shake.
const RING_PX: int = 96
var _ring_sprite: Sprite3D
var _ring_pct: int = -1


func show_progress(area: int, index: int, frac: float, shake: bool = true) -> void:
	var key: String = "o:%d:%d" % [area, index]
	var n: Node3D = _nodes.get(key) as Node3D
	if n == null or not is_instance_valid(n):
		hide_progress()
		return
	if _ring_sprite == null or not is_instance_valid(_ring_sprite):
		_ring_sprite = Sprite3D.new()
		_ring_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_ring_sprite.no_depth_test = true
		_ring_sprite.fixed_size = true
		_ring_sprite.pixel_size = 0.0011
		_ring_sprite.render_priority = 10
		add_child(_ring_sprite)
		_ring = Label3D.new()
		_ring.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_ring.no_depth_test = true
		_ring.fixed_size = true
		_ring.pixel_size = 0.0011
		_ring.font_size = 26
		_ring.outline_size = 8
		_ring.render_priority = 11
		_ring.outline_render_priority = 10
		add_child(_ring)
	var pct: int = clampi(int(frac * 100.0), 0, 100)
	if pct != _ring_pct:
		_ring_pct = pct
		_ring_sprite.texture = _ring_texture(frac)
		_ring.text = "%d%%" % pct
	var above: Vector3 = n.position + Vector3(0, 3.2 * maxf(n.scale.y, 0.8), 0)
	_ring_sprite.position = above
	_ring.position = above
	_ring_sprite.visible = true
	_ring.visible = true
	if shake:  # (D1073: hovered, the ring shows and the object stays still; only working it shakes it)
		_shake_key = key
		_shake_t = 0.12


static func _ring_texture(frac: float) -> ImageTexture:
	var img := Image.create(RING_PX, RING_PX, false, Image.FORMAT_RGBA8)
	var c: float = RING_PX * 0.5
	var outer: float = c - 2.0
	var inner: float = outer - 11.0
	var fill: Color = Color(1.0, 0.82, 0.48).lerp(Color(0.56, 0.86, 0.5), frac)
	for y: int in RING_PX:
		for x: int in RING_PX:
			var d := Vector2(x + 0.5 - c, y + 0.5 - c)
			var r: float = d.length()
			if r > outer + 1.0 or r < inner - 1.0:
				if r < inner - 1.0:
					img.set_pixel(x, y, Color(0.06, 0.05, 0.1, 0.55))  # (a dark disc behind the number)
				continue
			var edge: float = clampf(minf(outer + 1.0 - r, r - inner + 1.0), 0.0, 1.0)  # (soft edges)
			var a: float = fposmod(atan2(d.x, -d.y), TAU) / TAU  # (from the top, clockwise)
			var col: Color = fill if a <= frac else Color(0.1, 0.08, 0.14, 0.75)
			col.a *= edge
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func hide_progress() -> void:
	if _ring != null and is_instance_valid(_ring):
		_ring.visible = false
	if _ring_sprite != null and is_instance_valid(_ring_sprite):
		_ring_sprite.visible = false
	_ring_pct = -1
	_shake_key = ""


func _process(delta: float) -> void:
	if _shake_key.is_empty():
		return
	var n: Node3D = _nodes.get(_shake_key) as Node3D
	if n == null or not is_instance_valid(n):
		return
	_shake_t -= delta
	n.rotation.z = sin(Time.get_ticks_msec() * 0.06) * 0.025 if _shake_t > 0.0 else 0.0


## A cleared object: it sinks and fades away, with a puff of dust.
func _poof(n: Node3D) -> void:
	var t := n.create_tween()
	t.set_parallel(true)
	t.tween_property(n, "scale", n.scale * 0.2, 0.45).set_ease(Tween.EASE_IN)
	t.tween_property(n, "position:y", n.position.y - 0.6, 0.45)
	t.chain().tween_callback(n.queue_free)
