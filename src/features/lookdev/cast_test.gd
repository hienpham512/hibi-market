class_name CastTest
extends Node3D
## The cast pipeline test (docs/progress/m1-cast-test.md): the look-dev world (stall, river, lanterns, light through
## the day) with every cast character in data/characters/ (CastCharacterData, made by tools/blender/cast_character.py):
## a line-up in two rows of LINE_ROW with a height chart beside the sweets stall, and WALKER_COUNT customers who walk
## the path to the stall, look over the goods, buy (happy), and go and sit on the bench, then leave and come back.
## Not gameplay: a test scene. Each character's walking speed (the speed that keeps its planted foot still) and seat
## height come from its data.
##
## Camera (TestCamera): wheel or pinch / two-finger scroll = zoom, right-drag or Option + drag = turn and tilt,
## middle-drag or Shift + drag or W A S D = pan, Q / E turn, R / F tilt, Z / X zoom, Home = back to the start.
## Keys: [ and ] move the hour, 1 / 2 / 3 morning / golden hour / night, T toggles the stress test (all 24 walking).
## Capture: tools/capture_cast_test.sh (user argument --cast-capture=<folder>).

const LOOKDEV: PackedScene = preload("res://src/features/lookdev/lookdev.tscn")
const CHARACTERS: String = "res://data/characters"
## The line-up beside the stall: rows of LINE_ROW (x from LINE_START, LINE_STEP apart; the second row LINE_BACK
## behind), facing the default camera.
const LINE_START: Vector3 = Vector3(1.9, 0, 1.25)
const LINE_STEP: float = 0.5
const LINE_ROW: int = 12
const LINE_BACK: float = 1.35
## Walkers on the story path: every n-th character, so the six cover the classes.
const WALKER_COUNT: int = 6
const CHART_HEIGHT: float = 1.5
## The path: from the river street to the stall's counter, the bench, and back.
const ENTRY: Vector3 = Vector3(4.2, 0, 4.6)
const COUNTER_SPOTS: Array[Vector3] = [Vector3(-0.55, 0, 1.25), Vector3(0.15, 0, 1.3), Vector3(0.85, 0, 1.25)]
const BENCH_AT: Vector3 = Vector3(-2.7, 0, 2.5)
const BENCH_LENGTH: float = 1.5
const BENCH_HEIGHT: float = 0.13
const LOOK_SECONDS: float = 3.0
const BUY_SECONDS: float = 1.6
const SIT_SECONDS: float = 6.0
const STRESS_COUNT: int = 24
const HOURS: Array[float] = [8.5, 17.0, 21.5]

var world: LookDev
## Every character's data, in id order.
var cast: Array[CastCharacterData] = []
## The walkers on the path (the story), everyone in the line-up, and the stress test's walkers.
var walkers: Array[MarketCharacter] = []
var line_up: Array[MarketCharacter] = []
var stress: Array[MarketCharacter] = []
var _story: Array[Dictionary] = []
var _hud: Label
## The free camera (live runs; captures use the market camera).
var free_camera: TestCamera
## True while a capture holds everyone in place (the story stops).
var staged: bool = false
## The names over the heads (N).
var name_tags_shown: bool = true


