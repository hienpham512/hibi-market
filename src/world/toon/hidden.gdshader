// Draws nothing (every vertex collapses): used for the outline shells while the
// look has no outlines (D38), so models need no rebuild and the line can return.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, depth_draw_never;

void vertex() {
	POSITION = vec4(0.0);
}

void fragment() {
	ALBEDO = vec3(0.0);
}
