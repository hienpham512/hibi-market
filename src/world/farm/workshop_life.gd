class_name WorkshopLife
extends Node3D
## D190, the owner: "the workshops need animation while they are working". Added by PlaceBase to each farm workshop's
## model; while the workshop has a job in hand (its queue's first job started and not finished), it works:
##   - the sweets kitchen's mallet (Kine*) pounds the mochi, its steamers (Steamer*) steam;
##   - the feed mill's water wheel (Wheel*) turns, its millstone (MillStone*) grinds round;
##   - the tofu press's lever (PressLever*, PressBeam*) presses down and up, its tank and tubs steam;
##   - the tea roaster's stove (Stove*, Firebox*) glows and smokes, its trays (Hoiro*, DryingTray*) steam;
##   - the grill's coals (Coals*, Charcoal*) glow and flicker, smoke rises from its chimney (Chimney*);
##   - the noodle stall's pot (Pot*, Broth*) steams;
##   - the smokehouse's kiln (Kiln*) glows, thick smoke rising from its top;
##   - the sushi bench: its banner sways (BannerPole*).
## Idle, everything stands still and the smoke, steam and glow die away. A view only: it reads the game's queues.
## D210 (the owner: "add animation when the factories are working, like Hay Day"): while working, the whole building also
## breathes in a steady beat (a soft squash and stretch from its base), easing in and out when work starts and stops.

var game: GameState
var ws_id: String = ""
var _model: Node3D
var _parts: Array = []  # [node, rest transform, pivot, kind]: kind "pound", "spin_x", "spin_y", "press", "sway"
var _smoke: Array[GPUParticles3D] = []
var _steam: Array[GPUParticles3D] = []
var _lights: Array[OmniLight3D] = []
var _working: bool = false
var _time: float = 0.0
var _check: float = 0.0
var _rest_scale: Vector3 = Vector3.ONE
var _beat: float = 0.0  # (0 idle .. 1 working: the squash eases in and out)


func setup(model: Node3D, state: GameState, id: String) -> void:
	_model = model
	_rest_scale = model.scale
	game = state
	ws_id = id
	var rules: Dictionary = {
		"Kine": "pound", "Wheel": "spin_x", "MillStone": "spin_y", "PressLever": "press", "PressBeam": "press", "BannerPole": "sway",
	}
	var groups: Dictionary = {}  # prefix -> nodes
	var steam_at: Array[Vector3] = []
	var smoke_at: Array[Vector3] = []
	var glow_at: Array[Vector3] = []
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var nm := String(mi.name)
		var box: AABB = _box_in_model(mi)
		for prefix: String in rules:
			if nm.begins_with(prefix):
				if not groups.has(prefix):
					groups[prefix] = []
				(groups[prefix] as Array).append(mi)
				break
		var top := Vector3(box.get_center().x, box.end.y, box.get_center().z)
		if nm.begins_with("SteamerLid") or nm.begins_with("Pot") or nm.begins_with("TofuTank") or nm.begins_with("Hoiro") or nm.begins_with("Broth"):
			steam_at.append(top)
		if nm.begins_with("ChimneyCap") or nm.begins_with("Kiln") and not nm.begins_with("KilnDoor") and not nm.begins_with("KilnGlow") or nm.begins_with("Stove"):
			smoke_at.append(top)
		if nm.begins_with("Coals") or nm.begins_with("KilnGlow") or nm.begins_with("Firebox"):
			glow_at.append(box.get_center() + Vector3(0, 0.15, 0))
	for prefix: String in groups:
		var nodes: Array = groups[prefix]
		var kind: String = rules[prefix]
		var whole := AABB()
		var first := true
		for mi: MeshInstance3D in nodes:
			var b: AABB = _box_in_model(mi)
			whole = b if first else whole.merge(b)
			first = false
		var pivot: Vector3 = whole.get_center()
		if kind == "pound":  # (the mallet swings from its handle's top end)
			pivot = Vector3(whole.get_center().x, whole.end.y, whole.get_center().z)
		elif kind == "press":  # (the lever pivots at its back end)
			pivot = Vector3(whole.position.x, whole.get_center().y, whole.get_center().z)
		elif kind == "sway":
			pivot = Vector3(whole.get_center().x, whole.position.y, whole.get_center().z)
		for mi: MeshInstance3D in nodes:  # (the pivot in each part's parent's space)
			var to_parent: Transform3D = (mi.get_parent() as Node3D).global_transform.affine_inverse() * _model.global_transform
			_parts.append([mi, mi.transform, to_parent * pivot, kind])
	for p: Vector3 in _dedupe(steam_at, 0.4):
		_steam.append(_add_particles(p, false))
	for p: Vector3 in _dedupe(smoke_at, 0.6):
		_smoke.append(_add_particles(p, true))
	for p: Vector3 in _dedupe(glow_at, 0.5):
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.25)
		l.omni_range = 2.2
		l.light_energy = 0.0
		l.shadow_enabled = false
		l.position = p
		add_child(l)
		_lights.append(l)


