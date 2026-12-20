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

## The soft style (D115): the world's solid surfaces (not characters, cards or plants) in soft.gdshader with detail
## textures by family. Off: the old toon look everywhere (comparisons).
static var soft_world: bool = true
const SOFT_SHADER: Shader = preload("res://src/world/toon/soft.gdshader")
const DETAIL_DIR: String = "res://assets/textures/detail/"
## family -> [metres a repeat, detail strength, bump strength, roughness, specular]
const FAMILIES: Dictionary[String, Array] = {
	"tile": [2.6, 0.7, 0.85, 0.6, 0.42],  # (D179: realistic detail, deeper relief)
	"wood": [1.4, 0.8, 0.6, 0.82, 0.25],
	"plaster": [2.2, 0.9, 0.5, 0.92, 0.2],
	"stone": [1.4, 0.9, 1.0, 0.9, 0.25],
	"straw": [1.6, 0.95, 1.0, 0.95, 0.15],
	"strawend": [0.6, 0.9, 0.9, 0.95, 0.1],
	"paper": [1.0, 0.8, 0.3, 0.9, 0.15],
	"plain": [1.5, 0.7, 0.5, 0.75, 0.3],
	"food": [0.6, 0.35, 0.3, 0.55, 0.4],
	"water": [1.2, 0.3, 0.25, 0.08, 0.7],
}
const FOODS: Array[String] = ["cabbage", "carrot", "daikon", "eggplant", "tomato", "sweetpotato", "mochi", "dango", "sweet",
	"tea", "cup", "fruit", "calyx", "leaf", "bloom", "head", "tops", "root"]


## The soft style's plants (D116): the fine leaf cards (<card>_soft.png) where there are some, a gentle wrapped light
## instead of the three steps, no rim, and a deeper, less saturated colour that sits with the textured world.
const CARDS_DIR: String = "res://assets/textures/cards/"
const PLANT_GRADE: Color = Color(0.80, 0.83, 0.70)
const MOUND_GRADE: Color = Color(0.46, 0.47, 0.36)
const CROP_GRADE: Color = Color(0.94, 0.97, 0.94)


static func _soften_plant(material: ShaderMaterial, look: Look, colour: Color) -> void:
	if not look.card.is_empty() and ResourceLoader.exists(CARDS_DIR + look.card + "_soft.png"):
		material.set_shader_parameter(&"albedo_texture", load(CARDS_DIR + look.card + "_soft.png"))
		material.set_shader_parameter(&"use_texture", true)
	material.set_shader_parameter(&"softness", 1.0)
	material.set_shader_parameter(&"snow_take", 0.35)  # (D212: a plant takes a dusting of snow, never white over)
	material.set_shader_parameter(&"rim_amount", 0.0)
	material.set_shader_parameter(&"noise_amount", 0.06)
	var grade: Color = PLANT_GRADE if not look.card.is_empty() else MOUND_GRADE  # (mounds and crown bodies: deeper, mossy)
	if look.base.begins_with("Crop") or look.base.begins_with("Real"):  # (D144 crops, D181 the realistic pieces: their true painted colours)
		grade = CROP_GRADE
	material.set_shader_parameter(&"albedo", Color(colour.r * grade.r, colour.g * grade.g, colour.b * grade.b, colour.a))


## The detail family of a solid surface, by its material's base name.
static func family_of(base: String, grain: bool) -> String:
	var n: String = base.to_lower()
	for k: String in ["water", "pond", "basin"]:
		if n.contains(k):
			return "water"
	for k: String in ["tile", "ridge", "oni", "hisashi", "slate", "kawara"]:
		if n.contains(k):
			return "tile"
	for k: String in ["shoji", "interior", "paper", "andon", "lantern"]:
		if n.contains(k):
			return "paper"
	for k: String in ["plaster", "gable", "upperbody", "clay", "kiln"]:
		if n.contains(k):
			return "plaster"
	for k: String in ["stone", "footing", "rock", "pebble", "cobble", "hearth", "stove", "firebox", "millbed", "millstone"]:
		if n.contains(k):
			return "stone"
	for k: String in ["strawcut", "strawend"]:  # (D179: a thatch's cut eave, straw ends on)
		if n.contains(k):
			return "strawend"
	for k: String in ["straw", "thatch", "basket", "zaru", "sheaf", "tawara", "hay", "burlap", "rope", "steamer", "hoiro", "tray"]:
		if n.contains(k):
			return "straw"
	for k: String in FOODS:
		if n.contains(k):
			return "food"
	if grain:
		return "wood"
	for k: String in ["wood", "plank", "post", "beam", "shingle", "board", "barge", "rafter", "soffit", "counter", "deck",
			"floor", "porch", "rail", "log", "bamboo", "crate", "barrel", "step", "bench", "cart", "wheel", "tub", "bucket", "usu", "kine", "press", "lever", "counter"]:
		if n.contains(k):
			return "wood"
	return "plain"


