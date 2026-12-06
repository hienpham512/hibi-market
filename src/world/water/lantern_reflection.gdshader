// Painted lantern light on the water (docs/asset-pipeline.md section 17:
// "painted light streaks on the water under each lantern (cheap glow cards)").
// A flat card on the water from the bank outward: a soft warm streak broken
// into slowly wavering bands, added on top of the water, as bright as the
// lanterns are lit (night_glow), and only seen from across the water, where a
// real reflection of a lantern on the bank would show.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://src/world/toon/toon_common.gdshaderinc"

uniform vec3 colour : source_color = vec3(1.0, 0.66, 0.36);
uniform float strength : hint_range(0.0, 2.0) = 1.3;
// The direction (x, z), from the card toward where a viewer must stand to see it.
uniform vec2 toward_viewer = vec2(0.0, 1.0);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// UV.x across the streak, UV.y along it (0 at the bank, 1 out on the water)
	float along = UV.y;
	float wobble = (value_noise(vec3(along * 5.0, TIME * 0.7, world_pos.x)) - 0.5) * 0.35;
	float across = abs((UV.x - 0.5) * 2.0 + wobble);
	float width = mix(0.75, 0.3, along);
	float shape = 1.0 - smoothstep(width * 0.45, width, across);
	shape *= smoothstep(0.0, 0.08, along) * (1.0 - smoothstep(0.5, 1.0, along));
	float bands = value_noise(vec3(along * 10.0 - TIME * 0.5, UV.x * 2.0, TIME * 0.25 + world_pos.x));
	shape *= 0.35 + 0.65 * smoothstep(0.35, 0.6, bands);
	vec2 to_viewer = normalize(CAMERA_POSITION_WORLD.xz - world_pos.xz);
	float seen = smoothstep(0.05, 0.5, dot(to_viewer, normalize(toward_viewer)));
	ALBEDO = colour * shape * strength * night_glow * seen;
}
