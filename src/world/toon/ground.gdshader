// The ground: painted grass with soft colour patches, an earth plaza under the
// market with a soft painted edge, cool landscape shadows (art bible "Palette").
shader_type spatial;
#include "res://src/world/toon/weather_cover.gdshaderinc"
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
// Painted paths from the market's grid (D75, the owner: "square tiles look unnatural"): a coverage map smoothed by the
// game (soft rounded outlines) and a kind map (0 earth, 1 stone, 2 brick, 3 cobbles, 4 gravel, 5 plaza stones), over
// path_rect (x, z, width, depth in metres).
uniform bool use_path_map = false;
uniform sampler2D path_cover : filter_linear, repeat_disable;
uniform sampler2D path_kind : filter_nearest, repeat_disable;
uniform vec4 path_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 gravel_colour : source_color = vec3(0.80, 0.77, 0.70);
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

// The soft style (D115): deeper grass, darker stone with mossy joints and depth on each stone, in plain soft light.
uniform bool soft = false;
// D168: the grass as a dense lawn (a painted texture of blades seen from above, two samples blended to hide the
// repeat), under the modelled blades.
uniform bool use_lawn = false;
// D181: holes in the ground where ponds are (their beds lie below it): (centre x, centre z, half x, half z), and yaw.
uniform vec4 holes[4];
uniform float hole_yaw[4];
uniform int hole_count = 0;
uniform sampler2D lawn : source_color, filter_linear_mipmap, repeat_enable;
uniform float lawn_tile = 1.5;
// D993 (the owner: "the grass ground's colour is too dark: find a better colour that fits"): the lawn's brightness
// (it was darkened to 0.74 on top of its patches) and a tint toward a fresh, sunlit green
uniform float lawn_gain = 1.3;
uniform vec3 lawn_tint = vec3(1.0, 1.12, 0.84);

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
		vec3 c = cells(p * (soft ? 2.2 : 1.35));
		float grout = 1.0 - smoothstep(0.03, soft ? 0.12 : 0.09, c.y - c.x);
		vec3 stone = stone_colour * (0.9 + 0.18 * c.z);
		if (soft) {
			stone = mix(vec3(0.40, 0.39, 0.36), vec3(0.52, 0.50, 0.45), c.z) * (0.86 + 0.2 * fbm(vec3(p * 6.0, 0.0)));
			stone *= 0.78 + 0.22 * smoothstep(0.0, 0.35, c.y - c.x);  // (each stone rounded: darker toward its edge)
			return mix(stone, vec3(0.26, 0.31, 0.20), grout);  // (moss in the joints)
		}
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
		if (soft) {
			cobble = mix(vec3(0.46, 0.45, 0.42), vec3(0.60, 0.58, 0.53), c.z) * (0.74 + 0.26 * smoothstep(0.0, 0.3, c.y - c.x));
			return mix(cobble, vec3(0.25, 0.30, 0.19), gap);
		}
		return mix(cobble, earth_colour * 0.8, gap);
	}
	if (kind == 4 && soft) {  // (gravel: small grey stones packed in dark earth)
		vec3 c = cells(p * 9.0);
		float pebble = smoothstep(0.36, 0.2, c.x);
		vec3 g = mix(vec3(0.30, 0.27, 0.22), vec3(0.50, 0.48, 0.44), c.z);
		return mix(vec3(0.27, 0.24, 0.19), g * (0.8 + 0.2 * smoothstep(0.35, 0.1, c.x)), pebble);
	}
	if (kind == 5 && soft) {  // (big stone slabs, worn and mossy at the joints)
		vec2 b = p;
		b.x += step(1.0, mod(floor(b.y), 2.0)) * 0.5;
		vec2 f = fract(b);
		float joint = 1.0 - smoothstep(0.0, 0.06, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		vec3 slab = mix(vec3(0.42, 0.41, 0.38), vec3(0.54, 0.52, 0.47), hash31(vec3(floor(b), 5.0))) * (0.85 + 0.2 * fbm(vec3(p * 5.0, 1.0)));
		slab *= 0.8 + 0.2 * smoothstep(0.0, 0.2, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		return mix(slab, vec3(0.24, 0.30, 0.18), joint);
	}
	if (kind == 0 && soft) {  // (packed earth with a scatter of pebbles)
		vec3 c = cells(p * 6.0);
		float pebble = smoothstep(0.16, 0.08, c.x) * step(0.55, c.z);
		return mix(earth_colour, vec3(0.50, 0.48, 0.44) * (0.8 + 0.3 * c.z), pebble);
	}
	if (kind == 4) {
		vec3 c = cells(p * 7.0);
		float pebble = smoothstep(0.32, 0.18, c.x);
		vec3 g = gravel_colour * (0.92 + 0.16 * hash31(vec3(floor(p * 7.0), 3.0)));
		return mix(g, mix(stone_colour * 0.9, vec3(0.66, 0.63, 0.58), c.z), pebble * 0.7);
	}
	if (kind == 5) {
		vec2 b = p / vec2(1.0, 1.0);
		b.x += step(1.0, mod(floor(b.y), 2.0)) * 0.5;
		vec2 f = fract(b);
		float joint = 1.0 - smoothstep(0.0, 0.05, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		vec3 slab = stone_colour * (0.95 + 0.12 * hash31(vec3(floor(b), 5.0)));
		return mix(slab, grout_colour, joint * 0.8);
	}
	return earth_colour;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = world_pos;
	for (int i = 0; i < hole_count; i++) {
		vec2 d = p.xz - holes[i].xy;
		float c = cos(hole_yaw[i]);
		float s = sin(hole_yaw[i]);
		vec2 q = vec2(c * d.x - s * d.y, s * d.x + c * d.y) / holes[i].zw;
		if (dot(q, q) < 1.0) {
			discard;
		}
	}
	float patches = fbm(p * 0.32);
	vec3 grass = mix(grass_dark, grass_light, smoothstep(0.35, 0.7, patches));
	grass *= painted_variation(p, 0.05, 1.3);
	if (soft) {  // (deep olive and yellow-green, darker in hollows, fine blades, clover and tiny wild flowers)
		grass = mix(vec3(0.15, 0.25, 0.12), vec3(0.34, 0.43, 0.18), smoothstep(0.25, 0.8, patches));
		grass = mix(grass, vec3(0.40, 0.44, 0.19), smoothstep(0.62, 0.9, fbm(p * 1.7)) * 0.35);
		grass = mix(grass, vec3(0.22, 0.34, 0.16), smoothstep(0.55, 0.8, fbm(p * 3.1 + 11.0)) * 0.5);  // (clover)
		grass *= (0.78 + 0.34 * fbm(p * 9.0)) * 0.74;
		vec3 fl = cells(p.xz * 5.0);
		float bloom = step(0.86, fl.z) * (1.0 - smoothstep(0.04, 0.07, fl.x)) * smoothstep(0.45, 0.6, fbm(p * 0.5));
		vec3 petal = fl.z > 0.95 ? vec3(0.95, 0.92, 0.84) : (fl.z > 0.9 ? vec3(0.95, 0.80, 0.36) : vec3(0.86, 0.62, 0.74));
		grass = mix(grass, petal, bloom);
		if (use_lawn) {
			vec2 q = p.xz / lawn_tile;
			vec2 r = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p.xz / (lawn_tile * 2.3) + vec2(0.37, 0.71);
			vec3 l = mix(texture(lawn, q).rgb, texture(lawn, r).rgb, 0.45);
			l = mix(l, vec3(dot(l, vec3(0.3, 0.55, 0.15))), 0.08);  // (a touch less vivid)
			grass = l * lawn_tint * mix(0.78, 1.0, smoothstep(0.25, 0.8, patches)) * (0.88 + 0.2 * fbm(p * 0.7)) * lawn_gain;
		}
	}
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
	float path_edge = 0.0;
	if (use_path_map) {
		vec2 uv = (p.xz - path_rect.xy) / path_rect.zw;
		if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
			float cover = texture(path_cover, uv).r;
			float wob = (fbm(p * 1.3) - 0.5) * 0.22 + (fbm(p * 4.0) - 0.5) * 0.06;
			float here = smoothstep(0.40, 0.52, cover + wob);
			path_edge = here * (1.0 - smoothstep(0.52, 0.66, cover + wob));
			vec2 jitter = vec2(fbm(p * 0.9) - 0.5, fbm(p * 0.9 + 7.0) - 0.5) * (1.6 / path_rect.zw);
			int pk = int(round(texture(path_kind, uv + jitter).r * 15.0)) - 1;
			if (here > 0.3 && pk >= 0) { kind = pk; }
			in_plaza = max(in_plaza, here);
		}
	}
	vec3 ground = mix(earth_dark, earth, smoothstep(0.3, 0.7, fbm(p * 0.6)));
	if (soft) {
		ground = mix(vec3(0.42, 0.36, 0.28), vec3(0.54, 0.47, 0.37), smoothstep(0.3, 0.7, fbm(p * 0.6)));
	}
	ground *= painted_variation(p, 0.04, 3.0);
	ground = paving(kind, p.xz, ground);
	ground *= 1.0 - path_edge * 0.18;  // (a soft darker rim where the path meets the grass)
	vec3 colour = mix(grass, ground, in_plaza);
	if (terrain) {
		float h = p.y;
		float wobble = (fbm(p * 0.7) - 0.5) * 0.35;
		// higher land: a darker forest floor, then cool far peaks
		colour = mix(colour, forest_floor * painted_variation(p, 0.06, 0.8), smoothstep(3.0, 9.0, h + wobble * 4.0) * (1.0 - in_plaza));
		colour = mix(colour, peak * painted_variation(p, 0.05, 0.5), smoothstep(26.0, 45.0, h + wobble * 10.0));
		// steep slopes: rock
		float steep = smoothstep(0.62, 0.45, world_normal.y + wobble * 0.15);
		vec3 rock_c = mix(rock, rock_warm, fbm(p * 0.3)) * painted_variation(p, 0.05, 2.0);
		if (soft) {  // (layered stone: dark seams along the strata, cracks, moss where it leans back)
			float strata = 0.5 + 0.5 * sin(p.y * 2.6 + fbm(p * 0.8) * 5.0);
			float crack = smoothstep(0.62, 0.7, fbm(p * vec3(2.5, 0.6, 2.5)));
			rock_c = mix(vec3(0.24, 0.25, 0.23), vec3(0.38, 0.37, 0.33), fbm(p * 1.3)) * (0.78 + 0.25 * strata) * (1.0 - 0.35 * crack);
			rock_c = mix(rock_c, vec3(0.24, 0.32, 0.18), smoothstep(0.55, 0.75, world_normal.y + (fbm(p * 2.0) - 0.5) * 0.5) * 0.7);
		}
		colour = mix(colour, rock_c, steep);
		// the shore: pale sand just above the water, wet sand below it
		float beach = soft ? 1.0 - smoothstep(water_level + 0.08, water_level + 0.3, h + wobble * 0.4)
			: 1.0 - smoothstep(water_level + 0.35, water_level + 0.9, h + wobble);
		colour = mix(colour, sand * painted_variation(p, 0.04, 2.5), beach * (1.0 - steep * 0.6));
		colour = mix(colour, sand_wet, smoothstep(water_level + 0.05, water_level - 0.6, h));
	}
	// D212: the weather on the ground: leaves, then rain (darker, puddles that mirror a little), then snow over all
	colour = ground_leaves(colour, world_pos);
	float pool = puddle(world_pos, world_normal);
	colour = mix(wet_on(colour, world_pos), colour * 0.55 + vec3(0.03, 0.04, 0.05), pool);
	colour = snow_on(colour, world_normal, world_pos);
	ALBEDO = colour;
	ROUGHNESS = mix(0.95, 0.35, pool);
}

void light() {
	if (soft) {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	} else {
		DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL, shadow_tint);
	}
}
