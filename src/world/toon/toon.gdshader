// HIBI Market's toon shader (docs/art-bible.md, "Shading"): Hibi Town's way-A
// look in real time. Values follow its Blender kit (tools/art_pass_3/blender/
// toon_kit.py): a soft ramp of three smooth steps, a lit side at 1.12x the
// painted colour, coloured shadows (warm plum on objects, cool in the landscape),
// painted colour variation and wood grain, a soft darkening at the rim.
// No specular, nothing glossy.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://src/world/toon/toon_common.gdshaderinc"

uniform vec4 albedo : source_color = vec4(0.8, 0.6, 0.4, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_texture = false;
// Cards: cut out where the painting is empty; never culled (seen from both sides).
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.0;
// Painted variation (soft noise in the colour, never in the shape): +-6 %.
uniform float noise_amount : hint_range(0.0, 0.3) = 0.06;
uniform float noise_scale = 6.0;
// Wood grain bands (0 = none), along the model's X.
uniform float grain_amount : hint_range(0.0, 0.4) = 0.0;
// Darkening toward the outline colour at the silhouette.
uniform float rim_amount : hint_range(0.0, 0.5) = 0.10;
// The tint the shaded side leans toward (objects: warm plum; landscape: cool).
uniform vec3 shadow_tint : source_color = vec3(0.42, 0.26, 0.30);
// Lit at night (lantern paper, window panes): emission scaled by the global night glow.
uniform float glow_amount : hint_range(0.0, 4.0) = 0.0;
// A painted fabric pattern laid over the colour (kimono flowers): tileable, with
// alpha, projected from three sides in the model's own space (no UVs needed).
uniform sampler2D pattern_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_pattern = false;
uniform float pattern_scale = 1.0;
// Gentle wind sway for leaves and crops (0 = none), scaled by the global wind.
uniform float sway_amount : hint_range(0.0, 0.2) = 0.0;

varying vec3 object_pos;
varying vec3 world_pos;
varying vec3 object_normal;

void vertex() {
	object_pos = VERTEX;
	object_normal = NORMAL;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway_amount > 0.0) {
		VERTEX += wind_offset(world_pos, max(VERTEX.y, 0.0), TIME) * sway_amount;
	}
}

void fragment() {
	vec4 colour = albedo;
	if (use_texture) {
		colour *= texture(albedo_texture, UV);
	}
	if (alpha_cut > 0.0 && colour.a < alpha_cut) {
		discard;
	}
	vec3 base = colour.rgb;
	if (use_pattern) {
		vec3 w = pow(abs(normalize(object_normal)), vec3(4.0));
		w /= (w.x + w.y + w.z);
		vec3 p = object_pos * pattern_scale;
		vec4 pat = texture(pattern_texture, p.zy) * w.x + texture(pattern_texture, p.xz) * w.y + texture(pattern_texture, p.xy) * w.z;
		base = mix(base, pat.rgb, pat.a);
	}
	base *= painted_variation(object_pos, noise_amount, noise_scale);
	if (grain_amount > 0.0) {
		base *= wood_grain(object_pos, grain_amount);
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	base = mix(base, OUTLINE_COLOUR, rim_amount * 3.0 * pow(1.0 - facing, 3.0));
	ALBEDO = base;
	EMISSION = base * glow_amount * night_glow;
}

void light() {
	DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL, shadow_tint);
}
