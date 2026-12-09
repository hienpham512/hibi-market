// D141, Hibi Town's RipeSparkle in 3D: a tiny star that twinkles over a ripe crop (a quick flash, then dark a while),
// facing the camera, added light. Each star its own phase (an instance uniform), so a ripe field glitters, never in
// step. All on the GPU: no script runs per frame.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 colour : source_color = vec3(1.0, 0.95, 0.7);
instance uniform float phase = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float t = fract(TIME * 0.55 + phase);
	float glow = pow(sin(t * PI), 3.0);
	vec2 q = (UV - 0.5) * 2.0;
	float cross = max(smoothstep(0.16, 0.0, abs(q.y)) * smoothstep(1.0, 0.1, abs(q.x)),
		smoothstep(0.16, 0.0, abs(q.x)) * smoothstep(1.0, 0.1, abs(q.y)));
	float dot_ = smoothstep(0.32, 0.0, length(q));
	float a = max(cross, dot_) * glow;
	ALBEDO = colour * a * 1.6;
}
