class_name BuildMode
extends Node
## Placing things yourself (the owner, 7 Dec: "players can place the stalls and decorations as they want"; Milestone
## 2's decoration mode, first version): G or the Build button turns it on. Click a decoration, tree, field or stall to
## pick it up; it follows the mouse on a half-metre grid (a metre for stalls); R turns it; click to set it down where
## there is room (not in the water, not on top of something else: the ring under it is green or red); Delete puts a
## decoration back in the storehouse; Esc puts it back where it was. Things bought in the shop arrive in the hand.
## Every change goes into the game's saved layout changes (GameState.edits).
## Polish-01 items 23–25 (Hibi Town's build mode, read from its BuildModePanel): a bar at the bottom: Place (a window
## of what the player owns, and the shop) on the left; Cancel and Done on the right. Everything done in a session is
## pending: a new piece is only used up, a stored one only put away, a removed tree only paid back, when the player
## presses Done; Cancel (or Esc with nothing in hand) undoes the whole session. Trees can be moved but not stored:
## removing one takes the cleaning tool and gives back half its price.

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
## The session (items 23–25): undo steps (Callables, newest last) and what Done must ask for.
var _undo: Array[Callable] = []
var _pending_new: Array = []      # [{model, node, index}] placed, to use up from the storehouse on Done
var _pending_store: Array = []    # [model] put away, to return to the storehouse on Done
var _pending_trees: Array = []    # [model] removed with the cleaning tool, paid back on Done
var _bar: Control


func toggle() -> void:
	if active:
		finish(true)
		return
	active = true
	_undo.clear()
	_pending_new.clear()
	_pending_store.clear()
	_pending_trees.clear()
	hud.panel.hide_panel()
	_show_bar(true)
	_update_hint()


## Done (keep) or Cancel (undo everything of this session).
func finish(keep: bool) -> void:
	_cancel()
	var p: PlaceBase = play.place()
	if keep:
		for e: Dictionary in _pending_new:
			var r: BackendResult = await Backend.submit(BackendRequest.new(&"use_decor", {"model": String(e.model)}))
			if not r.accepted:
				(e.undo as Callable).call()
				hud.toast(tr("Buy it in the shop first."))
			elif String(e.get("kind_lantern", "")) == "yes":
				game.record(&"place_lantern")
		for model: String in _pending_store:
			await Backend.submit(BackendRequest.new(&"store_decor", {"model": model}))
		for model: String in _pending_trees:
			var r: BackendResult = await play.ask(&"remove_tree", {"model": model, "confirmed": true})
			if r.accepted:
				hud.toast(Money.t(tr("Tree cleared: %d銭 back")) % int(r.data.coins))
	else:
		while not _undo.is_empty():
			(_undo.pop_back() as Callable).call()
	_undo.clear()
	_pending_new.clear()
	_pending_store.clear()
	_pending_trees.clear()
	active = false
	_show_bar(false)
	if p != null:
		play.hud.atmosphere = p.atmosphere()
	game.save_game()
	_update_hint()


## The bar at the bottom while building: Place on the left; Cancel and Done on the right.
func _show_bar(on: bool) -> void:
	if _bar == null or not is_instance_valid(_bar):
		_bar = Control.new()
		_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(_bar)
		var left: UiPanel = UiPanel.make(&"tag", Vector4(12, 6, 12, 6))
		left.anchor_top = 1.0
		left.anchor_bottom = 1.0
		left.offset_left = 24
		left.offset_top = -170  # (above the day's clock)
		left.offset_bottom = -96
		left.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_bar.add_child(left)
		var place: Button = Icons.round_button("build", tr("Place..."), 48.0, &"primary")
		place.pressed.connect(open_place)
		left.add_child(Icons.captioned(place, tr("Place..."), 70.0))
		var right: UiPanel = UiPanel.make(&"tag", Vector4(12, 6, 12, 6))
		right.anchor_left = 1.0
		right.anchor_right = 1.0
		right.anchor_top = 1.0
		right.anchor_bottom = 1.0
		right.offset_right = -24
		right.offset_top = -100
		right.offset_bottom = -16
		right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		right.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_bar.add_child(right)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		right.add_child(row)
		var cancel: Button = Icons.round_button("close", tr("Cancel: undo this session"), 44.0, &"cancel")
		cancel.pressed.connect(func() -> void: finish(false))
		row.add_child(Icons.captioned(cancel, tr("Cancel"), 62.0))
		var done: Button = Icons.round_button("check", tr("Done (G)"), 48.0, &"primary")
		done.pressed.connect(func() -> void: finish(true))
		row.add_child(Icons.captioned(done, tr("Done"), 62.0))
	_bar.visible = on
	hud.set_dock_visible(not on)  # (while building, the dock steps aside: Hibi Town's build bar)


