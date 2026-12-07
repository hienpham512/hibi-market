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
// Each street's paving (the owner, 7 Dec: "brick tiles, stone tiles"): 0 earth, 1 stone flagstones, 2 brick,
// 3 cobbles. The plaza's paving: plaza_kind.
uniform int street_kinds[32];
uniform int plaza_kind = 0;
uniform vec3 stone_colour : source_color = vec3(0.80, 0.78, 0.72);
uniform vec3 brick_colour : source_color = vec3(0.74, 0.46, 0.36);
uniform vec3 grout_colour : source_color = vec3(0.56, 0.52, 0.46);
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

// Distance to the nearest and second-nearest cell centres (x, y) and that cell's id (z): flagstones and cobbles.
vec3 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash31(vec3(i + g, 1.7)), hash31(vec3(i + g, 4.3))) * 0.8 + 0.1;
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; id = hash31(vec3(i + g, 9.1)); }
			else if (d < d2) { d2 = d; }
		}
	}
	return vec3(d1, d2, id);
}

// A paving's colour at p (kind 1 stone, 2 brick, 3 cobbles), its grout darker.
vec3 paving(int kind, vec2 p, vec3 earth_colour) {
	if (kind == 1) {
		vec3 c = cells(p * 1.35);
		float grout = 1.0 - smoothstep(0.03, 0.09, c.y - c.x);
		vec3 stone = stone_colour * (0.9 + 0.18 * c.z);
		return mix(stone, grout_colour, grout);
	}
	if (kind == 2) {
		vec2 b = p / vec2(0.5, 0.24);
		b.x += step(1.0, mod(floor(b.y), 2.0)) * 0.5;
		vec2 f = fract(b);
		float mortar = 1.0 - smoothstep(0.0, 0.07, min(min(f.x, 1.0 - f.x) * 0.5, min(f.y, 1.0 - f.y)));
		float tone = hash31(vec3(floor(b), 2.0));
		return mix(brick_colour * (0.88 + 0.22 * tone), grout_colour * 1.1, mortar);
	}
	if (kind == 3) {
		vec3 c = cells(p * 3.4);
		float gap = 1.0 - smoothstep(0.05, 0.16, c.y - c.x);
		vec3 cobble = mix(stone_colour * 0.92, vec3(0.70, 0.66, 0.60), c.z);
		return mix(cobble, earth_colour * 0.8, gap);
	}
	return earth_colour;
}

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
	int kind = in_plaza > 0.5 ? plaza_kind : 0;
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
		float here = 1.0 - smoothstep(-0.25, 0.05, sd + edge_noise * 2.0);
		if (here > 0.5 && street_kinds[i] != 0) { kind = street_kinds[i]; }
		in_plaza = max(in_plaza, here);
	}
	vec3 ground = mix(earth_dark, earth, smoothstep(0.3, 0.7, fbm(p * 0.6)));
	ground *= painted_variation(p, 0.04, 3.0);
	ground = paving(kind, p.xz, ground);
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
