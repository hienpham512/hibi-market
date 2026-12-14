// D212/D213 (the owner: "when the weather happens, buildings, tiles, rivers, lakes, sea, ground need that look too";
// then "the snow is too much, the rain is too much, it needs to look real: players will walk the market and the farm
// in third person later; keep the stall goods clean"): what the weather leaves on the world's surfaces, from global
// values the Weather node eases up and down (0..1 each):
//   snow_cover  snow settling on what faces up and is open to the sky: a powdering first, drifts as it goes on;
//   wetness     rain: open surfaces a little darker and glossier;
//   leaf_cover  autumn leaves lying on the ground (ground_leaves(), grass_leaves()).
// Under a roof, an eave, a parasol or a tree nothing lands: shelter_map is the place seen from straight above (the
// height of the highest thing at each spot, WeatherShelter), and a surface well under it stays dry and clean.
global uniform float snow_cover;
global uniform float wetness;
global uniform float leaf_cover;
global uniform sampler2D shelter_map : filter_linear, repeat_disable;
global uniform vec4 shelter_rect;   // x0, z0, size (0: no map yet), -
global uniform vec4 shelter_level;  // base height, height range, -, -

float wc_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float wc_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(wc_hash(i), wc_hash(i + vec2(1.0, 0.0)), u.x), mix(wc_hash(i + vec2(0.0, 1.0)), wc_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// 1 where the sky is open above the point, 0 under a roof (more than about 0.7 m of something above it).
float open_sky(vec3 world_pos) {
	if (shelter_rect.z <= 0.0) {
		return 1.0;
	}
	vec2 uv = (world_pos.xz - shelter_rect.xy) / shelter_rect.z;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 1.0;
	}
	float top = texture(shelter_map, uv).r * shelter_level.y + shelter_level.x;
	return 1.0 - smoothstep(0.5, 0.9, top - world_pos.y);
}

// Where snow lies (0..1): patches that grow with the cover, with broken, grainy edges (grass and stones show through).
float snow_patch(vec3 world_pos) {
	float drift = wc_noise(world_pos.xz * 0.7) * 0.45 + wc_noise(world_pos.xz * 3.1) * 0.25 + wc_noise(world_pos.xz * 11.0) * 0.17
		+ wc_noise(world_pos.xz * 37.0) * 0.13;
	return smoothstep(1.0 - snow_cover, 1.3 - snow_cover, drift);
}

// The ground's snow (and the grass's, which matches it): drifts in patches across the land.
// Light snow is a thin powder that lets the colour through; drifts gather in patches as it goes on.
vec3 snow_on(vec3 base, vec3 world_normal, vec3 world_pos) {
	if (snow_cover <= 0.001) {
		return base;
	}
	float up = smoothstep(0.45, 0.85, world_normal.y);
	if (up <= 0.0) {
		return base;
	}
	float sky = open_sky(world_pos);
	float powder = 0.12 * snow_cover;  // (a faint dusting between the patches)
	float amount = clamp(max(snow_patch(world_pos) * 0.92, powder), 0.0, 1.0) * up * sky;
	vec3 snow = vec3(0.90, 0.92, 0.96) * (0.94 + 0.06 * wc_noise(world_pos.xz * 23.0));
	return mix(base, snow, amount);
}

// D669 (the owner: "the snow on the parasol mirrors the ground's snow; it should have its own art"): what lies on a
// thing (a roof, a parasol, a lantern, a cart, a tree): its own snow, never the ground's pattern seen from above. Its
// pattern moves with the height (a raised surface never copies the ground under it) and is finer (a thing's size): it
// settles evenly on flat tops first, thins on the slopes where it slides off, with small soft clumps at its edge.
// `take`: how much snow this surface holds (plants and crops a light dusting; goods and characters none).
vec3 snow_on_part(vec3 base, vec3 world_normal, vec3 world_pos, float take) {
	if (snow_cover <= 0.001 || take <= 0.0) {
		return base;
	}
	float up = smoothstep(0.35, 0.95, world_normal.y);
	if (up <= 0.0) {
		return base;
	}
	float sky = open_sky(world_pos);
	vec2 p = world_pos.xz * 2.3 + vec2(world_pos.y * 4.7, -world_pos.y * 3.1);  // (its own pattern, by height too)
	float clumps = wc_noise(p) * 0.55 + wc_noise(p * 3.7) * 0.3 + wc_noise(p * 11.0) * 0.15;
	float flat_top = up * up;  // (fullest where it is flattest)
	float lie = smoothstep(1.05 - snow_cover * 1.1, 1.25 - snow_cover * 1.1, clumps * 0.6 + flat_top * 0.55);
	float amount = clamp(max(lie, 0.1 * snow_cover * up), 0.0, 1.0) * sky * take;
	// (fresh snow: a touch blue where it curves away from the sky, a little sparkle of grain)
	vec3 snow = mix(vec3(0.80, 0.85, 0.94), vec3(0.94, 0.95, 0.98), flat_top) * (0.95 + 0.05 * wc_noise(p * 19.0));
	return mix(base, snow, amount);
}