## Place...: what the player owns (from the storehouse), and the shop's decorations.
func open_place() -> void:
	var w := CatalogWindow.new()
	w.title = tr("Place")
	w.tabs = [["storehouse", tr("You have"), _fill_owned], ["shop", tr("Shop"), func(win: CatalogWindow) -> void:
		win.note(tr("More decorations in Tama's farm store."))
		var b: Button = UiStyle.button(tr("Open the shop"), 12)
		b.pressed.connect(func() -> void: play.open_farm_store(6))
		var row := HBoxContainer.new()
		row.add_child(b)
		win.row(row)]]
	play.open_window(w)


func _fill_owned(w: CatalogWindow) -> void:
	var any: bool = false
	for e: Dictionary in play.catalog.entries:
		var key: String = GamePlay.entry_key(e)
		var have: int = int(game.decor_owned.get(key, 0)) - _pending_count(key)
		if have <= 0:
			continue
		any = true
		var entry: Dictionary = e
		w.card("catalog_" + String(e.id), tr(String(e.name)), "×%d" % have, true, func() -> void:
			play.close_window()
			start_placing(entry))
	if not any:
		w.note(tr("Nothing in the storehouse to place: buy decorations in the shop."))


func _pending_count(key: String) -> int:
	var n: int = 0
	for e: Dictionary in _pending_new:
		n += 1 if String(e.model) == key else 0
	return n


func _update_hint() -> void:
	if not active:
		hud.hint("")
	elif held.is_empty():
		hud.hint(tr("Build mode: click something to move it, or Place... · Done keeps it all, Cancel undoes it"))
	else:
		hud.hint(tr("Click to place · R to turn (Shift: 1°) · Delete to store · Esc to put back"))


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


## Room to set it down: on dry land, and its footprint over nothing else's (polish-01 item 21: footprints, not
## distances; a path tile is floor and may go under or round anything).
func _room(p: PlaceBase, at: Vector3) -> bool:
	if p.terrain != null and p.terrain.height(at.x, at.z) < LookDev.WATER_LEVEL + 0.3:
		return false
	var tile: bool = held.type == "new" and String(held.entry.get("id", "")).begins_with("tile_")
	if tile:
		return true
	var node: Node3D = held.node
	node.remove_meta(&"foot_key")  # (it moves every frame: measured where it is now)
	return Overlap.has_room(p, Overlap.footprint(node), [node])


func _show_ring(p: PlaceBase, at: Vector3) -> void:
	if _ring == null or not is_instance_valid(_ring):  # (11 Dec: the market's footprint look: a soft patch, see Footprint)
		_ring = Footprint.patch()
	if _ring.get_parent() != p:
		if _ring.get_parent() != null:
			_ring.get_parent().remove_child(_ring)
		p.add_child(_ring)
	# (polish-01: the patch is the thing's real footprint, not a fixed size)
	var foot: Rect2 = Overlap.footprint(held.node as Node3D)
	_ring.scale = Vector3(maxf(foot.size.x, 0.4) + 0.2, 1.0, maxf(foot.size.y, 0.4) + 0.2)
	var c: Vector2 = foot.get_center()
	_ring.position = Vector3(c.x, at.y + 0.05, c.y)
	_ring.visible = true
	(_ring.material_override as StandardMaterial3D).albedo_color = Footprint.OK if _valid else Footprint.BAD


