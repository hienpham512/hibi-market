class_name ToonMaterials
extends RefCounted
## Turns the materials of an imported model (assets/models/*.glb, made by
## tools/blender/market_kit.py) into HIBI Market's toon materials, by name:
##   <Name>            toon, base colour from the model
##   <Name>__grain     + wood grain
##   <Name>__glow      + lit at night (and a lantern light point)
##   Card__<texture>   a painted card: cut out, both sides, gentle sway
##   Face__<atlas>     a character's painted face plane: its expression atlas,
##                     never shadowed, casts no shadow (docs/asset-pipeline.md 6.3)
##   FaceLayers__<atlas>  the same, with a layered atlas (eyes, pupils, brows, mouth,
##                     blush stacked per expression; face_layers.gdshader)
##   <Name>__pattern_<name>  + a painted fabric pattern (assets/textures/patterns/<name>.png)
##   <Name>__skin / __cloth / __hair  the characters' soft painted light (D40)
##   <Name>__character  a cast character: takes the sun's cast shadows at CHARACTER_SHADOW only
##   <Name>__noshadow  casts no shadow (a mesh casts none if all its parts say so)
##   <Name>__vcol      its colour times the model's vertex colours (a tree crown's sun-to-shade gradient, D95)
##   <Name>__bill      a card that turns to face the camera (corners at its centre, offsets in UV2: leaf cards, D95)
##   <Name>__plant     the cool shadow tint of plants
## No outlines anywhere (the owner, D56): the models carry no outline shells.
## Materials are shared between models with the same look (one per key).

const TOON_SHADER: Shader = preload("res://src/world/toon/toon.gdshader")
const FACE_SHADER: Shader = preload("res://src/world/toon/face.gdshader")
const FACE_LAYERS_SHADER: Shader = preload("res://src/world/toon/face_layers.gdshader")
## Shadow tints (art bible "Palette"): warm plum on objects, cool on plants.
const OBJECT_SHADOW: Color = Color(0.42, 0.26, 0.30)
const PLANT_SHADOW: Color = Color(0.26, 0.34, 0.42)
## How much of the sun's cast shadows the cast characters take (their own hair shadowed their faces in dark blotches).
const CHARACTER_SHADOW: float = 0.2  # (0.4 still left hair-shadow patches on faces: Tama-neko, 7 Dec)
const CARD_ALPHA_CUT: float = 0.5
const CARD_SWAY: float = 0.035
const GLOW_AMOUNT: float = 1.6
const PATTERNS: String = "res://assets/textures/patterns/"
## How many times a pattern repeats per model unit (bigger = smaller motifs).
const PATTERN_SCALES: Dictionary[String, float] = {"sakura": 1.0, "kiku": 1.3, "gold": 0.9}
## The characters' soft looks (D40): softness, warm glow band, edge sheen, brush strokes, rim darkening.
const SOFT_LOOKS: Dictionary[String, Array] = {
	"skin": [0.85, 0.45, 0.18, 0.05, 0.03],
	"cloth": [0.75, 0.0, 0.1, 0.12, 0.05],
	"hair": [0.6, 0.0, 0.35, 0.16, 0.06],
}

static var _cache: Dictionary[String, Material] = {}


## A model's look, by material name: flags and the base name.
class Look extends RefCounted:
	var base: String
	var grain: bool = false
	var glow: bool = false
	var card: String = ""
	var shadow: bool = true
	## A cast character (takes the sun's cast shadows softly).
	var character: bool = false
	## The expression atlas's name for a face plane ("" otherwise).
	var face: String = ""
	## A fabric pattern's name ("" for none).
	var pattern: String = ""
	## A soft character look: "skin", "cloth", "hair" ("" for the crisp world look).
	var soft: String = ""
	var vcol: bool = false
	var bill: bool = false
	var plant: bool = false


## Reads a material name ("Wood__grain", "Card__leaves_a.001").
static func parse(material_name: String) -> Look:
	var look := Look.new()
	var clean: String = material_name
	var dot: int = clean.rfind(".")
	if dot > 0 and clean.substr(dot + 1).is_valid_int():
		clean = clean.substr(0, dot)  # (Blender's duplicate suffix: ".001")
	var parts: PackedStringArray = clean.split("__")
	look.base = parts[0]
	if look.base == "Card" and parts.size() > 1:
		look.card = parts[1]
	elif (look.base == "Face" or look.base == "FaceLayers") and parts.size() > 1:
		look.face = parts[1]
		look.shadow = false
	for flag: String in parts.slice(1):
		look.grain = look.grain or flag == "grain"
		look.glow = look.glow or flag == "glow"
		look.shadow = look.shadow and flag != "noshadow"
		look.character = look.character or flag == "character"
		look.vcol = look.vcol or flag == "vcol"
		look.bill = look.bill or flag == "bill"
		look.plant = look.plant or flag == "plant"
		if flag.begins_with("pattern_"):
			look.pattern = flag.trim_prefix("pattern_")
		if SOFT_LOOKS.has(flag):
			look.soft = flag
	return look


