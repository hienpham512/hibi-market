// D1001 (the owner: "make the fish shadow's tail and body move like a real fish swimming"): the shadow's strip bent by
// a wave running from its head to its tail (UV.y 0 at the nose, 1 at the tail fin): the head barely moves, the body
// curves, the tail sweeps widest, as a fish swims (carangiform). FishingCast drives `phase` (faster beats when it
// swims, slow when it hovers at the bait) and `amp`; `alpha` fades it in and out.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D shape : source_color, filter_linear;
uniform vec3 colour : source_color = vec3(0.03, 0.08, 0.12);
uniform float alpha = 0.0;
uniform float phase = 0.0;      // (the beat's angle, advanced by the script)
uniform float amp = 0.12;       // (the tail's sweep, a share of the body's width)
uniform float half_width = 0.3; // (half the shadow's width, metres)
uniform float waves = 0.65;     // (how many curves along the body at once: D1044, under one, a fish's own)

void vertex() {
	float t = clamp(UV.y, 0.0, 1.0);
	float envelope = 0.04 + 0.96 * t * t * t;  // (the nose and the front still, D1044: only the back half and tail bend)
	float side = sin(phase - t * waves * TAU) * envelope;
	VERTEX.x += side * amp * half_width * 4.5;
	VERTEX.z -= abs(side) * amp * half_width * 0.6 * t;  // (a little shorter as the tail sweeps out)
}

void fragment() {
	ALBEDO = colour;
	ALPHA = alpha * texture(shape, UV).a;
}
