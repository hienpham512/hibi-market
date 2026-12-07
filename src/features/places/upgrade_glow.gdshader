// The upgrade moment's light (UpgradeEffect): a soft golden pillar (fading up its height and at its sides) or a ring
// of light on the ground (`ring`), both fading out with `fade`.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform vec3 colour : source_color = vec3(1.0, 0.82, 0.45);
uniform float fade = 1.0;
uniform bool ring = false;

void fragment() {
	float a;
	if (ring) {
		float r = length(UV - 0.5) * 2.0;
		a = smoothstep(0.62, 0.86, r) * (1.0 - smoothstep(0.86, 1.0, r));
	} else {
		float side = 1.0 - abs(UV.x - 0.5) * 2.0;
		a = pow(side, 1.6) * (1.0 - UV.y) * (0.75 + 0.25 * sin(UV.y * 18.0 - TIME * 6.0));
	}
	ALBEDO = colour * a * fade * 1.6;
}
