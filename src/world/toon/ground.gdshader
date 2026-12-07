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
// More streets (a town's grid): rectangles (x0, z0, x1, z1), the first street_count used.
uniform vec4 streets[32];
uniform int street_count = 0;
uniform vec3 shadow_tint : source_color = vec3(0.26, 0.34, 0.46);
// Terrain (the big world, WorldTerrain): sand at the water's edge, rock on steep slopes, a darker forest floor and
// cool far peaks higher up. Off for the flat look-dev ground.
uniform bool terrain = false;
uniform float water_level = -0.75;
uniform vec3 sand : source_color = vec3(0.93, 0.86, 0.70);
uniform vec3 sand_wet : source_color = vec3(0.70, 0.64, 0.52);
uniform vec3 rock : source_color = vec3(0.50, 0.56, 0.52);
uniform vec3 rock_warm : source_color = vec3(0.58, 0.60, 0.54);
uniform vec3 forest_floor : source_color = vec3(0.30, 0.46, 0.32);
uniform vec3 peak : source_color = vec3(0.56, 0.62, 0.66);

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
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
	for (int i = 0; i < street_count; i++) {
		vec4 s = streets[i];
		vec2 c = (s.xy + s.zw) * 0.5;
		vec2 h = (s.zw - s.xy) * 0.5 - vec2(0.8);
		vec2 q = abs(p.xz - c) - h;
		float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.8;
		in_plaza = max(in_plaza, 1.0 - smoothstep(-0.25, 0.05, sd + edge_noise * 2.0));
	}
	vec3 ground = mix(earth_dark, earth, smoothstep(0.3, 0.7, fbm(p * 0.6)));
	ground *= painted_variation(p, 0.04, 3.0);
	vec3 colour = mix(grass, ground, in_plaza);
	if (terrain) {
		float h = p.y;
		float wobble = (fbm(p * 0.7) - 0.5) * 0.35;
		// higher land: a darker forest floor, then cool far peaks
		colour = mix(colour, forest_floor * painted_variation(p, 0.06, 0.8), smoothstep(3.0, 9.0, h + wobble * 4.0) * (1.0 - in_plaza));
		colour = mix(colour, peak * painted_variation(p, 0.05, 0.5), smoothstep(26.0, 45.0, h + wobble * 10.0));
		// steep slopes: rock
		float steep = smoothstep(0.62, 0.45, world_normal.y + wobble * 0.15);
		colour = mix(colour, mix(rock, rock_warm, fbm(p * 0.3)) * painted_variation(p, 0.05, 2.0), steep);
		// the shore: pale sand just above the water, wet sand below it
		float beach = 1.0 - smoothstep(water_level + 0.35, water_level + 0.9, h + wobble);
		colour = mix(colour, sand * painted_variation(p, 0.04, 2.5), beach * (1.0 - steep * 0.6));
		colour = mix(colour, sand_wet, smoothstep(water_level + 0.05, water_level - 0.6, h));
	}
	ALBEDO = colour;
}

void light() {
	DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL, shadow_tint);
}
