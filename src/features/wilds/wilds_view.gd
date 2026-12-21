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
## D1344: the find the mouse's ray meets first by its own shape: [kind, key, distance], or [].
func hit_ray(from: Vector3, dir: Vector3) -> Array:
	var best: Array = []
	var best_d: float = INF
	for key: Variant in _nodes:
		var n := _nodes[key] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var d: float = RayPick.distance(n, from, dir)
		if d < best_d:
			best_d = d
			var k: String = String(key)
			best = ["chest", k] if k == "chest" else (["kodama", k] if k == "kodama" else (["dig", k] if k.begins_with("d") else ["forage", k]))
	if not best.is_empty():
		best.append(best_d)
	return best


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
			var rattle: float = maxf(0.0, sin(_t * 0.7)) ** 8  # (now and then it rattles its head: kata kata)
			n.rotation.z = sin(_t * 30.0) * 0.12 * rattle
			var say := n.get_node_or_null("Say") as Label3D
			if say != null:
				say.text = tr(KODAMA_LINES[int(_t / 5.0) % KODAMA_LINES.size()])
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
	q.size = Vector2(0.9, 0.9)  # (D809, the owner's screenshot: a big pale ring on the grass read as a bug: smaller, fainter)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = SpiritEffects.soft_disc()
	m.albedo_color = Color(colour, 0.28)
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


## D702 (the owner: "do what you didn't fix too": the chest was boxes): an old travelling chest: a wooden body with its
## planks showing, a rounded lid, iron bands and corner plates, a brass lock plate, a red cord tied round it; a glint.
func _chest() -> Node3D:
	var root := Node3D.new()
	var wood := _m(Color(0.45, 0.28, 0.15), 0.9)
	var dark := _m(Color(0.32, 0.19, 0.1), 0.9)
	var iron := _m(Color(0.2, 0.19, 0.18), 0.5, 0.7)
	var brass := _m(Color(0.78, 0.6, 0.26), 0.35, 0.9)
	var cord := _m(Color(0.72, 0.14, 0.1), 0.8)
	var w: float = 0.8
	var d: float = 0.5
	var h: float = 0.42
	for k: int in 4:  # (the body in planks, a dark seam between them)
		_part(root, BoxMesh.new(), Vector3(w, h / 4.0 - 0.006, d), Vector3(0, h / 8.0 + k * h / 4.0, 0), wood if k % 2 == 0 else dark)
	var lid := CylinderMesh.new()  # (the rounded lid: a cylinder lying along the chest, half of it above the body)
	lid.top_radius = d * 0.5
	lid.bottom_radius = d * 0.5
	lid.height = w + 0.01
	lid.radial_segments = 20
	var lid_mi := _part(root, lid, Vector3.ONE, Vector3(0, h, 0), wood)
	lid_mi.rotation.z = PI * 0.5
	lid_mi.scale = Vector3(0.55, 1.0, 1.0)  # (its local X is the height once turned: a low rounded lid)
	for x: float in [-w * 0.32, w * 0.32]:  # (two iron bands, over the lid and down the sides)
		var band := CylinderMesh.new()
		band.top_radius = d * 0.5 + 0.012
		band.bottom_radius = d * 0.5 + 0.012
		band.height = 0.05
		var b_mi := _part(root, band, Vector3.ONE, Vector3(x, h, 0), iron)
		b_mi.rotation.z = PI * 0.5
		b_mi.scale = Vector3(0.56, 1.0, 1.0)
		_part(root, BoxMesh.new(), Vector3(0.05, h, d + 0.02), Vector3(x, h * 0.5, 0), iron)
	for cx: float in [-1.0, 1.0]:  # (corner plates)
		for cz: float in [-1.0, 1.0]:
			_part(root, BoxMesh.new(), Vector3(0.1, 0.1, 0.1), Vector3(cx * (w * 0.5 - 0.04), 0.06, cz * (d * 0.5 - 0.04)), iron)
	_part(root, BoxMesh.new(), Vector3(0.14, 0.16, 0.03), Vector3(0, h - 0.02, d * 0.5 + 0.01), brass)  # (the lock plate)
	var keyhole: MeshInstance3D = _part(root, CylinderMesh.new(), Vector3(0.05, 0.04, 0.05), Vector3(0, h - 0.06, d * 0.5 + 0.03), brass)
	keyhole.rotation.x = PI * 0.5
	_part(root, BoxMesh.new(), Vector3(w + 0.03, 0.03, 0.03), Vector3(0, h * 0.62, d * 0.5 + 0.005), cord)  # (the cord, tied)
	_part(root, BoxMesh.new(), Vector3(0.03, h * 0.62, 0.03), Vector3(w * 0.12, h * 0.31, d * 0.5 + 0.005), cord)
	for k: int in 2:  # (its tassels)
		_part(root, CylinderMesh.new(), Vector3(0.05, 0.14, 0.05), Vector3(w * 0.12 + 0.04 * (k * 2 - 1), h * 0.5, d * 0.5 + 0.03), cord)
	var g := _glint(Color(1.0, 0.85, 0.4), 2.4)
	g.position.y = 0.8
	root.add_child(g)
	root.add_child(_ring(Color(1.0, 0.85, 0.4)))
	root.scale = Vector3.ONE * 1.3
	return root


static func _m(c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _part(root: Node3D, mesh: PrimitiveMesh, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	if mesh is BoxMesh:
		(mesh as BoxMesh).size = size
	elif mesh is CylinderMesh and size != Vector3.ONE:
		(mesh as CylinderMesh).top_radius = size.x * 0.5
		(mesh as CylinderMesh).bottom_radius = size.x * 0.5
		(mesh as CylinderMesh).height = size.y
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	root.add_child(mi)
	return mi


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
	var say := Label3D.new()  # (D702: a few words over it, now and then)
	say.name = "Say"
	say.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	say.font = UiStyle.BODY_FONT
	say.font_size = 36
	say.pixel_size = 0.006
	say.outline_size = 12
	say.modulate = Color(0.92, 1.0, 0.94)
	say.outline_modulate = Color(0.08, 0.16, 0.1, 0.9)
	say.position = Vector3(0, 1.5, 0)
	say.text = tr(KODAMA_LINES[0])
	n.add_child(say)
	return n


const KODAMA_LINES: Array[String] = ["Kata kata…", "The forest is kind today.", "…?", "Have you come to visit the trees?"]  # i18n


## D702: the kodama, met: it bows, hops and fades away (its gift already given).
func farewell(key: String) -> void:
	var n := _nodes.get(key) as Node3D
	if n == null or not is_instance_valid(n):
		return
	_nodes.erase(key)
	var say := n.get_node_or_null("Say") as Label3D
	if say != null:
		say.text = tr("Thank you…")
	var t := n.create_tween()
	t.tween_property(n, "rotation:x", 0.45, 0.3)
	t.tween_property(n, "rotation:x", 0.0, 0.3)
	t.tween_property(n, "position:y", n.position.y + 0.6, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(n, "scale", Vector3.ONE * 0.05, 0.6).set_delay(0.15)
	t.tween_callback(n.queue_free)
