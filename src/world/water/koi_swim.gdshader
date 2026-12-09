// D181, a koi swimming: its painted colours, glossy; its body bending in a travelling wave that grows to its tail (the
// head at +X), quicker when it hurries (instance `speed`), each fish in its own time (`phase`).
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

instance uniform float phase = 0.0;
instance uniform float speed = 1.0;

varying vec3 col;

void vertex() {
	float behind = clamp((0.24 - VERTEX.x) / 0.48, 0.0, 1.4);
	VERTEX.z += sin(TIME * 7.0 * speed + phase - VERTEX.x * 13.0) * 0.032 * behind * behind;
	col = COLOR.rgb;
}

void fragment() {
	ALBEDO = col;
	ROUGHNESS = 0.32;
	SPECULAR = 0.55;
}