// Rain: open surfaces a little darker, as wet things are.
vec3 wet_on(vec3 base, vec3 world_pos) {
	if (wetness <= 0.001) {
		return base;
	}
	return base * (1.0 - 0.14 * wetness * open_sky(world_pos));
}

// Rain: how much smoother (glossier) an open, upward surface gets.
float wet_roughness(float roughness, vec3 world_normal, vec3 world_pos) {
	if (wetness <= 0.001) {
		return roughness;
	}
	return mix(roughness, 0.4, wetness * 0.5 * smoothstep(0.3, 0.85, world_normal.y) * open_sky(world_pos));
}

vec3 leaf_tone(vec2 cell) {
	float t = wc_hash(cell + 7.0);
	vec3 a = t < 0.25 ? vec3(0.66, 0.20, 0.12) : (t < 0.5 ? vec3(0.80, 0.42, 0.15) : (t < 0.75 ? vec3(0.84, 0.64, 0.24) : vec3(0.48, 0.32, 0.19)));
	return a * (0.85 + 0.3 * wc_hash(cell + 2.0));
}

// Autumn leaves lying on the ground: scattered single leaves, more where they gather, under open sky.
vec3 ground_leaves(vec3 base, vec3 world_pos) {
	if (leaf_cover <= 0.001) {
		return base;
	}
	vec2 cell = floor(world_pos.xz * 2.6);
	vec2 inside = fract(world_pos.xz * 2.6) - 0.5;
	float pick = wc_hash(cell);
	float gather = wc_noise(world_pos.xz * 0.35);
	float here = step(1.0 - leaf_cover * (0.2 + 0.5 * gather), pick);
	float shape = 1.0 - smoothstep(0.16, 0.26, length(inside * vec2(1.0, 1.7 + pick)));
	return mix(base, leaf_tone(cell), here * shape);
}

// Autumn leaves caught in the lawn: whole blades taking a fallen leaf's colour in scattered cells.
vec3 grass_leaves(vec3 base, vec3 world_pos) {
	if (leaf_cover <= 0.001) {
		return base;
	}
	vec2 cell = floor(world_pos.xz * 3.0);
	float pick = wc_hash(cell + 11.0);
	float gather = wc_noise(world_pos.xz * 0.35);
	float here = step(1.0 - leaf_cover * (0.15 + 0.4 * gather), pick);
	return mix(base, leaf_tone(cell), here);
}

// Rain: a few small puddles where open ground lies flat (the ground shader only).
float puddle(vec3 world_pos, vec3 world_normal) {
	if (wetness <= 0.001) {
		return 0.0;
	}
	float flat_ground = smoothstep(0.95, 0.995, world_normal.y);
	float n = wc_noise(world_pos.xz * 1.4) * 0.65 + wc_noise(world_pos.xz * 4.1) * 0.35;
	return flat_ground * smoothstep(0.86, 0.9, n) * wetness * 0.55 * open_sky(world_pos);
}

// Rain on water: small rings spreading where drops land, each fading as it grows (rivers, lakes, the sea).
float rain_rings(vec2 p, float t) {
	if (wetness <= 0.001) {
		return 0.0;
	}
	float total = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		vec2 q = p * (layer == 0 ? 2.2 : 3.1) + float(layer) * 7.3;
		vec2 cell = floor(q);
		vec2 centre = cell + vec2(wc_hash(cell), wc_hash(cell + 3.1)) * 0.7 + 0.15;
		float phase = fract(t * (1.3 + 0.5 * wc_hash(cell + 9.7)) + wc_hash(cell + 5.3));
		float d = length(q - centre);
		float r = phase * 0.38;
		total += (1.0 - smoothstep(0.0, 0.022, abs(d - r))) * (1.0 - phase) * (1.0 - phase) * step(0.55, wc_hash(cell + 1.7));
	}
	return clamp(total, 0.0, 1.0) * wetness;
}

// Snow: the water's colour a little colder under a snowy sky.
vec3 snowy_water(vec3 colour) {
	return mix(colour, vec3(0.55, 0.62, 0.68), snow_cover * 0.15);
}
