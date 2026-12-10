// Shader grass blades (D165, the owner: "this realistic style for all the art"): tufts of single modelled blades
// coloured by their vertex colours (dark root, light tip, each blade its own green), swaying in the wind from their
// tips, varied across the field, lit like the ground below them (normals straight up) so they melt into it.
// Wild flowers use it too: vertex alpha 1 marks a petal, tinted by the instance's custom colour.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

#include "res://src/world/toon/toon_common.gdshaderinc"
#include "res://src/world/toon/weather_cover.gdshaderinc"

uniform vec3 tint_a : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 tint_b : source_color = vec3(0.84, 0.92, 0.78);
uniform float sway : hint_range(0.0, 0.5) = 0.18;
uniform vec3 shadow_tint : source_color = vec3(0.26, 0.34, 0.46);

varying vec3 world_pos;
varying vec3 col;
varying float petal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tip = 1.0 - UV.y;
	VERTEX += wind_offset(world_pos, tip, TIME) * sway;
	NORMAL = vec3(0.0, 1.0, 0.0);
	petal = COLOR.a;
	col = mix(COLOR.rgb, INSTANCE_CUSTOM.rgb, COLOR.a);
}

void fragment() {
	float n = fbm(world_pos * 0.25);
	ALBEDO = col * mix(mix(tint_a, tint_b, n), vec3(1.0), petal);
	// D212: snow settles on the blades from the tips down; rain darkens them
	vec3 wpos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ALBEDO = grass_leaves(ALBEDO, wpos);
	// (D213: blades in a snow patch are buried from the root up, their tips poking out; elsewhere they stay green)
	float buried = snow_cover > 0.001 ? snow_patch(wpos) * open_sky(wpos) : 0.0;
	ALBEDO = mix(wet_on(ALBEDO, wpos), vec3(0.9, 0.92, 0.96), clamp(buried * 1.4 - (1.0 - UV.y) * 0.9, 0.0, 1.0));
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void light() {
	DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL, shadow_tint);
}
