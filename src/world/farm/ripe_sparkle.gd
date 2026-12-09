class_name RipeSparkle
extends Node3D
## D141 (the owner: "blinking when it is ready, like Hibi Town"): Hibi Town's twinkling stars over a ripe crop, in 3D:
## four little stars over the plot, each flashing on its own beat (ripe_sparkle.gdshader). Shown while the crop is ripe.

const SHADER: Shader = preload("res://src/world/farm/ripe_sparkle.gdshader")
const SPOTS: Array[Vector3] = [Vector3(-0.3, 0.8, -0.15), Vector3(0.28, 1.0, 0.1), Vector3(0.05, 0.65, 0.25), Vector3(-0.1, 1.15, -0.05)]
static var _mesh: QuadMesh


func _ready() -> void:
	if _mesh == null:
		_mesh = QuadMesh.new()
		_mesh.size = Vector2(0.32, 0.32)
		var m := ShaderMaterial.new()
		m.shader = SHADER
		_mesh.material = m
	for i: int in SPOTS.size():
		var star := MeshInstance3D.new()
		star.mesh = _mesh
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.position = SPOTS[i]
		star.set_instance_shader_parameter(&"phase", randf())
		add_child(star)