func _ready() -> void:
	world = LOOKDEV.instantiate() as LookDev
	add_child(world)
	for old: MarketCharacter in [world.customer, world.customer_male, world.spirit]:  # the old placeholders out
		old.queue_free()
	cast = load_cast(requested_groups())
	for row: int in ceili(cast.size() / float(LINE_ROW)):
		_build_chart(LINE_START + Vector3(0, 0, -LINE_BACK * row), mini(LINE_ROW, cast.size() - row * LINE_ROW))
	_build_bench()
	for i: int in cast.size():
		var standing := _character(cast[i], line_spot(i))
		standing.rotation.y = MarketCamera.DEFAULT_YAW
		line_up.append(standing)
	var every: int = maxi(1, cast.size() / WALKER_COUNT)
	for i: int in mini(WALKER_COUNT, cast.size()):
		var walker := _character(cast[i * every], ENTRY + Vector3(0.3 * i, 0, 0.25 * (i % 2)))
		walkers.append(walker)
		_story.append({"state": &"wait", "time": 3.0 * i, "spot": i % COUNTER_SPOTS.size(), "seat": i % 3})
	_build_hud()
	world.camera.target_position = Vector3(1.2, 0, 1.6)
	world.camera.target_zoom = 0.25
	world.camera.snap()
	var folder: String = CastTestCapture.requested_folder()
	if folder.is_empty():  # live: the free camera, the market camera stays still
		world.camera.input_enabled = false
		free_camera = TestCamera.new()
		free_camera.name = "TestCamera"
		add_child(free_camera)
		free_camera.set_view(Vector3(1.2, 0, 1.8), 9.0, MarketCamera.DEFAULT_YAW, 30.0)
	else:
		var capture := CastTestCapture.new()
		add_child(capture)
		capture.run.call_deferred(self, folder)


func _process(delta: float) -> void:
	if not staged:
		for i: int in walkers.size():
			_step_story(i, delta)
	if _hud != null:
		_hud.text = ("Cast test   %d fps   T stress test (%d more)   N names   V character viewer   M market   [ ] hour, 1 2 3 morning / golden hour / night\n"
			+ "Zoom: wheel, pinch or Z / X   Turn and tilt: right-drag, Option + drag or Q E R F   Pan: W A S D, Shift + drag   Home: reset") % [
			Engine.get_frames_per_second(), stress.size()]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			world.set_hour(HOURS[key.keycode - KEY_1])
		KEY_T:
			set_stress(stress.is_empty())
		KEY_N:
			set_name_tags(not name_tags_shown)
		KEY_V:  # the character viewer (pick any character, turn, zoom, play its animations)
			get_tree().change_scene_to_file("res://src/features/lookdev/cast_viewer.tscn")
		KEY_M:  # back to the market
			get_tree().change_scene_to_file("res://src/features/places/places.tscn")


## The story of one walker: in from the river street, to a spot at the counter, look over the goods, buy (happy),
## to the bench, sit a while, back out to the street, and again.
func _step_story(i: int, delta: float) -> void:
	var c: MarketCharacter = walkers[i]
	var s: Dictionary = _story[i]
	s.time = float(s.time) - delta
	match s.state:
		&"wait":
			if s.time <= 0.0:
				_go(c, s, COUNTER_SPOTS[s.spot] + Vector3(0, 0, 0.0), &"to_counter")
		&"to_counter":
			if _arrived(c, s):
				c.face_point = COUNTER_SPOTS[s.spot] + Vector3(0, 0, -2.0)
				c.play_action(&"look")
				s.state = &"look"
				s.time = LOOK_SECONDS
		&"look":
			if s.time <= 0.0:
				c.play_action(&"buy")
				s.state = &"buy"
				s.time = BUY_SECONDS
		&"buy":
			if s.time <= 0.0:
				c.stop_action()
				_go(c, s, seat_point(s.seat), &"to_bench")
		&"to_bench":
			if _arrived(c, s):
				sit_down(c, s.seat)
				s.state = &"sit"
				s.time = SIT_SECONDS
		&"sit":
			if s.time <= 0.0:
				stand_up(c)
				_go(c, s, ENTRY + Vector3(0.3 * i, 0, 0.0), &"leave")
		&"leave":
			if _arrived(c, s):
				s.state = &"wait"
				s.time = 2.0
				s.spot = (int(s.spot) + 1) % COUNTER_SPOTS.size()
				s.seat = (int(s.seat) + 1) % 3


func _go(c: MarketCharacter, s: Dictionary, to: Vector3, state: StringName) -> void:
	c.face_point = Vector3.INF
	c.walk(PackedVector3Array([to]))
	s.target = to
	s.state = state


func _arrived(c: MarketCharacter, s: Dictionary) -> bool:
	var to: Vector3 = s.target
	return Vector2(c.position.x - to.x, c.position.z - to.z).length() <= MarketCharacter.ARRIVED * 1.5


