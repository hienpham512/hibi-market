// D130: a soft darkening of the ground under a building or a big prop, so it sits in the land instead of on it (the
// owner: "everything looks separate"). Multiplied over what is beneath: an ellipse, darkest at its middle, fading out
// well past the walls; a little green-brown, like shaded earth and grass.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.50, 0.52, 0.40);
uniform float strength = 0.55;

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float fall = smoothstep(1.0, 0.25, r);
	ALBEDO = mix(vec3(1.0), tint, fall * strength);
}
