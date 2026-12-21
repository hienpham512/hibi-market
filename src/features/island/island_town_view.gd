class_name IslandTownView
extends Node3D
## D1378: Hoshimi-jima's town in the world, a view only (IslandTown decides): its shops where they stand (each when
## it opens), the tourists' wish board by the quay, the tourists themselves strolling the streets with their cameras
## (more with the island's renown; by day, and into the night on a fireworks night), and on a fireworks night (and
## for good after the grand festival) the festival: lantern strings over the streets, food stalls on the beach,
## fireworks bursting over the bay. `hit(point)` tells what a click is on ("shop:<id>", "board").

const BOARD_AT: Vector3 = Vector3(-8.0, 46.0, 0.0)
const BOARD_MODEL: String = "res://assets/models/world/farm_order_board.glb"
const REACH: float = 3.6
## The tourists' cast (the mainland's townsfolk, on a trip), and where they stroll.
const CAST: Array[String] = ["c02_kenta", "c03_mio", "c04_fumi", "c06_yui", "c07_sota", "c09_kaito", "c10_sakura",
	"c11_ren", "c13_akane", "c14_shun", "c16_haru", "c18_nao", "c19_midori", "c21_emi", "c23_asa", "c24_yoshi"]
const STROLL: Array[Vector2] = [Vector2(0, 49), Vector2(-6, 49), Vector2(6, 49), Vector2(0, 40), Vector2(0, 31),
	Vector2(-3, 26), Vector2(3, 26), Vector2(8, 24.8), Vector2(15, 24.8), Vector2(9, 28.2), Vector2(-8, 24.8),
	Vector2(-20, 25.8), Vector2(-23, 28), Vector2(-12, 28.8), Vector2(0, 14), Vector2(1, 2), Vector2(4, -14),
	Vector2(14, -14), Vector2(16, -30), Vector2(-14, 49), Vector2(14, 49)]
## The festival: [model, x, z, yaw].
const FESTIVAL: Array = [["stall_takoyaki_lv2", -7.0, 54.2, 180.0], ["stall_goldfish_lv2", 7.0, 54.2, 180.0],
	["stall_masks_lv2", -24.5, 49.0, 90.0], ["lantern_string_a", -0.9, 33.5, 0.0], ["lantern_string_a", -0.9, 38.5, 0.0],
	["lantern_string_a", -0.9, 43.5, 0.0], ["lantern_string_a", -12.0, 25.8, 90.0], ["lantern_string_a", 12.0, 25.8, 90.0],
	["lantern_string_a", -0.9, 12.0, 0.0]]
const FIREWORKS_OVER: Vector3 = Vector3(0.0, 15.0, 70.0)

var place: PlaceBase
var game: GameState
var _shops: Dictionary = {}       # shop id -> Node3D
var _board: Node3D
var _tourists: Array[MarketCharacter] = []
var _festival: Node3D
var _rng := RandomNumberGenerator.new()
var _walk_t: float = 0.0
var _sync_t: float = 0.0
var _firework_in: float = 1.0
var _fireworks_on: bool = false
var grand_show: float = 0.0       # (seconds of the grand festival's great show left: fireworks without pause)


func _ready() -> void:
	_rng.randomize()


func _ground(x: float, z: float) -> float:
	return place.terrain.height(x, z) if place != null and place.terrain != null else 0.0


func _put(path: String, x: float, z: float, yaw: float, tip: String = "") -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.position = Vector3(x, _ground(x, z), z)
	n.rotation_degrees.y = yaw
	if not tip.is_empty():
		n.set_meta(&"tooltip", tip)
	add_child(n)
	ToonMaterials.apply(n)
	return n


func sync() -> void:
	if game == null or place == null:
		return
	for d: IslandShopData in IslandTown.shops():
		var sid: String = String(d.id)
		var open: bool = IslandTown.shop_open(game, sid)
		if open and not _shops.has(sid):
			var n: Node3D = _put(d.model, d.spot.x, d.spot.y, d.spot.z, tr(d.display_name))
			if n != null:
				_shops[sid] = n
		elif not open and _shops.has(sid):
			(_shops[sid] as Node3D).queue_free()
			_shops.erase(sid)
	if IslandTown.is_open(game) and _board == null:
		_board = _put(BOARD_MODEL, BOARD_AT.x, BOARD_AT.y, BOARD_AT.z, tr("Tourists' wishes"))
	_sync_tourists()
	_sync_festival()


func festival_on() -> bool:
	return game != null and (IslandTown.hanabi_night(game, game.now()) or IslandTown.festival_done(game) or grand_show > 0.0)


func _sync_festival() -> void:
	var on: bool = festival_on()
	if on and _festival == null:
		_festival = Node3D.new()
		_festival.name = "Festival"
		add_child(_festival)
		for f: Array in FESTIVAL:
			var path: String = "res://assets/models/world/%s.glb" % String(f[0])
			if not ResourceLoader.exists(path):
				continue
			var n: Node3D = (load(path) as PackedScene).instantiate()
			n.position = Vector3(float(f[1]), _ground(float(f[1]), float(f[2])), float(f[2]))
			n.rotation_degrees.y = float(f[3])
			_festival.add_child(n)
			ToonMaterials.apply(n)
	elif not on and _festival != null:
		_festival.queue_free()
		_festival = null
	_fireworks_on = game != null and (IslandTown.hanabi_night(game, game.now()) or grand_show > 0.0)


