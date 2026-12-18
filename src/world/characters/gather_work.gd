class_name GatherWork
extends Node3D
## D1059 (the owner: "what about the animations: chopping the trees, digging the rock, holding the net…?"): a helper at
## work on a forest spot, with the spot's own tool. The tool is made here (a few simple parts: seen small, at the
## helper's hand) and put in the right hand (HandHold); over the body's "work" action it is used the way that tool is:
## the saw back and forth across the trunk, the pickaxe raised and brought down, the shovel driven in and lifted, the
## sickle swept, the basket carried while picking. Each stroke throws a few bits from the spot (wood chips, grit, earth,
## leaves) and a tree or rock gives a small shake. A helper without hands (some tsukumo) works without the tool. It ends
## (the tool put away) after `seconds`, or as soon as the helper walks off; then it frees itself.

## The tools drawn bigger than life, as the chibi helpers' hands are (seen from the overhead camera).
const TOOL_SIZE: float = 1.8
const WOOD := Color(0.55, 0.38, 0.22)
const STEEL := Color(0.62, 0.64, 0.68)
const STRAW := Color(0.78, 0.66, 0.4)
const BITS: Dictionary = {"saw": Color(0.8, 0.62, 0.38), "pickaxe": Color(0.6, 0.6, 0.6), "shovel": Color(0.36, 0.26, 0.18),
	"sickle": Color(0.36, 0.58, 0.26), "basket": Color(0.42, 0.62, 0.3)}
## Seconds a stroke takes, and when in it the tool meets the spot (0..1).
const STROKE: Dictionary = {"saw": [0.5, 0.5], "pickaxe": [1.1, 0.72], "shovel": [1.0, 0.55], "sickle": [0.8, 0.5], "basket": [1.4, 0.6]}

var character: MarketCharacter
var kind: String = "basket"
var target: Node3D            # (the spot's node: it shakes, the bits fly from it)
var place: Node3D             # (where the bits are drawn)
var seconds: float = 8.0

var _tool: Node3D
var _hand: HandHold
var _t: float = 0.0
var _last_hit: int = -1
var _started_walking: bool = false


## The tool for a forest spot's tool id: saw, pickaxe, shovel, sickle or basket.
static func kind_of(tool_id: String) -> String:
	if tool_id.contains("saw") or tool_id.contains("axe") and not tool_id.contains("pick"):
		return "saw"
	if tool_id.contains("pick"):
		return "pickaxe"
	if tool_id.contains("shovel") or tool_id.contains("kuwa"):
		return "shovel"
	if tool_id.contains("sickle"):
		return "sickle"
	return "basket"


## Starts work on `on` with the tool for `tool_id`; ends after `secs` or when the helper walks away.
## (Its own class by path, not by name: it works before the editor has registered the new class.)
static func start(c: MarketCharacter, tool_id: String, on: Node3D, where: Node3D, secs: float = 8.0) -> Node3D:
	var me: GDScript = load("res://src/world/characters/gather_work.gd")
	for old: Node in c.get_children():
		if old.get_script() == me:
			old.call(&"finish")
	var w: Node3D = me.new()
	w.name = "GatherWork"
	w.character = c
	w.kind = kind_of(tool_id)
	w.target = on
	w.place = where
	w.seconds = secs
	c.add_child(w)
	return w


func _ready() -> void:
	if character == null:
		queue_free()
		return
	character.play_action(&"work")
	_tool = _make_tool(kind)
	_hand = character.hold_item(self, _tool, TOOL_SIZE, Vector3(0.0, 0.0, 0.02), kind == "saw")
	if _hand == null:  # (no hands: the work alone)
		_tool.queue_free()
		_tool = null


