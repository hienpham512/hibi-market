// D1168 (the owner: "make the protection ring look better, like an effect"): a shrine's or the temple's circle of
// protection on the ground while a giant visits: a bright band with a soft halo, a faint glow filling the circle, and
// a ring of marks turning slowly inside the band (level 3: a second one, turning the other way); the whole breathing
// gently. Drawn added on a flat square (its size: the circle and a margin) lying on the ground. D1183 (the owner: "the
// rings should be on the ground, not over the models"): depth-tested, so buildings and people stand in front of it.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 colour : source_color = vec4(1.0, 0.8, 0.32, 1.0);
uniform float radius = 6.0;      // (metres)
uniform float half_size = 9.0;   // (the square's half side, metres)
uniform float width = 0.22;      // (the band's half width, metres)
uniform float level = 1.0;
uniform float strength = 0.6;    // (brighter with the giant inside)

float band(float d, float at, float w) {
	float x = (d - at) / w;
	return exp(-x * x);
}

float marks(vec2 p, float at, float w, float count, float speed) {
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	float seg = fract(a * count + TIME * speed);
	float dash = smoothstep(0.0, 0.08, seg) * (1.0 - smoothstep(0.42, 0.5, seg));
	return band(length(p), at, w) * dash;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * half_size;
	float d = length(p);
	float glow = band(d, radius, width) * 1.0
		+ band(d, radius, width * 5.0) * 0.28
		+ (1.0 - smoothstep(radius * 0.15, radius, d)) * 0.06;
	glow += marks(p, radius - width * 4.0, width * 0.7, floor(radius * 1.6), 0.03) * (0.55 + 0.2 * level);
	if (level >= 3.0) {
		glow += marks(p, radius - width * 8.0, width * 0.55, floor(radius * 1.2), -0.045) * 0.7;
	}
	float pulse = 0.82 + 0.18 * sin(TIME * 2.4);
	ALBEDO = colour.rgb;
	ALPHA = clamp(glow * strength * pulse, 0.0, 1.0);
}
