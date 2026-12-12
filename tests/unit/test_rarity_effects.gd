extends "res://tests/test_case.gd"
## Customer rarity pieces (docs/rarity.md sections 1-2): arrivals, name plates, idle auras and the entry point
## (CustomerRarity), all from the tiers' data.

const TIERS: Array[String] = ["common", "uncommon", "rare", "epic", "mythic", "legendary"]
## What each arrival spawns (child names), per tier.
const PIECES: Dictionary[String, Array] = {
	"uncommon": ["Leaves"],
	"rare": ["Sparkles"],
	"epic": ["Sparkles", "Sound_chime"],
	"mythic": ["Petals", "Glints", "Sound_wind_chime"],
	"legendary": ["Column", "Bloom", "Pillar", "Light", "Sound_legendary"],
}

var _holder: Node3D


func before_each() -> void:
	_holder = Node3D.new()
	_holder.name = "RarityTestHolder"
	tree.root.add_child(_holder)


func after_each() -> void:
	for node: Node in tree.root.get_children():
		if node is ArrivalToast:
			node.free()
	if is_instance_valid(_holder):
		_holder.free()
	var audio: Node = tree.root.get_node_or_null(^"Audio")
	if audio != null:
		audio.set(&"music_duck_db", 0.0)


func _tier(tier_name: String) -> RarityTier:
	return load("res://data/rarity/%s.tres" % tier_name) as RarityTier


func _profile(tier_name: String, night: bool = false, guest_name: String = "Guest") -> CustomerProfile:
	var profile := CustomerProfile.new()
	profile.tier = _tier(tier_name)
	profile.night = night
	profile.character = CastCharacterData.new()
	profile.character.id = &"t01_guest"
	profile.character.display_name = guest_name
	profile.character.height_m = 1.3
	return profile


## A light stand-in character (no model): enough for plates, auras, arrivals and turning.
func _character(at: Vector3 = Vector3.ZERO) -> MarketCharacter:
	var character := MarketCharacter.new()
	_holder.add_child(character)
	character.position = at
	return character


func _arrival_in_holder() -> RarityArrival:
	for child: Node in _holder.get_children():
		if child is RarityArrival:
			return child as RarityArrival
	return null


func test_the_six_tiers_load() -> void:
	for tier_name: String in TIERS:
		assert_true(_tier(tier_name) != null, "%s loads" % tier_name)
	assert_eq(_tier("common").arrival, &"")
	assert_true(_tier("mythic").idle_aura and _tier("legendary").idle_aura)
	for tier_name: String in ["common", "uncommon", "rare", "epic"]:
		assert_false(_tier(tier_name).idle_aura, "%s has no aura" % tier_name)


func test_common_does_nothing_but_its_plate() -> void:
	var character := _character()
	var arrival: RarityArrival = CustomerRarity.present(_profile("common"), character)
	assert_true(arrival == null, "no arrival")
	assert_true(_arrival_in_holder() == null)
	assert_true(RarityArrival.play(_tier("common"), character) == null)
	assert_true(character.get_node_or_null(^"RarityAura") == null, "no aura")
	var plate := character.get_node_or_null(^"RarityPlate") as RarityPlate
	assert_true(plate != null, "a cream plate")
	assert_eq(plate.label.modulate, RarityPlate.DARK_TEXT, "dark text on cream")


func test_each_tier_builds_its_pieces() -> void:
	for tier_name: String in PIECES:
		var character := _character()
		var arrival: RarityArrival = CustomerRarity.present(_profile(tier_name), character)
		assert_true(arrival != null, "%s arrives" % tier_name)
		if arrival == null:
			continue
		for piece: String in PIECES[tier_name]:
			assert_true(arrival.get_node_or_null(NodePath(piece)) != null, "%s builds %s" % [tier_name, piece])
		assert_true(character.get_node_or_null(^"RarityPlate") != null, "%s has a plate" % tier_name)
		var aura := character.get_node_or_null(^"RarityAura") as RarityAura
		assert_eq(aura != null, tier_name in ["mythic", "legendary"], "%s aura" % tier_name)
		arrival.free()
		character.free()
		for node: Node in tree.root.get_children():
			if node is ArrivalToast:
				node.free()


