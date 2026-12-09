extends "res://tests/test_case.gd"
## ToonMaterials: material names from the Blender kit become toon looks.


func before_each() -> void:
	ToonMaterials.clear_cache()


func test_parse_names() -> void:
	var wood: ToonMaterials.Look = ToonMaterials.parse("Wood__grain")
	assert_eq(wood.base, "Wood")
	assert_true(wood.grain)
	assert_false(wood.glow)
	var paper: ToonMaterials.Look = ToonMaterials.parse("LanternPaper__glow.002")
	assert_eq(paper.base, "LanternPaper")
	assert_true(paper.glow, "Blender's .002 suffix is ignored")
	assert_eq(ToonMaterials.parse("Card__leaves_a").card, "leaves_a")
	var plain: ToonMaterials.Look = ToonMaterials.parse("Stone")
	assert_false(plain.grain or plain.glow or not plain.card.is_empty())


func _source(material_name: String, colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = material_name
	m.albedo_color = colour
	return m


func test_toon_material_keeps_the_painted_colour() -> void:
	ToonMaterials.soft_world = false
	var m := ToonMaterials.material_for(ToonMaterials.parse("Wood__grain"), _source("Wood__grain", Color(0.7, 0.5, 0.3))) as ShaderMaterial
	assert_eq(m.shader, ToonMaterials.TOON_SHADER)
	assert_eq(m.get_shader_parameter(&"albedo"), Color(0.7, 0.5, 0.3))
	assert_true(float(m.get_shader_parameter(&"grain_amount")) > 0.0)
	ToonMaterials.soft_world = true


func test_soft_style_picks_a_family() -> void:
	var m := ToonMaterials.material_for(ToonMaterials.parse("TileSlate"), _source("TileSlate", Color(0.4, 0.45, 0.5))) as ShaderMaterial
	assert_eq(m.shader, ToonMaterials.SOFT_SHADER, "the soft style (D115)")
	assert_eq(m.get_shader_parameter(&"albedo"), ToonMaterials.warm(Color(0.4, 0.45, 0.5)), "the painted colour, warmed a little (D156)")
	assert_eq(ToonMaterials.family_of("Plank1", false), "wood")
	assert_eq(ToonMaterials.family_of("Plaster", false), "plaster")
	assert_eq(ToonMaterials.family_of("Shoji", false), "paper")
	assert_eq(ToonMaterials.family_of("Felt", false), "plain")


func test_glow_and_card_looks() -> void:
	var glow := ToonMaterials.material_for(ToonMaterials.parse("Paper__glow"), _source("Paper__glow", Color.ORANGE)) as ShaderMaterial
	assert_true(float(glow.get_shader_parameter(&"glow_amount")) > 0.0)
	var card_source := _source("Card__daikon", Color.WHITE)
	card_source.albedo_texture = PlaceholderTexture2D.new()
	var card := ToonMaterials.material_for(ToonMaterials.parse("Card__daikon"), card_source) as ShaderMaterial
	assert_true(bool(card.get_shader_parameter(&"use_texture")))
	assert_true(float(card.get_shader_parameter(&"alpha_cut")) > 0.0, "cut out where the painting is empty")
	assert_true(float(card.get_shader_parameter(&"sway_amount")) > 0.0, "leaves sway")
	var face_look := ToonMaterials.parse("Face__face_customer_placeholder")
	assert_eq(face_look.face, "face_customer_placeholder")
	assert_false(face_look.shadow, "face planes cast no shadow")
	var face := ToonMaterials.material_for(face_look, _source("Face__face_customer_placeholder", Color.WHITE)) as ShaderMaterial
	assert_eq(face.shader, ToonMaterials.FACE_SHADER)


func test_same_look_shares_one_material() -> void:
	var a: Material = ToonMaterials.material_for(ToonMaterials.parse("Wood"), _source("Wood", Color(0.5, 0.4, 0.3)))
	var b: Material = ToonMaterials.material_for(ToonMaterials.parse("Wood.001"), _source("Wood.001", Color(0.5, 0.4, 0.3)))
	var c: Material = ToonMaterials.material_for(ToonMaterials.parse("Wood"), _source("Wood", Color(0.6, 0.4, 0.3)))
	assert_true(a == b, "same look and colour: one material")
	assert_true(a != c, "another colour: another material")


func test_apply_replaces_materials_and_finds_glows() -> void:
	var mesh := ArrayMesh.new()
	for material_name: String in ["Wood", "Lantern__glow"]:
		var box := BoxMesh.new()
		var arrays: Array = box.get_mesh_arrays()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _source(material_name, Color.WHITE))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	tree.root.add_child(node)
	node.global_position = Vector3(2, 0, 3)
	var glows: Array[Vector3] = ToonMaterials.apply(node)
	assert_true(node.get_surface_override_material(0) is ShaderMaterial)
	assert_true(node.get_surface_override_material(1) is ShaderMaterial)
	assert_eq(glows.size(), 1)
	assert_near(glows[0].distance_to(Vector3(2, 0, 3)), 0.0, 0.01, "the glow's centre, in the world")
	node.free()