## D213 (the owner: "keep the stall goods clean from snow"): food, fish and wares (bowls, plates, cups, jars, pots,
## bottles) never take snow, even on an open shelf.
const GOODS_WORDS: Array[String] = ["goods", "fish", "bowl", "plate", "dish", "cup", "jar", "pot", "bottle", "sake",
	"tea", "food", "fruit", "ware", "sauce", "egg", "rice", "bun", "cake", "candy", "pickle", "tofu", "noodle", "item"]


static func is_goods(base: String) -> bool:
	var n: String = base.to_lower()
	for k: String in FOODS:
		if n.contains(k):
			return true
	for k: String in GOODS_WORDS:
		if n.contains(k):
			return true
	return false


static func _soft_material(look: Look, colour: Color) -> ShaderMaterial:
	var fam: String = family_of(look.base, look.grain)
	var f: Array = FAMILIES[fam]
	var material := ShaderMaterial.new()
	material.resource_name = "Soft_" + look.base
	material.shader = SOFT_SHADER
	if fam == "food" or is_goods(look.base):
		material.set_shader_parameter(&"snow_take", 0.0)  # (D213: goods stay clean)
	var grade: Color = Color(0.70, 0.63, 0.54) if fam == "straw" else (Color(0.42, 0.55, 0.52) if fam == "water" else Color.WHITE)  # (thatch: less glaring; still water: deep and glossy)
	var c := Color(colour.r * grade.r, colour.g * grade.g, colour.b * grade.b, colour.a)
	if fam != "water" and fam != "food":
		c = warm(c)
	material.set_shader_parameter(&"albedo", c)
	var tex: String = "plain" if fam == "food" or fam == "water" else fam
	material.set_shader_parameter(&"detail_map", load(DETAIL_DIR + tex + "_detail.png"))
	material.set_shader_parameter(&"detail_normal", load(DETAIL_DIR + tex + "_normal.png"))
	material.set_shader_parameter(&"detail_size", f[0])
	material.set_shader_parameter(&"detail_strength", f[1])
	material.set_shader_parameter(&"bump_strength", f[2])
	material.set_shader_parameter(&"roughness_value", f[3])
	material.set_shader_parameter(&"specular_value", f[4])
	if fam == "food" or fam == "paper" or fam == "water":
		material.set_shader_parameter(&"foot_amount", 0.0)
	if look.glow:
		material.set_shader_parameter(&"glow_amount", GLOW_AMOUNT * (1.8 if fam == "paper" else 1.3))
	return material


## D156 (the owner: cuter, "softer, warmer colours", details kept): every solid world surface a little warmer and
## softer: greys drawn toward a warm cream, a touch lighter, the deepest darks lifted, saturation eased a little.
const WARM_TINT: Color = Color(1.0, 0.93, 0.82)
const WARM_MIX: float = 0.12


static func warm(c: Color) -> Color:
	var lum: float = c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	var grey := Color(lum, lum, lum)
	var out: Color = c.lerp(grey, 0.08)  # (a little less saturated: pastel)
	out = out.lerp(Color(WARM_TINT.r * lum * 1.15, WARM_TINT.g * lum * 1.15, WARM_TINT.b * lum * 1.15), WARM_MIX)  # (warmer)
	out = Color(0.04 + out.r * 0.98, 0.035 + out.g * 0.98, 0.03 + out.b * 0.98, c.a)  # (the darkest darks lifted, softer)
	return out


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
const CLEAN_OF_SNOW: Array[String] = ["parasol", "umbrella", "wagasa", "karakasa", "bangasa", "nodate",
	"field_plot", "paddy",  # (D782, the owner: "don't cover the plots in snow, nor the rice paddies")
	"kite_", "goldfish_lantern", "river_lantern", "sky_lantern", "lantern_string", "floating_lantern"]  # (D1336: festival decorations: never in the weather)
static var _clean_copies: Dictionary = {}  # shared material -> its copy without snow (D672)


## D827: the market's gravel tiles' colour, for a model's own gravel court.
const GRAVEL_COLOUR: Color = Color(0.45, 0.42, 0.355)


