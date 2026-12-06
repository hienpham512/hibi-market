class_name LookDevCapture
extends Node
## Renders the look-dev comparison shots (docs/mvp-roadmap.md, Milestone 1):
## the default view through the day, all 4 corners, the closest and farthest
## zoom, by day and by night. Started by tools/capture_lookdev.sh
## (user argument --capture=<folder>); saves PNGs there and quits.

## [file name, corner, zoom (0 near .. 1 far), hour, pivot (x, z)]
const SHOTS: Array[Array] = [
	["01_default_morning", 0, 0.4, 9.0, Vector2(-0.5, 0.8)],
	["02_default_afternoon", 0, 0.4, 13.0, Vector2(-0.5, 0.8)],
	["03_default_golden_hour", 0, 0.4, 17.0, Vector2(-0.5, 0.8)],
	["04_default_omagatoki", 0, 0.4, 18.5, Vector2(-0.5, 0.8)],
	["05_default_night", 0, 0.4, 21.5, Vector2(-0.5, 0.8)],
	["06_default_dawn", 0, 0.4, 6.0, Vector2(-0.5, 0.8)],
	["07_corner1_afternoon", 1, 0.4, 13.0, Vector2(-0.5, 0.8)],
	["08_corner2_afternoon", 2, 0.4, 13.0, Vector2(-0.5, 0.8)],
	["09_corner3_afternoon", 3, 0.4, 13.0, Vector2(-0.5, 0.8)],
	["10_close_stall_afternoon", 0, 0.0, 13.0, Vector2(0.0, 0.3)],
	["11_close_stall_night", 0, 0.0, 21.5, Vector2(0.0, 0.3)],
	["12_close_stall_back", 2, 0.0, 13.0, Vector2(0.0, 0.0)],
	["13_close_tree", 0, 0.35, 13.0, Vector2(-0.7, -6.9)],
	["14_close_field", 3, 0.1, 13.0, Vector2(-5.5, 1.6)],
	["15_far_afternoon", 0, 1.0, 13.0, Vector2(-0.5, 0.8)],
	["16_river_afternoon", 0, 0.35, 13.0, Vector2(0.0, 7.5)],
	["17_river_golden_hour", 0, 0.35, 17.0, Vector2(0.0, 7.5)],
	["18_river_omagatoki", 0, 0.35, 18.5, Vector2(0.0, 7.5)],
	["19_river_night", 0, 0.35, 21.5, Vector2(0.0, 7.5)],
	["20_river_steps_close", 0, 0.0, 10.0, Vector2(0.0, 6.6)],
	["21_river_corner2", 2, 0.4, 13.0, Vector2(0.0, 7.5)],
	["22_willow_golden_hour", 0, 0.15, 17.0, Vector2(-6.0, 6.0)],
	["23_river_night_close", 0, 0.1, 21.5, Vector2(-3.5, 6.4)],
	["24_close_customer", 0, 0.0, 10.0, Vector2(0.6, 1.2)],
	["25_close_customer_corner3", 3, 0.0, 10.0, Vector2(0.6, 1.2)],
	["26_close_kitsune_night", 0, 0.0, 21.5, Vector2(-0.8, 1.4)],
	["27_close_kitsune_corner3_night", 3, 0.0, 21.5, Vector2(-0.8, 1.4)],
	["28_kitsune_fox_form_night", 0, 0.0, 21.5, Vector2(-0.8, 1.4)],
	["29_close_customer_male", 0, 0.0, 10.0, Vector2(-1.4, 2.0)],
]
const SETTLE_FRAMES: int = 12
## A covered window may stop drawing on macOS; a shot equal to the previous one
## is drawn again this many times before it is reported as stale.
const STALE_RETRIES: int = 5

var _last_frame: PackedByteArray = PackedByteArray()



## Shots to render (user argument --only=16,17,22: by number prefix); empty = all.
static func requested_shots() -> PackedStringArray:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			return arg.trim_prefix("--only=").split(",", false)
	return PackedStringArray()


static func requested_folder() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			return arg.trim_prefix("--capture=")
	return ""


func run(lookdev: LookDev, folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	lookdev.camera.input_enabled = false
	# characters hold their first spot so every capture is the same, turned
	# three-quarters toward the default camera to show their faces
	for character: MarketCharacter in [lookdev.customer, lookdev.customer_male, lookdev.spirit]:
		character.walk(PackedVector3Array())
		character.face_point = Vector3.INF
		character.rotation.y = MarketCamera.DEFAULT_YAW - 0.35
	lookdev.spirit.walk_as_animal = false  # the shots choose its form
	var only: PackedStringArray = requested_shots()
	for shot: Array in SHOTS:
		if not only.is_empty() and not only.has((shot[0] as String).get_slice("_", 0)):
			continue
		var cam: MarketCamera = lookdev.camera
		cam.corner = shot[1]
		cam.target_zoom = shot[2]
		var pivot: Vector2 = shot[4]
		cam.target_position = Vector3(pivot.x, 0, pivot.y)
		cam.snap()
		lookdev.set_hour(shot[3])
		lookdev.lighting.camera_yaw = cam.yaw()
		lookdev.lighting.apply_now()
		for character: MarketCharacter in [lookdev.customer, lookdev.customer_male, lookdev.spirit]:
			character.snap_presence()
		lookdev.spirit.transform_to((shot[0] as String).contains("fox_form"), true)
		for i: int in SETTLE_FRAMES:
			await get_tree().process_frame
		var image: Image = await _fresh_frame(shot[0])
		var path: String = folder.path_join(shot[0] + ".png")
		image.save_png(path)
		print("captured ", path)
	get_tree().quit()


## Forces a draw and grabs it; retries when the picture equals the previous
## shot (the window was not drawing), and says so loudly if it stays stale.
func _fresh_frame(shot_name: String) -> Image:
	var image: Image
	for attempt: int in STALE_RETRIES + 1:
		RenderingServer.force_draw(true, 0.0)
		await RenderingServer.frame_post_draw
		image = get_viewport().get_texture().get_image()
		if image.get_data() != _last_frame:
			break
		if attempt == STALE_RETRIES:
			push_error("LookDevCapture: %s looks identical to the previous shot (the window did not draw)" % shot_name)
	_last_frame = image.get_data()
	return image
