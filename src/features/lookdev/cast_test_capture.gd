class_name CastTestCapture
extends Node
## Renders the cast test's pictures (tools/capture_cast_test.sh; user argument --cast-capture=<folder>): the line-up
## of the whole cast at the height chart beside the stall and the market with the walkers, from the market camera
## (morning, golden hour, night; a closer look at each row); a face close-up of every character (neutral and happy,
## morning and night); and the stress test (STRESS_COUNT more customers walking at once, frame times measured with
## vsync off). Saves PNGs and stress.json there, then quits.

## [name, corner, zoom (0 near .. 1 far), hour, pivot (x, z)]
const SHOTS: Array[Array] = [
	["lineup_morning", 0, 0.62, 8.5, Vector2(4.6, 0.7)],
	["lineup_golden", 0, 0.62, 17.0, Vector2(4.6, 0.7)],
	["lineup_night", 0, 0.62, 21.5, Vector2(4.6, 0.7)],
	["lineup_front_row_morning", 0, 0.22, 8.5, Vector2(4.6, 1.3)],
	["lineup_back_row_morning", 0, 0.22, 8.5, Vector2(4.6, -0.05)],
	["lineup_corner1_morning", 1, 0.62, 8.5, Vector2(4.6, 0.7)],
	["market_default_morning", 0, 0.4, 8.5, Vector2(-0.6, 1.9)],
	["market_default_night", 0, 0.4, 21.5, Vector2(-0.6, 1.9)],
	["market_close_counter_morning", 0, 0.0, 8.5, Vector2(0.1, 1.35)],
	["market_close_bench_golden", 0, 0.0, 17.0, Vector2(-2.7, 2.6)],
]
const FACE_HOURS: Array[float] = [9.0, 21.5]
const TURNTABLE_FRAMES: int = 12
const SETTLE_FRAMES: int = 10
const STALE_RETRIES: int = 5
const STRESS_WARMUP: float = 2.0
const STRESS_SECONDS: float = 8.0

var _last_frame: PackedByteArray = PackedByteArray()
var _frame_times: PackedFloat32Array = PackedFloat32Array()
var _measuring: bool = false


static func requested_folder() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--cast-capture="):
			return arg.trim_prefix("--cast-capture=")
	return ""


func _process(delta: float) -> void:
	if _measuring:
		_frame_times.append(delta)