func test_mythic_spirits_get_fox_fire() -> void:
	var character := _character()
	var arrival: RarityArrival = CustomerRarity.present(_profile("mythic", true), character)
	assert_true(arrival.get_node_or_null(^"Petals") == null, "no petals at night")
	for i: int in RarityArrival.FOXFIRE_FLAMES:
		assert_true(arrival.get_node_or_null(NodePath("Flame%d" % i)) is MeshInstance3D, "kitsunebi %d" % i)
	assert_true(arrival.get_node_or_null(^"Sparks") != null)
	assert_true(arrival.get_node_or_null(^"Sound_rin") != null, "the spirits' bell")


func test_arrival_starts_at_its_character_and_frees_itself() -> void:
	var character := _character(Vector3(2.0, 0.0, -1.0))
	var arrival: RarityArrival = RarityArrival.play(_tier("uncommon"), character)
	assert_true(arrival.global_position.is_equal_approx(character.global_position), "at its feet")
	assert_eq(arrival.get_parent(), _holder, "beside it, not under it")
	var ended: Array[bool] = []
	arrival.ended.connect(func() -> void: ended.append(true))
	var ref: WeakRef = weakref(arrival)
	arrival = null
	var gone: bool = await wait_until(func() -> bool: return ref.get_ref() == null, 5000)
	assert_true(gone, "it frees itself")
	assert_eq(ended.size(), 1, "and said so once")


func test_particle_budgets() -> void:
	for tier_name: String in PIECES:
		for night: bool in [false, true]:
			var character := _character()
			var arrival: RarityArrival = RarityArrival.play(_tier(tier_name), character, ArrivalContext.for_profile(_profile(tier_name, night)))
			var total: int = arrival._flames.size()
			for node: Node in arrival.find_children("*", "CPUParticles3D", true, false):
				total += (node as CPUParticles3D).amount
			assert_eq(total, arrival.particle_count, "%s counts its particles" % tier_name)
			assert_true(total > 0 and total <= RarityArrival.PARTICLE_BUDGET, "%s within budget: %d" % [tier_name, total])
			arrival.free()
			character.free()
	var aura: RarityAura = RarityAura.make(_tier("legendary"))
	_holder.add_child(aura)
	assert_true(aura.motes.amount <= 16, "a subtle aura")
	for node: Node in tree.root.get_children():
		if node is ArrivalToast:
			node.free()


func test_nearby_customers_turn_to_look() -> void:
	var guest := _character(Vector3.ZERO)
	var near := _character(Vector3(0.0, 0.0, 2.0))  # facing +Z, away from the guest
	var far := _character(Vector3(5.0, 0.0, 0.0))
	var walker := _character(Vector3(-1.5, 0.0, 0.0))
	walker.walk(PackedVector3Array([Vector3(-1.5, 0.0, 0.0), Vector3(-1.5, 0.0, 1.0)]))
	walker.face_point = Vector3(-1.5, 0.0, 9.0)
	var crowd: Array[MarketCharacter] = [guest, near, far, walker]
	var looked: Array[MarketCharacter] = RarityArrival.turn_nearby(guest.global_position, crowd, guest)
	assert_eq(looked.size(), 2, "only those within 3 m, never the guest")
	assert_true(near in looked and walker in looked and not far in looked)
	assert_eq(near.expression, MarketCharacter.FaceExpression.SURPRISED, "a surprised look")
	assert_true(walker.face_point.is_equal_approx(guest.global_position), "a waiting walker looks via its face point")
	await wait_until(func() -> bool: return false, 600)
	assert_near(absf(angle_difference(near.rotation.y, PI)), 0.0, 0.05, "turned toward the guest")
	var back: bool = await wait_until(func() -> bool: return near.expression == MarketCharacter.FaceExpression.NEUTRAL, 3000)
	assert_true(back, "its face back after about 2 s")
	assert_near(absf(angle_difference(near.rotation.y, 0.0)), 0.0, 0.01, "and turned back")
	assert_true(walker.face_point.is_equal_approx(Vector3(-1.5, 0.0, 9.0)), "the walker's own face point again")


