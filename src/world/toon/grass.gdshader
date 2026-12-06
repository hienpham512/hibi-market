// Shader grass (art bible "Nature"): painted tufts on crossed cards, swaying in
// the wind from their tips, varied in colour across the field, lit like the
// ground below them (normals straight up) so they melt into it.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

#include "res://src/world/toon/toon_common.gdshaderinc"

uniform sampler2D tuft : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint_a : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 tint_b : source_color = vec3(0.86, 0.94, 0.80);
uniform float sway : hint_range(0.0, 0.5) = 0.18;
uniform vec3 shadow_tint : source_color = vec3(0.26, 0.34, 0.46);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tip = 1.0 - UV.y;
	VERTEX += wind_offset(world_pos, tip, TIME) * sway;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 c = texture(tuft, UV);
	if (c.a < 0.5) {
		discard;
	}
	float n = fbm(world_pos * 0.25);
	ALBEDO = c.rgb * mix(tint_a, tint_b, n) * mix(0.82, 1.0, 1.0 - UV.y);
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void light() {
	DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL, shadow_tint);
}