func run(test: CastTest, folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var cam: MarketCamera = test.world.camera
	cam.input_enabled = false
	test.set_hud_visible(false)
	_stage(test)
	if OS.get_cmdline_user_args().has("--specials-only"):  # each character's own act, a few frames each (clips)
		await _specials(test, folder)
		get_tree().quit()
		return
	var faces_only: bool = OS.get_cmdline_user_args().has("--faces-only")
	for shot: Array in ([] if faces_only else SHOTS):
		cam.corner = shot[1]
		cam.target_zoom = shot[2]
		var pivot: Vector2 = shot[4]
		cam.target_position = Vector3(pivot.x, 0, pivot.y)
		cam.snap()
		test.world.set_hour(shot[3])
		test.world.lighting.camera_yaw = cam.yaw()
		test.world.lighting.apply_now()
		for i: int in SETTLE_FRAMES:
			await get_tree().process_frame
		await _save(folder, shot[0])
	# face close-ups: one character at a time (the others stepped far away), its own camera in front of its face
	# (the market camera's closest zoom is too far to judge a face): neutral and happy, morning and night
	var homes: Array[Vector3] = []
	for c: MarketCharacter in test.line_up + test.walkers:
		homes.append(c.position)
		c.position += Vector3(0, -50, 0)
	var eye := Camera3D.new()
	eye.fov = 22.0
	add_child(eye)
	eye.current = true
	var front: float = MarketCamera.DEFAULT_YAW
	var toward := Vector3(sin(front), 0, cos(front))
	for hour: float in FACE_HOURS:
		test.world.set_hour(hour)
		test.world.lighting.camera_yaw = front
		test.world.lighting.apply_now()
		for i: int in test.line_up.size():
			var c: MarketCharacter = test.line_up[i]
			c.position = homes[i]
			c.rotation.y = front
			var id: String = c.get_meta(&"id")
			var height: float = (c.get_meta(&"data") as CastCharacterData).height_m
			await get_tree().process_frame
			var face: Vector3 = c.head_position()
			face = c.position + Vector3(0, height * 0.8, 0) if face == Vector3.INF else face + Vector3(0, height * 0.1, 0)
			eye.position = face + toward * height * 1.5 + Vector3(0, height * 0.05, 0)
			eye.look_at(face)
			var when: String = "day" if hour < 12.0 else "night"
			for expression: int in [MarketCharacter.FaceExpression.NEUTRAL, MarketCharacter.FaceExpression.HAPPY]:
				c.set_expression(expression as MarketCharacter.FaceExpression)
				for f: int in SETTLE_FRAMES:
					await get_tree().process_frame
				var mood: String = "happy" if expression == MarketCharacter.FaceExpression.HAPPY else "neutral"
				await _save(folder, "face_%s_%s_%s" % [id, when, mood])
			c.set_expression(MarketCharacter.FaceExpression.NEUTRAL)
			if hour < 12.0:  # and as the game camera sees it: from above and to the side (hair in front of the face)
				var side := toward.rotated(Vector3.UP, deg_to_rad(35.0))
				var at: Vector3 = face - Vector3(0, height * 0.12, 0)  # (the eyes, not the crown)
				eye.position = at + side * height * 1.3 + Vector3(0, height * 0.9, 0)
				eye.look_at(at)
				for f: int in SETTLE_FRAMES:
					await get_tree().process_frame
				await _save(folder, "angle_%s" % id)
			c.position += Vector3(0, -50, 0)
	eye.queue_free()
	cam.camera.current = true
	var n: int = 0
	for c: MarketCharacter in test.line_up + test.walkers:
		c.position = homes[n]
		n += 1
	if faces_only:
		get_tree().quit()
		return
	# the stress test: the walkers walk their story, the whole cast stands in the line-up, STRESS_COUNT more wander
	# (each character once); frame times with vsync off
	test.staged = false
	_unstage(test)
	test.world.set_hour(10.0)
	cam.corner = 0
	cam.target_zoom = 0.55
	cam.target_position = Vector3(0.2, 0, 2.6)
	cam.snap()
	test.world.lighting.camera_yaw = cam.yaw()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var base: Dictionary = await _measure()
	test.set_stress(true)
	var loaded: Dictionary = await _measure()
	await _save(folder, "stress_%d" % test.stress.size())
	var result := {"customers_baseline": test.walkers.size() + test.line_up.size(), "baseline": base,
		"customers_stress": test.walkers.size() + test.line_up.size() + test.stress.size(), "stress": loaded,
		"window": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y],
		"renderer": RenderingServer.get_video_adapter_name(), "note": "measured with the Godot editor open on the same Mac"}
	var file := FileAccess.open(folder.path_join("stress.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	file.close()
	print("stress ", JSON.stringify(result))
	get_tree().quit()


func _measure() -> Dictionary:
	var t: float = 0.0
	while t < STRESS_WARMUP:
		await get_tree().process_frame
		t += get_process_delta_time()
	_frame_times.clear()
	_measuring = true
	t = 0.0
	while t < STRESS_SECONDS:
		await get_tree().process_frame
		t += get_process_delta_time()
	_measuring = false
	var times: Array = Array(_frame_times)
	times.sort()
	var total: float = 0.0
	for x: float in times:
		total += x
	return {"frames": times.size(), "avg_fps": snappedf(times.size() / maxf(total, 0.001), 0.1),
		"avg_ms": snappedf(1000.0 * total / maxf(times.size(), 1), 0.01),
		"p99_ms": snappedf(1000.0 * float(times[int(times.size() * 0.99)]), 0.01) if times.size() > 0 else 0.0,
		"worst_ms": snappedf(1000.0 * float(times[-1]), 0.01) if times.size() > 0 else 0.0}


## The walkers held in one moment of the story: two looking over the goods and buying at the counter, two walking
## up, two sitting on the bench.
func _stage(test: CastTest) -> void:
	test.staged = true
	var w: Array[MarketCharacter] = test.walkers
	if w.size() < 6:  # (a few characters only, by id: no market story to stage)
		return
	var counter: Array[Vector3] = CastTest.COUNTER_SPOTS
	_hold(w[0], counter[1], Vector3(counter[1].x, 0, -1.0), &"look")
	_hold(w[5], counter[0], Vector3(counter[0].x, 0, -1.0), &"buy")
	_hold(w[1], Vector3(1.9, 0, 2.7), Vector3(0.0, 0, 1.6), &"")
	w[1].walk_in_place = true
	_hold(w[2], Vector3(1.15, 0, 2.15), Vector3(0.5, 0, 1.3), &"")
	w[2].walk_in_place = true
	test.sit_down(w[3], 0)
	test.sit_down(w[4], 2)


func _unstage(test: CastTest) -> void:
	for c: MarketCharacter in test.walkers:
		c.walk_in_place = false
		test.stand_up(c)


func _hold(c: MarketCharacter, at: Vector3, look_at: Vector3, action: StringName) -> void:
	c.walk(PackedVector3Array())
	c.position = at
	var d: Vector3 = look_at - at
	c.rotation.y = atan2(d.x, d.z)
	c.face_point = Vector3.INF
	if action != &"":
		c.play_action(action)


func _save(folder: String, shot_name: String) -> void:
	var image: Image
	for attempt: int in STALE_RETRIES + 1:
		RenderingServer.force_draw(true, 0.0)
		await RenderingServer.frame_post_draw
		image = get_viewport().get_texture().get_image()
		if image.get_data() != _last_frame:
			break
		if attempt == STALE_RETRIES:
			push_error("CastTestCapture: %s looks identical to the previous shot" % shot_name)
	_last_frame = image.get_data()
	image.save_png(folder.path_join(shot_name + ".png"))
	print("captured ", shot_name)


## Each character alone, from the front and a little to the side, playing its "special" act (its signature move):
## SPECIAL_FRAMES frames SPECIAL_STEP seconds apart, by day (night for the spirits, so their glow shows).
const SPECIAL_FRAMES: int = 10
const SPECIAL_STEP: float = 0.12
const SPECIAL_SPOT: Vector3 = Vector3(6.0, 0, 4.0)


func _specials(test: CastTest, folder: String) -> void:
	var homes: Array[Vector3] = []
	for c: MarketCharacter in test.line_up + test.walkers:
		homes.append(c.position)
		c.position += Vector3(0, -50, 0)
	var eye := Camera3D.new()
	eye.fov = 30.0
	add_child(eye)
	eye.current = true
	var front: float = MarketCamera.DEFAULT_YAW
	var toward := Vector3(sin(front), 0, cos(front)).rotated(Vector3.UP, deg_to_rad(25.0))
	for i: int in test.line_up.size():
		var c: MarketCharacter = test.line_up[i]
		var id: String = c.get_meta(&"id")
		var height: float = (c.get_meta(&"data") as CastCharacterData).height_m
		test.world.set_hour(21.5 if id.begins_with("y") or id == "x06_ferryman" else 10.0)
		test.world.lighting.camera_yaw = front
		test.world.lighting.apply_now()
		c.position = SPECIAL_SPOT  # (on open grass: the stall and bench hid some at their line-up spots)
		c.rotation.y = front
		var mid: Vector3 = c.position + Vector3(0, height * 0.55, 0)
		eye.position = mid + toward * height * 2.6 + Vector3(0, height * 0.5, 0)
		eye.look_at(mid)
		c.play_action(&"special")
		for f: int in SETTLE_FRAMES:
			await get_tree().process_frame
		for n: int in SPECIAL_FRAMES:
			await get_tree().create_timer(SPECIAL_STEP).timeout
			await _save(folder, "special_%s_%02d" % [id, n])
		c.stop_action()
		c.position = homes[i] + Vector3(0, -50, 0)
	eye.queue_free()

