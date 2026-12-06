class_name CameraLimits
extends Resource
## The market camera's limits (docs/tech-architecture.md, "Camera"): data
## only (data/camera/market_camera.tres), tuned without code.

## Distance from the pivot to the camera, metres: closest (one stall) to farthest (the whole market).
@export var min_distance: float = 8.0
@export var max_distance: float = 30.0
## Degrees down from level at the farthest and closest zoom (never level with the ground).
@export_range(20.0, 80.0, 1.0) var pitch_far: float = 42.0
@export_range(20.0, 80.0, 1.0) var pitch_near: float = 32.0
## Field of view, degrees (narrow, art bible: 20-30).
@export_range(10.0, 60.0, 1.0) var fov: float = 26.0
## Where the pivot may go (x, z in metres): the camera stays inside the map.
@export var bounds: Rect2 = Rect2(-14, -14, 28, 28)
## Zoom change per wheel notch (0..1 of the whole range).
@export_range(0.01, 0.5, 0.01) var zoom_step: float = 0.08
## Pan speed with the keys, metres per second at the farthest zoom.
@export var pan_speed: float = 14.0
## Seconds for a 90° turn and for zoom/pan easing.
@export var turn_seconds: float = 0.45
@export var ease_seconds: float = 0.18
