// The world's forests (WorldForest): painted trees by the thousand, each its own green (the instance colour), the
// soft toon light of the world, a cool shade underneath, the crowns swaying a little in the wind.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://src/world/toon/toon_common.gdshaderinc"

uniform vec3 shadow_tint : source_color = vec3(0.24, 0.34, 0.44);
uniform vec3 trunk_colour : source_color = vec3(0.42, 0.32, 0.26);

varying vec3 tint;
varying float crown;

void vertex() {
	tint = COLOR.rgb;  // (the instance's colour)
	crown = UV.y;  // 0 at the trunk's foot .. 1 at the top
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 0.9 + world.x * 0.15 + world.z * 0.11) * 0.06 * wind_strength * crown * crown;
	VERTEX.x += sway;
}

void fragment() {
	vec3 leaf = tint * (0.86 + 0.28 * crown);
	ALBEDO = crown < 0.12 ? trunk_colour : leaf;
}

void light() {
	DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL, shadow_tint);
}