func _put_down(p: PlaceBase) -> void:
	var node: Node3D = held.node
	var at: Vector3 = node.position - Vector3(0, 0.12, 0)
	var e: Dictionary = game.place_edits(p.place_id)
	match String(held.type):
		"piece":
			var i: int = int(held.index)
			var piece: PlacePiece = p.layout.pieces[i]
			var was_pos: Vector3 = piece.position
			var was_yaw: float = piece.yaw_degrees
			var was_node: Transform3D = held.from
			var moved: Node3D = node
			_undo.append(func() -> void:  # (Cancel: back where it was)
				piece.position = was_pos
				piece.yaw_degrees = was_yaw
				if is_instance_valid(moved):
					moved.transform = was_node
				_save_piece(p, game.place_edits(p.place_id), i))
			piece.position = Vector3(at.x, piece.position.y, at.z)
			piece.yaw_degrees = float(held.yaw)
			_save_piece(p, e, i)
		"building":
			var slot: BuildingSlot = held.slot
			var was_slot_pos: Vector3 = slot.position
			var was_slot_yaw: float = slot.yaw_degrees
			var was_bnode: Transform3D = held.from
			var bnode: Node3D = node
			var had: Variant = (e.buildings as Dictionary).get(String(slot.id))
			_undo.append(func() -> void:
				slot.position = was_slot_pos
				slot.yaw_degrees = was_slot_yaw
				if is_instance_valid(bnode):
					bnode.transform = was_bnode
				var ed: Dictionary = game.place_edits(p.place_id)
				if had == null:
					(ed.buildings as Dictionary).erase(String(slot.id))
				else:
					ed.buildings[String(slot.id)] = had)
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
			var key: String = GamePlay.entry_key(entry)
			if int(game.decor_owned.get(key, 0)) - _pending_count(key) <= 0:  # (used up only on Done: items 23–25)
				hud.toast(tr("Buy it in the shop first."))
				return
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
				var added: Dictionary = {"model": String(entry.model), "kind": int(entry.piece_kind), "x": at.x, "z": at.z,
					"yaw": float(held.yaw), "atmosphere": int(entry.atmosphere)}
				e.added.append(added)
				var new_node: Node3D = node
				var undo_new := func() -> void:
					piece.removed = true
					if is_instance_valid(new_node):
						new_node.queue_free()
					var idx: int = p.layout.pieces.find(piece)
					if idx >= 0 and idx < p.piece_nodes.size():
						p.piece_nodes[idx] = null
					(game.place_edits(p.place_id).added as Array).erase(added)
				_undo.append(undo_new)
				_pending_new.append({"model": key, "undo": undo_new,
					"kind_lantern": "yes" if int(entry.get("piece_kind", 0)) == PlacePiece.Kind.LANTERN else ""})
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
				_pending_new.append({"model": key, "undo": func() -> void: pass, "kind_lantern": ""})
	node.position = at
	held = {}
	if _ring != null:
		_ring.visible = false
	play._sound(&"knock")
	play.hud.atmosphere = p.atmosphere()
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
	if key.ends_with(GamePlay.TOOL_SHOP_MODEL):
		hud.toast(tr("Buildings can be moved, not stored."))
		return
	var tree: bool = piece.kind == PlacePiece.Kind.TREE
	if tree and int(game.farm_items.get("cleaning_tool", 0)) <= 0:  # (item 23: trees are cleared, not stored)
		hud.toast(tr("Trees can't be stored. Clear one with the cleaning tool (the tool shop) for half its price back."))
		return
	var node: Node3D = held.node
	var from: Transform3D = held.from
	node.transform = from
	node.visible = false
	piece.removed = true
	_save_piece(p, game.place_edits(p.place_id), i)
	if tree:
		_pending_trees.append(key)
	else:
		_pending_store.append(key)
	_undo.append(func() -> void:  # (Cancel: it comes back)
		piece.removed = false
		if is_instance_valid(node):
			node.visible = true
		_save_piece(p, game.place_edits(p.place_id), i)
		if tree:
			_pending_trees.erase(key)
		else:
			_pending_store.erase(key))
	held = {}
	if _ring != null:
		_ring.visible = false
	play.hud.atmosphere = p.atmosphere()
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
				finish(false)  # (Esc with nothing in hand: Cancel, like the bar's ×)
				get_viewport().set_input_as_handled()
