// D186, the rivers' and lakes' clear water (the owner: "update the water in the market and the farm: clear and
// see-through like the fish pond, with fish, water animals, plants, lotus"). The pond's water, plus: its ripples drift
// with the flow (zero for a lake), a soft foam line where it meets the shore, a deeper water closing in more slowly.
// From D181, a real pond's clear water (the owner: "make it look like a real fish pond"; then: "reflect the light from the
// sun and the lights, and a little wave"): see-through, the bed, weeds and fish showing through it, bent a little by
// the ripples; the colour deepening into a dark green the more water is seen through (from the depth buffer); little
// waves moving its surface; the sky caught at grazing angles; the sun and every lantern or lamp reflected as bright
// glints on the ripples; soft where it meets the stones; dimmed at night.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert;

global uniform vec4 sky_horizon_colour;
global uniform float night_glow;
#include "res://src/world/toon/weather_cover.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
uniform vec3 clear_tint : source_color = vec3(0.80, 0.93, 0.90);  // (a cool green-blue: real pond water, not the sandy bed's yellow)
uniform vec3 deep_colour : source_color = vec3(0.08, 0.17, 0.22);  // (D862: blue, not green)
uniform float murk = 1.1;  // how quickly the water closes in, per metre seen through
uniform float ripple = 0.055;
uniform float refraction = 0.035;
uniform float sky_amount : hint_range(0.0, 1.0) = 0.45;
uniform float wave_height = 0.012;  // (metres)
uniform float glint = 3.5;  // how bright the sun's and the lamps' reflections are
uniform float glint_sharpness = 260.0;
uniform vec2 flow_direction = vec2(1.0, 0.0);
uniform float flow_speed = 0.0;
uniform vec3 foam_colour : source_color = vec3(0.95, 0.96, 0.92);
uniform float foam_width = 0.05;

varying vec3 world_pos;
varying vec3 wave_normal;

// little waves: a few travelling swells of different lengths and directions; height and slope
vec3 waves(vec2 p, float t) {
	vec3 h = vec3(0.0);  // (height, d/dx, d/dz)
	vec4 w[4] = vec4[4](vec4(0.8, 0.6, 2.1, 1.0), vec4(-0.5, 0.86, 3.3, 0.6), vec4(0.2, -0.98, 5.2, 0.35), vec4(-0.9, -0.4, 7.9, 0.2));
	for (int i = 0; i < 4; i++) {
		vec2 d = normalize(w[i].xy);
		float k = w[i].z;
		float a = w[i].w;
		float ph = dot(d, p) * k + t * sqrt(9.8 * k) * 0.35;
		h.x += sin(ph) * a;
		h.yz += d * cos(ph) * a * k;
	}
	return h;
}

vec2 ripples(vec2 p, float t) {
	vec2 g = vec2(0.0);
	g += vec2(sin(p.x * 6.3 + t * 1.3), cos(p.y * 5.7 + t * 1.1)) * 0.5;
	g += vec2(sin(p.y * 9.1 - t * 1.7 + p.x * 2.3), cos(p.x * 8.3 + t * 1.5 - p.y * 1.9)) * 0.3;
	g += vec2(sin((p.x + p.y) * 14.0 + t * 2.3), cos((p.x - p.y) * 13.0 - t * 2.1)) * 0.2;
	return g;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 h = waves(world_pos.xz, TIME);
	VERTEX.y += h.x * wave_height;
	wave_normal = normalize(vec3(-h.y * wave_height, 1.0, -h.z * wave_height));
}

void fragment() {
	vec2 drift = normalize(flow_direction + vec2(0.0001)) * flow_speed * TIME;
	vec2 g = ripples(world_pos.xz - drift, TIME) * ripple;
	vec3 n_world = normalize(wave_normal + vec3(-g.x, 0.0, -g.y));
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
	float foam = (1.0 - smoothstep(0.0, foam_width, thick)) * (0.55 + 0.45 * sin(world_pos.x * 3.0 + world_pos.z * 2.0 + TIME * 1.2));
	col = mix(col, foam_colour, clamp(foam, 0.0, 1.0) * 0.6);
	col = mix(snowy_water(col), vec3(0.86, 0.9, 0.92), rain_rings(world_pos.xz, TIME) * 0.32 * open_sky(world_pos));  // (D212: the weather on the water)
	ALBEDO = vec3(0.0);
	EMISSION = col * (1.0 - 0.7 * night_glow);
	ALPHA = clamp(thick * 10.0, 0.0, 1.0);
}

// the sun's and the lamps' reflections: sharp glints where a ripple turns the light to the eye
void light() {
	vec3 r = reflect(-LIGHT, NORMAL);
	float s = pow(max(dot(r, VIEW), 0.0), glint_sharpness);
	float broad = pow(max(dot(r, VIEW), 0.0), glint_sharpness * 0.08) * 0.08;
	SPECULAR_LIGHT += (s + broad) * LIGHT_COLOR * ATTENUATION * glint;
}
