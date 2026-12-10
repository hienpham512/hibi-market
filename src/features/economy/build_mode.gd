class_name BuildMode
extends Node
## Placing things yourself (the owner, 7 Dec: "players can place the stalls and decorations as they want"; Milestone
## 2's decoration mode, first version): G or the Build button turns it on. Click a decoration, tree, field or stall to
## pick it up; it follows the mouse on a half-metre grid (a metre for stalls); R turns it; click to set it down where
## there is room (not in the water, not on top of something else: the ring under it is green or red); Delete puts a
## decoration back in the storehouse; Esc puts it back where it was. Things bought in the shop arrive in the hand.
## Every change goes into the game's saved layout changes (GameState.edits).

const GRID: float = 0.5
const GRID_BUILDING: float = 1.0
const ROOM_PIECE: float = 0.9
const ROOM_BUILDING: float = 3.0

var game: GameState
var hud: GameHud
var play: GamePlay
var active: bool = false
## What is in the hand: {type: "piece" | "building" | "new", index, slot, entry, node, from: Transform3D, yaw}
var held: Dictionary = {}
var _ring: MeshInstance3D
var _valid: bool = false


func toggle() -> void:
	if active:
		_cancel()
	active = not active
	hud.panel.hide_panel()
	_update_hint()


func _update_hint() -> void:
	if not active:
		hud.hint("")
	elif held.is_empty():
		hud.hint(tr("Build mode: click something to move it · G to finish"))
	else:
		hud.hint(tr("Click to place · R to turn · Delete to store · Esc to put back"))


## Starts placing a new decoration or stall from the shop or the storehouse.
func start_placing(entry: Dictionary) -> void:
	var p: PlaceBase = play.place()
	if p == null:
		return
	if not active:
		active = true
	_cancel()
	var path: String = String(entry.model) if String(entry.kind) == "decor" else String((entry.levels as Array)[0])
	var scene := load(path) as PackedScene
	if scene == null:
		return
	var node: Node3D = scene.instantiate()
	p.add_child(node)
	ToonMaterials.apply(node)
	held = {"type": "new", "entry": entry, "node": node, "yaw": 0.0}
	_update_hint()


func click(point: Vector3) -> void:
	var p: PlaceBase = play.place()
	if p == null or point == Vector3.INF:
		return
	if held.is_empty():
		var hit: Dictionary = p.pick_at(point, true)
		if hit.is_empty():
			return
		if hit.type == "piece":
			var i: int = int(hit.index)
			var node: Node3D = p.piece_nodes[i]
			held = {"type": "piece", "index": i, "node": node, "from": node.transform, "yaw": (hit.piece as PlacePiece).yaw_degrees}
		else:
			var slot: BuildingSlot = hit.slot
			var node: Node3D = p.building_nodes[slot.id]
			held = {"type": "building", "slot": slot, "node": node, "from": node.transform, "yaw": slot.yaw_degrees}
		_update_hint()
		return
	if _valid:
		_put_down(p)


func _process(_delta: float) -> void:
	var p: PlaceBase = play.place()
	if not active or held.is_empty() or p == null:
		if _ring != null:
			_ring.visible = false
		return
	var node: Node3D = held.node
	if not is_instance_valid(node):
		held = {}
		return
	var point: Vector3 = p.ground_point(get_viewport().get_mouse_position())
	if point == Vector3.INF:
		return
	var grid: float = GRID_BUILDING if held.type == "building" or (held.type == "new" and String(held.entry.kind) == "stall") else GRID
	var at := Vector3(snappedf(point.x, grid), 0.0, snappedf(point.z, grid))
	at.y = _ground(p, at)
	node.position = at + Vector3(0, 0.12, 0)
	node.rotation.y = deg_to_rad(float(held.yaw))
	_valid = _room(p, at)
	_show_ring(p, at)


func _ground(p: PlaceBase, at: Vector3) -> float:
	if p.terrain == null:
		return 0.0
	return maxf(p.terrain.height(at.x, at.z), 0.0) if p.terrain.flatness(at.x, at.z) < 0.99 else 0.0


