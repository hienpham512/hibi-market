// D181, a real pond's clear water (the owner: "make it look like a real fish pond"): see-through, the bed, weeds and
// fish showing through it, bent a little by the ripples; the colour deepening into a dark green the more water is seen
// through (from the depth buffer), the sky caught at grazing angles, the sun glinting on the ripples, soft where it
// meets the stones. Dimmed at night.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

global uniform vec4 sky_horizon_colour;
global uniform float night_glow;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
uniform vec3 clear_tint : source_color = vec3(0.93, 0.98, 0.92);
uniform vec3 deep_colour : source_color = vec3(0.10, 0.22, 0.17);
uniform float murk = 1.1;  // how quickly the water closes in, per metre seen through
uniform float ripple = 0.055;
uniform float refraction = 0.035;
uniform float sky_amount : hint_range(0.0, 1.0) = 0.45;

varying vec3 world_pos;

vec2 ripples(vec2 p, float t) {
	vec2 g = vec2(0.0);
	g += vec2(sin(p.x * 6.3 + t * 1.3), cos(p.y * 5.7 + t * 1.1)) * 0.5;
	g += vec2(sin(p.y * 9.1 - t * 1.7 + p.x * 2.3), cos(p.x * 8.3 + t * 1.5 - p.y * 1.9)) * 0.3;
	g += vec2(sin((p.x + p.y) * 14.0 + t * 2.3), cos((p.x - p.y) * 13.0 - t * 2.1)) * 0.2;
	return g;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 g = ripples(world_pos.xz, TIME) * ripple;
	vec3 n_world = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	vp.xyz /= vp.w;
	float thick = max(-vp.z - (-VERTEX.z), 0.0);
	vec2 ruv = SCREEN_UV + g * refraction / max(0.4, -VERTEX.z * 0.08);
	vec3 behind = textureLod(screen_tex, ruv, 0.0).rgb;
	float closed = 1.0 - exp(-thick * murk);
	vec3 col = mix(behind * clear_tint, deep_colour, closed);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	col = mix(col, sky_horizon_colour.rgb * 0.9, fres * sky_amount);
	float night = 1.0 - 0.7 * night_glow;
	ALBEDO = vec3(0.0);
	EMISSION = col * night;
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	ALPHA = clamp(thick * 10.0, 0.0, 1.0);
}
