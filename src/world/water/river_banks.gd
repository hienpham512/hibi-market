class_name RiverBanks
extends Node3D
## Polish-02 #37 (the owner: "the river looks AI-generated: straight channel, smooth plastic banks. Make it natural:
## irregular banks with rocks, pebbles, reeds and grass at the edge"): walks along every river of the place's terrain,
## finds the real shoreline on each side (where the carved land meets the water: it wanders with the terrain's bank
## noise) and dresses it: pebbles at the waterline, stones and the odd boulder, reed clumps in the shallows, weeds and
## grass on the bank. Fixed seed (the same banks every time); built once, merged per 40 m tile into a few meshes
## (MeshMerge: one draw call per material and tile, still culled by tile).

const STONE: String = "res://assets/models/world/lawn_stone_a.glb"
const ROCKS: String = "res://assets/models/world/nature_rocks_a.glb"
const REEDS: String = "res://assets/models/world/lawn_reeds_a.glb"
const WEEDS: Array[String] = ["res://assets/models/world/weed_clump_a.glb", "res://assets/models/world/weed_clump_b.glb"]
const STEP: float = 2.2
const TILE: float = 40.0

var terrain: WorldTerrain
var water_level: float = -0.75
## Places where nothing is laid (the stone quay, the bridges' feet): world rects.
var keep_clear: Array[Rect2] = []
var _tiles: Dictionary = {}  # Vector2i -> Node3D
var _scenes: Dictionary = {}


func build() -> void:
	if terrain == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 37
	for i: int in terrain.rivers.size():
		var line: PackedVector2Array = terrain.rivers[i]
		var w: float = terrain.river_widths[i] if i < terrain.river_widths.size() else 6.0
		for k: int in line.size() - 1:
			var a: Vector2 = line[k]
			var b: Vector2 = line[k + 1]
			var seg: float = a.distance_to(b)
			var dir: Vector2 = (b - a) / maxf(seg, 0.001)
			var normal := Vector2(-dir.y, dir.x)
			var n: int = maxi(1, int(seg / STEP))
			for s: int in n:
				await BuildBudget.pause()  # (D462: while loading, the screen keeps its frames)
				var p: Vector2 = a + dir * seg * (float(s) + rng.randf()) / float(n)
				for side: float in [-1.0, 1.0]:
					var shore: Vector2 = _shoreline(p, normal * side, w * 1.8)
					if shore != Vector2.INF and not _cleared(shore):
						_dress(shore, normal * side, rng)
	for tile: Node3D in _tiles.values():
		MeshMerge.merge(tile)
		await BuildBudget.pause()


## Where the land comes up out of the water going out from the river's middle (INF if not found).
func _shoreline(from: Vector2, out: Vector2, reach: float) -> Vector2:
	var d: float = 0.0
	while d < reach:
		var q: Vector2 = from + out * d
		if terrain.height(q.x, q.y) >= water_level:
			return q
		d += 0.25
	return Vector2.INF


func _cleared(p: Vector2) -> bool:
	for r: Rect2 in keep_clear:
		if r.has_point(p):
			return true
	return false


func _dress(shore: Vector2, out: Vector2, rng: RandomNumberGenerator) -> void:
	for k: int in 2 + rng.randi() % 2:  # (pebbles at the waterline, half in the water)
		var q: Vector2 = shore + out * rng.randf_range(-0.9, 0.3) + Vector2(out.y, -out.x) * rng.randf_range(-1.0, 1.0)
		_put(STONE, q, rng.randf_range(0.18, 0.42), rng, -0.04)
	var roll: float = rng.randf()
	if roll < 0.18:  # (a stone on the bank)
		_put(STONE, shore + out * rng.randf_range(-0.2, 0.6), rng.randf_range(0.7, 1.4), rng, -0.08)
	elif roll < 0.23:  # (now and then a boulder at the edge)
		_put(ROCKS, shore + out * rng.randf_range(-0.6, 0.2), rng.randf_range(0.35, 0.6), rng, -0.15)
	if rng.randf() < 0.32:  # (reeds standing in the shallows)
		_put(REEDS, shore - out * rng.randf_range(0.4, 1.3), rng.randf_range(0.8, 1.3), rng, 0.0, water_level)
	if rng.randf() < 0.26:  # (weeds and grass along the top of the bank)
		_put(WEEDS[rng.randi() % WEEDS.size()], shore + out * rng.randf_range(0.5, 1.4), rng.randf_range(0.7, 1.2), rng, -0.02)


func _put(path: String, at: Vector2, s: float, rng: RandomNumberGenerator, sink: float, floor_y: float = -INF) -> void:
	if not _scenes.has(path):
		_scenes[path] = load(path) as PackedScene
	var scene: PackedScene = _scenes[path]
	if scene == null:
		return
	var y: float = maxf(terrain.height(at.x, at.y), floor_y) + sink * s
	var key := Vector2i(floori(at.x / TILE), floori(at.y / TILE))
	var tile: Node3D = _tiles.get(key) as Node3D
	if tile == null:
		tile = Node3D.new()
		tile.name = "Banks_%d_%d" % [key.x, key.y]
		add_child(tile)
		_tiles[key] = tile
	var n: Node3D = scene.instantiate()
	tile.add_child(n)
	n.position = Vector3(at.x, y, at.y)
	n.rotation.y = rng.randf() * TAU
	n.scale = Vector3(s * rng.randf_range(0.85, 1.2), s * rng.randf_range(0.8, 1.15), s * rng.randf_range(0.85, 1.2))
	ToonMaterials.apply(n)
	# (flattened into the tile: its meshes become the tile's own children, so the tile merges into a few meshes)
	for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var xf: Transform3D = tile.global_transform.affine_inverse() * m.global_transform if m.is_inside_tree() else n.transform * m.transform
		m.get_parent().remove_child(m)
		tile.add_child(m)
		m.transform = xf
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if path == STONE else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	n.queue_free()