func _process(delta: float) -> void:
	if character == null or not is_instance_valid(character):
		queue_free()
		return
	if character.state == &"walk":
		if _t > 0.3:
			finish()
			return
	_t += delta
	if _t >= seconds:
		finish()
		return
	var spec: Array = STROKE.get(kind, [1.0, 0.5])
	var period: float = float(spec[0])
	var u: float = fmod(_t, period) / period
	if _tool != null and is_instance_valid(_tool):
		_pose_tool(u)
	var stroke: int = int(_t / period)
	if u >= float(spec[1]) and stroke != _last_hit:
		_last_hit = stroke
		_hit()


## The tool through one stroke (u 0..1).
func _pose_tool(u: float) -> void:
	match kind:
		"saw":  # (held level, drawn back and forth)
			_tool.rotation = Vector3(PI * 0.5, 0.0, 0.0)
			_tool.position = Vector3(0.0, 0.0, sin(u * TAU) * 0.12)
		"pickaxe":  # (raised behind over 70% of the stroke, then brought down fast)
			var a: float = lerpf(0.4, -1.6, u / 0.6) if u < 0.6 else lerpf(-1.6, 0.9, minf(1.0, (u - 0.6) / 0.12))
			if u > 0.72:
				a = lerpf(0.9, 0.4, (u - 0.72) / 0.28)
			_tool.rotation = Vector3(a, 0.0, 0.0)
		"shovel":  # (its blade down at the ground ahead, pushed in and lifted with its load)
			var push: float = sin(u * TAU)
			_tool.rotation = Vector3(2.55 + push * 0.3, 0.0, 0.0)
			_tool.position = Vector3(0.0, -0.06 * maxf(0.0, push), 0.05 * push)
		"sickle":  # (its blade low and ahead, swept across to one side and back)
			_tool.rotation = Vector3(2.0, sin(u * TAU) * 1.0, 0.0)
		_:  # (the basket on the arm, bobbing as he picks)
			_tool.rotation = Vector3.ZERO
			_tool.position = Vector3(0.0, -0.05 + absf(sin(u * PI)) * 0.03, 0.0)


## The stroke meets the spot: bits fly from it, and a tree or rock gives a small shake.
func _hit() -> void:
	if target == null or not is_instance_valid(target) or place == null or not is_instance_valid(place):
		return
	var at: Vector3 = target.global_position
	var from: Vector3 = character.global_position
	var toward := Vector3(from.x - at.x, 0.0, from.z - at.z)
	toward = toward.normalized() if toward.length() > 0.01 else Vector3.BACK
	var height: float = {"saw": 0.9, "pickaxe": 0.45, "shovel": 0.1, "sickle": 0.3, "basket": 0.6}.get(kind, 0.5)
	_burst(at + toward * 0.45 + Vector3.UP * height, toward, BITS.get(kind, Color.WHITE))
	if kind in ["saw", "pickaxe"] and not target.has_meta(&"shaking"):
		target.set_meta(&"shaking", true)
		var base: Vector3 = target.rotation
		var side: float = 0.025 if kind == "saw" else 0.04
		var t := target.create_tween()
		t.tween_property(target, ^"rotation:z", base.z + side, 0.06)
		t.tween_property(target, ^"rotation:z", base.z - side * 0.6, 0.1)
		t.tween_property(target, ^"rotation:z", base.z, 0.12)
		t.tween_callback(func() -> void:
			if is_instance_valid(target):
				target.rotation = base
				target.remove_meta(&"shaking"))


