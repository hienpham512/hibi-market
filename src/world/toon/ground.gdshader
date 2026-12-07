// The ground: painted grass with soft colour patches, an earth plaza under the
// market with a soft painted edge, cool landscape shadows (art bible "Palette").
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://src/world/toon/toon_common.gdshaderinc"

uniform vec3 grass_light : source_color = vec3(0.56, 0.70, 0.40);
uniform vec3 grass_dark : source_color = vec3(0.40, 0.58, 0.34);
uniform vec3 earth : source_color = vec3(0.84, 0.75, 0.59);
uniform vec3 earth_dark : source_color = vec3(0.76, 0.66, 0.50);
// The plaza: centre (x, z) and radii (x, z), metres.
uniform vec4 plaza = vec4(0.0, 1.0, 5.5, 4.0);
// A street of packed earth (the market, Phase C): its rectangle (x0, z0, x1, z1) in metres; zero size: none.
uniform vec4 street = vec4(0.0);
// The street's soft corner radius and painted edge width, metres.
uniform float street_round = 1.2;
uniform vec3 shadow_tint : source_color = vec3(0.26, 0.34, 0.46);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = world_pos;
	float patches = fbm(p * 0.32);
	vec3 grass = mix(grass_dark, grass_light, smoothstep(0.35, 0.7, patches));
	grass *= painted_variation(p, 0.05, 1.3);
	vec2 d = (p.xz - plaza.xy) / plaza.zw;
	float edge_noise = (fbm(p * 1.6) - 0.5) * 0.22;
	float in_plaza = 1.0 - smoothstep(0.95, 0.99, length(d) + edge_noise);
	if (street.z > street.x) {
		vec2 c = (street.xy + street.zw) * 0.5;
		vec2 h = (street.zw - street.xy) * 0.5 - vec2(street_round);
		vec2 q = abs(p.xz - c) - h;
		float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - street_round;
		in_plaza = max(in_plaza, 1.0 - smoothstep(-0.25, 0.05, sd + edge_noise * 2.5));
	}
	vec3 ground = mix(earth_dark, earth, smoothstep(0.3, 0.7, fbm(p * 0.6)));
	ground *= painted_variation(p, 0.04, 3.0);
	ALBEDO = mix(grass, ground, in_plaza);
}

void light() {
	DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL, shadow_tint);
}
