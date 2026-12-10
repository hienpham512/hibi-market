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
## Saved on this device (DeviceSettings).

enum Level { LOW, MEDIUM, HIGH }

const SECTION: String = "graphics"
const KEY: String = "quality"
const SCALES: Array[float] = [0.6, 0.75, 1.0]
const SHADOWS: Array[int] = [2048, 4096, 4096]
const LOD_PIXELS: Array[float] = [12.0, 6.0, 2.0]
const GRASS: Array[float] = [0.45, 0.7, 1.0]

static var settings_path: String = DeviceSettings.DEFAULT_PATH


static func current() -> Level:
	return clampi(int(DeviceSettings.get_value(settings_path, SECTION, KEY, Level.MEDIUM)), 0, 2) as Level


static func set_level(level: Level, viewport: Viewport) -> void:
	DeviceSettings.set_value(settings_path, SECTION, KEY, int(level))
	apply(viewport)


## Sets the window's viewport to the saved level (on start and when changed).
static func apply(viewport: Viewport) -> void:
	if viewport == null:
		return
	var level: Level = current()
	var scale: float = SCALES[level]
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = scale
	RenderingServer.directional_shadow_atlas_set_size(SHADOWS[level], true)
	viewport.mesh_lod_threshold = LOD_PIXELS[level]


## How much of a lawn's grass grows (1 = all of it).
static func grass_share() -> float:
	return GRASS[current()]


## Whether small plants cast their own shadows (only on High).
static func small_shadows() -> bool:
	return current() == Level.HIGH