## Where seat `n` of the bench is (on the bench, at the ground).
func seat_point(n: int) -> Vector3:
	return BENCH_AT + Vector3((n - 1) * BENCH_LENGTH / 3.0, 0, 0.12)


## Sits on the bench: its seat height raised or lowered to the bench's, facing out (+Z).
func sit_down(c: MarketCharacter, seat: int) -> void:
	c.walk(PackedVector3Array())
	c.position = seat_point(seat)
	c.position.y = BENCH_HEIGHT - (c.get_meta(&"data") as CastCharacterData).seat_height_m
	c.rotation.y = 0.0
	c.face_point = Vector3.INF
	c.play_action(&"sit")


func stand_up(c: MarketCharacter) -> void:
	c.stop_action()
	c.position.y = 0.0


## Turns the stress test on or off: STRESS_COUNT more customers (each cast character once) wandering at once.
func set_stress(on: bool) -> void:
	for c: MarketCharacter in stress:
		c.queue_free()
	stress.clear()
	if not on:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for n: int in STRESS_COUNT:
		var points := PackedVector3Array()
		for k: int in 4:
			points.append(Vector3(rng.randf_range(-4.5, 5.0), 0, rng.randf_range(1.6, 5.0)))
		var c := _character(cast[n % cast.size()], points[0])
		c.pause_seconds = rng.randf_range(0.5, 2.0)
		c.walk(points)
		stress.append(c)


## The groups to show (user argument --cast-group=sf: the ids' first letters, or ids: c01_hana,s05_ryo; c customers, s sellers, f farm
## workers, x special, y spirits, h helpers, a animals, e market events); "" for everyone.
static func requested_groups() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--cast-group="):
			return arg.trim_prefix("--cast-group=")
	return ""


## Every CastCharacterData in data/characters (of `groups`, see requested_groups; "" for all), in id order.
static func load_cast(groups: String = "") -> Array[CastCharacterData]:
	var out: Array[CastCharacterData] = []
	var files: PackedStringArray = ResourceLoader.list_directory(CHARACTERS)
	var names: Array = Array(files)
	names.sort()
	for file: String in names:
		var wanted: bool = groups.is_empty() or (groups.contains(file.get_basename()) if groups.contains("_")
			else groups.contains(file.left(1)))  # (ids, comma-separated, or group letters)
		if file.ends_with(".tres") and wanted:  # (only the wanted ones are loaded)
			var data := load(CHARACTERS.path_join(file)) as CastCharacterData
			if data != null and data.model != null:
				out.append(data)
	return out


## Where character `i` stands in the line-up.
func line_spot(i: int) -> Vector3:
	return LINE_START + Vector3(LINE_STEP * (i % LINE_ROW), 0, -LINE_BACK * (i / LINE_ROW))


func _character(data: CastCharacterData, at: Vector3) -> MarketCharacter:
	var c := MarketCharacter.new()
	c.name = String(data.id)
	c.set_meta(&"id", String(data.id))
	c.set_meta(&"data", data)
	c.model_scene = data.model
	c.lighting = world.lighting
	c.walk_speed = data.walk_speed_m_s
	c.still_face = data.still_face
	if not data.special_face.is_empty():
		c.special_face = MarketCharacter.FaceExpression.get(String(data.special_face), MarketCharacter.FaceExpression.HAPPY)
	c.shadow_size = 0.42 * data.height_m
	c.position = at
	add_child(c)
	if not data.effects.is_empty():  # its spirit effects (data only)
		c.add_child(SpiritEffects.from_data(data))
	c.add_child(_name_tag(data))
	return c


## A name over the head, to tell the cast apart while testing (the owner, 7 Dec): its name and id, always facing the
## camera, drawn over everything; N shows or hides them (hidden in the capture pictures).
func _name_tag(data: CastCharacterData) -> Label3D:
	var tag := Label3D.new()
	tag.name = "NameTag"
	tag.text = "%s\n%s" % [tr(data.display_name), data.id]
	tag.line_spacing = -6.0
	tag.position = Vector3(0, data.height_m * 1.08 + 0.12, 0)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.pixel_size = 0.0032  # (in the world: over each head, smaller further away)
	tag.font_size = 28
	tag.outline_size = 8
	tag.modulate = Color(1.0, 0.97, 0.88)
	tag.outline_modulate = Color(0.25, 0.16, 0.1)
	tag.add_to_group(&"name_tags")
	tag.visible = name_tags_shown and (CastTestCapture.requested_folder().is_empty()
		or OS.get_cmdline_user_args().has("--show-names"))
	return tag