func _box_in_model(mi: MeshInstance3D) -> AABB:
	var t: Transform3D = _model.global_transform.affine_inverse() * mi.global_transform
	return t * mi.get_aabb()


func _dedupe(points: Array[Vector3], gap: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector3 in points:
		var near := false
		for q: Vector3 in out:
			if p.distance_to(q) < gap:
				near = true
				break
		if not near:
			out.append(p)
	return out


func _add_particles(at: Vector3, smoke: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 34 if smoke else 16
	p.lifetime = 4.0 if smoke else 2.4
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.15 if smoke else 0.2
	pm.gravity = Vector3(0.12, 0.3 if smoke else 0.22, 0)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 14.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.55
	pm.scale_min = 0.9
	pm.scale_max = 1.6
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 2.4 if smoke else 1.6))
	var gc := CurveTexture.new()
	gc.curve = grow
	pm.scale_curve = gc
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.15, 0.7 if smoke else 0.5))
	fade.add_point(Vector2(1.0, 0.0))
	var ft := CurveTexture.new()
	ft.curve = fade
	pm.alpha_curve = ft
	pm.color = Color(0.62, 0.6, 0.58, 0.75) if smoke else Color(1, 1, 1, 0.7)
	p.process_material = pm
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.95, 0.95) if smoke else Vector2(0.55, 0.55)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = Weather._dot_texture()
	mesh.material = mat
	p.draw_pass_1 = mesh
	p.position = at
	add_child(p)
	return p


## Whether the workshop has a job in hand now.
func is_working() -> bool:
	if game == null or not game.crafting.has(ws_id):
		return false
	var job: Dictionary = game.crafting[ws_id]  # (the job being made; the queue holds the ones waiting)
	var now: int = game.now()
	var start: int = int(job.get("start", 0))
	return start <= now and now < start + int(job.get("seconds", 0))


func _process(delta: float) -> void:
	_time += delta
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		var w: bool = is_working()
		if w != _working:
			_working = w
			for p: GPUParticles3D in _smoke + _steam:
				p.emitting = w
	for l: OmniLight3D in _lights:
		var target: float = (0.9 + 0.35 * sin(_time * 13.0) * sin(_time * 7.3)) if _working else 0.0
		l.light_energy = lerpf(l.light_energy, target, minf(1.0, delta * 6.0))
	_beat = move_toward(_beat, 1.0 if _working else 0.0, delta * 2.0)
	if _model != null and is_instance_valid(_model):
		var w: float = sin(_time * 5.2) * _beat  # (about one beat a second and a bit)
		_model.scale = _rest_scale * Vector3(1.0 + 0.018 * w, 1.0 - 0.03 * w, 1.0 + 0.018 * w)
	if not _working:
		return
	for part: Array in _parts:
		var mi: MeshInstance3D = part[0]
		var rest: Transform3D = part[1]
		var pivot: Vector3 = part[2]
		var kind: String = part[3]
		var r := Basis()
		match kind:
			"pound":
				r = Basis(Vector3(0, 1, 0).cross(Vector3(1, 0, 0)).normalized(), (0.5 + 0.5 * sin(_time * 4.2)) * 0.9 - 0.45)
			"spin_x":
				r = Basis(Vector3(1, 0, 0), -_time * 1.1)
			"spin_y":
				r = Basis(Vector3(0, 1, 0), _time * 0.8)
			"press":
				r = Basis(Vector3(0, 0, 1), sin(_time * 1.6) * 0.12)
			"sway":
				r = Basis(Vector3(1, 0, 0), sin(_time * 1.3) * 0.05)
		mi.transform = Transform3D(Basis(), pivot) * Transform3D(r, Vector3.ZERO) * Transform3D(Basis(), -pivot) * rest
