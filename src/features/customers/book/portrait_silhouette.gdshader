shader_type canvas_item;
// An undiscovered customer in the Customer Book: its portrait drawn as one flat dark shape (no face, no colours),
// soft at the edge, with a faint rim of the card colour so it does not read as a hole.

uniform vec4 shape_colour : source_color = vec4(0.24, 0.16, 0.11, 0.92);
uniform vec4 rim_colour : source_color = vec4(1.0, 0.96, 0.86, 0.35);
uniform float rim_width = 1.5;

void fragment() {
	float alpha = texture(TEXTURE, UV).a;
	// the rim: where the shape ends within rim_width texels
	vec2 step_uv = TEXTURE_PIXEL_SIZE * rim_width;
	float around = min(min(texture(TEXTURE, UV + vec2(step_uv.x, 0.0)).a, texture(TEXTURE, UV - vec2(step_uv.x, 0.0)).a),
		min(texture(TEXTURE, UV + vec2(0.0, step_uv.y)).a, texture(TEXTURE, UV - vec2(0.0, step_uv.y)).a));
	float rim = clamp(alpha - around, 0.0, 1.0);
	vec3 colour = mix(shape_colour.rgb, rim_colour.rgb, rim * rim_colour.a);
	COLOR = vec4(colour, smoothstep(0.1, 0.6, alpha) * shape_colour.a * COLOR.a);
}
