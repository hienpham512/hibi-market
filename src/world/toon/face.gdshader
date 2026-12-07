// Painted face planes (docs/asset-pipeline.md 6.3): one cell of the
// character's expression atlas (4 x 2: neutral, blink, happy, surprised,
// sleepy, worried, talking a, talking b), picked per character by the instance
// parameter `expression`. Lit by the colour of the scene's lights but never by
// the toon ramp's shadow band and never shadowed, so the face stays readable
// in shade and at night (it follows the scene's tint).
shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_lambert, specular_disabled, shadows_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 grid = vec2(4.0, 2.0);
// Soft edges (Hibi Town's blurred blush); pixels fainter than this are dropped.
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.02;
instance uniform int expression = 0;

void fragment() {
	int columns = int(grid.x);
	vec2 cell = vec2(float(expression % columns), float(expression / columns));
	vec4 c = texture(atlas, (UV + cell) / grid);
	if (c.a < alpha_cut) {
		discard;
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
}

void light() {
	// the toon ramp's lit level, whichever way the face turns; lanterns still fade with distance
	float reach = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * reach;
}
