// The outline shell (inverted hull). Its colour is a darker tone of the
// object's own main colour (D30, set per object by ToonMaterials), so wood is
// lined in deep brown, the roof tiles in deep teal, the felt in deep red.
// The shell's normals point inward (Blender's solidify, flipped), so only its
// far side shows behind the object: a line round the silhouette. The shell is
// also pushed out a little in screen space, so the line keeps about the same
// width at every zoom (thin from afar, never thick up close). Never black.
// It takes the scene's light flatly (no steps, no shadows), so it keeps the same
// contrast with its object by day and by night.
// It casts no shadow: in the shadow pass the shell collapses to nothing (a
// shadowing shell darkened whatever sat just inside it, like roof boards).
shader_type spatial;
render_mode cull_back, shadows_disabled, skip_vertex_transform, diffuse_lambert, specular_disabled;

#include "res://src/world/toon/toon_common.gdshaderinc"

uniform vec3 colour : source_color = vec3(0.20, 0.11, 0.07);
// Extra width, as a fraction of the distance to the camera (~0.8 px at 1080p, fov 26).
uniform float screen_width = 0.0007;
// Pulls the whole shell back toward the object (metres): the shells are built
// 1.2-1.8 cm thick in Blender; this thins every line without rebuilding models.
uniform float inset = 0.007;

void vertex() {
	vec3 view_pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// The shell's normals point inward: push the other way, outward.
	view_pos -= view_normal * (-view_pos.z) * screen_width;
	view_pos += view_normal * inset;
	VERTEX = view_pos;
	NORMAL = view_normal;
	if (IN_SHADOW_PASS) {
		VERTEX = vec3(0.0);  // degenerate: draws nothing into the shadow map
	}
}

void fragment() {
	ALBEDO = colour;
}

void light() {
	float reach = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * reach * 1.12;
}
