// Shared pieces of HIBI Market's toon shaders (toon, grass, ground).
// Global uniforms are set by the day lighting (src/world/lighting/day_lighting.gd)
// and declared in project.godot ([shader_globals]).

global uniform float night_glow;     // 0 by day .. 1 at night: lantern paper, windows
global uniform float wind_strength;  // 0 still .. 1 breezy (Reduce motion keeps it low)
global uniform float shadow_fill;    // how much the shaded side is lifted by the tint

const vec3 RIM_COLOUR = vec3(0.20, 0.11, 0.07); // the silhouette darkening: warm dark brown, never black

// Hibi Town's ramp: three soft steps (shade, mid, lit) at 0.05 / 0.22 / 0.55, eased.
float toon_ramp(float x) {
	float low = smoothstep(0.05, 0.22, x) * 0.55;
	float high = smoothstep(0.22, 0.55, x) * 0.45;
	return low + high;
}

// One light's contribution. The sun also adds a tinted fill on the shaded side,
// so shadows are coloured (plum or cool), never grey-black.
vec3 toon_light(vec3 normal, vec3 light_dir, vec3 light_colour, float attenuation, bool directional, vec3 tint) {
	float ndl = clamp(dot(normal, light_dir), 0.0, 1.0);
	float r = toon_ramp(ndl * attenuation);
	vec3 lit = light_colour / PI * r * 1.12;
	if (directional) {
		lit += light_colour / PI * (1.0 - r) * tint * shadow_fill;
	}
	return lit;
}

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float value_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash31(i + vec3(0, 0, 0)), hash31(i + vec3(1, 0, 0)), f.x),
				   mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), f.x), f.y),
			   mix(mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), f.x),
				   mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 x) {
	return value_noise(x) * 0.6 + value_noise(x * 2.03) * 0.3 + value_noise(x * 4.1) * 0.1;
}

// Soft painted variation in the colour: 1 +- amount.
vec3 painted_variation(vec3 p, float amount, float scale) {
	float n = fbm(p * scale);
	return vec3(1.0 - amount + 2.0 * amount * n);
}

// Wood grain: wobbly bands along X.
float wood_grain(vec3 p, float amount) {
	float wobble = fbm(p * vec3(1.0, 6.0, 6.0)) * 6.0;
	float band = 0.5 + 0.5 * sin(p.y * 40.0 + p.z * 25.0 + wobble);
	return 1.0 - amount * band;
}

// A gentle sway: stronger higher up, slow, varied across the world.
vec3 wind_offset(vec3 world, float height, float time) {
	float t = time * 0.9;
	float phase = world.x * 0.35 + world.z * 0.27;
	float s = sin(t + phase) * 0.6 + sin(t * 2.3 + phase * 1.7) * 0.25;
	return vec3(s, 0.0, s * 0.5) * height * wind_strength;
}
