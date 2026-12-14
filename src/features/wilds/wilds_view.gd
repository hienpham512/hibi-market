class_name WildsView
extends Node3D
## D695: the day's wilds in a place (WildsRules): forage lying about (its picture on the ground, a soft glint, gold for a
## rare one), dig spots (a mound of earth that twitches now and then), the hidden chest (an iron-banded wooden box, a
## glint), the kodama (the tree spirit, bobbing). `hit(point)` says what is under a click: [kind, id] or [].

const KODAMA_MODEL: String = "res://assets/models/characters/y20_kodama/char_spirit_y20_kodama.glb"
const REACH: float = 1.6

var place_id: String = ""
var place: PlaceBase
var game: GameState
var _nodes: Dictionary = {}  # key ("f3", "d7", "chest", "kodama") -> Node3D
var _t: float = 0.0


func sync() -> void:
	var w: Dictionary = game.wilds
	var want: Dictionary = {}
	for e: Variant in w.get("forage", []):
		if String((e as Dictionary).place) == place_id:
			want[String(e.id)] = e
	for e: Variant in w.get("digs", []):
		if String((e as Dictionary).place) == place_id:
			want[String(e.id)] = e
	var c: Dictionary = w.get("chest", {})
	if not c.is_empty() and String(c.place) == place_id and not bool(c.get("opened", false)):
		want["chest"] = c
	var k: Dictionary = w.get("kodama", {})
	if not k.is_empty() and String(k.place) == place_id and not bool(k.get("met", false)):
		want["kodama"] = k
	for key: Variant in _nodes.keys():
		if not want.has(key):
			var n: Node = _nodes[key]
			if is_instance_valid(n):
				n.queue_free()
			_nodes.erase(key)
	for key: Variant in want:
		if _nodes.has(key):
			continue
		var e: Dictionary = want[key]
		var at := Vector3(float(e.x), place.terrain.height(float(e.x), float(e.z)) if place.terrain != null else 0.0, float(e.z))
		var n: Node3D
		match String(key)[0] if String(key) not in ["chest", "kodama"] else String(key):
			"f":
				n = _forage(String(e.item), bool(e.get("rare", false)))
			"d":
				n = _mound()
			"chest":
				n = _chest()
			"kodama":
				n = _kodama()
		if n == null:
			continue
		add_child(n)
		n.position = at
		n.rotation.y = float(hash(String(key)) % 628) / 100.0
		n.set_meta(&"tooltip", _tip(String(key), e))
		_nodes[key] = n


func _tip(key: String, e: Dictionary) -> String:
	if key == "chest":
		return tr("A hidden chest")
	if key == "kodama":
		return tr("A kodama, a tree spirit")
	if key.begins_with("d"):
		return tr("Something buried here (dig with a shovel)")
	var item: ItemData = game.items.get(StringName(String(e.item))) as ItemData
	return (tr(item.display_name) if item != null else "") + ("  ·  " + tr("Rare!") if bool(e.get("rare", false)) else "")


## What is under a click (on the ground's point): [kind ("forage", "dig", "chest", "kodama"), id] or [].
func hit(point: Vector3) -> Array:
	var best: Array = []
	var best_d: float = REACH
	for key: Variant in _nodes:
		var n := _nodes[key] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var d: float = Vector2(n.global_position.x - point.x, n.global_position.z - point.z).length()
		if d < best_d:
			best_d = d
			var k: String = String(key)
			best = ["chest", k] if k == "chest" else (["kodama", k] if k == "kodama" else (["dig", k] if k.begins_with("d") else ["forage", k]))
	return best


func node_of(key: String) -> Node3D:
	return _nodes.get(key) as Node3D