func test_mythic_arrival_turns_the_crowd() -> void:
	var guest := _character()
	var near := _character(Vector3(1.0, 0.0, 1.0))
	var context := ArrivalContext.for_profile(_profile("mythic"), [guest, near] as Array[MarketCharacter])
	var arrival: RarityArrival = RarityArrival.play(_tier("mythic"), guest, context)
	assert_eq(arrival.turned, [near] as Array[MarketCharacter])
	var epic: RarityArrival = RarityArrival.play(_tier("epic"), guest, context)
	assert_true(epic.turned.is_empty(), "only Mythic and Legendary turn heads")


func test_toast_text() -> void:
	assert_eq(ArrivalToast.legendary_text("Nurarihyon"), "A legendary guest has arrived: Nurarihyon")
	var toast: ArrivalToast = ArrivalToast.show_for(ArrivalToast.legendary_text("Nurarihyon"), _tier("legendary"), _holder)
	var text := toast.find_child("Text", true, false) as Label
	assert_true(text != null and text.text == "A legendary guest has arrived: Nurarihyon")
	var badge := toast.find_child("Badge", true, false) as Label
	assert_true(badge != null and badge.text == "Legendary", "its badge: the tier's name outside Japanese")
	var ref: WeakRef = weakref(toast)
	toast = null
	var gone: bool = await wait_until(func() -> bool: return ref.get_ref() == null, 6000)
	assert_true(gone, "it goes away on its own")


func test_legendary_dims_music_brightens_lanterns_hints_and_toasts() -> void:
	var lighting := DayLighting.new()
	lighting.fixed_hour = 22.0
	_holder.add_child(lighting)
	lighting.add_lantern(Vector3(1, 1, 1))
	var camera := MarketCamera.new()
	_holder.add_child(camera)
	camera.target_position = Vector3(3.0, 0.0, 3.0)
	camera.target_zoom = 0.6
	var guest := _character(Vector3(-2.0, 0.0, 0.0))
	var context := ArrivalContext.for_profile(_profile("legendary", true, "Nurarihyon"), [] as Array[MarketCharacter], lighting, camera)
	context.ui_parent = _holder
	var arrival: RarityArrival = RarityArrival.play(_tier("legendary"), guest, context)
	assert_true(arrival.toast != null and arrival.toast.get_parent() == _holder, "a toast")
	assert_eq(arrival.toast.text, "A legendary guest has arrived: Nurarihyon")
	var hint: CameraHint = arrival.camera_hint
	assert_true(hint != null and hint.playing, "a camera hint")
	assert_false(camera.input_enabled, "the player's camera waits")
	assert_near(camera.target_position.x, -2.0, 0.01, "it frames the guest")
	assert_true(camera.target_zoom < 0.6, "a little closer")
	var bright: bool = await wait_until(func() -> bool: return lighting.lantern_boost > 0.9, 2000)
	assert_true(bright, "the lanterns brighten")
	var audio: Node = tree.root.get_node_or_null(^"Audio")
	assert_true(audio != null and float(audio.get(&"music_duck_db")) < -5.0, "the music dips")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_SPACE
	hint._input(key)
	assert_false(hint.playing, "any key skips it")
	assert_true(camera.input_enabled, "the player has the camera back")
	assert_near(camera.target_position.x, 3.0, 0.01, "back to the player's view")
	assert_near(camera.target_zoom, 0.6, 0.001)
	arrival.free()
	assert_eq(lighting.lantern_boost, 0.0, "the lanterns never stay bright")


func test_camera_hint_ends_by_itself() -> void:
	var camera := MarketCamera.new()
	_holder.add_child(camera)
	camera.target_position = Vector3(1.0, 0.0, 1.0)
	var hint: CameraHint = CameraHint.start(camera, Vector3(-1.0, 0.0, -1.0), _holder)
	hint.hold_seconds = 0.2
	var skipped: Array[bool] = []
	hint.ended.connect(func(was_skipped: bool) -> void: skipped.append(was_skipped))
	var done: bool = await wait_until(func() -> bool: return not skipped.is_empty(), 2000)
	assert_true(done)
	assert_eq(skipped, [false] as Array[bool], "it ran its course")
	assert_true(camera.target_position.is_equal_approx(Vector3(1.0, 0.0, 1.0)))
	assert_true(CameraHint.start(null, Vector3.ZERO, _holder) == null, "nothing without a camera")


