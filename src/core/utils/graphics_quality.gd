class_name GraphicsQuality
extends RefCounted
## D195, the owner: "the game is too heavy, can we reduce the resolution to make it lighter?". Settings > Graphics:
## the 3D world is drawn smaller and upscaled (FSR), and the shadows get smaller; the UI is always drawn at full size.
##   LOW    60% 3D, FSR, small shadows
##   MEDIUM 75% 3D, FSR (the default)
##   HIGH   full size
## D201 (the owner: "the game is so laggy… the new realistic art is too heavy"), also:
##   detail   how coarse a far or small model may be drawn (the viewport's mesh_lod_threshold, in pixels): 12 / 6 / 2
##   grass    how many grass tufts the lawns grow: 45% / 70% / 100% (the next time a place is built)
##   shadows  small plants (bushes, flowers, crops) cast their own shadows only on High (the next time a place is built)
## D215 (the owner: "still very laggy because of the HD art; reduce the resolution of the art"), also:
##   pictures the characters' painted colours and faces drawn at 256 / 512 / 1024 px (TextureBudget)
##   shadows  the sun's shadow map 1024 / 2048 / 4096
##   grass    30% / 50% / 100%
##   bounce   the bounce light between surfaces (SSIL) only on High; the soft corner shade (SSAO) off on Low
## D399 (the owner 12 Dec: "the game is very low fps"): the share above is of the window's real pixels, so a big
## or Retina screen in full screen drew 2-3 times the pixels the game was tuned at (40 fps at 2560 x 1440). Each level
## now has a pixel budget too (BUDGETS: about 1280 x 720 / 1600 x 900 / 2560 x 1440): the 3D is drawn at the smaller of
## the two and upscaled (FSR); the UI stays sharp at the full size. Applied again whenever the window changes size.
## D400 (the owner said yes, 12 Dec): the soft corner shade (SSAO) only on High; Medium's grass 35%.
## Saved on this device (DeviceSettings).

enum Level { LOW, MEDIUM, HIGH }

const SECTION: String = "graphics"
const KEY: String = "quality"
const SCALES: Array[float] = [0.6, 0.75, 1.0]
## The most pixels the 3D is drawn with at each level (then upscaled to the window).
const BUDGETS: Array[int] = [1280 * 720, 1600 * 900, 2560 * 1440]
const MIN_SCALE: float = 0.3
const SHADOWS: Array[int] = [1024, 2048, 4096]
const LOD_PIXELS: Array[float] = [12.0, 6.0, 2.0]
const GRASS: Array[float] = [0.3, 0.35, 1.0]  # (D400: Medium 50% -> 35%, the farm's grass cost 2.7 ms a frame)
const TEXTURE_SIDES: Array[int] = [256, 512, 1024]

static var settings_path: String = DeviceSettings.DEFAULT_PATH


static func current() -> Level:
	return clampi(int(DeviceSettings.get_value(settings_path, SECTION, KEY, Level.MEDIUM)), 0, 2) as Level


static func set_level(level: Level, viewport: Viewport) -> void:
	DeviceSettings.set_value(settings_path, SECTION, KEY, int(level))
	apply(viewport)
	TextureBudget.clear()


## Sets the window's viewport to the saved level (on start and when changed).
static func apply(viewport: Viewport) -> void:
	if viewport == null:
		return
	var level: Level = current()
	apply_scale(viewport)
	RenderingServer.directional_shadow_atlas_set_size(SHADOWS[level], true)
	viewport.mesh_lod_threshold = LOD_PIXELS[level]


## The 3D's drawing size for the window's size now (on start, on a level change, whenever the window is resized).
static func apply_scale(viewport: Viewport) -> void:
	if viewport == null:
		return
	var pixels: Vector2i = (viewport as Window).size if viewport is Window else Vector2i(viewport.get_visible_rect().size)
	var scale: float = scale_for(current(), pixels)
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 0.999 else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = scale


## The share of the window's pixels the 3D is drawn at: the level's share, or less to keep within its pixel budget.
static func scale_for(level: Level, window_pixels: Vector2i) -> float:
	var area: float = maxf(1.0, float(window_pixels.x) * float(window_pixels.y))
	return clampf(minf(SCALES[level], sqrt(float(BUDGETS[level]) / area)), MIN_SCALE, 1.0)


## The longest side a character's picture is drawn at (TextureBudget).
static func texture_side() -> int:
	return TEXTURE_SIDES[current()]


## Whether light bounces between surfaces (SSIL: only on High).
static func bounce_light() -> bool:
	return current() == Level.HIGH


## Whether corners get their soft shade (SSAO). D400 (the owner, 12 Dec): only on High now (1.5-3.7 ms a frame).
static func corner_shade() -> bool:
	return current() == Level.HIGH


## How much of a lawn's grass grows (1 = all of it).
static func grass_share() -> float:
	return GRASS[current()]


## Whether small plants cast their own shadows (only on High).
static func small_shadows() -> bool:
	return current() == Level.HIGH