## A few small bits thrown out from `at` (mostly toward the helper), falling and fading.
func _burst(at: Vector3, toward: Vector3, colour: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var n: int = 7 if kind != "basket" else 4
	for i: int in n:
		var bit := MeshInstance3D.new()
		var box := BoxMesh.new()
		var s: float = randf_range(0.025, 0.06) if kind != "sickle" and kind != "basket" else randf_range(0.04, 0.08)
		box.size = Vector3(s, s * (0.3 if kind in ["sickle", "basket", "saw"] else 0.8), s * 0.8)
		bit.mesh = box
		bit.material_override = mat
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		place.add_child(bit)
		bit.global_position = at
		bit.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var spread: Vector3 = (toward + Vector3(randf_range(-0.9, 0.9), 0.0, randf_range(-0.9, 0.9))).normalized()
		var up: float = randf_range(0.25, 0.6)
		var far: float = randf_range(0.3, 0.8)
		var t := bit.create_tween().set_parallel()
		var top: Vector3 = at + spread * far * 0.5 + Vector3.UP * up
		var land: Vector3 = at + spread * far + Vector3.DOWN * maxf(0.0, at.y - target.global_position.y)
		t.tween_property(bit, ^"global_position", top, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.chain().tween_property(bit, ^"global_position", land, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(bit, ^"scale", Vector3.ONE * 0.01, 0.3).set_delay(0.3)
		t.chain().tween_callback(bit.queue_free)


## The work done: the tool put away, the action stopped.
func finish() -> void:
	if is_queued_for_deletion():
		return
	if _hand != null and is_instance_valid(_hand) and _tool != null and is_instance_valid(_tool) and _hand.held() == _tool:
		_hand.release()
	if character != null and is_instance_valid(character) and character.action == &"work":
		character.stop_action()
	queue_free()


## The tool, its grip at the origin, its handle up (+Y): a few simple parts, real proportions.
static func _make_tool(which: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Tool_" + which
	match which:
		"saw":  # (a Japanese pull saw: a long handle, a thin toothed blade)
			_part(root, _cyl(0.014, 0.2), WOOD, Vector3(0, 0.1, 0))
			_part(root, _box(Vector3(0.006, 0.3, 0.06)), STEEL, Vector3(0, 0.35, 0.01))
			for k: int in 10:
				_part(root, _box(Vector3(0.006, 0.012, 0.012)), STEEL, Vector3(0, 0.22 + k * 0.028, -0.025), Vector3(PI * 0.25, 0, 0))
		"pickaxe":
			_part(root, _cyl(0.016, 0.5), WOOD, Vector3(0, 0.25, 0))
			_part(root, _box(Vector3(0.03, 0.04, 0.36)), STEEL, Vector3(0, 0.5, 0))
			_part(root, _cyl(0.012, 0.06, 0.0), STEEL, Vector3(0, 0.5, 0.2), Vector3(PI * 0.5, 0, 0))
			_part(root, _cyl(0.012, 0.06, 0.0), STEEL, Vector3(0, 0.5, -0.2), Vector3(-PI * 0.5, 0, 0))
		"shovel":
			_part(root, _cyl(0.015, 0.55), WOOD, Vector3(0, 0.27, 0))
			_part(root, _box(Vector3(0.1, 0.02, 0.03)), WOOD, Vector3(0, 0.02, 0))
			_part(root, _box(Vector3(0.16, 0.2, 0.012)), STEEL, Vector3(0, 0.62, 0))
		"sickle":  # (a short handle and a curved blade)
			_part(root, _cyl(0.014, 0.2), WOOD, Vector3(0, 0.1, 0))
			for k: int in 5:
				var a: float = k * 0.32
				_part(root, _box(Vector3(0.012, 0.05, 0.02)), STEEL, Vector3(0, 0.2 + sin(a) * 0.09, cos(a) * 0.09 - 0.09 + 0.01),
					Vector3(-a, 0, 0))
		_:  # (a woven basket on the arm)
			_part(root, _cyl(0.1, 0.12, 0.08), STRAW, Vector3(0, -0.06, 0.06))
			_part(root, _box(Vector3(0.012, 0.16, 0.012)), STRAW, Vector3(0, 0.03, 0.06))
	return root


static func _part(root: Node3D, mesh: Mesh, colour: Color, at: Vector3, turn: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.6 if colour != STEEL else 0.35
	mat.metallic = 0.6 if colour == STEEL else 0.0
	mi.material_override = mat
	mi.position = at
	mi.rotation = turn
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _cyl(r: float, h: float, r2: float = -1.0) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r if r2 < 0.0 else r2
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 10
	m.rings = 1
	return m


static func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m
