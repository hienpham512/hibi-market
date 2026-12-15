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
			(place.piece_nodes[i] as Node3D).visible = done
		else:
			(place.piece_nodes[i] as Node3D).visible = done or not shown.has(area)


## Whether a gathering spot is out (its area cleared).
static func spot_out(state: GameState, at: Vector3) -> bool:
	var area: int = MountainClear.area_at(Vector2(at.x, at.z))
	return area < 0 or MountainClear.area_done(state, area)


func hit(point: Vector3) -> Array:
	var best: Array = []
	var best_d: float = REACH
	for key: Variant in _nodes:
		var n := _nodes[key] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var k: String = String(key)
		var reach: float = REACH * (1.6 if k.begins_with("o:") and n.scale.x > 1.0 else 1.0)
		var d: float = Vector2(n.global_position.x - point.x, n.global_position.z - point.z).length()
		if d < minf(best_d, reach):
			best_d = d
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


## While held: the ring over the object (its swings, as a share), and a little shake.
func show_progress(area: int, index: int, frac: float) -> void:
	var key: String = "o:%d:%d" % [area, index]
	var n: Node3D = _nodes.get(key) as Node3D
	if n == null or not is_instance_valid(n):
		hide_progress()
		return
	if _ring == null or not is_instance_valid(_ring):
		_ring = Label3D.new()
		_ring.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_ring.font_size = 64
		_ring.pixel_size = 0.01
		_ring.outline_size = 12
		_ring.no_depth_test = true
		add_child(_ring)
	_ring.visible = true
	var filled: int = clampi(int(round(frac * 10.0)), 0, 10)
	_ring.text = "●".repeat(filled) + "○".repeat(10 - filled) + "\n%d%%" % int(frac * 100.0)
	_ring.modulate = Color(1.0, 0.85, 0.5).lerp(Color(0.6, 1.0, 0.6), frac)
	_ring.position = n.position + Vector3(0, 3.2 * maxf(n.scale.y, 0.8), 0)
	_shake_key = key
	_shake_t = 0.12


func hide_progress() -> void:
	if _ring != null and is_instance_valid(_ring):
		_ring.visible = false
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