func test_plates_follow_their_tier() -> void:
	var mythic: RarityPlate = RarityPlate.make(_tier("mythic"), "Yoshi", 1.2)
	_character().add_child(mythic)
	assert_eq(mythic.plate_text(), "Yoshi", "the name (the kanji badge only in Japanese)")
	assert_eq(mythic.label.modulate, RarityPlate.LIGHT_TEXT, "light text on vermilion")
	assert_true(mythic.glow == null, "Mythic does not glow")
	var texture := (mythic.back.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture as ImageTexture
	var image: Image = texture.get_image()
	var edge: Color = image.get_pixel(image.get_width() / 2, 1)
	assert_true(edge.r > 0.85 and edge.g > 0.65, "a gold edge: %s" % edge)
	var centre: Color = image.get_pixel(image.get_width() / 2, image.get_height() / 2)
	assert_true(centre.r > 0.8 and centre.g < 0.45, "a vermilion plate: %s" % centre)
	assert_near(mythic.position.y, 1.2 * RarityPlate.HEIGHT_FACTOR + RarityPlate.HEIGHT_OFFSET, 0.001, "over its head")
	var legendary: RarityPlate = RarityPlate.make(_tier("legendary"), "Nurarihyon", 1.4)
	_character().add_child(legendary)
	assert_true(legendary.glow != null, "Legendary glows")
	assert_true(legendary.label.no_depth_test and legendary.label.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "like the name tags")
	assert_true(RarityPlate.make(null, "x", 1.0) == null)


func test_auras_colours() -> void:
	var legendary: RarityAura = RarityAura.make(_tier("legendary"))
	_holder.add_child(legendary)
	assert_eq(legendary.colours()[1], RarityAura.GOLD, "gold motes")
	assert_true(legendary.colours()[0].g > 0.7, "a gold ring")
	var mythic: RarityAura = RarityAura.make(_tier("mythic"))
	_holder.add_child(mythic)
	assert_true(mythic.colours()[0].r > mythic.colours()[0].g + 0.3, "a vermilion ring")
	assert_eq(mythic.colours()[1], _tier("mythic").edge, "gold motes")
	assert_true(RarityAura.make(_tier("epic")) == null, "no aura below Mythic")


func test_present_waits_for_a_hidden_customer_to_appear() -> void:
	var lighting := DayLighting.new()
	lighting.fixed_hour = 13.0
	_holder.add_child(lighting)
	var spirit := MarketCharacter.new()
	spirit.model_scene = load(LookDev.SPIRIT_FOX) as PackedScene
	spirit.shown = MarketCharacter.Shown.NIGHT
	spirit.lighting = lighting
	_holder.add_child(spirit)
	assert_false(spirit.visible, "a spirit hides by day")
	assert_true(CustomerRarity.present(_profile("rare", true), spirit) == null, "it waits")
	assert_true(_arrival_in_holder() == null)
	spirit.presence_turned.emit(true)
	assert_true(_arrival_in_holder() != null, "it arrives as it appears")
	# presenting again replaces the plate rather than adding one
	CustomerRarity.present(_profile("rare", true), spirit)
	var plates: int = spirit.get_children().filter(func(n: Node) -> bool: return n is RarityPlate and not n.is_queued_for_deletion()).size()
	assert_eq(plates, 1, "one plate")


func test_chime_sounds() -> void:
	for id: StringName in RarityChime.SOUNDS:
		assert_true(RarityChime.length(id) > 0.5, "%s rings a while" % id)
	var bell: AudioStreamWAV = RarityChime.voice(&"bell")
	assert_true(bell != null and bell.data.size() > 1000, "a synthesised bell")
	assert_true(RarityChime.voice(&"bell") == bell, "made once")
	expect_error("unknown sound 'boom'")
	assert_true(RarityChime.play(&"boom", _holder) == null)
	var played: RarityChime = RarityChime.play(&"chime", _holder)
	assert_true(played != null and played.get_child_count() == 2, "two notes")


## D247: a plate fits its text: long names shrink a step, then are cut; the plate is never narrower than the text.
func test_plates_fit_long_names() -> void:
	var short: Array = RarityPlate.fit_text("Hana", UiStyle.BODY_FONT)
	assert_eq(int(short[1]), RarityPlate.FONT_SIZE, "a short name keeps its size")
	var long_name: String = "Великая госпожа Бякко из северного леса у горы"
	var fitted: Array = RarityPlate.fit_text(long_name, UiStyle.BODY_FONT)
	assert_true((fitted[2] as Vector2).x <= RarityPlate.MAX_TEXT_PX + 0.5, "never wider than the plate allows")
	assert_true(int(fitted[1]) >= RarityPlate.MIN_FONT_SIZE, "shrinks no smaller than the minimum")
	var cjk: Array = RarityPlate.fit_text("伝  白狐様の大いなる北の森の守り神さま", UiStyle.BODY_FONT)
	assert_true((cjk[2] as Vector2).x <= RarityPlate.MAX_TEXT_PX + 0.5, "CJK names fit too")


func test_plates_contain_their_words_in_every_language() -> void:  # (polish-01 item 42)
	var profiles: Array = []
	for f: String in ResourceLoader.list_directory("res://data/customers"):
		var pr := load("res://data/customers/" + f.trim_suffix(".remap")) as CustomerProfile
		if pr != null and pr.character != null:
			profiles.append(pr)
	var tier := load("res://data/rarity/legendary.tres") as RarityTier
	for loc: String in ["en", "ja", "zh_CN", "ko", "fr", "de", "es", "it", "ru", "vi"]:
		TranslationServer.set_locale(loc)
		var longest: String = ""
		for pr: CustomerProfile in profiles:
			var n: String = tr(pr.character.display_name)
			if n.length() > longest.length():
				longest = n
		var text: String = ("%s  %s" % [tier.badge, longest]) if loc == "ja" else longest
		var fit: Array = RarityPlate.fit_text(text, UiStyle.BODY_FONT)
		var words: Vector2 = fit[2]
		var plate := Vector2(words.x + RarityPlate.PAD_X * 2, maxf(words.y, int(fit[1]) * 1.2) + RarityPlate.PAD_Y * 2)
		assert_true(words.x + RarityPlate.PAD_X * 2 <= plate.x + 0.5 and words.y <= plate.y, "%s: '%s' inside its plate" % [loc, text])
	TranslationServer.set_locale("en")


func test_a_plate_draws_as_one_piece() -> void:  # (item 42: a farther plate's words never show through a nearer plate)
	var plate: RarityPlate = RarityPlate.make(load("res://data/rarity/rare.tres") as RarityTier, "Hana", 1.35)
	(Engine.get_main_loop() as SceneTree).root.add_child(plate)
	assert_eq(plate.label.render_priority, (plate.back.mesh.surface_get_material(0) as StandardMaterial3D).render_priority,
		"the words and the background share one priority")
	assert_true(plate.label.sorting_offset > plate.back.sorting_offset, "the words sit just in front of their own background")
	plate.free()


func test_long_plates_wrap_and_the_plate_grows_with_them() -> void:  # (polish-04 #4)
	var long_name: String = "Đại phu nhân Bạch Hồ của khu rừng phía bắc dưới chân núi"
	var fit: Array = RarityPlate.fit_text(long_name, UiStyle.BODY_FONT)
	var words: Vector2 = fit[2]
	assert_true(words.x <= RarityPlate.MAX_TEXT_PX + 0.5, "never wider than the max width")
	assert_true(words.y > UiStyle.BODY_FONT.get_height(int(fit[1])) * 1.5, "it wrapped onto a second line: the plate is taller")
	assert_false(String(fit[0]).ends_with("…"), "two lines hold it whole")
	var plate: RarityPlate = RarityPlate.make(_tier("legendary"), long_name, 1.3)
	_holder.add_child(plate)
	words = RarityPlate.fit_text(plate.plate_text(), UiStyle.BODY_FONT)[2]
	var px: Vector2i = plate.plate_size_px(words)
	assert_true(px.x >= words.x + RarityPlate.PAD_X * 2 - 0.5 and px.y >= words.y + RarityPlate.PAD_Y * 2 - 0.5, "the plate holds the words")
	assert_near((plate.back.mesh as QuadMesh).size.y, px.y * RarityPlate.PIXEL_SIZE, 0.001, "the drawn plate is that size")
	plate.free()
