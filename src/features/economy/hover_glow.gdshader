shader_type spatial;
// The look of whatever the mouse is over that can be clicked. D209 (the owner: "I don't like the lighting when
// hovering, change it"): no pulsing orange rim any more; a gentle, steady lift of the object's own colours (this pass)
// and a clean cream outline round its silhouette (hover_outline.gdshader, the next pass), like Hay Day's.
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 lift : source_color = vec4(1.0, 0.96, 0.86, 1.0);
uniform float amount = 0.14;

void fragment() {
	ALBEDO = lift.rgb;
	ALPHA = amount;
}
