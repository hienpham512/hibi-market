extends "res://tests/test_case.gd"
## Spirits' visual effects (docs/vfx.md "Spirits"; SpiritEffects), from data only.


func _spirit(effects: PackedStringArray, opacity: float = 1.0, float_height_m: float = 0.0) -> MarketCharacter:
	var character := MarketCharacter.new()
	character.model_scene = load(LookDev.SPIRIT_FOX) as PackedScene
	tree.root.add_child(character)
	var data := CastCharacterData.new()
	data.effects = effects
	data.opacity = opacity
	data.float_height_m = float_height_m
	var fx: SpiritEffects = SpiritEffects.from_data(data)
	if fx != null:
		character.add_child(fx)
	return character


func _fx(character: MarketCharacter) -> SpiritEffects:
	return character.get_node_or_null(^"SpiritEffects") as SpiritEffects


## Every toon or face material on the character's model, with whether it is a face.
func _materials(character: MarketCharacter) -> Array[Array]:
	var out: Array[Array] = []
	for node: Node in character.model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		for surface: int in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface) as ShaderMaterial
			if material != null:
				var face: bool = material.shader in [ToonMaterials.FACE_SHADER, ToonMaterials.FACE_LAYERS_SHADER]
				out.append([material, face])
	return out


func test_default_data_has_no_effects() -> void:
	var data := CastCharacterData.new()
	assert_true(data.effects.is_empty(), "no effects by default")
	assert_eq(data.float_height_m, 0.0)
	assert_eq(data.opacity, 1.0, "solid by default")
	assert_eq(data.glow_color.a, 0.0, "the effects' own colours by default")
	assert_true(SpiritEffects.from_data(data) == null, "no node without effects")
	var character := _spirit(PackedStringArray())
	assert_true(_fx(character) == null)
	character.free()


func test_each_effect_builds_its_children() -> void:
	var expected: Dictionary[String, String] = {"frost": "Frost", "foxfire": "Foxfire", "float": "FloatTrail",
		"lantern_glow": "LanternGlow", "hood_glow": "HoodGlow"}
	for effect: String in expected:
		var character := _spirit(PackedStringArray([effect]))
		var fx := _fx(character)
		assert_true(fx != null and fx.has(StringName(effect)), "%s is active" % effect)
		assert_true(fx.get_node_or_null(NodePath(expected[effect])) != null, "%s builds %s" % [effect, expected[effect]])
		assert_eq(fx.get_child_count(), 1, "%s builds only its own child" % effect)
		character.free()
	var fox := _spirit(PackedStringArray(["foxfire"]))
	var flames: Node = _fx(fox).get_node(^"Foxfire")
	assert_eq(flames.get_child_count(), SpiritEffects.FOXFIRE_COUNT, "a few kitsunebi")
	fox.free()
	var lantern := _spirit(PackedStringArray(["lantern_glow"]))
	assert_true(_fx(lantern).get_node(^"LanternGlow") is OmniLight3D, "a light")
	assert_false((_fx(lantern).get_node(^"LanternGlow") as OmniLight3D).shadow_enabled, "cheap: no shadow")
	lantern.free()


func test_unknown_names_are_ignored() -> void:
	expect_error("unknown spirit effect 'sparkly'")
	var character := _spirit(PackedStringArray(["sparkly", "frost"]))
	var fx := _fx(character)
	assert_eq(fx.active, PackedStringArray(["frost"]))
	assert_eq(fx.get_child_count(), 1)
	character.free()


func test_particle_budget_per_spirit() -> void:
	var character := _spirit(SpiritEffects.KNOWN)
	var burst: CPUParticles3D = SpiritEffects.sparkle_burst(Color.WHITE, 1.0)
	var total: int = SpiritEffects.FOXFIRE_COUNT + burst.amount
	burst.free()
	for node: Node in _fx(character).find_children("*", "CPUParticles3D", true, false):
		total += (node as CPUParticles3D).amount
	assert_true(total < 60, "under 60 particles per spirit (vfx.md), got %d" % total)
	character.free()