## Replaces every material under `root`. Returns the world positions of
## glowing parts (where lantern lights go).
static func apply(root: Node) -> Array[Vector3]:
	var glows: Array[Vector3] = []
	for node: Node in [root] + root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var mesh: Mesh = mesh_instance.mesh
		var casts_shadow: bool = false
		var parsed: int = 0
		for surface: int in mesh.get_surface_count():
			var source: Material = mesh_instance.get_active_material(surface)
			if source == null:
				continue
			var look: Look = parse(source.resource_name)
			mesh_instance.set_surface_override_material(surface, material_for(look, source))
			casts_shadow = casts_shadow or look.shadow
			parsed += 1
			if look.bill:  # (camera-facing cards reach past the mesh's own bounds: don't cull them early)
				mesh_instance.extra_cull_margin = 1.5
			if look.glow:
				var aabb: AABB = _surface_aabb(mesh, surface)
				glows.append(mesh_instance.global_transform * aabb.get_center())
		if parsed > 0 and not casts_shadow:
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glows


## The toon material for a look (cached by look and colour).
static func material_for(look: Look, source: Material) -> Material:
	var colour: Color = Color.WHITE
	var texture: Texture2D = null
	if source is BaseMaterial3D:
		colour = (source as BaseMaterial3D).albedo_color
		texture = (source as BaseMaterial3D).albedo_texture
	var key: String = "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s%s%s" % [look.base, look.grain, look.glow, look.card, look.face, look.pattern, look.soft, colour.to_html(),
		texture.get_instance_id() if texture != null else 0, int(look.vcol), int(look.bill), int(look.plant)]
	if _cache.has(key):
		return _cache[key]
	var material := ShaderMaterial.new()
	material.resource_name = "Toon_" + look.base
	if not look.face.is_empty():
		material.shader = FACE_LAYERS_SHADER if look.base == "FaceLayers" else FACE_SHADER
		material.set_shader_parameter(&"atlas", texture)
	else:
		material.shader = TOON_SHADER
		material.set_shader_parameter(&"albedo", colour)
		material.set_shader_parameter(&"shadow_tint", OBJECT_SHADOW)
		if look.grain:
			material.set_shader_parameter(&"grain_amount", 0.12)
		if look.character:
			material.set_shader_parameter(&"received_shadow", CHARACTER_SHADOW)
			material.set_shader_parameter(&"noise_amount", 0.0)  # (clean skin: the painted noise read as dust)
		if look.glow:
			material.set_shader_parameter(&"glow_amount", GLOW_AMOUNT)
		if not look.soft.is_empty():
			var soft: Array = SOFT_LOOKS[look.soft]
			material.set_shader_parameter(&"softness", soft[0])
			material.set_shader_parameter(&"glow_band", soft[1])
			material.set_shader_parameter(&"sheen_amount", soft[2])
			material.set_shader_parameter(&"brush_amount", soft[3])
			material.set_shader_parameter(&"rim_amount", soft[4])
			material.set_shader_parameter(&"noise_amount", 0.03)
			if look.soft == "hair":
				material.set_shader_parameter(&"strand_amount", 0.0)  # off: the owner wants the plain look
				material.set_shader_parameter(&"ring_amount", 0.0)
		if not look.pattern.is_empty() and ResourceLoader.exists(PATTERNS + look.pattern + ".png"):
			material.set_shader_parameter(&"use_pattern", true)
			material.set_shader_parameter(&"pattern_texture", load(PATTERNS + look.pattern + ".png"))
			material.set_shader_parameter(&"pattern_scale", PATTERN_SCALES.get(look.pattern, 1.0))
		if texture != null and look.card.is_empty():  # a model's own painted colours (e.g. one made in Tripo)
			material.set_shader_parameter(&"use_texture", true)
			material.set_shader_parameter(&"albedo_texture", texture)
		if not look.card.is_empty():
			material.set_shader_parameter(&"use_texture", texture != null)
			material.set_shader_parameter(&"albedo_texture", texture)
			material.set_shader_parameter(&"alpha_cut", CARD_ALPHA_CUT)
			material.set_shader_parameter(&"rim_amount", 0.0)
			material.set_shader_parameter(&"noise_amount", 0.04)
			material.set_shader_parameter(&"sway_amount", CARD_SWAY)
			material.set_shader_parameter(&"shadow_tint", PLANT_SHADOW)
			material.render_priority = 0
		if look.vcol:
			material.set_shader_parameter(&"use_vertex_colour", true)
		if look.plant:
			material.set_shader_parameter(&"shadow_tint", PLANT_SHADOW)
			material.set_shader_parameter(&"rim_amount", 0.0)
		if look.bill:
			material.set_shader_parameter(&"billboard_cards", true)
			material.set_shader_parameter(&"sway_amount", CARD_SWAY * 0.6)
	_cache[key] = material
	return material


## Forgets cached materials (tests).
static func clear_cache() -> void:
	_cache.clear()


static func _surface_aabb(mesh: Mesh, surface: int) -> AABB:
	var arrays: Array = mesh.surface_get_arrays(surface)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if points.is_empty():
		return AABB()
	var box := AABB(points[0], Vector3.ZERO)
	for p: Vector3 in points:
		box = box.expand(p)
	return box
