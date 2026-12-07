// A waterfall (the farm's, world.md 4.1): a painted sheet of falling water, streaks racing down it, brighter and
// foamier toward the foot, soft see-through edges; and its foam pool when `pool` is on (a ring of churning white).
shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never;

global uniform float night_glow;
uniform vec3 water_colour : source_color = vec3(0.62, 0.84, 0.86);
uniform vec3 foam_colour : source_color = vec3(0.97, 0.98, 0.97);
uniform float speed = 1.4;
uniform bool pool = false;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 colour;
	float alpha;
	if (pool) {
		vec2 c = UV - 0.5;
		float r = length(c) * 2.0;
		float churn = noise(vec2(atan(c.y, c.x) * 3.0, r * 6.0 - TIME * 1.5)) * 0.6 + noise(UV * 14.0 + TIME * 0.7) * 0.4;
		float foam = smoothstep(0.35, 0.75, churn) * (1.0 - smoothstep(0.55, 1.0, r));
		colour = mix(water_colour, foam_colour, foam);
		alpha = clamp(foam * 0.9 + (1.0 - smoothstep(0.7, 1.0, r)) * 0.2, 0.0, 1.0);
	} else {
		float streak = noise(vec2(UV.x * 22.0, UV.y * 3.0 - TIME * speed * 3.0));
		streak = smoothstep(0.45, 0.85, streak + noise(vec2(UV.x * 60.0, UV.y * 8.0 - TIME * speed * 5.0)) * 0.3);
		float foot = smoothstep(0.65, 1.0, UV.y);  // (UV.y: 0 at the lip, 1 at the foot)
		colour = mix(water_colour, foam_colour, clamp(streak * 0.8 + foot * 0.7, 0.0, 1.0));
		float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
		alpha = edge * (0.72 + 0.28 * streak);
	}
	colour *= mix(1.0, 0.55, night_glow);  // (darker at night, a moonlit fall)
	ALBEDO = colour;
	ALPHA = alpha;
}