func test_glow_and_frost_change_only_this_spirits_materials() -> void:
	var plain := MarketCharacter.new()
	plain.model_scene = load(LookDev.SPIRIT_FOX) as PackedScene
	tree.root.add_child(plain)
	var spirit := _spirit(PackedStringArray(["glow", "frost"]))
	for entry: Array in _materials(spirit):
		var material := entry[0] as ShaderMaterial
		if entry[1]:
			continue
		assert_true(Color(material.get_shader_parameter(&"spirit_glow")).v > 0.0, "the body glows")
		assert_true(Color(material.get_shader_parameter(&"spirit_tint")).r < 1.0, "frost's cool tint")
	for entry: Array in _materials(plain):
		var material := entry[0] as ShaderMaterial
		if not entry[1]:
			assert_eq(material.get_shader_parameter(&"spirit_glow"), null, "the shared materials keep the default")
	plain.free()
	spirit.free()


func test_opacity_on_the_body_only_never_the_face() -> void:
	var spirit := _spirit(PackedStringArray(["translucent"]), 0.8)
	var faces: int = 0
	var bodies: int = 0
	for entry: Array in _materials(spirit):
		var material := entry[0] as ShaderMaterial
		if entry[1]:
			faces += 1
			assert_true(material.next_pass == null, "the face stays as it is")
			continue
		bodies += 1
		assert_true(material.shader == SpiritEffects.DEPTH_SHADER, "a depth pass first")
		assert_eq(material.render_priority, -1)
		var colour := material.next_pass as ShaderMaterial
		assert_true(colour != null and colour.shader == SpiritEffects.translucent_shader(), "then the see-through pass")
		if colour != null:
			assert_near(float(colour.get_shader_parameter(&"opacity")), 0.8, 0.001)
			assert_true(colour.get_shader_parameter(&"albedo") != null, "it keeps its painted colour")
	assert_true(faces > 0, "the spirit model has a face")
	assert_true(bodies > 0)
	assert_true(SpiritEffects.translucent_shader().code.contains("#define SPIRIT_TRANSLUCENT"))
	spirit.free()


func test_solid_opacity_leaves_the_body_opaque() -> void:
	var spirit := _spirit(PackedStringArray(["translucent"]), 1.0)
	for entry: Array in _materials(spirit):
		assert_true((entry[0] as ShaderMaterial).shader != SpiritEffects.DEPTH_SHADER, "opacity 1 = solid")
	spirit.free()


func test_float_raises_the_model() -> void:
	var spirit := _spirit(PackedStringArray(["float"]), 1.0, 0.4)
	spirit.snap_presence()
	assert_near(spirit.float_height, 0.4, 0.001)
	assert_true(spirit.model.position.y > 0.3, "it hovers (with its bob)")
	spirit.free()
	var default_float := _spirit(PackedStringArray(["float"]))
	assert_near(default_float.float_height, SpiritEffects.DEFAULT_FLOAT_M, 0.001, "a default height")
	default_float.free()


func test_sparkles_rise_when_it_appears_and_disappears() -> void:
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var spirit := MarketCharacter.new()
	spirit.model_scene = load(LookDev.SPIRIT_FOX) as PackedScene
	holder.add_child(spirit)
	var data := CastCharacterData.new()
	data.effects = PackedStringArray(["glow"])
	spirit.add_child(SpiritEffects.from_data(data))
	spirit.presence_turned.emit(false)
	var burst := holder.get_node_or_null(^"DisappearSparkles") as CPUParticles3D
	assert_true(burst != null, "sparkles beside it, not under it (it hides itself)")
	assert_true(burst != null and burst.emitting and burst.one_shot)
	spirit.presence_turned.emit(true)
	assert_true(holder.get_node_or_null(^"AppearSparkles") != null)
	holder.free()


func test_presence_turned_fires_when_night_comes() -> void:
	var lighting := DayLighting.new()
	lighting.fixed_hour = 13.0
	tree.root.add_child(lighting)
	var spirit := MarketCharacter.new()
	spirit.model_scene = load(LookDev.SPIRIT_FOX) as PackedScene
	spirit.shown = MarketCharacter.Shown.NIGHT
	spirit.lighting = lighting
	tree.root.add_child(spirit)
	var turned: Array[bool] = []
	spirit.presence_turned.connect(func(appearing: bool) -> void: turned.append(appearing))
	spirit._process(0.1)
	assert_eq(turned.size(), 0, "nothing while the day goes on")
	lighting.fixed_hour = 22.0
	lighting.apply_now()
	spirit._process(0.1)
	spirit._process(0.1)
	assert_eq(turned, [true] as Array[bool], "once, as it begins to appear")
	spirit.free()
	lighting.free()