func _want_tourists() -> int:
	if game == null or not IslandTown.is_open(game):
		return 0
	return clampi(2 + IslandTown.renown(game) * 2 + (4 if festival_on() else 0), 0, 14)


func _sync_tourists() -> void:
	var want: int = _want_tourists()
	while _tourists.size() > want:
		var c: MarketCharacter = _tourists.pop_back()
		if is_instance_valid(c):
			c.queue_free()
	while _tourists.size() < want:
		var id: String = CAST[_rng.randi_range(0, CAST.size() - 1)]
		var path: String = "res://data/characters/%s.tres" % id
		var data := load(path) as CastCharacterData if ResourceLoader.exists(path) else null
		if data == null or data.model == null:
			break
		var c := MarketCharacter.new()
		c.name = "Tourist_%d" % _tourists.size()
		c.model_scene = data.model
		c.colour_texture = data.colour_texture
		c.lighting = place.lighting
		c.walk_speed = data.walk_speed_m_s * 0.85  # (on holiday: no hurry)
		c.pause_seconds = 5.0
		c.still_face = data.still_face
		c.shadow_size = 0.42 * data.height_m
		var p: Vector2 = STROLL[_rng.randi_range(0, STROLL.size() - 1)] + Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.0, 1.0))
		c.position = Vector3(p.x, _ground(p.x, p.y), p.y)
		c.set_meta(&"tooltip", tr("A tourist"))
		add_child(c)
		TouristLook.dress(c)
		_tourists.append(c)


func _process(delta: float) -> void:
	if game == null or place == null:
		return
	_sync_t -= delta
	if _sync_t <= 0.0:
		_sync_t = 5.0
		sync()
	if grand_show > 0.0:
		grand_show -= delta
	var night: bool = place.is_night()
	var show: bool = not night or festival_on()
	for c: MarketCharacter in _tourists:  # (by day; at night only on a festival)
		if is_instance_valid(c):
			c.visible = show
	_walk_t -= delta
	if _walk_t <= 0.0:
		_walk_t = 2.5
		for c: MarketCharacter in _tourists:
			if not is_instance_valid(c) or _rng.randf() > 0.3:
				continue
			var to: Vector2 = STROLL[_rng.randi_range(0, STROLL.size() - 1)] + Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.0, 1.0))
			c.walk(PackedVector3Array([Vector3(to.x, 0.0, to.y)]))
	if _fireworks_on and (night or grand_show > 0.0):
		_firework_in -= delta
		if _firework_in <= 0.0:
			_firework_in = _rng.randf_range(0.3, 0.9) if grand_show > 0.0 else _rng.randf_range(1.6, 4.0)
			_firework(FIREWORKS_OVER + Vector3(_rng.randf_range(-22, 22), _rng.randf_range(-4, 8), _rng.randf_range(-8, 8)))


## What a click on the ground is on ("" none): a shop ("shop:<id>") or the wish board ("board").
func hit(point: Vector3) -> String:
	for sid: Variant in _shops:
		var n := _shops[sid] as Node3D
		if is_instance_valid(n) and Vector2(point.x - n.position.x, point.z - n.position.z).length() < REACH:
			return "shop:" + String(sid)
	if _board != null and Vector2(point.x - BOARD_AT.x, point.z - BOARD_AT.y).length() < 2.4:
		return "board"
	return ""


func node_of(key: String) -> Node3D:
	if key == "board":
		return _board
	return _shops.get(key.trim_prefix("shop:")) as Node3D


# --- fireworks over the bay (the market's harbour ones, bigger and more) ----------------------------------------------

func _firework(at: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.amount = 140
	p.lifetime = 2.2
	p.explosiveness = 1.0
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 8.0
	pm.initial_velocity_max = 11.0
	pm.gravity = Vector3(0, -2.5, 0)
	pm.damping_min = 1.5
	pm.damping_max = 2.5
	var hue: float = _rng.randf()
	var ramp := Gradient.new()
	ramp.set_color(0, Color.from_hsv(hue, 0.55, 1.0))
	ramp.set_color(1, Color.from_hsv(fposmod(hue + 0.08, 1.0), 0.8, 1.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.45)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = qm
	p.draw_pass_1 = q
	p.position = at
	add_child(p)
	p.emitting = true
	var light := OmniLight3D.new()
	light.light_color = Color.from_hsv(hue, 0.5, 1.0)
	light.light_energy = 4.0
	light.omni_range = 45.0
	p.add_child(light)
	light.create_tween().tween_property(light, ^"light_energy", 0.0, 1.4)
	get_tree().create_timer(p.lifetime + 0.5).timeout.connect(p.queue_free)
