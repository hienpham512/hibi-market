// The world's forests (WorldForest): painted trees by the thousand, each its own green (the instance colour), the
// soft toon light of the world, a cool shade underneath, the crowns swaying a little in the wind.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://src/world/toon/toon_common.gdshaderinc"

uniform vec3 shadow_tint : source_color = vec3(0.24, 0.34, 0.44);
uniform vec3 trunk_colour : source_color = vec3(0.42, 0.32, 0.26);
// The soft style (D116): the crowns broken into leafy clumps by noise (lighter tips, dark gaps), deeper greens,
// a gentle wrapped light instead of the steps.
uniform bool soft = false;

varying vec3 tint;
varying vec3 world_pos;
varying float crown;

void vertex() {
	tint = COLOR.rgb;  // (the instance's colour)
	crown = UV.y;  // 0 at the trunk's foot .. 1 at the top
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_pos = world;
	float sway = sin(TIME * 0.9 + world.x * 0.15 + world.z * 0.11) * 0.06 * wind_strength * crown * crown;
	VERTEX.x += sway;
}

void fragment() {
	vec3 leaf = tint * (0.86 + 0.28 * crown);
	if (soft) {
		float clumps = fbm(world_pos * 1.4);
		float leaves = fbm(world_pos * 6.0);
		leaf = mix(tint * vec3(0.62, 0.70, 0.62), tint * vec3(1.05, 1.08, 0.82), smoothstep(0.3, 0.75, clumps * 0.7 + leaves * 0.3));
		leaf *= 0.72 + 0.38 * crown;
		leaf *= 0.8 + 0.3 * leaves;
	}
	ALBEDO = crown < 0.12 ? trunk_colour : leaf;
}

void light() {
	if (soft) {
		float wrap = clamp((dot(NORMAL, LIGHT) + 0.5) / 1.5, 0.0, 1.0);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrap * mix(1.0, ATTENUATION, 0.8);
	} else {
		DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL, shadow_tint);
	}
}
