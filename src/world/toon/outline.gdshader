// The outline shell (art bible: "a thin warm-brown outline (inverted hull)").
// The shell's normals point inward (Blender's solidify, flipped), so only its
// far side shows behind the object: a line round the silhouette. The shell is
// also pushed out a little in screen space, so the line keeps about the same
// width at every zoom (thin from afar, never thick up close). Never black.
// It casts no shadow: in the shadow pass the shell collapses to nothing (a
// shadowing shell darkened whatever sat just inside it, like roof boards).
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, skip_vertex_transform;

#include "res://src/world/toon/toon_common.gdshaderinc"

uniform vec3 colour : source_color = vec3(0.20, 0.11, 0.07);
// Extra width, as a fraction of the distance to the camera (~1.3 px at 1080p, fov 26).
uniform float screen_width = 0.0011;

void vertex() {
	vec3 view_pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// The shell's normals point inward: push the other way, outward.
	view_pos -= view_normal * (-view_pos.z) * screen_width;
	VERTEX = view_pos;
	NORMAL = view_normal;
	if (IN_SHADOW_PASS) {
		VERTEX = vec3(0.0);  // degenerate: draws nothing into the shadow map
	}
}

void fragment() {
	ALBEDO = colour;
}
