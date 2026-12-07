shader_type canvas_item;
// The line icons' colour and glow (D76, docs/ui-localization.md "Icons: two levels"): the SVG's white strokes take
// the state's line colour, with a soft glow round them like lantern light; alerts can pulse. One material per state
// (Icons.glow_material): default, hover, active, disabled, alert, and the rarity tiers' colours.

uniform vec4 line_color : source_color = vec4(0.96, 0.93, 0.86, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.78, 0.42, 0.5);
uniform float glow_px = 3.0;   // the glow's reach, in the texture's pixels
uniform float pulse = 0.0;     // 1: the glow breathes (alerts)

void fragment() {
	float a = texture(TEXTURE, UV).a;
	float g = 0.0;
	for (int i = 0; i < 12; i++) {
		float ang = float(i) * 0.5236;
		vec2 dir = vec2(cos(ang), sin(ang)) * TEXTURE_PIXEL_SIZE * glow_px;
		g += texture(TEXTURE, UV + dir).a + texture(TEXTURE, UV + dir * 2.0).a * 0.6;
	}
	g = clamp(g / 12.0, 0.0, 1.0);
	float breathe = mix(1.0, 0.65 + 0.35 * sin(TIME * 4.0), pulse);
	float glow_a = glow_color.a * smoothstep(0.0, 0.6, g) * breathe;
	vec3 col = mix(glow_color.rgb, line_color.rgb, a);
	COLOR = vec4(col, max(a * line_color.a, glow_a));
}
