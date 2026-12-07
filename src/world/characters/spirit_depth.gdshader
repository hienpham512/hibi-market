// A translucent spirit's depth pass (SpiritEffects, "translucent"): drawn first (render priority -1), invisible, it
// writes the spirit's nearest surface into the depth buffer so its see-through colour pass (toon.gdshader with
// SPIRIT_TRANSLUCENT, the next pass) only shows the front-most surface: no body seen through its clothes, no arm
// seen through its chest. Same skinned vertices as the colour pass.
shader_type spatial;
render_mode unshaded, depth_draw_always, blend_mix, shadows_disabled, specular_disabled;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
