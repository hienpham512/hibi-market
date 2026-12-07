shader_type canvas_item;
// Frosted glass behind the interface (docs/game-flow.md section 4, the owner 7 Dec: "make the background transparent a
// bit"): the screen behind, blurred and tinted warm cream, inside a rounded rectangle with a soft light rim, a gentle
// highlight at the top and a soft shadow round it. GlassPanel draws a rectangle `pad` px bigger than itself with this.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0, 0.97, 0.9, 0.6);
uniform vec4 rim : source_color = vec4(1.0, 1.0, 1.0, 0.75);
uniform vec4 outline : source_color = vec4(0.45, 0.28, 0.14, 0.45);
uniform float blur = 3.0;
uniform float radius = 18.0;
uniform vec2 size = vec2(100.0, 100.0);   // the panel itself
uniform float pad = 14.0;                  // the drawn rectangle is this much bigger on every side (for the shadow)

float rounded(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - (half_size - vec2(r));
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 full = size + vec2(pad * 2.0);
	vec2 p = UV * full - full * 0.5;
	float r = min(radius, min(size.x, size.y) * 0.5);
	float d = rounded(p, size * 0.5, r);
	float inside = clamp(0.5 - d, 0.0, 1.0);
	float shadow_d = rounded(p - vec2(0.0, 4.0), size * 0.5, r);
	float shadow = 0.22 * exp(-max(shadow_d, 0.0) / 5.0) * (1.0 - inside);
	vec3 back = textureLod(screen_tex, SCREEN_UV, blur).rgb;
	vec3 col = mix(back, tint.rgb, tint.a);
	float y = (p.y + size.y * 0.5) / max(size.y, 1.0);
	col += vec3(0.06) * smoothstep(0.45, 0.0, y);                 // the light from above
	col = mix(col, rim.rgb, smoothstep(2.6, 0.6, abs(d + 2.0)) * rim.a * 0.6);   // a light rim inside the edge
	col = mix(col, outline.rgb, smoothstep(1.2, 0.0, abs(d + 0.6)) * outline.a); // a thin warm outline
	COLOR = vec4(mix(vec3(0.12, 0.07, 0.03), col, inside), max(inside, shadow));
}