static func apply(root: Node, allow_soft: bool = true) -> Array[Vector3]:
	var was: bool = soft_world
	soft_world = soft_world and allow_soft  # (characters and item icons keep the toon look: D115)
	var glows: Array[Vector3] = []
	# D672 (the owner: "the snow on the umbrella doesn't look good: remove it, keep it as it was"): umbrellas and
	# parasols never take snow
	var path: String = (String(root.scene_file_path) + " " + String(root.name)).to_lower()
	var clean: bool = CLEAN_OF_SNOW.any(func(w: String) -> bool: return path.contains(w))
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
			if look.base == "FootMoss" or look.base == "FootSoil":  # (D252: no green circles under trees)
				mesh_instance.set_surface_override_material(surface, natural_base())
				parsed += 1
				continue
			# D827 (the owner: "a flat pale patch under the Inari shrine", D790): a model's own flat gravel ground: the
			# shrine's takes the land's own look (it blends in); any other's (the town hall's court) the market's gravel
			if look.base == "Gravel":
				if path.contains("shrine_inari"):
					mesh_instance.set_surface_override_material(surface, natural_base())
					parsed += 1
					continue
				if source is BaseMaterial3D:
					var darker := (source as BaseMaterial3D).duplicate() as BaseMaterial3D
					darker.albedo_color = GRAVEL_COLOUR
					source = darker
			var made: Material = material_for(look, source)
			if clean and made is ShaderMaterial:  # (D672: an umbrella or a parasol: no snow on it)
				if not _clean_copies.has(made):
					var copy := (made as ShaderMaterial).duplicate() as ShaderMaterial
					copy.set_shader_parameter(&"snow_take", 0.0)
					_clean_copies[made] = copy
				made = _clean_copies[made]
			mesh_instance.set_surface_override_material(surface, made)
			casts_shadow = casts_shadow or look.shadow
			parsed += 1
			if look.bill:  # (camera-facing cards reach past the mesh's own bounds: don't cull them early)
				mesh_instance.extra_cull_margin = 1.5
			if look.glow:
				var aabb: AABB = _surface_aabb(mesh, surface)
				glows.append(mesh_instance.global_transform * aabb.get_center())
		if parsed > 0 and not casts_shadow:
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	soft_world = was
	return glows


## The toon material for a look (cached by look and colour).
static func material_for(look: Look, source: Material) -> Material:
	var colour: Color = Color.WHITE
	var texture: Texture2D = null
	if source is BaseMaterial3D:
		colour = (source as BaseMaterial3D).albedo_color
		texture = (source as BaseMaterial3D).albedo_texture
	var key: String = ("soft|" if soft_world else "") + "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s%s%s" % [look.base, look.grain, look.glow, look.card, look.face, look.pattern, look.soft, colour.to_html(),
		texture.get_instance_id() if texture != null else 0, int(look.vcol), int(look.bill), int(look.plant)]
	if _cache.has(key):
		return _cache[key]
	if soft_world and look.face.is_empty() and look.card.is_empty() and look.soft.is_empty() and not look.character \
			and look.pattern.is_empty() and not look.vcol and not look.bill and not look.plant and texture == null:
		var soft: ShaderMaterial = _soft_material(look, colour)
		_cache[key] = soft
		return soft
	var material := ShaderMaterial.new()
	material.resource_name = "Toon_" + look.base
	if not look.face.is_empty():
		material.shader = FACE_LAYERS_SHADER if look.base == "FaceLayers" else FACE_SHADER
		material.set_shader_parameter(&"atlas", texture)
	else:
		material.shader = TOON_SHADER
		material.set_shader_parameter(&"albedo", colour)
		material.set_shader_parameter(&"shadow_tint", OBJECT_SHADOW)
		if not soft_world or look.character or is_goods(look.base):
			material.set_shader_parameter(&"snow_take", 0.0)  # (D212, D213: characters, item icons and goods stay clean)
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
		if soft_world and (look.plant or look.vcol or not look.card.is_empty()) and look.face.is_empty() and look.soft.is_empty():
			_soften_plant(material, look, colour)
	_cache[key] = material
	return material


## D252: the soft soil-and-moss foot under trees, fading into the grass (shared by every tree).
static var _natural_base: ShaderMaterial = null


static func natural_base() -> ShaderMaterial:
	if _natural_base == null:
		_natural_base = ShaderMaterial.new()
		_natural_base.resource_name = "NaturalBase"
		_natural_base.shader = load("res://src/world/toon/natural_base.gdshader") as Shader
	return _natural_base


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
