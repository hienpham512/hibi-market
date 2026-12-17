extends SceneTree
## D1091: the fish shadow's motion, frame by frame, on the owner's save: a cast on the farm's water, the shadow's way,
## turn and tail beat logged each frame (jumps flagged), and a strip of stills round it (docs/screenshots/d1091_*.png).
var frame: int = 0
var pl
var cast
var last_pos := Vector3.INF
var last_yaw: float = 0.0
var shots: Array[Image] = []
var worst_turn: float = 0.0
var worst_jump: float = 0.0
var phases: Dictionary = {}
var last_us: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.queue_free()
	if frame == 120:
		pl.switch_to(&"farm")
	if frame == 260:
		var farm = pl.places[&"farm"]
		var parts: Dictionary = load("res://src/features/economy/market_rules.gd").farm_water_plots(farm.terrain)
		var part: String = String(parts.keys()[0])
		var shore: Vector3 = pl.play._part_shore(farm, part)
		var c2: Vector2 = parts[part].centre
		var out := Vector3(c2.x - shore.x, 0, c2.y - shore.z)
		cast = load("res://src/features/waters/fishing_cast.gd").new()
		cast.stand = Vector3(shore.x, farm.terrain.height(shore.x, shore.z), shore.z)
		cast.into = cast.stand + out.normalized() * minf(out.length(), 4.0)
		cast.shadow_size = "large"
		farm.add_child(cast)
	if frame > 300 and frame % 30 == 0:
		for n in root.find_children("*", "CanvasLayer", true, false):
			n.visible = false
	if cast == null or frame < 262:
		return false
	var now_us: int = Time.get_ticks_usec()
	var real_d: float = (now_us - last_us) / 1000000.0 if last_us > 0 else delta
	last_us = now_us
	delta = real_d
	var sh: MeshInstance3D = cast._shadow
	if sh != null and sh.visible:
		var p: Vector3 = sh.global_position
		var yaw: float = sh.rotation.y
		var ph: String = String(cast._phase)
		phases[ph] = int(phases.get(ph, 0)) + 1
		if last_pos != Vector3.INF:
			var turn: float = rad_to_deg(absf(angle_difference(last_yaw, yaw))) / maxf(delta, 0.001)  # (°/s)
			var jump: float = Vector2(p.x - last_pos.x, p.z - last_pos.z).length() / maxf(delta, 0.001)  # (m/s)
			var head: Vector3 = -sh.global_transform.basis.z.normalized()
			var mv := Vector3(p.x - last_pos.x, 0, p.z - last_pos.z)
			var along: float = mv.normalized().dot(head) if mv.length() > 0.002 else 1.0
			if ph != "bite":
				worst_turn = maxf(worst_turn, turn)
				worst_jump = maxf(worst_jump, jump)
			if frame % 6 == 0 or turn > 450.0 or along < -0.3:
				var mat := sh.material_override as ShaderMaterial
				print("F%d %s speed=%.2fm/s turn=%.0f°/s along=%.2f amp=%.3f beat=%.2f%s" % [frame, ph, jump, turn, along,
					float(mat.get_shader_parameter(&"amp")), float(cast._swim_speed),
					("  <-- turn jump d=%.3f ts=%.2f goal=%.2f yaw=%.2f" % [delta, Engine.time_scale, cast._yaw_goal, yaw]) if turn > 450.0 else ("  <-- backwards" if along < -0.3 else "")])
		last_pos = p
		last_yaw = yaw
		if ph == "nibble" and not has_meta("full"):
			set_meta("full", true)
			root.get_texture().get_image().save_png("res://docs/screenshots/d1091_full.png")
		if frame % 10 == 0 and shots.size() < 16 and frame % 20 == 0:
			var cam: Camera3D = cast._cam if cast._cam != null else root.get_viewport().get_camera_3d()
			var img: Image = root.get_texture().get_image()
			var r := Rect2i(Vector2i(500, 290) * img.get_size() / Vector2i(1280, 720), Vector2i(280, 200) * img.get_size() / Vector2i(1280, 720))
			if true:
				var crop: Image = img.get_region(r)
				crop.convert(Image.FORMAT_RGBA8)
				crop.resize(280, 200)
				shots.append(crop)
	if frame == 1700 or shots.size() >= 16 and cast._phase == "done" and not cast._shadow.visible:
		var sheet := Image.create(280 * 4, 200 * 4, false, Image.FORMAT_RGBA8)
		for i in shots.size():
			sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, Vector2i(280, 200)), Vector2i((i % 4) * 280, (i / 4) * 200))
		sheet.save_png("res://docs/screenshots/d1091_fish_shadow.png")
		print("DONE phases=", phases, " fastest turn (not bite)=%.0f°/s fastest swim=%.2f m/s" % [worst_turn, worst_jump])
		return true
	return false
