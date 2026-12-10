shader_type spatial;
// D209: the hover outline: the object's surface pushed out a little along its normals and drawn from behind (front faces
// culled), so only a cream rim shows round its silhouette, the same width at any zoom.
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform vec4 outline : source_color = vec4(1.0, 0.95, 0.80, 1.0);
uniform float width_px = 2.5;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float metres_per_px = -view.z * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	vec3 n = normalize(NORMAL);
	VERTEX += n * width_px * metres_per_px / max(length(MODEL_MATRIX[0].xyz), 0.0001);
}

void fragment() {
	ALBEDO = outline.rgb;
}
