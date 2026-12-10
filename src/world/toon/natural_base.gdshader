shader_type spatial;
// D252 (the owner: "redraw the tree base plots, the green circles: a natural base, soft soil and moss blend, a few roots
// and fallen leaves, or none"): the foot under a tree, soil in the middle breaking into moss, fading out into the grass
// at its edge so there is no circle. The model's Mound keeps its shape; this replaces its flat painted colours.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

uniform vec3 soil : source_color = vec3(0.30, 0.23, 0.16);
uniform vec3 soil_dark : source_color = vec3(0.20, 0.15, 0.10);
uniform vec3 moss : source_color = vec3(0.30, 0.40, 0.16);
uniform vec3 leaf : source_color = vec3(0.55, 0.34, 0.14);
uniform float radius = 0.95;

varying vec3 local_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 p = local_pos.xz;
	float r = length(p) / radius;
	float n = noise(p * 6.0) * 0.6 + noise(p * 17.0) * 0.4;
	// soil near the trunk, crumbling into moss, then nothing
	float mossy = smoothstep(0.25, 0.7, r + (n - 0.5) * 0.45);
	vec3 c = mix(mix(soil_dark, soil, n), moss * (0.8 + 0.4 * n), mossy);
	// a few roots: dark streaks running out from the trunk
	float a = atan(p.y, p.x);
	float roots = smoothstep(0.93, 1.0, sin(a * 5.0 + noise(p * 3.0) * 2.0)) * (1.0 - smoothstep(0.15, 0.55, r));
	c = mix(c, soil_dark * 0.8, roots * 0.7);
	// fallen leaves: small warm flecks
	float fleck = step(0.92, noise(p * 26.0)) * (1.0 - smoothstep(0.5, 0.9, r));
	c = mix(c, leaf, fleck * 0.6);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	ALPHA = (1.0 - smoothstep(0.45, 1.0, r + (n - 0.5) * 0.3)) * 0.92;
}