func test_real_models_get_toon_materials() -> void:
	for path: String in [LookDev.STALL, LookDev.FIELD, LookDev.TREE, LookDev.TORO]:
		var scene := load(path) as PackedScene
		assert_true(scene != null, "%s imports" % path)
		if scene == null:
			continue
		var model: Node3D = scene.instantiate()
		tree.root.add_child(model)
		ToonMaterials.apply(model)
		var plain: int = 0
		for mi: Node in model.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for s: int in m.mesh.get_surface_count():
				var material: Material = m.get_active_material(s)
				if not material is ShaderMaterial:
					plain += 1
				else:
					assert_true(not (material as ShaderMaterial).resource_name.begins_with("Toon_Outline"),
						"%s has no outline shell (D56)" % path.get_file())
		assert_eq(plain, 0, "%s: every surface toon-shaded" % path.get_file())
		model.free()


func test_noshadow_flag_turns_off_a_mesh_shadow() -> void:
	var look := ToonMaterials.parse("Card__daikon__noshadow")
	assert_eq(look.card, "daikon", "the texture name stays the card")
	assert_false(look.shadow)
	assert_true(ToonMaterials.parse("Card__leaves_a").shadow, "cards cast shadows unless told not to")
	var node := MeshInstance3D.new()
	node.mesh = BoxMesh.new()
	node.mesh.surface_set_material(0, _source("Card__daikon__noshadow", Color.WHITE))
	tree.root.add_child(node)
	ToonMaterials.apply(node)
	assert_eq(node.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	node.free()


func test_field_crops_cast_no_shadow() -> void:
	var model: Node3D = (load(LookDev.FIELD) as PackedScene).instantiate()
	tree.root.add_child(model)
	ToonMaterials.apply(model)
	var crops: int = 0
	var bed_casts: bool = false
	for mi: Node in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.name.begins_with("Daikon"):
			crops += 1
			assert_eq(m.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s casts no shadow" % m.name)
		elif m.name.begins_with("Edge"):
			bed_casts = bed_casts or m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	assert_true(crops > 0, "the field has daikon cards")
	assert_true(bed_casts, "the plank edges still cast shadows")
	model.free()


## docs/asset-pipeline.md section 18: triangles per model. Fails loudly when over.
const BUDGETS: Dictionary[String, int] = {  # (×1.5–1.7 for the chunky pass, the owner 7 Dec: rounder bevels, D67)
	"res://assets/models/stall_sweets_lv1.glb": 8500,        # stall lv1-lv2: 1.5-5k, chunky
	"res://assets/models/prop_toro_a.glb": 1300,             # small prop: 100-800, chunky
	"res://assets/models/tree_keyaki_a.glb": 6000,           # tree: soft puffs and a grassy foot (D88), 3-6k
	"res://assets/models/nature_willow_a.glb": 6000,         # tree: soft dome, falling strands, grassy foot (D88)
	"res://assets/models/water_embankment_a.glb": 5000,      # bridge / pier piece: 500-3,000, chunky
	"res://assets/models/water_embankment_steps_a.glb": 5000,
	"res://assets/models/water_bank_far_a.glb": 4500,
}


func test_models_within_budget() -> void:
	for path: String in BUDGETS:
		var model: Node3D = (load(path) as PackedScene).instantiate()
		var triangles: int = 0
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (node as MeshInstance3D).mesh
			for surface: int in mesh.get_surface_count():
				var arrays: Array = mesh.surface_get_arrays(surface)
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				triangles += (indices.size() if not indices.is_empty() else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		assert_true(triangles <= BUDGETS[path], "%s: %d triangles, budget %d" % [path.get_file(), triangles, BUDGETS[path]])
		model.free()