func _process(delta: float) -> void:
	_t += delta
	for key: Variant in _nodes:
		var n := _nodes[key] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var k: String = String(key)
		if k.begins_with("d"):  # (the mound twitches: something under it)
			var twitch: float = maxf(0.0, sin(_t * 2.0 + float(hash(k) % 10))) ** 12
			n.scale = Vector3(1.0 + 0.08 * twitch, 1.0 - 0.1 * twitch, 1.0 + 0.08 * twitch)
		elif k == "kodama":
			n.position.y = place.terrain.height(n.position.x, n.position.z) + 0.15 + sin(_t * 1.6) * 0.12 if place.terrain != null else n.position.y
		else:
			var glint := n.get_node_or_null("Glint") as Sprite3D
			if glint != null:
				glint.modulate.a = 0.35 + 0.35 * sin(_t * 3.0 + float(hash(k) % 7))


func _glint(colour: Color, size: float) -> Sprite3D:
	var g := Sprite3D.new()
	g.name = "Glint"
	g.texture = SpiritEffects.soft_disc()
	g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	g.modulate = Color(colour, 0.5)
	g.pixel_size = size / 64.0
	g.position.y = 0.35
	g.shaded = false
	return g


func _forage(item: String, rare: bool) -> Node3D:
	var root := Node3D.new()
	var pic := Sprite3D.new()
	pic.texture = Icons.best(item)
	pic.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	pic.pixel_size = 1.1 / maxf(1.0, float(pic.texture.get_width())) if pic.texture != null else 0.004
	pic.position.y = 0.6
	pic.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	root.add_child(pic)
	var g := _glint(Color(1.0, 0.82, 0.3) if rare else Color(1.0, 0.97, 0.8), 2.6 if rare else 1.9)
	g.position.y = 0.6
	root.add_child(g)
	root.add_child(_ring(Color(1.0, 0.82, 0.3) if rare else Color(1.0, 0.97, 0.85)))
	return root


## A soft ring of light on the ground round a find, so it reads from the camera up high.
func _ring(colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(1.6, 1.6)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = SpiritEffects.soft_disc()
	m.albedo_color = Color(colour, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mi.material_override = m
	mi.position.y = 0.05
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _mound() -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.55
	s.height = 0.42
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.3, 0.2)
	m.roughness = 1.0
	mi.material_override = m
	mi.position.y = 0.04
	root.add_child(mi)
	for k: int in 5:  # (clods round it)
		var c := MeshInstance3D.new()
		var b := SphereMesh.new()
		b.radius = 0.07
		b.height = 0.1
		c.mesh = b
		c.material_override = m
		var a: float = k * TAU / 5.0
		c.position = Vector3(cos(a) * 0.62, 0.02, sin(a) * 0.62)
		root.add_child(c)
	return root


func _chest() -> Node3D:
	var root := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.4, 0.25, 0.14)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.22, 0.2, 0.18)
	iron.metallic = 0.6
	for spec: Array in [[Vector3(0.7, 0.4, 0.45), Vector3(0, 0.2, 0), wood], [Vector3(0.72, 0.14, 0.47), Vector3(0, 0.47, 0), wood],
			[Vector3(0.06, 0.56, 0.48), Vector3(-0.24, 0.27, 0), iron], [Vector3(0.06, 0.56, 0.48), Vector3(0.24, 0.27, 0), iron],
			[Vector3(0.08, 0.12, 0.05), Vector3(0, 0.36, 0.24), iron]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = spec[0]
		mi.mesh = b
		mi.material_override = spec[2]
		mi.position = spec[1]
		root.add_child(mi)
	var g := _glint(Color(1.0, 0.85, 0.4), 2.4)
	g.position.y = 0.7
	root.add_child(g)
	root.add_child(_ring(Color(1.0, 0.85, 0.4)))
	root.scale = Vector3.ONE * 1.4
	return root


func _kodama() -> Node3D:
	var scene := load(KODAMA_MODEL) as PackedScene
	if scene == null:
		return null
	var n: Node3D = scene.instantiate()
	n.scale = Vector3.ONE * 0.8
	ToonMaterials.apply(n, false)
	var g := _glint(Color(0.85, 1.0, 0.9), 1.4)
	g.position.y = 0.6
	n.add_child(g)
	return n