## Shows or hides every name tag.
func set_name_tags(shown: bool) -> void:
	name_tags_shown = shown
	for tag: Node in get_tree().get_nodes_in_group(&"name_tags"):
		(tag as Label3D).visible = shown


## A height chart behind a row of `count`: a line every 0.25 m up to CHART_HEIGHT, labelled every 0.5 m.
func _build_chart(row_start: Vector3, count: int) -> void:
	var length: float = LINE_STEP * (count - 1) + 0.9
	var chart := Node3D.new()
	chart.name = "HeightChart"
	chart.position = row_start + Vector3(-0.45, 0, -0.32)
	add_child(chart)
	var wood := _flat(Color(0.55, 0.38, 0.24))
	var line := _flat(Color(0.33, 0.22, 0.16))
	for end: float in [0.0, length]:
		chart.add_child(_box(Vector3(0.04, CHART_HEIGHT + 0.08, 0.04), Vector3(end, (CHART_HEIGHT + 0.08) / 2.0, 0), wood))
	var steps: int = int(round(CHART_HEIGHT / 0.25))
	for n: int in range(1, steps + 1):
		var h: float = n * 0.25
		var major: bool = n % 2 == 0
		chart.add_child(_box(Vector3(length, 0.012 if major else 0.006, 0.01), Vector3(length / 2.0, h, 0), line))
		if major:
			var label := Label3D.new()
			label.text = "%.1f m" % h
			label.font_size = 64
			label.pixel_size = 0.003
			label.modulate = Color(0.3, 0.2, 0.15)
			label.outline_size = 8
			label.outline_modulate = Color(0.98, 0.95, 0.88)
			label.position = Vector3(-0.2, h, 0.02)
			label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			chart.add_child(label)
			var right := label.duplicate() as Label3D
			right.position = Vector3(length + 0.2, h, 0.02)
			chart.add_child(right)


## A low wooden bench (a blockout: the cast's sitting pose puts the hips this high, see BENCH_HEIGHT).
func _build_bench() -> void:
	var bench := Node3D.new()
	bench.name = "Bench_blockout"
	bench.position = BENCH_AT
	add_child(bench)
	var wood := _flat(Color(0.62, 0.44, 0.28))
	bench.add_child(_box(Vector3(BENCH_LENGTH, 0.04, 0.3), Vector3(0, BENCH_HEIGHT - 0.02, 0), wood))
	for x: float in [-BENCH_LENGTH / 2.0 + 0.1, BENCH_LENGTH / 2.0 - 0.1]:
		bench.add_child(_box(Vector3(0.06, BENCH_HEIGHT - 0.04, 0.24), Vector3(x, (BENCH_HEIGHT - 0.04) / 2.0, 0), wood))


static func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	m.mesh = box
	m.position = at
	m.material_override = material
	return m


static func _flat(colour: Color) -> Material:
	var source := StandardMaterial3D.new()
	source.albedo_color = colour
	source.resource_name = "Wood"
	return ToonMaterials.material_for(ToonMaterials.parse("Wood__grain"), source)


## Shows or hides the help text (captures hide it).
func set_hud_visible(on: bool) -> void:
	if _hud != null:
		(_hud.get_parent().get_parent() as CanvasLayer).visible = on
	for layer: Node in world.find_children("*", "CanvasLayer", false, false):  # the look-dev's clock
		(layer as CanvasLayer).visible = on


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override(&"panel", UiStyle.world_pill())
	pill.position = Vector2(12, 44)
	layer.add_child(pill)
	_hud = UiStyle.label("", 11, UiStyle.WORLD_TEXT)
	_hud.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pill.add_child(_hud)
