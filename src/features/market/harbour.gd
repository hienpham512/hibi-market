class_name Harbour
extends Node3D
## Polish-02 #35 (the owner: "add a port on the sea"): the market's port at the sea's edge of the port plot: a stone quay
## along the shore, two wooden jetties out to the berths where the cargo and trader ships tie up (their platforms at the
## end), the wholesaler's warehouse behind the quay, bollards, crates and barrels. Built once from the terrain (the
## shore is found, not assumed); `berths` tells the ships where to lie.

const W: String = "res://assets/models/world/"
const SEA_DIR: Vector2 = Vector2(0.6, 0.8)  # (toward the open sea, as the terrain's sea)
const JETTY_STEP: float = 8.0               # (one pier module's length)

var market: MarketBase
var berths: Dictionary = {}  # ship -> Vector3
var moorings: Array[Vector3] = []  # (small boats' places, alongside the jetties' platforms)


func build() -> void:
	var terrain: WorldTerrain = market.terrain
	if terrain == null:
		return
	var port: Rect2 = MarketGrid.PLOTS["port"][0]
	var out: Vector2 = SEA_DIR.normalized()
	var along := Vector2(out.y, -out.x)
	var water: float = LookDev.WATER_LEVEL
	var shore: Array[Vector2] = []  # (the land's last metre before the sea, every quay module along the plot)
	var centre: Vector2 = port.get_center()
	for k: int in range(-2, 3):
		var p: Vector2 = centre + along * (k * 8.0)
		for step: int in 80:
			var q: Vector2 = p + out * (step * 0.5)
			if terrain.height(q.x, q.y) < water:
				shore.append(q - out * 0.8)
				break
	if shore.size() < 3:
		return
	var yaw: float = atan2(out.x, out.y)  # (models face +z: turned to face the sea)
	for i: int in shore.size():
		var s: Vector2 = shore[i]
		_put("port_quay_a", Vector3(s.x, 0.0, s.y), yaw)
		_put("port_bollard_a", Vector3(s.x + out.x * 1.2, 0.0, s.y + out.y * 1.2), yaw)
	var mid: Vector2 = shore[shore.size() / 2]
	var back: Vector2 = mid - out * 9.0
	_put("store_warehouse_tonya", Vector3(back.x, terrain.height(back.x, back.y), back.y), yaw + PI)
	for k: int in 3:  # (the cargo waiting on the quay)
		var c: Vector2 = mid - out * 2.2 + along * (k * 2.6 - 2.6)
		_put("crate_pile_a" if k != 1 else "barrel_pile_a", Vector3(c.x, 0.0, c.y), yaw + 0.3 * k)
	for j: int in 2:  # (the two jetties: the cargo ship's to the left, the trader's to the right)
		var root: Vector2 = shore[1 if j == 0 else shore.size() - 2] + out * 1.6
		var p: Vector2 = root
		var n: int = 0
		while n < 4:
			var tip: Vector2 = p + out * JETTY_STEP
			if terrain.height(tip.x, tip.y) < water - 2.2 and n >= 1:
				break
			_put("pier_straight_a", Vector3(p.x + out.x * JETTY_STEP * 0.5, water - 0.05, p.y + out.y * JETTY_STEP * 0.5), yaw)
			p = tip
			n += 1
		var end: Vector2 = p + out * 2.5
		_put("pier_end_platform", Vector3(end.x, water - 0.05, end.y), yaw)
		for sgn: float in [-1.0, 1.0]:
			var m: Vector2 = end + along * sgn * 4.6 - out * 1.0
			moorings.append(Vector3(m.x, 0.0, m.y))
		var berth: Vector2 = end + out * 6.0 + along * (-8.0 if j == 0 else 8.0)
		berths["cargo" if j == 0 else "trader"] = Vector3(berth.x, 0.0, berth.y)


func _put(model: String, at: Vector3, yaw: float) -> void:
	var scene := load(W + model + ".glb") as PackedScene
	if scene == null:
		return
	var n: Node3D = scene.instantiate()
	add_child(n)
	n.position = at
	n.rotation.y = yaw
	market.set_glows(n, ToonMaterials.apply(n))
	MeshMerge.merge(n)  # (D955: the quay, piers, warehouse and cargo: one mesh per material each, ~870 pieces before)