## Room to set it down: on dry land, not on top of another thing.
func _room(p: PlaceBase, at: Vector3) -> bool:
	if p.terrain != null and p.terrain.height(at.x, at.z) < LookDev.WATER_LEVEL + 0.3:
		return false
	var big: bool = held.type == "building" or (held.type == "new" and String(held.entry.kind) == "stall")
	var tile: bool = held.type == "new" and String(held.entry.get("id", "")).begins_with("tile_")
	var flat := Vector2(at.x, at.z)
	for slot: BuildingSlot in p.layout.buildings:
		var n: Node3D = p.building_nodes.get(slot.id) as Node3D
		if n == null or n == held.node:
			continue
		if flat.distance_to(Vector2(n.position.x, n.position.z)) < (ROOM_BUILDING if big else ROOM_BUILDING * 0.75):
			return false
	if tile:
		return true
	for i: int in p.layout.pieces.size():
		var n: Node3D = p.piece_nodes[i] if i < p.piece_nodes.size() else null
		if n == null or n == held.node or p.layout.pieces[i].removed:
			continue
		if String(p.layout.pieces[i].model.resource_path).get_file().begins_with("tile_"):
			continue
		if flat.distance_to(Vector2(n.position.x, n.position.z)) < (ROOM_BUILDING * 0.75 if big else ROOM_PIECE):
			return false
	return true


func _show_ring(p: PlaceBase, at: Vector3) -> void:
	if _ring == null or not is_instance_valid(_ring):
		_ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.75
		torus.outer_radius = 0.9
		_ring.mesh = torus
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring.material_override = m
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _ring.get_parent() != p:
		if _ring.get_parent() != null:
			_ring.get_parent().remove_child(_ring)
		p.add_child(_ring)
	var big: bool = held.type == "building" or (held.type == "new" and String(held.entry.kind) == "stall")
	_ring.scale = Vector3.ONE * (2.6 if big else 1.0)
	_ring.position = at + Vector3(0, 0.05, 0)
	_ring.visible = true
	(_ring.material_override as StandardMaterial3D).albedo_color = Color(0.5, 1.0, 0.6, 0.8) if _valid else Color(1.0, 0.4, 0.35, 0.8)


func _put_down(p: PlaceBase) -> void:
	var node: Node3D = held.node
	var at: Vector3 = node.position - Vector3(0, 0.12, 0)
	var e: Dictionary = game.place_edits(p.place_id)
	match String(held.type):
		"piece":
			var i: int = int(held.index)
			var piece: PlacePiece = p.layout.pieces[i]
			piece.position = Vector3(at.x, piece.position.y, at.z)
			piece.yaw_degrees = float(held.yaw)
			_save_piece(p, e, i)
		"building":
			var slot: BuildingSlot = held.slot
			slot.position = Vector3(at.x, 0, at.z)
			slot.yaw_degrees = float(held.yaw)
			var bought: bool = false
			for st: Dictionary in e.stalls:
				if String(st.id) == String(slot.id):
					st.x = at.x
					st.z = at.z
					st.yaw = slot.yaw_degrees
					bought = true
			if not bought:
				e.buildings[String(slot.id)] = [at.x, at.z, slot.yaw_degrees]
		"new":
			var entry: Dictionary = held.entry
			var r: BackendResult = await Backend.submit(BackendRequest.new(&"use_decor", {"model": GamePlay.entry_key(entry)}))
			if not r.accepted:
				hud.toast(tr("Buy it in the shop first."))
				return
			if int(entry.get("piece_kind", 0)) == PlacePiece.Kind.LANTERN:
				game.record(&"place_lantern")  # (the story counts lanterns)
			if String(entry.kind) == "decor":
				var piece := PlacePiece.new()
				piece.model = load(String(entry.model)) as PackedScene
				piece.kind = int(entry.piece_kind) as PlacePiece.Kind
				piece.atmosphere = int(entry.atmosphere)
				piece.position = Vector3(at.x, 0, at.z)
				piece.yaw_degrees = float(held.yaw)
				p.layout.pieces.append(piece)
				while p.piece_nodes.size() < p.layout.pieces.size() - 1:
					p.piece_nodes.append(null)
				p.piece_nodes.append(node)
				e.added.append({"model": String(entry.model), "kind": int(entry.piece_kind), "x": at.x, "z": at.z,
					"yaw": float(held.yaw), "atmosphere": int(entry.atmosphere)})
			else:
				node.queue_free()
				var slot := BuildingSlot.new()
				slot.id = StringName("player_%s_%d" % [entry.id, Time.get_ticks_msec()])
				for path: Variant in entry.levels:
					slot.levels.append(load(String(path)) as PackedScene)
				slot.level = 1
				slot.in_menu = false
				slot.buy_distance = [1.5, 1.8, 2.1, 2.3]
				slot.level_forward = [0.0, 0.0, 0.0, 0.0]
				slot.position = Vector3(at.x, 0, at.z)
				slot.yaw_degrees = float(held.yaw)
				p.layout.buildings.append(slot)
				p.set_building_level(slot.id, 1)
				var fx := UpgradeEffect.new()
				fx.building = p.building_nodes[slot.id] as Node3D
				fx.size = Vector3(3, 3, 3)
				fx.position = slot.position
				p.add_child(fx)
				e.stalls.append({"id": String(slot.id), "levels": entry.levels, "x": at.x, "z": at.z, "yaw": slot.yaw_degrees})
	node.position = at
	held = {}
	if _ring != null:
		_ring.visible = false
	play._sound(&"knock")
	play.hud.atmosphere = p.atmosphere()
	game.save_game()
	_update_hint()


