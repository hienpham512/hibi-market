// A painted sky (docs/lighting.md, "Light sources"): a soft gradient from the
// horizon to the top, painted clouds as soft layers that drift, a gentle sun
// glow, a few stars at night. Colours come from the lighting preset.
shader_type sky;

uniform vec3 sky_top : source_color = vec3(0.48, 0.68, 0.86);
uniform vec3 sky_horizon : source_color = vec3(0.96, 0.88, 0.74);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.97, 0.92);
uniform float star_amount : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_speed = 0.004;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 5; i++) {
		v += noise(p) * a;
		p *= 2.02;
		a *= 0.5;
	}
	return v;
}

void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 colour = mix(sky_horizon, sky_top, pow(up, 0.55));
	// below the horizon: a soft continuation of the horizon colour
	if (EYEDIR.y < 0.0) {
		colour = mix(sky_horizon, sky_horizon * 0.85, clamp(-EYEDIR.y * 3.0, 0.0, 1.0));
	}
	// painted clouds: soft lumps on a dome, lit a little on top
	vec2 dome = EYEDIR.xz / max(EYEDIR.y + 0.25, 0.05);
	vec2 drift = vec2(TIME * cloud_speed, TIME * cloud_speed * 0.4);
	float c = fbm(dome * 0.9 + drift);
	float cloud = smoothstep(0.52, 0.72, c) * smoothstep(0.02, 0.25, EYEDIR.y);
	float lit = smoothstep(0.55, 0.85, fbm(dome * 0.9 + drift + vec2(0.02, 0.05)));
	vec3 cloud_col = mix(cloud_color * 0.86, cloud_color, lit);
	colour = mix(colour, cloud_col, cloud * 0.85);
	// a gentle glow round the sun (or moon)
	if (LIGHT0_ENABLED) {
		float d = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		colour += LIGHT0_COLOR * pow(d, 64.0) * 0.35 * LIGHT0_ENERGY;
		colour += LIGHT0_COLOR * pow(d, 8.0) * 0.06 * LIGHT0_ENERGY;
	}
	// a few soft stars at night
	if (star_amount > 0.0) {
		vec2 grid = EYEDIR.xz / max(EYEDIR.y, 0.08) * 40.0;
		float s = step(0.996, hash(floor(grid))) * smoothstep(0.1, 0.5, EYEDIR.y) * (1.0 - cloud);
		colour += vec3(s) * star_amount * 0.8;
	}
	COLOR = colour;
}
