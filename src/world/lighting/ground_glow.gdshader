// D125: a lantern's warm pool of light on the ground, drawn as a soft additive disc so every lantern in view lights
// its ground at night, at any zoom (the real lights follow only the few nearest the camera).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 colour : source_color = vec3(1.0, 0.62, 0.32);
uniform float strength = 0.4;

varying float amount;

void vertex() {
	amount = INSTANCE_CUSTOM.r;
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float fall = pow(clamp(1.0 - r, 0.0, 1.0), 2.8);
	ALBEDO = colour * fall * strength * amount;
}