func _save_piece(p: PlaceBase, e: Dictionary, i: int) -> void:
	var piece: PlacePiece = p.layout.pieces[i]
	var base: int = p.layout.pieces.size() - e.added.size()
	if i >= base:
		var d: Dictionary = e.added[i - base]
		d.x = piece.position.x
		d.z = piece.position.z
		d.yaw = piece.yaw_degrees
		d.removed = piece.removed
	else:
		e.pieces[str(i)] = [piece.position.x, piece.position.z, piece.yaw_degrees, piece.removed]


func _cancel() -> void:
	if held.is_empty():
		return
	var node: Node3D = held.node
	if held.type == "new":
		node.queue_free()  # (bought but not placed: it waits in the storehouse)
	elif is_instance_valid(node):
		node.transform = held.from
	held = {}
	if _ring != null:
		_ring.visible = false
	_update_hint()


func _store() -> void:
	var p: PlaceBase = play.place()
	if held.is_empty() or p == null:
		return
	if held.type == "new":
		_cancel()
		return
	if held.type != "piece":
		hud.toast(tr("Buildings can be moved, not stored."))
		return
	var i: int = int(held.index)
	var piece: PlacePiece = p.layout.pieces[i]
	var key := String(piece.model.resource_path)
	var r: BackendResult = await Backend.submit(BackendRequest.new(&"store_decor", {"model": key}))
	if not r.accepted:
		return
	piece.removed = true
	(held.node as Node3D).queue_free()
	p.piece_nodes[i] = null
	_save_piece(p, game.place_edits(p.place_id), i)
	held = {}
	if _ring != null:
		_ring.visible = false
	play.hud.atmosphere = p.atmosphere()
	game.save_game()
	_update_hint()


func _unhandled_input(event: InputEvent) -> void:
	if play != null and play.place() is MarketBase:
		return  # (the market has its own build mode on the grid: MarketBuilder)
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_G:
			toggle()
		KEY_R:
			if active and not held.is_empty():
				# (D252: decorations and trees turn 15° a press, 1° with Shift; buildings a quarter)
				var step: float = 90.0 if held.type == "building" else (1.0 if key.shift_pressed else 15.0)
				held.yaw = fposmod(float(held.yaw) + step, 360.0)
		KEY_DELETE, KEY_BACKSPACE, KEY_X:
			if active:
				_store()
		KEY_ESCAPE:
			if active and not held.is_empty():
				_cancel()
				get_viewport().set_input_as_handled()
			elif active:
				toggle()
				get_viewport().set_input_as_handled()
