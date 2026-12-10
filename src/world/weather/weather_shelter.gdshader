// D213: WeatherShelter's one-frame pass. A full-screen quad in front of the top-down camera turns the scene's depth
// into world height (0..1 over shelter base..base+range), so the weather knows what is under a roof.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float base = -5.0;
uniform float range = 60.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	v.xyz /= v.w;
	vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).xyz;
	ALBEDO = vec3(clamp((w.y - base) / range, 0.0, 1.0));
	ALPHA = 1.0;
}
