shader_type spatial;
// The glow on whatever the mouse is over that can be clicked (the owner, 7 Dec: "when hovering something that can be
// interacted with, it should be highlighted"): a warm rim, brightest at the outline, gently pulsing; laid over the
// object's own look (material_overlay).
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 glow : source_color = vec4(1.0, 0.74, 0.38, 1.0);

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float pulse = 0.75 + 0.25 * sin(TIME * 4.0);
	ALBEDO = glow.rgb;
	ALPHA = (rim * 1.0 + 0.2) * pulse;
}
