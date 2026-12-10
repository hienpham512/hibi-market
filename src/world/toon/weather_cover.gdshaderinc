// D212 (the owner: "when the weather happens, buildings, tiles, rivers, lakes, sea, ground need that look too: snowing,
// raining, leaves falling, like Hay Day"): what the weather leaves on the world's surfaces, from three global values the
// Weather node eases up and down (0..1 each):
//   snow_cover  white settling on everything that faces up (roofs, ground, tiles, ledges), patchy at first, then whole;
//   wetness     rain: surfaces darker and glossy;
//   leaf_cover  autumn leaves gathering on the ground (ground_leaves(), the ground shader only).
global uniform float snow_cover;
global uniform float wetness;
global uniform float leaf_cover;

float wc_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float wc_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(wc_hash(i), wc_hash(i + vec2(1.0, 0.0)), u.x), mix(wc_hash(i + vec2(0.0, 1.0)), wc_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// The colour with snow on it where the surface faces up (world normal), drifts broken by noise until it lies thick.
// `take`: how much snow this surface holds (plants and crops a light dusting, never white over).
vec3 snow_on_part(vec3 base, vec3 world_normal, vec3 world_pos, float take) {
	if (snow_cover <= 0.001 || take <= 0.0) {
		return base;
	}
	float up = smoothstep(0.3, 0.75, world_normal.y);
	float drift = wc_noise(world_pos.xz * 1.7) * 0.6 + wc_noise(world_pos.xz * 5.3) * 0.4;
	float amount = up * smoothstep(1.0 - snow_cover * 1.25, 1.15 - snow_cover * 1.25, drift - 0.1 + snow_cover * 0.35);
	vec3 snow = vec3(0.93, 0.95, 0.99) * (0.92 + 0.08 * wc_noise(world_pos.xz * 11.0));
	return mix(base, snow, clamp(amount, 0.0, 1.0) * min(1.0, snow_cover * 1.4) * take);
}

vec3 snow_on(vec3 base, vec3 world_normal, vec3 world_pos) {
	return snow_on_part(base, world_normal, world_pos, 1.0);
}

// Rain: darker, as wet things are.
vec3 wet_on(vec3 base) {
	return base * (1.0 - 0.3 * wetness);
}

// Rain: how much smoother (glossier) a surface gets.
float wet_roughness(float roughness, vec3 world_normal) {
	return mix(roughness, 0.22, wetness * 0.75 * smoothstep(0.2, 0.8, world_normal.y));
}

// Autumn leaves lying on the ground: scattered single leaves in orange, red, yellow and brown, more where they gather.
vec3 ground_leaves(vec3 base, vec3 world_pos) {
	if (leaf_cover <= 0.001) {
		return base;
	}
	vec2 cell = floor(world_pos.xz * 2.6);
	vec2 inside = fract(world_pos.xz * 2.6) - 0.5;
	float pick = wc_hash(cell);
	float gather = wc_noise(world_pos.xz * 0.35);
	float here = step(1.0 - leaf_cover * (0.25 + 0.6 * gather), pick);
	float shape = 1.0 - smoothstep(0.18, 0.3, length(inside * vec2(1.0, 1.7 + pick)));
	vec3 tones[4] = vec3[](vec3(0.86, 0.44, 0.14), vec3(0.74, 0.20, 0.12), vec3(0.90, 0.70, 0.22), vec3(0.52, 0.32, 0.18));
	vec3 leaf = tones[int(wc_hash(cell + 7.0) * 3.99)];
	return mix(base, leaf, here * shape);
}

// Rain: puddles where the ground lies flat (the ground shader only).
float puddle(vec3 world_pos, vec3 world_normal) {
	if (wetness <= 0.001) {
		return 0.0;
	}
	float flat_ground = smoothstep(0.92, 0.99, world_normal.y);
	float n = wc_noise(world_pos.xz * 1.4) * 0.65 + wc_noise(world_pos.xz * 4.1) * 0.35;
	return flat_ground * smoothstep(0.84, 0.88, n) * wetness * 0.7;  // (small, few)
}

// Rain on water: rings spreading where drops land, in random cells, each fading as it grows (rivers, lakes, the sea).
float rain_rings(vec2 p, float t) {
	if (wetness <= 0.001) {
		return 0.0;
	}
	float total = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		vec2 q = p * (layer == 0 ? 1.6 : 2.3) + float(layer) * 7.3;
		vec2 cell = floor(q);
		vec2 centre = cell + vec2(wc_hash(cell), wc_hash(cell + 3.1)) * 0.7 + 0.15;
		float phase = fract(t * (1.1 + 0.5 * wc_hash(cell + 9.7)) + wc_hash(cell + 5.3));
		float d = length(q - centre);
		float r = phase * 0.45;
		total += (1.0 - smoothstep(0.0, 0.035, abs(d - r))) * (1.0 - phase) * step(0.35, wc_hash(cell + 1.7));
	}
	return clamp(total, 0.0, 1.0) * wetness;
}

// Snow: the water's colour colder and greyer under a snowy sky.
vec3 snowy_water(vec3 colour) {
	return mix(colour, vec3(0.55, 0.62, 0.68), snow_cover * 0.3);
}


// Autumn leaves caught in the lawn's grass: whole blades taking a fallen leaf's colour in scattered cells.
vec3 grass_leaves(vec3 base, vec3 world_pos) {
	if (leaf_cover <= 0.001) {
		return base;
	}
	vec2 cell = floor(world_pos.xz * 3.0);
	float pick = wc_hash(cell + 11.0);
	float gather = wc_noise(world_pos.xz * 0.35);
	float here = step(1.0 - leaf_cover * (0.18 + 0.5 * gather), pick);
	vec3 tones[4] = vec3[](vec3(0.86, 0.44, 0.14), vec3(0.74, 0.20, 0.12), vec3(0.90, 0.70, 0.22), vec3(0.52, 0.32, 0.18));
	return mix(base, tones[int(wc_hash(cell + 7.0) * 3.99)], here);
}
