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
##   Outline           the outline shell: hidden while DRAW_OUTLINES is off (D38);
##                     otherwise a darker tone of the object's own colour (D30)
## Materials are shared between models with the same look (one per key).

const TOON_SHADER: Shader = preload("res://src/world/toon/toon.gdshader")
const OUTLINE_SHADER: Shader = preload("res://src/world/toon/outline.gdshader")
const HIDDEN_SHADER: Shader = preload("res://src/world/toon/hidden.gdshader")
## The look has no outlines for now (the owner, D38: closer to Ghibli's painted
## look); the shells stay in the models and draw nothing. True brings them back.
const DRAW_OUTLINES: bool = false
const FACE_SHADER: Shader = preload("res://src/world/toon/face.gdshader")
const FACE_LAYERS_SHADER: Shader = preload("res://src/world/toon/face_layers.gdshader")
## Shadow tints (art bible "Palette"): warm plum on objects, cool on plants.
const OBJECT_SHADOW: Color = Color(0.42, 0.26, 0.30)
const PLANT_SHADOW: Color = Color(0.26, 0.34, 0.42)
## How much of the sun's cast shadows the cast characters take (their own hair shadowed their faces in dark blotches).
const CHARACTER_SHADOW: float = 0.4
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
## The outline's tone from the object's colour (D30): its value, its saturation,
## and how much it leans toward the warm brown that ties every line together.
const OUTLINE_VALUE: float = 0.3
const OUTLINE_SATURATION: float = 1.2
const OUTLINE_WARMTH: float = 0.15
const OUTLINE_WARM: Color = Color(0.20, 0.11, 0.07)

static var _cache: Dictionary[String, Material] = {}


## A model's look, by material name: flags and the base name.
class Look extends RefCounted:
	var base: String
	var grain: bool = false
	var glow: bool = false
	var card: String = ""
	var outline: bool = false
	var shadow: bool = true
	## A cast character (takes the sun's cast shadows softly).
	var character: bool = false
	## The expression atlas's name for a face plane ("" otherwise).
	var face: String = ""
	## A fabric pattern's name ("" for none).
	var pattern: String = ""
	## A soft character look: "skin", "cloth", "hair" ("" for the crisp world look).
	var soft: String = ""


## Reads a material name ("Wood__grain", "Card__leaves_a.001", "Outline").
static func parse(material_name: String) -> Look:
	var look := Look.new()
	var clean: String = material_name
	var dot: int = clean.rfind(".")
	if dot > 0 and clean.substr(dot + 1).is_valid_int():
		clean = clean.substr(0, dot)  # (Blender's duplicate suffix: ".001")
	var parts: PackedStringArray = clean.split("__")
	look.base = parts[0]
	if look.base == "Outline":
		look.outline = true
	elif look.base == "Card" and parts.size() > 1:
		look.card = parts[1]
	elif (look.base == "Face" or look.base == "FaceLayers") and parts.size() > 1:
		look.face = parts[1]
		look.shadow = false
	for flag: String in parts.slice(1):
		look.grain = look.grain or flag == "grain"
		look.glow = look.glow or flag == "glow"
		look.shadow = look.shadow and flag != "noshadow"
		look.character = look.character or flag == "character"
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
		var main: Color = main_colour(mesh_instance)
		for surface: int in mesh.get_surface_count():
			var source: Material = mesh_instance.get_active_material(surface)
			if source == null:
				continue
			var look: Look = parse(source.resource_name)
			if look.outline:
				mesh_instance.set_surface_override_material(surface, outline_material(main))
			else:
				mesh_instance.set_surface_override_material(surface, material_for(look, source))
			casts_shadow = casts_shadow or look.shadow
			parsed += 1
			if look.glow:
				var aabb: AABB = _surface_aabb(mesh, surface)
				glows.append(mesh_instance.global_transform * aabb.get_center())
		if parsed > 0 and not casts_shadow:
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glows


## The colour that names a mesh: its largest plain (not outline, not card)
## surface's colour, or the warm brown when it has none.
static func main_colour(mesh_instance: MeshInstance3D) -> Color:
	var best: int = -1
	var colour: Color = OUTLINE_WARM
	for surface: int in mesh_instance.mesh.get_surface_count():
		var source := mesh_instance.get_active_material(surface) as BaseMaterial3D
		if source == null:
			continue
		var look: Look = parse(source.resource_name)
		if look.outline or not look.card.is_empty() or not look.face.is_empty():
			continue
		var size: int = mesh_instance.mesh.surface_get_array_len(surface)
		if size > best:
			best = size
			colour = source.albedo_color
	return colour


## The outline's colour for an object of colour `main` (D30): a darker, a little
## richer tone of the same hue, leaning warm, never black.
static func outline_colour(main: Color) -> Color:
	var tone := Color.from_hsv(main.h, minf(main.s * OUTLINE_SATURATION + 0.05, 1.0), clampf(main.v * OUTLINE_VALUE, 0.08, 0.34))
	return tone.lerp(OUTLINE_WARM, OUTLINE_WARMTH)


## The outline material for an object of colour `main` (cached by colour).
static func outline_material(main: Color) -> Material:
	if not DRAW_OUTLINES:
		if not _cache.has("Outline|hidden"):
			var hidden := ShaderMaterial.new()
			hidden.resource_name = "Toon_OutlineHidden"
			hidden.shader = HIDDEN_SHADER
			_cache["Outline|hidden"] = hidden
		return _cache["Outline|hidden"]
	var colour: Color = outline_colour(main)
	var key: String = "Outline|" + colour.to_html()
	if _cache.has(key):
		return _cache[key]
	var material := ShaderMaterial.new()
	material.resource_name = "Toon_Outline"
	material.shader = OUTLINE_SHADER
	material.set_shader_parameter(&"colour", colour)
	_cache[key] = material
	return material


## The toon material for a look (cached by look and colour).
static func material_for(look: Look, source: Material) -> Material:
	var colour: Color = Color.WHITE
	var texture: Texture2D = null
	if source is BaseMaterial3D:
		colour = (source as BaseMaterial3D).albedo_color
		texture = (source as BaseMaterial3D).albedo_texture
	var key: String = "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [look.base, look.grain, look.glow, look.card, look.face, look.pattern, look.soft, look.outline, colour.to_html(),
		texture.get_instance_id() if texture != null else 0]
	if _cache.has(key):
		return _cache[key]
	var material := ShaderMaterial.new()
	material.resource_name = "Toon_" + look.base
	if look.outline:
		material.shader = OUTLINE_SHADER
	elif not look.face.is_empty():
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
